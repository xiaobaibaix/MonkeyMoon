# 断链与坠落（Chain Breaks & Falling）

> **Implements Pillar**: Pillar 2（失败也是演出）、Pillar 1（物理要真，但不折磨）

> **Status**: Approved
> **Approved**: 2026-12-21 — 按用户当前 goal 的明确指令（继续 /design-review、更新评审记录与 systems-index，直至阶段门可重检），当前版本 design-review（lean）PASS，0 BLOCKER / 0 WARNING；主代理 + 只读代理复核，未经专家签核。
> **Approval history**: 2026-12-21 用户曾批准当时版本；本轮与 #10 同步输入锁通道（#10 R1b 清位、超时收场前限定）和交接时序后内容变化，旧批准只覆盖旧哈希并失效；按用户当前 goal 指令完成当前版本 lean 复核 PASS，更新为 Approved。
> **Author**: 主设计师
> **Last Updated**: 2026-12-21
> **Source**: `docs/game-design/02-设计方案.md` §5.7/§5.8/§5.8.1/§7.4/§9.3、`docs/game-design/03-Godot技术方案.md` §6.2、`design/gdd/systems-index.md`（系统 #8）
> **Revision 2 (2026-12-21)**: 收敛 `#10` 的锁写点与触水交接：`set_input_locked` 仅由 `#10 R8/R8b/R1b` 置位/清位；触水帧先调 `#10.start_restore(evt)` 再同帧发 `FallFinishedEvent`；#8 仍不读模式、不重试。
> **Revision**: 2026-12-21 — lean 自查修订（未经专家代理复核）：同帧多断唯一裁决归 `#5 R8`，输入锁唯一 owner 归 `#10 R8`，删除 `SUPPORTER_LOST`、自判胜负与不存在的 dust 落地面；按 `#5 R11b/R13`、`#1 SL2/SL11` 重算 F1–F5 与 AC。二修：按最新 `#5 R13/R14` 对齐 `terminal_won` 冻结、一次原样转发、`#8` 永不收 `WinEvent`，以及归位后 `#5` 复位链 / `#7` 快照补回。

> **Revision 3**: 2026-12-21 — fresh review：R11/AC 的取消位置不再一律“回原位”，按 #4 R9/#7 R3/R4 区分非 BROKEN 回拖前原位、BROKEN 子树（含祖先断）记 Restoring。

> **Revision 4**: 2026-12-21 — fresh review 第二轮：在 R8/边缘/AC 补上 #5 R8/AC24/AC27 的同帧一次性 supporter 失效清理例外；补写 T 的 STABLE/STRAINING+完整新窗口，仍不增写权、仍只一单位 BreakEvent。

> **Revision 5**: 2026-12-21 — 与 #10 Revision 3 同步触水交接措辞与胜局不调 `#10.start_restore` 的范围；`source` 由 #10 接受时冻结。

## Overview

承重求解器（`#3`）算负载，挂载状态机（`#5`）判窗口耗尽并宣布“断了”。**本系统只负责“断了之后发生什么”**：哪一段掉下去、怎么掉、掉进水里是什么样、什么时候把控制权交给 `#10 失败与归位`。

一句话：**断链是玩法结论，坠落是它的表演；本节把表演的时序、边界和契约钉死。**

## Player Fantasy

玩家不该看到“失败画面”。他看到的是：手臂一根根松开、那一段猴子哗啦掉进水里、水花溅起来、剩下的猴子在树上探头看。**失败是猴群的一次事故，不是玩家的一次判负。**

坠落必须**短、响、看得清**：一眼看清哪一段掉了（这是 `02 §5.8.1` 要求的“每次失败必须换来一条新信息”的第一条），然后马上进入归位演出。

## Detailed Design

### 核心规则

| # | 规则 | 说明 |
|---|---|---|
| R1 | **唯一触发源是 `BreakEvent`** | 只有 `#5 R8` 在窗口耗尽且同帧 `#9` 未判胜时发出的 `BreakEvent{joint_id, child_id, cause: OVERLOAD, overload_since}` 能触发坠落；`cause` 当前唯一值 `OVERLOAD`。满月、计时、拖拽松手、玩家主动“放弃”都**不触发**——本作没有“主动失败”这个操作。 |
| R2 | **只坠断点以下，上面不动** | 断点 = 被 #5 标 `BROKEN` 并在 R14 前保留只读记录的关节（已从承载/求值树摘除，并非立即物理删除）；坠落集合 = 该关节 `child` 下方的**整棵子树**（含子树内所有节点与关节）。断点以**上**的链保持可见、保持受力；但 #5 同帧置 `break_pending=true`，从该帧起至归位完成不接受任何操作（不能靠断链后再挂一只猴翻盘）。 |
| R3 | **关节由 `#5` 标 BROKEN；`#8` 只摘子树、不写 `ChainNode.state`** | 断链的写权归 `#5`（`#5 R2/R10/R13`）：`Joint.state = BROKEN`、脱钩与 `window_left` 清零、断点 + 整棵坠落子树 `ChainNode.state=BROKEN` 均已同帧发生；BROKEN 关节的只读记录保留到 `#5 R14` 再删，已从承载/求值树摘除。本系统接单后只把 `child` 下的整棵子树从活动承载树摘出并转交 `#10`；它们不再参与 `#3` 的 `evaluate_all()`。`#5` 的 `ChainNode.state` 四态没有 `Restoring`；`#2` 的 `Restoring` 是**位置态**（五态），不是节点态。`#5 R14` 只把 `ChainNode.state` 置 `UNPLACED` 并明确不写 `#2` 位置态，归位后的 `Available` 由 `#7` 写。`#8` 不改任何 `state` 字段。 |
| R4 | **坠落是纯表现** | 刚体、速度、旋转、水花**不参与任何判定**，不产生第二次断链、不改 `used`、不改 `water_y`（`#1 SL11`）、不改关卡状态。允许用真物理（`03 §6.2`）。 |
| R5 | **落水只有一种：水面 = `water_y`** | `#1` 没有水面以上的地面（`SL11` + 可玩带）。子树最低点在 `water_y` 之上 → 下坠至水面；`h ≤ 0` → 直接触水。**触水帧先调 `#10.start_restore(evt)`，再同帧发 `FallFinishedEvent`**（`#10` ① 的 0.4s 从该交接帧起算），`#8` 的 `splash` 0.15s 仅 FX、与 ① 并行。原 `dust` 分支删除（superseded）。 |
| R6 | **时序不得提前** | 逻辑断开那一帧起算：`slip` 0.3s（手指逐根松开）→ 刚体下坠 → 入水。**禁止**在窗口期外提前播“要掉了”（`02 §7.4`：窗口本身就是提前量）。超重提交不提前拦截（`#5 R11b` 的 `OVERLOAD_WARN`），窗口耗尽才是 `slip` 的起点。 |
| R7 | **屏幕震动只在 FX 层** | `03 §6.2` 的 `camera.shake(0.4, 8.0)` 与 `#1 SL4`“相机一关内零运动、不抖、不缩放”冲突——裁决：震动由 **FX 节点做屏幕空间偏移**（不改 `Camera2D` 的 `position/zoom`，不改构图），默认开启，无障碍设置可关。 |
| R8 | **同帧多断只信 `#5 R8` 的排序，不再二次裁决** | 同一 tick 所有窗口到 0 的关节先由 `#5` 按 `(window_left 升序, depth 升序即更靠根优先, String(joint.id) 升序)` 取第一个，只发**一单** `BreakEvent`；其余保持 `STRAINING`、窗口不重置；**唯一例外**是 #5 R8/R13/AC24/AC27 的同帧一次性托举者失效清理：仍有效的被托举方 T 失去 supporter 后，#5 可依重读结果把 T 写为 `STABLE`/窗口 0，或 `STRAINING` + 完整新 `window_of(T)`（即使 T 是未中选零窗候选），本帧仍只发一单 `BreakEvent`。#8 不写这些状态。本系统不取“最浅”，不合并多断。防御地：同 tick 若收到多单，只消费第一单并告警，其余丢弃。 |
| R9 | **坠落期间不加输入锁；`#8` 不是锁的主人** | `set_input_locked(bool)` 的唯一置位/清位通道在 `#10`：`R8` 归位开始置 true（正常入口从 PHASE1、空子树从 PHASE2）、⑤ 帧置 false；`R8b` 每日超时置 true、leave 清 false；`R1b` 重载清 false；`#8` 和 `#5` 都不调用它。断链到 `#10` 开始归位（或 `#19` 超时收场）前没有归位输入锁，但不等于还能操作：`#5 R13` 在发 `BreakEvent` 的同帧置 `break_pending=true`，此后 `can_pick=false`、提交返回 `TERMINAL`、不再判胜也不递减窗口，直到归位完成；`#4 R9` 同时收到 `BROKEN` 并取消当前拖拽。胜局冻结是 `#5 R13` 的 `terminal_won`，断链冻结是 `break_pending`，两者都不是归位锁：`#5` 不调 `#10.start_restore`、不调 `set_input_locked`。点击不加速坠落，只把归位剩余压到 0.5s（`#10 R4/F3`、`02 §5.8.1`）。 |
| R10 | **`BreakEvent` 只消费一次** | 本系统消费后不再转发；触水帧先调 `#10.start_restore(evt)` 一次，再同帧发 `FallFinishedEvent{break_point, first_slip_child_id, node_ids, cause, t_fall}`。`#10` 不订阅 `BreakEvent`，不存在 `BreakEvent→#10` 的第二路，避免双重归位。字段身份见下方数据结构。 |
| R11 | **坠落与拖拽互不抢状态** | 若坠落发生时玩家正拖着某只猴：拖拽按 `#4 R9` 与 `#7 R3/R4` 取消，**不产生第二次断链**（`#5 AC11` 同款断言）。位置由取消时节点是否已 `BROKEN` 决定：未 `BROKEN` 回拖前原位；若节点属于本帧坠落子树（#5 R8 把直接或经祖先断链的整棵子树 `ChainNode.state` 标 `BROKEN`），由 `#7` 记 `Restoring`，绝不写回 `Mounted`。`#8` 不写位置态。 |
| R13 | **同帧判胜优先只在 `#5 R13` 裁决，`#8` 无胜负分支** | `#5` 的入口 A/B 只调 `#9.check`；返回 `WinEvent` → `terminal_won=true`、不发 `BreakEvent`、不再改窗口/`used`/`supporter`、不调 `#10.start_restore`、不调 `set_input_locked`，并把同一 `WinEvent` 原样转发给 `#4/#11/#13` 一次。`#8` 永不接收 `WinEvent`，不调用 `#9`、不向 `#11` 转交断点，也不存在“已坠落再取消”的分支。两事件同 tick 双至（违反 `#5 R13`）时只告警、不播坠落。 |
| R12 | **失败信息由本次坠落提供** | `FallFinishedEvent` 必须带 `break_point: {joint_id, child_id}` 与 `first_slip_child_id`（恒等于 `break_point.child_id`，最先松手的那只）；`break_point` 只按这两个 `StringName` 比较，不比较坐标。 |

### 事件与数据结构（规范化签名）

```gdscript
class_name BreakPoint
var joint_id: StringName
var child_id: StringName   # 断点关节的被挂子节点，也是坠落的子树根

class FallFinishedEvent:
    var break_point: BreakPoint
    var first_slip_child_id: StringName   # #14 用；恒等于 break_point.child_id
    var node_ids: Array[StringName]       # 断链帧的子树，child 的 DFS 前序，不含断点以上
    var cause: StringName                 # 当前仅 &"OVERLOAD"
    var t_fall: float                     # 0 ≤ t_fall ≤ 1.2

class RestoreTrigger:
    var reason: StringName                # 仅 EMPTY_SUBTREE（防御分支）
```

- **相等**：`break_point == break_point2` ⇔ `joint_id` 与 `child_id` 都相等；世界坐标与 `t_fall` 不进入 identity（`#10` 比较“是否新断点”只用这两个 ID）。
- **`first_slip_child_id` 是别名**：它始终是 `break_point.child_id`；保留它为 `#14 R7` 的“愧疚猴”指名，不另算。
- **`node_ids` 不重复**：同一挂载子树可能经过第二次重挂后再断，按本次断链帧实时 DFS 生成；不引用历史数组。

### 时序（与 `#5` / `#10` 的接口）

```
#5 R13: 入口 A/B → #9.check → WinEvent？
        ├─ 是：terminal_won=true；不发 BreakEvent、不调 #10.start_restore、不 set_input_locked；
        │      同一 WinEvent 原样转发 #4/#11/#13 一次（#8 永不接收）→ 到此为止
        └─ 否：若窗口归零，按 #5 R8 取唯一 winner → Joint.state=BROKEN → 发一单 BreakEvent
                │
#8: 0.3s slip（不移动节点）→ detach 子树 → 刚体下坠（t_fall）
    → 触水帧先调 #10.start_restore(evt)，同帧再发 FallFinishedEvent（#10 ① 的 0.4s 从该交接帧开始）
    → 同刻起 #8 的 splash 0.15s 只做 FX，与 ① 并行
        │
#10: 归位演出 1.8s（点击加速到 0.5s）→ 猴池/栖架/猴山复位
```

- `slip` 期间**不移动**节点：手指松开是关节的事，身体下落从 `slip` 结束那一帧才开始。期间**无归位输入锁**（`set_input_locked` 只由 `#10 R8/R8b/R1b` 置位/清位），但已被 `#5.break_pending` 冻结玩法：不能拾取、挂接、再判胜。
- 落水的猴子在 `sink` 阶段**不可见地沉下去**（渲染上被水面遮住即可，不做水下镜头）。
- 归位演出**不归本系统**（`#10`）；本系统只保证把干净的状态交出去。

## Formulas

### F1 坠落高度

```
h = max(0, subtree_min_y − water_y)        # 格；subtree_min_y = 子树内最低节点的边界最低点
```

- 变量：`subtree_min_y` 由 `#1` 的节点几何给出（含身体半高）；`water_y` 来自关卡（`#1 SL11`，一关内不变）。坐标按 `#1 SL2`（`+y` 向上）：高度越高 `subtree_min_y` 越大；`h=0` 表示最低点正好在水面。
- 范围：`h ∈ [0, 13.5]` 格（`#1` 可玩带 `water_y+0.6…water_y+14.1`，基准高 13.5 格）。`h ≤ 0`（已在水面下）→ 跳过下坠，0.3s slip 后直接 0.15s 小水花并交接。
- 示例：断点 `y=6.0`、子树最低点 `y=2.2`、`water_y=0` → `h = 2.2` 格。

### F2 下坠时长

```
t_raw  = sqrt(2h / g)                              # g = 9.8 格/s², h > 0
t_fall = 0 if h <= 0 else clamp(t_raw, 0.15, 1.2)  # FALL_MAX_TIME = 1.2
g_eff  = 0 if t_fall == 0 else 2h / t_fall^2       # 保证 t_fall 内仍恰好落下 h
```

- 截断只是展示加速：`t_raw > 1.2` 时 `g_eff > g`（h=13.5 → g_eff=18.75），落点仍为 `water_y`。
- 示例：h=2.2 → t_fall=0.67s，g_eff=9.8；h=13.5 → t_raw=1.66s → t_fall=1.20s，v=g_eff×t_fall=22.5 格/s。
- h≤0 → t_fall=0，不积分；不发 `dust`。

### F3 入水速度与水花

```
v = g_eff × t_fall                           # 格/s
r_splash = clamp(0.4 + 0.15 × v, 0.4, 2.4)    # 格，水花半径
```

- 示例：`h=2.2` → `t=0.67` → `v=6.6` → `r=1.39` 格；上限 `2.4` 格由 clamp 保证。速截断后 `v=22.5` 被压到 2.4 格。
- 粒子数 `n = clamp(round(12 + 6 × v), 12, 48)`；上限 48 是为了千元机也不掉帧。

### F4 屏幕震动幅度（FX 层）

```
amp_px = min(SHAKE_AMP_MAX, 1.5 × sqrt(subtree_node_count))   # px
```

- 示例：断 2 只 → `2.1px`；断 9 只 → `4.5px`；上限 `8px`。
- 时长固定 `0.4s`，衰减曲线 `ease_out`；**只位移 FX 层**（`R7`），`Camera2D` 值不变。

### F5 手势：坠落入水的可见窗

```
t_visible = SLIP_DURATION + t_fall + 0.15      # #8 的 FX 可见窗
# FallFinishedEvent 在触水瞬间发出；#10 ① 的 0.4s 与这 0.15s splash 并行，不相加。
```

## Edge Cases

| 情况 | 结果 |
|---|---|
| 断点就在水面附近（`h ≤ 0`） | `t_fall = 0`，仍先播 0.3s slip，再在同一帧先调 `#10.start_restore(evt)`、再发 `FallFinishedEvent`，并播 0.15s 小水花/闷响。 |
| 下方是猴山/栖架/池区 | 世界没有水面以上的地面：所有坠落都以 `water_y` 水面为终点，直接穿透猴山/栖架的视觉（不交互、不弹跳、不改 `#7`）。原 `dust` 分支删除（superseded）。 |
| 同一帧两个关节都窗口归零 | `#5 R8` 按 `(window_left 升序, depth 升序即更靠根优先, String(joint.id) 升序)` 只选第一个，只发一单 `BreakEvent`；未中选者保持 `STRAINING`、窗口不重置；唯一例外为 #5 R8 的一次性 supporter 失效清理（同 #5 AC24/AC27）：仍有效的 T 可被写 `STABLE`/0 或 `STRAINING`+全新完整窗口，即使它是未中选零窗候选。`#8` 不再取“最浅”、不合并。 |
| 坠落中玩家拖起另一只 | 在 `#19` 超时收场前，坠落期没有归位输入锁（`set_input_locked` 只由 `#10 R8/R8b` 置位，由 `#10 R8 ⑤ / R8b leave / R1b` 清位），但 #5 R8 同帧置 `break_pending=true`：`can_pick=false`，不能重新按下拖别的猴，也不能在坠落中挂接后判胜；断链时已有拖拽由 `#4 R9` 的 BROKEN 通知取消。`#8` 不把它们加入 `FallFinishedEvent.node_ids`，因为根本没有成功的后续提交。 |
| 坠落中暂停 / 切后台 | 刚体 `freeze = true`，计时暂停；恢复后从原时刻继续，不跳帧（与 `#5` 的窗口冻结一致）。 |
| 坠落时恰有托举者 | 不再有 `SUPPORTER_LOST` 事件。若托举者的上方关节 S 被本轮断链清掉，`#5 R8` 清 `T.supporter`、`chain_version += 1` 后调 `#3.evaluate_all(chain)` 重读 `T` 的 `JointEval`（不写 `A(S)/L_eff`），按其结果写 `T.state=STABLE`/`window_left=0` 或 `STRAINING`+完整全新 `window_of(T)`（即使 T 是未中选零窗候选亦然；`break_pending` 下不递减）；本轮不再发第二个 `BreakEvent`，也不再断第二关节。被断的 S 子树随本单坠落，`#8` 不消费托举关系。 |
| subtree 为空（断点下没有节点） | 不发 `FallFinishedEvent`；由本系统在 0.2s 后发 `RestoreTrigger(EMPTY_SUBTREE)`（`#10 R1` 接演归位；防御性分支，正常数据不会出现）。 |
| 无障碍关闭震动 | `amp_px = 0`，其余表现（slip、splash、音效）不变；`R7` 的构图不变。 |
| 落水后水位上涨（加载期数据） | 只看**断链时刻**的 `water_y`（`SL11` 一关内不变）。 |

## Dependencies

**本系统依赖**（硬）：

- `#5 挂载状态机`：`R8` 同帧唯一 `BreakEvent`（按固定 tick 判窗口）、`R13` 入口 A/B→`#9`/`terminal_won` 冻结与一次原样转发（`#8` 永不接收 `WinEvent`）、`R14` 在 `RestoreFinished` 后清 `used`/关节/置 `UNPLACED`；`#5` 不调 `set_input_locked`。
- `#1 场景与关卡结构`：`water_y`（SL11）、可玩带（`h` 的上界）、节点几何（子树最低点）、`SL4` 的相机零运动约束（`R7` 的依据）。
- `#2 猴子数据模型与图鉴`：节点边界（身体半高）、`kind`（决定坠落表现差异，可选）；`#2` 表里的 `Restoring` 只是位置态，节点态用 `#5` 的四态。
- `#3 承重求解器`：`#5` 的 `OVERLOAD` 判定来源；子树摘出后不再求值。`#8` 不调 `evaluate_all()`，也不再消费 `SUPPORTER_LOST`。
- `#4 拖拽与吸附`：`R9` 的取消语义与 `Picked → 回原位`。

**依赖本系统**（硬）：

- `#10 失败与归位`：消费 `FallFinishedEvent`（触水瞬间）与 `RestoreTrigger(EMPTY_SUBTREE)`，接演归位 1.8s（**含** ① 下沉 0.4s，不另加一段；空子树 1.4s 从 ② 起）；`RestoreFinished` 后 `#7` 先还原 `pile_snapshot`/`shelf_snapshot`，再把既不在二者中的节点按 `String(id)` 升序补入 `pile_stack` 尾并置 `Available`，`#5 R14` 再清 `used`/关节并置 `UNPLACED`；`#10` 只发信号，不写池/架/`ChainNode.state`。本系统是它唯一的“坠落到水面”信号。
- `#14 表情与体态`：消费 `first_slip_child_id`（愧疚猴）与落水（湿润）事件。
- `#16 音频`：`snap`（`slip` 开始）、`splash`（触水）两个空间事件，参数只取 `water_y` 与断点坐标。

**软依赖**：`#13 UI`（坠落期间不弹 UI、不隐藏已有 HUD）。
**非依赖**：`#11` 不消费本系统；星只由 `#5 R13` 判胜帧的 `used`/`decoy_used` 决定。`#8` 不改 `used`、也不把断点送给 `#11`。
**同帧竞态**：`#5 R13` 的入口 A/B 先判 `#9`；胜 → `terminal_won=true`、不发 `BreakEvent`、窗口/`used` 不变、不调 `#10.start_restore` 与 `set_input_locked`，只把同一 `WinEvent` 原样转发 `#4/#11/#13` 一次；`#8` 无胜负分支。无胜且窗口归零 → `#5 R8` 发唯一 `BreakEvent`。

**跨文件同步（2026-12-21 已收口）**：`#5 R13/R14` 的入口 A/B、`terminal_won` 冻结、原样转发和 `RestoreFinished` 复位是权威契约；`#4 R9` 只读 `#10` 的 `input_locked`（唯一写者 `#10 R8/R8b/R1b`）并处理上升沿；`#7 R3/R3b` 记录 `#2` 五个位置态并负责归位快照/补回。`#8` 不写任何 `state`，也不接收 `WinEvent`；同帧优先级只在 `#5 R13`。

## Tuning Knobs

| 参数 | 默认 | 安全范围 | 影响 |
|---|---:|---|---|
| `SLIP_DURATION` | `0.3` s | `0.2–0.5` | 手指松开的手感；太短像瞬移，太长玩家以为卡了 |
| `FALL_G` | `9.8` 格/s² | `6–14` | 下坠的“重量感”；改动只影响观感（落点不变） |
| `FALL_MAX_TIME` | `1.2` s | `0.8–1.6` | 长坠的截断上限；截断时用 `g_eff` 的展示加速（不改落点）；`#8` 可见窗 ≤ `slip+1.2+0.15` |
| `SHAKE_AMP_MAX` | `8` px | `0–12` | FX 层震动上限（`R7`）；0 = 关闭，构图不变 |
| `SPLASH_R_BASE` | `0.4` 格 | `0.2–0.6` | 水花基础半径；与速度项（F3）叠加 |

## Acceptance Criteria

- **GIVEN** 一个按 `#5 R8` 只发出一单的 `BreakEvent`，**WHEN** `#8` 接单，**THEN** 同帧把 `subtree(child)` 从活动承载树逻辑摘出（停止 `#3` 求值；`slip` 0.3s 后才 detach/下坠），并在触水时只发一次 `FallFinishedEvent`；断点以上链的 `Joint.state`/位置与 `used` 逐字段不变，且 `#8` **不写** `ChainNode.state`（不再置 `Restoring`）。
- **GIVEN** 一个断点在 `y=6.0`、子树最低点 `y=2.2`、`water_y=0` 的关，**WHEN** 坠落到触水，**THEN** `t_fall` 落在 `0.67s ± 1 帧`；触水瞬间恰发一次 `FallFinishedEvent`，`break_point.joint_id`/`break_point.child_id` 与 `node_ids` 非空，`first_slip_child_id == break_point.child_id`，`splash` 的 0.15s 与 `#10` ① 并行。
- **GIVEN** 子树最低点 `h=0`（已在水面），**WHEN** 断链，**THEN** `t_fall=0`、不触发 `dust`；仍播 0.3s `slip`，随后发 `FallFinishedEvent` 并播 0.15s 小水花。
- **GIVEN** `h=13.5`，**WHEN** 下坠，**THEN** `t_fall=1.20s`、`g_eff=18.75`、`v=22.5 格/s`、`r_splash=2.4` 格，`#8` 的 FX 可见窗为 `0.3+1.2+0.15=1.65s`（不把 0.4s 下沉重复相加）。
- **GIVEN** 玩家正拖着一只猴，**WHEN** 别处发生断链，**THEN** 拖拽按 `#4 R9` 取消且全场只发生这一次断链（`#5 R8` 只发一单）；非 `BROKEN` 节点按 #7 回拖前原位（Mounted 链尖回 Mounted），若节点同帧属于 `BROKEN` 子树（含仅祖先关节断）则由 #7 记 `Restoring`、绝不写回 `Mounted`。
- **GIVEN** 同一帧 J1/J2 的 `window_left` 都归零，**WHEN** `#5 R8` 处理该帧，**THEN** 按 `(window_left 升序, depth 升序即更靠根优先, String(joint.id) 升序)` 只断第一个；`#8` 只收一单 `BreakEvent`、只播一次 `splash`/震动、只发一次 `FallFinishedEvent`，未中选者保持 `STRAINING` 且窗口不重置；唯一例外是同一轮选中关节的断开使仍有效 T 失去 supporter，`#5 R8/AC24/AC27` 可写 T 为 `STABLE`/窗口 0 或 `STRAINING`+全新完整窗口（含 T 本身也是未中选零窗候选），仍只发一单 `BreakEvent`、无第二次断链。
- **GIVEN** 同帧 `window_left` 归零且 `#9` 判胜成立，**WHEN** `#5 R13` 处理该帧，**THEN** `terminal_won=true`、不发 `BreakEvent`、不调 `#10.start_restore`、不调 `set_input_locked`，同一 `WinEvent` 只原样转发给 `#4/#11/#13` 一次；`#8` 永不接收 `WinEvent`、无演出、无 `FallFinishedEvent`，也不把断点交给 `#11`。
- **GIVEN** 无障碍设置关闭屏幕震动，**WHEN** 断链，**THEN** `amp_px == 0`、`Camera2D.position/zoom` **不变**（逐字段断言），`slip`/`splash`/音效照常。
- **GIVEN** 坠落过程中暂停，**WHEN** 恢复，**THEN** 刚体从暂停时刻继续，**不跳帧**、不改变 `t_fall` 的剩余量，`FallFinishedEvent` 仍在触水瞬间发出。
- **GIVEN** 一关连续 3 次失败都断在同一 `break_point` 且无新暴露，**WHEN** 每次发 `FallFinishedEvent`，**THEN** `break_point` 与 `first_slip_child_id` 逐次相等（同一 `joint_id`/`child_id`），`#10` 判 `has_new_info == false`；不把新对象实例或浮点坐标当作新信息。
- **GIVEN** 从 `BreakEvent` 到触水帧 `#8` 先调 `#10.start_restore(evt)`、再同帧发 `FallFinishedEvent`（正常入口被接受后进入 PHASE1；空子树入口从 PHASE2 起）的整个坠落期，**WHEN** 任意 tick 检查 `#8`，**THEN** 它不调用 `set_input_locked`（唯一置位/清位通道是 `#10 R8/R8b/R1b`），也不自行判胜或调用 `evaluate_all()`；若 `#5 R13` 判胜，则 `#10.start_restore` 从未收到本系统事件、锁保持 false。断链后 `#5.break_pending=true`，此时 `#5` 不再调 `check`，`#9` 也因 `break_pending` 返回 `null`；坠落期间的补挂尝试 `can_pick=false`、提交 `TERMINAL`，不会推翻这一局。
- **GIVEN** 坠落中每日倒计时归零，`#19` 已先 `#10 R8b enter_timeout_closeout()`，**WHEN** `#8` 在触水帧调用 `#10.start_restore(evt)` 或空子树发 `RestoreTrigger`，**THEN** `#10` 因 `timeout_closed=true` 返回 false，`#8` 不重试、不自行解锁/加锁、不再写状态；`FallFinishedEvent` 仍同帧发出一次但被 `#10` 入口拒绝（不产生 PHASE/RestoreFinished/FailRecord）。任一 `#5` 入口先判胜时按 #5 R13，不触水受理。

## Open Questions

| ID | 问题 | 状态 | 负责人 | 目标 |
|---|---|---|---|---|
| Q1 | `slip` 的 0.3s 是“关节松手动画”，还是“节点仍静止等刚体接管”的等待？两者在最后一帧的观感差异需真机验证 | 待定 | 主设计师 | 原型后 |
| Q2 | ~~落地 dust 粒子~~ 已关闭（2026-12-21）：本作无水面以上地面（`#1 SL11`），全部以 `water_y` 收尾 | 已关闭 | — | — |
| Q3 | 子树较大（≥6 只）时是否允许分段坠落（先断点段、后拖尾段）以拉开节奏 | 待定 | 主设计师 | 首次真机测试后 |
| Q4 | `R7` 的 FX 层震动是否接入系统级“减少动态效果” | 待定 | 主设计师 / 技术 | `#13` 无障碍设置立项时 |

## 相关文档

- `docs/game-design/02-设计方案.md` §5.7 锁定状态机、§5.8/§5.8.1 失败与归位、§7.4 表现时序、§9.3 动画清单
- `docs/game-design/03-Godot技术方案.md` §6.2 断裂时序
- `design/gdd/mounting-state-machine.md`（`#5 R8` 同帧排序与唯一 `BreakEvent`、`R11b` `commit_check`、`R13` 入口 A/B + `terminal_won` 冻结 + 一次原样转发、`R14` 归位复位、AC14–AC20）
- `design/gdd/scene-and-level-structure.md`（`#1 SL2` 坐标、`SL11` `water_y`、可玩带；`PortType.LIFT` 不是链端口）
- `design/gdd/load-solver.md`（`#3` 的十分位负载判据；`#8` 不直接调用）
- `design/gdd/drag-and-snap.md`（`#4 R9` 的拖拽取消）
- `design/gdd/moon-reach.md`（`#9 R10` Restore 期不判胜；同帧胜负的唯一裁决在 `#5 R13`）
- `design/gdd/expression-and-posture.md`（`#14 R7` 的 `first_slip_child_id` 愧疚猴）
