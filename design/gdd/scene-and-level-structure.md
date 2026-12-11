# 场景与关卡结构 — 设计文档

> **Status**: Draft (v2，已按三方评审修订)
> **Author**: lead（主代理）
> **Last Updated**: 2026-12-10
> **Implements Pillar**: Pillar 1（物理要真，但不折磨）、Pillar 3（30 秒节奏）
> **Review note**: 本版经 `level-designer`、`godot-gdscript-specialist`、`game-designer` 三个 workflow 代理书面评审（角色卡直评，非 subagent），结论与闭环见文末 Review Log。

## Summary

全项目的**空间参照系与舞台规则**：原点、单位、相机锚定、图层顺序、安全区与关卡组成约束。
不产生操作、不带成长，只回答"别的系统画在哪、能画多大、不许画到哪"。
一句话：**世界用格（1 格 = 100 px）、原点在树干根部、相机以水面为底锚且一关内不动、内容必须落在水面之上 15.6 格内的可玩带。**

## Overview

没有本系统时，每个系统各自猜坐标：树枝用像素、月亮用格、猴山用屏幕百分比，最终是一个"看着没问题、换台设备就错位"的关卡。本系统把坐标系一次钉死，让 **#2 猴子数据模型**的 `L`/`Δx`、**#4 拖拽**的拾取、**#6 关卡校验**的空间规则、**#8 落水**的水面高度都从同一处取基准。

**Player Fantasy**（本系统的体感承诺）：*"这一关的样子我一眼就记住了"*——进关瞬间画面构图完整，失败重试时画面不动、不需要重新找镜头，玩家把全部注意力放在"怎么搭"而不是"东西在哪"。

**设计基准与支持范围**：

- 设计基准视口 9:16 = 1080×1920 px = **10.8 × 19.2 格**（`project.godot` 的 `canvas_items + expand`）；
- **支持比 9:16 更高**（9:19.5、9:20）：多出的高度全部在天空，内容带不变；
- **支持比 9:16 更宽**（4:3、3:2 竖屏平板）：多出的宽度在两侧，内容带不变，猴山/栖架贴屏幕边；
- 更宽（横屏）：不支持，由 #13 出"请竖屏"遮罩（见 Q6）。

## Detailed Design

### Core Rules

| # | 规则 | 说明 / 依据 |
|---|------|-------------|
| SL1 | 长度单位**格**，`1 格 = 100 px`；设计基准视口 10.8×19.2 格 | 沿用 02 §8.5；换设备不改单位，只改可见范围 |
| SL2 | 世界原点 = 树干根部**中央** `(0,0)`；`+y` 向上、`+x` 向右 | 唯一原点；枝、月、水全部派生 |
| SL3 | 数据（格、+y 上）→ 运行时：`Vector2(x, -y) × 100`；逆式 `(world.x, -world.y) / 100` | Godot `+y` 下；加载时转换一次；`event.position`（视口）与 `global_position`（世界）不可直接比较 |
| SL4 | 相机**水面底锚**：水面恒定在屏幕底部上方 **3.6 格**；`zoom=1`、不跟随、不抖、不缩放；一关内**零运动** | 见 F2；服务 Pillar 1/3 |
| SL5 | 视野宽 = 设计基准 10.8 格（`expand` 保证）；可见高随设备变（≥19.2 格）；内容只保证落在可玩带内 | 见 F3/F4；AC5 |
| SL6 | 图层顺序固定（见下表），禁止运行时改序；**拖拽中的猴子挂在 `DragLayer`，永远在猴山/栖架之上** | 与 03 §8 场景树对应 |
| SL7 | 关卡组成约束由校验器强制，错误码 `LVL_*`（见 §断言表）；不合法关卡**拒绝加载**，不静默截断 | 与 02 §8.6 的 R1–R10 分属两段 |
| SL8 | 猴山固定**右下**、栖架固定**左下**，两者都贴屏幕边并左/右镜像，同样只堆 3.0 格高 | 见 F6/F7；形态固定不镜像，位置随视宽 |
| SL9 | 节点职责固定：`Level → Camera2D / Background / Tree / Pond / Moon / ChainLayer / MonkeyLayer / DragLayer / Pile / Shelf / FX / UILayer` | 03 §8 + 新增 `DragLayer`、`Shelf`（世界层） |
| SL10 | 背景为 **3 层静态贴图**（星空/远山/芦苇），**不做视差**（相机静止，视差无意义） | 见 Q5；贴图总量 ≤ 2.5 MB |
| SL11 | 水位 `water_y` 在**一关内不可变**；涨水只允许出现在加载期（关卡数据），不允许运行期动画 | 与 SL4「零运动」一致；02 §8.1 的"水位变化"轴按加载期解释（Q7） |
| SL12 | 枝条字段契约：`pos / angle / length / grip / anchor`；握点 `anchor_pos = pos + (cosθ, sinθ)·length`；`grip` = 该枝**根关节承重上限**，`0` = 不限 | 消解 02/03 二义；`length` 见 Q2 |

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
| 35 | `DragLayer` | **正在拖的那一只**，永远压在所有场景元素上 |
| 40 | `FX` | 水花、粒子（不参与布局） |
| — | `UILayer`（CanvasLayer） | HUD / 结算；CanvasLayer 无 `z_index`，断言用 `layer>0` |

**安全区（F3/F4 的来源）**

| 区域 | 位置 | 归属 |
|---|---|---|
| 顶部 HUD 带 | 距视口顶 1.5 格 | #13（剩余猴子、重试） |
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
| #4 拖拽与吸附 | 拾取：`grid = Vector2(world.x, -world.y)/100`，`world = canvas_transform.affine_inverse() * event.position`；吸附点 = `Anchor.global_position` |
| #5 挂载状态机 | 吸附位 = `Anchor` 全局位置；`DragLayer` 在拖拽期承载实体 |
| #6 关卡数据与校验 | 段一：本系统断言表（`LVL_*`）；段二：02 §8.6 R1–R10 的搜索（`optimal`/`par` 可达） |
| #7 猴池与翻找 | 猴山矩形 `pile_rect`（F6）；被压住判定用堆叠顺序，不用坐标 |
| #8 断链与坠落 | `water_y` 决定落水/落地；水位一关内不变（SL11） |
| #9 够月判定 | 判定圆 = `(moon_pos, moon_radius)`，与屏幕位置一一对应 |
| #10 失败与归位 | 归位终点 = `pile_rect` / `shelf_rect` |
| #13 HUD 与结算 | 顶部带 1.5 格；横屏遮罩（Q6） |
| #16 音频 | 只取 `water_y` 一个空间参数 |

**方向说明**：以上下游系统 GDD 均未写（2026-12-10），故为**本系统单方声明**，待各 GDD 完成后回填其"上游"行。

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
anchor_pos   = branch.pos + Vector2(cos(θ), sin(θ)) × length      # θ = angle（度，0=水平，正向上）
branch_bbox  = Rect2(branch.pos, abs(Vector2(cos θ, sin θ)) × length + Vector2(0.2,0.2))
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
| `LVL_MOON_SIDE` | `reflection`：`moon_pos.y ≤ water_y`；`real`：`moon_pos.y − r ≥ water_y` | error | E2 |
| `LVL_MOON_X` | `|moon_pos.x| + r ≤ 4.5` | error | E2 |
| `LVL_MOON_UI` | 判定圆与 `pile_rect`、`shelf_rect`、顶部 HUD 带（屏幕坐标，基准 9:16）**不相交** | error | E7 |
| `LVL_BRANCH_PILE` | `branch_bbox` 与 `pile_rect`、`shelf_rect` 不相交 | error | E13 |
| `LVL_CHAIN_BAND` | 池内理论最长链 `Σ L ≤ band_height` | **warning**（交 #6 做可达性判定） | E14 |
| `LVL_MISSING` | 必填字段齐全（`id/act/index/title/branches/pool/moon_type/moon_pos/water_y`）；**`par/optimal/teaches` 的缺键归 `#6 D2`**（`D2` 在段零先跑，避免与段一互相截断） | error | E10 |

**精度口径**：所有比较先按 `round1` 取一位小数（与 #2 的 F8 同一口径），再用 `EPS=1e-4`；`Rect2.intersects()` 不含边界，相切视为**不相交**。矩形—圆相交用「最近点距离 < r」，不用外接方形近似。

### 接口契约（跨系统唯一来源，其它文档只许引用、不许复写）

| 符号 | 定义 | 唯一 owner |
|---|---|---|
| `ValidationIssue` | `{ code: StringName, level_id: StringName, field: StringName, message: String }`；`code` 即上表的 `LVL_*` | **本节** |
| `validate_geometry(level, viewport_grid)` | 段一唯一入口；`viewport_grid = Vector2(10.8, 可见高)`（基准 9:16 时 `19.2`）。返回 issue 全集，不抛异常 | **本节**（实现待落地，`#6 R3` 调用） |
| `Port` | `enum { HAND, TAIL_A, TAIL_B, LIFT }`：`HAND`=手挂点、`TAIL_A/TAIL_B`=双尾猴的两个尾挂点（单尾猴只有 `TAIL_A`）、`LIFT`=**只用于托举**、永不作为链连接（`#6 R5` 的 `MountEdge.port` 用同一枚举） | **本节**（`#2` 的 `hand_anchors/tail_anchors`、`#5` 的端口接受表、`03 §5.1` 全部引用它） |
| `can_attach(parent, piece, port) -> bool` | 端口接受表：`HAND` 接任意 `kind` 的手挂点；`TAIL_A/TAIL_B` 接任意 `kind` 的尾挂点（**不限于双尾猴**，`02 §8.5` 的"尾巴只能双尾猴挂"作废）；`LIFT` 不接链 | **本节**（`#5 R3` 传参调用，`#6 R5` 搜索时调用） |
| `LAYER_MONKEY` | `1`（`1<<1` = 探针查询掩码）；拖动查询用 `collision_mask = 1 << LAYER_MONKEY` | **本节**（`#4 R2` 引用） |

### 示例计算（`A1-05`，仅示范坐标与带内判定）

`water_y = −8.8` → `cam_y = −2.8`（9:16）→ 可玩带 `[−8.2, 5.3]`；`branch.pos.y = 3.2 / 2.4` 在带内 ✓；
`moon_pos = (0, −9.0)`、`r = 0.6`：`−9.0 ≤ −8.8`（倒影型 ✓）、`|0|+0.6 ≤ 4.5` ✓、圆与 `pile_rect`（`x∈[2.2,5.0]`）不相交 ✓；
`branch_bbox` 与 `pile_rect` 不相交 ✓。**注意**：本关 `par=3`、池内 4 只普通猴（`ΣL=8.0`）而月亮落差 ≥11.8 格，
按 F8 与 02 §8.4 不可解——该样例的可解性见 Q8（已知夹具缺陷，不由本系统背书）。

## Edge Cases

| # | 情况 | 结果 |
|---|---|---|
| E1 | 水位涨落（运行期） | **不支持**（SL11）：`water_y` 只从关卡数据读一次；若未来要涨水，须同时改 SL4/SL11 并给出相机时序 |
| E2 | `moon_type = "real"`（非倒影） | 允许：判定圆须完整在水面**以上**（`LVL_MOON_SIDE`）且在 x 带内；起用关次见 Q4 |
| E3 | 枝条 `|x|>4.5`、`y` 出带、`length` 越界 | 拒绝加载，报 `LVL_BRANCH_X/Y/LEN` |
| E4 | `branches` 为空或 > 3 | 拒绝加载，`LVL_BRANCH_COUNT` |
| E5 | 比 9:16 更高的设备（9:19.5、9:20） | 宽度仍 10.8 格，多出的高度填背景；可玩带上界随 `h_v` 增大，**内容不裁切** |
| E6 | 比 9:16 更宽的设备（4:3、3:2 竖屏平板） | 可见高**缩到 14.4/12.8 格**，低于 19.2：可玩带上界降到 `water_y+9.3 / +7.7`，`LVL_BRANCH_Y` 的 13.0 上界会先被触发；**结论**：宽于 9:16 的设备（含横屏）一律由 `#13 R12` 的**设备遮罩**提示“请竖屏”，不进入玩法；本系统不为更宽设备做裁剪，也不承诺“部分关卡可玩”（Q6 由 `#13` 收口） |
| E7 | 判定圆压到底部 UI 带 | 拒绝加载：`LVL_MOON_UI`（判据是与 `pile_rect`/`shelf_rect`/HUD 三矩形相交，不是整条 3.0 格带；弄脏倒影月亮本身允许） |
| E8 | `water_y ≥ branch.pos.y` | 拒绝加载，`LVL_BRANCH_UNDER_WATER` |
| E9 | 枝条 `id` 重复 | 拒绝加载，`LVL_BRANCH_DUP` |
| E10 | 可选字段缺省（`env / teaches / wind`） | `env={}`、`teaches=[]`、`wind=0`；**`par/optimal` 是必填，不设默认值**（否则 `#6 D3` 的 `optimal ≥ 1` 被 0 默认污染）；必填字段缺失报 `LVL_MISSING`（`par/optimal/teaches` 的缺键由 `#6 D2` 报），不静默补 |
| E11 | `Camera2D` 不是 `Level` 直接子节点 | 拒绝加载：父节点缩放会补偿相机 zoom，坐标全错 |
| E12 | `anchor` 不在 `{hand, tail}` | 拒绝加载，`LVL_ANCHOR_ENUM`（样例里的""手/枝"视为旧数据，需迁移） |
| E13 | `branch_bbox` 压到猴山/栖架 | 拒绝加载，`LVL_BRANCH_PILE` |
| E14 | 池内理论最长链超过可玩带 | `warning`：不阻断，但 #6 的可达性搜索会判 `par/optimal` 不可达 |

## Dependencies

**上游**：无。本系统是 Foundation 层最底层（#1）；外部输入 = 概念稿"竖屏 2D" + 02 §5.1 场景结构。

**下游**（均未写 GDD，方向已声明）：

| System | 依赖性质 |
|---|---|
| #2 猴子数据模型 | 强：单位、原点、正逆式 |
| #3 承重求解器 | 强：`Anchor` 位置、`grip` 语义 |
| #4 拖拽与吸附 | 强：正逆式、锚点位置、`DragLayer` |
| #5 挂载状态机 | 中：吸附点坐标 |
| #6 关卡数据与校验 | 强：断言表与 `LVL_*` |
| #7 猴池与翻找 | 强：`pile_rect`/`shelf_rect` |
| #8 断链与坠落 | 强：`water_y` |
| #9 够月判定 | 强：判定圆与 x 带 |
| #10 失败与归位 | 中：归位终点矩形 |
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

本系统不提供 UI。约束交 #13：顶部 HUD ≤ 1.5 格；底部 3.0 格内只放猴山、栖架与必要按钮；中央可玩带不得放常驻 UI；横屏出遮罩（Q6）。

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
| AC1 | 正逆式往返：经 `Camera2D` 与 `canvas_transform` 后，锚点/月亮屏幕位置误差 ≤ 0.5 px，且至少一例相机 `y≠0` | 单测：A1-05 的 `cam_y=−2.8` 下三条坐标往返 |
| AC2 | 水面恒在视口底上方 3.6 格（±0.01），与设备无关 | 单测：`water_y ∈ {−16, −8.8, −1}` × 视口 `9:16 / 9:19.5 / 9:20` 矩阵 |
| AC3 | 断言表 14 条各有一正一负夹具（`fixture:true`），错误码与表一致 | 校验器夹具：`data/levels/fixtures/` 14 对 |
| AC4 | 世界节点 `z_index` 严格递增且等于 SL6；`DragLayer` 在 `Pile/Shelf` 之上；`UILayer.layer > 0` | 场景树断言（不用截图） |
| AC5 | 三档竖屏 `9:16 / 9:19.5 / 9:20` 下：可玩带内容不裁切、水面 3.6 格、猴山贴右边 | headless 设窗尺寸 + 包围盒断言（AC5a 自动）；截图仅人工走查（AC5b） |
| AC6 | 换皮后坐标与判定圆位置不变 | 重跑 AC1 |
| AC7 | `pile_rect`/`shelf_rect` 与判定圆、`branch_bbox` 均不相交（基准 9:16） | 几何断言（矩形—圆最近点法） |
| AC8 | `ΣL` 超带高的关卡产生 `LVL_CHAIN_BAND` warning，且不阻断加载 | 负例夹具一条 |
| AC9 | `can_reach = 满足 F5 握点公式的锚点与月亮圆心的距离 ≤ ΣL`（供 #6 消费的辅助式） | 单测：三个距离用例 |

## Open Questions

| # | 问题 | 状态 | 建议 |
|---|---|---|---|
| Q1 | 03 §15 的"相机按链缩放"与本稿 SL4 冲突 | **需改 03** | 保留固定相机；把 03 §15 指标改为「链长约束 + 关卡设计规范」 |
| Q2 | `BranchDef` 缺 `length` 字段（本稿已用但在 03 §4.2 中不存在） | **需改 03** | 加 `@export var length: float = 2.0`，并在 02 §8.5 schema 同步 `len` |
| Q3 | 树干是否可偏离 `x=0` | 待定 | 先居中；需要时加 `trunk_x` 字段并扩一条断言 |
| Q4 | 非倒影月亮（`real`）从第几关起允许 | 待定 | A2 之后（与 02 §8.1 的变化轴解耦） |
| Q5 | 3 层静态背景是否够用（原 4 层视差作废） | 待定 | 不够时用 `Parallax2D.autoscroll`（不依赖相机），但要另立一条规则 |
| Q6 | 横屏与 4:3 竖屏平板的处置 | 待定 | 横屏：#13 遮罩；4:3：只保证枝条根 `y ≤ water_y+9.0` 的关卡，其余提示换设备 |
| Q7 | 02 §8.1 的"水位变化"轴按加载期还是运行期解释 | 待定 | 加载期（SL11）；若要做运行期涨水，须回改 SL4/SL11 |
| Q8 | 样例关卡 A1-05 池内几何不可解（`ΣL=8.0` < 落差 11.8） | **已知缺陷** | 由 #6 校验器落地后统一重算 10 个样例与 02 §8.4 的 16 关 |

---

## Review Log

| 日期 | 评审者 | 结论 | 处置 |
|---|---|---|---|
| 2026-12-10 | lead（初稿自查） | CONCERNS | v1 保留骨架，正文按下列评审重写 |
| 2026-12-10 | `level-designer`（workflow 代理） | FAIL（7 high） | 已闭环：宽高比/底锚、E6 与 expand、F5 缺月亮项、E7 自打样例、锚点几何、禁缩放 vs 链长、A1-05 可解性（→ Q8） |
| 2026-12-10 | `godot-gdscript-specialist`（workflow 代理） | CONCERNS（6 high） | 已闭环：相机底锚与 `visible_h`、AC5 竖屏比例、Shelf 归属与 `CanvasLayer` 断言、`branch_bbox` 无数据源（→ SL12/F5/Q2）、`LVL_*` 码表、正逆式与吸附距离 |
| 2026-12-10 | `game-designer`（workflow 代理） | FAIL（7 high） | 已闭环：F4 算式、`pile_rect` 上界、世界层与屏幕层矛盾、涨水与零运动、E7 判据、R11–R16 未定义、F5 未约束月亮；新增 Player Fantasy、AC8/AC9 |
| — | 未解决 | — | Q1/Q2 需同步修改 03 与 02；Q6/Q7/Q8 待用户裁决 |
