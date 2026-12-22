# 《猴子捞月》Godot 技术方案

> 版本：v1.2 · 2026-12-21（§4.1 / §5.1–5.3 的 MonkeyKind、取整与托举记账对齐 #2/#3；旧版 v1.1 · 2026-12-10 补充 §17 导出与发行）
> 引擎：**Godot 4.4+**（stable）
> 目标：iOS / Android，竖屏 1080×1920，60 FPS
> 上游：[02-设计方案](./02-设计方案.md)

> **口径优先级（2026-12-21）**：本文件是技术方案总览。凡与当前 `design/gdd/` 的单系统 GDD 冲突（端口/拾取、判胜与冻结、归位交接、界面文案），以对应 GDD 为准；此处的旧伪代码标 `superseded`，只作历史参考，不得照抄实现。

---

## 0. 一句话架构

**三层隔离：数据（Resource）→ 逻辑（纯 GDScript，无节点，可单测）→ 表现（Node2D + 动画）。**

逻辑层回答“会不会断”，表现层回答“看起来像不像要断”。**两层之间只通过信号通信，表现层不允许反向修改逻辑。**

这是本项目唯一的架构铁律。违反它，物理调参会变成黑洞。

---

## 1. 版本与工程

| 项 | 值 |
|---|---|
| Godot | 4.7（本机编辑器版本） |
| 渲染 | GL Compatibility（移动端最稳） |
| 语言 | GDScript（不用 C#，减少导出复杂度） |
| 竖屏 | `display/window/handheld/orientation = portrait` |
| Stretch | `canvas_items` + `expand`，基准 1080×1920 |
| 物理 | Godot Physics 2D 用于真软体猴子框架（受力变形节点 + 随动碰撞体）与坠落；**承重判定仍是 #3 的纯公式，不读取物理求解结果**（2026-12-21 同步） |

---

## 2. 目录结构

```
res://
├── project.godot
├── scenes/
│   ├── main/Main.tscn                 # 主界面 / 关卡选择
│   ├── level/Level.tscn               # 一关的根
│   ├── level/Tree.tscn
│   ├── level/Pond.tscn
│   ├── level/Moon.tscn
│   ├── monkey/Monkey.tscn             # 单只猴（视觉）
│   ├── monkey/Pile.tscn               # 猴山
│   ├── ui/Shelf.tscn                  # 栖架（手牌）
│   ├── ui/HUD.tscn
│   ├── ui/ResultPanel.tscn
│   └── ui/Onboarding.tscn
├── scripts/
│   ├── model/                         # 纯逻辑，无 Node 依赖
│   │   ├── monkey_kind.gd             # Resource
│   │   ├── level_def.gd               # Resource
│   │   ├── chain_model.gd             # RefCounted
│   │   ├── load_solver.gd             # 静态函数
│   │   ├── joint.gd                   # RefCounted
│   │   └── star_rules.gd
│   ├── view/
│   │   ├── level_view.gd
│   │   ├── monkey_view.gd
│   │   ├── chain_view.gd
│   │   ├── pile_view.gd
│   │   └── expression_driver.gd
│   ├── input/
│   │   └── drag_controller.gd
│   ├── services/
│   │   ├── save_service.gd
│   │   ├── ads_service.gd
│   │   └── analytics.gd
│   └── tools/
│       └── level_validator.gd         # @tool / headless
├── data/
│   ├── monkeys/*.tres
│   └── levels/act1/*.tres
├── addons/
└── tests/                             # GUT
```

**规则**：`scripts/model/**` 里 **不允许 import 任何 Node / SceneTree / PhysicsServer**。这样它可以在 headless 下被 CLI 直接调用（校验器就靠这个）。

---

## 3. 架构总览

```
┌──────────────────────────────────────────────────────────┐
│  DATA      MonkeyKind(.tres)   LevelDef(.tres)           │
└───────────────────────┬──────────────────────────────────┘
                        │ 读入
┌───────────────────────▼──────────────────────────────────┐
│  MODEL    ChainModel  ──  LoadSolver  ──  JointState      │
│           （RefCounted，确定性，可单测，无渲染）           │
└───────────────────────┬──────────────────────────────────┘
                        │ signals: joint_added / joint_straining /
                        │          joint_recovered / joint_broken /
                        │          chain_changed
┌───────────────────────▼──────────────────────────────────┐
│  VIEW     LevelView → ChainView → MonkeyView             │
│           AnimationTree + 表情 + 弹性缩放 + 粒子           │
└───────────────────────┬──────────────────────────────────┘
                        │ 输入
┌───────────────────────▼──────────────────────────────────┐
│  INPUT    DragController（触摸/鼠标统一）                  │
└──────────────────────────────────────────────────────────┘
```

---

## 4. 数据层

### 4.1 `MonkeyKind`（Resource）

```gdscript
# res://scripts/model/monkey_kind.gd
class_name MonkeyKind
extends Resource

@export var id: StringName = &"normal"
@export var display_name: String = "普通猴"
@export var weight: float = 1.0          # w
@export var capacity: float = 3.0        # C
@export var length: float = 2.0          # L（格）
@export var hand_anchors: int = 1        # 手下家接口数（6 种均为 1）
@export var tail_anchors: int = 0        # 尾下家接口数（longtail 1 / twintail 2）
@export var shear_factor: float = 1.0    # 弹簧猴 = 0.6，只进 β_eff
# max_children = hand_anchors + tail_anchors（派生值，不落字段）
@export var color: Color = Color(0.55, 0.38, 0.24)
@export var scene: PackedScene           # 视觉（可选，表现层用）
```

### 4.2 `LevelDef`（Resource）

```gdscript
class_name LevelDef
extends Resource

@export var id: String = ""
@export var act: int = 1
@export var index: int = 0                     # 幕内序号（1 起）
@export var title: String = ""
@export var branches: Array[BranchDef] = []
@export var pool: Array[PieceDef] = []
@export var moon_type: String = "reflection"   # reflection / water / real
@export var moon_pos: Vector2 = Vector2.ZERO
@export var moon_radius: float = 1.2           # 判定圆半径（格）
@export var water_y: float = 0.0
@export var wind: float = 0.0
@export var env: Dictionary = {}               # {"rain": bool, "moon_phase": float}
@export_range(1, 60) var par: int = -1        # 必填；-1 = 未填（校验期 D3 FAIL，不要用 0 当默认）
@export_range(1, 60) var optimal: int = -1    # 必填；由 #6 校验器回填
@export var teaches: PackedStringArray = []
```

```gdscript
# res://scripts/model/branch_def.gd
class_name BranchDef
extends Resource

@export var id: StringName = &"b0"
@export var pos: Vector2 = Vector2.ZERO   # 格；原点 = 树干根部，+y 向上
@export var angle: float = 0.0            # 度；0 = 水平，正值向上
@export var length: float = 2.0           # 格；枝条长度（握点 = pos + (cosθ,sinθ)×length）
@export var grip: float = 0.0             # 该枝根关节允许承重上限；0 = 不限
@export var anchor: StringName = &"hand"  # hand / tail
```

> **握点约定**（见 `design/gdd/scene-and-level-structure.md` SL12/F5）：`Anchor` 是 `Branch` 下的
> `Marker2D`，位于枝条末端；`grip` 是**根关节**的承重上限，与握点位置无关。

```gdscript
# res://scripts/model/piece_def.gd
class_name PieceDef
extends Resource

@export var id: StringName = &""
@export var kind: MonkeyKind
@export var sick: bool = false
@export var decoy: bool = false           # 诱饵：不参与标准解 / 最优解
```

> 数据来源可以是 `.tres`（编辑器友好）或 JSON（批量生成友好）。建议：**关卡用 JSON 存源，启动时转 `.tres` 或直接解析**，因为 120 关手写 `.tres` 会产生巨大 diff，不利于版本管理。猴子用 `.tres`（数量少）。

---

## 5. 逻辑层

### 5.1 数据结构（单父树）

```gdscript
# res://scripts/model/chain.gd
class_name ChainNode
extends RefCounted

var id: StringName
var kind: MonkeyKind
var sick: bool = false
var parent_joint: Joint = null        # 唯一上方连接点（树根为空）
var child_joints: Array[Joint] = []   # 下家（双尾猴 = 3 个：两只尾 + 一个托举挂点）
var position: Vector2 = Vector2.ZERO  # 逻辑坐标（格）

class Joint:
    var id: StringName
    var parent_node: ChainNode = null      # 承重的那只；枝根为 null
    var parent_branch: Branch = null       # 枝根时非空（C 取 branch.grip）
    var child: ChainNode                   # 挂在上面的那只
    var parent_anchor: Vector2 = Vector2.ZERO  # 锚点世界坐标（格）；Δx 取 .x（#2 F1）
    var child_anchor: Vector2 = Vector2.ZERO   # 下家锚点世界坐标（格）
    var state: int = JointState.PRE        # 状态归 #5 维护，solver 不写
    var window_left: float = 0.0           # 只由 #5 递减
    var supporter: ChainNode = null        # 托举猴（侧向，不形成父边）

    func anchor_x() -> float:
        return parent_anchor.x

    # C 属于承重方（上家）；枝根取 branch.grip。旧版写 child.kind.capacity 是反的。
    func capacity() -> float:
        if parent_node == null:
            return INF if parent_branch.grip <= 0.0 else parent_branch.grip
        return round1(parent_node.kind.capacity * (0.67 if parent_node.sick else 1.0))
```

> **挂载结构是单父树，不是 DAG**（2026-12-10 裁决）：双尾猴 = 往下开三个挂点（两只尾 + 一个托举），**不是**同时挂两个父节点。双枝关在开局把每根枝作为独立根挂点入树，仍是一棵树。

### 5.2 受力求解（参考实现；权威口径 #3）

> 2026-12-21 对齐 `design/gdd/load-solver.md`：`evaluate_all(chain)` 只有一个入参，风从 `chain.wind_active` 读；`Δx` 重心用 `x_i = n.position.x`、`x(joint) = joint.parent_anchor.x`；`C_eff` 属于承重方，`shear_factor` 取 child；判定只用十分位整数。字段和返回字典以 #3 为准。

```gdscript
# res://scripts/model/load_solver.gd
class_name LoadSolver
extends RefCounted

const BETA := 0.25          # 每格水平偏移的剪切系数
const SICK_W := 0.6
const SICK_C := 0.67
const WIND_MULT := 1.5
const SUPPORT_HALF := 0.5

static func tenths(x: float) -> int:
    return floori(x * 10.0 + 0.5 + 1e-6)

static func round1(x: float) -> float:
    return float(tenths(x)) / 10.0

# 全部关节：先算 L_base（F1，未取整），再按托举依赖解 L_eff（F6）。
static func evaluate_all(chain: ChainModel) -> Array[JointEval]:
    var subs := _subtree_sums(chain)             # 后缀和 O(n)，不逐关节 subtree()
    var wind_mult := WIND_MULT if chain.wind_active else 1.0
    var base := {}
    for joint in chain.joints:
        var s: Array = subs[joint.child]
        var w: float = s[0]                       # Σ_below w_eff(n)
        var cx: float = s[1] / maxf(w, 0.001)     # x_sub(j)，x_i = n.position.x
        var dx := absf(cx - joint.anchor_x())     # joint.parent_anchor.x
        var beta := BETA * joint.child.kind.shear_factor * wind_mult
        base[joint.id] = w + beta * dx           # L_base，未取整
    var l_eff := _effective_loads(chain, base)   # F6：托举 A → S，先低后高，L_eff 已 round1
    var out: Array[JointEval] = []
    for joint in chain.joints:
        var w: float = subs[joint.child][0]
        var cx: float = subs[joint.child][1] / maxf(w, 0.001)
        var dx := absf(cx - joint.anchor_x())
        var beta := BETA * joint.child.kind.shear_factor * wind_mult
        var c_eff := joint.capacity()            # 已 round1；枝根 grip≤0 → INF
        var l_t := tenths(l_eff[joint.id])
        var c_t: int = 0x7fffffff if is_inf(c_eff) else tenths(c_eff)
        var ratio := float(l_t) / float(c_t)     # 十分位整数相除，无 float 容差
        out.append(JointEval.new(joint.id, w, beta, dx, l_eff[joint.id], c_eff,
                                 ratio, band_of(l_t, c_t), l_t, c_t, l_t > c_t,
                                 joint.supporter != null))
    out.sort_custom(func(a, b): return String(a.joint_id) < String(b.joint_id))
    return out

# F6（唯一负载核之一，与 #2 F6 / #3 F4 相同）：
#   T.supporter=s → S=joint_of(s)；A(S)=L_eff(T)；否则 A(S)=0
#   L_in(j)=L_base(j)+A(j); L_eff(j)=round1(L_in(j)*0.5) if j.supporter != null else round1(L_in(j))
#   A 只加标量，不重算 Δx 或 β_eff；T→S 指向更高 y（#5 R7），无环，从低到高解析。
#   每关节最多 1 个 supporter、每只托举者同一时刻只服务 1 个关节；链式救 S 时 S 的整体 L_in 再折半，T 不变。
static func _effective_loads(chain: ChainModel, base: Dictionary) -> Dictionary:
    # 依 #3 R2 的 A/L_in/L_eff 三式解析（代码从略；不可在 #5 另写一份负载核）。
    pass

# 预挂预告：调用同一个 _joint_load(joint, extra_child)，不建真实关节、不改链、不计 used。
# 只算目标关节与 parent_node 的已有 parent 关节（phantom 加入后）；新关节不能是 supporter。
# 返回 #3 R4 的 Dictionary：target_tenths / parent_tenths / target_c_tenths /
# parent_c_tenths / worst / joint_id。worst=max(target, parent_j)，避免祖先忘了报。
# *_tenths = tenths(L_eff)，与 #5 R11 的 commit_check 用同一组整数（不能再算 float）。

# 后缀和：父先于子的拓扑序里逆序累加（禁止逐关节 subtree() 分配）
static func _subtree_sums(chain: ChainModel) -> Dictionary:
    var order := chain.topological_order()
    var subs := {}
    for i in range(order.size() - 1, -1, -1):
        var n: ChainNode = order[i]
        var own := n.kind.weight * (SICK_W if n.sick else 1.0)
        var w := own
        var mx := own * n.position.x
        for child_joint in n.child_joints:
            var child: ChainNode = child_joint.child_node
            var c: Array = subs[child]
            w += c[0]
            mx += c[1]
        subs[n] = [w, mx]
    return subs
```


### 5.3 状态机（窗口与 BROKEN 只在这里，不在 solver）

```gdscript
# res://scripts/model/joint.gd
class_name Joint
extends RefCounted

enum State { PRE, STABLE, STRAINING, BROKEN }
const WINDOW_BASE := 3.5
const WINDOW_MIN := 1.2
var state: State = State.PRE

# 由 solver 的 JointEval 驱动；solver 自己不碰这些字段
func update_state(e: JointEval) -> void:
    var overloaded := e.l_tenths > e.c_tenths   # 十分位整数，#3 R6；不用 ratio 浮点容差
    match state:
        State.PRE:
            state = State.STRAINING if overloaded else State.STABLE
            window_left = _window(e) if overloaded else 0.0
        State.STABLE:
            if overloaded:
                state = State.STRAINING
                window_left = _window(e)
        State.STRAINING:
            if not overloaded:
                state = State.STABLE
                window_left = 0.0

func tick(delta: float) -> void:
    if state == State.STRAINING:
        window_left = maxf(0.0, window_left - delta)
        if window_left <= 0.0:
            state = State.BROKEN

func _window(e: JointEval) -> float:
    return clampf(WINDOW_BASE - 2.0 * (e.ratio - 1.0), WINDOW_MIN, WINDOW_BASE)
```

**确定性保证**：

- `evaluate_all()` 是纯函数，输入相同 → 输出相同（不写 state、不改 window_left）
- `tick()` 用**固定步长**累加（见 §5.4），不用 `delta` 直接算
- 不调用 `randf()`；猴山布局由数据给定
- 比较纪律：只用 `e.l_tenths > e.c_tenths`（#3 R6）；`ratio` 仅用于显示/窗口时长，不用于超载边界

### 5.4 固定步长

```gdscript
# LevelView
const TICK := 1.0 / 60.0
var _acc := 0.0

func _process(delta: float) -> void:
    _acc += delta
    while _acc >= TICK:
        _acc -= TICK
        model.tick(TICK)     # 逻辑只吃固定 tick
```

渲染用插值，逻辑用定步——这是“同拼法同结果”和“断链时机稳定”的保证。

---

## 6. 表现层

### 6.1 猴子链的视觉

> **superseded（2026-12-21）**：下面是旧的「沿链轴缩放 / 相位延迟」假软体方案，已作废。当前实现为真软体：受力节点与块碰撞体一起形变，挂点焊在节点上（`godot/src/game/piece.gd`，提交 62f0d3c）。软体表现不改变 #3 的承重判定。

**不用骨骼物理，不用软体。** 用两件事做出“橡皮人”：

1. **沿链轴的弹性缩放**：每只猴的 `scale.y` 由一个弹簧-阻尼跟随目标值：

```gdscript
# 目标：正常 1.0；受力 1.0 + 0.06 * min(ratio, 1.5)
var target := 1.0 + 0.06 * clampf(joint.ratio, 0.0, 1.5)
_scale_v = lerpf(_scale_v, target, delta * 10.0)
sprite.scale.y = _scale_v
```

2. **相位延迟**：链上第 `i` 只猴的抖动相位 = `i * 0.12s`，让“抖”沿链条传播，看起来像活的。

**关键**：视觉缩放的幅度上限 8%，永远不参与判定。玩家看到“拉长了”，逻辑长度不变——这是设计允许的“善意的撒谎”。

### 6.2 断裂的时序

**窗口本身就是提前量。** 不需要额外做“提前 0.3s”：

- 窗口开始（`STRAINING`）→ 立刻播 `hold_strain`（抖、汗、吱嘎）
- 窗口最短 1.2s，最长 3.5s → 玩家至少有 1.2 秒的紧张表演
- 窗口结束（`BROKEN`）→ 播 `slip`（0.3s，手指逐根松开）→ 脱手 → 开刚体坠落

```gdscript
func _on_joint_broken(joint: Joint) -> void:
    var seg := chain_view.detach(joint)      # 从视图拆出这一段
    seg.set_physics_process(true)            # 开 RigidBody2D
    seg.apply_impulse(Vector2(0, 120))
    Audio.play("snap")
    camera.shake(0.4, 8.0)
```

**坠落用真物理是可以的**——它发生在判定之后，只影响观感，不影响结果。

### 6.3 表情驱动

> **superseded（2026-12-21）**：五档表情、连续 `R` + 迟滞与惊恐覆盖归 `design/gdd/expression-and-posture.md`；吸附预测归 `#4/#15`。下面的旧阈值及 `preview_load` 伪代码仅存档，不得据此实现。

```gdscript
# res://scripts/view/expression_driver.gd
func update_face(joint: Joint) -> void:
    var r := joint.ratio               # effective_load / allowed_load
    var e: StringName
    if r <= 0.7:        e = &"proud"
    elif r <= 1.0:      e = &"normal"  # 或 strain 的轻量版
    elif r <= 1.2:      e = &"grit"
    elif r <= 1.5:      e = &"sweat"
    else:               e = &"fear"
    anim_tree.set("parameters/face/blend", e)
```

**预挂预测**：不修改模型，纯投影。

```gdscript
func preview_load(child: MonkeyKind, sick: bool, parent_pos: Vector2, my_pos: Vector2) -> float:
    # 只算“挂上这一只”后的瞬时负载，不含未来
    var w := child.weight * (0.6 if sick else 1.0)
    var dx := absf(my_pos.x - parent_pos.x)
    return w + LoadSolver.BETA * dx
```

### 6.4 猴山

**不用 `RigidBody2D` 做常驻物理**（移动端抖、穿透、不可复现）。

- 每只猴在猴山里有**手工摆好的静止位姿**（数据给出 `pile_pose`）
- 玩家抽走一只时，上方压着的猴子播一个 **0.3s 的塌落 Tween**，把它们的位姿更新到预计算的“塌落位姿”
- 被压住的猴子不可拾取（`blocked_by` 字段）

```gdscript
func _on_monkey_taken(id: StringName) -> void:
    for entry in pile.entries:
        if id in entry.blocked_by:
            entry.blocked_by.erase(id)
            if entry.blocked_by.is_empty():
                entry.tween_to(entry.settled_pose, 0.3)
```

这样：确定性 ✅ 性能 ✅ 美术可控 ✅。

### 6.5 「归位」演出（Restore）

> **superseded（2026-12-10）**：归位时长（1.8s）、点击加速语义（剩余 0.5s）、错峰与四段压缩以 `design/gdd/fail-and-restore.md` 为准；本节下面用单条 `Tween` 编排与 `custom_step(999)` 直推末帧只作实现参考，不作为验收口径。

对应 GDD §5.8.1。**重试 = 一段 1.8s 的编排动画，不是场景重载。**

#### 关键决定：不 `reload_current_scene()`

场景重载会丢掉一切（相机、粒子、音频状态、UI 布局），还会有 1–2 帧黑屏。归位要的是**同一个场景、同一批节点，只是把位置改回去**。

```gdscript
# res://scripts/view/restore_sequence.gd
class_name RestoreSequence
extends Node

signal finished

const T_SINK    := 0.4
const T_SURFACE := 0.5
const T_RETURN  := 0.6
const T_SHELF   := 0.3
const STAGGER   := 0.06

var _skip := false

func play(fallen: Array[MonkeyView], pile: PileView, shelf: ShelfView) -> void:
    _skip = false
    var speed := 1.0
    var tw := create_tween().set_parallel(false)

    # ① 落水：已经在物理坠落里了，这里只等水花 + 泡沫
    tw.tween_interval(T_SINK)
    # ② 上岸：按 x 排序，从水面错峰窜出
    fallen.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
    for i in fallen.size():
        var m := fallen[i]
        tw.tween_callback(func(): m.play("surface"))
        tw.tween_interval(STAGGER)
    tw.tween_interval(T_SURFACE)
    # ③ 归堆：每只跑回自己的 pile_pose
    for i in fallen.size():
        var m := fallen[i]
        var target: Vector2 = pile.pose_of(m.id).position
        tw.tween_callback(func(): m.run_to(target, T_RETURN))
        tw.tween_interval(STAGGER)
    # ④ 归架：栖架上的猴子从半透明恢复
    tw.tween_interval(T_RETURN * 0.5)
    tw.tween_callback(func(): shelf.reveal(T_SHELF))
    # ⑤ 就绪
    tw.tween_callback(func(): finished.emit())

    _tween = tw

func skip() -> void:
    if _tween and _tween.is_valid():
        _tween.custom_step(999.0)   # 直接推到末帧
```

#### 三条实现约束

1. **输入锁 + 可跳过**：演出期间 `LevelView` 进 `RESTORING` 状态，屏蔽拾取；但**任意点击调用 `skip()`**。移动端玩家最恨等演出。
2. **位置来自数据，不来自运行时**：每只猴归堆的目标是 `pile_pose[id]`，不是“它刚才掉下去的地方”。这保证猴山形状**逐像素复原**——这是“恢复现场”能被玩家信任的前提。
3. **`pile_pose` 里必须包含塌落后的所有位姿**：因为玩家可能抽走过几只导致塌落，归位后要回到**断前那一刻**的形状，而不是关卡初始形状。所以 `LevelState` 要存 `pile_snapshot`：

```gdscript
# 断链瞬间快照，归位用它还原
class PileSnapshot:
    var poses: Dictionary      # id -> Transform2D
    var blocked: Dictionary    # id -> Array[StringName]
    var shelf: Array[StringName]   # 栖架上的挑选
```

#### 状态归属

| 数据 | 存在哪 | 谁写 |
|---|---|---|
| `pile_snapshot` | `LevelState`（RefCounted） | 断链瞬间由 `LevelView` 抓取 |
| `shelf` 内容 | `LevelState` | 玩家每次拖上/拖下栖架 |
| 已暴露的病猴 | `SaveService.progress`（永久） | `Joint` 转 `STRAINING` 且 `child.sick` 时 |
| 猴子物理坠落 | 纯视觉 | 掉落体在归位开始时 `queue_free()` |

#### 测试点

- 归位前后 `pile_snapshot` 与猴山实际位姿**完全一致**（浮点用 `is_equal_approx`）
- 演出中点击 3 次 → 不崩、不重复触发 `finished`
- 病猴已标记时归位 → 栖架上仍带标记
- 连续失败 5 次 → 每次归位都从当前快照复原（不允许累积漂移）

---

## 7. 输入

### 7.1 统一触摸与鼠标

> **superseded（2026-12-21）**：拾取形状与 RID→节点契约以 `#1` R7/AC12 与 `#4 R4` 为准（`MonkeyPickArea` Area2D、`LAYER_MONKEY`、`chain_node_for_rid`）；下面的 `intersect_shape` 直查与 `_pick_anchor` 仅存档。

```gdscript
func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch or event is InputEventMouseButton:
        var pressed := event.pressed
        var pos := event.position
        if pressed:
            _try_grab(pos)
        else:
            _release(pos)
    elif event is InputEventScreenDrag or event is InputEventMouseMotion:
        _move(event.position, event.relative)
```

**输入源只有一个：触控。** 桌面端把鼠标**映射成触控**只作调试便利，不构成设计上的第二套输入；触摸事件的 `position` 已是视口坐标，直接交给 `#4` 的 `_pick_anchor()`，**不得**用 `get_global_mouse_position()`：

```
input_devices/pointing/emulate_touch_from_mouse = true   # 仅调试用；发布版桌面可关
```

然后只处理 `InputEventScreenTouch/Drag`。

### 7.2 拾取

- 用 `Area2D` 的 `input_pickable` 太重；推荐**唯一入口 `#4 DragController._pick_anchor(viewport_pos)`**：`PhysicsDirectSpaceState2D.intersect_shape(PhysicsShapeQueryParameters2D{ shape=CircleShape2D(SNAP_ENTER·PPU), collision_mask = 1 << LAYER_MONKEY, collide_with_areas = true })` 一次查询，RID → `ChainNode` 映射由 `#1` 的 `LevelView.chain_node_for_rid(rid)` 维护（2026-12-21 归属修订）；#4 只消费。`intersect_point` **不用**（它只返回包含该点的 body，锚点半径吸附它做不到）。
- 拖拽阈值 0.15s（按住 150ms 才判定为拖拽，避免误触）
- 拖拽中关闭 UI 的 `mouse_filter`，避免 UI 抢事件

### 7.3 吸附

```gdscript
# 注意：pos 是视口坐标，port.global_position 是世界坐标——必须先经画布变换，
# 否则相机有偏移时距离恒 > SNAP_DIST，吸附永远不命中。
func _find_snap(screen_pos: Vector2) -> Port:
    var pos: Vector2 = get_canvas_transform().affine_inverse() * screen_pos
    var best: Port = null
    var best_d := SNAP_DIST          # 0.6 格 = 60 px
    for port in level.get_available_ports():
        var d := pos.distance_to(port.global_position)
        if d < best_d and port.accepts(_dragged.kind):
            best_d = d
            best = port
    return best
```

吸附后**不立即提交**，等玩家松手。松手时若仍有目标 → 连接。

---

## 8. 场景树

```
Level (Node2D)
├── Camera2D
├── Background (Parallax2D)
├── Tree (Node2D)
│   ├── Trunk (Sprite2D)
│   ├── BranchA (Node2D) → Anchor (Marker2D)
│   └── BranchB ...
├── Pond (Node2D)
│   └── WaterSurface (Sprite2D)
├── Moon (Node2D)
├── ChainLayer (Node2D)              ← ChainView 的父节点
├── MonkeyLayer (Node2D)             ← 未挂上的猴子
├── DragLayer (CanvasLayer, layer=2) ← 正在拖的那一只；内放 DragBody (Node2D)，才能压过 UILayer 的 HUD
├── Pile (Node2D)                    ← 猴山，z=30，屏幕右边锚定
├── Shelf (Node2D)                   ← 栖架，z=30，屏幕左边锚定（原 UILayer/StagingShelf 移出）
├── FX (Node2D)                      ← 粒子、水花
└── UILayer (CanvasLayer)
    ├── HUD
    └── ResultPanel
```

---

## 9. 关卡校验器（最重要的小工具）

### 9.1 为什么必须有

`optimal` 如果不可达，3★ 就是永远拿不到的谎言——这是玩家最恨的缺陷。设计师无法手算，必须机器验证。

### 9.2 搜索模型

> **已 superseded（2026-12-10）**：状态/动作/去重键以 `design/gdd/level-data-and-validation.md` R5 为准（`State = used + MountEdge`、去重键 `(used_bitset, edges 规范化)`、枝条边 `port=none`）。本节只保留「不建模托举、但负载必须算」与终止语义。

**关键简化**：链条的几何只由“挂在哪个枝 + 顺序”决定，玩家**不能自由旋转链条角度**（角度由树枝姿态给定）。这样关卡就是一个离散搜索问题：

```
状态 = (已用猴子集合, 已占用挂点集合)
动作 = 选择池中一只未用的猴，挂到任一空闲挂点（手 / 尾）
目标 = 末端位置进入月亮的判定圆
约束 = 每次挂上后，所有连接点 L_eff ≤ C
```

### 9.3 算法

> **superseded（2026-12-21）**：状态/动作/去重键/几何与剪枝以 `#6 R5` 和 `#4 layout_chain` 为准。下面 `all_joints_ok()`、`used_count`、`occupied_anchors`、无端口搜索为旧稿，仅存档；当前 `#6` 以整数 `evaluate_all` 超载剪枝、`used_bitset+edges`、端口序号与安全界执行。

```gdscript
# res://scripts/tools/level_validator.gd
static func find_min_used(level: LevelDef) -> int:
    var best := 999
    var stack: Array = [State.new(level)]
    while not stack.is_empty():
        var s: State = stack.pop_back()
        if s.used_count >= best:
            continue
        if s.reaches_moon():
            best = min(best, s.used_count)
            continue
        for piece in level.pool:
            if s.used.has(piece.id):
                continue
            for branch in level.branches:
                if not s.can_attach(piece, branch):
                    continue
                var ns := s.with_piece(piece, branch)
                if ns.all_joints_ok():      # 剪枝：超载直接丢
                    stack.append(ns)
    return best if best < 999 else -1
```

**剪枝**：

- 超载状态直接丢弃（`all_joints_ok()`）——这一条能砍掉 90% 的搜索
- `used_count >= best` 剪枝
- 状态去重：`(used_bitset, occupied_anchors)`
- 上界：以 `#6 F1` 为准（`pool ≤ 9`、`branches ≤ 3` 时理论界 ≈ 1.9e9；本文旧写的“最坏 ~10^6”已 superseded）。`SEARCH_STATE_CAP` 判**实测去重状态数**，不判理论界

### 9.4 运行方式

```bash
godot --headless --path . --script res://scripts/tools/validate_all.gd
```

输出（下面是早期文档的 stdout 形状示例；A1-05 的旧数值已作废，正式值只以最终关卡 JSON 校验结果为准）：

```
[A1-05] pool=4 par=3 optimal=3   OK
[A1-09] pool=5 par=4 optimal=5   FAIL: optimal 5 > par 4（最优解比标准解还费）
[A2-11] pool=7 par=6 optimal=3   WARN: 3★ 太容易，建议调池
```

**接入 CI**：每次改关卡数据跑一遍，任何 FAIL 阻断合并。`validate_all.gd` 必须 `extends SceneTree`，
以**进程退出码**表达结论，否则 CI 无法判定：`0` 全 PASS（可含 WARN）/ `1` 任一 FAIL / `2` 参数或 IO 错（含 Godot 二进制缺失）/ `3` 超预算未完成。CI **只调 `tools/validate-levels.mjs`**（薄 wrapper：探二进制、透传退出码），不直接调 godot；同时输出 JSON 供工具消费。
段一（几何/契约，`LVL_*`）与段二（R1–R10 可达性搜索）分开跑，段一失败不进入段二。

---

## 10. 存档

```jsonc
// user://progress.json
{
  "version": 1,
  "levels": { "A1-01": { "stars": 3, "used": 2 } },
  "unlocked": 17,
  "monkeys_seen": ["normal", "longtail", "fat"],
  "sick_checked": ["m03"],
  "settings": { "no_ads": false, "sfx": 1.0, "music": 0.8 },
  "stats": { "total_plays": 42, "total_fails": 11 }
}
```

- 用 `FileAccess` + `JSON`，不用 `ConfigFile`（结构更清晰）
- 写入节流：每关结算写一次，不要每帧写
- 云存档：暂不做，预留 `save_service.gd` 的接口

---

## 11. 广告、分析、合规

### 11.1 广告

| 项 | 方案 |
|---|---|
| 插件 | Poing Studios `godot-admob-plugin`（Godot 4 版） |
| Android | AdMob App ID + 测试设备白名单 |
| iOS | ATT 授权弹窗（启动后第 2 屏，不要第一帧） |
| 形式 | 插屏（`InterstitialAd`）+ 激励（`RewardedAd`） |
| 频控 | 统一在 `ads_service.gd` 里做，不在 UI 里散落判断 |

```gdscript
# res://scripts/services/ads_service.gd
class_name AdsService
extends Node

var _levels_since_interstitial := 0
var _rewarded_ready := false

func on_level_cleared() -> void:
    _levels_since_interstitial += 1
    if _levels_since_interstitial >= 4 and _can_show_interstitial():
        _levels_since_interstitial = 0
        ads.show_interstitial()
```

**硬规则写进代码**：失败回调里**不允许**调用 `show_interstitial()`。可以用注释 + code review 保证。

### 11.2 分析

最小事件集：

| 事件 | 参数 |
|---|---|
| `level_start` | level_id, attempt |
| `piece_taken` | kind, sick, from_pile_time |
| `joint_straining` | level_id, ratio |
| `joint_broken` | level_id, joint_index |
| `level_clear` | level_id, used, stars, duration |
| `ad_shown` | placement, network |
| `ad_reward` | placement |

### 11.3 合规

- iOS：ATT（`NSUserTrackingUsageDescription`）、隐私政策链接、GDPR（UMP SDK）
- Android：`com.google.android.gms.ads.APPLICATION_ID`、数据安全表单
- 国内小游戏版本：需要版号/备案，**不放在首版范围**

---

## 12. 性能

| 项 | 做法 |
|---|---|
| 目标 | 中低端 Android（骁龙 660 级）稳定 60 FPS |
| Draw call | 猴子用同一张图集；表情用 `Sprite2D` 帧切换，不用独立材质 |
| 物理 | 常驻物理体 = 0；仅断裂瞬间开 ≤ 6 个 `RigidBody2D`，2 秒后休眠 |
| 查询 | `_pick_anchor` 每次按下只查一次（`intersect_shape` + `collide_with_areas`），不每帧查 |
| 粒子 | `GPUParticles2D`，移动端 GL Compatibility 下改 `CPUParticles2D` 更稳 |
| 纹理 | 2048×2048 图集，ASTC 压缩 |
| 内存 | 关卡按需 `load`，返回主界面 `queue_free` |

---

## 13. 测试

| 层 | 工具 | 覆盖 |
|---|---|---|
| 模型 | GUT | `LoadSolver` 单测：给定链 → 期望 `L_eff`、状态迁移 |
| 关卡 | 校验器 | 全部 120 关的 `optimal` 可达 |
| 输入 | 手动 | 多点触控、快速拖拽、误触 |
| 表现 | 手动 | 断裂时序、表情切换、无穿模 |
| 兼容 | 真机 | Android 9/12/14、iOS 16/17、720p/1080p/2K |

**必测用例（模型层）**：

1. 3 只普通猴 → 最上连接点 `L_eff = 3.0`，`C = 3.0` → `STABLE`（边界）
2. 4 只普通猴 → `L_eff = 4.0 > 3.0` → `STRAINING`，窗口 > 0
3. 病猴在中间 → `C = 2.0`，易超载
4. 托举 → `L_eff` 减半 → 恢复 `STABLE`
5. 弹簧猴 → `β × 0.6`
6. 同一输入连续 `solve()` 1000 次 → 结果完全一致（确定性）

---

## 14. 里程碑

| 阶段 | 周 | 交付 | 验收 |
|---|---:|---|---|
| **M0 灰盒** | 2 | 拖拽 + 吸附 + 3 猴链 + 受力 + 断 | 能玩，能断，能重试 |
| **M1 纵向切片** | 4 | 第一幕 8 关 + 基础美术 + 星级 + 猴山 + 归位演出 | 8 关不烦；测试者第 5 关会“啊”；失败后不想跳过归位 |
| **M2 系统完整** | 8 | 6 种猴 + 病猴 + 托举 + 校验器 + 第一幕 24 关 | 校验器全绿；D1 预估 ≥ 40% |
| **M3 内容** | 8 | 三幕 120 关 + 元系统 + 音频 | 内容完整，可软启动 |
| **M4 变现与上线** | 4 | 广告 + IAP + 分析 + 合规 + 软启动 | CPI/D1 达标 |

**总计约 26 周**（含缓冲）。如果只有 1–2 人，M2 之后砍到 60 关首发。

---

## 15. 技术风险

| 风险 | 影响 | 对策 |
|---|---|---|
| Godot 移动端广告插件不成熟 | 无法变现 | M1 就用真机跑通 Poing 插件；备选：原生桥接 |
| 浮点导致临界抖动（同一关时而过时而不过） | 致命 | 固定步长 + `1e-4` 容差 + 单测 |
| 校验器搜索爆炸 | 关卡管线卡死 | 剪枝 + 状态去重 + 限制分支数 ≤ 3 |
| 触摸穿透 UI | 手感崩 | `emulate_touch_from_mouse` + `mouse_filter` 统一管理 |
| 猴山布局不可复现 | 解谜不公平 | 布局数据化，禁止运行时随机 |
| 竖屏下链条过长出画 | 看不清 | **不做相机缩放**（固定机位是 Pillar 1/3 的前提）；改为关卡设计约束 `ΣL ≤ 可玩带高` + 校验器 `LVL_CHAIN_BAND` warning（见 `scene-and-level-structure.md` F8） |

---

## 16. 第一版代码骨架（建议照抄顺序）

1. `monkey_kind.gd` + 6 个 `.tres`
2. `chain_model.gd` + `joint.gd` + `load_solver.gd`（先写单测）
3. `Level.tscn` 最小场景（一个枝、一个月亮）
4. `drag_controller.gd`（先只支持拖到固定槽位）
5. `monkey_view.gd`（贴图 + 表情占位）
6. `expression_driver.gd`
7. `pile_view.gd`（静态位姿）+ `restore_sequence.gd`（归位演出）
8. `level_validator.gd`
9. 再做美术、UI、广告

**顺序的理由**：前 6 步是“能不能成立”的问题，第 7 步之后才是“好不好看”的问题。不要在玩法没验证前做第 9 步。

---

## 17. 导出与发行（H5 优先、TapTap 后置）

### 17.1 渲染器：只有一个选择

| 渲染器 | 桌面 | 安卓/iOS | **浏览器 (H5)** |
|---|---|---|---|
| Forward+ | ✅ | ❌ | ❌ |
| Mobile | ❌ | ✅ | ❌ |
| **Compatibility (GL)** | ✅ | ✅（低端机更稳） | ✅ **唯一可用** |

浏览器只有 WebGL 2.0（≈ OpenGL ES 3.0），Forward+ / Mobile 用的 Vulkan / D3D12 / Metal 在浏览器里跑不了。**一个工程不可能既用 Mobile 渲染器又发 Web**，所以工程已切到 `renderer/rendering_method="gl_compatibility"`（`config/features` 同步改成 `GL Compatibility`）。

代价：Compatibility 没有 compute shader、SDFGI、体积雾这类 3D 重特性。本项目是纯 2D + 少量 shader，**零影响**；移动端反而比 Mobile 更稳（GLES3 覆盖老机型）。

### 17.2 导出 Web 的前置条件

1. 编辑器 → 编辑器菜单 → **管理导出模板** → 下载 4.7 模板（版本必须与编辑器完全一致，否则导出报错）。
2. 项目 → 导出 → 添加 **Web** 预设 → 导出 `index.html` + `index.wasm` + `index.pck`。
3. **关闭线程**（Thread Support 不勾）：开线程要求服务器返回 `COOP/COEP` 两个响应头，微信内嵌浏览器和多数小游戏平台不给 → 单线程兼容性最好。
4. 必须用 HTTP 访问，不能 `file://`。本地自测：导出目录里 `python3 -m http.server 8000`，浏览器开 `http://localhost:8000`。
5. 包体：wasm 首次约 5–15 MB，必须配 CDN + 加载进度条；iOS Safari 内存限制严，大图要压（本项目贴图总量控制在 8 MB 内）。

### 17.3 H5 不等于微信小游戏

Web 导出产物是普通网页；**微信/抖音小游戏需要额外的 wx 适配层**（自定义 canvas、`wx.*` API 桥接、包体分包），是独立工作量，不在首版范围。首发 H5 建议：自己的域名 / itch.io / 支持网页嵌入的小游戏平台。

### 17.4 TapTap 变现的现实

- TapTap 是**安卓渠道**，H5 上不存在"TapTap 广告"。
- TapTap 广告（TapADN）是**原生 Android SDK**，Godot 没有官方插件，需要自写 Android 插件（Godot Android Library / plugin v2 包装 AAR，处理生命周期、回传奖励回调），工作量约 1–2 周，且要跟渠道过审。
- 替代方案：AdMob / AppLovin 有成熟社区插件（如 Poing Studios 的 `godot-admob-plugin`），接起来 1–2 天。

### 17.5 建议顺序

1. **Web 版先跑通**（验证玩法 + 拿早期反馈，成本最低）。
2. 玩法确认 → 出 Android 包，走 TapTap/国内渠道。
3. 上架前再接广告（TapADN 自研插件或 AdMob 现成插件）。
4. 全流程共用同一份 Compatibility 工程，不需要为 Web 和 Android 维护两套渲染配置。
