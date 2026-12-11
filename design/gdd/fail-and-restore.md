# 失败与归位（Fail & Restore）

> **Status**: Draft
> **Author**: 主设计师
> **Last Updated**: 2026-12-10
> **Source**: `docs/game-design/02-设计方案.md` §5.8/§5.8.1/§5.9.2/§9.3/§11.2、`docs/game-design/03-Godot技术方案.md` §6.2/§6.5（§6.5 已标 superseded）、`design/gdd/systems-index.md`（系统 #10）

## Overview

本作没有“失败画面”。链条断了（`#8`）之后，**猴群自己爬回原位**——这件事本身就是重试：玩家看着它们回来，然后接着试。

本系统负责：**归位演出的时序、可见性、状态复位的时点与信号、失败计数与“体检”触发**，以及一条只读的失败记录（供 `#6` 关卡评审使用；`#11` 不消费它）。它**不直接改 `used`/池/栖架**——复位由各系统的快照还原完成，本系统只负责开闸与验收。

## Player Fantasy

玩家做错了，但**没有人指责他**。落水的猴子上岸、抖水、各自跑回猴山，栖架上挑好的那几只被温柔地请回去，然后一切亮起来，可以再来一次。

这不是“重试”，这是**猴群的一次重整**：没有红字、没有 X、没有「再来一次」按钮，只有 1.8 秒的、可点击跳过的、猴子们自己回家的过程（`02 §5.8.1`）。

## Detailed Design

### 核心规则

| # | 规则 | 说明 |
|---|---|---|
| R1 | **归位的唯一入口 = `FallFinishedEvent`** | 断链坠落到达水面/地面的那一帧由 `#8` 发出（`#8 R5`）。唯一例外是 `#8` 的防御分支：子树为空时由 `#8` 发 `RestoreTrigger(EMPTY_SUBTREE)`（无 `break_point`，处理见 Edge：跳过 ①，②—⑤ 照常）。 |
| R1b | **“重开本关”不是归位** | 暂停菜单（`#13`）的“重开本关”= 真正**重载本关**（`#7` 按 JSON 序重摆、栖架清空），不走 1.8s 演出；两条路径的入口与语义互不替代。 |
| R2 | **复位基准 = 断链帧快照** | 猴山堆形、池序、栖架占用都还原为**断链那一帧**的快照（`LevelState.pile_snapshot` / `shelf_snapshot`，`03 §9.1`），而不是“尝试开始前”——玩家最后一次看到的就是断链瞬间。**暴露标记不在复位范围**（`R7` 要求它持久）。 |
| R3 | **五段时序固定** | ① 落水 0.4s（冒泡、水里聋猴互看）/ 落地 0.4s（扬尘、抖土）→ ② 上岸 0.5s（抖水粒子、沿水边排开）→ ③ 归堆 0.6s（跑回猴山、错峰见 F2）→ ④ 归架 0.3s（栖架半透明→实体）→ ⑤ 就绪（解锁）。总计 **1.8s**，**③ 固定 0.6s**（错峰在窗口内分配，不改变总长）。 |
| R4 | **点击加速 = 剩余时间压到 0.5s** | 第一次 TAP：`剩余时长 → 0.5s`，各阶段按比例缩短（`F3`），**不跳段、不回卷**；总时长 = `elapsed + 0.5`（与 `#5 F7` 一致）。一次有效，后续 TAP 忽略。若 TAP 落在 `elapsed > 1.3s`（剩余已不足 0.5s），取 `remaining_after_tap = min(remaining, 0.5)`：**只会更短，不会把归位拉长**（`F3`）。 |
| R5 | **`used` 冻结与清零的唯一时点** | 断链帧起冻结（`#5 AC16`，取脱钩前快照）；本系统在 ⑤ 完成时发 `RestoreFinished`，`#5` 监听它清零 `used`。本系统**不直接写** `used`。 |
| R6 | **栖架半透明 = 断链帧栖架快照** | ①—③ 期间，`shelf_snapshot` 里的 n 只（0≤n≤6）显示为半透明且**位置不变**；④ 后恢复不透明。半透明由 `#13` 设 `modulate.a`，本系统只给回调信号（`RestorePhase(PHASE1..PHASE4)`）。 |
| R7 | **病猴虚弱标记：跟随猴实体、本关持久** | 本次失败中受力暴露的病猴，标记跟随该猴（池里/链上/栖架上都可见，`#14` 画）；本关内持久；**通关或退出本关时转永久**（`#12 R8` 的落盘条件）。体检（`R10`）只负责即时呈现，**不是**落盘门槛。 |
| R8 | **归位期输入锁：唯一置位/复位点** | ① 首帧本系统调 `#5.set_input_locked(true)`，⑤ 帧调 `false`。锁定期 `#4/#5` 拒绝拖拽/吸附/挂载；**press 起始帧落在锁定期内的手势整段丢弃**（既不判点按也不判拖拽，`#4` 配合）。 |
| R9 | **不显示“失败”** | 归位全程不出「失败」「再试一次」字样；`#13` 在归位期只淡出关卡编号与星级；**池/栖架不隐藏**（③ 要看到猴子跑回猴山，`#13 R5`）。唯一文案是 ⑤ 解锁后的常规 HUD（`R12` 的软提示例外）。 |
| R10 | **体检：第 3 次失败即时、场景内、每关 1 次** | 第 `CHECKUP_AFTER` 次失败归位 ⑤ 后，**即时**在该猴身上亮出体检标记（不弹窗、不设“进关前”槽位）；**不经 `#20`、不占 `02 §11.2` 每日 5 次配额**；每关最多 1 次。呈现归 `#13`，不归 `#17`（`#17` 前 3 关零文字）。 |
| R11 | **失败不写存档（体检揭示除外）** | 失败次数、断点、暴露都不落盘；唯一落盘的是 `R10` 的永久标记（`#12` 写入）。失败后不插广告（`02 §5.8`）。 |
| R12 | **“每次失败换来新信息”降为可观测记录** | 本系统维护内存 `FailRecord{level_id, attempt, break_point, first_slip_child_id, exposed[], has_new_info}`；`attempt` = **本会话**该关第几次失败（重开本关清零，`#18 R7` 的 5 次阈值读它；`F4` 的 `fails[]` 与它同源、体检读 `fails[]`）；`has_new_info = (break_point/first_slip_child_id 变化) ∨ (exposed 非空)`。它不是运行期门槛：无新信息照常归位，只由 `#13` 在 ⑤ 后给一句“换个挂法”软提示，并把记录交给 `#6` 的关卡评审清单。**每日挑战不产生 `FailRecord`**（`#19 R9`），本系统在 daily 模式只做归位演出。 |

### 状态与接口

```
#8 FallFinishedEvent{break_point, first_slip_child_id, node_ids, cause, t_fall}
#8 RestoreTrigger(EMPTY_SUBTREE)                      ← 防御分支
        │
RestoreState: IDLE → PHASE1(0.4) → PHASE2(0.5) → PHASE3(0.6) → PHASE4(0.3) → IDLE
        │  进入 PHASE1：set_input_locked(true)、隐 HUD、栖架半透明
        ├─ TAP：remaining → 0.5s（F3，一次有效）
        ├─ pause/后台：计时冻结，恢复续播（不跳帧、粒子不重播）
        └─ 完成：RestoreFinished → #5 清 used、#7 按快照回位、#4 解锁、#13 恢复 HUD
```

- **写者单一**：本系统只写演出计时与 `FailRecord`；`used`/池/栖架由 `#5`/`#7` 在 `RestoreFinished` 里按快照自还原（消除三写者）。
- **不重建**：节点实例不销毁重建，只回位（避免 GC 峰值）。
- **计时**：由 restorer 自己的累加器驱动（`delta` 冻结），`Tween` 只做表现——切后台后从同一阶段继续（`03 §6.5` 的 `custom_step` 直推仅作参考，已标 superseded）。

### `FailRecord` 的三类输入（`R12`）

| 字段 | 来源 | 用途 |
|---|---|---|
| `break_point` / `first_slip_child_id` | `#8` | 与上一轮比较：同一断点 + 同一首松手 = 无新信息 |
| `exposed[]` | `#2`/`#3` 的“受力后现原形”事件（病猴、诱饵） | 本次新暴露即算新信息 |
| `attempt` | 本系统计数（每关） | 供 `#6` 评审清单（人工，不进校验器） |

- 关卡重开（`R1b`）会清空 `FailRecord`；归位不会。
- `water_changed` 字段删除（`#1 SL11` 一关内 `water_y` 不变，死字段）。

## Formulas

### F1 归位总时长

```
T_restore = 0.4 + 0.5 + 0.6 + 0.3 = 1.8 s        # ③ 固定 0.6s；错峰在 0.6s 窗口内分配（F2）
```

- 示例：任何 N 值（子树 1 只或 9 只）总长都是 1.8s；变化只体现在 ③ 内的起步密度。

### F2 归堆错峰

```
stagger   = min(0.06, 0.6 / max(1, N))            # 秒/只；N = 断链子树节点数
start_i   = i × stagger                           # 第 i 只（0-based）
```

- 示例：`N = 4` → `stagger = 0.06`，起步 0 / 0.06 / 0.12 / 0.18s（0.6s 内跑完）；`N = 20` → `stagger = 0.03`，最后一只 0.57s 起步（仍在窗口内）。
- 池内未动用的猴不参与归堆（它们在池里没动过）。

### F3 点击加速

```
remaining_after_tap = min(RESTORE_SKIP, remaining)  # 只缩不涨（elapsed > 1.3s 时 remaining < 0.5）
factor  = remaining / remaining_after_tap
stage'  = stage × (0.5 / remaining)               # 各剩余阶段等比缩短
stagger'= stagger × (0.5 / remaining)             # 错峰同比缩放（F2）
```

- 示例：在 ① 末（`elapsed = 0.4`，剩余 1.4s）TAP → 总长 `0.9s`，剩余四段按 `1.4/0.5 = 2.8` 压缩；④ 仍完整播放一次（约 0.11s）。
- 加速后错峰同步缩放，避免“段被压到 0.083s 但 stagger 仍 60ms”的溢出。
- 反例：`elapsed = 1.5s`（剩余 0.3s）时 TAP → `remaining_after_tap = min(0.5, 0.3) = 0.3`，总长不变，`factor = 1`（不把 1.8s 拉成 2.0s）。

### F4 失败计数与体检

```
fails[level_id] += 1（每次归位完成 ⑤）
if fails[level_id] == CHECKUP_AFTER and not checkup_offered[level_id]:
     checkup_offered[level_id] = true        # ⑤ 后即时呈现（R10）
通关该关 → fails[level_id] = 0、checkup_offered[level_id] = false
```

- 三个变量分离：`fails`（按 level 累计，通关清零）、`checkup_offered`（每关一次）、`checkup_used`（玩家是否点了体检，仅影响日志，不影响星级）。
- 默认 `CHECKUP_AFTER = 3`，可按幕覆盖（`02 §14.2` 的平均失败次数 0.8/1.6/2.4 → 建议第 1 幕 2、第 2 幕 3、第 3 幕 4）。

## Edge Cases

| 情况 | 结果 |
|---|---|
| 子树为空（`RestoreTrigger(EMPTY_SUBTREE)`） | 跳过 ①（不播落水），②—⑤ 照常；`FailRecord.break_point` 记空并标 `EMPTY`。 |
| 归位中又收到 `BreakEvent`（状态机错误） | 丢弃 + 告警；`#4/#5` 在锁定期本就拒绝挂载，正常不会发生。 |
| 归位中暂停/切后台 | 计时冻结、恢复续播；已播粒子不重播（不闪回）。 |
| TAP 落在 ⑤ 之后 | 无效；且按 `R8`，该 press 起始于锁定期内 → 整段手势丢弃，**不判点按、不拾起猴子**。 |
| 本次失败无新信息 | 照常归位（`R12`）；⑤ 后 `#13` 给“换个挂法”软提示，不弹窗、不惩罚。 |
| 猴池已空、无猴可归 | ① ② 播水面/空猴山，③ 仍 0.6s（不缩短，保持节奏）；④ 视 `shelf_snapshot` 而定。 |
| 栖架上 0 只 | ④ 用“亮起”代替 0.3s（总长仍 1.8s）。 |
| 玩家在 ⑤ 前一帧点暂停菜单 | 暂停菜单在锁定期禁用；解锁后可用（`R1b` 的重载是另一条路径）。 |
| 连续失败 5 次 | 体检只在第 `CHECKUP_AFTER` 次给一次（每关一次）；之后不再提示，避免骚扰。 |
| 归位期间 `#9` 若试图判胜 | 不变量：`RestoreState != IDLE ⇒ #9 不判胜`（链已脱钩、`used` 冻结；判胜只可能发生在同帧胜优先，此时本系统不启动归位）。 |

## Dependencies

**本系统依赖**（硬）：

- `#14 表情与体态`：`exposed[]` 的来源（`#14 F4` 的病猴受载判定），本系统只消费。
- `#8 断链与坠落`：`FallFinishedEvent`（唯一归位入口）、`RestoreTrigger(EMPTY_SUBTREE)`、`break_point`/`first_slip_child_id`；① 的落水分镜由本系统接演（`#8 R5` 在触水/触地瞬间交接，**下沉 0.4s 归本系统 ①**）。
- `#5 挂载状态机`：`set_input_locked(bool)`、`used` 冻结（`AC16`）与 `RestoreFinished` 后的清零、锁定期拒绝转移。
- `#7 猴池与翻找`：监听 `RestoreFinished` 按 `pile_snapshot`/`shelf_snapshot` 自还原；本系统不直接写池/栖架。
- `#1 场景与关卡结构`：`water_y`（① 水面）、猴山/栖架静态坐标（`#7` 还原时用）。
- `#2 猴子数据模型与图鉴`：`sick`/`decoy` 的暴露事件（`R12` 的 `exposed[]`）。

**依赖本系统**（硬）：

- `#11 星级与结算`：**不消费**本系统数据——失败不产生 `ResultRecord`，星只由判胜帧 `used`/`decoy_used` 决定（`#11 R2/R11`）。
- `#13 HUD 与结算界面`：归位期隐藏 HUD、栖架半透明（`R6`）、软提示文案、体检标记呈现（`R10`）、解锁后吞掉残留手势。
- `#14 表情与体态`：断点猴愧疚表情、湿润/抖水体态、病猴虚弱标记（`R7`）。
- `#16 音频`：冒泡、抖水、错峰脚步、“请回”轻提示音。
- `#6 关卡数据与校验`：`FailRecord` 作为关卡“失败方式”评审的只读输入（`02 R9`）。

**软依赖**：`#12 存档`（只写体检后的永久标记）、`#19 每日挑战`（计时口径：**归位时长不计入**，由 `#19` 引用）。

## Tuning Knobs

| 参数 | 默认 | 安全范围 | 影响 |
|---|---:|---|---|
| `RESTORE_TOTAL` | `1.8` s | `1.2–2.4` | 归位总节奏；>2.0s 会开始像“惩罚”。改动需同步 ①—④ 四段比例 |
| `RESTORE_SKIP` | `0.5` s | `0.3–0.8` | 点击后**剩余**时长（F3 的分子）；总长 = `elapsed + 0.5` |
| `STAGGER_PER_MONKEY` | `0.06` s | `0.04–0.10` | 归堆错峰上限（`min(0.06, 0.6/N)` 的实际值还会随 N 收紧） |
| `CHECKUP_AFTER` | `3` 次 | `2–5`（可按幕覆盖） | 体检触发失败次数（`R10`/F4） |

## Acceptance Criteria

- **GIVEN** 一次失败（`FallFinishedEvent`），**WHEN** 归位开始，**THEN** 阶段序列 ①0.4 → ②0.5 → ③0.6 → ④0.3 → ⑤，总时长 `1.8s ± 1 帧`（与 N 无关，`F1`）。
- **GIVEN** 归位进行到 ②（`elapsed = 0.4s`）时点击，**WHEN** `TAP`，**THEN** 剩余时间按 `1.4/0.5 = 2.8×` 压缩、总时长 `0.9s`，④ 仍完整播放一次，且 `stagger` 同步缩放（`F3`）。
- **GIVEN** 断链帧的快照（猴山/池/栖架），**WHEN** ⑤ 完成，**THEN** `pile_snapshot`/`shelf_snapshot` 的 n 只逐字段回到断链帧位置（`R2`），`#7` 执行、本系统只发 `RestoreFinished`。
- **GIVEN** 断链帧 `used = 5`，**WHEN** 归位 ②/③ 期间查询 `used`，**THEN** 读到 `5`（`#5 AC16` 的冻结），直到 ⑤ 后 `RestoreFinished` 才清零（`R5`）。
- **GIVEN** 归位期间按下并保持，**WHEN** ⑤ 之后才抬起，**THEN** 整段手势被丢弃，`#4` 不进入 `TAPPED/PICKED`、猴子不被拾起（`R8`）。
- **GIVEN** 同一关第 3 次失败（`CHECKUP_AFTER = 3`），**WHEN** ⑤ 完成，**THEN** 体检标记即时出现在该猴身上（无弹窗、不占广告配额），且 `fails` 不因退出本关而清零（`F4`）。
- **GIVEN** 栖架快照 n = 4，**WHEN** 归位 ①—③ 期间观察，**THEN** 这 4 只半透明且位置不变；④ 后恢复不透明（`R6`）。
- **GIVEN** 子树为空（`RestoreTrigger(EMPTY_SUBTREE)`），**WHEN** 归位，**THEN** 不播 ①、其余段照常、`FailRecord` 标 `EMPTY`，无异常（`R1` 防御分支）。
- **GIVEN** 两次失败断点相同且无新暴露，**WHEN** 第 2 次归位完成，**THEN** 仍正常解锁，`FailRecord.has_new_info == false`，`#13` 展示软提示（`R12`）。
- **GIVEN** 暂停菜单“重开本关”，**WHEN** 执行，**THEN** 走重载路径（`R1b`）：栖架清空、池按 JSON 序重摆、不播 1.8s 归位。

## Open Questions

| ID | 问题 | 状态 | 负责人 | 目标 |
|---|---|---|---|---|
| Q1 | ① 的“水里聋猴互看”是否需要独立演出预算（与 `#14` 体态是否打架） | 待定 | 主设计师 | 原型后 |
| Q2 | 归位期是否降低音效音量（戏剧性 vs 催促感） | 待定 | 音频设计 | 音频系统立项时 |
| Q3 | 加速到 0.5s 时 ④ 只有约 0.11s，栖架半透明→实体的过渡是否够快 | 待定 | 技术美术 | 首次真机测试后 |

## 相关文档

- `docs/game-design/02-设计方案.md` §5.8（失败规则）、§5.8.1（归位五段/新信息/体检）、§11.2（体检与广告配额）、§14.2（平均失败次数）
- `docs/game-design/03-Godot技术方案.md` §6.2（断裂时序）、§6.5（已标 superseded）、§9.1（`pile_snapshot`）
- `design/gdd/chain-break-and-fall.md`（`#8 R5` 交接时点、`R13` 胜优先、事件 schema）
- `design/gdd/mounting-state-machine.md`（`used` 冻结 `AC16`、`set_input_locked`、`R13`）
- `design/gdd/monkey-pool.md`（快照还原、`R5` 栖架槽位）
- `design/gdd/moon-reach.md`（`RestoreState != IDLE ⇒ 不判胜` 不变量）
