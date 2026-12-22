# Story 014: 加载期三态 pending / loaded / rejected

> **Epic**: 场景与关卡结构
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-22

## Context

**GDD**: `design/gdd/scene-and-level-structure.md`
**Requirement**: `TR-scene-level-010`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0004: Level Content Pipeline, Strict Parsing and Offline Validation
**Governing ADRs**: ADR-0004 (primary), ADR-0007
**ADR Decision Summary**: 加载期三态：`pending`（解析开始）→ `loaded`（节点树构建完成、坐标已转换、断言表全过）或 `rejected`（至少一条 `LVL_*` 失败）；`loaded` 后不回退；`rejected` 仅人工修复后重载；不合法关卡拒绝加载、不静默截断。
**ADR Version**: 2026-12-21
**Traceability note**: TR-scene-level-010 为 partial（ADR-0004 管线 + ADR-0007 组合根）；按 GDD States and Transitions 实现。

**Engine**: Godot 4.7.1 | **Risk**: MEDIUM
**Engine Notes**: 纯 GDScript 状态枚举；无 post-cutoff API。

**Control Manifest Rules (this layer)**:
- Required: `loaded` 后不回退；`rejected` 只能重载；展示层只读状态
- Forbidden: Never 在 `rejected` 后静默截断/部分加载；Never 让 `loaded` 回退为 `pending`
- Guardrail: O(1) 状态转移

---

## Acceptance Criteria

*From GDD `design/gdd/scene-and-level-structure.md`, scoped to this story:*

- [x] **GIVEN** 关卡 JSON 解析开始，**THEN** `LevelView.load_state == PENDING`；解析成功且节点树构建完成、坐标转换、断言表全过 → `LOADED`。
- [x] **GIVEN** 至少一条 `LVL_*` 失败，**THEN** `load_state == REJECTED`，拒绝加载（不构建节点树、不静默截断）。
- [x] **GIVEN** 已 `LOADED` 的关卡，**THEN** 不回退（无状态回退路径）；`REJECTED` 只能人工修复后重载。
- [x] **GIVEN** 合法关卡 `LOADED`，**THEN** 呈现层按关卡数据绑定：`WaterSurfaceView.bind_water(level.water_y)`；若含 `moon_type`/`moon_pos`/`moon_radius` 则 `MoonView.bind_moon(...)`；缺月亮字段不报错（保持场景默认）。

---

## Implementation Notes

*Derived from ADR-0004 Implementation Guidelines:*

- 给 `LevelView` 加加载期三态：`enum LoadState { PENDING, LOADED, REJECTED }`；`pending`（解析开始）→ `loaded`（节点树构建完成、坐标已转换、断言表全过）或 `rejected`（至少一条 `LVL_*` 失败）；`loaded` 后不回退；`rejected` 仅人工修复后重载；不合法关卡拒绝加载、不静默截断。
- 实现：`begin_load()` → PENDING；`bind_level(level, layout)`：若 `LevelGeometry.validate_geometry(level)` 有 error → REJECTED（不构建节点树）；否则 → LOADED；`load_state` 只读；`loaded` 后任何 `bind_level`/`begin_load` 调用不得把状态改回 PENDING；`rejected` 后只有显式 `reload()`/新实例可重来。
- 测试 `godot/tests/integration/scene-and-level-structure/level-load-states_test.gd`：PENDING → LOADED（合法关卡）；PENDING → REJECTED（`validate_geometry` 有 error 的关卡）；loaded 后不回退；rejected 后只能重载。
- 接线（story-011 遗留）：LOADED 后调用 `WaterSurfaceView.bind_water(water_y)`，`level.has("moon_type")` 等字段齐全时 `MoonView.bind_moon(String(level["moon_type"]), level["moon_pos"], float(level["moon_radius"]))`；story-008 的 `bind_level({"water_y": …})` 兼容（字段缺失时跳过月亮）。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 008：场景骨架
- Story 003/004：校验器实现

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- `godot/tests/integration/scene-and-level-structure/level-load-states_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present and passing (9/9 target; full 307/307, 2026-12-22)

---

## Dependencies

- Depends on: Story 008, Story 003
- Unlocks: None

---

## Completion Notes
**Completed**: 2026-12-22
**Criteria**: 4/4 passing (COVERED by integration tests)
**Deviations**: State is driven only by begin_load/load_level/reload; bind_level stays the low-level presentation entry (never changes load_state) to keep existing tests and story-008 semantics. load_level validates via LevelGeometry.validate_geometry (severity==error → REJECTED without binding; warning-only LVL_CHAIN_BAND not rejected). bind_level now applies presentation wiring (WaterSurfaceView.bind_water always; MoonView.bind_moon only when moon_type/moon_pos/moon_radius all present; missing fields tolerated).
**Test Evidence**: Integration: test file at `godot/tests/integration/scene-and-level-structure/level-load-states_test.gd` (9 cases; full 307/307)
**Code Review**: Skipped (review_mode lean)