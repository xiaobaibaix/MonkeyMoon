# 失败与归位（Fail & Restore）

> **Implements Pillar**: Pillar 2（失败也是演出）、Pillar 3（30 秒一局的节奏）

> **Status**: Approved
> **Approved**: 2026-12-21 — 按用户当前 goal 的明确指令（继续 /design-review、更新评审记录与 systems-index，直至阶段门可重检），当前版本 design-review（lean）PASS，0 BLOCKER / 0 WARNING；主代理 + 只读代理复核，未经专家签核。
> **Author**: 主设计师
> **Last Updated**: 2026-12-21
> **Source**: `docs/game-design/02-设计方案.md` §5.8/§5.8.1/§5.9.2/§11.2、`design/gdd/systems-index.md`（系统 #10）
> **Revision**: 2026-12-21 — lean 自查修订（未经专家代理复核）：归位钟改为从 `#8 FallFinishedEvent` 起算并含 ①；池/栖架基准明确由 `#7` 自持、`#10` 不再造 `shelf_snapshot`；删除旧体检规则；补空子树、点击缩放、输入锁上升沿、`FailRecord.attempt` 唯一来源与 `has_new_info` 判据；二次修订：按 `#5 R13/R14` 对齐普通胜不调用 `#10.start_restore`（历史措辞；现行 `#11 R13` 可合法调用 `clear_fail_record`）、`terminal_won` 归 `#5`、`RestoreFinished` 后 `#7` 先快照、`#5` 再复位。

> **Revision 2 (2026-12-21)**: 关闭 #10 fresh-review 三项阻断：`timeout_closed` 入口拒绝迟到归位；主线通关的 `FailRecord` 由 `#11 R13 → clear_fail_record` 唯一外部清除；`#19.is_daily_run` 门控主线失败记录与 `SickRevealed` 收集窗；补同帧调度顺序与固定同步派发。

> **Revision 3 (2026-12-21)**: 关闭本系统 fresh-review 的出口缺口：接受归位时随 `level_id` 一起冻结 `source`；`#13 R9` 的「退出本关」在坠落/归位在途或超时收场时禁用，正常退出则保留记录；同步普通胜措辞，避免把 `#10.start_restore` 与 `#11 R13` 的 `clear_fail_record` 混写。

## Overview

本作没有“失败画面”。链条断了（`#8`）之后，**猴群自己爬回原位**——这件事本身就是重试：玩家看着它们回来，然后接着试。

本系统负责：**归位演出的状态机、计时、输入锁、归位完成的信号，以及一份只在内存里的同关失败记录**。它不负责物理坠落（`#8`）、不改 `ChainNode` 状态或 `used`（`#5`）、不直接复原池/栖架（`#7`）、不判病猴（`#14`）、不落盘（`#12`）、不画 HUD 或失败文字（`#13`），也不判胜（`#9`）。

## Player Fantasy

玩家做错了，但**没有人指责他**。落水的猴子上岸、抖水、各自跑回猴山，栖架上挑好的那几只被轻轻放回原处，然后一切亮起来，可以再来一次。

这不是“重试”，这是**猴群的一次重整**：没有红字、没有 X、没有「再来一次」按钮，只有 1.8 秒的、可点击跳过的、猴子们自己回家的过程（`02 §5.8.1`）。

## Detailed Design

### 核心规则

| # | 规则 | 说明 |
|---|---|---|
| R1 | **归位的唯一入口是 `#8` 的交接** | `#8 R10` 在触水帧先调用 `start_restore(evt)` 一次，再同帧发 `FallFinishedEvent`（归位钟从该交接帧起算）；防御分支 `RestoreTrigger(EMPTY_SUBTREE)` 走同一入口并跳过 ①。**不从 `BreakEvent` 起算**；`#8` 的坠落、`slip`、落水水花都属于 #8，归位钟从交接帧开始。普通判胜（`#5 R13` 的 `WinEvent`）不调用 `#10.start_restore`、不让本系统置输入锁，`RestoreState` 保持 `IDLE`；`#11 R13` 另调 `clear_fail_record`（清记录，不是归位）。每日超时入口是 R8b（`#19 R11`），不是归位入口。 |
| R1b | **“重开本关”不是归位** | `#13 R9` 的重开本关走关卡重载（`#7` 按 JSON 序重摆、栖架清空），不播 1.8s 演出。`#10` 在重载时立即清 `RestoreState`、计时与输入锁，**不发 `RestoreFinished`**；随后依次调用 `#5.reset_attempt()`、`#7.reset_attempt()`（清链、关节、`used` 与 `drag_origin/snapshots_frozen`，再由 `#7` 按 JSON 重摆）；仅当 `#19.is_daily_run==false` 时同时清本关 `FailRecord`（`R12`），每日重载不读不写、也不清主线记录。 |
| R1c | **在途尝试期间禁止退出本关** | 当 `#5.break_pending==true`（slip/坠落/归位在途）或 `#10.RestoreState != IDLE` 或 `#10.timeout_closed==true` 时，`#13 R9` 暂停菜单的「退出本关」禁用、不响应、零写入。暂停菜单仍可继续、重开本关（R1b）、设置、清除进度；`timeout_closed==true` 时没有暂停菜单，唯一离场入口是 `#19 R11` 超时面板「回主菜单」。只有 `#5.break_pending==false && #10.RestoreState==IDLE && #10.timeout_closed==false` 的普通对局可退出本关：不调用 `#10.start_restore` 或 `clear_fail_record`，已完成的 `FailRecord` 保留；`#19` 只在 `break_pending==false && RestoreState==IDLE && timeout_closed==false` 的安全态普通离场（暂停菜单「退出本关」与 `#13 R3` 每日胜利结算面板「回主菜单」都包括；`terminal_won==true` 的胜利结算也按这三个条件判）或 `#19 R11` 超时离场流程，可把 `is_daily_run` 置 false；每日胜利「回主菜单」不受暂停菜单范围限制。因此 ⑤ 前该旗标绝不会由每日切回主线。 |
| R2 | **复位基准 = 断链帧已冻结的状态** | 猴池堆形、栖架挑选等以断链帧的冻结值为基准：`#7` 自持 `pile_snapshot`/`shelf_snapshot`；`RestoreFinished` 后它先还原池/架及槽号，再把既不在两者中的节点按 `String(id)` 升序 append 到 `pile_stack` 尾、位置态 `Available`。`#5` 再按 `R14` 清 `used`/`decoy_used`、删所有 `Joint`（含 `BROKEN`）/`supporter`/`parent_joint`、全部 `ChainNode.state=UNPLACED`、`window_left=0`、`terminal_won=false`/`last_win=null`；`#5` 不写 `#2` 位置态。`#10` 不写池/架/节点状态，只发 `RestoreFinished`、不定义快照字段。`03 §6.5` 已 superseded。 |
| R3 | **五段时序固定** | ① 落水 0.4s → ② 上岸 0.5s → ③ 归堆 0.6s → ④ 归架 0.3s → ⑤ 就绪。正常总长 **1.8s**；③ 固定 0.6s（错峰在窗口内分配，`F2`）。空子树没有 ①，从 ② 起，总长 1.4s。 |
| R4 | **点击加速 = 剩余压到 0.5s** | 第一次有效 TAP 把**从该帧起**的剩余时间压到 0.5s，各未完成段按同一比例缩短（`F3`）：不跳段、不回卷、不把已滑过的时间加回来。若剩余已不足 0.5s，只取 `min(remaining, 0.5)`，**绝不拉长**。每次归位只生效一次。 |
| R5 | **`used` 的冻结与清零归 `#5`** | 断链帧起由 `#5` 冻结（`#5 AC16`）；本系统只在 ⑤ 发 `RestoreFinished`，`#5` 在其 R14 处理里清零 `used`/`decoy_used`，并清 `terminal_won`/`last_win`。`#10` 不写 `used`/`decoy_used`，也不提前清。 |
| R6 | **栖架半透明的时点由 `#10` 的事件给出** | 归位 ①—③ 期间，断链帧挑在栖架上的 n 只保持位置、以 `SHELF_ALPHA` 显示半透明；进入 ④ 触发恢复不透明。`#10` 只发 `RestorePhase(PHASE1..PHASE4)`，alpha 由 `#13 R5` 设置。n=0 时不改任何栖架 alpha，但 ④ 的 0.3s 仍经过。 |
| R7 | **病猴虚弱标记跟随实体，本关持久** | `#14` 负责判定与绘制；标记在池/链/栖架上都可见，归位期间不消失。`#10` 不改标记、不清 `sick`；本关已揭示的病猴在通关/退出后转永久由 `#12 R8` 落盘。**本系统不是永久标记的写者**。MVP 内 #14 不运行，因此病猴现形/标记不交付、`sick_permanent` 无条目。 |
| R8 | **正常归位期的输入锁置位/清位** | 接受归位的那一帧本系统调 `#5.set_input_locked(true)`（正常从 PHASE1 起，空子树从 PHASE2 起）；⑤ 帧调 `false`。锁定期 `#4` 把输入交给 `#10` 判点按，不判拖拽/拾取。**起始帧落在锁定期内的按压整段丢弃**，即使 ⑤ 后仍按着也不变成拖拽；锁定时已在进行的拖拽由 `#4` 取消并回原位。普通判胜不走本系统：`#5 R13` 只置 `terminal_won` 并原样转发 `WinEvent`，不调用 `#10.start_restore`、不写输入锁，`RestoreState` 仍 `IDLE`；另行触发的 `clear_fail_record` 不改变这些状态。 |
| R8b | **每日超时接管：锁输入并冻结在途归位（`#19 R11` 唯一调用）** | 新增 `#10.timeout_closed: bool`（初值 false，只读给 `#19/#13/#5/#4`）与两个 API：`enter_timeout_closeout() -> bool`（重复调用返回 false 且无写入）和 `leave_timeout_closeout() -> void`（`timeout_closed==false` 时 no-op，不看 `input_locked`）。`#19 R11` 在本 tick 确认没有新胜（`terminal_won`/`last_win` 未产生新判定）后同一帧调用 `enter_timeout_closeout()`：置 `timeout_closed=true`；若有在途归位，停止并丢弃其计时与阶段（`RestoreState=IDLE`，不发 `RestoreFinished`/`RestorePhase`，不写 `FailRecord`，也不恢复快照）；随后无论是否已有锁，调 `#5.set_input_locked(true)` 一次（锁上升沿由 `#4 R9` 取消正在进行的拖拽）。本入口不设 `RestoreState` 游戏阶段、不写 `used`/`decoy_used`、不写 `FailRecord`、不发 `RestoreFinished`，不开始新归位。`timeout_closed==true` 期间，R1 的 `start_restore(evt)` 对迟到的 `FallFinishedEvent` 与 `RestoreTrigger` 一律先经 R8 入口拒绝：返回 false、零写入、不重试、不上锁、不发事件；重复 `enter_timeout_closeout()` 也仍为 false 零写入。每 tick 顺序是 `#5 R13` → `#19` 计时判定 → `#10` 归位计时推进；若同一 tick 的 `#10` ⑤ 也到期，`#19` 先 `enter_timeout_closeout()` 丢弃在途归位，⑤ 不发生，`TimeoutSnapshot.used` 保持丢弃前的已挂载数（`#19 R11`）。`#5` 见 `timeout_closed` 即按 `#5 R11a/R13` 冻结全部窗口/提交写入。直到 `#19` 点击回主菜单或开始下一局前调用 `leave_timeout_closeout()`：清 `timeout_closed=false`，再调 `#5.set_input_locked(false)` 一次。#10 不自行解锁、不写 #7 的快照；#19 在 `leave_timeout_closeout()` 之后须依次调用 `#5.reset_attempt()`、`#7.reset_attempt()`。 |
| R9 | **不显示“失败”** | 归位全程不出「失败」「再试一次」字样，也不发失败结算或打开面板。`#13 R5` 只淡出关卡编号与星级，**不隐藏池/栖架/猴层**（③ 要看到猴子跑回猴山）。可出现的文字只有 ⑤ 解锁后的常规 HUD 与 `#13 R14` 的软提示。 |
| R10 | **体检不在当前归位契约内（旧 R10 撤回）** | `02 §5.8.1` 的第 3 次失败“免费体检”仍留有文字，但现行 `#13` 没有呈现入口、`#14` 没有体检规则、`#20` 只出体检包不上架。本版**不产生体检标记，不请求 `#20`，不占每日 5 次配额**；这是未决缺口（Q1），不得按旧 R10 实现。 |
| R11 | **失败不写存档** | `FailRecord`、断点、次数、失败帧都不落盘；`stats.falls` 不存在（`#12 R3`）。唯一相关落盘是 `#14 F4` 的病猴暴露 → `#12 R8` 的 `sick_permanent`（#14 属 Vertical Slice；MVP 内不产生该条目，字段保留为 `{}`）。失败后不插广告（`02 §5.8`）。 |
| R12 | **同关失败记录是内存记录，不是运行期门槛** | `#10` 维护以 `level_id` 为键的 `FailRecord`（结构见下）。`#19.is_daily_run==false` 的每次正常归位 ⑤：`attempt` 加一（`#18 R7` 的 5 次阈值读它），`has_new_info` 只在 ⑤ 计算由 `#13 R14` 消费；无新信息仍正常归位和解锁。`#19.is_daily_run==true` 时（每日，即使与主线同 `level_id`）：不读旧记录、不写 `FailRecord`、不递增 `attempt`、不算 `has_new_info`（`RestoreFinished.has_new_info=false`），且 `SickRevealed` 不入本关记录窗；空子树同样不写记录。`FailRecord` 只属主线，清除通道见下。**没有另一份 `fails[]` 或 `exposed[]` 了**。 |
| R13 | **`RestoreState` 只归 `#10`；不写节点态** | `#2` 的 `Restoring` 是位置态，`#5` 的 `ChainNode.state` 只有 `UNPLACED/PRE_PLACED/MOUNTED/BROKEN` 四态。`#10` 从不写 `ChainNode.state`，也不把 `RestoreState` 混入 `#5`；`#9 R10` 用 `RestoreState != IDLE` 作为不判胜的门。 |

### 状态与接口

`RestoreState` 枚举：`IDLE`、`PHASE1`、`PHASE2`、`PHASE3`、`PHASE4`。**⑤ 是完成瞬间，不是第五个枚举值**。`#10` 是该状态与计时器的唯一写者。

~~~text
#8 FallFinishedEvent | RestoreTrigger(EMPTY_SUBTREE)
              └─ #8 调 #10.start_restore(evt) → bool

IDLE → PHASE1(0.4) → PHASE2(0.5) → PHASE3(0.6) → PHASE4(0.3) → IDLE
                            ⑤：完成，不是状态

#10.start_restore(evt) -> bool      # timeout_closed 或非 IDLE → false 零写入；仅 IDLE 接受，不重计时
#10.on_restore_tap() -> void         # #4 锁定期间的点按转发；#10 消费（timeout_closed 时不处理）
#10.clear_fail_record(level_id) -> void  # 仅 #11 R13 合法主线 WinSettlement 调；清该关记录与新信息窗收集器
#10.RestoreState                     # 只读给 #9/#4/#7/#13；只由 #10 写
#10.timeout_closed                    # 只读给 #19/#13/#5/#4；由 R8b 写
#10.enter_timeout_closeout() -> bool  # 仅 #19 R11 调用；接管在途归位、锁输入
#10.leave_timeout_closeout() -> void  # 仅 #19 离开超时画面/开下一局前调用；解锁
~~~

`start_restore` 的接受顺序：① 若 `timeout_closed==true` → 返回 false、零写入、不重试（每日超时后迟到的事件也一样）；② 若当前不是 `IDLE` → 忽略并返回 false（告警，不重发事件）；③ 若为 `IDLE`：清本次计时；`FallFinishedEvent` 置 `PHASE1` 并冻结 `source=&"OVERLOAD"`，`RestoreTrigger` 置 `PHASE2` 并冻结 `source=&"EMPTY_SUBTREE"`；调 `#5.set_input_locked(true)`；发对应的 `RestorePhase`。接受时还从已载入的 `#6 R1 LevelDef.id` 读取当前关 id，并冻结为该次归位及后续 `RestorePhase`/`RestoreFinished`/`FailRecord` 的 `level_id`（不取运行中可变的“当前关”）。`source` 与 `level_id` 均只在此接受点按入口事件类型冻结一次，整段生命周期不变，成为 `RestoreFinished.source` 及 ⑤ 门控的唯一值；不得在 ⑤ 按 `has_new_info`、`#19.is_daily_run` 或最后收到的阶段反推。`#8` 两事件无需自带 `level_id`。

每进入一个新的 PHASE 发一次 `RestorePhase`（状态先写，再发事件）。正常归位发 P1→P2→P3→P4，各一次；空子树只发 P2→P3→P4。⑤ 的同一帧按此顺序：① 仅 `source==&"OVERLOAD"` 且 `#19.is_daily_run==false` 时写 `FailRecord`（F4）；每日只置 `has_new_info=false` 不读不写记录，空子树不写；② 写 `RestoreState = IDLE`；③ 调 `#5.set_input_locked(false)`；④ 固定同步派发 `RestoreFinished`：按 `#7 → #5 → #13` 再其余纯表现监听者的顺序调用，不依赖 Godot 信号连接顺序。监听者此时读到的是 `IDLE` 和已更新的记录。

~~~text
RestorePhase { level_id: StringName, phase: int, at_frame: int }
# phase: 1..4；只在新进入该 PHASE 的帧发一次

RestoreFinished { level_id: StringName, at_frame: int,
                  source: StringName,          # &"OVERLOAD" 或 &"EMPTY_SUBTREE"
                  has_new_info: bool,           # 只对正常入口有意义；空子树为 false
                  skipped_phase1: bool }        # 空子树 true
~~~

- `RestoreFinished` 是“已完成”的信号，**不是**给 `#5` 的复位请求；`#7` 先按快照还原并补回缺失节点，`#5` 再按 `R14` 清 `used`/`decoy_used`、删关节、置 `UNPLACED` 并清 `window_left`/`terminal_won`/`last_win`，`#13` 在它的处理里恢复 HUD 并回对局（`#13 R5`）。
- `RestorePhase` 只给 `#13/#16/#14` 用来切换表现；它们不写 `RestoreState`。
- 暂停/切后台时计时器不推进；不重发已进入过的 `RestorePhase`（见 Edge）。
- 节点实例不销毁重建；`#10` 只驱动演出时钟，不重建猴、不量位置。

### `FailRecord`（R12）

`FailRecord` 以 `level_id` 为键保存在**会话内存**里，闯关重载之外离开本关也不丢；不落盘。

~~~text
FailRecord {
  level_id: StringName
  attempt: int                         # 本关本会话已完成的正常失败归位次数（≥1）
  break_point: BreakPoint              # #8 的 {joint_id, child_id}；相等只比这两项
  first_slip_child_id: StringName      # #8 明定 == break_point.child_id 的别名；供 #14 R7
  has_new_info: bool                   # 本次 ⑤ 算出的结果（F4）
  sick_revealed: Array[StringName]     # 本次尝试窗内新发的 #14 SickRevealed 的猴 id
}
~~~

新信息窗 = 上一次本关 `RestoreFinished` 之后（首次为该会话首次载入本关后）到本次 ⑤ 之前。`#14` 的 `SickRevealed { monkey_id: StringName }` 每次尝试窗内只收一次每只猴；`#14 R5/F4` 已定义并发出该事件。`has_new_info = (没有上一条记录) ∨ (break_point 不同) ∨ (sick_revealed 非空)`。**MVP 边界**：`SickRevealed` 只由 #14 R5 发出，#14 是 Vertical Slice；MVP 内 `sick_revealed` 恒为空，`has_new_info = (无上一条记录) ∨ (break_point 不同)`，`sick_revealed` 分支等 #14 接线后启用。`first_slip_child_id` 是 `child_id` 的别名，不另算一种新信息。只有 `#19.is_daily_run==false` 时 `#10` 才把 `SickRevealed` 收进本关记录窗；每日或空子树的 `SickRevealed` 不入窗。

`attempt` 只在 `#19.is_daily_run==false` 的正常 `FallFinishedEvent` ⑤ 加一；`RestoreTrigger(EMPTY_SUBTREE)` 不进记录。重开主线本关（R1b 且 `#19.is_daily_run==false`）由本系统清该关记录；每日重载不清；开始新会话时进程内记录自然为空；普通返回/超时离场不清。**主线通关的唯一外部清除入口**是 `#11 R13` 在同一帧调 `#10.clear_fail_record(level_id)`：`#11` 在首次合法 `WinEvent` 通过 R7 幂等门并冻结有效 `WinSettlement` 后、`#12.accept_win(record)` 之前调用一次（与 `#12` 成败无关；每日不调；普通胜不调用 `#10.start_restore`，`RestoreState` 仍 `IDLE`）。

**`clear_fail_record(level_id: StringName) -> void`**：删除 `FailRecord[level_id]` 并清空本关当前尝试窗的 `sick_revealed` 收集器；无记录也清收集器且不报错（幂等 no-op）。只由 `#11 R13` 的合法主线 `WinSettlement` 冻结调用；不改 `RestoreState`、`timeout_closed`、`used`、链，不发事件，不触碰其他关卡。清除后该关下一次主线失败从 `attempt=1`、`has_new_info=true` 起算。唯一判胜裁决在 `#5 R13`。

## Formulas

所有时长单位秒（s），从 `FallFinishedEvent` 被接受的帧起算 `elapsed = 0`；`#10` 自己按帧累计，不用 `Tween` 计时。

### F1 归位总时长

~~~text
P1 = 0.4   P2 = 0.5   P3 = 0.6   P4 = 0.3
T_TOTAL = P1 + P2 + P3 + P4 = 1.8
T_EMPTY = P2 + P3 + P4 = 1.4         # 空子树跳过 ①
进入 P1 的边界：elapsed = 0
进入 P2 = P1 = 0.4；进入 P3 = 0.9；进入 P4 = 1.5；完成 = 1.8
空子树在 elapsed = 0 进入 P2，0.5→P3，1.1→P4，1.4→完成
~~~

例：正常归位在 1.5s 进入 PHASE4，1.8s 发 `RestoreFinished`；空子树在 1.4s 完成。`#5 F7` 已把归位钟与点击加速移交给本系统；这里的 F1/F3 是唯一 owner，`#5` 不再定义第二套公式；不允许在 1.8s 外另加 0.4s 的 ①。

### F2 归堆错峰

`N = FallFinishedEvent.node_ids.size()`（`#8` 的子树前序节点数，不含断点以上）；空子树 `N = 0`。`RUN_DURATION = 0.3`，`STAGGER_MAX = 0.06`。

~~~text
if N <= 1:  STAGGER = 0
else:       STAGGER = min(STAGGER_MAX, max(0, P3 - RUN_DURATION) / (N - 1))
对 i = 0..N-1：  t_start_i = i × STAGGER，  t_end_i = t_start_i + RUN_DURATION
必须满足： (N-1) × STAGGER + RUN_DURATION ≤ P3
~~~

例：N=6 → STAGGER=min(0.06, 0.3/5)=0.06，最后一只从 0.3 跑到 0.6；N=10 → 0.3/9=0.0333…，最后一只从 0.3 跑到 0.6；N=1 → 0 起跑，0.3 结束。N=0 不发跑者、不除零，③ 仍经过 0.6s。点击加速后，STAGGER 与尚未结束的 RUN 时长同样乘 F3 的 k。

### F3 点击加速

~~~text
只接受第一次 on_restore_tap（R4）；之后 k=1。
R = T_TOTAL - elapsed                      # 当前剩余；空子树把 T_TOTAL 换 1.4
R' = min(R, TAP_REMAINING)                 # TAP_REMAINING = 0.5
k = R' / R                                 # R>0；若 R<=0 已归位，不处理 tap
未完成段的“段内剩余时长”× k；后续段的全时长、STAGGER、未结束 RUN 时长也 × k
新的总完成时刻 = elapsed + R' = min(1.8, elapsed + 0.5)
~~~

例：elapsed=0.3 → R=1.5，k=0.333…，完成于 0.8；elapsed=1.0 → R=0.8，k=0.625，完成于 1.5；elapsed=1.7 → R=0.1，R'=0.1，k=1，完成仍 1.8（不拉长）。一次点击不改变当前 PHASE 的编号，也不重发已过的 PHASE 事件。

### F4 失败计数与新信息

本节只在 `#19.is_daily_run==false` 的正常 `OVERLOAD` 归位 ⑤ 执行。每日或空子树不读 `prev`、不写记录、不增 `attempt`、`has_new_info=false`；每日 `SickRevealed` 不入窗。

令 `prev` 为 ⑤ 前会话里该关的上一条 `FailRecord`（首次没有）；`cur` 为本次 `#8 BreakPoint`；`sick_revealed` 为本次新信息窗内收到的 `SickRevealed`（去重按 `monkey_id`）。

~~~text
attempt' = (prev?.attempt ?? 0) + 1
has_new_info = (prev == null)
            OR (cur != prev.break_point)
            OR (sick_revealed.size() > 0)
写入：FailRecord{attempt', break_point=cur, first_slip_child_id=cur.child_id,
                 has_new_info, sick_revealed}
~~~

例：首次失败 → attempt=1、has_new_info=true；再断同一 `{joint_id, child_id}` 且无新病猴 → attempt=2、has_new_info=false；换断点或第一次有 `SickRevealed` → true。`attempt` 以 1 起算；`#18 R7` 读 `attempt ≥ 5`。`has_new_info` 是记录值，不是拦截归位的条件。

## Edge Cases

| 情况 | 结果 |
|---|---|
| 空子树 `RestoreTrigger(EMPTY_SUBTREE)` | 从 PHASE2 起（无 ①、无 P1 事件），P2→P3→P4 共 1.4s；`skipped_phase1=true`，`source=&"EMPTY_SUBTREE"`；不写 `FailRecord`、不加 attempt。N=0 不除零。 |
| 归位中再收到 `start_restore` | `RestoreState != IDLE` → 返回 false、告警、不改计时、不重发事件。正常锁定期 `#5/#4` 也拒绝新挂载（R8）。 |
| 每日已超时后迟到 `FallFinishedEvent`/`RestoreTrigger` | `timeout_closed==true` 时 R8 入口先拒绝 `start_restore`：false 零写入、不进 PHASE、不上锁、不写 `FailRecord`、不发 `RestorePhase`/`RestoreFinished`、不重试；`RestoreState` 仍 `IDLE`。 |
| TAP 在 PHASE1/2/3/4 任意一段 | 按 F3 缩剩余；不跳段、不回卷。第二次及以后无效。TAP 在 `RestoreState==IDLE` 之后由 `#4` 按普通输入处理，`#10` 不消费。 |
| TAP 距 ⑤ 已不足 0.5s | `R' = R`、`k=1`；总完成时刻仍是原 1.8，绝不会变长。 |
| 暂停/切后台 | 计时器冻结、`elapsed` 不动；恢复后同一 PHASE 的段内余量续播，不重发已发过的 `RestorePhase`、不闪回粒子。暂停中 TAP 不消费（由暂停 UI 接管）。 |
| 恢复帧恰好跨过阶段边界 | 按实际推进的 delta 依次结算跨过的各段；一帧跨过多个边界时按进入顺序为每个新 PHASE 各发一条 `RestorePhase`，同一 PHASE 不重复；完成与事件仍按 ⑤ 顺序。 |
| 归位刚开始时已有拖拽 | 锁的上升沿（`set_input_locked(true)`）由 `#4 R9` 处理：取消拖拽、猴回原位；随后锁定。`#4 R9` 已补该条。 |
| 锁定期按下并按住到解锁之后 | 整段手势丢弃：不判点按、不进拖拽、不拾起猴；`#4` 要等全部手指抬起后才恢复新的按下。 |
| 池已经空 / 没有猴可归 | 不特判“空池”；①—④ 仍走时，③ 的 N≤1 按 F2；不弹窗、不失败面板（主断链永不走 `#11` 结算，`#13 R4`）。 |
| 栖架 n=0 | 不改任何 alpha、不发额外事件；④ 的 0.3s 仍照计时，总长不变。 |
| 归位期间 `#9` 被调用 | `RestoreState != IDLE` → `#9 R10` 返回 null，不置 `won`；`#10` 不调 `#9`。`RestoreFinished` 回 IDLE 后才开启下一尝试。 |
| 归位中“重开本关” | R1b：停钟、立即清 `RestoreState=IDLE` 与输入锁，走重载；仅主线（`#19.is_daily_run==false`）清 `FailRecord`，每日不清；**不发 `RestoreFinished`**、不把旧归位写成 attempt。 |
| 坠落/归位在途时想“退出本关” | R1c：`#5.break_pending==true` 或 `RestoreState!=IDLE` 或 `timeout_closed==true` → `#13 R9` 的退出项禁用、不响应、零写入；不切 `is_daily_run`。等 ⑤ 完成并让 `#5.break_pending=false` 后才允许普通退出；`timeout_closed` 唯一出口为 `#19 R11` 的超时面板。 |
| 通关该关（正常胜利） | `#11 R13` 在合法主线 `WinSettlement` 冻结时同帧先调 `#10.clear_fail_record(level_id)` 一次，清该关 `FailRecord` 与收集器（含 attempt 与新信息基线）；不写存档。每日 `#19.is_daily_run==true` 不调用；普通胜不调 `start_restore`，`RestoreState` 仍 `IDLE`。 |
| 连续五次失败 | `attempt` 到 5 后 `#18 R7` 才显示“换换思路”；`#10` 不额外弹窗。体检不触发（R10/Q1）。 |
| 失败后又失败且无新信息 | 照常归位、解锁，`has_new_info=false`；`#13 R14` 才可能给软提示；本系统不拦截下一次尝试。 |
| 每日挑战断链 | `#19.is_daily_run==true` 时只做归位演出与输入锁；**不读旧记录、不写 `FailRecord`、不递增 attempt、`has_new_info=false`，`SickRevealed` 不入窗**（`#19 R9/R12`）；即使与主线同 `level_id` 也不碰主线记录；`#13 R14` 不展示软提示。 |

## Dependencies

**本系统依赖（硬）**：

- `#8 断链与坠落`：`FallFinishedEvent`（含 `node_ids`，不含断点以上、`first_slip_child_id`）、`RestoreTrigger(EMPTY_SUBTREE)`；`#8 R10` 交接，① 的下沉 0.4s 由 `#10` 接演、并包含在 1.8s 里。
- `#6 关卡数据与校验`：`#6 R1` 已载入的 `LevelDef.id` 是 `start_restore` 冻结本次 `level_id` 的唯一读取源；本系统不另造 id、不重读磁盘。
- `#5 挂载状态机`：`set_input_locked(bool)`（唯一通道 `#10 R8/R8b/R1b`：R8/R8b 置位，R8 ⑤ / R8b leave / R1b 清位）、`used` 断链帧冻结与 `RestoreFinished` 后按 R14 清零（`AC16`）、锁定期拒绝转移；`#5 R14` 还清 `terminal_won`/`last_win`、删关节、把节点置 `UNPLACED` 并清 `window_left`、在同次处理中清 `break_pending`；`#5 R13` 普通判胜只冻结并转发 `WinEvent`，不调用 `#10.start_restore`、不写输入锁。R1c 只读 `#5.break_pending`。
- `#4 拖拽与吸附`：锁定期间把点按转给 `#10`、`input_locked` 上升沿取消进行中拖拽、锁定期起始的按压整段丢弃。
- `#7 猴池与翻找`：读 `RestoreState` 的 `IDLE→非 IDLE` 以记录 `Restoring`；听 `RestoreFinished` 先按 `pile_snapshot`/`shelf_snapshot` 还原池堆/栖架/槽号，再把既不在二者中的节点按 `String(id)` 升序补到 `pile_stack` 尾（`Available`）；`#7` 不重建节点。
- `#14 表情与体态`：`SickRevealed{monkey_id}`、①—④ 的体态与 `#10 R7` 的标记持续。
- `#13 HUD 与结算界面`：淡出编号/星、按 `RestorePhase` 设栖架 alpha、`RestoreFinished` 后恢复 HUD；`#13 R4` 主线不出结算。
- `#11 星级与结算`：合法主线 `WinSettlement` 冻结时同帧调 `clear_fail_record(WinEvent.level_id)`（`#11 R13`）；不读 `FailRecord` 内容。

**依赖本系统（硬）**：

- `#13 HUD 与结算界面`：`RestoreState`、`RestorePhase`、`RestoreFinished.has_new_info`、`FailRecord`（R12、`#13 R14`）；`#13 R9` 读本系统 `RestoreState` 与 `timeout_closed`、`#5.break_pending`，实际执行 `#10 R1c` 的退出禁用（因此本系统依赖其 UI 闸门）。
- `#14 表情与体态`：`R3` 的 ①—②（0.9s）时点、`R7` 的标记持续。
- `#12 存档`：`R7` 的永久标记转存时点（`#12 R8` 的永远写者；本系统不落盘）。
- `#16 音频`：`R3` 的 ①—④ 时点、`#13 R5` 的 HUD 休息期。
- `#18 进程与关卡选择`：读 `FailRecord.attempt`（5 次阈值，`#18 R7`）。
- `#19 每日挑战`：读 `#19.is_daily_run`（`#19 R12`）门控本系统 R12/F4 的记录读取、写入、attempt 与新信息窗；每日断链归位照常但不写 `FailRecord`（`#19 R9`）。
- `#6 关卡数据与校验`：`FailRecord` 作为失败方式评审的只读输入（人工，不进校验器）。
- `#9 够月判定`：`RestoreState != IDLE` ⇒ 不判胜（`#9 R10`）；本系统不读写 `won`、`window_left`。

**不消费失败数据**：`#11 星级与结算` 只调 `clear_fail_record` 清主线记录，不读 `FailRecord` 内容（失败不出 `ResultRecord`，`#11 R11`）；本系统也不写 `used`。

**跨文件同步（2026-12-21 已收口）**：`#5 R13/R14` 的入口 A/B、`terminal_won` 冻结、一次原样转发与 `RestoreFinished` 清链是权威契约；`#4 R9` 只读 `input_locked`（`#10 R8` 归位锁；`#10 R8b` 超时锁；`#10 R1b` 重载清位），上升沿取消并在 `WinEvent`/终局停止候选；`#14 R5/F4` 发 `SickRevealed{monkey_id}`；`#12 R8` 是 `sick_permanent` 唯一写者；`#7 R3/R3b` 记录 `#2` 五个位置态、持快照并在 `RestoreFinished` 还原/补齐；`#13 R5` 显式接受空子树从 `PHASE2` 起、无 `PHASE1`；`#16/#15/#11` 引用 `#5 R13` 的入口与转发。`02 §5.8.1` 的免费体检是旧概念且没有当前入口，列 Q1 待主设计裁决，不在本文件另造规则。

## Tuning Knobs

| 参数 | 默认 | 安全范围 | 影响 |
|---|---:|---|---|
| `P1_DURATION` | `0.4` s | `0.3–0.6` | ① 落水定格的演出长度；总钟随之变化；`#5 F7` 已把归位钟移交本系统，F1/F3 是唯一基线 |
| `P2_DURATION` | `0.5` s | `0.3–0.8` | ② 上岸和断点猴愧疚（`#14 R7`）的时间 |
| `P3_DURATION` | `0.6` s | `0.5–0.9` | ③ 归堆窗口；必须 ≥ `RUN_DURATION`，STAGGER 在此窗内分配 |
| `P4_DURATION` | `0.3` s | `0.2–0.5` | ④ 栖架回复实体、归架表现 |
| `TAP_REMAINING` | `0.5` s | `0.3–0.8` | 点击后剩余总时长；>当前剩余时按 F3 不拉长 |
| `RUN_DURATION` | `0.3` s | `0.15–0.3` | 单只猴跑回猴山一次；不得大于 P3 |
| `STAGGER_MAX` | `0.06` s | `0–0.10` | 归堆错峰上限；F2 还会按 N 收紧 |
| `SHELF_ALPHA` | `0.45` | `0.3–0.6` | ①—③ 栖架 mono alpha；④ 起由 `#13` 恢复到 1 |

四段默认和固定为 1.8s（`02 §5.8.1`；`#5 F7` 已指向本系统 F1/F3）；改任一段必须同步总钟，不可只改单边。`CHECKUP_AFTER` 不在本版旋钮中（R10/Q1）。

## Acceptance Criteria

1. **GIVEN** 正常 `FallFinishedEvent` 在帧 f 被接续，**WHEN** 从 f 计时，**THEN** 归位从 `PHASE1` 起，按 0.4/0.5/0.6/0.3 进入四段，在 1.8s（±1 帧）写回 `IDLE` 并发一次 `RestoreFinished`；从 `BreakEvent` 到 f 不启动归位钟。
2. **GIVEN** 正常归位刚被接受，**WHEN** 同帧读 `#5` 的输入锁，**THEN** 已是 true（由 `#10` 置位）；从 `BreakEvent` 到 `start_restore` 前，`#10` 从未调 `set_input_locked`；⑤ 帧读为 false。
3. **GIVEN** 空子树 `RestoreTrigger`，**WHEN** 接续，**THEN** 不进入 PHASE1、不发 P1 事件，按 0.5/0.6/0.3 在 1.4s 完成；`skipped_phase1=true`、`source=&"EMPTY_SUBTREE"`，不写 `FailRecord`。
4. **GIVEN** 正常归位，**WHEN** 逐帧记 `RestorePhase`，**THEN** P1/P2/P3/P4 各一次且恰在状态进入的帧发出；`RestoreState` 由 `#10` 独占写，从不写任何 `ChainNode.state`。
5. **GIVEN** `elapsed=0.3s` 归位中第一次 TAP，**WHEN** 处理，**THEN** `R=1.5 → R'=0.5, k=1/3`，总完成于 0.8s，未完成的各段（含未结束 RUN/STAGGER）都按同一 k 缩短，不跳段。
6. **GIVEN** `elapsed=1.0s` 第一次 TAP，**WHEN** 处理，**THEN** 总完成于 1.5s，`k=0.625`；**GIVEN** `elapsed=1.7s` TAP，**THEN** `R'=0.1, k=1`，完成仍是 1.8s（不会被拉长）。
7. **GIVEN** 已接受过一次 TAP，**WHEN** 再 TAP 任意次，**THEN** 后续 k=1、不重算；TAP 不会重发已过的 `RestorePhase`。
8. **GIVEN** N=6 或 N=10 的 `node_ids`，**WHEN** P3 开始，**THEN** STAGGER 分别 0.06 / 0.0333…，最后一只在 0.6s 前跑完；(N−1)×STAGGER+RUN_DURATION ≤ P3。
9. **GIVEN** 空子树 N=0，**WHEN** 进 P3，**THEN** 不除零、无跑者、P3 仍 0.6s，总长 1.4s（无 PHASE1）；不生成 `FailRecord`。
10. **GIVEN** 归位从某个 PHASE 开始锁定，**WHEN** 玩家按下并一直按到 ⑤ 解锁之后，**THEN** `#4` 丢弃整段手势，不拾起猴、不判点按。**GIVEN** 归位开始时正在拖，**WHEN** 锁上升沿，**THEN** `#4` 取消该拖拽并回原位（`#4 R9` 已同步）。
11. **GIVEN** 断链帧 `used=5`，**WHEN** 归位的任意段查 `used`，**THEN** 读到 5；**WHEN** ⑤ 发 `RestoreFinished` 后，**THEN** `#5` 将其清 0。`#10` 不直接写 `used`。
12. **GIVEN** 栖架 n=4 且 `SHELF_ALPHA=0.45`，**WHEN** 归位 P1—P3，**THEN** 4 只的视觉 alpha=.45，位置不变；进入 P4 时 `#13` 收到 `RestorePhase(4)` 并开始/完成恢复到 1，`RestoreFinished` 帧 alpha=1。
13. **GIVEN** 暂停或切后台，**WHEN** 恢复，**THEN** 计时在暂停期间不推进、恢复后从同段余量续跑，不重发已进入过的 `RestorePhase`；暂停中 TAP 不被 `#10` 消费。
14. **GIVEN** 任意 PHASE 中执行 `#13 R9` 重开本关，**WHEN** 重载，**THEN** `RestoreState` 当场清回 `IDLE`、输入锁为 false、不发 `RestoreFinished`，随即调 `#5.reset_attempt()` 与 `#7.reset_attempt()`（版本 +1、旧关节/链态清空、`snapshots_frozen=false`/`drag_origin` 清空）并按 JSON 重建猴池；若 `#19.is_daily_run==false`，该关 `FailRecord` 被清空，之后首次主线正常失败 attempt=1 且 `has_new_info=true`；若 `#19.is_daily_run==true`，重置链/池/输入照常，但主线 `FailRecord` 逐字段不变（每日重载不读不写）。
15. **GIVEN** `#19.is_daily_run==false` 的正常归位第 1 次，**WHEN** ⑤ 提交记录，**THEN** attempt=1、has_new_info=true；**GIVEN** 第 2 次断同 `{joint_id,child_id}` 且无 SickRevealed，**THEN** attempt=2、has_new_info=false；**GIVEN** 第 3 次断点不同，**THEN** has_new_info=true；**GIVEN** 断点相同但此前收到 `SickRevealed`，**THEN** has_new_info=true。
16. **GIVEN** `#19.is_daily_run==true` 的每日挑战断链（即使与主线同 `level_id`），**WHEN** 正常归位完成，**THEN** 演出/解锁照常、`RestoreFinished.has_new_info=false`；不读/不写 `FailRecord`、attempt 不变、`SickRevealed` 不入窗，主关卡已有记录不被覆盖或读取；每日重载本关（R1b）也只清本局状态，不读不写/不清主线 `FailRecord`。
17. **GIVEN** 主线同关连续 5 次正常失败（不重开），**WHEN** 第 5 次 ⑤ 完成，**THEN** `FailRecord.attempt == 5`，`#18 R7` 可读到阈值；该关主线通关时 `#11 R13` 调 `clear_fail_record(level_id)` 清空，重开本关（R1b）也清，开始新会话时进程内记录自然为空。
18. **GIVEN** 归位期间有任意调用 `#9` 的机会，**WHEN** `RestoreState != IDLE`，**THEN** `#9 R10` 返回 null；`#10` 不调用 `evaluate_all`、`check` 或写 `won`。
19. **GIVEN** 任一正常或空子树归位完成，**WHEN** ⑤ 之后读状态，**THEN** `#10` 不写任何 `ChainNode.state`（特别不写 `Restoring`）、不直接改池/栖架、不写存档；病猴标记在 ⑤ 后仍由 `#14` 保留。
20. **GIVEN** 第 3 次失败（或任意多次），**WHEN** ⑤ 完成，**THEN** `#10` 不产体检标记、不产生 `checkup` 请求、不占用 `#20` 配额（R10/Q1 的未决）。
21. **GIVEN** 普通成功提交同帧由 `#5 R13` 入口 A 调 `#9.check` 并返回 `WinEvent`，**WHEN** 冻结发生，**THEN** `#10.start_restore` 未被调用、`RestoreState` 仍 `IDLE`、`#10` 不调 `set_input_locked`、不写 `used`/关节/节点；`#5` 原样转发 `WinEvent` 一次给 `#4/#11/#13`，`#8` 永不接收。
22. **GIVEN** ⑤ 发 `RestoreFinished` 且 `RestoreState` 已 `IDLE`，**WHEN** `#10` 按 `#7 → #5 → #13 → 其余纯表现` 的固定同步顺序派发，**THEN** `#7` 先按 `pile_snapshot`/`shelf_snapshot` 还原并把既不在快照中的节点按 `String(id)` 升序补到 `pile_stack` 尾（`Available`）；`#5 R14` 再清 `used`/`decoy_used`、删所有关节（含 `BROKEN`）及 `supporter`/`parent_joint`、全部 `ChainNode.state=UNPLACED`、`window_left=0`、`terminal_won=false`/`last_win=null`；`#10` 只发信号、不写池/架/节点态。
23. **GIVEN** 每日超时已 `timeout_closed=true` 且 `RestoreState=IDLE`，**WHEN** 迟到的 `FallFinishedEvent` 或 `RestoreTrigger` 到达并调用 `start_restore`，**THEN** 返回 false、零写入、不上锁、不进入 PHASE、不写 `FailRecord`、不发 `RestorePhase`/`RestoreFinished`、不重试。
24. **GIVEN** 主线某关 `FailRecord.attempt=3` 且有已收的 `SickRevealed`，**WHEN** `#11 R13` 取得合法主线 `WinSettlement`（`#19.is_daily_run==false`），**THEN** 同帧在 `#12.accept_win(record)` 前调用 `#10.clear_fail_record(level_id)` 一次；该关记录与新信息窗收集器清空且不影响其他关；无论 `#12` 只读还是接受，下一次主线正常失败 `attempt=1`、`has_new_info=true`；每日不调用此清除。
25. **GIVEN** `start_restore` 在 `IDLE` 接受一个 `FallFinishedEvent`，**WHEN** 逐段到 ⑤ 并检查 `RestoreFinished`，**THEN** `source==&"OVERLOAD"` 且在本段生命周期内不变；**GIVEN** 接受的是 `RestoreTrigger(EMPTY_SUBTREE)`，**THEN** `source==&"EMPTY_SUBTREE"`、`skipped_phase1=true`；两者不能用 `has_new_info` 或当时的 `#19.is_daily_run` 反推 `source`。
26. **GIVEN** 每日或主线坠落中 `#5.break_pending==true`，或归位中 `RestoreState!=IDLE`，或 `timeout_closed==true`，**WHEN** 玩家从 `#13 R9` 暂停菜单点「退出本关」（timeout_closed 时不存在该菜单），**THEN** 该项禁用、不响应、零写入，`#19.is_daily_run` 不翻回主线；**WHEN** 归位完成使 `break_pending==false` 且 `RestoreState==IDLE`、`timeout_closed==false` 后正常退出，**THEN** 允许退出、不调用 `start_restore` 或 `clear_fail_record`，已完成的主线 `FailRecord` 保留。**GIVEN** 每日胜利结算处于 `terminal_won==true` 且上述三个条件全成立，**WHEN** 点 `#13 R3` 的「回主菜单」进入主菜单，**THEN** 该普通离场可发生，`#19` 在开始主线前把 `is_daily_run` 置 false；不调用 `start_restore` 或 `clear_fail_record`。

## Open Questions

| ID | 问题 | 状态 | 负责人 | 目标 |
|---|---|---|---|---|
| Q1 | `02 §5.8.1` 的第 3 次失败免费体检与 `11.2` 的配额仍存在，但现行 `#13` 无呈现入口、`#14` 无体检规则、`#20` 只有体检包；`#10 R10` 已撤回旧规则。体检是否回归、由谁拥有？ | 未决（阻塞实现完整规则） | 主设计师 | #10 下一版前 |
| Q2 | 点击加速到 0.5s 时，④ 的 0.3s 按 k 缩到约 0.083s（如 0.5/1.8），栖架半透明→实体的过渡是否够快？ | 待定 | 技术美术 / #13 | 首次真机测试后 |
| Q3 | `02 §5.8.1` 说“水里聋猴互看”，`#14` 当前没有这一条体态；是否要独立演出预算？ | 待定 | 主设计师 / #14 | 原型后 |
| Q4 | 断链帧的池堆/栖架基准由 `#7` 哪里持有、叫什么（旧 `03 §6.5` 已 superseded）？ | 已决（2026-12-21）：`#7` 自持 `pile_snapshot`/`shelf_snapshot` 并在 `RestoreFinished` 还原；`#10` 不定义字段 | #7 / 03 | 已关闭 |

## 相关文档

- `docs/game-design/02-设计方案.md` §5.8（失败规则）、§5.8.1（归位五段/新信息/体检）、§5.9.2、§11.2（体检与广告配额）
- `docs/game-design/03-Godot技术方案.md` §6.2（断裂时序）、§6.5（已标 superseded）、§9.1（旧 `pile_snapshot`）
- `design/gdd/chain-break-and-fall.md`（`#8` `FallFinishedEvent` / `RestoreTrigger` / `node_ids` / `R10`）
- `design/gdd/mounting-state-machine.md`（`used` 冻结 `AC16`、`set_input_locked`、`R8`；`R13` A/B 入口 + `terminal_won` 转发一次；`R14` 复位；`F7` 已移交本系统）
- `design/gdd/monkey-pool.md`（`#7` 断前还原与栖架挑选）
- `design/gdd/hud-and-results.md`（`#13 R4/R5/R6/R9/R14/R15`）
- `design/gdd/expression-and-posture.md`（`#14 R5/R7/R8`、F4）
- `design/gdd/save-and-data-safety.md`（`#12 R8`、`R3`、`R11`）
- `design/gdd/moon-reach.md`（`#9 R10` `RestoreState != IDLE` 不判胜）
- `design/gdd/audio-system.md`、`design/gdd/acts-and-progress.md`、`design/gdd/daily-challenge.md`（跨系统时点与不写每日纪录）
