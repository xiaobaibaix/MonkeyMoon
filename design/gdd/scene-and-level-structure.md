# 场景与关卡结构 — 设计文档

> **Status**: Approved
> **Approved**: 2026-12-21 — 按用户当前 goal 的明确指令（继续 /design-review、更新评审记录与 systems-index，直至阶段门可重检），当前版本 design-review（lean）PASS，0 BLOCKER / 0 WARNING；主代理 + 只读代理复核，未经专家签核。
> **Author**: lead（主代理）
> **Last Updated**: 2026-12-21
> **Revision**: 2026-12-21 收口下游接口：CanvasLayer 拖拽层、`Port` 运行时记录、拾取碰撞体 RID 表、宽屏遮罩、`water` 月亮、固定校验基准。复审修正：F5 `branch_bbox` 按两端分量最小/最大构造（含负角）；撤回永不可达的 `LVL_BRANCH_PILE`；钉死 `Port.id`、`UILayer/UI` 短路径、高屏可玩带与 `#6 D2` 嵌套必填键。
> **Implements Pillar**: Pillar 1（物理要真，但不折磨）、Pillar 3（30 秒一局的节奏）
> **Review note**: 以下为 2026-12-10 的历史评审；2026-12-21 lean 复审与修订见 Review Log。
> **Review note（历史）**: 本版经 `level-designer`、`godot-gdscript-specialist`、`game-designer` 三个 workflow 代理书面评审（角色卡直评，非 subagent），结论与闭环见文末 Review Log。

## Summary

全项目的**空间参照系与舞台规则**：原点、单位、相机锚定、图层顺序、安全区与关卡组成约束。
不产生操作、不带成长，只回答"别的系统画在哪、能画多大、不许画到哪"。
一句话：**世界用格（1 格 = 100 px）、原点在树干根部、相机以水面为底锚且一关内不动；基准 9:16 下水面以上 15.6 格可见，顶部 1.5 格给 HUD，可玩带为水面+0.6 至 +14.1 格；更高的屏幕只放宽上界与背景。**

## Overview

没有本系统时，每个系统各自猜坐标：树枝用像素、月亮用格、猴山用屏幕百分比，最终是一个"看着没问题、换台设备就错位"的关卡。本系统把坐标系一次钉死，让 **#2 猴子数据模型**的 `L`/`Δx`、**#4 拖拽**的拾取、**#6 关卡校验**的空间规则、**#8 落水**的水面高度都从同一处取基准。

**Player Fantasy**（本系统的体感承诺）：*"这一关的样子我一眼就记住了"*——进关瞬间画面构图完整，失败重试时画面不动、不需要重新找镜头，玩家把全部注意力放在"怎么搭"而不是"东西在哪"。

**设计基准与支持范围**：

- 设计基准视口 9:16 = 1080×1920 px = **10.8 × 19.2 格**（`project.godot` 的 `canvas_items + expand`）；
- **支持比 9:16 更高**（9:19.5、9:20）：多出的高度扩在天空/背景；相机仍底锚，世界坐标不变；可玩带上界按 F4 随可见高 `h_v` 放宽，既有内容不裁切；
- **只支持 9:16 至 9:20 的竖屏**：宽度固定 10.8 格，9:19.5/9:20 多出的高度除天空/背景外同时按 F4 提高可玩带上界（基准可玩带仍以 9:16 的 13.5 格做关卡设计约束）；
- **比 9:16 更宽（含 4:3、3:2 竖屏平板与横屏）**：由 #13 R12 的 `UI/DeviceMask` 全屏遮罩，不进入玩法；本系统不做宽屏裁剪、不支持宽屏关卡。

## Detailed Design

### Core Rules

| # | 规则 | 说明 / 依据 |
|---|------|-------------|
| SL1 | 长度单位**格**，`1 格 = 100 px`；设计基准视口 10.8×19.2 格 | 沿用 02 §8.5；换设备不改单位，只改可见范围 |
| SL2 | 世界原点 = 树干根部**中央** `(0,0)`；`+y` 向上、`+x` 向右 | 唯一原点；枝、月、水全部派生 |
| SL3 | 数据（格、+y 上）→ 运行时：`Vector2(x, -y) × 100`；逆式 `(world.x, -world.y) / 100` | Godot `+y` 下；加载时转换一次；`event.position`（视口）与 `global_position`（世界）不可直接比较 |
| SL4 | 相机**水面底锚**：水面恒定在屏幕底部上方 **3.6 格**；`zoom=1`、不跟随、不抖、不缩放；一关内**零运动** | 见 F2；服务 Pillar 1/3 |
| SL5 | 可玩比例仅 `9:16 ≤ 宽高比 ≤ 9:20`；视野宽 = 设计基准 10.8 格（`expand` 保证），可见高随设备变（≥19.2 格）；更宽比例由 #13 R12 遮罩不进玩法，内容只保证落在可玩带内 | 见 F3/F4；AC5/AC10 |
| SL6 | 世界层 `z_index` 固定（见下表），禁止运行时改序；**拖拽中的猴子挂在 `DragLayer(CanvasLayer, layer=2)` 的 `DragBody(Node2D)` 中，永远在 HUD 之上** | 与 03 §8/§11 场景树对应；屏幕坐标见 SL3/F1 |
| SL7 | 关卡组成约束由校验器强制，错误码 `LVL_*`（见 §断言表）；不合法关卡**拒绝加载**，不静默截断 | 与 02 §8.6 的 R1–R10 分属两段 |
| SL8 | 猴山固定**右下**、栖架固定**左下**，两者都贴屏幕边并左/右镜像，同样只堆 3.0 格高 | 见 F6/F7；形态固定不镜像，位置随视宽 |
| SL9 | 节点职责固定：`Level → Camera2D / Background / Tree / Pond / Moon / ChainLayer / MonkeyLayer / Pile / Shelf / FX`；`DragLayer(CanvasLayer, layer=2)` 与 `UILayer(CanvasLayer, layer=1)` 是 Level 的直接子节点（不进世界 z 序）。`UILayer/UI(Control)` 是 UI 层根，`UI/DeviceMask`、`UI/SystemButtons`、`UI/PauseMenu`、`UI/ResultPanel`、`UI/Overlays/ShopLayer` 均为其下子节点；其它文档中的 `UI/…` 是 `UILayer/UI/…` 的短路径 | 03 §8；拖拽体坐标必须用 `CanvasLayer` 的屏幕坐标换算，不能与 `port.anchor_pos`（世界）直接相减 |
| SL10 | 背景为 **3 层静态贴图**（星空/远山/芦苇），**不做视差**（相机静止，视差无意义） | 见 Q5；贴图总量 ≤ 2.5 MB |
| SL11 | 水位 `water_y` 在**一关内不可变**；涨水只允许出现在加载期（关卡数据），不允许运行期动画 | 与 SL4「零运动」一致；02 §8.1 的"水位变化"轴按加载期解释（Q7） |
| SL12 | 枝条字段契约：`id / pos / angle / length / grip / anchor`（`id` 为枝条内唯一标识，六键均必填、无默认）；握点 `anchor_pos = pos + (cosθ, sinθ)·length`；`grip` = 该枝**根关节承重上限**，`0` = 不限 | 消解 02/03 二义；`length` 见 Q2 |

**图层顺序（SL6）**

| z_index | 节点 | 备注 |
|---|---|---|
| -20 | `Background`（3 层静态） | 星空 / 远山 / 芦苇 |
| -10 | `Pond/WaterSurface` | 水面线 = `water_y` |
| -9 | `Moon` | 倒影型在水面下 0.05 格，半透明 + 波形位移 |
| 0 | `Tree/Trunk/Branches/<id>/Anchor` | `Anchor` 为 `Marker2D`，位置 = SL12 的握点 |
| 10 | `ChainLayer` | 已挂上的猴子链 |
| 20 | `MonkeyLayer` | 未挂上的猴子（栖架/猴山被拖出） |
| 30 | `Pile`、`Shelf` | 屏幕边锚定，见 F6/F7 |
| 40 | `FX` | 水花、粒子（不参与布局） |

**屏幕层（CanvasLayer，不参与世界 `z_index` 递增）**：`UILayer` 为 `layer=1`（HUD/结算）；`DragLayer` 为 `layer=2`，其子 `DragBody(Node2D)` 承载正在拖的那一只，永远压住 HUD。断言用 `UILayer.layer == 1 ∧ DragLayer.layer == 2`。

**安全区（F3/F4 的来源）**

| 区域 | 位置 | 归属 |
|---|---|---|
| 顶部 HUD 带 | 距视口顶 1.5 格 | #13（关卡标题与三颗星槽，按 `#13 R8` 实时填充；局内不显示剩余数字与重试按钮） |
| **可玩带** | `water_y + 0.6` … `water_y + 14.1`（基准 9:16 时高 **13.5 格**） | 树枝、月亮、链条 |
| 水面 | 距视口底 **3.6 格** | #8 落水、#9 够月 |
| 底部 UI 带 | 距视口底 0 … 3.0 格（顶线 = `water_y − 0.6`） | 猴山（右下）、栖架（左下） |

### States and Transitions

本系统无玩家可见状态机；只有加载期三态（供 #6 与夹具断言）：

| State | Entry | Exit |
|---|---|---|
| `pending` | 关卡 JSON 解析开始 | 解析成功 → `loaded`；失败 → `rejected` |
| `loaded` | 节点树构建完成、坐标已转换、断言表全过 | 对局开始（#5 接管），不回退 |
| `rejected` | 至少一条 `LVL_*` 失败 | 仅人工修复关卡后重载 |

### Interactions

| System | 契约 |
|---|---|
| #2 猴子数据模型 | 本系统给**原点、单位、正逆式**（SL2/SL3）；`L`、`Δx` 全部在格坐标下算 |
| #3 承重求解器 | 读 `Anchor` 位置与 `branch.grip`；`grip` 语义见 SL12 |
| #4 拖拽与吸附 | 世界坐标 `world = canvas_transform.affine_inverse() * event.position`，数据格 `grid = Vector2(world.x, -world.y)/100`；吸附判定用猴体中心，不使用分支 `Anchor` 节点坐标。`DragBody.position` 是 `DragLayer` 内坐标（px），`get_final_transform()` 只到 viewport，不包含 `Camera2D`。与吸附目标比较前：`world_visual = get_viewport().get_canvas_transform().affine_inverse() * DragLayer.get_final_transform() * DragBody.position`；目标中心 `world_target_px = #4 F7 to_world_px(snap_pose(port, child_kind)) = port.anchor_pos + Vector2(0, child_kind.length * 50.0)`（世界 px，接触点下方 L/2 的孩子中心）。或反向 `center_in_layer = DragLayer.get_final_transform().affine_inverse() * get_viewport().get_canvas_transform() * world_target_px` 与 `DragBody.position` 比较；任选其一且同一帧只用一个空间。`port.anchor_pos` 只是端口接触点 P（等于 `to_world_px(P)`），不是孩子视觉中心，禁止用它直接与 `DragBody.position` 比较 |
| #5 挂载状态机 | 只读取 `Port.owner/type/anchor_pos/normal` 与 #4 F7 的已吸附交接值：接触点 `anchor_grid(port)`（数据格）及孩子中心 `snap_pose(port, child_kind)`；两个 Joint 锚均写接触点 P，`ChainNode.position` 写孩子中心，二者不等。不再用 `Anchor` 全局位置充当通用吸附位；#5 不重算吸附几何。`DragLayer` 只在拖拽期承载可视体，不写挂载模型 |
| #6 关卡数据与校验 | 段一：本系统断言表（`LVL_*`）；段二：02 §8.6 R1–R10 的搜索（`optimal`/`par` 可达） |
| #7 猴池与翻找 | 猴山矩形 `pile_rect`（F6）；被压住判定用堆叠顺序，不用坐标 |
| #8 断链与坠落 | `water_y` 决定落水/落地；水位一关内不变（SL11） |
| #9 够月判定 | 判定圆 = `(moon_pos, moon_radius)`，与屏幕位置一一对应 |
| #10 失败与归位 | 读 `water_y` 与触发事件；只负责阶段与 `RestoreFinished`，不直接写 `pile_rect`/`shelf_rect`；#7 按冻结快照归位 |
| #13 HUD 与结算 | 顶部带 1.5 格；宽于 9:16 由 #13 R12 遮罩（Q6 已关闭） |
| #16 音频 | 只取 `water_y` 一个空间参数 |

**方向说明**：下游 #2–#13 的 GDD 均已存在并回填本系统的上游行；接口冲突以本节与各系统的唯一 owner 段为准。

## Formulas

`v` = 可见视口（格）；`h_v` = 可见高；`w_v` = 可见宽；`halfW = w_v/2`；基准 9:16 时 `h_v=19.2`、`halfW=5.4`。

### F1 世界 ↔ 运行时

```
godot_pos = Vector2(x_data, -y_data) × 100
grid      = Vector2(world.x, -world.y) / 100
```

### F2 相机（水面底锚）

```
cam_y = water_y + h_v/2 − 3.6                      # 格；基准 9:16 → water_y + 6.0
Camera2D.position = Vector2(0, -(cam_y) × 100)     # 转 Godot 坐标
Camera2D.zoom = Vector2(1, 1)
# 视口尺寸变化时（get_viewport().size_changed）重算 cam_y 与 F3/F4
```

### F3 水面位置（恒等式）

```
water_from_bottom = h_v/2 − (cam_y − water_y) = 3.6 格   # 由 F2 构造，与设备无关
```

### F4 可玩带

```
usable_bottom = water_y + 0.6
usable_top    = cam_y + h_v/2 − 1.5 = water_y + h_v − 5.1      # 基准 9:16 → water_y + 14.1
band_height   = h_v − 5.7                                      # 基准 9:16 → 13.5 格
```

### F5 握点与包围盒

```
θ = deg_to_rad(branch.angle)                                      # 度，0=水平，正向上
anchor_pos = branch.pos + Vector2(cos(θ), sin(θ)) × length
lo = Vector2(min(branch.pos.x, anchor_pos.x), min(branch.pos.y, anchor_pos.y)) − Vector2(0.1,0.1)
hi = Vector2(max(branch.pos.x, anchor_pos.x), max(branch.pos.y, anchor_pos.y)) + Vector2(0.1,0.1)
branch_bbox = Rect2(lo, hi − lo)                                 # 分量 min/max；同时含 pos 与 anchor_pos
```

### F6 / F7 猴山与栖架（屏幕边锚定）

```
pile_rect  = Rect2( halfW − 3.2, water_y − 3.6, 2.8, 3.0 )   # 右下
shelf_rect = Rect2(−halfW + 0.4, water_y − 3.6, 2.8, 3.0 )   # 左下
```

### F8 链长上界（关卡设计约束，非硬截断）

```
Σ L_i(标准解) ≤ band_height        # 基准 9:16 → 13.5 格
```

### 断言表（段一，`validate_geometry(level: LevelDef, viewport_grid: Vector2) -> Array[ValidationIssue]`）

| 码 | 条件（全部须成立） | 严重度 | 对应 E |
|---|---|---|---|
| `LVL_BRANCH_COUNT` | `1 ≤ branches.size() ≤ 3` | error | E4 |
| `LVL_BRANCH_X` | `|branch.pos.x| ≤ 4.5` | error | E3 |
| `LVL_BRANCH_Y` | `water_y+3.0 ≤ branch.pos.y ≤ water_y+13.0` | error | E3 |
| `LVL_BRANCH_DUP` | 所有 `branches[].id` 唯一 | error | E9 |
| `LVL_BRANCH_UNDER_WATER` | `branch.pos.y ≤ water_y`（`+y` 向上，低于或齐水面即水下） | error | E8 |
| `LVL_BRANCH_LEN` | `0.5 ≤ length ≤ 3.0` | error | E3 |
| `LVL_ANCHOR_ENUM` | `anchor ∈ {hand, tail}` | error | E12 |
| `LVL_MOON_RADIUS` | `0.3 ≤ moon_radius ≤ 1.7` | error | E2 |
| `LVL_MOON_SIDE` | `reflection`：`moon_pos.y ≤ water_y`；`real` 或 `water`：`moon_pos.y − r ≥ water_y`（判定圆完全在水面以上） | error | E2 |
| `LVL_MOON_X` | `|moon_pos.x| + r ≤ 4.5` | error | E2 |
| `LVL_MOON_UI` | 判定圆与 `pile_rect`、`shelf_rect`、顶部 HUD 带（屏幕坐标，基准 9:16）**不相交** | error | E7 |
| `LVL_CHAIN_BAND` | 池内理论最长链 `Σ L ≤ band_height` | **warning**（交 #6 做可达性判定） | E14 |
| `LVL_MISSING` | **仅接口词典条目**：必填字段缺失的唯一发布码，owner 是 `#6 D2`（段零读原始字典；含 `id/act/index/title/branches/pool/moon_type/moon_pos/moon_radius/water_y/par/optimal` 与 `branches[].id/pos/angle/length/grip/anchor`，均无默认值；`teaches` 可选缺省 `[]`）。`schema_version` 是唯一例外：由 `#6 D1` 检查存在且 `==1`，缺失或非 1 均走 D1、不走 `LVL_MISSING`。**`#1` 的 `validate_geometry` 不重复检查缺键**，只在 `#6 D1/D2` 通过后运行 | error | E10 / #6 D2 |

**精度口径**：所有比较先按 `round1` 取一位小数（与 #2 的 F8 同一口径），再用 `EPS=1e-4`；`Rect2.intersects()` 不含边界，相切视为**不相交**。矩形—圆相交用「最近点距离 < r」，不用外接方形近似。

### 接口契约（跨系统唯一来源，其它文档只许引用、不许复写）

| 符号 | 定义 | 唯一 owner |
|---|---|---|
| `ValidationIssue` | `{ code: StringName, level_id: StringName, field: StringName, message: String }`；`code` 即上表的 `LVL_*` | **本节** |
| `VIEWPORT_GRID` / `validate_geometry(level, viewport_grid = VIEWPORT_GRID)` | `const VIEWPORT_GRID = Vector2(10.8, 19.2)`；段一唯一入口。校验永远用固定设计基准，不把实际可见高（9:19.5/9:20）传入；返回 issue 全集，不抛异常 | **本节**（实现待落地，`#6 R3` 调用） |
| `PortType` / `Port` | `enum PortType { HAND, TAIL_A, TAIL_B, LIFT }`（`HAND`=手挂点，`TAIL_A/TAIL_B`=尾挂点，`LIFT`=只用于托举，永不作为链连接）。运行时只读记录 `Port { id: StringName, type: PortType, owner: Object, anchor_pos: Vector2, normal: Vector2, accepts(kind: MonkeyKind) -> bool }`：`id` 全局唯一且确定，纯函数 `port_id(owner_id, type) = owner_id + ":" + PortType 枚举名`（如 `br:<branch_id>:HAND`、`mn:<pool_id>:TAIL_A`；`LIFT` 的 `owner_id` 取目标挂载块 T 的 `mn:<T.pool_id>`，一个 T 最多一个 `LIFT`）。`owner` 为 `ChainNode` 或枝根，`anchor_pos` 为世界坐标 px，`normal` 为该锚点数据格单位朝向（`+y` 向上，由 `#2 F9` 给出，供 `#4 F2` 计尾锚 `Δθ`；`LIFT` 为指向父猴的 `dir_to_parent`），`accepts` 为真当且仅当 `HAND` 接任意 kind、`TAIL_A/TAIL_B` 接任意 kind、`LIFT` 只接受托举请求且不进链 | **本节**（#4 R4/R6、#5 R3、#6 MountEdge 共用） |
| `all_ports() -> Array[Port]` / `can_attach(parent, piece, port) -> bool` | `all_ports()` 返回当前场景所有端口（含已占用、暂时非法者，是否可用由 `#5.commit_check` 判）；每个可挂载 `ChainNode` 的 `HAND` 1 个、按 kind 的 `TAIL_A` 和（双尾时）`TAIL_B`；枝条根 1 个端口按 `branch.anchor` 生成：`anchor=="tail" → TAIL_A`，否则 `HAND`（否则 `anchor` 字段与 `ANGLE_BIAS` 失效）；无 `TAIL_A` 的 kind 不生成该端口。运行时与 `ports_at` 共用同一 `port_id(owner_id,type)` 及端口生成规则，只有 owner 对象化/数值来源不同。对每个 `#5.can_support(T)` 为真的目标关节另生成 1 个 `PortType.LIFT`：`owner=T.child_node`、`anchor_pos=Vector2(lift_anchor.x,−lift_anchor.y)×100`（数据格 `+y` 上→Godot 世界 px `+y` 下）、`normal=dir_to_parent`，仅参与 `DragMode.SUPPORT` 的吸附候选，不进 hand/tail 集合；托举成功新增 S 后重建端口集合。`can_attach` 是 `port.accepts(piece.kind)` 的结构预筛；最终合法性一律 `#5.commit_check` | **本节**（端口生成与接受表）；占用/容量/锁定在 #5 |
| `ports_at(level, placements) -> Array[PortSpec]` | 离线纯投影（`#4 R16 layout_chain` 用）。`placements: Dictionary[String, Vector2]` 只含已摆放猴：key=`"mn:"+pool_id`（与 `#4 R16 ChainLayout.nodes` 的 `String` 键同一类型，可直接传入；不得传强类型 `StringName` 字典），value=猴体中心（数据格，+y 向上）；枝根始终直接来自 `level.branches`。逐枝按 F5 公式、逐猴按 `#2 F9` 的 `MonkeyKind` 静态锚点数据（偏移与朝向）直接求值，返回 `PortSpec { id, type, owner_id, anchor_pos, normal, accepts(kind) }`：`owner_id` 为 `"br:"+branch_id` / `"mn:"+pool_id`（不建 Object），`anchor_pos` 仍为世界 px，`id/type/锚点/accepts` 对同一 placement 与运行时 `all_ports()` 回归逐项相等。只出 HAND/TAIL_A/TAIL_B，**不生成 LIFT**；不创建/读取 Node、不读 `get_tree()`、不调 `#5` 的 can_pick/is_legal/commit_check、不写任何状态。缺失 kind/锚点资源时返回空 `Array` 并令调用方报 `UNKNOWN_PORT`（不估算坐标） | **本节**（#4 R16；#6 R5 消费 `layout_chain` 与 `ports_at`） |
| 拾取碰撞体 / `LAYER_MONKEY` | `LAYER_MONKEY: int = 1`，掩码 `1 << LAYER_MONKEY`。每只可拾取猴有一个 `MonkeyPickArea: Area2D`（`collision_layer = 1 << LAYER_MONKEY`、`collision_mask = 0`、`monitorable = true`、`input_pickable = false`），正中一个 `CircleShape2D`，半径由 #4 `PICK_RADIUS` 设置。不拿 Sprite 边界当拾取体。场景的 `RID → ChainNode` 注册表由本节所属 `LevelView` 建立，提供 `chain_node_for_rid(rid)`；`#4` 的 `intersect_shape` 命中后只查这张表，`03 §7.1` 的“由 #4 维护”以本节为准 | **本节**（几何与物理层）；`PICK_RADIUS` 数值仍归 #4 |

### 坐标与带内判定算例（纯几何，不是可玩关卡夹具）

下列数字只用于验算 `F6`/`F8` 的坐标与带内判定，**不是 A1-05 的关卡数据**，也不声明有解、`par` 或 `optimal`。实际 A1-01..A1-12 的数据由 `#6` 的权威关卡 JSON 定义并逐关校验。

`water_y = −8.8` → `cam_y = −2.8`（9:16）→ 可玩带 `[−8.2, 5.3]`；`branch.pos.y = 3.2 / 2.4` 在带内 ✓；
`moon_pos = (0, −9.0)`、`r = 0.6`：`−9.0 ≤ −8.8`（倒影型 ✓）、`|0|+0.6 ≤ 4.5` ✓、圆与 `pile_rect`（`x∈[2.2,5.0]`）不相交 ✓；
`branch_bbox` 与 `pile_rect` 不相交 ✓。负角例：`pos=(-1.8,3.2)`、`angle=-8°`、`length=2.0` → `anchor_pos≈(0.1805,2.9217)`；按 F5 得 `branch_bbox` 的对角为 `(-1.9,2.8217)` 与 `(0.2805,3.3)`，同时含 `pos` 与握点。本节不列池、`par`/`optimal`，也不提供可解性证据。

## Edge Cases

| # | 情况 | 结果 |
|---|---|---|
| E1 | 水位涨落（运行期） | **不支持**（SL11）：`water_y` 只从关卡数据读一次；若未来要涨水，须同时改 SL4/SL11 并给出相机时序 |
| E2 | `moon_type = "real"` 或 `"water"`（非倒影） | 允许：判定圆须完整在水面**以上**（两者同用 `LVL_MOON_SIDE` 的 `moon_pos.y − r ≥ water_y`）且在 x 带内；`water` 的判定与 `real` 相同；起用关次见 Q4 |
| E3 | 枝条 `|x|>4.5`、`y` 出带、`length` 越界 | 拒绝加载，报 `LVL_BRANCH_X/Y/LEN` |
| E4 | `branches` 为空或 > 3 | 拒绝加载，`LVL_BRANCH_COUNT` |
| E5 | 比 9:16 更高的设备（9:19.5、9:20） | 宽度仍 10.8 格，多出的高度填背景；可玩带上界随 `h_v` 增大，**内容不裁切** |
| E6 | 比 9:16 更宽的设备（4:3、3:2 竖屏平板、横屏） | `expand` 只会在更宽设备加宽视野，不会把可见高缩成 14.4/12.8 格；**结论**：宽于 9:16 的设备一律由 `#13 R12` 的 `UI/DeviceMask` 全屏遮罩，不进入玩法。本系统不做宽屏裁剪，也不承诺“部分关卡可玩” |
| E7 | 判定圆压到底部 UI 带 | 拒绝加载：`LVL_MOON_UI`（判据是与 `pile_rect`/`shelf_rect`/HUD 三矩形相交，不是整条 3.0 格带；弄脏倒影月亮本身允许） |
| E8 | `water_y ≥ branch.pos.y` | 拒绝加载，`LVL_BRANCH_UNDER_WATER` |
| E9 | 枝条 `id` 重复 | 拒绝加载，`LVL_BRANCH_DUP` |
| E10 | 可选字段缺省（`env / teaches / wind / tutorial`） | `env={}`、`teaches=[]`、`wind=0.0`、`tutorial=null`；`schema_version` 由 `#6 D1` 独占检查存在且 `==1`；**所有 D2 必填键（含 `par/optimal`、`moon_radius` 与 `branches[].id/pos/angle/length/grip/anchor`，不含 `schema_version`）均由 `#6 D2` 在段零对原始字典检查**：缺键唯一发布 `LVL_MISSING`，不静默补；`branches[].grip` 的 0 仅表示显式“不限”。`#1 validate_geometry` 只在 D1/D2 通过后运行，不参与缺键判定 |
| E11 | `Camera2D` 不是 `Level` 直接子节点 | 拒绝加载：父节点缩放会补偿相机 zoom，坐标全错 |
| E12 | `anchor` 不在 `{hand, tail}` | 拒绝加载，`LVL_ANCHOR_ENUM`（样例里的""手/枝"视为旧数据，需迁移） |
| E13 | （撤回 `LVL_BRANCH_PILE`）原想把 `branch_bbox` 压到猴山/栖架判非法 | 不发布该码：合法枝 `pos.y≥water_y+3.0`、`length≤3.0` 时 F5 包围盒下缘 ≥ `water_y−0.1`（最极端 `pos.y=water_y+3.0`、`length=3.0`、`angle=−90°` 时 anchor.y=`water_y`，再减 0.1），而 `pile_rect`/`shelf_rect` 上缘 = `water_y−0.6`（y 向上），仍有 0.5 格间隙，故永不相交。`branch_bbox` 仅作几何 QA；不得据其发验证码 |
| E14 | 池内理论最长链超过可玩带 | `warning`：不阻断，但 #6 的可达性搜索会判 `par/optimal` 不可达 |

## Dependencies

**上游**：无。本系统是 Foundation 层最底层（#1）；外部输入 = 概念稿"竖屏 2D" + 02 §5.1 场景结构。

**下游**（GDD 均已存在；依赖方向已回填）：

| System | 依赖性质 |
|---|---|
| #2 猴子数据模型 | 强：单位、原点、正逆式 |
| #3 承重求解器 | 强：`Anchor` 位置、`grip` 语义 |
| #4 拖拽与吸附 | 强：正逆式、锚点位置、`DragLayer` |
| #5 挂载状态机 | 中：端口元数据与坐标口径（#4 F7） |
| #6 关卡数据与校验 | 强：断言表与 `LVL_*` |
| #7 猴池与翻找 | 强：`pile_rect`/`shelf_rect` |
| #8 断链与坠落 | 强：`water_y` |
| #9 够月判定 | 强：判定圆与 x 带 |
| #10 失败与归位 | 中：`water_y` 与触发事件坐标；只给 `RestoreFinished`，不拥有归位终点矩形（由 #7 快照归位） |
| #13 HUD 与结算 | 中：顶部 1.5 格、横屏遮罩 |

## Visual/Audio Requirements

- **构图**：树干居中（`x=0`），枝向左右伸展；月亮在中下水面；猴山右下、栖架左下，中央留出拖拽通道。
- **背景 3 层静态**：星空 / 远山 / 芦苇；不做视差（SL10），单层全屏贴图 ≤ 900 KB，合计 ≤ 2.5 MB。
- **水面**：整幅宽；倒影型月亮的倒影与判定圆同屏位置，偏移由 shader 产生、不改数据。
- **Reskin**：背景/树/水面三组贴图可整体更换，坐标系与判定圆不变（AC6）。

## Game Feel

- 相机零运动：一关内不跟手、不缩放、不抖屏（抖屏若确需，须由 #8 单独申请并改 SL4）。
- 构图记忆：每次失败重试画面完全一致 → 视线不用重新定位。
- 水面恒定：不同设备上水面都在底部上方 3.6 格，拇指区与月亮的关系稳定。

## UI Requirements

本系统不提供 UI。约束交 #13：顶部 HUD ≤ 1.5 格；底部 3.0 格内只放猴山、栖架与必要按钮；中央可玩带不得放常驻 UI；宽于 9:16 一律出设备遮罩（Q6 已关闭，见 #13 R12）。

## Cross-References

| 文档 | 关系 |
|---|---|
| `docs/game-design/02-设计方案.md` §5.1/§5.2/§5.3/§5.4/§8.5/§8.6 | 场景结构、猴池上限、猴山、栖架、schema、R1–R10 的来源 |
| `docs/game-design/03-Godot技术方案.md` §4.2/§5.4/§7.3/§8/§9/§15 | `LevelDef`/`BranchDef`、固定步长、吸附实现、场景树、校验器、风险项（§15 的"相机按链缩放"须改，见 Q1） |
| `design/gdd/monkey-data-model.md` | 上游消费者（`L`、`Δx`），其 Q2 的 `x_i` 归属由本系统 F5 承接 |
| `design/gdd/systems-index.md` | 本系统 = #1 |

## Acceptance Criteria

| # | 条件 | 验证方式 |
|---|---|---|
| AC1 | 正逆式往返：经 `Camera2D` 与 `canvas_transform` 后，锚点/月亮屏幕位置误差 ≤ 0.5 px，且至少一例相机 `y≠0` | 单测：取本 GDD 坐标算例的 `cam_y=−2.8` 做三条坐标往返 |
| AC2 | 水面恒在视口底上方 3.6 格（±0.01），与设备无关 | 单测：`water_y ∈ {−16, −8.8, −1}` × 视口 `9:16 / 9:19.5 / 9:20` 矩阵 |
| AC3 | 断言表 13 条各有一正一负夹具（`fixture:true`），错误码与表一致；已撤回的 `LVL_BRANCH_PILE` 不产码 | 校验器夹具：`data/levels/fixtures/` 13 对 |
| AC4 | 世界节点 `z_index` 严格递增且等于下表；`DragLayer` 是 `CanvasLayer(layer=2)` 且含 `DragBody`，`UILayer.layer == 1`。`world_visual = get_viewport().get_canvas_transform().affine_inverse() * DragLayer.get_final_transform() * DragBody.position`；取 `normal`（L=2）的可用端口，按 #4 F7 `world_target_px = to_world_px(snap_pose(port, normal)) = port.anchor_pos + Vector2(0, 100)`，把 `DragBody.position` 设为该目标经 `DragLayer.get_final_transform().affine_inverse() * get_viewport().get_canvas_transform() * world_target_px` 反算的 layer 坐标后，`world_visual` 与 `world_target_px` 差 ≤0.5px；同时断言 `world_target_px − port.anchor_pos = (0, 100)`，接触点不得当作视觉中心（至少一例 `Camera2D` 偏移非零） | 场景树断言与换算单测（不用截图） |
| AC5 | 三档竖屏 `9:16 / 9:19.5 / 9:20` 下：可玩带内容不裁切、水面 3.6 格、猴山贴右边 | headless 设窗尺寸 + 包围盒断言（AC5a 自动）；截图仅人工走查（AC5b） |
| AC6 | 换皮后坐标与判定圆位置不变 | 重跑 AC1 |
| AC7 | `pile_rect`/`shelf_rect` 与判定圆不相交（基准 9:16）；F5 `branch_bbox` 包含枝根 `pos` 与 `anchor_pos`，并含负角/向左实例；合法 `pos/length` 下其与猴山/栖架不相交 | 几何断言（矩形—圆最近点法）；负角例 `pos=(-1.8,3.2)` 且 `angle=-8°` |
| AC8 | `ΣL` 超带高的关卡产生 `LVL_CHAIN_BAND` warning，且不阻断加载 | 负例夹具一条 |
| AC9 | 够月唯一判据引用 `#9 F1/R1`（末端锚点沿外法线伸 `REACH_HALF_BODY=0.5` 格后进 `moon_radius+REACH_EPS=0.02` 的圆）；`#1` 不定义或导出 `can_reach`，`#6` 的验证也直接调用 #9，不消费旧近似式 | 搜索实现与 #9 的双向引用检查 |
| AC10 | 宽高比 >9:16 的窗口（含 4:3）一律 `UI/DeviceMask` 可见并阻断玩法输入；9:16–9:20 不遮罩 | headless 三种窗口比例：4:3 遮罩，9:19.5/9:20 可玩 |
| AC11 | `all_ports()` 对 normal/longtail/twintail 生成的数量分别为 hand+tail 槽位（尾部类型按 #2 F7），每个端口 `accepts(kind)` 与 `can_attach` 一致；`port.anchor_pos` 是由 #2 锚点解算得到的 world px、`owner` 可反查节点 | headless：三 kind 端口数/对齐、`accepts` 表、owner 反查 |
| AC12 | 每只可拾取猴的 `MonkeyPickArea` 层级/掩码/圆形与 `chain_node_for_rid(hit.rid)` 反查命中 | headless shape query + RID 表断言 |

## Open Questions

| # | 问题 | 状态 | 建议 |
|---|---|---|---|
| Q1 | 03 §15 的"相机按链缩放"与本稿 SL4 冲突 | **需改 03** | 保留固定相机；把 03 §15 指标改为「链长约束 + 关卡设计规范」 |
| Q2 | `BranchDef` 缺 `length` 字段（本稿已用但在 03 §4.2 中不存在） | **需改 03** | 加 `@export var length: float = 2.0`，并在 02 §8.5 schema 同步 `len` |
| Q3 | 树干是否可偏离 `x=0` | 待定 | 先居中；需要时加 `trunk_x` 字段并扩一条断言 |
| Q4 | 非倒影月亮（`real`）从第几关起允许 | 待定 | A2 之后（与 02 §8.1 的变化轴解耦） |
| Q5 | 3 层静态背景是否够用（原 4 层视差作废） | 待定 | 不够时用 `Parallax2D.autoscroll`（不依赖相机），但要另立一条规则 |
| Q6 | 横屏与 4:3 竖屏平板的处置 | **已裁（2026-12-21）**：凡宽于 9:16 一律由 #13 R12 全屏遮罩，不进入玩法 | — |
| Q7 | 02 §8.1 的"水位变化"轴按加载期还是运行期解释 | 待定 | 加载期（SL11）；若要做运行期涨水，须回改 SL4/SL11 |
| Q8 | 旧样例称 A1-05 可解，但其 ΣL=8.0 小于月亮落差 | **已收口（2026-12-21）** | 该样例已被降级为纯坐标/带内算例并从可玩夹具叙事移除；A1-05 的真实池、`par`/`optimal` 与可解性只以 `#6` 的权威关卡 JSON 和校验结果为准，本 GDD 不再声明 |

---

## Review Log

| 日期 | 评审者 | 结论 | 处置 |
|---|---|---|---|
| 2026-12-10 | lead（初稿自查） | CONCERNS | v1 保留骨架，正文按下列评审重写 |
| 2026-12-10 | `level-designer`（workflow 代理） | FAIL（7 high） | 已闭环：宽高比/底锚、E6 与 expand、F5 缺月亮项、E7 自打样例、锚点几何、禁缩放 vs 链长、A1-05 可解性（→ Q8） |
| 2026-12-10 | `godot-gdscript-specialist`（workflow 代理） | CONCERNS（6 high） | 已闭环：相机底锚与 `visible_h`、AC5 竖屏比例、Shelf 归属与 `CanvasLayer` 断言、`branch_bbox` 无数据源（→ SL12/F5/Q2）、`LVL_*` 码表、正逆式与吸附距离 |
| 2026-12-10 | `game-designer`（workflow 代理） | FAIL（7 high） | 已闭环：F4 算式、`pile_rect` 上界、世界层与屏幕层矛盾、涨水与零运动、E7 判据、R11–R16 未定义、F5 未约束月亮；新增 Player Fantasy、AC8/AC9 |
| — | 未解决 | — | Q1/Q2 需同步修改 03 与 02；Q6/Q7/Q8 待用户裁决 |
| 2026-12-21 | lead（lean 模式主代理自查，未经专家代理复核） | NEEDS REVISION（6 blockers）→ 已修订待复审 | 对齐 `DragLayer`/坐标转换与 #4/#03；补齐 `Port`/`all_ports`/`LAYER_MONKEY`/RID 契约；删除宽屏玩法、锁定 9:16–9:20；补 `water` 月亮校验；统一 `VIEWPORT_GRID=(10.8,19.2)`；删除旧 `can_reach` 所有权并修正下游状态。Q7 已随接口修订关闭；Q8 的旧 A1-05 夹具已降级为非可玩坐标算例并关闭 |
