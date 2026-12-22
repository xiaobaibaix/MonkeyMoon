# Story 013: MonkeyPickArea 与 RID 注册表

> **Epic**: 场景与关卡结构
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-22

## Context

**GDD**: `design/gdd/scene-and-level-structure.md`
**Requirement**: `TR-scene-level-019`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Scene Composition, Input Routing and Presentation Boundary
**Governing ADRs**: ADR-0007 (primary), ADR-0008
**ADR Decision Summary**: `LAYER_MONKEY: int = 1`，掩码 `1 << LAYER_MONKEY`；每只可拾取猴有 `MonkeyPickArea: Area2D`（`collision_layer=1<<LAYER_MONKEY`、`collision_mask=0`、`monitorable=true`、`input_pickable=false`），正中一个 `CircleShape2D`，半径由 #4 `PICK_RADIUS` 设置，不拿 Sprite 边界当拾取体；`LevelView` 建立 `RID→ChainNode` 注册表并提供 `chain_node_for_rid(rid)`；#4 的 `intersect_shape` 命中后只查这张表。
**ADR Version**: 2026-12-21
**Traceability note**: TR-scene-level-019 为 partial（ADR-0007 场景/输入 + ADR-0008 物理探针）；按 GDD 接口契约实现。

**Engine**: Godot 4.7.1 | **Risk**: HIGH（物理查询/真实窗口）
**Engine Notes**: `Area2D.get_rid()`、`PhysicsDirectSpaceState2D.intersect_shape()`、`CollisionShape2D` 为 post-cutoff API（ADR-0008 headless 探针通过）；新 `Area2D` 等一个物理步才可拾取。

**Control Manifest Rules (this layer)**:
- Required: 每只可拾取猴 `MonkeyPickArea` 在 `.tscn`/模板场景摆好（场景优先）；拾取只查 `LevelView.chain_node_for_rid(rid)`；`RID→ChainNode` 只读查表，节点重建后刷新
- Forbidden: Never 用 Sprite 边界当拾取体；Never 让 `MonkeyPickArea` 做拾取门判定（`#5.can_pick` 是唯一门）
- Guardrail: 一次 shape 查询；`intersect_shape` 命中后 O(1) 查表

---

## Acceptance Criteria

*From GDD `design/gdd/scene-and-level-structure.md`, scoped to this story:*

- [x] **GIVEN** 每只可拾取猴，**THEN** 有 `MonkeyPickArea: Area2D`（`collision_layer = 1 << LAYER_MONKEY`，`LAYER_MONKEY = 1`；`collision_mask = 0`；`monitorable = true`；`input_pickable = false`）和正中一个 `CircleShape2D`，半径由 #4 `PICK_RADIUS` 设置（不是 Sprite 边界）。
- [x] **GIVEN** `LevelView`，**THEN** 建立 `RID → ChainNode` 注册表并提供 `chain_node_for_rid(rid)`；重载/重建后旧 RID 查不到。
- [x] **GIVEN** headless shape query 命中一个 `MonkeyPickArea`，**THEN** `chain_node_for_rid(hit.rid)` 返回对应 `ChainNode`。

---

## Implementation Notes

*Derived from ADR-0007 Implementation Guidelines:*

- 每只可拾取猴在场景中有 `MonkeyPickArea: Area2D`（`collision_layer = 1 << LAYER_MONKEY`、`collision_mask = 0`、`monitorable = true`、`input_pickable = false`），正中一个 `CircleShape2D`，半径由 #4 `PICK_RADIUS` 设置（先查 #4 GDD 的 `PICK_RADIUS` 值；GDD 未给则用占位常量并在注释里标明来源待定）。不拿 Sprite 边界当拾取体。`LAYER_MONKEY := 1`（掩码 `1 << 1`）。
- `LevelView` 建立 `RID → ChainNode` 注册表并提供 `chain_node_for_rid(rid) -> Node`（重载/重建后旧 RID 查不到）；`#4` 的 `intersect_shape` 命中后只查这张表。
- 场景优先：`MonkeyPickArea` 做成场景/模板（如 `godot/scenes/monkey_view.tscn` 或 `level.tscn` 内的实例）；若 `MonkeyView` 需动态实例（猴是数据决定），至少模板场景在编辑器里。
- 测试 `godot/tests/integration/scene-and-level-structure/monkey-pick-area-and-rid-registry_test.gd`：建 `LevelView`，放猴 → 每只猴有 Area2D（layer/mask/monitorable/input_pickable/CircleShape2D 半径），`chain_node_for_rid(area.get_rid())` 命中；headless shape query 命中后反查 `chain_node_for_rid(hit.rid)`（`PhysicsDirectSpaceState2D.intersect_shape`）；重建后旧 RID 查不到。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 008：场景骨架
- Story 012：`all_ports()`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- `godot/tests/integration/scene-and-level-structure/monkey-pick-area-and-rid-registry_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present and passing (262/262 full suite, 2026-12-22)

---

## Dependencies

- Depends on: Story 008
- Unlocks: None

---

## Completion Notes
**Completed**: 2026-12-22
**Criteria**: 3/3 passing (COVERED by integration tests)
**Deviations**: No ChainNode class exists yet (#5 not implemented) so registry values are Node; MonkeyView is a Foundation minimal template (no Sprite yet); LAYER_MONKEY lives in MonkeyView (LevelGeometry unchanged).
**Test Evidence**: Integration: test file at `godot/tests/integration/scene-and-level-structure/monkey-pick-area-and-rid-registry_test.gd` (7 cases; scene integration 23/23; full 262/262)
**Code Review**: Skipped (review_mode lean)
