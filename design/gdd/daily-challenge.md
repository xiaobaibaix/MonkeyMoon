# 每日挑战（Daily Challenge）

> **Status**: Draft
> **Author**: 主设计师
> **Last Updated**: 2026-12-21
> **Sync (2026-12-21)**: 仅同步 #11/#13 的现行结算合同（非 MVP，未做逐篇 design-review）：`used<=optimal` 星级、无失败面板、每日断链照常归位，补 `TimeoutSnapshot` 与每日胜利按钮口径。
> **Revision 2 (2026-12-21)**: 新增 `R12` 只读 `is_daily_run` 模式旗标，并补同 tick 超时→`#10` 归位推进的顺序；本文件仍 Draft（非 MVP），未做逐篇 design-review。三修：R12 读者清单补 `#13 R14` 的主线软提示门控。四修：R12 读者清单补 `#10 R1b`，并登记 `#13 R9` 在途禁退（`#10 R1c`）保证 ⑤ 前旗标不被退出翻面。五修：R12 的普通离场明确包括每日胜利结算「回主菜单」，均以 `break_pending==false && RestoreState==IDLE && timeout_closed==false` 为安全态；补对应 AC。
> **Revision (2026-12-21)**: lead lean 自查（未经专家代理复核）：同帧判胜优先改为 `#5 R13` 的 `WinEvent`；`used`/`decoy_used` 只读 `#9 R5` 的判胜帧快照；`#19` 不再把胜负裁决归给 `#9`。
> **Source**: `docs/game-design/02-设计方案.md` §12.2（每日挑战）、§5.9（结算与省猴）、`design/gdd/level-data-and-validation.md` D4（池大小）、`docs/game-design/03-Godot技术方案.md` §10（`daily.days[]`）、`design/gdd/systems-index.md`（系统 #19）

## Overview

每天一关，**同样一关所有人**：看谁最快、谁最省。每日挑战复用主关卡的布局与规则，只加两样东西——**计时器**和**省猴计数**（全游戏唯一的数字 HUD，`#13 R1` 的例外）。

它给老玩家一个“明天再来”的理由，也不打断主线：输了不扣、赢了不加速主线。

## Player Fantasy

早上打开游戏，主界面上闪着一行“今日挑战 01:12 / 省 2 只”。你点进去，是昨天没打过的 A2-03 布局，但这次要在 2 分钟内把它拿下，还得比昨天少用一只猴。你第一次打用了 4 只，第二次 3 只，屏幕上的“省 1 只”变成“省 2 只”——你明天还想再来。

## Detailed Design

### 核心规则

| # | 规则 | 说明 |
|---|---|---|
| R1 | **入口条件** | 完成 A1-04 后**入口出现并常驻**（`#18 R8`；此时 A1-05 解锁、池非空）；未完成 A1-04 时**不出现入口**（池为空，`F1` 不生成，与 Edge 一致）。 |
| R2 | **每日一关（确定性）** | 关卡 id 由 `F1` 从**当前已解锁且已打包的非教学关**里按 `#7 F3` 加权抽 `POOL_CANDIDATES` 个候选、再取 1 个；同一日期、**同一候选池且同一本地时区**的玩家/设备，若池与前一日的 `days[]` 历史一致，则得到同一关（顺延依赖本地前一日记录，不同进度/不同历史允许不同关，见 `F1`）。未解锁/未打包的幕不进池，所以新玩家第一天不会抽到 A2 的关。 |
| R3 | **计时** | 进入即开始，`TIME_LIMIT = 120s`（顶部计时器，`#13`）；超时按 `R11` 收场，不弹窗、不计失败；超时画面严格取 `#13 R3/R4` 的超时变体（①“超时”、② `TimeoutSnapshot.used`、③ `—`、0 星）。 |
| R4 | **剩余计数** | 顶部显示 `remaining = pool − used`（仅显示、不落盘，与 `#13 R3` 同一口径）；**诱饵计入 `used`**（`#5 R6`/`#6 D7` 保证，本系统不额外断言）。 |
| R5 | **每日星级** | 唯一判据 = `#11 F1`：`used <= optimal` → 3★；`used <= optimal+1` → 2★；否则 1★；**且 `decoy_used ≥ 1` 时封顶 2★**（`#11 R3`）。`used < optimal` 合法（`#11 R4`），不是脏数据；**未完成不产生记录**。本系统不另立口径，`remaining` 只显示、不参与星级。每日星不参与主进度，也不写 `best_stars`（`#18 R8`）。 |
| R6 | **记录落盘** | 每日判胜（不含超时/退出）：每个 tick 在 `#5 R13` 处理入口 A/B 之后，`#19` 读 `#5.terminal_won` 与 `#5.last_win`；发现该 `last_win` 在本尝试尚未结算过时立即停表，用同一个 `last_win` 请求 `#12 R2⑤/R9` 写入 `daily.days[]`/`streak` 一次。它不依赖是否被列入 `WinEvent` 的直接转发对象；记录为`{date, seed, level_id, results: [{used, time_ms, decoy_used}]}`（日期为本地日界字符串；`stars` 不落盘，读时按 `#11 F1` 派生）。**每日胜利不调用 `#12.accept_win/finalize_win`，不写主线 `levels`/`pending`**；每日 `is_daily_run=true`，`#11 R13` 的清主线失败记录调用不触发。文件级校验（`checksum`）的唯一公式在 `#12 F3`；损坏时按 `#12 R4` 恢复。 |
| R7 | **保留窗口** | 只保留最近 7 天；**保留期只有 `#12 R9` 的 `DAILY_RETENTION` 一个旋钮**（本系统不设 `DAILY_KEEP`，只读）；更早的记录删除不影响主进度。 |
| R8 | **可重玩** | 当日可无限重玩，取最好成绩；比较键按 `#12 R9` 的 `results[]` 语义——**先比 `used` 少，再比 `time_ms` 短**（不另立“max 星/min 用时”的双键）。 |
| R9 | **断链归位与失败无惩罚** | 每日（`is_daily_run==true`）断链照常走 `#8`→`#10` 的归位演出与输入锁，**不算失败、不写 `FailRecord`、不递增 attempt、不弹失败/超时面板**；归位完成回对局，倒计时继续。每日只有超时这一种失败；超时也不写 `FailRecord`（`#10 R12` 的内存记录只管主关卡，每日不计连败提示）。 |
| R10 | **不发货币** | v1 无经济系统（`#20 R1`）；02 §12.2 的“通关效率奖/贴纸碎片”不在 v1 实现（与 `#20 R10` 的 v1 零商业化一致），每日首胜只写记录与入口角标。 |
| R11 | **超时收场与 `TimeoutSnapshot`** | **每帧固定顺序**：先由 `#5 R13` 完成本 tick 的入口 A/B（它把 `WinEvent` 原样转发给 `#4/#11/#13`，`#19` 不是该事件的接收者），随后 `#19` 才检查计时归零。`#19` 只读 `#5.terminal_won` 与 `#5.last_win`：若本尝试尚未结算过胜利且 `terminal_won==true`、`last_win != null`，则判胜优先、索取 `last_win` 写日更记录并停表，不进入超时分支（`#9` 不自行裁决）。若本 tick 没有新的胜利（`terminal_won==false`，或该 `last_win` 已在本尝试结算过）：`#19` 停止计时并冻结只读内存快照 `TimeoutSnapshot{level_id:StringName, used:int}`——`used` 按 `#5 R5` 取超时零帧的当前已挂载节点数（含托举者与诱饵；超时没有 `WinEvent`，不适用 `#9 R5` 的判胜快照），`level_id` 为当日冻结关。`#19` 不用自己取消拖拽或调 `set_input_locked`：没有赢家时同一帧调用 `#10 R8b` 的 `enter_timeout_closeout()`，由 `#10` 置 `timeout_closed=true`、接管并丢弃在途归位/计时（不发 `RestoreFinished`/`RestorePhase`）并按 `#10 R8` 的同一入口调 `#5.set_input_locked(true)` 一次，`#4 R9` 随锁上升沿取消拖拽。此后 `#19` 只读 `timeout_closed`，把快照交给 `#13` 进入 `TIMEOUT_CLOSEOUT`。播 1.0s 收场：不播归位、不写 `FailRecord`/`pending`/`daily.days`，`t_timeout_frame+1.0s` 后显示 `#13 R4` 超时变体（①“超时”② `used` ③“—”④0 颗亮星），唯一主按钮「回主菜单」，无“重玩本日/下一关”。点击「回主菜单」或开始下一局前，`#19` 调 `#10.leave_timeout_closeout()` 清 `timeout_closed` 并解锁一次，随后同一流程依次调用 `#5.reset_attempt()`、`#7.reset_attempt()`（清链/关节/used 与 `drag_origin/snapshots_frozen`，下一局重载重建池）；退出/重载本身不另外写锁。`#19` 不写 `used`/`decoy_used`，快照 `used` 仍只按 `#5 R5` 读取。**每个 tick 的固定顺序**是 `#5 R13` 入口 A/B → `#19` 读胜/计时判定 → `#10` 归位计时推进；若计时归零与 `#10` ⑤ 到期同 tick，本系统的超时分支先调用 `enter_timeout_closeout()` 丢弃在途归位，⑤ 不发生，`TimeoutSnapshot.used` 取丢弃前 `#5` 尚未清空的已挂载数（不是 0）。 |
| R12 | **每日运行模式只读旗标** | `#19.is_daily_run: bool` 初值 false，唯一写者 `#19`，只存进程内存、不落盘。进入每日尝试（含重玩、含与主线同一 `level_id`）时在载入前先置 true，贯穿 `timeout_closed`；回主菜单或开始/载入主线前置 false；进入另一局每日仍为 true。只读给 `#10 R1b/R12/F4`、`#11 R13` 与 `#13 R14`（后者门控主线软提示）；前两者门控主线 `FailRecord`/新信息窗与清记录，`#13` 只决定是否显示该提示，不会让每日写主线数据。`#13 R9` 在 `#5.break_pending==true` 或 `#10.RestoreState!=IDLE` 或 `#10.timeout_closed==true` 时禁用「退出本关」（`#10 R1c`）；`#13 R3` 的每日胜利「回主菜单」是另一条独立普通离场路径。`#19` 只在安全态 `#5.break_pending==false && #10.RestoreState==IDLE && #10.timeout_closed==false` 的任何普通离场——包括每日胜利结算「回主菜单」与暂停菜单「退出本关」——或 `#19 R11` 超时离场流程，把 `is_daily_run` 置 false；`terminal_won==true` 的胜利结算只要三条件成立即可。⑤ 前旗标不会翻回主线。 |

### 每日池

- 池 = **当日首次进入时**已解锁（`#18 F1`）且已打包的非教学关：首版（只打包 A1-01..A1-20）在**全部通关后**为 A1-05..A1-20 共 16 关，刚完成 A1-04 时只有 A1-05 一关（池随进度增长）；v2 打包 A2 后并入 A2-01..A2-08。算出 `level_id` 后写入 `days[].level_id` **冻结**，当日不再重算。
- 候选 10 关由 `#7 F3` 的 `w_kind` 加权抽取（种子派生）；关卡权重 = 该关池内各猴种 `w_kind` 之和（空池关权重 0）；已解锁关不足 `POOL_CANDIDATES` 时用全部（不足部分不补），再从候选中按 `idx = seed mod len(candidates)` 取一个。
- 保证**连续 2 天不同关**：若与前一日的 id 相同，则在候选内顺延 1 位；池只有 1 关时顺延退化为同关（该情形下不承诺不同关）。

## Formulas

### F1 每日种子

```
seed = floor((unix_seconds_utc + tz_offset_seconds) / 86400)   # 本地日界；tz_offset 取设备时区，不联网
candidates = weighted_sample(pool, seed, 10, weights=#7 F3.w_kind)
idx  = seed mod len(candidates)；若 candidates[idx] == 前一日 id：len(candidates) > 1 时 idx = (idx + 1) mod len(candidates)，否则不变
```

- 示例：2026-12-10 00:00（UTC+8）= 1796832000 → `(1796832000 + 28800) / 86400` 向下取整 = 20797；候选 16 关取前 `POOL_CANDIDATES = 10` 个 → `candidates[20797 mod 10 = 7]`；若与 12-09 相同，取 `candidates[8]`。
- 池为空（尚未解锁任一非教学关，即未完成 A1-04）→ 不生成，入口不显示（`R1`）。

### F2 省猴

```
remaining = pool − used         # 仅显示；used 取 #5.last_win.used（WinEvent、#9 R5 判胜帧快照），pool 来自 #6
```

- 示例：`pool = 5`、`used = 2`（其中诱饵 1 只）→ `remaining = 3`。
- 说明：**不**再单独减 `decoy_used`（诱饵已计入 `used`）；`optimal` 只用于星级（`#11 F1`），不再参与“省/剩”显示。

### F3 每日星

完成判定直接调 `#11 F1`（`used <= optimal` → 3★、`used <= optimal+1` → 2★、否则 1★；**`decoy_used ≥ 1` 时封顶 2★**，`#11 R3`）；`#11 R5` 的脏数据不结算同款适用；`used` 与 `decoy_used` 取 `#5.last_win`（即 `#5 R13` 入口 A/B 原样转发的 `WinEvent`）中的判胜帧快照（`#9 R5`）；`#19` 每个 tick 在 `#5` 之后只读 `terminal_won`/`last_win`，不要求成为该事件的直接接收者。

- 示例：第 5 天完成且 `used = optimal−1` 或 `used == optimal` → 3★；`used == optimal+1` → 2★；`used ≥ optimal+2` → 1★；中途退出/超时 → 无记录。“省”= `remaining` 只用于显示，不等于星级口径。

## Edge Cases

| 情况 | 结果 |
|---|---|
| 跨日时在关内 | 以**开始时刻**的本地日期为准（`run_id` 携带进入时刻），结束时写当天的记录。 |
| 当天重打更好成绩 | 按 `R8` 的 `used → time_ms` 比较键覆盖更好值。 |
| 设备时间被改到过去/未来 | 仍按本地日界计算；不校验联网，作弊不伤主线（`#12` 不存 `unlocked`，每日作弊拿不到主进度）。 |
| 池版本变化（新关上线/新幕解锁） | 当日已记录保持不变；后续按新池重算，旧池 id 照常显示。 |
| 超时帧同时判胜 | 固定每个 tick 先跑 `#5 R13` 入口 A/B，再由 `#19` 查表；当 tick 的 `terminal_won==true` 且 `last_win` 尚未结算，即判胜优先、停表并写每日记录，计为完成；`R11` 不触发。 |
| `daily.days[]` 超出 7 天 | 按 `#12 R9` 裁剪最旧，保留当日。 |
| 每日与主关是同一关 | 独立记录；主关 `best_stars` 与 `best_used` 不受每日影响（`R5`/`#18 R8`）。 |
| 每日关里断链 | 照常走断链与归位（`#8`/`#10`，归位期锁输入并隐藏编号/星，`#13 R5`），但**不产生 `FailRecord`、不递增 attempt**（`R9`）；倒计时在归位期继续。**每日没有失败结算面板、也没有“链断且池空→本局结束”**；`RestoreFinished` 后继续对局。 |
| 未完成 A1-01（入口不可用） | 主菜单不显示每日入口；若存档被外部篡改出记录，按无记录处理。 |

## Dependencies

**本系统依赖**（硬）：

- `#10 失败与归位`：`#19 R11` 调 `#10.enter_timeout_closeout()`/`leave_timeout_closeout()`，每日断链归位也走 `#10` 并在其入口与推进步前按固定 tick 顺序执行；`#10 R12/F4` 只读本系统 `is_daily_run` 门控主线记录（`#10` 在本表也列为消费者）。
- `#12 存档与数据安全`：`daily.days[]` 的 schema（R9）、裁剪（`DAILY_RETENTION`）、CRC。
- `#11 星级与结算`：`F3` 引用其 `F1` 判定与 `R2` 完成语义（不另立口径）；`#11 R13` 只读 `is_daily_run`，每日不调用 `#10.clear_fail_record`。
- `#9 够月判定`：只提供几何判定的 `WinEvent` 与 `#9 R5` 判胜帧快照；同帧胜负与超时优先由 `#5 R13` 的入口 A/B 裁决；`#19 R6/R11` 在每个 tick 的 `#5` 之后读 `terminal_won`/`last_win`，`#9` 不写状态、不冻结、不取消拖拽。
- `#18 章节解锁与进度`：已解锁幕（池的边界）、入口条件。
- `#6 关卡数据与校验`：`optimal` 字段与池内关卡合法性。
- `#5 挂载状态机`：`used`/`decoy_used` 口径。
- `#7 猴子池`：`F3` 的抽取权重。

**依赖本系统**（硬）：

- `#10 失败与归位`：每日断链走同一归位但不算失败/不读不写 `FailRecord`（`#10 R12`、`#19 R9`）；`#10 R12/F4` 读本系统 `is_daily_run` 门控主线失败记录与新信息窗；本系统按 R11 排 tick 顺序。
- `#13 HUD 与结算界面`：计时器与省猴计数（唯一数字 HUD）；`#13 R14` 只读 `is_daily_run` 门控主线软提示。
- `#20 商业化与广告`：v2 的“看广告领提示”入口（如采纳，见其 Open Questions）。

**软依赖**：

- `#16 音频系统`：计时最后 10s 的心跳音（`#16 R11`，由本系统发事件）。
- `#14 表情与体态`：每日里的猴子表情。

## Tuning Knobs

| 参数 | 默认 | 安全范围 | 影响 |
|---|---:|---|---|
| `TIME_LIMIT` | `120` s | `90–180` | 每日限时（超时按 `R11` 收场） |
| `POOL_CANDIDATES` | `10` | `6–12` | 每日候选池大小（可小于池本身，`F1` 用） |

## Acceptance Criteria

- **GIVEN** 完成 A1-04，**WHEN** 打开主菜单，**THEN** 每日入口出现且池非空（`R1`/`F1`）。
- **GIVEN** 同一天两台设备（同本地时区、同池、**前一日 `days[]` 历史一致**），**WHEN** 进入每日，**THEN** 关卡 id 相同（`F1`；顺延依赖本地前一日记录）。
- **GIVEN** 连续两天且池 ≥ 2 关，**WHEN** 计算 seed，**THEN** 两天关卡不同（`F1` 偏移规则；池 = 1 时退化为同关）。
- **GIVEN** 每日关完成且 `used = optimal−1`（托举解）或 `used == optimal`（此时 `remaining = pool − used`，可能为 0，仅显示、不参与星级），**WHEN** 按 `#11 F1` 算星，**THEN** 均为 3★；`used = optimal+1` → 2★；`used ≥ optimal+2` → 1★（`#11 F1`；`remaining` 不参与星级）。
- **GIVEN** 每日超时（未同时判胜），**WHEN** 计时归零，**THEN** 同一帧冻结 `TimeoutSnapshot{level_id,used}`（`used` 为 #5 R5 当下已挂载数）；1.0s 后出现 `#13 R4` 超时面板（②=`snapshot.used`、③=—、0 星、唯一「回主菜单」），期间不播归位、不写 `FailRecord`/`pending`/`daily.days`、`best_stars` 不变（`R11`）。
- **GIVEN** 每日判胜（含与超时同帧），**WHEN** 该 tick 的 `#5 R13` 入口 A/B 已产生 `terminal_won=true` 与尚未结算的 `last_win`，**THEN** `#19` 在 `#5` 之后先读到该状态（不依赖事件直接转发），以 `last_win` 停表并写每日记录一次，判胜优先：显示 `#13 R3` 的每日胜利变体（主「回主菜单」+ 次「重玩本日」），不触发 `TimeoutSnapshot`/超时面板（`R11`、`#13 R4`）。
- **GIVEN** 每日超时零帧正在拖拽或有在途归位，**WHEN** `#19 R11` 调用 `#10.enter_timeout_closeout()`，**THEN** 同帧 `timeout_closed=true`、输入锁上升沿取消拖拽、在途归位只被丢弃且不发 `RestoreFinished`；`#19` 未直接调用 `set_input_locked`；点「回主菜单」/开下一局前调用 `leave_timeout_closeout()` 后 `timeout_closed=false` 且锁已清，并跟随调用 `#5.reset_attempt()`、`#7.reset_attempt()`：`used/decoy_used=0`、旧 Joint 含 BROKEN 记录删除、`terminal_won/break_pending=false`、版本 +1，且 `snapshots_frozen=false`、`drag_origin` 清空（`R11`、`#10 R8b`、`#5 R11a/R14`、`#7 R3b`）。
- **GIVEN** 每日超时归零与 `#10` ⑤ 到期同 tick，**WHEN** 本 tick 执行，**THEN** 按 `#5 R13` → `#19` 计时判定 → `#10` 归位推进；`#19` 先 `enter_timeout_closeout()` 丢弃在途归位，⑤ 不发生，`TimeoutSnapshot.used` 是丢弃前 `#5` 的已挂载数（不是 0）。
- **GIVEN** 从主线进入每日（重玩或与主线同 `level_id`），**WHEN** 载入前读 `#19.is_daily_run`，**THEN** 为 true；每日归位不读/不写主线 `FailRecord`、不增 attempt、`has_new_info=false`，`#11 R13` 不调用 `clear_fail_record`；`timeout_closed` 期间仍为 true；回主菜单或开始主线前为 false。
- **GIVEN** 每日胜利结算（`terminal_won==true`）且 `#5.break_pending==false`、`#10.RestoreState==IDLE`、`#10.timeout_closed==false`，**WHEN** 点 `#13 R3` 主按钮「回主菜单」并开始主线，**THEN** 该普通离场允许发生，`#19` 在载入主线前把 `is_daily_run` 置 false；主线判胜/记录不再按每日分支处理。
- **GIVEN** 每日内使用诱饵猴，**WHEN** 看剩余计数，**THEN** `remaining = pool − used`（`F2`，诱饵只在 `used` 里记一次）。
- **GIVEN** 当天重打更好成绩（用更少猴或同样猴更快），**WHEN** finalize，**THEN** 覆盖更好值（`R8`）。
- **GIVEN** 记录超过 7 天，**WHEN** 写入，**THEN** 裁剪最旧（`R7`）。
- **GIVEN** 在每日关里通关，**WHEN** 打开关卡选择，**THEN** 主关 `best_stars` 与 `best_used` 不变（`R5`/`#18 R8`）。
- **GIVEN** 设备时间调回昨天，**WHEN** 进入每日，**THEN** 判定为昨天那一关（`F1`/Edge Case），不报错。
- **GIVEN** 新存档未解锁 A2，**WHEN** 池被构造，**THEN** 池只含 A1 的非教学关（`R2`，不会抽到 A2 关）。

## Open Questions

| ID | 问题 | 状态 | 负责人 | 目标 |
|---|---|---|---|---|
| Q1 | 每日排行榜（本地/联网）是否首版做 | 待定 | 制作人 | 上线前 |
| Q2 | 每日奖励是否改成“解锁一次图鉴/皮肤”，v2 经济引入后重议 | 待定 | 主设计师 | v2 规划 |
| Q3 | 池是否包含角色变体（`#2` 的变体猴） | 待定 | 主设计师 | `#2` 定稿后 |

## 相关文档

- `docs/game-design/02-设计方案.md` §7.2（每日挑战）、§5.9（结算与省猴）、§8.6 R4（池大小）、§12.2（奖励候选）
- `design/gdd/save-and-data-safety.md` R9（`daily.days[]`、裁剪）
- `design/gdd/stars-and-results.md`（`F1` 星级判定）
- `design/gdd/hud-and-results.md`（计时器 HUD）
- `design/gdd/acts-and-progress.md`（入口条件与已解锁幕）
- `design/gdd/monkey-pool.md` F3（加权抽取）
- `design/gdd/monetization-and-ads.md`（v2 广告入口）
