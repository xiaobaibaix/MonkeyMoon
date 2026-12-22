# Story 009: 拖拽空间换算与吸附目标

> **Epic**: 场景与关卡结构
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-22

## Context

**GDD**: `design/gdd/scene-and-level-structure.md`
**Requirement**: `TR-scene-level-006`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Scene Composition, Input Routing and Presentation Boundary
**Governing ADRs**: ADR-0007 (primary), ADR-0003
**ADR Decision Summary**: `DragBody.position` 是 `DragLayer` 内 px（`get_final_transform()` 只到 viewport、不含 `Camera2D`），不得与 `port.anchor_pos`（世界 px）或 `event.position` 直接比较；比较前经 `world_visual = get_viewport().get_canvas_transform().affine_inverse() * DragLayer.get_final_transform() * DragBody.position` 或等价反向式合成到同一空间，同一帧只用一个空间；吸附基准是猴体中心 `snap_pose(port, child_kind)`（接触点 P 下方 L/2），`world_target_px = port.anchor_pos + Vector2(0, child_kind.length×50.0)`。
**ADR Version**: 2026-12-21
**Traceability note**: TR-scene-level-006 covered by ADR-0003/0007。

**Engine**: Godot 4.7.1 | **Risk**: HIGH（Canvas 公式 / 真实窗口）
**Engine Notes**: `CanvasLayer.get_final_transform()`、`Viewport.get_canvas_transform()` 为 post-cutoff API；不得用 `get_screen_transform()`/Node `global_position`/相对 Node 的 `get_canvas_transform()`。

**Control Manifest Rules (this layer)**:
- Required: 坐标公式：`world_visual = canvas_transform.affine_inverse() * DragLayer.get_final_transform() * DragBody.position`；`layer_target = DragLayer.get_final_transform().affine_inverse() * canvas_transform * world_target_px`
- Forbidden: Never 把 `DragBody.position` 与 `port.anchor_pos`/`event.position` 直接比较；Never 用 `get_screen_transform()`/`global_position` 反算世界坐标
- Guardrail: 坐标/ghost 只做 O(1) Canvas 变换乘法；不遍历 Node 树

---

## Acceptance Criteria

*From GDD `design/gdd/scene-and-level-structure.md`, scoped to this story:*

- [x] **GIVEN** 非零 `Camera2D` 偏移与 `DragLayer/DragBody`，**WHEN** 把 `DragBody.position` 设为 `DragLayer.get_final_transform().affine_inverse() * get_viewport().get_canvas_transform() * world_target_px`，**THEN** `world_visual = get_viewport().get_canvas_transform().affine_inverse() * DragLayer.get_final_transform() * DragBody.position` 与 `world_target_px` 差 ≤ 0.5 px。
- [x] **GIVEN** 可用 `normal` 端口（`L=2`），**WHEN** 按 #4 F7 算吸附目标，**THEN** `world_target_px = port.anchor_pos + Vector2(0, kind.length×50) = port.anchor_pos + Vector2(0, 100)`；`world_target_px − port.anchor_pos = (0, 100)`，接触点不是视觉中心（`snap_pose = anchor_grid − (0, L/2)`）。
- [x] **GIVEN** 一帧内的拖拽换算，**THEN** 同一帧只用一个空间：`DragBody.position`（DragLayer px）不与 `port.anchor_pos`（世界 px）或 `event.position`（视口）直接比较。

---

## Implementation Notes

*Derived from ADR-0007 Implementation Guidelines:*

- 在 `level_view.gd` 加纯 helper：`world_visual(drag_body_pos: Vector2) -> Vector2` 用 `get_viewport().get_canvas_transform().affine_inverse() * drag_layer.get_final_transform() * drag_body.position`（只读，不写权威状态）；`layer_target(world_target_px: Vector2) -> Vector2` = `drag_layer.get_final_transform().affine_inverse() * get_viewport().get_canvas_transform() * world_target_px`；`snap_world_target(port: Dictionary, child_kind: MonkeyKind) -> Vector2` = `port.anchor_pos + Vector2(0, child_kind.length * 50.0)`（等价 `to_world_px(snap_pose(port, child_kind))`）。
- 不实现拖拽 controller（#4 的职责）；只提供空间换算与吸附目标 helper + 断言测试。不比较 `event.position` 与 `anchor_pos`。
- 测试 `godot/tests/integration/scene-and-level-structure/drag-space-conversion-and-snap-target_test.gd`：实例化 Level、`bind_level`、设 `Camera2D.position` 非零（cam_y=−2.8），取 normal（L=2）可用端口：断言 `snap_world_target(port, normal) == port.anchor_pos + Vector2(0, 100)`；把 `DragBody.position` 设为 `layer_target(world_target)`，断言 `world_visual(DragBody.position)` 与 `world_target` 差 ≤0.5px；`world_target_px − port.anchor_pos == (0, 100)`；至少一例相机偏移非零。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 008：场景与 Camera2D
- Story 012：`all_ports()` 运行时

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- `godot/tests/integration/scene-and-level-structure/drag-space-conversion-and-snap-target_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present and passing (286/286 full suite, 2026-12-22)

---

## Dependencies

- Depends on: Story 008, Story 006
- Unlocks: None

---

## Completion Notes
**Completed**: 2026-12-22
**Criteria**: 3/3 passing (COVERED by integration tests)
**Deviations**: None. Helpers live on LevelView (world_visual/layer_target/snap_world_target) and fall back to identity outside the scene tree; no drag controller implemented.
**Test Evidence**: Integration: test file at `godot/tests/integration/scene-and-level-structure/drag-space-conversion-and-snap-target_test.gd` (6 cases; full suite 286/286)
**Code Review**: Skipped (review_mode lean)
