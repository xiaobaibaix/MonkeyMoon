# Story 008: Level 场景组合、z 序与 Camera2D

> **Epic**: 场景与关卡结构
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-22

## Context

**GDD**: `design/gdd/scene-and-level-structure.md`
**Requirement**: `TR-scene-level-005`, `TR-scene-level-003`, `TR-scene-level-007`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Scene Composition, Input Routing and Presentation Boundary
**Governing ADRs**: ADR-0007 (primary), ADR-0002, ADR-0003
**ADR Decision Summary**: `Level` 场景固定节点树与硬层级：世界 z 序 Background −20 / Pond、WaterSurface −10 / Moon −9 / 枝条 Anchor 0 / ChainLayer 10 / MonkeyLayer 20 / Pile、Shelf 30 / FX 40，运行时不得改序；`UILayer(layer=1)` 与 `DragLayer(layer=2)` 是 `Level` 直接子节点，`UILayer/UI` 是唯一 Control 根（`mouse_filter=IGNORE`），`DragLayer/DragBody` 存在；`Camera2D` 是 `Level` 直接子节点，底锚 `cam_y = water_y + h_v/2 − 3.6`、`zoom=(1,1)`、零运动、`size_changed` 重算；`water_y` 只读一次。
**ADR Version**: 2026-12-21
**Traceability note**: TR-scene-level-003 为 partial（ADR-0007 场景/相机权威 + ADR-0003 坐标）；TR-005/007 covered。

**Engine**: Godot 4.7.1 | **Risk**: HIGH（真实窗口/Canvas 假设）
**Engine Notes**: `Camera2D`、`CanvasLayer.get_final_transform()`、`Viewport.get_canvas_transform()` 为 post-cutoff API（ADR-0008 headless 探针通过）；真实窗口行为 NOT ASSESSED。

**Control Manifest Rules (this layer)**:
- Required: 场景优先：`Level` 节点树全部在 `.tscn` 摆好，不在 `_ready` 里 new；硬层级与层号；`Camera2D` 是 `Level` 直接子节点；展示层只读快照、不改权威状态
- Forbidden: Never 运行时用脚本构建整棵 Level/HUD 场景树；Never 让 `Camera2D` 非直接子节点；Never 让展示层写 `used/chain_version/input_locked` 等权威字段
- Guardrail: 场景静态化；运行时例外只随实际断链/挂接量增长（pool≤9）

---

## Acceptance Criteria

*From GDD `design/gdd/scene-and-level-structure.md`, scoped to this story:*

- [x] **GIVEN** 生产 `Level` 场景，**WHEN** 加载，**THEN** 世界节点 `z_index` 严格按表：Background −20、Pond/WaterSurface −10、Moon −9、枝条 Anchor 0、ChainLayer 10、MonkeyLayer 20、Pile/Shelf 30、FX 40，加载后不变；`UILayer`(CanvasLayer, layer=1) 与 `DragLayer`(CanvasLayer, layer=2) 是 `Level` 直接子节点；`UILayer/UI`(Control, mouse_filter=IGNORE) 是 UI 根；`DragLayer/DragBody`(Node2D) 存在。
- [x] **GIVEN** `Camera2D`，**THEN** 是 `Level` 直接子节点，`position = Vector2(0, −cam_y×100)`、`zoom = (1,1)`，一关内零运动（不跟随/不缩放/不抖）；`get_viewport().size_changed` 时重算 `cam_y` 与 F3/F4（水面恒在视口底上方 3.6 格 ±0.01）。
- [x] **GIVEN** 关卡数据，**THEN** `water_y` 只读一次、一关内不可变（不涨水、无水位动画）。
- [x] **GIVEN** 相机 `y≠0`（`water_y=−8.8 → cam_y=−2.8`），**WHEN** 经 `Camera2D` 与 `canvas_transform` 做锚点/月亮的正逆式往返，**THEN** 屏幕位置误差 ≤ 0.5 px。

---

## Implementation Notes

*Derived from ADR-0007 Implementation Guidelines:*

- 新建 `godot/scenes/level.tscn`（根 Node2D 名 `Level`，挂 `godot/scripts/presentation/level_view.gd`，`class_name LevelView extends Node2D`）。**场景优先**：节点树全部在 `.tscn` 里摆好，不在 `_ready` 里 new 整棵树。
- 节点树（GDD SL9）：`Level` → `Camera2D`、`Background`（含 3 个静态层子节点，Story 011 做贴图）、`Tree`、`Pond`（含 `WaterSurface`）、`Moon`、`ChainLayer`、`MonkeyLayer`、`Pile`、`Shelf`、`FX`、`UILayer`(CanvasLayer, layer=1) → `UI`(Control, mouse_filter=IGNORE) → `DeviceMask`(ColorRect, 默认隐藏；Story 010 接逻辑)、`DragLayer`(CanvasLayer, layer=2) → `DragBody`(Node2D)。
- z_index：`Background` −20；`Pond` 与 `WaterSurface` −10；`Moon` −9；`Tree` 与枝条 `Anchor` 0；`ChainLayer` 10；`MonkeyLayer` 20；`Pile`、`Shelf` 30；`FX` 40。`UILayer`/`DragLayer` 是 CanvasLayer，不进世界 z 序。运行时不得改 z 序。
- `Camera2D` 必须是 `Level` 直接子节点（E11：父节点缩放会补偿 zoom）。`Camera2D.position = Vector2(0, −cam_y×100)`、`zoom=(1,1)`、一关内零运动（不跟随/不缩放/不抖）。`get_viewport().size_changed` → 重算 `cam_y` 与 F3/F4（用 `get_viewport().get_visible_rect().size.y / 100.0` 得 `h_v`）；`cam_y = LevelGeometry.camera_center_y(water_y, h_v)`。
- `LevelView` API：`bind_level(level: Dictionary, layout: Dictionary = {}) -> void`：记录 `water_y`（只读一次）、存 level 引用、调 `_apply_camera()`；`camera_pose() -> Dictionary`；`water_y` 用私有 setter / 只读属性，二次设置被忽略。不实现拖拽/吸附/承重/状态机/关卡解析（由 #4/#5/#3/#6 负责）。
- 测试 `godot/tests/integration/scene-and-level-structure/level-view-scene-and-z-order_test.gd`：实例化 `level.tscn`，断言节点路径存在、`z_index` 表、`UILayer.layer==1`/`DragLayer.layer==2` 是 Level 直接子节点、`UI.mouse_filter==IGNORE`、`DragBody` 存在；`Camera2D` 是直接子节点；`bind_level` 后 `Camera2D.position == Vector2(0, −cam_y×100)`、`zoom==Vector2(1,1)`；`water_y` 二次设置被忽略/不可变；`size_changed` 后重算。
- AC4 正逆式往返：实例化场景 + `bind_level(water_y=−8.8)` → `cam_y=−2.8`，取锚点/月亮经 `Camera2D` 与 `get_viewport().get_canvas_transform()` 正逆式换算，误差 ≤0.5 px。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 009：拖拽空间换算
- Story 010：视口比例与 `DeviceMask`
- Story 011：背景/水面/Reskin
- Story 012/013：端口与拾取
- Story 014：加载期三态

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- `godot/tests/integration/scene-and-level-structure/level-view-scene-and-z-order_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present — `godot/tests/integration/scene-and-level-structure/level-view-scene-and-z-order_test.gd` (9 `test_*` functions; gdUnit4 integration suite passing, full suite 179/179)

---

## Dependencies

- Depends on: Story 001
- Unlocks: Story 009, Story 010, Story 011, Story 012, Story 013, Story 014

---

## Completion Notes
**Completed**: 2026-12-22
**Criteria**: 4/4 passing (all COVERED by integration tests)
**Deviations**: None
**Test Evidence**: Integration: test file at `godot/tests/integration/scene-and-level-structure/level-view-scene-and-z-order_test.gd`
**Code Review**: Skipped (review_mode lean)
