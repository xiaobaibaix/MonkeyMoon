# ADR-0006: Attempt Lifecycle Gates, Win Settlement and Failure-Data Clear

## Status

Accepted

> **ADR-0015 已接受（2026-12-22）的局部取代：** 只有入口 A 移到实时成功提交的调用栈：commit 写完全部状态、`chain_version += 1` 并同栈 `evaluate_all` 后，立即同步 `#9.check(now_frame)`；若得 WinEvent 则在返回前置 `terminal_won/last_win` 并原样转发，未来 tick 的 B 不再运行。实时成功提交没有 WinEvent 时，下一 fixed tick 仍可运行 B。入口 B、#19 时间槽、#10.tick_restore 与 ⑤ 的 #7→#5→#13 固定派发仍是 logical_tick 的固定步骤；logical_tick 不再有输入段或 pointer FIFO。`AttemptCoordinator.observe_input_lock()` 在每个可改锁步骤后同栈采样（含 #19 超时、#8 start_restore、#10 ⑤/leave 与 handle intent），锁上升沿同 tick 取消 #4 手势；锁期点按只由 #4 验证并转送 #10.on_restore_tap。以下所有把入口 A 固定在 logical_tick/同 tick 输入段的规范句只在该范围被取代（含 Summary、Constraints、时间表第 1 步、Key Interfaces logical_tick/check_win_a、Guidelines 2/3、VC-6.2/VC-6.15）；其余决定不变。

## Date

2026-12-21

## Last Verified

2026-12-21 — 对照已批准 GDD #5/#6/#8/#9/#10/#11/#12/#13 与 Draft #19 的边界、`docs/architecture/architecture.md`、ADR-0001/0002/0003、`docs/engine-reference/godot/VERSION.md` 及 `docs/engine-reference/godot/probes/4.7.1/RESULTS.md` §1；lean 自查，未经专家代理复核；用户明确接受本 ADR 为 Accepted（ask_user_question `accept-adr-0004-0007-2026-12-21`，选择“接受 ADR-0004–0007 为 Accepted，并继续 /architecture-review”）。

## Decision Makers

- 主代理（lean 起草；未经专家签核）
- TD-ADR — skipped — lean mode
- Engine specialist validation — skipped — lean mode

## Summary

一次尝试能否结束、以什么顺序结束，只由一组冻结谓词、唯一判胜入口和固定同步派发决定：`#5` 在 R13 入口 A（成功提交）优先于入口 B（窗口归零）调用 `#9.check(now_frame)`，任何 `WinEvent` 都先使 `terminal_won`/`last_win` 成立，再由 `#11` 冻结 `WinSettlement`；`#10` 只从 #8 的触水交接接受归位。本 ADR 把 `frozen := terminal_won ∨ break_pending ∨ timeout_closed ∨ input_locked`、同 tick 的胜/断/超时互斥、`start_restore` 的拒绝与冻结、⑤ 的 `FailRecord → IDLE → unlock → RestoreFinished(#7→#5→#13→FX)`、`#11 R13` 的 `clear_fail_record → #12.accept_win`、`WIN_FX_DONE` 前的 `finalize_win` 以及所有 reset/exit 调用点钉在 ADR-0001 的 `logical_tick(t)` 全序上，并保留 `ModePort.is_daily_run()` 的常量 false 边界。

## Engine Compatibility

| 字段 | 内容 |
|---|---|
| Engine | Godot 4.7.1；GDScript 4；Compatibility |
| Domain | Attempt lifecycle gates, same-tick win/break/timeout ordering, win settlement and in-memory failure-data lifetime（纯逻辑/状态机，不新增物理 API） |
| Knowledge Risk | **LOW** for this ADR 的 GDScript 状态、标志与调用顺序（无新引擎 API）。**HIGH** for 任何把 4.7.1 的 timing/pause 行为当作已校对事实的假设：`VERSION.md` 将 4.5–4.7 标为 post-cutoff；本 ADR 只沿用 ADR-0001 与 4.7.1 探针 §1 的 host 120 Hz 观察，不重新承诺该类 API。 |
| References Consulted | GDD #5 R8/R13/R14、#6 R1/D3、#8 R10/R13、#9 R2/R5/R6/R10、#10 R1/R1b/R1c/R8/R8b/R12/R13、#11 R2/R5/R6/R7/R12/R13、#12 R2/R6/R13/R15、#13 R4/R5/R9/R14、#19 R11/R12（仅边界）；`docs/engine-reference/godot/VERSION.md`；`docs/engine-reference/godot/probes/4.7.1/RESULTS.md` §1；`docs/architecture/architecture.md` §Module Ownership、§API Boundaries、§6.3；ADR-0001、ADR-0002、ADR-0003 |
| Post-Cutoff APIs Used | None — 不使用 4.5–4.7 新 API；实现只用 GDScript 的整数、布尔、字典与只读 DTO。`_physics_process(delta)` 的 120 Hz host 计时只沿用探针 §1 的观察，属于 ADR-0001。 |
| Verification Required | 只做逻辑验证：按本 ADR 的 Validation Criteria 建 headless 调用序 golden（`frozen` 真值表、A/B 同 tick 竞争、R8 排序、⑤ 的固定派发、`clear_fail_record → accept_win` 顺序、超时接管、退出闸门）。不把任何 4.7.1 API 写作已测；若实现引入 signal/Tween/await 自动顺序，该实现不合规，应重构后重测。 |

## ADR Dependencies

| 类型 | 值 |
|---|---|
| **Depends On** | ADR-0001（60 Hz `logical_tick(t)` 全序、`TICK_MAX_STEPS=4`、同步调用栈与子刻）；ADR-0002（唯一 writer、只读 DTO、拒绝零写入）；ADR-0003（#9 判定所用坐标与端口的几何权威；本 ADR 不重算 `p_reach`） |
| **Enables** | ADR-0004（#6 装载的 `LevelDef.id/optimal/pool` 作为只读输入）、ADR-0005（`#12.accept_win`/`finalize_win` 的持久化事务）、ADR-0007（#4/#13/FX 消费 `WinEvent`、`RestorePhase`、`RestoreFinished`、`WIN_FX_DONE`）、ADR-0009（生命周期 golden 与调用顺序测试） |
| **Blocks** | 用 signal 连接顺序、Node 顺序、`call_deferred` 或 Tween 决定 lifecycle 顺序；把 `frozen` 拆成各系统各一份；在 `#11`/`#13` 里写 FailRecord 或直接清；直接调 `#9.reset_attempt()`；MVP 删除 `ModePort.is_daily_run`、#19 时间槽或超时 API；`#12.accept_win` 返回之后才决定是否 `clear_fail_record` |
| **Ordering Note** | 先有 0001（时间源与顺序表）与 0002（写权）才可执行；本 ADR 已由用户明确接受为 Accepted（ask_user_question `accept-adr-0004-0007-2026-12-21`），并按 ADR-0015 局部取代入口 A。可与 0004/0005/0007/0009 并行；存储字节/原子性归 ADR-0005，测试 runner 归 ADR-0009。 |

## Context

### Problem Statement

已批准的 #5/#10/#11/#12/#13 分别描述了同一个尝试的相邻瞬间：一次成功提交可能同时让某个窗口归零；一次窗口归零可能同时出现多个候选；#19 的超时可能和 #10 归位 ⑤ 在同一 tick 到期；而胜利结算又会同时触碰 #10 的 FailRecord 与 #12 的 pending。若把这些规则留给各 controller 各算一遍，或用 Godot signal、Tween、节点顺序把事件串起来，`frozen`、胜优先和 ⑤ 的固定派发就会随连接与帧调度漂移：可能出现胜后仍发 BreakEvent、同 tick 两个断链、`RestoreFinished` 先于 #7 还原快照、或在 `#12` 为 READ_ONLY 时留下本应被胜利清除的 FailRecord。本 ADR 为这些同帧、同一尝试生命周期内的 gate 指定一个不可重排的调用表与唯一写者，不重定义 GDD 的公式。

### Constraints

- 时间与顺序来自 ADR-0001：120 Hz physics host → 60 Hz 逻辑 tick，`TICK_MAX_STEPS=4`；按 ADR-0015，fixed tick 为 `#5.tick_windows(t)`（入口 B）→ 本 tick 的 #8 断链/坠落交接 → `#19` 时间槽 → 若本 tick 之前已在归位则 `#10.tick_restore(t)` → 只读 `TickReport`；成功提交的入口 A 在主机实时提交调用栈内同步完成，不在 logical_tick 输入段。本 ADR 不改这些数值，不重排 fixed tick 的其它步骤。
- `frozen := terminal_won ∨ break_pending ∨ timeout_closed ∨ input_locked` 是 #5 的唯一冻结谓词。写者：`terminal_won`/`last_win`/`break_pending` 属 #5；`timeout_closed` 属 #10（只由 #19 的调用改变）；`input_locked` 由 #5 接收，唯一写入口是 `#10` → `#5.set_input_locked(bool)`。
- 唯一判胜在 #5 R13 的入口 A/B 调 `#9.check(now_frame)`；#9 是只读几何谓词，不写玩法状态。#5 是唯一可置 `terminal_won`/`last_win` 的 owner。`won` latch 归 #9，只由 `#9.reset_attempt()` 清；#5 在 R14 或 `reset_attempt()` 中各调它一次；其它系统不得直接调 #9。
- 唯一归位 owner 是 #10：`RestoreState`、`elapsed`、冻结的 `source`/`level_id`、`timeout_closed`、`FailRecord` 都归 #10；#10 是唯一调用 `#5.set_input_locked(bool)` 的模块。接受归位时冻结 `level_id` 与 `source`；不得读可变的“当前关”。
- #11 是 `WinSettlement` 的唯一 owner；`ResultRecord` 在判胜帧一次算出并冻结后不可变；#11 只用 `WinEvent.used`/`decoy_used` 快照与 #6 的 `optimal`/`pool`，不读 #5 的实时计数。
- `SaveStore`（#12）是唯一写盘者；#11 只触发 `accept_win(record)` / `finalize_win(record)`，不重试，也不把写入结果当作 UI 数据源。
- `FailRecord` 是 #10 的会话内存（不落盘）；唯一外部清除入口是 #11 R13 的 `#10.clear_fail_record(level_id)`。
- `#19` 的 `is_daily_run` 是进程内 bool（初值 false，唯一写者 #19）。MVP 中 `ModePort.is_daily_run() -> bool` 是常量 false：保留 #19 时间槽与 #10 的 `enter_timeout_closeout`/`leave_timeout_closeout` 接口，但 MVP 不调用 `enter_timeout_closeout`、不伪造 timeout。
- 关键顺序不得依赖 Godot signal 连接顺序、Node 顺序、`call_deferred` 或 Tween。事件是当前调用栈完成后的只读 DTO；同帧要求由 `AttemptCoordinator` 持有显式调用。
- 比较与 tie-break 用整型：`window_left` 为 tick 数，候选全序为 `(window_left 升序, depth 升序, String(joint.id) 升序)`；归位 elapsed 用 ADR-0001 的 1/600 s 子刻。本 ADR 不新增物理 API，不改 #6 `LevelDef` 或 #11 的星级 F1/F2。

### Requirements

- [ADR-0015] 成功提交触发的入口 A 在提交调用栈同步裁决，若拿到 `WinEvent` 立即写 `terminal_won`/`last_win`，之后（含下一次 fixed tick 的入口 B）不再断链、不再改窗口/`used`/supporter，不再接受提交；若 A 返回 null，下一次 fixed tick 的入口 B 仍可按原规则判胜。普通胜不调用 `start_restore`、不置输入锁。
- 同 tick 多个窗口归零时按 `(window_left 升序, depth 升序, String(joint.id) 升序)` 只选第一个；写 `BROKEN`/发 `BreakEvent` 之前先置 `break_pending`；未选中的候选保持 STRAINING，窗口不重置。`break_pending` 不是输入锁。
- `start_restore` 必须按 ① `timeout_closed` → false 零写、② 非 `IDLE` → false 告警、③ `IDLE` 接受 的顺序；接受时冻结 `level_id`/`source`、上锁、先写状态再发 `RestorePhase`；本 tick 新接受的归位 `elapsed=0`，不推进。
- 归位 ⑤ 必须在一个调用栈内按 ① 主线 `OVERLOAD` 写 FailRecord → ② `RestoreState=IDLE` → ③ `set_input_locked(false)` → ④ 同步 `RestoreFinished`：#7 → #5 → #13 → 其余纯表现；不能少一步或改序。
- 重开（#10 R1b）与超时离场都不发 `RestoreFinished`；各自清 #10 状态后按 `#5.reset_attempt()` → `#7.reset_attempt()` 顺序；外部 reset 只允许 #10 R1b 与 #19 R11。
- 退出闸门精确等于 `break_pending==false ∧ RestoreState==IDLE ∧ timeout_closed==false`；禁用时零写入；允许退出时不得调 `start_restore` / `clear_fail_record`，FailRecord 原样保留。
- 仅当 #11 收到首个通过 R7 幂等门、通过 R5 校验并冻结出有效 `WinSettlement` 的主线 `WinEvent`（`is_daily_run==false`）时，同帧先 `#10.clear_fail_record(WinEvent.level_id)` 一次，再 `#12.accept_win(record)`；#12 的 READ_ONLY/IO 结果不改变这次调用。重复、脏数据、每日都不调。
- `FailRecord` 只在 ⑤ 的主线 `OVERLOAD` 写且只在此时 `attempt` 加一；`finalize_win` 在 `WIN_FX_DONE` 前调一次，不等 ack。
- `timeout_closed` 时：#5 窗口/提交全部冻结（`frozen`），迟到的 `start_restore` 返回 false 零写；#19 时间槽先于 #10 推进，超时与 ⑤ 同 tick 到期时 #19 接管，⑤ 不发生；`TimeoutSnapshot.used` 取丢弃前最后值。
- `is_daily_run` 的只读点为 #10 R1b/R12/F4、#11 R13、#13 R14；MVP 不写每日数据、不删 `ModePort.is_daily_run()` 接口。

## Decision

### Architecture Diagram

```text
ADR-0001 的 logical_tick(t)（本 ADR 不重排，只标 lifecycle 落点）
  1 [ADR-0015：无输入段/pointer FIFO；成功提交的入口 A 已在实时提交调用栈内完成；本 tick 从步骤 2 起]
                   └ WinEvent → terminal_won=true, last_win=e；同帧同一对象转发 #4→#11→#13（#8 永不接收）
  2 #5.tick_windows(t)：窗口段 → 入口 B → #9.check(now_frame)
                   ├ WinEvent → 同上（不再发 BreakEvent、不再改窗口/used/supporter）
                   └ null → 先置 break_pending → R8 全序只断第一个 → BreakEvent
  3 BreakEvent → #8.on_break(evt) → #8.tick_fall(t)
                   触水：同帧先 #10.start_restore(evt) 再 FallFinishedEvent；空子树用 RestoreTrigger(EMPTY_SUBTREE) 同入口
  4 #19 时间槽（#5 R13 A/B 之后、#10 推进之前；MVP 空操作）
                   有新胜 → 由 #19 记账并停表；否则超时 → 同帧 #10.enter_timeout_closeout()
  5 若本 tick 之前已在归位：#10.tick_restore(t)   （本 tick 新接受的 elapsed=0，不推进）
                   ⑤：仅主线 OVERLOAD 写 FailRecord → RestoreState=IDLE → #5.set_input_locked(false)
                       → 显式同步 RestoreFinished：#7 → #5(R14 + #9.reset_attempt) → #13 → 其他纯表现
  6 发布只读 TickReport
```

```text
#5 R13 入口 A/B 的 WinEvent e ──原样同一对象、每尝试一次──▶ #11.on_win(e)
    1. R7：同 (level_id,t) 已见 → 返回 null（不 clear、不 accept）
    2. R5：脏数据 → 告警，返回 null（不生成 settlement、不写盘、不得给 3★）
    3. F1/F2 → ResultRecord → 冻结 WinSettlement
    4. R13：is_daily_run==false → #10.clear_fail_record(e.level_id)      [accept 前、同帧、一次]
    5. #12.accept_win(record)                                            [同帧；返回状态不门控]
  ... WIN_FX_DONE → #11.on_win_fx_done() → 先 #12.finalize_win(record) 一次，再发 WIN_FX_DONE；不等 ack
```

```text
重开本关（#10 R1b；不是归位）
  #10：清 RestoreState / 计时 / 输入锁；不发 RestoreFinished；仅主线清本关 FailRecord
  然后恰为：#5.reset_attempt() → #7.reset_attempt()

#19 R11 超时离场
  #10.enter_timeout_closeout() → 停归位、RestoreState=IDLE、无事件、set_input_locked(true)
  … TIMEOUT_CLOSEOUT（1.0s，非 MVP）→ 回主菜单 → #10.leave_timeout_closeout() → #5.reset_attempt() → #7.reset_attempt()
  （#19 最后才可在安全态把 is_daily_run 置 false；MVP 永不执行此路径）

退出本关（#13 R9 / #10 R1c）：仅当 !break_pending ∧ RestoreState==IDLE ∧ !timeout_closed → 允许；
     三者任一真 → 按钮禁用、不响应、零写入；允许退出也不调 start_restore / clear_fail_record。
```

### 同 tick 裁决优先级

| 同 tick 竞争 | 裁决 | 不发生的路径 |
|---|---|---|
| 入口 A 胜 vs 入口 B 窗口归零 | A 的 `WinEvent` 优先，立即 terminal 冻结 | 入口 B、断链、窗口/`used`/supporter 写 |
| 入口 B 胜 vs 入口 B 断链 | `WinEvent` → `terminal_won`/`last_win` | `BROKEN` / `BreakEvent` |
| 入口 B 多个 `window_left` 归零 | 按 `(window_left, depth, String(joint.id))` 只断第一个 | 其余候选的 `BROKEN`、窗口重置 |
| 本 tick 新胜 vs #19 超时 | 新胜由 #19 记账并停表 | `enter_timeout_closeout` |
| #19 超时 vs #10 ⑤ 同 tick 到期 | #19 在时间槽先 `enter_timeout_closeout()`；⑤ 不发生 | FailRecord / RestoreFinished / #7→#5→#13 |
| `timeout_closed` vs 迟到 `start_restore` | 返回 false，零写 | 改 `RestoreState`、上锁、`RestorePhase` |
| `frozen==true` vs 拾取/提交/判胜 | `can_pick=false`；`commit_check` reason=`TERMINAL`；入口 A/B 不调 `#9.check` | 任何状态写入 |

### Ownership Matrix

| 状态/旗标 | 唯一写者 | 允许的入口（本 ADR 钉住） |
|---|---|---|
| `ChainNode.state`、`Joint.state`、`window_left`、`chain_version`、`used`、`decoy_used`、`terminal_won`、`last_win`、`break_pending` | #5 `MountingController` | commit、detach_tip、托举、R8 断链、R14 / `reset_attempt`；#5 之外的模块只读 |
| `input_locked`（#5 接收并纳入 frozen） | #10 `RestoreController` → `#5.set_input_locked(bool)`（唯一 setter） | #10：接受归位 true（R8）；⑤ false；R1b false；`enter_timeout_closeout` true；`leave_timeout_closeout` false |
| `RestoreState`、`elapsed`、冻结的 `source`/`level_id`、`timeout_closed`、`FailRecord`（含当前尝试窗 `sick_revealed`） | #10 `RestoreController` | `start_restore`、`tick_restore`、`on_restore_tap`、`reset_attempt_for_reload`、`enter/leave_timeout_closeout`；`clear_fail_record` 只由 #11 R13 调；其余只读 |
| `won` latch（#9） | #9 `MoonReach` | `#9.check` 置位；只被 #5 的 R14 / `reset_attempt()` 触发的 `#9.reset_attempt()` 清一次；其它系统不得直接调 |
| `active_settlement`、幂等 gate、冻结的 `ResultRecord` | #11 `WinResults` | `on_win`（首个合法 WinEvent）；`on_win_fx_done`；不在别处重算/改写 |
| `pending`、`last_finalized_win`、`run_id`、内存文档、磁盘 | #12 `SaveStore` | 只经 Load/Save API；`accept_win` / `finalize_win` 由 #11 触发 |
| `is_daily_run` | #19（#19 R12）；MVP 的 `ModePort.is_daily_run()` 恒返回 false | 只读消费者 #10/#11/#13；MVP 不调用 `enter_timeout_closeout` |

### Key Interfaces

| 名称 | 约定 |
|---|---|
| `AttemptCoordinator.logical_tick(t) -> TickReport` | 唯一持有 fixed tick 时间表：`#5.tick_windows(t)`（B）、#8 交接、#19 时间槽、`#10.tick_restore(t)`，再发只读 `TickReport`。不靠信号连接或 Node 顺序；本 tick 新接受的归位 `elapsed=0` 不推进。实时 `on_pointer(event)` 的成功提交入口 A 不在本方法内（ADR-0015）。 |
| `MountingController.can_pick(node)`、`commit_check(parent, piece, port, replacing_joint = null) -> CommitResult` | 是否拾取/是否可提交都必须读同一个 frozen 谓词；frozen 时 `can_pick=false`、`commit_check` 返回 `{ok:false, reason:TERMINAL}`。`commit_check` 是最终判据（#5 R11b），不得私设第二道 gate。 |
| `MountingController.check_win_a(tick) -> WinEvent\|null`、`check_win_b(tick) -> WinEvent\|null` | GDD 的 `#9.check(now_frame)` 的两个实现入口（architecture §API Boundaries 名称，GDD R13 只规定时机）。A（ADR-0015：实时成功提交栈）：成功提交写完全部状态、`chain_version += 1` 且 `evaluate_all` 完成后；B（fixed tick）：任一 `window_left` 归零、写 `BROKEN`/`BreakEvent` 前。只有 `frozen==false` 才调；A 若返回 WinEvent，后续任何 tick 不再做 B；A 返回 null 时下一 fixed tick 仍可做 B。 |
| `MountingController.tick_windows(tick)` | 窗口段；判定本 tick 归零候选，按 R8 全序只选第一个；`break_pending=true` 先于任何 `BROKEN` 写入与 `BreakEvent`；至多一个 `BreakEvent`。已 `terminal_won` 或 `timeout_closed` 时零写入、无事件。 |
| `MountingController.set_input_locked(locked: bool)` | 只有 #10 可调；把 `input_locked` 合入同一 frozen 谓词。不维护锁计数；#10 R8b 规定 `enter_timeout_closeout` 无论是否已锁都调用一次 `true`。 |
| `MountingController.reset_attempt()` | 外部入口仅 #10 R1b 与 #19 R11。按 #5 R14 清 `used`/`decoy_used`=0、删全部 Joint（含 BROKEN）/supporter/parent_joint、全部 `ChainNode.state=UNPLACED`、`window_left=0`、清 `terminal_won`/`last_win`/`break_pending`、`chain_version += 1`，同处理内调 `#9.reset_attempt()` 一次；不写 #7 的位置态、不清 `timeout_closed`、不调 `set_input_locked`、不调 `#7.reset_attempt()`。收到 `RestoreFinished` 的 R14 走同一复位体，但不是这个外部入口。 |
| `MonkeyPoolState.reset_attempt()` | 外部入口仅 #10 R1b 与 #19 R11（或 #10 在 R1b 中的显式调用）。还原顺序以 #5 R14 为准：先恢复 `pile_snapshot`/`shelf_snapshot` 成员与槽号，再把既不在两者中的节点按 `String(id)` 升序 append 到 `pile_stack` 尾（Available）。#5 永远不调它。 |
| `RestoreController.start_restore(evt) -> bool` | 只由 #8 触水交接调用（同帧先于 `FallFinishedEvent`），以及 `RestoreTrigger(EMPTY_SUBTREE)` 同入口。① `timeout_closed==true` → false 零写、不重试；② `RestoreState != IDLE` → false 并告警、不重发事件；③ `IDLE`：清 elapsed；`FallFinishedEvent → PHASE1, source=&"OVERLOAD"`；`RestoreTrigger → PHASE2, source=&"EMPTY_SUBTREE"`；调 `#5.set_input_locked(true)`；写状态后发对应 `RestorePhase` 一次。接受时从已载入的 `#6 R1 LevelDef.id` 冻结 `level_id`，`source` 同刻冻结；两者之后不再读可变当前关。 |
| `RestoreController.on_restore_tap()`、`tick_restore(tick)` | 只有 #10 写 `elapsed`/阶段；按 ADR-0001 的子刻常数推进。空子树只走 P2→P3→P4（`skipped_phase1=true`）。新接受归位本 tick 不推进。 |
| `RestoreController.enter_timeout_closeout() -> bool`、`leave_timeout_closeout() -> void` | 只由 #19 R11 调用。`enter`：重复调用返回 false 零写；否则置 `timeout_closed=true`，若有在途归位即停止并丢弃计时/阶段（`RestoreState=IDLE`，不发 `RestoreFinished`/`RestorePhase`，不写 FailRecord，不恢复快照），无论 `input_locked` 与否调 `#5.set_input_locked(true)` 一次。`leave`：`timeout_closed==false` 时 no-op（不看 `input_locked`）；否则清为 false 后调 `#5.set_input_locked(false)` 一次；随后 #19 必须 `#5.reset_attempt()` → `#7.reset_attempt()`。 |
| `RestoreController.clear_fail_record(level_id: StringName) -> void` | 只由 #11 R13 的合法主线 `WinSettlement` 冻结后、`#12.accept_win` 前同帧调一次。删除 `FailRecord[level_id]` 并清空本关当前尝试窗的 `sick_revealed` 收集器；无记录也清收集器且不报错（幂等）。不改 `RestoreState`/`timeout_closed`/`used`/链、不发事件、不触碰其他关。 |
| `RestoreController.reset_attempt_for_reload()` | #10 R1b（重开本关=重载）路径；architecture §API Boundaries 名称，GDD R1b 只规定语义。立即清 `RestoreState`/计时/输入锁、**不发 RestoreFinished**；随后依次调 `#5.reset_attempt()`、`#7.reset_attempt()`；仅 `is_daily_run==false` 清本关 `FailRecord`。只在 `timeout_closed==false` 的暂停菜单路径可达，不清 `timeout_closed`。 |
| `WinResults.on_win(event: WinEvent) -> WinSettlement or null`、`on_win_fx_done()` | 只接受 #5 原样转发的同一 WinEvent 对象；先 R7 幂等、再 R5 校验。`on_win` 只在通过后冻结一次 `WinSettlement`；主线有效事件先 `#10.clear_fail_record(event.level_id)` 再 `#12.accept_win(record)`。重复/脏数据不调用 clear/accept。`on_win_fx_done` 在发 `WIN_FX_DONE` 前调一次 `#12.finalize_win(record)`，不等 ack。 |
| `SaveStore.accept_win(record: ResultRecord)`、`finalize_win(record: ResultRecord)` | #11 只调用这两条；#12 是唯一写盘者。`accept_win` 同帧立即写整档 pending（不去抖）；同键重复只返回 duplicate 不重写；有其它 pending 先补账旧 pending 成功才接受新；IO 失败保留旧 pending。`finalize_win` 与清 pending 同一次原子整档写；READ_ONLY 时返回状态且 pending 保持原值；同键重试只清 pending 不重计。 |
| `ModePort.is_daily_run() -> bool` | `#19` 边界；MVP 返回常量 false，不删接口。#19 时间槽在 #5 R13 A/B 之后、#10 归位推进之前；#19 只读 `#5.terminal_won`/`last_win`。MVP 不调用 `enter_timeout_closeout`、不伪造 TimeoutSnapshot。 |

### Implementation Guidelines

1. **唯一冻结谓词。** `frozen := terminal_won or break_pending or timeout_closed or input_locked` 只能有一个实现（#5）；`can_pick`、`commit_check`、入口 A/B 的门控都调用它，不各自复制。`frozen==true` 时 `commit_check` 返回 `{ok:false, reason:TERMINAL}`、`can_pick=false`；入口 A/B 不调 `#9.check`，零写入。`#4`、`#9`、`#10`、`#13` 不另算 gate。
2. **A 在实时成功提交、B 在 fixed tick，只有 #5 调 #9（ADR-0015）。** A 发生在成功提交写完全部状态、`chain_version += 1` 且同栈 `evaluate_all` 完成后、`frozen==false` 时，不等待下一 tick；B 发生在 `tick_windows` 中 `window_left` 归零、写 `BROKEN`/`BreakEvent` 前、`frozen==false` 时。A 若返回 WinEvent，随后固定 tick 的 B 段（窗口归零、排序、断链）全部跳过；A 返回 null 时下一 fixed tick 的 B 才可运行。每次 `#9.check` 都先读 `RestoreState != IDLE`（#9 R10）与 `break_pending`；它们为真是 frozen 为真的特例，不能用它们替代总谓词。
3. **WinEvent 的立即冻结与单次转发。** 入口 A（实时）/B（fixed tick）任一返回 WinEvent 时，在那一帧做任何其它写之前先置 `terminal_won=true`、`last_win=e`；随后不再发 BreakEvent，不再改 `window_left`/`Joint.state`/`used`/`decoy_used`/supporter，不接受提交。同一个 `e` 对象只原样同步转发一次给 `#4 → #11 → #13`（GDD 的枚举顺序），`#8` 永不接收。普通胜不调用 `#10.start_restore`，`RestoreState` 保持 IDLE、不置输入锁；同帧唯一合法的 #10 调用是 `#11 R13` 的 `clear_fail_record`。`terminal_won` 只在下一次尝试 / `reset_attempt()` 或 RestoreFinished 的 R14 清；每次尝试至多一个 WinEvent（#9 `won` latch 只在 `#9.reset_attempt()` 清，且由 #5 的 R14 / `reset_attempt()` 调用一次）。
4. **入口 B 断链写入边界。** `#9.check` 返回 null 后，先置 `break_pending=true`，再写 `BROKEN`/发 `BreakEvent`。本帧唯一例外写入：选中关节 `BROKEN`、整棵子树 `ChainNode.state=BROKEN`、发一次 `BreakEvent{joint_id, child_id, cause, overload_since}` 给 #8、只读 `BROKEN{joint_id, frame}` 给 #4/#7、以及本次断链直接导致的一次性托举者失效清理（清 `T.supporter`、`chain_version += 1`、重读 #3、写 `T.state`/`window_left=window_of(T)`；即使 T 也归零也不算第二次断链）。除此之外冻结至 R14 `RestoreFinished` 或 `reset_attempt()`。`break_pending` 不是输入锁，不能当锁用。tick 内多个 `window_left` 归零时按 `(window_left, depth, String(joint.id))` 排序，只断第一个；其余保持 STRAINING，窗口不重置。
5. **start_restore 三道门与接受冻结。** #10 不订阅 `BreakEvent`；`start_restore(evt)` 只从 #8 的交接进入——触水同帧先 `start_restore(evt)` 再 `FallFinishedEvent`；空子树使用 `RestoreTrigger(EMPTY_SUBTREE)` 同一入口。① `timeout_closed` → 返回 false、零写入、不重试；② 非 `IDLE` → 返回 false、告警、不重发事件；③ `IDLE` → 清本次计时，按上面 Key Interfaces 的 source/phase 映射，调 `#5.set_input_locked(true)`，写状态后发一个 `RestorePhase`（每进入新 phase 各发一次，P1→P4；空子树只 P2→P3→P4）。`level_id` 必须在接受时从已载入的 `#6 R1 LevelDef.id` 读并冻结（不是可变的“当前关”），`source` 同刻冻结；它们是 `RestoreFinished.source` 与 ⑤ 门控的唯一值。被拒时调用者不重试、不改状态。本 tick 新接受则 `elapsed=0`，本 tick 的 `tick_restore` 不推进；下一 tick 才 +10u。
6. **⑤ 的固定同步顺序与 FailRecord。** 归位结束后在同一个 #10 调用栈里依次执行：① 仅当 `source==&"OVERLOAD"` 且 `is_daily_run==false` 写 `FailRecord`（`attempt += 1`；`break_point` 来自 #8；`first_slip_child_id == break_point.child_id`；`sick_revealed` 取本次尝试窗）；空子树不读不写，每日不读不写且 `has_new_info=false`；② `RestoreState=IDLE`；③ `#5.set_input_locked(false)`；④ 显式同步派发同一个 `RestoreFinished`：`#7.on_restore_finished` → #5 R14 → #13 → 其他纯表现。不得用 signal connect、Node 顺序、`call_deferred` 或 Tween 替代。`#7` 先按 #5 R14 的顺序还原：先恢复 `pile_snapshot`/`shelf_snapshot` 成员与槽号，再把既不在两者中的节点按 `String(id)` 升序 append 到 `pile_stack` 尾并置 Available；然后 #5 做 R14（清 used/decoy/关节与子树的链、`chain_version += 1`、调 `#9.reset_attempt()` 一次）；#13 到这一步才恢复 HUD。`has_new_info = (没有上一条记录) ∨ (break_point 与上条不同) ∨ (sick_revealed 非空)`；MVP 中 `sick_revealed` 恒为空（#14 属 Vertical Slice）。`FailRecord` 只存在会话内存，不落盘。
7. **reset 的调用者只有这些。** 外部 `#5.reset_attempt()` / `#7.reset_attempt()` 的调用者只能是 #10 R1b 与 #19 R11；#10 的 R1b 路径先 `reset_attempt_for_reload()`（清 RestoreState/计时/输入锁，不发 RestoreFinished）再 `#5.reset_attempt()` → `#7.reset_attempt()`；主线 R1b 同时清本关 FailRecord，每日不清。#19 R11 离场在 `leave_timeout_closeout()` 之后也必须 `#5.reset_attempt()` → `#7.reset_attempt()`。#5 R14 在 RestoreFinished 里走同一复位体并调 `#9.reset_attempt()` 一次；#5 不调 `#7.reset_attempt()`，也不写 #7 的槽位/堆栈；除 #5 外无人直接调 `#9.reset_attempt()`。#10 不清 `timeout_closed`（R1b 只在 `timeout_closed==false` 的暂停菜单可达）。
8. **退出闸门。** `#13 R9` 的「退出本关」执行 `#10 R1c`：当且仅当 `break_pending==false ∧ RestoreState==IDLE ∧ timeout_closed==false` 才可退出；任一为真时按钮禁用、不响应、零写入。合法退出不调 `start_restore`、不调 `clear_fail_record`、不改 FailRecord（保留失败记录）；不得添加 `input_locked` 之外的第四个条件。`timeout_closed==true` 时没有暂停菜单，唯一离场是 #19 R11 超时面板的「回主菜单」。
9. **超时接管（#19 R11）。** 在 #5 R13 A/B 之后、#10 `tick_restore` 之前，`#19` 先看是否有本尝试尚未结算的新胜：有则按 #19 规则记账、停表，不调 `enter_timeout_closeout`；无则超时同一帧调 `#10.enter_timeout_closeout()`。`enter` 的语义见 Key Interfaces：重复返回 false 零写；否则置 `timeout_closed=true`；有在途归位即停止并丢弃（`RestoreState=IDLE`，不发 `RestoreFinished`/`RestorePhase`，不写 FailRecord，不恢复快照），并调 `#5.set_input_locked(true)` 一次（即使已锁）；`TimeoutSnapshot.used` 取丢弃前 `#5 R5` 的已挂载数。同 tick 超时与 ⑤ 同刻到期时 #19 先接管，⑤ 不发生。`timeout_closed` 使 frozen 为真，迟到的 `start_restore` 返回 false 零写；`leave_timeout_closeout()` 只清 flag、调一次 `set_input_locked(false)`，随后 #19 才 reset。`is_daily_run` 回 false 只在安全态或 R11 离场后发生，不在 ⑤ 之前翻回。
10. **#19 时间槽的边界。** In MVP，`ModePort.is_daily_run()` 是常量 false；`#19` 时间槽是一个空步骤，无人调用 `enter_timeout_closeout`/`leave_timeout_closeout`，也不生成 TimeoutSnapshot、不写每日数据。接口与 `timeout_closed` 字段必须保留，供未来 #19 与 #13 R9 的读点使用；不得删除或用 fake timeout 补测试。读 `is_daily_run` 的门控只按 #10 R1b/R12/F4、#11 R13、#13 R14 的规定。
11. **#11 的幂等与校验门。** `#11.on_win` 先作 R7 的 `(level_id,t)` 幂等检查：重复返回 null，不调用 clear/accept，也不重算；再作 R5 校验：`optimal<1`、`used<=0` 或 `used>pool`、`decoy_used<0` 或 `>used` 或 `>池内诱饵数`、`pool<=0` 等脏数据 → 只告警、返回 null、不生成 `ResultRecord`/`WinSettlement`、不写盘、不得给 3★。通过后按 #11 F1/F2 一次算 `ResultRecord` 并冻结 `WinSettlement{record, optimal, pool, remaining}`；之后 `#5.used` 再变也不回写。每日只复用同一 F1/WinSettlement，不调 #12 accept/finalize，不写主线 levels/pending。
12. **clear 先于 accept。** 仅首个通过 R7 幂等门且通过 R5 校验、冻结出有效 `WinSettlement` 的主线 `WinEvent`（`is_daily_run==false`），`#11` 同帧先调 `#10.clear_fail_record(WinEvent.level_id)` 一次，再调 `#12.accept_win(record)`。`clear` 与 #12 的只读/IO 结果无关；重复事件、R5 脏数据、每日都不调。`clear_fail_record` 只删 `FailRecord[level_id]` 与清空本关当前尝试窗的 `sick_revealed` 收集器（无记录也清收集器）且幂等；不改 `RestoreState`、`timeout_closed`、`used`、链，不发事件，不碰其他关；#11 不读 FailRecord 内容。普通胜不调 `start_restore`，`RestoreState` 仍 IDLE。
13. **accept/finalize 的时点。** 判胜帧冻结 `WinSettlement` 的同帧（在 R13 的 clear 之后）调用 `#12.accept_win(record)`；胜利演出结束、发 `WIN_FX_DONE` 之前由 `#11.on_win_fx_done()` 调一次 `#12.finalize_win(record)`，不等 ack；`WIN_FX_DONE` 之后 UI 只读已冻结的 settlement。重复的 `WIN_FX_DONE` 不得再调 finalize；finalize 不重算。`accept_win` 立即整档同步写 pending（不去抖）；同键 `(run_id,frame)` 重复只返回 duplicate 不重写；已有其它 pending 必须补账旧 pending 成功后才接受新笔；IO 失败返回 io_error 并保留旧 pending；READ_ONLY 只返回 read_only 且 pending 保持原值。`#11` 不重试；UI 仍用冻结的 settlement。写盘格式与恢复归 ADR-0005 / #12。
14. **只读 DTO 与可观测性。** `WinEvent`、`WinSettlement`、`RestorePhase`、`RestoreFinished` 是只读 DTO；`#5` 的 WinEvent 必须同一对象转交，`#10` 的 RestoreFinished 也必须同一对象传给固定接收者；接收者不得写回。`AttemptCoordinator.logical_tick(t)` 返回的 `TickReport` 只供表现层，不能反写玩法；生命周期的可观察事件序由 `TickReport` 与调用序测试核验，不靠轮询浮动时间或引擎帧计数。

## Alternatives Considered

### Alternative 1: 用 Godot signal + `call_deferred`/Tween 串起胜、断、归位

- **Description**: #5 发 WinEvent/BreakEvent 后由各系统 connect；#10 ⑤ 靠 Tween 完成回调或 deferred 派发 RestoreFinished；#11 等信号再 accept/finalize。
- **Pros**: 贴近 Godot 常见写法，模块间看似松耦合；实现短。
- **Cons**: 实际顺序由连接顺序、Node 树顺序、帧调度和暂停决定；`call_deferred`/Tween 跨帧，无法保证 #10 ⑤ 的 `#7→#5→#13→FX` 同步顺序和 `#11 R13` 的 clear→accept 同帧；Tween 会被暂停/缩放影响。
- **Rejection Reason**: 违反 ADR-0001 的全序和 architecture §6.1 的禁止项，也直接违反 #10 ⑤、#5 R13 的“同帧/固定同步派发”已批准规则。

### Alternative 2: `frozen` 分散到各系统，各自判断

- **Description**: #4 自己检查拖拽/输入锁，#9 自己检查 RestoreState/break_pending，#10 自己检查 timeout_closed，#13 用 UI 自己的状态判断退出；不定义一个共享谓词。
- **Pros**: 各模块少依赖 #5 的字段；局部测试看起来更容易。
- **Cons**: 四个 flag 的组合（含 break_pending 不是锁、timeout_closed 会冻结窗口）很容易漏掉一两个；新增 flag 时每个消费者都要改；同一状态在 #4/#9/#13 会得出不同 door 结论。
- **Rejection Reason**: #5 R13 明确规定 `frozen := terminal_won ∨ break_pending ∨ timeout_closed ∨ input_locked` 是唯一冻结谓词；#9 R10 也以同一 gate 为前提。

### Alternative 3: 等 `#12.accept_win` 成功后再清 FailRecord

- **Description**: #11 先 `accept_win`，仅当返回成功才 `clear_fail_record`；失败或只读则保留 FailRecord。
- **Pros**: 直觉上“写盘失败的胜利不抹掉失败记录”，少一次清空。
- **Cons**: 违反 #11 R13 的明文顺序与“与 #12 结果无关”；#12 是持久化 owner 而非失败数据 owner；READ_ONLY/IO 失败时会让 #13 R14 继续读陈旧 `has_new_info`，并让成功胜利的下一回 attempt 从旧值续起。
- **Rejection Reason**: #11 R13 / #10 R12 明确规定：合法主线 WinSettlement 冻结后、accept 前同帧清一次，结果不门控；FailRecord 只有 #10 能改。

### Alternative 4: 退出/重开前先跑 `start_restore` 或顺手清 FailRecord

- **Description**: 玩家选暂停菜单「退出本关」时，先调用 `start_restore` 把在途状态演完；或退出时直接清 FailRecord，保证“干净”。
- **Pros**: 少一个在途状态；看起来能统一退出与另两条 reset 路径。
- **Cons**: 会伪造归位事件和输入锁时序（#10 R1）；#8 才是归位唯一入口；退出本关被批准为“禁用零写入”，不是触发归位。失败记录在普通退出应保留，否则 #13 R14 的软提示失去基线。
- **Rejection Reason**: #10 R1c / #13 R9 明确禁用退出时零写，合法退出也不得调 `start_restore` / `clear_fail_record`。

### Alternative 5: 同 tick 超时与 ⑤ 到期时让 ⑤ 先完成

- **Description**: 如果 #10 的归位在本 tick 恰好完成，就先让 ⑤ 完成（解锁、写 FailRecord/发 RestoreFinished），然后 #19 再 enter_timeout_closeout。
- **Pros**: 看起来保住一次已完成的归位和它的 UI 恢复，改动较小。
- **Cons**: 会让已超时的 #19 使用 ⑤ 之后（或为 0）的 `used` 值；还可能写出本应被超时丢弃的 FailRecord 并触发软提示；与判胜的“新胜优先”并列但顺序相反。
- **Rejection Reason**: #19 R11 / #10 R8b 明确 #19 时间槽先接管、⑤ 不发生，TimeoutSnapshot.used 取丢弃前值。

### Alternative 6: MVP 删除 `is_daily_run` 与超时接口

- **Description**: #19 是 Draft 且非 MVP，于是先删掉 `timeout_closed`、`enter_timeout_closeout`/`leave_timeout_closeout`、ModePort 接缝，等未来再加回。
- **Pros**: MVP 分支更小，少几个看起来不会走到的函数。
- **Cons**: #5 R13 的 frozen 谓词、#10 R1c、#13 R9 已经读 `timeout_closed`；删除会让签名和读点之后再次改动，并可能为“留着注释”而伪造每日分支。
- **Rejection Reason**: architecture §9 的 #19 风险明确要求保留接缝；用常量 false 的 ModePort 与真实存在但只由 #19 调用的接口，既不伪造 timeout 又不删已批准契约。

## Consequences

### Positive

- 四 flag 只有一个 frozen 真值来源；任何新读者都使用同一 predicate，不会把 `break_pending` 误当输入锁或漏掉 `timeout_closed`。
- 一次 `logical_tick(t)` 的胜/断/超时裁决有唯一优先级；结果可用调用序 golden 在 headless 重放，不依赖 Node 树、渲染帧或物理 API。
- FailRecord 的生命周期边界清楚：只在主线 OVERLOAD 的 ⑤ 写，合法主线胜在 `#12.accept_win` 前清除，普通退出/超时离场保留；不落盘、不污染存档。
- #10 是唯一输入锁写入通道、#5 是唯一判胜/断链写者、#11 是唯一结算 owner、#12 是唯一写盘者；写权可以逐条审计。
- #11 R13 的 clear 与 #12 的读写结果解耦；READ_ONLY / IO 失败不会导致 UI 或 #13 R14 读到过期结算。
- #19 的边界以常量 false 的 port 保留；MVP 不实现每日但未来不必改主线冻结谓词与签名。

### Negative

- 生命周期规则横跨 #5/#8/#10/#11/#12/#19，调用者必须按调用表走；多一层显式顺序与参数传递，局部“自己处理”不再被允许。
- Boolean 的输入锁与四个 flag 要求精确的写/清配对；错误顺序可能静默卡死输入或冻结（类型系统不会报错），需要调用序测试兜底。
- `WinEvent` 必须同一对象传给三个消费者；任何消费者深改它都会破坏 #11 与后续 UI 的冻结数据，因此需要只读 DTO 与测试。
- `#12.accept_win` 在判胜帧做同步整档写（#12 R13 要求、不去抖），会在判胜那帧阻塞主线程；这是已批准的行为，代价与优化只能由 #12/ADR-0005 处理。
- #19 的超时行为在 MVP 只有接口与单点契约测试，真实每日集成要等后续里程碑；未来集成可能发现新的时序细节。
- 本 ADR 是 lean 起草，没有专家签核；接受前不能把 Validation Criteria 的通过当作已发生的测试结果。

## Risks

| 风险 | 等级 | 缓解/验证 |
|---|---|---|
| 实现者用 signal 连接、Node 顺序或 deferred 替代固定同步派发 | 高 | `AttemptCoordinator` 唯一显式调用；Validation 2/6/15 的调用栈断言与代码评审；违反即返工 |
| `frozen` 拆成多份或漏 flag | 高 | 唯一谓词 + 16 组合真值表（VC-6.1）；`can_pick`/`commit_check`/A/B 只读它 |
| 入口 A/B 顺序或胜/断优先级实现反 | 高 | #5 独占 `#9.check` 调用点；同 tick 竞争 fixture（VC-6.2/6.3）；`terminal_won` 先于其他写 |
| `break_pending` 设置后没有 #8 的触水/空子树信号，卡在冻结（退出也禁用） | 中 | #8 R10 必须交接触水/空子树；VC-6.5/6.6；暂停菜单仍可重开（R1b）；不得用 timeout 假路径解卡 |
| 超时接管留下 `RestorePhase`/`RestoreFinished`/FailRecord 或错让 ⑤ 先跑 | 高 | #19 时间槽顺序；`enter_timeout_closeout` 无事件；VC-6.9；TimeoutSnapshot 取丢弃前 used |
| `clear_fail_record` 被放在 accept 成功之后、被 READ_ONLY/IO 阻断，或被 #13 直接调用 | 中 | 只 #11 R13 调、accept 前；VC-6.12；clear 不门控 |
| 重复 `WinEvent` 导致重复 accept/finalize 或重复 clear | 中 | R7 `(level_id,t)` gate 最先；通过前不调 clear/accept；VC-6.11/6.13 |
| `input_locked` 被当锁计数，或多处直接写造成翻转 | 中 | 布尔 flag；唯一 `#10 → set_input_locked`；VC-6.1/6.9；`enter_timeout_closeout` 明确即使已锁也调一次 true |
| #19 Draft 边界被删或 MVP 伪造 timeout | 中 | `ModePort.is_daily_run()` 常量 false；接口保留；VC-6.10；不写每日数据 |
| 本 ADR 仅 lean 起草，无专家签核 | 中低 | 已由用户接受为 Accepted；实现仍须跑本文件 Validation Criteria，且按 ADR-0015 处理实时入口 A |

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|---|---|---|
| `#5` mounting-state-machine | R13 `frozen` 唯一谓词与入口 A/B | Decision 1-3、Ownership Matrix；`frozen` 四 flag 组合，`commit_check → TERMINAL` 与 `can_pick=false` |
| `#5` mounting-state-machine | R13 胜后冻结、原样转发一次（`#8` 永不接收） | 先把 `terminal_won`/`last_win` 写定；同一 `WinEvent` 只一次性传给 #4→#11→#13；普通胜不调 `start_restore`、不锁输入 |
| `#5` mounting-state-machine | R8 多候选全序只断第一、`break_pending` 边界 | 先置 `break_pending` 再写 `BROKEN`/发事件；只执行 R13 点名的例外写入；其余候选窗口不重置 |
| `#5` mounting-state-machine | R14 归位复位并调一次 `#9.reset_attempt()` | `#5.reset_attempt()` 的字段清单与调用点；只由 #10 R1b / #19 R11 外部调用；不调 `set_input_locked`，不清 `timeout_closed`，不调 #7 reset |
| `#6` level-data-and-validation | R1 `LevelDef.id`；`optimal`/`pool` 只读输入 | `start_restore` 从已载入 `LevelDef.id` 冻结 `level_id`；#11 用 `WinEvent` 快照 + `#6` 的 optimal/pool 按 F1/F2 结算 |
| `#8` chain-break-and-fall | R10/R13 唯一 BreakEvent 消费者与触水交接 | 只有 #8 收 BreakEvent；触水同帧 `#10.start_restore` 再 `FallFinishedEvent`；#8 永不接收 WinEvent；胜优先只由 #5 R13 裁决 |
| `#9` moon-reach | R2/R4/R5/R6/R10/R12 判胜调用与 latch | 只有 #5 R13 A/B 调 `#9.check(now_frame)` 且 frozen==false；R5 快照进 WinEvent；R10 的 RestoreState/break_pending 门与 R6 latch 清法 |
| `#10` fail-and-restore | R1/R8/R8b start_restore 拒绝、输入锁、超时接管 | ① timeout_closed 拒绝零写 → ② 非 IDLE 拒绝告警 → ③ 接受冻结 `level_id`/`source`、上锁、发 `RestorePhase`；enter/leave 语义 |
| `#10` fail-and-restore | R1b 重开=重载；R1c 退出闸门 | `reset_attempt_for_reload` 清状态/计时/锁、不发 RestoreFinished、主线清 FailRecord、`#5.reset_attempt`→`#7.reset_attempt`；三 flag 闸门与零写 |
| `#10` fail-and-restore | R12 FailRecord / `clear_fail_record` | 只在 ⑤ 主线 OVERLOAD 写并加 attempt；字段与 `has_new_info`；唯一外部清除在 `#11 R13`、accept 前；会话内存不落盘 |
| `#11` stars-and-results | R2/R5/R6/R7/R12 结算 | 从 `WinEvent` 快照与 #6 optimal/pool 一次算并冻结 `WinSettlement`；R5 脏数据不结算；R7 幂等；`WIN_FX_DONE` 前一次 finalize |
| `#11` stars-and-results | R13 clear→accept；R8 每日只复用结算 | 首个合法主线 WinEvent 冻结后同帧先 `#10.clear_fail_record` 再 `#12.accept_win`；与 #12 结果无关；每日不调 accept/finalize、不调 clear |
| `#12` save-and-data-safety | R13/R6 `accept_win` / `finalize_win` | #11 同帧触发 accept、`WIN_FX_DONE` 前触发 finalize；#12 唯一写 pending/levels/stats 与 last_finalized_win；重复键、其它 pending、READ_ONLY、IO 失败语义 |
| `#13` hud-and-results | R9 退出闸门；R5 归位 HUD；R14 软提示 | 退出只读三 flag；HUD 只在 RestoreFinished 后恢复；软提示只读 `RestoreFinished.source==OVERLOAD` 与 `has_new_info`；普通胜不进入归位 |
| `#19` daily-challenge | R11 超时接管；R12 `is_daily_run` | 时间槽在 #5 R13 后、#10 推进前；超时优先于同 tick ⑤；`TimeoutSnapshot.used` 取丢弃前值；MVP 只保留 `ModePort.is_daily_run()==false` 与接口，不实现每日 |

## Performance Implications

- **CPU**: gate 求值 O(1)；每 tick 至多一次 WinEvent 候选、至多一个 BreakEvent；不新增物理查询或遍历。只在 ⑤ 做一次固定 4 步派发与一次 O(n) 的池/槽快照恢复（n≤9）；`clear_fail_record` 是字典删除 + 小列表清空。
- **Memory**: FailRecord 为每关一条的会话内存，不落盘；专职 DTO（WinEvent/WinSettlement/RestoreFinished）只在事件发生帧创建，不做逐帧老化拷贝。不缓存跨 attempt 的结算。
- **Load Time**: 无影响（不解析关卡、不读盘）；`start_restore` 使用已载入的 `LevelDef.id`。
- **Network**: 无（本 ADR 不引入网络调用）。`accept_win` 的同步整档写是 #12 R13 的已批准代价；只发生判胜帧一次，不在每帧重试。

## Migration Plan

1. 现有 `godot/scripts/application/attempt_runtime.gd` 是标有 `VERTICAL SLICE - NOT FOR PRODUCTION` 的单文件薄切片参考（内含 window/win/restore/save 的组合；其文件头已列 shelf、re-attach、LIFT/supporters、暂停、诱饵、每日超时与完整 FailRecord 不在切片范围）。按 architecture §Module Ownership 拆出 `AttemptCoordinator`、`MountingController`、`MonkeyPoolState`、`FallController`、`RestoreController`、`WinResults`、`ModePort` 时，以本 ADR 的 Ownership Matrix 与 Key Interfaces 为写权/顺序清单；薄切片只作行为参考，不直接成为目标 owner。
2. 替换顺序：先把现有 #5 获胜/断链调用迁到单一 frozen 谓词与 A→B 顺序，并把 #10 的 start_restore/⑤ 改为显式调用；再接 #11→#12 的 clear→accept→finalize 链路（可先用 fake SaveStore 验证调用序），最后接 #8 触水/#13 HUD/表现。每一步用一条现有三关回归加一条新增 lifecycle golden 做对照，不改 GDD 数值。
3. 现有 `godot/tests/slice/` 保护的三关回归（restore 回到 IDLE、`break_pending`、`pile_stack` 尾排序、胜利/3★）可作迁移基线；新增调用序 spy 与 #5 R8 排序、timeout 接管、退出闸门测试（见 Validation Criteria）。不把 slice 里 `attempt_runtime` 的 `1.0/60.0` 浮点时钟或未尽字段当权威：以 ADR-0001 的整数子刻与已批准 GDD 为准。
4. 保留 `ModePort.is_daily_run() -> bool`、`timeout_closed`、`enter_timeout_closeout`/`leave_timeout_closeout` 与 #19 时间槽的调用点；MVP 只实现常量 false 的 port 与接口单测，不写每日数据、不伪造超时。未来接 #19 前不得删除这些接缝。
5. 不修改已批准 GDD、ADR-0001/0002/0003/0008 或 architecture.md 的写权；若需要新常量或改结算时点，先走设计变更与 ADR review。以本 ADR 修改 `#13 R9` 的退出闸门、`#10 R1c` 或 `#11 R13` 的调用顺序均属越权。

## Validation Criteria

1. **VC-6.1 — `frozen` 真值表。** 对四个 flag 的 16 种组合逐一：`frozen == (terminal_won or break_pending or timeout_closed or input_locked)`；`frozen==true` 时 `can_pick` 为 false，`commit_check` 返回 `ok=false, reason=TERMINAL`，入口 A/B 不调用 `#9.check`，且无字段变化。
2. **VC-6.2 — 实时入口 A 先裁胜（ADR-0015）。** 构造成功提交同时使其它窗口本 tick 归零的 fixture：在该实时提交调用栈只有一次 `WinEvent`，`terminal_won=true`、`last_win` 为同一对象；无 `BreakEvent`，无窗口/`used`/supporter 的后续写；#4/#11/#13 各收到同一个对象一次（顺序 #4→#11→#13），#8 收到 0 次；`start_restore` 调用 0 次、`RestoreState` 仍 IDLE、`input_locked` 未被置 true；随后调用 logical_tick 不再有第二次 WinEvent 或 B 断链。
3. **VC-6.3 — 入口 B 胜。** 窗口本 tick 归零但 #9 返回 `WinEvent`：不发 `BreakEvent`、没有关节或子树被写 `BROKEN`；不再做冻结后的窗口迁移；`terminal_won`/`last_win` 在其它写之前成立；后续 tick 的 #9 因 latch 返回 null。
4. **VC-6.4 — R8 排序与只断第一。** 至少三个候选覆盖相同 `window_left` 不同 depth、相同 depth 不同 `String(joint.id)`：选中的是 `(window_left, depth, String(joint.id))` 的最小者；只有它的关节 `BROKEN`，其它候选保持 STRAINING 且窗口值未重置；`break_pending` 在首次 BROKEN 写/BreakEvent 之前已为 true；一次性托举者 T 的合法例外只清 supporter、`chain_version += 1`、写 T 的新窗口，不产生第二次 BreakEvent。
5. **VC-6.5 — start_restore 的门与冻结。** 三种顺序逐一：`timeout_closed==true` → false，零写入、不调 `set_input_locked`、无事件；`RestoreState != IDLE` → false 并告警、不重发事件；从 `FallFinishedEvent` 接受 → PHASE1、`source=&"OVERLOAD"`；从 `RestoreTrigger(EMPTY_SUBTREE)` 接受 → PHASE2、`source=&"EMPTY_SUBTREE"`、`skipped_phase1=true`、没有 PHASE1 事件。接受时 `level_id` 等于已载入的 `LevelDef.id`，之后改变可变“当前关”不影响它；`set_input_locked(true)` 先于 `RestorePhase` 或至少同一次调用栈；每个新 phase 一个 `RestorePhase`；本 tick 接受则 elapsed=0，本 tick `tick_restore` 不增加，next tick +10u。
6. **VC-6.6 — ⑤ 的次序与 FailRecord。** 用调用序 spy 断言 ⑤ 内严格为：主线 OVERLOAD 写 FailRecord → `RestoreState=IDLE` → `set_input_locked(false)` → `#7.on_restore_finished` → #5 R14（含一次 `#9.reset_attempt`）→ #13 → 其余纯表现；同一个 `RestoreFinished` 对象传给各接收者。空子树不写 FailRecord、不增 attempt；每日不读不写、`has_new_info=false`。主线 OVERLOAD 第一次失败：attempt 从 1 起算、`first_slip_child_id == break_point.child_id`；`has_new_info` 按 “无上条 ∨ break_point 不同 ∨ sick_revealed 非空”。#7 还原先恢复 snapshot 成员/槽号，再按 `String(id)` 升序 append 缺失节点到 pile_stack 尾；#5 不写 #7 状态。
7. **VC-6.7 — reset 调用者与顺序。** 用调用图/调用序断言：外部的 `#5.reset_attempt` / `#7.reset_attempt` 只由 #10 R1b 与 #19 R11 调；`#10.reset_attempt_for_reload` 只走 R1b：不发 RestoreFinished/RestorePhase，先清 RestoreState/计时/输入锁，再 `#5.reset_attempt()` → `#7.reset_attempt()`；主线清 FailRecord、每日不清；不清 `timeout_closed`。R14 的 #5 复位字段逐项验证（used/decoy_used=0、全部 Joint 含 BROKEN 删除、supporter/parent_joint 清、ChainNode 全 UNPLACED、window=0、terminal_won/last_win/break_pending 清、chain_version += 1、#9.reset_attempt 调用一次）；除 #5 外无人直接调 #9。
8. **VC-6.8 — 退出闸门。** 对 `break_pending`、`RestoreState==IDLE`、`timeout_closed` 三条件跑穷举：仅三者全 false 才允许；其后调用 start_restore/clear_fail_record 均 0 次，FailRecord 保留；任一为真时退出按钮禁用且零写入（无状态、无事件、无反射调用）。`timeout_closed==true` 时没有暂停菜单，唯一离场是 #19 R11。
9. **VC-6.9 — 超时接管。** 构造 ⑤ 与 #19 超时同 tick 到期：时间槽先运行 `enter_timeout_closeout()` 返回 true；#10 不执行 ⑤，无 RestoreFinished/RestorePhase/FailRecord、不恢复快照，`RestoreState=IDLE`；`set_input_locked(true)` 恰好一次（即使已锁）；`TimeoutSnapshot.used` 是丢弃前的非 0 值（含托举/诱饵的已挂载数）。重复 enter 返回 false 零写；`timeout_closed` 后迟到 start_restore 返回 false 零写、不锁不 event；在途归位被丢弃。`leave_timeout_closeout` 在 false 时 no-op（不看 input_locked），真时清 flag 后 `set_input_locked(false)` 一次；之后 #19 调 `#5.reset_attempt()` → `#7.reset_attempt()`；无新胜且超时到期时即使 RestoreState==IDLE 也会置 timeout_closed 并锁。
10. **VC-6.10 — `is_daily_run` 与 MVP 边界。** `ModePort.is_daily_run()` 在 MVP 中常量 false；`#19` 时间槽是空操作，无 `enter_timeout_closeout` 调用、无 TimeoutSnapshot 或每日写入；接口、`timeout_closed`、`enter`/`leave` 都存在且签名不变。对“未来 #19”用测试 double 验证：slot 在 #5 A/B 之后、#10 推进之前；新胜优先于超时；超时先于 ⑤。
11. **VC-6.11 — #11 幂等、校验、冻结。** 同一 `(level_id,t)` 的第二个 `WinEvent` 返回 null 且不调用 clear/accept；每个 R5 脏数据条件各一份 fixture → 返回 null、只告警、无 ResultRecord/WinSettlement、无盘写、不给 3★；首个合法事件生成一次 `ResultRecord` 并冻结 `WinSettlement{record,optimal,pool,remaining}`。判胜后改 `#5.used` 不改变 settlement；#11 不读实时计数；每日复用 F1/WinSettlement 但不调 accept/finalize、不写主线 pending。
12. **VC-6.12 — clear 在 accept 前。** 合法主线有效事件：`clear_fail_record(WinEvent.level_id)` 恰好一次且先于 `#12.accept_win`；脏数据/重复/每日 → 两者都不被调；让 #12 返回 read_only 或 io_error，clear 仍恰好一次、accept 被尝试一次且不重试；clear 不改 RestoreState/timeout_closed/used/链、不发事件、只删该关记录与清当前窗 collector，重复 clear 幂等；清除后该关下一次主线失败的 attempt=1、`has_new_info=true`；普通胜不调 `start_restore`、不置 `input_locked`。
13. **VC-6.13 — accept/finalize 与 WIN_FX_DONE。** 有效主线：判胜同帧调用 `#12.accept_win(record)` 一次（在 clear 后）；`WIN_FX_DONE` 之前、`on_win_fx_done()` 中调用 `#12.finalize_win(record)` 一次且不等 ack；`WIN_FX_DONE` 之后 UI 使用同一冻结 settlement；重复的 `WIN_FX_DONE` 不再调 finalize；写入返回 read_only/io_error 时不重试，settlement 仍可显示。`#12` 的重复键/旧 pending/READ_ONLY/IO 场景按 #12 R13 断言（详见 ADR-0005）。
14. **VC-6.14 — 同 tick 没有第二条终结路径。** 所有竞争 fixture 运行后，一个 `TickReport` 至多有一个 `WinEvent`、一个 `BreakEvent`；`terminal_won==true` 的那一 tick 不发生 break、start_restore 或 enter_timeout_closeout；`terminal_won==false` 且 ⑤ 被超时抢占时不会出现 `RestoreFinished`。
15. **VC-6.15 — 真正同步，无引擎顺序依赖（按 ADR-0015 区分两类栈）。** 用 spy 断言：实时成功提交的入口 A、terminal 冻结与后续转发发生在该 `on_pointer` 的提交调用栈内；B、#19 时间槽、⑤ 及 #7→#5→#13 的配对调用发生在同一个 `logical_tick(t)` 调用栈内。两类都没有 await/yield/下一帧；lifecycle 调用点不使用 signal connect 的连接顺序、Node 子节点顺序、`call_deferred` 或 Tween（静态 grep + review）；TickReport 只读，消费后不改写 owner 状态。
16. **VC-6.16 — 写者审计。** 对 Ownership Matrix 的每个状态列断言只有一个 writer：实验性向 `claim`/`set` 写“只读给别人的字段”会被拒绝或不产生变更；只有 #5 写 ChainNode/Joint/window/used/terminal 字段，只有 #10 经 `set_input_locked` 写 `input_locked`，只有 #10 写 RestoreState/timeout_closed/FailRecord，只有 #11 写 settlement，只有 #12 写盘。

## Related

- `docs/architecture/architecture.md` §Module Ownership、§API Boundaries、§6.1/§6.3 固定派发、§9（ADR-0006 范围、#19 接缝）。
- ADR-0001（固定 tick 全序）、ADR-0002（唯一写者与只读快照）、ADR-0003（几何权威）、ADR-0005（#12 持久化）、ADR-0007（场景/输入与表现边界）、ADR-0009（headless 测试）；ADR-0008 的探针 §1 只提供 4.7.1 host 时钟证据，本 ADR 不依赖其物理 API。
- `design/gdd/mounting-state-machine.md`（#5）、`level-data-and-validation.md`（#6）、`chain-break-and-fall.md`（#8）、`moon-reach.md`（#9）、`fail-and-restore.md`（#10）、`stars-and-results.md`（#11）、`save-and-data-safety.md`（#12）、`hud-and-results.md`（#13）、`daily-challenge.md`（#19；Status: Draft，仅边界）。
- `docs/engine-reference/godot/VERSION.md`；`docs/engine-reference/godot/probes/4.7.1/RESULTS.md` §1；`production/reports/first-playable-slice-2026-12-21.md`；`godot/scripts/application/attempt_runtime.gd`（薄切片参考，不是目标 owner）。
