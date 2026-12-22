# HUD 与结算界面（HUD & Results UI）

> **Implements Pillar**: Pillar 3（30 秒一局的节奏）、Pillar 1（物理要真，但不折磨）

> **Status**: Approved
> **Approved**: 2026-12-21 — 按用户当前 goal 的明确指令（继续 /design-review、更新评审记录与 systems-index，直至阶段门可重检），当前版本 design-review（lean）PASS，0 BLOCKER / 0 WARNING；主代理 + 只读代理复核，未经专家签核。
> **Author**: 主设计师
> **Last Updated**: 2026-12-21
> **Source**: `docs/game-design/02-设计方案.md` §3.1（竖屏构图）/§5.9/§5.9.2/§5.9.3（结算）/§6.3（无数字）/§13（教学零文字）、`docs/game-design/03-Godot技术方案.md` §10（存档口径）、`design/gdd/systems-index.md`（系统 #13）
> **Revision (2026-12-21)**: lead lean 自查修订（未经专家代理复核）：删除“链断且池空”的失败结算及 `RestoreFinished` 打开面板的路径；结算只读 `#11 WinSettlement`；每日超时只用 `#19` 快照；预览补 `#5` 当前 used / `#6 optimal` 与可测口径；新增游玩时长驱动和存档状态提示。
> **Revision 3 (2026-12-21)**: R14 软提示只对 `#19.is_daily_run==false` 且 `RestoreFinished.source==&"OVERLOAD"` 的 `has_new_info==false` 触发；空子树不触发。
> **Revision 4 (2026-12-21)**: 在 `#5.break_pending==true`、`#10.RestoreState!=IDLE` 或 `#10.timeout_closed==true` 时禁用「退出本关」；普通可退出对局保留 `FailRecord`（`#10 R1c`）。R5 状态表补 `#19 R11` 接管丢弃归位分支；同步 `UILayer/UI` 路径口径。
> **Revision 2 (2026-12-21)**: lead lean 自查修订（未经专家代理复核）：胜后冻结统一归 `#5 R13` 的 `terminal_won`（`#9` 不写状态/不冻结/不取消拖拽，`#5` 不调 `set_input_locked`）；`WinEvent` 由 `#5` 原样转发给 `#11`；`#10` ⑤ 先回 `IDLE` 再解锁再发 `RestoreFinished`，`#5 R14` 在该信号里清 `used`；R14 只对主线生效且只读 `RestoreFinished.has_new_info`；补齐断链归位与验收引用。

## Overview

本作的 HUD 极简到接近**没有 HUD**：屏幕里只有树、月亮、和一圈猴子。它存在的唯一理由是回答两个问题——“这关打完了吗？”和“我还能怎么进去？”

因此本系统只管：**关卡内不挡视线的常驻元素、归位期隐藏、结算画面、菜单、设备形态遮罩**。负载、成败反馈**不走 HUD**（走表情/动作/声音，`02 R5` 的硬规则）。

## Player Fantasy

玩家几乎意识不到界面存在。抬头看见月亮悬在枝头上——那本身就是目标；低头看见池里还剩两只猴、栖架上还有一只——那本身就是余量。结算时几只没派上用场的猴子慢悠悠爬上枝头坐着，那本身就是“你还留了后手”。

## Detailed Design

### 核心规则

| # | 规则 | 说明 |
|---|---|---|
| R1 | **局内零数字** | 关卡内**不显示**任何负载数字、进度条、百分比、计时器。余量由世界层的猴实体表达（池 + 栖架合计，见 R2）；目标由月亮距离表达。唯一例外：`#19` 每日挑战的计时器与其“省猴”计数（由 `#19` 提供数值，本系统只渲染）。 |
| R2 | **常驻元素只有 2 件 + 世界层余量** | ① 左上：关卡编号（如 `A1-03`，仅第 4 关起；前 3 关空）② 右上：3 颗星槽（填充按 `R8` 的实时预览，**不是固定空心**）。**底部不设 HUD 元素**：池/栖架是 `#1` 的 world 层（z=30），**不是 HUD**，不得隐藏（归位期也要看得见猴子跑回猴山）。 |
| R3 | **结算画面内容** | **主线/每日胜利**：`#5 R13` 原样转发 `WinEvent`，`#11` 在该判胜帧冻结 `WinSettlement`；本系统只取这个只读视图 `WinSettlement{record, optimal, pool, remaining}`。三行 + 三颗星：① 够到了吗（填“够到了”）② 用了几只（`record.used`，含诱饵）③ 省了几只（`settlement.remaining = pool − used`，即上枝数量）；行下方**只点亮 `record.stars` 颗星**，其余星保持空心（`#11 F1`；播放见本文件 `F2`）。主画面 = 未用掉的猴子坐在枝头。**主线按钮**：主按钮「下一关」+ 次按钮「重玩本关」。**每日胜利**：同一三行 + 星，主按钮「回主菜单」+ 次按钮「重玩本日」；不写主线 `levels`/`pending`。**每日超时**另按 R4：①“超时”② `TimeoutSnapshot.used` ③ `—`，星全空。本面板不显示失败次数、诱饵标记或用时。 |
| R4 | **面板触发、时点与数据源** | **主线胜**：`#5 R13` 的入口 A/B 原样转发 `WinEvent` 后，`#11` 冻结的 `WinSettlement` 交本系统并保存在 `active_settlement`；`WIN_FX_DONE` + `RESULT_GAP` 后显示 R3。**每日胜**：同一时点、同一 `WinSettlement`（不读 `#12.pending`）。**每日超时（仅 `#19 R11`）**：本系统接收 `TimeoutSnapshot{level_id, used}`（`used` 为零帧冻结值）；`t_timeout_frame + 1.0s`（#19 的收场结束）后显示 R3 的超时变体：①“超时”② `used` ③ `—`，0 颗亮星，**唯一主按钮「回主菜单」**，无“重玩/下一关”，不播归位、不写 `pending`/每日记录。**主线断链不显示结算面板**：只走 `#10 R1/R9` 的归位（本文件 `R5`），`RestoreFinished` 每次归位都会发，但永不打开面板；不存在“链断且池空→本局结束”的终局状态。 |
| R5 | **归位期只隐藏编号与星** | `#10` 归位期间淡出编号/星（`HUD_FADE=0.2s`），**不隐藏 Pile/Shelf/MonkeyLayer**（`#10 R3` 的 ③ 归堆正是要看猴子跑回猴山）；`#10` 的五段完成后先写 `RestoreState=IDLE` → 调 `set_input_locked(false)` → 才发 `RestoreFinished`（`#10 R8`），本系统收到 `RestoreFinished` 才恢复 HUD、回到对局；**不会出现结算面板**。`#5` 在其 `RestoreFinished` 处理中按 `#5 R14` 清 `used`/`decoy_used`，`RUN` 的预览必须读清零后的实时值，不缓存归位前的 `used`。归位期间栖架 `modulate.a` 由本系统按 `#10 R6` 的回调阶段设置（`#10` 只发 `RestorePhase`）。**空子树跳过 PHASE1**：`RestoreTrigger(EMPTY_SUBTREE)` 进入时 `RestoreState` 直接为 `PHASE2`，没有也不补发 PHASE1 事件；本系统以 `RestoreState!=IDLE`（或收到的首个 `RestorePhase`）进入 RESTORE，在同帧开始 `HUD_FADE=0.2s` 淡出，不等待不存在的 PHASE1，也不自行倒计 1.8s；仍只等 `RestoreFinished` 恢复 HUD。空子树总长 1.4s（`#10 R3/F1/skipped_phase1`），与正常 1.8s 走同一 RESTORE 分支。 |
| R6 | **教学零文字（`02 §13`）** | 前 3 关 HUD 无文字标签（按钮除外）；文字首次出现在第 4 关。R16 的系统级存档状态条不属于关卡 HUD，不受此条限制。 |
| R7 | **安全区与触控** | 基准分辨率 **1080×1920**（`project.godot`）；安全区用 `DisplayServer.get_display_safe_area()`，HUD 用 `Control` 锚点适配；可点元素 ≥ 48 dp（≈ 132 px @1080，≈1.3 格）；文字/星加暗底板或 2 px 描边保证对比度。 |
| R8 | **星的三个口径（不混用）** | **局内预览**：对局中星槽 = `#11 F1(#5 R5 当前 used, #5 当前 decoy_used, #6 当前关 optimal)` 的实时投影；开局 `used = 0` → `F1` 的 `<=` 分支为 3 颗亮星；每次挂载/退池/诱饵使 `used` 或 `decoy_used` 变化，即同帧重算，判胜前**可升可降**（退池升、挂猴/诱饵降；PROTECTED 诱饵不退）。**结算**：判胜帧起冻结为 `WinSettlement.record.stars`，HUD 星槽与面板星**只读同一个已冻结值**，不再读 `#5`。**存档**：`#12 R6` 的 `max(旧, 本局)`；三处不互相覆盖。 |
| R9 | **暂停入口（左边缘 + 顶部带，优先于拖拽）** | 无可见按钮（防误触）；`ESC`/系统返回键；或按住屏幕**左边缘 40 px 带**或**顶部 1.5 格带** 0.5s 呼出。优先级：若按下点命中猴子（`#4` 的拾取半径）则不进入暂停判定；菜单：继续 / 重开本关（`#10 R1b` 重载）/ 设置 / 清除进度（R11）/ 退出本关。**当 `#5.break_pending==true` 或 `#10.RestoreState!=IDLE` 或 `#10.timeout_closed==true` 时，「退出本关」禁用、无响应、零写入**（`#10 R1c`）；`timeout_closed==true` 时不存在暂停菜单，仅 `#19 R11` 超时面板的「回主菜单」。只有 `break_pending==false && RestoreState==IDLE && timeout_closed==false` 时正常退出可用：不调用 `#10.start_restore` 或 `clear_fail_record`，主线 `FailRecord` 保留。 |
| R10 | **色盲与可读性** | 星级双编码（实/空 + 形状）；病猴标记形状+颜色双编码（`#14`）；文字与星加底板/描边（R7）；对比度 ≥ 4.5:1。 |
| R11 | **清除进度** | 菜单内，长按 2s 确认；调 `#12 R11`，不动 `settings.cfg`。`SaveStore.mode == READ_ONLY` 时按钮禁用并显示原因，不触发写（R16；`#12 R15`）。 |
| R12 | **设备形态遮罩** | 横屏 → 全屏“请竖屏”遮罩（`#1 E6`）；**宽于 9:16（宽高比 > 0.5625）** 的屏幕（含 4:3 平板）→ 一律全屏遮罩，不进入玩法（与 `#1 E6` 同一判据）；遮罩画在 UILayer 最上层，不进入玩法。**场景路径公布**：遮罩根 = `UI/DeviceMask`，暂停按钮组 = `UI/SystemButtons`，暂停面板 = `UI/PauseMenu`（均为 `#1 SL9` 的 `UILayer/UI` 下子节点；下文 `UI/…` 均为 `UILayer/UI/…` 的短路径）；`#17 F3` 只豁免这三条路径。 |
| R13 | **结算构图（未用猴上枝）** | 位置由 `#1` 的枝坐标给；数量 = `WinSettlement.remaining`（= `pool − used`，仅显示口径，不落盘）；每日用 `#19` 提供的同一口径 `remaining`。可见上限 `MAX_PERCH = 6`，超出的用“树后探头”补足；摆位避让月亮。 |
| R14 | **主线软提示（仅主线；`#10 R12/F4`）** | 仅当 `#19.is_daily_run==false`、第 4 关起、`#10 RestoreFinished.source == &"OVERLOAD"` 且 `has_new_info == false` 时，归位 ⑤ 后给一句 ≤12 字软提示（如“换个挂法”），每关 1 次，不弹窗；`has_new_info` 只取 `#10 RestoreFinished.has_new_info`（该 bool 由 `#10 R12/F4` 在 ⑤ 计算），本系统不自算。每日断链与 `source == &"EMPTY_SUBTREE"`（其 `has_new_info=false`）都不触发；由本系统渲染，文案表归本文件。 |
| R15 | **游玩时长驱动** | `#13` 每帧只在**对局中**（关卡已载入至判胜帧/超时/退出之间，且未暂停、未切后台；**含 `#10` 归位**，不含胜利演出/结算/菜单）调 `#12.add_playtime(dt)`。暂停只停止累计、不调 `flush_playtime()`；切后台/退出才调 `#12.flush_playtime()`（`#12` 的其余写点不变，暂停不清待写时长）；本系统不自设计时显示（R1）。 |
| R16 | **存档状态提示** | 读 `#12 R15` 的 `SaveStore.mode` 与 `write_failed/write_recovered`。`READ_ONLY`：启动读取后显示**全局持久状态条**“游戏已更新：只读模式，进度不会保存”，不弹窗、不阻断玩法、不清 pending；同时禁用 R11 清除进度。I/O 写失败：一次不阻断的 toast“进度暂未保存，稍后会重试”；后续保存成功即消失（`write_recovered`）。状态条/toast 是系统层，不占 R2 的 HUD 两件，不受 R6 教学文字边界限制。 |

### 星槽与面板状态机

| 状态 | 进入 | 星槽读数 | 退出 |
|---|---|---|---|
| `RUN`（对局） | 进入关卡/载入完成、`RestoreFinished` | `R8` 实时预览（`F4`），每次 `used/decoy_used` 变化同帧重算 | 判胜 → 冻结 `WinSettlement` 并进入 `WIN_FX`；`#10` 归位 → `RESTORE`；超时 → `TIMEOUT_CLOSEOUT` |
| `RESTORE`（归位） | `#10` 进入归位 | 0.2s 淡出编号/星（R2/R5），不读新预览、不弹面板 | `RestoreFinished` → `RUN`；`#19 R11` 超时接管丢弃在途归位 → `TIMEOUT_CLOSEOUT`（不发 `RestoreFinished`/`RestorePhase`） |
| `WIN_FX`（胜演） | 判胜帧保存 `active_settlement` | 只用 `active_settlement.record.stars` 定格；不再读 `#5` | `WIN_FX_DONE` → 等 `RESULT_GAP` → `PANEL` |
| `PANEL`（胜利结算） | `WIN_FX_DONE` + 0.3s | 面板星 = `active_settlement.record.stars`；上枝 = `.remaining` | 下一关/重玩；每日回主菜单/重玩本日 |
| `TIMEOUT_CLOSEOUT`（每日超时收场） | `#19 R11` 零帧保存 `TimeoutSnapshot` | 收场期间不计预览；1.0s 后 `PANEL` | 超时面板只有「回主菜单」 |

- 以上是本文件负责的 UI 状态；不是新的玩法状态机。`PANEL` 数据始终来自 `active_settlement`/`TimeoutSnapshot`，从不读 `#12.pending`。
- 跳演（点屏）只提前触发 `WIN_FX_DONE`，不改变 `active_settlement` 与面板内容（F1）。

### 界面清单

| 界面 | 何时 | 数据来源 |
|---|---|---|
| 关卡内 HUD（编号/星） | 游玩中 | 本系统 + `#5` 当前 used/decoy_used + `#6 optimal`（R8/F4） |
| 主线胜利结算画面 | `WIN_FX_DONE` + 0.3s | `#11 WinSettlement`（不是 `#12.pending`） |
| 每日超时结算画面 | 零帧 + 1.0s | `#19 TimeoutSnapshot`（R4） |
| 暂停菜单 / 设置 | 左边缘/返回键 | `#12 SettingsStore` |
| 软提示条 | 归位 ⑤ 后（`#10 R12`） | `#10` |
| 关卡选择 / 幕地图 | 主菜单 | `#18`（进度/解锁） |
| 图鉴 | 主菜单 | `#12` + `#2` |
| 设备形态遮罩 | 横屏/过宽竖屏 | 本系统 |
| 每日挑战 HUD（计时/省猴） | 游玩中 | `#19` |
| 存档只读条 / 写失败 toast | 启动 / 写失败 | `#12 R15` |

- 前 72 小时只做 HUD/结算/暂停/遮罩；图鉴与关卡选择在 `#18` 落地后接。

## Formulas

### F1 面板出现时刻

```
t_panel_win = t_win_fx_done + RESULT_GAP                       # RESULT_GAP = 0.3s；t_win_fx_done 由 #11 发信号
t_panel_timeout = t_timeout_frame + 1.0                         # 1.0s = #19 R11 的超时收场；期间不显面板
```

- 示例：判胜 05.0s → 胜利演出 1.2s（`#16 R7` 短乐 + 上枝）→ 06.2s 发 `WIN_FX_DONE` → 06.5s 面板出现。若玩家跳过胜利演出（点屏）：`t_win_fx_done` 立即触发 → 0.3s 后面板。
- 示例：每日计时 120.0s 归零 → 播放 1.0s 收场 → 121.0s 显示超时结算；判胜与零帧同帧时按 `#19 R11` 判胜优先，不进入超时分支。

### F2 星级播放 / 面板行展示

```
row[i].start = i × RESULT_ROW_STEP            # i = 0,1,2；默认 0, 0.1, 0.2s
t_rows_end = 3 × RESULT_ROW_STEP              # 默认 0.3s
t_stars = t_rows_end + STAR_START_DELAY       # 默认 0.5s
star[j].start = t_stars + (j-1) × STAR_STEP   # j = 1..N；N = active_settlement.record.stars
只点亮 j ≤ N；其余星保持空心，没有点亮音（#16 R12）
skip: 点屏 → 立即全显（三行 + 最终星态，含应保持空心的星）
```

- 默认 `RESULT_ROW_STEP=0.1s`、`STAR_START_DELAY=0.2s`、`STAR_STEP=0.15s`。示例：第 4 关首次结算，三行在 0.3s 内出齐，0.5s 起逐颗点亮；3★ 到 0.95s 完成。
- 示例：2 星局 → 第 1、2 颗分别于 0.5s、0.65s 开始点亮（0.8s 完成）；第三颗保持空心并在 0.8–1.0s 轻微抖动 0.2s（`#14` 冷汗档，不新增姿态），不弹文字。1 星局只亮第 1 颗，其余保持空心。
- 跳过：三行立即全显，星立即呈最终 `N` 颗亮星，此后再次点屏无变化。

### F3 安全区与触控

```
safe = DisplayServer.get_display_safe_area()      # 真实安全区
tap_min = 48 dp ≈ 132 px @1080×1920
edge_band = 40 px（左）; top_band = 1.5 格 = 150 px（顶）
```

- 示例：刘海屏四周由系统给安全区；HUD 锚点自动内缩，不做“5% 硬编码”。

### F4 局内星预览（唯一真值）

```
preview_stars(t) = #11 F1(#5.current_used(t), #5.current_decoy_used(t), #6.level(level_id).optimal)
# 只用于 RUN 状态；F1 在 used = 0 时按 used <= optimal 分支返回 3
# 每次 used/decoy_used 改变，同帧重算；进入 WIN_FX 后不再调用，改用 active_settlement.record.stars
```

- 示例（`optimal = 3`、无诱饵）：`used = 0` → 3 亮；`used = 4` → 2 亮；退池使 `used = 3` → 3 亮（`#5 R5`）；挂上有效诱饵使 `decoy_used ≥ 1` → 按 `#11 F1` 封顶 2 亮（即使 `used <= optimal`）。
- `#13` 不调用 `#4 preview_ratio`：那是拖拽吸附预览，不预测星级；R8 只读已提交的 `#5` 当前计数。

## Edge Cases

| 情况 | 结果 |
|---|---|
| 判胜瞬间玩家正在拖拽 | `#5 R13` 置 `terminal_won` 并原样转发 `WinEvent`；`#4 R9` 收到后取消该次拖拽。星槽在同一判胜帧冻结为 `#11 WinSettlement.record.stars`，不触发 `#10` 归位、不隐藏编号/星（R4/R8）。 |
| 面板出现前点屏 | 跳过胜利演出（F1）；面板按 `WIN_FX_DONE+RESULT_GAP` 出现。 |
| 面板出现后连点「下一关」 | 首次生效，后续忽略。 |
| 星级动画/三行中点屏 | 立即全显（F2）；不会改变 `active_settlement`。 |
| 主线断链、池中已无可挂猴 | 只走 `#10` 归位；`RestoreFinished` 后回到对局；**没有结算面板、没有 `ResultRecord`/pending、没有 `TimeoutSnapshot`**（R4/R5）。 |
| 每日关里断链 | 不弹结算面板；照常归位、倒计时继续，直到 `#19 R11` 超时收场（R4）。 |
| 横屏进入 | 显示“请竖屏”遮罩，暂停玩法；切回竖屏后恢复（R12）。 |
| 4:3 竖屏平板 | 显示“请用更高屏幕”，不进入玩法（R12）。 |
| 按住左边缘但命中猴子 | 进入拖拽而非暂停（R9 优先级）。 |
| 前 3 关 | 编号空、无软提示、无文字（R6/R14；R16 系统条除外）。 |
| 每日挑战 | 唯一数字 HUD：计时器 + 省猴数（顶部中间），由 `#19` 驱动（R1 例外）。 |
| 未用猴超过 6 只 | 6 只上枝，其余“树后探头”（R13）。 |
| 切后台再回来 | RUN 按当前真值重建预览；已进入 PANEL 则按 `active_settlement` 重建，不回放动画（R8/F2）。 |
| 只读模式 | 显示启动只读条（R16）；面板仍显示已冻结的 `WinSettlement`；`#12` 不落盘；清除进度禁用。 |
| I/O 写失败 | 只弹一次非阻断 toast；后续成功保存（`write_recovered`）后消失，不阻止面板与下一关（R16）。 |
| 暂停/切后台/结算 | 不调 `add_playtime`；切后台/退出调用 `flush_playtime`；归位期间仍计时（R15）。 |
| 判胜瞬间与每日超时同帧 | `#5 R13` 的 `WinEvent` 成立即判胜优先（`#19 R11`），走胜利面板 `WinSettlement`，不发 `TimeoutSnapshot`（R4/F1）。 |

## Dependencies

**本系统依赖**（硬）：

- `#5 挂载状态机`：当前 `used`/`decoy_used`（含托举者、退池/重提，`R5`）驱动 R8/F4 预览；`R13` 转发 `WinEvent` 并置 `terminal_won` 冻结胜后状态；`R14` 在 `#10.RestoreFinished` 时清 `used`；`R9` 读 `#5.break_pending` 执行退出闸门（R1c）。
- `#6 关卡数据与校验`：当前关 `optimal` 与 `pool`（`D3/D7`）驱动预览、剩余数与星级显示。
- `#11 星级与结算`：`WIN_FX_DONE`、只读 `WinSettlement{record, optimal, pool, remaining}`、`F1` 星级；**不再依赖 pending**。
- `#10 失败与归位`：归位期隐藏编号/星的时点、`RestoreFinished` 后恢复（归位不打开面板）、⑤ 顺序（`#10 R8`：写记录 → `IDLE` → 解锁 → `#10` 固定同步派发 `RestoreFinished`）、软提示只看 `source==&"OVERLOAD"` 的 `RestoreFinished.has_new_info`（`#10 R12/F4`）；`EMPTY_SUBTREE` 不触发；`R9` 读 `#10.RestoreState` 与 `timeout_closed` 执行 `#10 R1c` 的退出禁用/离场门。
- `#12 存档`：`SettingsStore`（音量/震动/画质）、`dex_seen`、清档（`R11`）、`SaveStore.mode` 与写失败提示（R16）、`add_playtime/flush_playtime`（R15）。
- `#18 章节解锁与进度`：关卡编号、下一关、关卡选择数据。
- `#19 每日挑战`：计时器与省猴数（唯一数字 HUD）；`TimeoutSnapshot{level_id, used}`、每日胜利 `WinSettlement` 与 `remaining`（R4/R13）；只读 `is_daily_run` 门控 R14。
- `#1 场景与关卡结构`：枝坐标（结算构图）、Pile/Shelf 世界层位置（不隐藏）。

**MVP 边界**：#18（Alpha）与 #19（Full Vision）不属 MVP。MVP 只交付主线 HUD/结算的其余部分；依赖 #18 的关卡编号、「下一关」、关卡选择数据，以及依赖 #19 的每日计时/省猴数/`TimeoutSnapshot`/每日结算/每日 `remaining`，随 #18/#19 交付，不进 MVP 验收（对应 AC 中涉及每日/下一关/关卡选择的延后验收）。R10 的病猴标记与 R14 的病猴 `has_new_info` 分支随 #14（VS）延后；MVP 内 `sick_revealed` 恒空，`has_new_info` 只由 #10 的“首次／断点不同”两支决定。

**依赖本系统**（硬）：

- `#16 音频系统`：按钮音、星点亮音、面板出现音（本系统触发）。
- `#14 表情与体态`：本系统保证 HUD 不遮挡角色层的标记（层级）。
- `#20 商业化与广告`（v2）：分享/广告入口的次要位。

**软依赖**：`#2`（图鉴页数据）。

## Tuning Knobs

| 参数 | 默认 | 安全范围 | 影响 |
|---|---:|---|---|
| `RESULT_GAP` | `0.3` s | `0.2–0.5` | `WIN_FX_DONE` 到胜利面板出现的间隔（F1） |
| `RESULT_ROW_STEP` | `0.1` s | `0.05–0.2` | 三行依次出现的间隔；`t_rows_end = 3 × 该值`（F2） |
| `STAR_START_DELAY` | `0.2` s | `0.1–0.4` | 三行结束到第一颗星开始点亮（F2） |
| `STAR_STEP` | `0.15` s | `0.1–0.3` | 每颗应亮星的点亮间隔（F2） |
| `HUD_FADE` | `0.2` s | `0.1–0.4` | 归位期编号/星淡出（R5） |
| `TAP_MIN_DP` | `48` dp | `44–64` | 可点元素最小尺寸 |
| `MAX_PERCH` | `6` | `4–8` | 结算上枝的猴数量上限 |

- 每日超时的收场固定 1.0s，来自 `#19 R11`，本文件不设第二个旋钮（F1）。

## Acceptance Criteria

- **GIVEN** 任意主线关卡游玩中，**WHEN** 截图，**THEN** 屏幕内没有负载数字/百分比/进度条/计时器（`R1`）。
- **GIVEN** `optimal = 3`、`used = 0`、`decoy_used = 0`，**WHEN** 进入关卡，**THEN** 3 颗星槽全亮（`#11 F1` 的 `used <= optimal`；`R8/F4`）。
- **GIVEN** `optimal = 3`、`decoy_used = 0`，**WHEN** `#5` 当前 `used` 从 3 变 4，再退池变回 3，**THEN** 星槽同帧 3→2→3 颗亮；**WHEN** 挂上有效诱饵使 `decoy_used ≥ 1`，**THEN** 即使 `used ≤ optimal` 也封顶 2 颗亮（`R8/F4`）。
- **GIVEN** 一次判胜得到 `active_settlement.record.stars = 2`，**WHEN** 从判胜帧到 `WIN_FX_DONE+0.3s` 观察 HUD 与面板，**THEN** HUD 星槽和面板星都等于同一个 `active_settlement.record.stars = 2`，不再读 `#5`；不存在“HUD 与 pending 可不同”的比较（`R8`）。
- **GIVEN** `optimal = 3`、`pool = 5`、`used = 4`、`decoy_used = 0` 判胜，**WHEN** 0.3s 后面板出现，**THEN** 三行为“够到了 / 用了几只 4 / 省了几只 1”、只点亮 2 颗星、上枝 1 只（`R3/R13`）。
- **GIVEN** 主线胜利且 `WIN_FX_DONE` 在 06.2s 发出，**WHEN** 到 06.5s，**THEN** 面板出现（`F1`）；点屏跳过演出同样在 `WIN_FX_DONE + RESULT_GAP` 出现。
- **GIVEN** 主线断链（即使池中已无可挂猴），**WHEN** 走完 `#10 R1/R9` 的归位、`RestoreFinished` 到达，**THEN** 从不出现结算面板、不生成 `ResultRecord`/pending，HUD 恢复；`RestoreFinished` 不能打开面板（`R4/R5`）。
- **GIVEN** 归位阶段 ①，**WHEN** 观察，**THEN** 编号/星淡出 0.2s，而池中猴子仍可见（`R5`）。
- **GIVEN** 空子树归位（`RestoreTrigger(EMPTY_SUBTREE)`，无 PHASE1 事件），**WHEN** `#10` 进入 `PHASE2`，**THEN** HUD 不等待 PHASE1，同帧以 0.2s 淡出编号/星并在首个 `RestorePhase(PHASE2)` 切半透明，约 1.4s 后只由 `RestoreFinished` 恢复；无结算面板（`R5`；`#10 R3/R8/F1`）。
- **GIVEN** 每日挑战计时在 120.0s 归零（未同时判胜），**WHEN** 到 121.0s，**THEN** 面板 ①“超时”②零帧 `used` ③“—”、0 颗亮星、只有「回主菜单」主按钮；不播 `#10` 归位、不写 `#12.pending` 或每日记录（`R4/F1`；`#19 R11`）。
- **GIVEN** 每日挑战胜利，**WHEN** 判胜演出结束 +0.3s，**THEN** 同 R3 三行 + 星，使用 `#11 F1` 与 `WinSettlement.remaining`；主「回主菜单」/次「重玩本日」；不写主线 levels/pending（`R3/R4`）。
- **GIVEN** 每日挑战断链，**WHEN** 归位完成，**THEN** 不弹结算面板、不使用 `RestoreFinished` 作为结算入口，计时继续直到超时或判胜（`R4`；`#19 R11`）。
- **GIVEN** 前 3 关，**WHEN** 游玩，**THEN** HUD 除按钮外无文字（`R6`；系统只读条除外）。
- **GIVEN** 1080×1920 与刘海屏，**WHEN** 进入结算，**THEN** HUD 在 `safe_area` 内、按钮 ≥ 48dp、对比度 ≥ 4.5:1（`F3`/`R7`）。
- **GIVEN** 左边缘按住 0.5s 且未命中猴子，**WHEN** 松开，**THEN** 暂停菜单打开；命中猴子则不打开（`R9`）。
- **GIVEN** 设置中调音量后重启，**WHEN** 检查，**THEN** 值保留（`settings.cfg`，`#12 R10`）。
- **GIVEN** 横屏，**WHEN** 运行，**THEN** 显示“请竖屏”遮罩且玩法暂停（`R12`）。
- **GIVEN** 未用猴 7 只，**WHEN** 结算，**THEN** 6 只上枝、其余探头（`R13`）。
- **GIVEN** `#19.is_daily_run==false`、主线第 4 关起且 `RestoreFinished.source==&"OVERLOAD"`、`RestoreFinished.has_new_info == false`，**WHEN** 归位 ⑤ 完成并收到 `RestoreFinished`，**THEN** 出现 ≤12 字软提示，每关最多 1 次；`has_new_info == true`（`#10 R12/F4`）时不出现（`R14`）。**GIVEN** `source==&"EMPTY_SUBTREE"`（即使 `has_new_info==false`）或 `#19.is_daily_run==true`，**THEN** 不出现。
- **GIVEN** 每日挑战断链，**WHEN** 归位完成收到 `RestoreFinished`，**THEN** 恢复 HUD 但不触发 R14 软提示（仅主线；`#19 R9`）。
- **GIVEN** 主线正常归位到 ⑤，**WHEN** 逐项观察，**THEN** 先写 `RestoreState=IDLE`，再 `set_input_locked(false)`，最后才发 `RestoreFinished`；`#5` 在该信号中按 `R14` 清 `used`，本系统只在信号后恢复 HUD（`R5`；`#10 R8`、`#5 R14`）。
- **GIVEN** 判胜瞬间 `#5 R13` 转发 `WinEvent`，**WHEN** 玩家仍在拖拽或点屏，**THEN** `#4 R9` 取消该拖拽、`#5 terminal_won` 拒绝新拾取/提交，`#5` 不调 `set_input_locked`、不调用 `#10.start_restore`（`#11 R13` 的 `clear_fail_record` 仍合法且不改 `RestoreState`）；本系统无额外 UI 锁（`R4/R8`；`#5 R13`）。
- **GIVEN** `SaveStore.mode == READ_ONLY`，**WHEN** 启动并游玩，**THEN** 持久状态条显示只读文案、清除进度禁用、玩法继续；判胜面板仍出现但 `#12` 不写 pending/levels（`R16`）；**WHEN** 一次写失败，**THEN** 一次 toast，不阻断；`write_recovered` 后消失。
- **GIVEN** 进入对局并完成 60s，随后暂停、切后台或打开结算，**WHEN** 检查，**THEN** 只在“对局中（含 `#10` 归位）”每帧调用 `add_playtime`；暂停/后台/胜利演出/结算不计；退出/切后台调用 `flush_playtime`（`R15`）。
- **GIVEN** `#5.break_pending==true`（slip/坠落/归位在途）或 `#10.RestoreState!=IDLE` 或 `#10.timeout_closed==true`，**WHEN** 尝试从 `R9` 暂停菜单退出本关（`timeout_closed` 时无此菜单），**THEN** 该项禁用、不响应、零写入，`#19.is_daily_run` 不翻回主线（`#10 R1c`）。
- **GIVEN** 普通对局 `break_pending==false && RestoreState==IDLE && timeout_closed==false`，**WHEN** 选择退出本关，**THEN** 允许退出且不调用 `#10.start_restore` 或 `#10.clear_fail_record`，已完成的主线 `FailRecord` 保留；随后 `#19` 才可把 `is_daily_run` 置 false。

## Open Questions

| ID | 问题 | 状态 | 负责人 | 目标 |
|---|---|---|---|---|
| Q1 | 结算面板是否恢复“三颗星”展示（`02 §5.9.2` 说“不显示三颗星”，`01 D6` 与 `02 §8.4` 又用星级做目标） | **已裁决（2026-12-11）：恢复三星动画**；落点 `R3`（面板含三星）+ `F2`（点亮时序），`02 §5.9.2` 同步改口径 | 主设计师 | 已完成 |
| Q2 | 软提示是否只在第 4 关起（第 1–3 关完全零文字） | 已决（2026-12-21）：只在第 4 关起（`R6`/`R14`）；第 1–3 关零文字 | 主设计师 | 已完成 |
| Q3 | 关卡选择界面是否显示“个人最佳（best_used）” | 已决（2026-12-21）：关卡选择显示 `best_stars` 与 `best_used`（同一条记录，`#18 R6`）；不显示 `optimal`/`remaining`（`#11 Q2`） | 主设计师 | 已完成 |

## 相关文档

- `docs/game-design/02-设计方案.md` §3.1（竖屏构图）、§5.9.2/§5.9.3（结算画面与三行）、§6.3（无数字）、§13（零文字）
- `docs/game-design/03-Godot技术方案.md` §10（存档口径）
- `design/gdd/stars-and-results.md`（`#11 WinSettlement`、`R8` 口径、`F1` 星级）
- `design/gdd/fail-and-restore.md`（`#10 R1/R3/R12`）
- `design/gdd/save-and-data-safety.md`（`#12 R13/R14/R15`）
- `design/gdd/level-data-and-validation.md`（`#6 D3/D7` 的 `optimal/pool`）
- `design/gdd/mounting-state-machine.md`（`#5 R5/R7` 的当前 `used`）
- `design/gdd/scene-and-level-structure.md`（`#1` 层结构、安全区、枝坐标）
