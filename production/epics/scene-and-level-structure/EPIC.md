# Epic: 场景与关卡结构

> **Layer**: Foundation
> **GDD**: design/gdd/scene-and-level-structure.md
> **Architecture Module**: core/level_geometry.gd + core/port_spec.gd + core/chain_layout.gd（#1/#4/#6 共享的坐标 / 端口 / 几何）；presentation/level_view.gd 与 Level 场景（Camera2D / 图层 / 拾取 Area / RID 表）（#1/#13）
> **Status**: Complete
> **Stories**: 15 stories (see `## Stories` below)

## Overview

本 epic 交付 #1 场景与关卡结构：1 格 = 100 px 的唯一坐标与换算、10.8×19.2 基准视口下的底锚相机与安全区 / 可玩带、固定的世界 z 序与 UILayer / DragLayer 层级、`Level` 场景的节点职责与 `LevelView` 的 RID→ChainNode 视图映射，以及 `validate_geometry` 与 `LVL_*` 几何校验。它落在 `core/level_geometry.gd`、`core/port_spec.gd`、`core/chain_layout.gd`（与 #4 拖拽与吸附、#6 关卡数据与校验共享的纯函数）以及 `presentation/level_view.gd` 与 `Level` 场景（Camera2D、Background / Pond / Tree / Moon、ChainLayer / MonkeyLayer / Pile / Shelf / FX、作为 Level 直接子节点的 UILayer 与 DragLayer、MonkeyPickArea）。本 epic 不实现拖拽、吸附、承重求解、状态机或关卡解析（由 #4 / #5 / #3 / #6 负责），只提供它们依赖的几何 / 端口契约与场景骨架。

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|-----------------|-------------|
| ADR-0002: Authoritative State Ownership and Immutable Snapshots | 单一写者、拒绝零写入、不可变快照；`water_y` 一关内只读、视图层不反写状态 | LOW/MEDIUM |
| ADR-0003: Coordinate, Port and Geometry Authority | 坐标 / 端口 / 几何唯一实现（`ports_at`、`all_ports`、`can_attach`、`port_id`）；F5 锚点几何与 0.1 外扩的 `branch_bbox` | LOW（纯数学）/ HIGH（Canvas 实机） |
| ADR-0004: Level Content Pipeline, Strict Parsing and Offline Validation | 关卡解析 / 校验管线与 `LVL_*` 门控；#1 `validate_geometry` 位于 #6 D2 之后、D3/D4 之前；离线校验不建模托举 | HIGH |
| ADR-0007: Scene Composition, Input Routing and Presentation Boundary | 场景组合、固定图层与 z 序、Camera2D 为 Level 直接子节点、输入路由与呈现边界（含 DeviceMask 遮罩） | HIGH |
| ADR-0008: Godot 4.7.1 Physics/Canvas Capability Verification | 4.7.1 物理 / Canvas 能力探针（拾取 Area、Canvas 公式、视口 / 相机）；目前仅 headless 探针证据 | 已实测（仅 headless）/ 真机 HIGH、NOT ASSESSED |

**Engine Risk（最高）**: HIGH — ADR-0003 的 Canvas / 实机假设、ADR-0004 的严格解析假设、ADR-0007 的真实窗口 / 输入假设；ADR-0008 仅有 headless 探针，Android / Web 与真机仍待验证。

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-scene-level-001 | 唯一坐标系与换算：1 格 = 100 px；世界原点 = 树干根部中央 `(0,0)`，`+x` 右、`+y` 上；数据格↔Godot 世界 px 只用 `Vector2(x,−y)×100` 与 `(world.x,−world.y)/100`；加载期换算一次，之后不得混算两种空间；`event.position`（视口）与 `global_position`（世界）不可直接比较。 | ADR-0003 ✅ |
| TR-scene-level-002 | 设计基准视口 10.8×19.2 格（1080×1920，`canvas_items+expand`），宽固定 10.8 格；只支持 9:16 ≤ 宽高比 ≤ 9:20 竖屏；9:19.5/9:20 只放宽可见高与可玩带上界、不裁内容；更宽（4:3、3:2、横屏）一律 `UI/DeviceMask` 全屏遮罩并阻断玩法输入，不做宽屏裁剪、不承诺部分可玩。 | ADR-0003, ADR-0007 ✅ |
| TR-scene-level-003 | 相机底锚恒等式：`cam_y = water_y + h_v/2 − 3.6`（格）；`Camera2D.position = Vector2(0, −cam_y×100)`、`zoom=(1,1)`，一关内零运动（不跟随、不缩放、不抖）；`Camera2D` 必须是 `Level` 直接子节点；`get_viewport().size_changed` 时重算 `cam_y` 与 F3/F4；水面恒在视口底上方 3.6 格（±0.01），与设备无关。 | ADR-0007 ⚠️ partial |
| TR-scene-level-004 | 安全区与可玩带：顶部 HUD 带 1.5 格；`usable_bottom=water_y+0.6`、`usable_top=water_y+h_v−5.1`、`band_height=h_v−5.7`（基准 9:16→13.5 格）；水面距底 3.6 格；底部 UI 带 0–3.0 格（只放猴山、栖架、必要按钮）；中央可玩带不得放常驻 UI；高屏时上界随 `h_v` 放宽。 | ❌ No ADR |
| TR-scene-level-005 | 世界节点与 z 序固定：Background −20、Pond/WaterSurface −10、Moon −9、枝条 Anchor 0、ChainLayer 10、MonkeyLayer 20、Pile/Shelf 30、FX 40；运行时禁止改 z 序。`UILayer(CanvasLayer, layer=1)` 与 `DragLayer(CanvasLayer, layer=2)` 是 Level 直接子节点；`UILayer/UI(Control)` 为 UI 根（`UI/…` 是其短路径）；`DragLayer/DragBody(Node2D)` 承载拖拽体、永远压住 HUD；断言 `UILayer.layer==1 ∧ DragLayer.layer==2`。 | ADR-0007 ✅ |
| TR-scene-level-006 | 拖拽空间换算：`DragBody.position` 是 `DragLayer` 内 px（`get_final_transform()` 只到 viewport、不含 `Camera2D`），不得与 `port.anchor_pos`（世界 px）或 `event.position` 直接比较；比较前经 `world_visual = get_viewport().get_canvas_transform().affine_inverse() * DragLayer.get_final_transform() * DragBody.position` 或等价反向式 合成到同一空间，同一帧只用一个空间；吸附基准是猴体中心 `snap_pose(port, child_kind)`（接触点 P 下方 L/2），不是端口接触点；`world_target_px = port.anchor_pos + Vector2(0, child_kind.length×50.0)`。 | ADR-0003, ADR-0007 ✅ |
| TR-scene-level-007 | `water_y` 只从关卡数据读一次，一关内不可变；不允许运行期涨水或水位动画；若将来要运行期涨水须同时改 SL4/SL11 并给出相机时序。 | ADR-0002, ADR-0004 ✅ |
| TR-scene-level-008 | 枝条字段契约：`id/pos/angle/length/grip/anchor` 六键必填、无默认；`anchor∈{hand,tail}`；`θ=deg_to_rad(angle)`，`anchor_pos=pos+Vector2(cosθ,sinθ)·length`；`grip`=该枝根关节承重上限（0=不限）；`branch_bbox` 由 `pos` 与 `anchor_pos` 逐分量 min/max 外扩 0.1 构造（须覆盖负角/向左实例），仅几何 QA，不得发校验码（`LVL_BRANCH_PILE` 已撤回）。 | ADR-0003, ADR-0004 ✅ |
| TR-scene-level-009 | `pile_rect=Rect2(halfW−3.2, water_y−3.6, 2.8, 3.0)`（右下），`shelf_rect=Rect2(−halfW+0.4, water_y−3.6, 2.8, 3.0)`（左下）；两者贴屏幕边、左右镜像、高 3.0 格（`halfW=w_v/2`）；月亮判定圆须与两者及顶部 HUD 带不相交（`LVL_MOON_UI`）。 | ADR-0003, ADR-0004 ⚠️ partial |
| TR-scene-level-010 | 加载期三态：`pending`（解析开始）→ `loaded`（节点树构建完成、坐标已转换、断言表全过）或 `rejected`（至少一条 `LVL_*` 失败）；`loaded` 后不回退；`rejected` 仅人工修复后重载；不合法关卡拒绝加载、不静默截断。 | ADR-0004, ADR-0007 ⚠️ partial |
| TR-scene-level-011 | 几何校验唯一入口：`validate_geometry(level: LevelDef, viewport_grid: Vector2 = VIEWPORT_GRID) -> Array[ValidationIssue]`，纯函数、返 issue 全集、不抛异常；`VIEWPORT_GRID=Vector2(10.8,19.2)` 固定基准，永不把实际可见高（9:19.5/9:20）传入；`ValidationIssue={code:StringName, level_id:StringName, field:StringName, message:String}`，`code` 即 `LVL_*`；#1 不检查缺键（只在 #6 D1/D2 通过后运行）、不定义/导出 `can_reach`。 | ADR-0003, ADR-0004 ✅ |
| TR-scene-level-012 | 段一枝条断言（全部须成立，任一失败发 `LVL_*` error 并拒绝加载）：`1 ≤ branches.size() ≤ 3`（LVL_BRANCH_COUNT）；`abs(branch.pos.x) ≤ 4.5`（LVL_BRANCH_X）；`water_y+3.0 ≤ branch.pos.y ≤ water_y+13.0`（LVL_BRANCH_Y）；`branch.pos.y > water_y`（LVL_BRANCH_UNDER_WATER）；`0.5 ≤ length ≤ 3.0`（LVL_BRANCH_LEN）；`branches[].id` 唯一（LVL_BRANCH_DUP）；`anchor∈{hand,tail}`（LVL_ANCHOR_ENUM）。 | ADR-0003, ADR-0004 ✅ |
| TR-scene-level-013 | 段一月亮断言：`0.3 ≤ moon_radius ≤ 1.7`；`reflection` 时 `moon_pos.y ≤ water_y`，`real` 或 `water` 时 `moon_pos.y − r ≥ water_y`（判定圆完全在水面以上）；`abs(moon_pos.x)+r ≤ 4.5`；判定圆与 `pile_rect`、`shelf_rect`、顶部 HUD 带（基准 9:16 屏幕坐标）不相交（不是整条 3.0 格带）；对应 LVL_MOON_RADIUS / LVL_MOON_SIDE / LVL_MOON_X / LVL_MOON_UI。 | ADR-0004 ⚠️ partial |
| TR-scene-level-014 | 比较口径：所有比较先 `round1` 到一位小数、再用 `EPS=1e-4`；`Rect2.intersects()` 不含边界（相切=不相交）；矩形—圆相交用最近点距离 `< r`，不用外接方形近似。 | ADR-0003 ⚠️ partial |
| TR-scene-level-015 | `LVL_CHAIN_BAND`：池内理论最长链 `ΣL ≤ band_height`，超限发 warning（基准 13.5 格），不阻断加载，但 #6 可达性搜索会判 `par/optimal` 不可达；F8 的 `Σ L_i(标准解) ≤ band_height` 是关卡设计约束，不是硬截断。 | ADR-0004 ✅ |
| TR-scene-level-016 | `PortType={HAND,TAIL_A,TAIL_B,LIFT}`；运行时 `Port` 只读记录 `{id:StringName, type, owner:Object, anchor_pos:Vector2, normal:Vector2, accepts(kind)->bool}`；`id` 全局唯一且确定：`port_id(owner_id,type)=owner_id+":"+PortType枚举名`（如 `br:<branch_id>:HAND`、`mn:<pool_id>:TAIL_A`）；`anchor_pos` 为世界 px，`normal` 为数据格单位朝向（+y 上，来自 #2 F9）；`accepts` 为真当且仅当 HAND 接任意 kind、TAIL_A/TAIL_B 接任意 kind、LIFT 只接托举请求且不进链；`owner` 可反查节点（ChainNode 或枝根）。 | ADR-0003 ⚠️ partial |
| TR-scene-level-017 | `all_ports()` 返回当前场景所有端口（含已占用/暂时非法者，可用性归 #5.commit_check）；每个可挂载 ChainNode 生成 1 个 HAND，按 kind 生成 TAIL_A 和（双尾时）TAIL_B；枝根按 `branch.anchor` 生成 1 个：`tail→TAIL_A` 否则 HAND；无该尾锚的 kind 不生成；对每个 `#5.can_support(T)` 为真的目标关节另生成 1 个 LIFT：`owner=T.child_node`、`anchor_pos=Vector2(lift_anchor.x,−lift_anchor.y)×100`、`normal=dir_to_parent`，仅参与 `DragMode.SUPPORT` 吸附候选、不进 hand/tail 集合；托举成功新增 S 后重建端口集合；`can_attach(parent,piece,port)` 只是 `port.accepts(piece.kind)` 结构预筛，最终合法性一律 #5.commit_check。 | ADR-0003 ⚠️ partial |
| TR-scene-level-018 | `ports_at(level, placements) -> Array[PortSpec]` 是离线纯投影（#4 R16 layout_chain、#6 R5 用）：`placements: Dictionary[String,Vector2]` 只含已摆放猴（key=`"mn:"+pool_id`，String 不是 StringName；value=猴体中心数据格）；枝根始终来自 `level.branches`；逐枝 F5、逐猴 #2 F9 静态锚点直接求值；返回 `PortSpec{id,type,owner_id,anchor_pos,normal,accepts(kind)}`，`owner_id` 为 `br:<branch_id>` / `mn:<pool_id>`（不建 Object）、`anchor_pos` 仍世界 px；只出 HAND/TAIL_A/TAIL_B、不生成 LIFT；不创建/读 Node、不读 get_tree()、不调 #5 can_pick/is_legal/commit_check、不写状态；缺 kind/锚点资源返回空 Array（调用方报 UNKNOWN_PORT，不估算）；与运行时 all_ports() 同 placement 逐项相等。 | ADR-0003, ADR-0004 ✅ |
| TR-scene-level-019 | 拾取层与 RID 表：`LAYER_MONKEY: int = 1`，掩码 `1 << LAYER_MONKEY`；每只可拾取猴有 `MonkeyPickArea: Area2D`（`collision_layer=1<<LAYER_MONKEY`、`collision_mask=0`、`monitorable=true`、`input_pickable=false`），正中一个 `CircleShape2D`，半径由 #4 `PICK_RADIUS` 设置，不拿 Sprite 边界当拾取体；`LevelView` 建立 `RID→ChainNode` 注册表并提供 `chain_node_for_rid(rid)`；#4 的 `intersect_shape` 命中后只查这张表。 | ADR-0007, ADR-0008 ⚠️ partial |
| TR-scene-level-020 | 背景为 3 层静态贴图（星空/远山/芦苇），不做视差；单层全屏贴图 ≤900 KB、合计 ≤2.5 MB；水面整幅宽，倒影型月亮倒影与判定圆同屏位置、偏移由 shader 产生不改数据；Reskin 只换背景/树/水面贴图，坐标系与判定圆不变。 | ADR-0007 ⚠️ partial |

**覆盖统计（ADR 文本覆盖审计，不等于实现或测试通过）**: 10 covered / 9 partial / 1 gap。Untraced（gap）: TR-scene-level-004。`workflow=standard` 下这些未追踪项按 informational 处理，不阻断 epic 创建；`/create-stories` 会为无 ADR 的条目写 `ADR: N/A`。

## Definition of Done

This epic is complete when:
- All stories are implemented, reviewed, and closed via `/story-done`
- All acceptance criteria from `design/gdd/scene-and-level-structure.md` are verified
- All Logic and Integration stories have passing test files in `godot/tests/`
- All Visual/Feel and UI stories have retained screenshots in `production/qa/evidence/` — each screen touched for UI, plus a lead sign-off for Visual/Feel

## Next Step

Run `/story-readiness production/epics/scene-and-level-structure/story-001-coordinate-camera-and-play-band.md` to check the first story.

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | 坐标换算、相机底锚与可玩带 | Logic | Complete | ADR-0003 |
| 002 | 枝条握点、包围盒与猴山/栖架矩形 | Logic | Complete | ADR-0003 |
| 003 | validate_geometry 入口与段一枝条断言 | Logic | Complete | ADR-0004 |
| 004 | 段一月亮断言与 LVL_CHAIN_BAND | Logic | Complete | ADR-0004 |
| 005 | 13 对校验夹具 | Integration | Complete | ADR-0004 |
| 006 | Port 契约与端口 ID | Logic | Complete | ADR-0003 |
| 007 | ports_at 离线纯投影 | Logic | Complete | ADR-0003 |
| 008 | Level 场景组合、z 序与 Camera2D | Integration | Complete | ADR-0007 |
| 009 | 拖拽空间换算与吸附目标 | Integration | Complete | ADR-0007 |
| 010 | 视口比例、可玩带与 DeviceMask | UI | Complete | ADR-0007 |
| 011 | 三层静态背景、水面倒影与 Reskin | Visual/Feel | Complete | ADR-0007 |
| 012 | 运行时 all_ports()、LIFT 与 can_attach | Integration | Complete | ADR-0003 |
| 013 | MonkeyPickArea 与 RID 注册表 | Integration | Complete | ADR-0007 |
| 014 | 加载期三态 pending / loaded / rejected | Integration | Complete | ADR-0004 |
| 015 | 够月判据归属：唯一引用 #9，不导出 can_reach | Logic | Complete | ADR-0004 |
