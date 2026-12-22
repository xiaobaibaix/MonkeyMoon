# Story 007: ports_at 离线纯投影

> **Epic**: 场景与关卡结构
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-22

## Context

**GDD**: `design/gdd/scene-and-level-structure.md`
**Requirement**: `TR-scene-level-018`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Coordinate, Port and Geometry Authority
**Governing ADRs**: ADR-0003 (primary), ADR-0004
**ADR Decision Summary**: `ports_at(level, placements) -> Array[PortSpec]` 是离线纯投影：`owner_id` 为 `"br:"+branch_id` / `"mn:"+pool_id`（不建 Object）、`anchor_pos` 世界 px、`normal` 数据格单位朝向、含 `accepts(kind)`；只出 HAND/TAIL_A/TAIL_B、不生成 LIFT；缺 kind/锚点返回空 Array；不创建/读 Node、不读 `get_tree()`、不调 #5、不写状态。
**ADR Version**: 2026-12-21
**Traceability note**: TR-scene-level-018 covered by ADR-0003/0004。

**Engine**: Godot 4.7.1 | **Risk**: LOW（纯数学）
**Engine Notes**: 纯 GDScript；无 Node、无 get_tree、无 post-cutoff API。

**Control Manifest Rules (this layer)**:
- Required: `ports_at` 与运行时 `all_ports()` 共用同一 `port_id` 及端口生成规则，逐项相等
- Forbidden: Never 在 `ports_at` 里读 Node/`get_tree()`/调 #5 或写状态；Never 估算缺失 kind 的坐标
- Guardrail: O(n) 端口扫描；结果确定（与 placements 插入顺序无关）

---

## Acceptance Criteria

*From GDD `design/gdd/scene-and-level-structure.md`, scoped to this story:*

- [x] **GIVEN** `level` 与 `placements: Dictionary[String, Vector2]`（key=`"mn:"+pool_id`，value=猴体中心数据格），**WHEN** 调 `ports_at(level, placements)`，**THEN** 返回 `Array[PortSpec]`：`owner_id` 为 `"br:"+branch_id` / `"mn:"+pool_id`（不建 Object）、`anchor_pos` 世界 px、`normal` 数据格单位朝向、含 `accepts(kind)`；只出 HAND/TAIL_A/TAIL_B，不生成 LIFT。
- [x] **GIVEN** normal/longtail/twintail，**WHEN** 调 `ports_at`，**THEN** 每只猴生成 HAND 1 个 + 按 `tail_anchors` 生成 TAIL_A/TAIL_B（数量 = hand+tail 槽位 1/2/3）；每个 branch 生成 1 个（按 anchor）；无该尾锚的 kind 不生成；结果确定（与 placement 插入顺序无关）。
- [x] **GIVEN** 缺 kind / 锚点资源，**WHEN** 调 `ports_at`，**THEN** 返回空 `Array`（调用方报 `UNKNOWN_PORT`，不估算）；函数不创建/读 Node、不读 `get_tree()`、不调 #5、不写状态。

---

## Implementation Notes

*Derived from ADR-0003 Implementation Guidelines:*

- `ports_at(level, placements)` 已存在（`level_geometry.gd:68`），本 story 补 `PortSpec.accepts(kind)` 与 `owner_id` 字段语义（已有 owner_id），保证 `owner_id` 为 `br:<branch_id>` / `mn:<pool_id>` 字符串且不建 Object。
- 确认：只出 HAND/TAIL_A/TAIL_B、不生成 LIFT；缺 kind/锚点资源返回 `[]`；不读 Node/get_tree/#5/写状态；结果按 id 排序确定（已实现）。
- 补测试 `godot/tests/unit/scene-and-level-structure/ports-at-offline-projection_test.gd`：normal/longtail/twintail placements → 端口数 1/2/3 每猴 + 每枝 1 个；`owner_id` 字符串格式；`anchor_pos` 世界 px 与 `anchor_grid` 一致；`normal` 值；无尾锚 kind 不生成 TAIL；缺失 kind → `[]`；placements 插入顺序不影响结果；`accepts` 与 `is_legal`/`can_attach` 一致（Story 012 的契约）。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 012：运行时 `all_ports()` 与 LIFT
- Story 006：`PortType`/`port_id` 契约本体

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `godot/tests/unit/scene-and-level-structure/ports-at-offline-projection_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present — `godot/tests/unit/scene-and-level-structure/ports-at-offline-projection_test.gd` (11 `test_*` functions; gdUnit4 unit suite passing, full suite 207/207 at close)

---

## Dependencies

- Depends on: Story 006
- Unlocks: Story 012

---

## Completion Notes
**Completed**: 2026-12-22
**Criteria**: 3/3 passing (all COVERED by unit tests)
**Deviations**: None
**Test Evidence**: Logic: test file at `godot/tests/unit/scene-and-level-structure/ports-at-offline-projection_test.gd`
**Code Review**: Skipped (review_mode lean)
