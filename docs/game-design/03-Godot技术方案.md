# 《猴子捞月》Godot 技术方案

> 版本：v1.0 · 2026-12-10
> 引擎：**Godot 4.4+**（stable）
> 目标：iOS / Android，竖屏 1080×1920，60 FPS
> 上游：[02-设计方案](./02-设计方案.md)

---

## 0. 一句话架构

**三层隔离：数据（Resource）→ 逻辑（纯 GDScript，无节点，可单测）→ 表现（Node2D + 动画）。**

逻辑层回答“会不会断”，表现层回答“看起来像不像要断”。**两层之间只通过信号通信，表现层不允许反向修改逻辑。**

这是本项目唯一的架构铁律。违反它，物理调参会变成黑洞。

---

## 1. 版本与工程

| 项 | 值 |
|---|---|
| Godot | 4.4+（4.3 亦可，但避免用 4.5 dev） |
| 渲染 | GL Compatibility（移动端最稳） |
| 语言 | GDScript（不用 C#，减少导出复杂度） |
| 竖屏 | `display/window/handheld/orientation = portrait` |
| Stretch | `canvas_items` + `expand`，基准 1080×1920 |
| 物理 | 仅用于“猴山”和“断裂坠落的碎片”，**不用于链条受力** |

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
@export var max_children: int = 1        # 双尾 = 2
@export var has_tail_port: bool = false
@export var shear_mult: float = 1.0      # 弹簧猴 = 0.6
@export var color: Color = Color(0.55, 0.38, 0.24)
@export var scene: PackedScene           # 视觉（可选，表现层用）
```

### 4.2 `LevelDef`（Resource）

```gdscript
class_name LevelDef
extends Resource

@export var id: String = ""
@export var act: int = 1
@export var title: String = ""
@export var branches: Array[BranchDef] = []
@export var pool: Array[PieceDef] = []
@export var moon_type: String = "reflection"   # reflection / water / real
@export var moon_pos: Vector2 = Vector2.ZERO
@export var water_y: float = 0.0
@export var wind: float = 0.0
@export var par: int = 0
@export var optimal: int = 0
@export var teaches: PackedStringArray = []
```

> 数据来源可以是 `.tres`（编辑器友好）或 JSON（批量生成友好）。建议：**关卡用 JSON 存源，启动时转 `.tres` 或直接解析**，因为 120 关手写 `.tres` 会产生巨大 diff，不利于版本管理。猴子用 `.tres`（数量少）。

---

## 5. 逻辑层

### 5.1 数据结构

```gdscript
# res://scripts/model/chain_model.gd
class_name ChainModel
extends RefCounted

class ChainNode:
    var id: StringName
    var kind: MonkeyKind
    var sick: bool = false
    var parent_joint: Joint = null      # 上方连接点（树根为 null）
    var position: Vector2 = Vector2.ZERO # 逻辑坐标（格），不是像素

class Joint:
    var parent: ChainNode               # 承重的那只（或树枝）
    var child: ChainNode                # 挂在上面的那只
    var allowed_load: float = 0.0
    var effective_load: float = 0.0
    var state: int = JointState.PRE
    var window_left: float = 0.0
    var supporter: ChainNode = null     # 托举猴
```

### 5.2 受力求解（唯一算法）

```gdscript
# res://scripts/model/load_solver.gd
class_name LoadSolver
extends RefCounted

const BETA := 0.25          # 每格水平偏移的剪切系数
const WINDOW_BASE := 3.5
const WINDOW_MIN := 1.2

static func solve(chain: ChainModel, wind: float) -> void:
    for joint in chain.joints_postorder():    # 叶 → 根
        var below := chain.subtree(joint.child)
        var w_sum := 0.0
        var moment := 0.0
        for n in below:
            var w := n.kind.weight * (0.6 if n.sick else 1.0)
            w_sum += w
            moment += n.position.x * w
        var cx := moment / maxf(w_sum, 0.001)
        var dx := absf(cx - joint.position.x)

        var beta := BETA * joint.child.kind.shear_mult
        if wind > 0.0:
            beta *= 1.5

        var raw := w_sum + beta * dx
        if joint.supporter != null:
            raw *= 0.5                        # 托举分担

        joint.allowed_load = joint.child.kind.capacity * (0.67 if joint.child.sick else 1.0)
        joint.effective_load = raw
        joint.update_state(WINDOW_BASE, WINDOW_MIN)
```

### 5.3 状态机

```gdscript
# res://scripts/model/joint.gd
class_name Joint
extends RefCounted

enum State { PRE, STABLE, STRAINING, BROKEN }
var state: State = State.PRE

func update_state(window_base: float, window_min: float) -> void:
    var overloaded := effective_load > allowed_load
    match state:
        State.PRE:
            if has_load():
                state = State.STRAINING if overloaded else State.STABLE
                window_left = _window(window_base, window_min) if overloaded else 0.0
        State.STABLE:
            if overloaded:
                state = State.STRAINING
                window_left = _window(window_base, window_min)
        State.STRAINING:
            if not overloaded:
                state = State.STABLE
                window_left = 0.0
            elif window_left <= 0.0:
                state = State.BROKEN

func tick(delta: float) -> void:
    if state == State.STRAINING:
        window_left = maxf(0.0, window_left - delta)
        if window_left <= 0.0:
            state = State.BROKEN

func _window(base: float, minv: float) -> float:
    var r := effective_load / maxf(allowed_load, 0.001)
    return clampf(base - 2.0 * (r - 1.0), minv, base)
```

**确定性保证**：

- `solve()` 是纯函数，输入相同 → 输出相同
- `tick()` 用**固定步长**累加（见 §5.4），不用 `delta` 直接算
- 不调用 `randf()`；猴山布局由数据给定
- 浮点误差：比较用 `> allowed_load + 1e-4`，避免临界抖动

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

**注意**：Godot 在桌面端会把触摸事件同时映射成鼠标事件，用 `emulate_touch_from_mouse` 反向统一更省事：

```
input_devices/pointing/emulate_touch_from_mouse = true
```

然后只处理 `InputEventScreenTouch/Drag`。

### 7.2 拾取

- 用 `Area2D` 的 `input_pickable` 太重；推荐 `PhysicsDirectSpaceState2D.intersect_point()` 一次查询
- 拖拽阈值 0.15s（按住 150ms 才判定为拖拽，避免误触）
- 拖拽中关闭 UI 的 `mouse_filter`，避免 UI 抢事件

### 7.3 吸附

```gdscript
func _find_snap(pos: Vector2) -> Port:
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
├── Pile (Node2D)
├── FX (Node2D)                      ← 粒子、水花
└── UILayer (CanvasLayer)
    ├── HUD
    ├── StagingShelf
    └── ResultPanel
```

---

## 9. 关卡校验器（最重要的小工具）

### 9.1 为什么必须有

`optimal` 如果不可达，3★ 就是永远拿不到的谎言——这是玩家最恨的缺陷。设计师无法手算，必须机器验证。

### 9.2 搜索模型

**关键简化**：链条的几何只由“挂在哪个枝 + 顺序”决定，玩家**不能自由旋转链条角度**（角度由树枝姿态给定）。这样关卡就是一个离散搜索问题：

```
状态 = (已用猴子集合, 当前链条末端节点, 当前挂在哪个枝)
动作 = 选择池中一只未用的猴，挂到末端
目标 = 末端位置进入月亮的判定圆
约束 = 每次挂上后，所有连接点 L_eff ≤ C
```

### 9.3 算法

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
- 状态去重：`(used_bitset, last_piece, branch_id)`
- 上界：`pool ≤ 9`、`branch ≤ 3`、深度 ≤ 9 → 最坏 ~10^6，实测远小于此

### 9.4 运行方式

```bash
godot --headless --path . --script res://scripts/tools/validate_all.gd
```

输出：

```
[A1-05] pool=4 par=3 optimal=3   OK
[A1-09] pool=5 par=4 optimal=5   FAIL: optimal 5 > par 4（最优解比标准解还费）
[A2-11] pool=7 par=6 optimal=3   WARN: 3★ 太容易，建议调池
```

**接入 CI**：每次改关卡数据跑一遍，任何 FAIL 阻断合并。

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
| 查询 | `intersect_point` 每次按下只查一次，不每帧查 |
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
| 竖屏下链条过长出画 | 看不清 | 相机按链条自动缩放（`zoom` 随深度线性收） |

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
