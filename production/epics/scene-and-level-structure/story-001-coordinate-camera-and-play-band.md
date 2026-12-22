# Story 001: 坐标换算、相机底锚与可玩带

> **Epic**: 场景与关卡结构
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-22

## Context

**GDD**: `design/gdd/scene-and-level-structure.md`
**Requirement**: `TR-scene-level-001`, `TR-scene-level-003`, `TR-scene-level-004`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Coordinate, Port and Geometry Authority
**Governing ADRs**: ADR-0003 (primary), ADR-0007
**ADR Decision Summary**: 坐标/几何唯一实现：1 格 = 100 px，数据格 +y 上 ↔ 世界 px 的 `Vector2(x,−y)×100`；相机底锚 `cam_y = water_y + h_v/2 − 3.6`、`zoom=(1,1)` 一关内零运动；可玩带 `usable_bottom=water_y+0.6`、`usable_top=water_y+h_v−5.1`、`band_height=h_v−5.7`。
**ADR Version**: 2026-12-21
**Traceability note**: TR-scene-level-004 在 epic 覆盖审计中为 gap（无专门 ADR）；按 ADR-0003 的坐标权威与 ADR-0007 的固定相机实现。

**Engine**: Godot 4.7.1 | **Risk**: LOW（纯数学）
**Engine Notes**: 纯 `Vector2`/`float` 运算，无 post-cutoff API；不建 Node、不读 `get_viewport()`（`h_v` 由调用方传入）。

**Control Manifest Rules (this layer)**:
- Required: 坐标公式集中 `LevelGeometry`，下游只调用；`VIEWPORT_GRID=Vector2(10.8,19.2)` 固定设计基准
- Forbidden: Never 复制第二份坐标公式或让下游各自换算
- Guardrail: 纯函数 O(1)；无 Node/Canvas API

---

## Acceptance Criteria

*From GDD `design/gdd/scene-and-level-structure.md`, scoped to this story:*

- [x] **GIVEN** 数据格点 `(x, y)`，**WHEN** 正逆式换算（`to_world_px` / `to_grid`），**THEN** 世界坐标 `= Vector2(x, −y) × 100`（1 格 = 100 px、原点 = 树干根部中央 `(0,0)`、`+x` 右 `+y` 上），往返误差 ≤ 1e-4，且加载期只换算一次。
- [x] **GIVEN** `water_y ∈ {−16, −8.8, −1}` × `h_v ∈ {19.2, 19.5, 20.0}`，**WHEN** 按 F2 算 `cam_y = water_y + h_v/2 − 3.6`，**THEN** 由 F3 `water_from_bottom = h_v/2 − (cam_y − water_y) = 3.6 ± 0.01`（与设备无关），`camera_pose.position = Vector2(0, −cam_y×100)`、`zoom = (1,1)`；`water_y=−8.8` → `cam_y=−2.8`。
- [x] **GIVEN** `h_v` 与 `water_y`，**WHEN** 按 F4 算可玩带，**THEN** `usable_bottom = water_y + 0.6`、`usable_top = water_y + h_v − 5.1`、`band_height = h_v − 5.7`；9:16 → `[water_y+0.6, water_y+14.1]`、13.5 格；9:19.5 → 13.8、9:20 → 14.3；`usable_top − usable_bottom = band_height`。
- [x] **GIVEN** `VIEWPORT_GRID`，**THEN** 固定设计基准 `Vector2(10.8, 19.2)`；可玩带公式接收实际 `h_v` 参数但不改 `VIEWPORT_GRID`；纯函数、无 Node/Canvas 调用。

---

## Implementation Notes

*Derived from ADR-0003 Implementation Guidelines:*

- 在 `godot/scripts/core/level_geometry.gd`（唯一几何模块）补 F1–F4 的纯函数：`to_world_px(grid: Vector2) -> Vector2`（= `Vector2(grid.x, -grid.y) * 100.0`）、`to_grid(world_px: Vector2) -> Vector2`（已有 `grid_to_world_px` / `world_px_to_grid` 可保留为别名或直接改名，保持调用点可加载）；`camera_center_y(water_y: float, view_height: float) -> float` = `water_y + view_height / 2.0 - 3.6`；`camera_pose(water_y: float, view_height: float) -> Dictionary` 返回 `{cam_y, position: Vector2(0.0, -cam_y * 100.0), zoom: Vector2.ONE}`；`usable_band(water_y: float, view_height: float) -> Dictionary` 返回 `{usable_bottom, usable_top, band_height}`（`band_height = view_height - 5.7`）。
- 常量：`WATER_FROM_BOTTOM := 3.6`、`HUD_TOP_CELLS := 1.5`、`PLAY_BAND_BOTTOM_OFFSET := 0.6`（`usable_bottom = water_y + 0.6`）、`BAND_BOTTOM_UI := 3.0`（`usable_top = water_y + h_v − 1.5 − 3.6 = water_y + h_v − 5.1`）。`VIEWPORT_GRID := Vector2(10.8, 19.2)` 保持固定基准；`h_v` 由调用方传实际可见高（9:16→19.2、9:19.5→19.5、9:20→20.0）。
- 算例（GDD §坐标与带内判定算例）：`water_y=−8.8, h_v=19.2` → `cam_y=−2.8`、`usable=[−8.2, 5.3]`、`band_height=13.5`；`water_y=−16` → `cam_y=−10.0`；`water_y=−1` → `cam_y=5.0`。
- 不要改 `layout_chain` / `ports_at` 行为；不新建 `port_spec.gd`/`chain_layout.gd` 副本（`ports_at`/`layout_chain` 已在 `level_geometry.gd`）。
- 测试 `godot/tests/unit/scene-and-level-structure/coordinate-camera-and-play-band_test.gd`（`extends GdUnitTestSuite`）：F1 往返（含负坐标、非整数）误差 ≤1e-4；F2/F3 在 `water_y∈{−16,−8.8,−1}` × `h_v∈{19.2,19.5,20.0}` 九宫格断言 `water_from_bottom = 3.6 ± 0.01`；F4 三档 `band_height` = 13.5 / 13.8 / 14.3 且 `usable_top−usable_bottom = band_height`；`camera_pose` 的 position/zoom 值。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 002：枝条握点 F5、`branch_bbox`、`pile_rect`/`shelf_rect`
- Story 008：`LevelView` 场景里 `Camera2D` 的挂接与 `size_changed` 重算
- Story 010：视口比例、`DeviceMask`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `godot/tests/unit/scene-and-level-structure/coordinate-camera-and-play-band_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present — `godot/tests/unit/scene-and-level-structure/coordinate-camera-and-play-band_test.gd` (14 `test_*` functions; gdUnit4 unit suite passing, full suite 151/151)

---

## Dependencies

- Depends on: None
- Unlocks: Story 003, Story 008

---

## Completion Notes
**Completed**: 2026-12-22
**Criteria**: 4/4 passing (all COVERED by unit tests)
**Deviations**: None (Implementation Notes worked examples corrected to −10.0 / 5.0 per F2)
**Test Evidence**: Logic: test file at `godot/tests/unit/scene-and-level-structure/coordinate-camera-and-play-band_test.gd`
**Code Review**: Skipped (review_mode lean)
