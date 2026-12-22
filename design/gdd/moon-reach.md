# 够月判定（Moon Reach）

> **Implements Pillar**: Pillar 3（30 秒一局的节奏）、Pillar 1（物理要真，但不折磨）

> **Status**: Approved
> **Author**: 主设计师
> **Last Updated**: 2026-12-21
> **Source**: `docs/game-design/02-设计方案.md` §1/§5.9/§5.9.1/§7.4/§8.5、`docs/game-design/03-Godot技术方案.md` §4.2（`moon_pos` / `moon_radius`）、`design/gdd/systems-index.md`（系统 #9）
> **Revision**: 2026-12-21 — lean 自查修订（未经专家代理复核）：判胜改为 `#5` 驱动的同帧求值入口，删除不存在的全局 `OVERLOAD` 门槛，托举者按真实挂载叶记账但不作判定锚点，`path_tip_id` 改用全局唯一 Port id，并补齐坐标单位、胜后状态所有权与边界 AC。二修：按最新 `#5 R13/R14` 明确入口 A/B 与一次转发均由 `#5` 独占，`#9` 不自行调用、不转发给 `#4/#11/#13`、也不向 `#8` 发事件；删除已关闭的 `#5` 待办。三修（2026-12-21，#9 fresh review 阻断）：新增 `reset_attempt()` 并唯一由 #5 R14/reset_attempt 调用；R8 用 `#5.is_supporter(port.owner)` 排除托举者端口；F1/F2/AC 例改为合法 TAIL_A 几何。四修：明确 `#9` 仅由 `#5 R13` 在 `#5.frozen==false` 时调用，输入锁唯一通道是 `#10 R8/R8b/R1b`。

## Overview

这是本作的**唯一胜利条件**：一条有效链上，某只猴的判定点进入月亮圆。没有分数、没有时间差 —— **够到了，就赢了；没够到、链断了，就失败**（`02 §5.7`）。

本系统负责：**判定点怎么算、什么时候查、哪些状态不允许判胜**。它不负责负载（`#3`）、不负责离线可解性（`#6`）、不负责星级结算（`#11`），也不自行改 `#5` 的链/窗口状态或 `#10` 的归位状态。

## Player Fantasy

玩家不是“赢了游戏”，而是**看着一只猴子的手尖，颤颤巍巍地碰到那轮月亮**。判定必须可信：视觉上碰到就判胜，没碰到也不能靠“差不多”混过去。一次判定、一次事件、一次快照，之后不再改口。

## Detailed Design

### 核心规则

| # | 规则 | 说明 |
|---|---|---|
| R1 | **唯一判胜条件** | 存在合格判定锚点的判定点 `p_reach`，使 `d ≤ moon_radius + REACH_EPS`（F1/F2）。不判贴图/动画/包围盒。 |
| R2 | **只由 `#5 R13` 的同帧入口触发** | `#5 R13` 独占调度与调用，且只在它自己的 `frozen == false` 时调用：入口 A = 任一成功提交写完全部状态且同帧 `#3.evaluate_all(chain)` 完成后调 `check(now_frame)` 一次；入口 B = 任一 `window_left` 本 tick 将归零，在写 `BROKEN`/发 `BreakEvent` 前调一次。同 tick 两者都成立时先 A，A 返回 `WinEvent` 即 `terminal_won` 冻结，不再做 B，也不断链。**不**逐帧轮询，**不**因拖拽预览/预告/归位/计时器单独触发；`#9` 不自行调用 `check`，也不自行判断 `frozen`（`#5.frozen` 含 `terminal_won/break_pending/timeout_closed/input_locked`）。 |
| R3 | **负载不是判胜资格门槛** | `#3.evaluate_all(chain)` 只返回 `Array[JointEval]`，没有全局 `OVERLOAD` 状态；判胜不是 `LEGAL` 状态门槛。`#9` 不读 `overloaded`/`band` 决定资格；窗口归零同帧的胜负由 `#5 R13` 先裁决。 |
| R4 | **`WinEvent` 是回报，不是状态写入** | 命中即发一次 `WinEvent` 并置本尝试的 `won` latch。`#9` 不写 `#5` 的 `ChainNode.state`/`window_left`/`used`，不发 `BreakEvent`，不调 `set_input_locked`、不调 `#10.start_restore`，也不直接调 `#4` 取消拖拽。胜后冻结归 `#5 R13`：入口 A/B 命中即 `terminal_won=true`、不发 `BreakEvent`，由 `#5` 把同一 `WinEvent` 原样转发给 `#4/#11/#13` 一次；`#9` 不自行转发，也不向 `#8` 发事件。 |
| R5 | **`used`/`decoy_used` 在判胜帧拍快照** | 从 `#5` 当前计数同帧拷贝，随 `WinEvent` 交给 `#11`。`used` 采用 `#5 R5` 的唯一语义（当前挂链节点数，含托举者；取下一只链尖退 1，重新挂同一只再 +1），不是按猴 id 永久去重；`#9` 不重算、不修改。之后状态怎么变都不回写本事件。 |
| R6 | **每次尝试至多一次** | `won != null` 后再次调用一律返回 `null`，不重发、不刷新 `used`。latch 只由 `#9.reset_attempt()` 清；`#5` 在其 R14（RestoreFinished）或 `reset_attempt()`（重载/每日超时离场）调用它（API 见下）；`#10/#19` 不直接调 `#9`。 |
| R7 | **诱饵与病猴都参与** | 判定只看锚点几何，不看 `kind`、是否诱饵、是否生病或星级上限；这些只影响 `#11` 的结算。 |
| R8 | **托举者是真实挂载叶，但不是判定锚点** | `#5 R7` 的托举者也是已挂接 `ChainNode`，其上方关节 S 通过 `LIFT` 端口挂接；`#5 R7` 规定它不接 `HAND`/`TAIL` 子端口，执行点是 `#5 R11b` 对 `is_supporter(parent)` 返回 PROTECTED。候选遍历时直接跳过 `#5.is_supporter(port.owner)==true` 的节点：它自己的 `HAND`/`TAIL`/`LIFT` 都不进入候选，不能靠托举者延长够月距离；`LIFT` 端口永不作为判定点。`used` 包含托举者（`#5 R5`）。 |
| R9 | **判定只读几何** | 判定点只由转换后的锚点、节点位置和半身常量算（F1）；不读贴图、动画帧、层级或表情。 |
| R10 | **归位期与断链挂起期不判胜** | 只由 `#5 R13` 在其 `#5.frozen == false` 时调用；`#9` 不自设轮询/超时调用。每个入口先读 `#10.RestoreState`：只要它 `!= IDLE`，直接返回 `null` 且不置 latch。还须先读 `#5.break_pending`：入口 B 判负断链后该值立即为 `true`，从该帧到 `RestoreFinished`/新尝试之前直接返回 `null`，即使 `RestoreState` 仍为 `IDLE`（坠落尚未结束）也不能在坠落中补挂而判胜。`won` 只由 `#9.reset_attempt()` 清，#5 在 R14（RestoreFinished）或 `#5.reset_attempt()` 调用；清后新一次尝试才能再判。`#9` 不写 `#10` 状态，也不写 `#5.break_pending`。 |
| R11 | **判胜不改失败窗口** | `#9` 不读/写 `window_left`、不把它归零、不产生 `BreakEvent` 或 `FallFinishedEvent`；窗口耗尽帧是否先判胜只由 `#5 R13` 决定。 |
| R12 | **同帧“胜 vs 断”只有一份裁决** | 唯一裁决在 `#5 R13` 的入口 A/B：先调 `#9`；有 `WinEvent` → `terminal_won=true`、不发 `BreakEvent`、不再改窗口/`used`/`supporter`、不调 `#10.start_restore`、不调 `set_input_locked`，同一 `WinEvent` 只原样转发 `#4/#11/#13` 一次。`#9` 只是被调用的几何谓词，不另设优先级分支，也不向 `#8` 发 `WinEvent`。 |

### 合格判定锚点（terminal anchor）

一个 `Port` 同时满足以下条件才算候选：

- `port.owner` 是一个 `ChainNode`，且该节点 `state ∈ {PRE_PLACED, MOUNTED}`（`#5` 的四态模型；`UNPLACED`/`BROKEN` 不算）。`PRE_PLACED` 的链尖可以判胜；`#5 R11` 保证链根到链尖连通。
- `port.type ∈ {HAND, TAIL_A, TAIL_B}`；`PortType.LIFT` 永不作为链连接或判定锚点。
- 这个端口**没有被任何子关节占用**（下面没有下家）。同一节点的两个空闲端口各自独立算候选；分叉两支都算。
- 已经挂上孩子的上游端口不是末端；节点内部仍有其它空闲端口时，那些端口照样是末端。
- 托举者（`#5 R7`）的 `HAND`/`TAIL` 不接子端口，候选遍历以 `#5.is_supporter(port.owner)` 直接排除其端口（`#5 R11b` 也拒绝对托举者挂子），`LIFT` 永不算；它本人没有任何 terminal anchor，尽管它作为已挂叶会计入 `used`（R8）。

判定圆是 `(moon_pos, moon_radius)`，取自 `#1` 的关卡数据；`0.3 ≤ moon_radius ≤ 1.7`（`#1`）。`moon_pos` 在关卡数据里也是**逻辑格坐标（`+y` 上）**，不是屏幕像素。

### 判定接口与 `WinEvent`

```text
check(now_frame: int) -> WinEvent or null    # 只由 #5 R13 的入口 A/B 调用；无胜返回 null
reset_attempt() -> void                    # 只由 #5 R14 / #5.reset_attempt() 调用；won ← null，不发事件、不写 #5/#10 状态

WinEvent:
  level_id: StringName       # 当前关卡 id
  used: int                  # 判胜帧的 #5 计数快照（含托举者）
  decoy_used: int            # 判胜帧的 #5 诱饵计数快照
  path_tip_id: StringName    # 命中的 Port.id（全局唯一，不是 node id）
  path_tip_node_id: StringName  # 该 Port 的 owner ChainNode id
  point: Vector2             # p_reach，逻辑格坐标，+y 上
  t: int                     # 判胜帧的整数帧号；#11 存为 t_win
```

- `t` 是整个游戏会话内单调递增的整数帧号，不是秒；跨重开/下一次尝试也不重置。它连同 `level_id` 给 `#11 R7` 做幂等键（`#11` 文档落名 `t_win`），避免重开后的同帧号被误认成重复 `WinEvent`。
- 每次尝试只有第一条命中的 `WinEvent` 有效。之后 `check` 返回 `null`；重复的帧号不得造第二份事件。
- `WinEvent` 不包含“是否断链”或“优先级”字段：胜负分支与不发 `BreakEvent` 的决定权在 `#5 R13`。

## Formulas

以下所有量统一为**逻辑格坐标（`+y` 向上，1 格 = 100 px）**。`ChainNode.position`、`moon_pos`、`moon_radius` 已是格；`Port.anchor_pos` 是 `#1` 的世界像素，先按 `#1 SL3` 的逆式转格：

```text
anchor_grid = Vector2(port.anchor_pos.x, -port.anchor_pos.y) / 100
v           = anchor_grid - node.position
dir         = (|v| < 0.01) ? Vector2(0, 1) : v.normalized()
p_reach     = anchor_grid + REACH_HALF_BODY × dir
```

- `anchor_grid` 是 `#1 Port.anchor_pos` 转格后的锚点位置；`node.position` 是该 `Port.owner` 的 `ChainNode.position`（`#2`，格）。
- `REACH_HALF_BODY` 默认 `0.5` 格，安全范围 `0.3–0.8` 格；`0.01` 是方向退化阈值（固定，不是旋钮）。
- 不做 `clamp`：即使 `p_reach` 离可玩带边缘，仍按同一公式判定，不偷偷缩回圆内。
- 例（合法几何）：twintail `TAIL_A` 的世界 `anchor_pos=(120, −560)` → `anchor_grid=(1.2, 5.6)`；owner 中心 `node.position=(0.0, 5.6)` → `v=(1.2, 0.0)`、`|v|=1.2` → `dir=(1.0, 0.0)` → `p_reach=(1.7, 5.6)`。这是按 `#2 F9` 的 `TAIL_A` 偏移 `(+L/2,0)`（L=2.4）可构造的示例。

### F2 判定距离与胜利条件

```text
d      = |p_reach - moon_pos|
is_win = d ≤ moon_radius + REACH_EPS         # REACH_EPS 默认 0.02 格，安全范围 0–0.05
```

- 直接用浮点比较，不做格位取整、不取整到百分位。边界相等（`d == r + REACH_EPS`）算胜；`d = r + 0.03` 不算。
- `REACH_EPS` 只是浮点/表示边界容差，不是“手感宽容”。
- 例：接 F1，`moon_pos = (0.0, −9.0)`、`moon_radius = 0.6` → `d = sqrt(1.7² + 14.6²) = sqrt(216.05) ≈ 14.70` → 不判胜（这是几何取值示例，不是 A1-05 的关卡数值）。

### F3 多候选的确定性选择

```text
candidates = 所有合格 terminal anchors（排除 R8 的托举者自己的端口）
winner     = sort(candidates.filter(is_win), key=(−p_reach.y, p_reach.x, String(port.id)))[0]
```

- 排序：`p_reach.y` 更高优先，其次 `p_reach.x` 更小，最后 `String(port.id)` 字典序更小。只选一个，发一条 `WinEvent`。
- `port.id` 在 `#1` 中全局唯一，所以最后一个键能打破同点/同节点的所有平局；不能用 `node_id` 代替（同一节点可有多个端口）。
- `path_tip_id` = 该 `Port.id`；`path_tip_node_id` = `port.owner.id`。两者必须成对写入事件。
- 复杂度 `O(候选锚点数)`；同帧只有一条事件，单次挂载最多几十个候选。

### F4 供 `#6` 复用的离线一致性

```text
can_reach_any = ∃ 合格 terminal anchor: d ≤ moon_radius + REACH_EPS
```

- `#6` 的搜索终止条件（`#6 R5`）与判定几何**直接使用本 F1/F2**，不另写近似式。
- `#6` 不建模托举（`#6 R5`），所以其离线候选集不出现 `#5` 托举者；运行时托举者计入 `used`，但按 R8 它的端口不是候选。这是离线模型的边界，不能把离线候选数当成运行时 `used` 快照。
- `#6` 没有 `fits_moon` 等独立 API；判定以本系统为权威。

## Edge Cases

| 情况 | 结果 |
|---|---|
| `d = moon_radius + REACH_EPS` | 判胜（`≤`）；`d = r + 0.03` 不判胜。 |
| 多支同时或同点够到圆 | 只发一条 `WinEvent`，按 F3 取第一个；星级只用 `used`，与选哪支无关。 |
| `overloaded == true` 但窗口仍 > 0，同帧提交后进圆 | 仍按 R2 入口判胜；`#9` 不读 `overloaded`，也不要求整链 `NORMAL/TIRED`。 |
| 窗口耗尽帧且进圆 | `#5 R13` 入口 B 先调 `check` → `WinEvent`、`#5` 置 `terminal_won=true`；不发 `BreakEvent`、窗口停止递减、不调 `#10.start_restore`/不锁输入，只原样转发 `#4/#11/#13` 一次。`#9` 自己不改窗口。 |
| 窗口耗尽帧但不进圆 | `check` 返回 `null`；`#5` 才按 `#5 R8` 断链（单帧只取一个）。 |
| 普通提交成功同帧进圆（无窗口归零） | `#5 R13` 入口 A 调 `check`；`WinEvent` → `terminal_won=true` 冻结。`#10.start_restore` 不被调用、`RestoreState` 仍 `IDLE`、`set_input_locked` 仍 false、不发 `BreakEvent`。 |
| 链尖还是 `PRE_PLACED`（无下家） | 可作判定点；不能因为不是 `MOUNTED` 就漏判。`UNPLACED`/`BROKEN` 不算。 |
| 托举者自己的 `HAND`/`TAIL` 或 `LIFT` 进圆 | 都不算候选、不判胜（R8：`#5 R7` 不允许它接子端口）；若别的 anchor 胜，`used` 仍包含该托举者。 |
| 同节点多端口、同点平局 | 以 `String(port.id)` 字典序破平并写入 `path_tip_id`；`path_tip_node_id` 写同一 owner。 |
| 锚点与节点中心重合（`|v| < 0.01`） | 方向退化为 `(0, 1)`（向上），`p_reach = anchor_grid + (0, REACH_HALF_BODY)`；不除以零、不报错。 |
| 空链 / 无任何候选 | 返回 `null`、不发事件、不报错；**不会**以 `used = 0` 自动判胜。数据预置的链必须走同一次提交+同帧检查。 |
| 判定点算出后落在可玩带外 | 不 clamp、不额外失败；仍按 F2 的圆距离决定。 |
| 拖拽预览/ghost 尚未提交 | 不入候选；`#9` 不被预览或拖拽事件触发（R2）。 |
| 暂停/切后台后再检查同一帧 | `won` 已置位 → 返回 `null`，不重发、不重新快照。 |
| `RestoreState != IDLE` | 直接 `null`，即使几何命中也不置 latch；`RestoreFinished` 回 `IDLE` 后清 latch，下一次提交是新尝试。 |
| 判胜后 `used` 或链状态变化 | 已发出的 `WinEvent.used`/`decoy_used` 是快照，不改；新状态不补发事件。 |
| 改贴图、换动画帧、表情变化 | 判定不变（R9）。 |
| 月亮在水下/倒影型、`water_y` 变化 | 只看 `(moon_pos, moon_radius)` 与几何；`#9` 不读 `water_y`、不要求圆完全在水面以上（那是 `#1` 的关卡校验）。 |

## Dependencies

**本系统依赖（硬）**：

- `#1 场景与关卡结构`：`moon_pos`/`moon_radius`（格）、`Port` 的 `id/type/owner/anchor_pos`（世界 px → 按 SL3 转格）、`PortType.LIFT` 不是链端口、可玩带与 `SL11` 的月亮不变量。
- `#2 猴子数据模型与图鉴`：`ChainNode.position`（逻辑格）、`ChainNode.id`、`kind` 只影响 `accepts` 而不影响本判定。
- `#3 承重求解器`：唯一依赖是 `evaluate_all(chain) -> Array[JointEval]` 的完成时点；**不消费全局 `OVERLOAD`**（它不存在），也不把 `band` 当门槛。
- `#5 挂载状态机`：`R13` 独占入口 A（成功提交后）/入口 B（窗口归零前）的调度与 `check` 调用、`terminal_won` 冻结及 `WinEvent` 原样转发 `#4/#11/#13` 一次；`R8` 同帧只断一个；`R14` 在 `RestoreFinished` 后清链/`used`；`ChainNode.state`（含 `PRE_PLACED` 链尖）与 `used`/`decoy_used`（`R5`/`AC15`）；托举者（`R7`）。读 `is_supporter(node)`（R11a）排除其端口；R14 与 `reset_attempt()` 调本系统 `reset_attempt()` 清 `won`。`#5` 不调用 `set_input_locked`（唯一输入锁通道 `#10 R8/R8b/R1b`）。
- `#10 失败与归位`：只读 `RestoreState`（`!= IDLE` 时禁判）和 `RestoreFinished` 的锁存复位；不调用它的 setter，不写它的状态。

**依赖本系统**：

- 硬：`#6 关卡数据与校验` 的搜索终止与可解判定复用 F1/F2（不建模托举）；`#11 星级与结算` 消费 `WinEvent`（`used`/`decoy_used` 快照与幂等 `t`）。
- 硬：`#17 新手引导`、`#18 章节解锁与进度`、`#19 每日挑战` 读取够月结果或 `WinEvent` 快照；`#19` 的同帧超时判胜也以本系统事件为准。
- 软：`#16 音频系统` 按自己的文本把够月列为软依赖，播放判胜音效；它已改引 `#5 R13` 的入口 A/B 与 `WinEvent` 原样转发，不再是缺口。本系统不设 R12 优先级分支。
- 非依赖：`#8 断链与坠落` 不接收 `WinEvent`、不据此取消消失（同帧取消归 `#5 R13`）；`#4 拖拽与吸附` 不直接消费 `#9`，其拖拽取消来自关卡结束/`#5` 通知，而非本系统调用。
- 不声称 `#13 HUD` 直接依赖本系统（其文档没有 `#9` 引用；`systems-index.md` 的 #13 行已无本系统）。

**跨文件同步（2026-12-21 已收口）**：`#5 R13/R14` 是唯一判胜入口/冻结/转发者；`#11/#16/#15` 消费对应事件，`#13` 不直接依赖本系统（index 的 #13 行已由主代理修正）；`#1` 的 `Port.anchor_pos` 为世界 px，本稿 F1 负责转格；`#2/#5` 的托举者不计入 `#9` 的候选端口（见 R8）。若未来要改变该口径，必须同时改 `#2/#5`。

## Tuning Knobs

| 参数 | 默认 | 安全范围 | 影响 |
|---|---:|---|---|
| `REACH_HALF_BODY` | `0.5` 格 | `0.3–0.8` | 判定点从锚点外推多少；决定“手尖够到”的视觉宽容度。改它必须同步 `#1 AC9` 的 `0.5` 字面量与 `#6` 的引用；`#6` 自动用 F1，没有 `#6 F4`。 |
| `REACH_EPS` | `0.02` 格 | `0–0.05` | 浮点边界容差；调大是放宽晋级边界，不是手感旋钮。 |
| `REACH_DIR_EPS` | `0.01` 格（固定） | 非旋钮 | 锚点—节点向量退化阈值，触发 `(0,1)` 方向；不参与平衡调节。 |

排序键 `(−y, x, String(port.id))` 是确定性契约，不可调。

## Acceptance Criteria

- **GIVEN** 合格末端锚点的 `d = moon_radius + 0.02`，**WHEN** 一次挂载成功且同帧 `evaluate_all` 完成后调用 `check(frame)`，**THEN** 恰好返回一条 `WinEvent`，`is_win == true`（`≤`）。
- **GIVEN** 同一链 `d = moon_radius + 0.03`，**WHEN** 同帧调用 `check`，**THEN** 返回 `null`，不发事件。
- **GIVEN** 链尖 `ChainNode.state == PRE_PLACED` 且它的一个 `HAND` 端口进圆，**WHEN** 提交后调用 `check`，**THEN** 判胜且 `path_tip_node_id` 是该链尖；`UNPLACED`/`BROKEN` 节点不进入候选。
- **GIVEN** 一个已挂托举者（`#5 R7` 禁止它接子端口）；**WHEN** 只有它的 `HAND`/`TAIL`/`LIFT` 端口的可达点在圆内，**THEN** 不判胜且它不在候选里；**WHEN** 别的合格链尖获胜，**THEN** `used` 仍包含它。
- **GIVEN** 某 `JointEval.overloaded == true`、`window_left > 0` 且同帧提交后进圆，**WHEN** 入口 A 调用 `check`，**THEN** 仍判胜（不读 `overloaded`）；若该帧 `window_left == 0`，`#5 R13` 先调用时同样判胜且不产生 `BreakEvent`。
- **GIVEN** 窗口耗尽帧但无任何候选进圆，**WHEN** `#5 R13` 先调用 `check`，**THEN** 返回 `null`；`#9` 本身不产生 `BreakEvent`，之后由 `#5` 按 R5/R7 决定断链。
- **GIVEN** 两候选同点进圆且两个 `Port.id` 不同，**WHEN** 判定，**THEN** 只发一条 `WinEvent`，`path_tip_id` 取 `String(port.id)` 字典序最小者，且 `path_tip_node_id` 是它的 owner；不把 node id 写进 `path_tip_id`。
- **GIVEN** `anchor_grid == node.position`，**WHEN** 调用 F1，**THEN** `dir == (0, 1)`、`p_reach.y = anchor_grid.y + REACH_HALF_BODY`，无 NaN/除零。
- **GIVEN** twintail `TAIL_A`、L=2.4、`Port.anchor_pos = (120, −560)`（世界 px）、`node.position = (0, 5.6)`（格）、`REACH_HALF_BODY = 0.5`，**WHEN** 用 F1，**THEN** 先把锚点转成 `(1.2, 5.6)`，`v=(1.2, 0)`、`dir=(1,0)`，再得到 `p_reach=(1.7, 5.6)`；不得把 px 与格直接相减。
- **GIVEN** 一条空链或没有任何合格候选，**WHEN** 调用 `check`，**THEN** 返回 `null`、不报错、不发 `WinEvent`（不会以 `used=0` 自动判胜）。
- **GIVEN** `RestoreState != IDLE` 且几何上已在圆内，**WHEN** 任何入口调用 `check`，**THEN** 返回 `null` 且不置 latch；等到 `RestoreFinished`（回 `IDLE`）后的新尝试再次提交命中，才发新 `WinEvent`。
- **GIVEN** 已发过一条 `WinEvent`，**WHEN** 同帧、暂停后或同一次尝试内再调 `check`，**THEN** 返回 `null`，不重发、不改变原事件的 `used`/`decoy_used`/`t`。
- **GIVEN** 判胜帧 `used = 4`、随后（若仍可操作）状态再变，**WHEN** 读已发出的 `WinEvent`，**THEN** `used` 仍为 4、`decoy_used` 仍是判胜帧快照。
- **GIVEN** 拖拽预览的 ghost 进入圆但尚未提交，**WHEN** 预览帧运行，**THEN** `#9` 未被触发、不产生事件；只有成功提交且 `evaluate_all` 完成后的入口 A 才查。
- **GIVEN** 同样的几何但贴图或动画帧不同（含表情切换），**WHEN** 调用 `check`，**THEN** `is_win`、`path_tip_id` 与 `p_reach` 完全相同。
- **GIVEN** #9 已返回一条 `WinEvent`、`won != null`，**WHEN** #5 处理 `RestoreFinished`（R14）或 `reset_attempt()`，**THEN** #9 的 `reset_attempt()` 被调用一次、`won == null`；新一次尝试以相同合法几何提交并走到入口 A 后，**THEN** 再返回新的 `WinEvent`（不是 null）。#10/#19 不直接调用 #9。
- **GIVEN** `s` 是有效 supporter、有 HAND/TAIL 端口，**WHEN** 候选遍历读到 `port.owner==s` 或尝试 `#5 commit_check(parent=s, piece=x, port=s.HAND)`，**THEN** `#9.is_supporter(s)==true` 使 s 的所有端口不进候选，#5 返回 `{ok:false,reason:PROTECTED}`；仅托举者本人被排除，其 S 关节仍按普通已挂链叶参与几何。

## Open Questions

| ID | 问题 | 状态 | 负责人 | 目标 |
|---|---|---|---|---|
| Q1 | `REACH_HALF_BODY = 0.5` 是否该按 `kind` 不同（胖猴手短、长尾猴尾长） | 待定 | 主设计师 | 原型后 |
| Q2 | ~~判胜后的独立 0.3s 触摸动画是否影响幂等窗口~~ 已关闭（2026-12-21）：幂等由 `won` latch/每次尝试至多一次保证，不依赖动画时长 | 已关闭 | — | — |
| Q3 | ~~`R12` 胜优先是否会削弱“差一点”教学关~~ 已关闭（2026-12-21）：同帧裁决是 `#5 R13` 的唯一契约，不再由 `#9` 自设优先级或旋钮；教学关数据验证归 `#6` | 已关闭 | — | — |

## 相关文档

- `docs/game-design/02-设计方案.md` §1（口径）、§5.9/§5.9.1（`used`）、§7.4（时序）、§8.5（月亮字段）
- `docs/game-design/03-Godot技术方案.md` §4.2（`moon_pos/moon_radius/moon_type`）
- `design/gdd/scene-and-level-structure.md`（`#1 SL3` 坐标与 `SL11` 月亮、`Port`、`AC9`）
- `design/gdd/level-data-and-validation.md`（`#6 R5` 与 F1/F2 的引用；不建模托举）
- `design/gdd/load-solver.md`（`evaluate_all(chain) -> Array[JointEval]`，无全局 `OVERLOAD`）
- `design/gdd/mounting-state-machine.md`（`#5 R5` `used`、`R7` 托举者、`R8` 同帧多断、`R11` 连通、`R13` 入口 A/B + `terminal_won` 冻结 + 原样转发一次、`R14` 归位复位、`AC15`–`AC20`）
- `design/gdd/fail-and-restore.md`（`#10` RestoreState / `RestoreFinished` / `set_input_locked` 唯一通道 `#10 R8/R8b/R1b`）
- `design/gdd/stars-and-results.md`（`#11 R7` 的幂等键与 `t_win`）
- `design/gdd/chain-break-and-fall.md`（`#8` 不接收 `WinEvent`，由 `#5 R13` 阻断断链）
