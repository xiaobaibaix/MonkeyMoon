# Story 015: 够月判据归属：唯一引用 #9，不导出 can_reach

> **Epic**: 场景与关卡结构
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-22

## Context

**GDD**: `design/gdd/scene-and-level-structure.md`
**Requirement**: `TR-scene-level-011`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0004: Level Content Pipeline, Strict Parsing and Offline Validation
**Governing ADRs**: ADR-0004 (primary), ADR-0003
**ADR Decision Summary**: 够月唯一判据引用 #9 F1/R1（末端锚点沿外法线伸 `REACH_HALF_BODY=0.5` 格后进 `moon_radius+REACH_EPS=0.02` 的圆）；`#1` 不定义或导出 `can_reach`；`#6` 的验证也直接调用 #9，不消费旧近似式。
**ADR Version**: 2026-12-21
**Traceability note**: TR-scene-level-011 covered by ADR-0003/0004（AC9 的归属检查）。

**Engine**: Godot 4.7.1 | **Risk**: LOW
**Engine Notes**: 纯 GDScript；无 post-cutoff API。

**Control Manifest Rules (this layer)**:
- Required: 够月判据唯一归属 #9（`moon_reach.gd`）；#1 不导出 `can_reach`；#6 的验证直接调 #9
- Forbidden: Never 在 `level_geometry.gd` 定义 `can_reach`；Never 在 `level_validator` 复制 `REACH_HALF_BODY`/`REACH_EPS`
- Guardrail: 纯函数；无搜索

---

## Acceptance Criteria

*From GDD `design/gdd/scene-and-level-structure.md`, scoped to this story:*

- [x] **GIVEN** `LevelGeometry` 的方法表，**WHEN** 检查，**THEN** 它不定义、不导出 `can_reach`（`has_method`/源码扫描均无）。
- [x] **GIVEN** #6 的够月校验，**WHEN** 调用，**THEN** 直接调用 #9 `MoonReach`（`find_candidate` 或 `can_reach_any`），不消费旧近似式；`REACH_HALF_BODY=0.5`、`REACH_EPS=0.02` 只在 `godot/scripts/core/moon_reach.gd` 定义。
- [x] **GIVEN** 一个够月夹具，**WHEN** 调 `MoonReach`，**THEN** 末端锚点沿外法线伸 0.5 格后进 `moon_radius + 0.02` 的圆判为可达（F1/R1 判据）。

---

## Implementation Notes

*Derived from ADR-0004 Implementation Guidelines:*

- AC9：够月唯一判据引用 #9 F1/R1（`moon_reach.gd` 的 `REACH_HALF_BODY=0.5`、`REACH_EPS=0.02`，末端锚点沿外法线伸 0.5 格后进 `moon_radius+0.02` 的圆）；`#1` 不定义或导出 `can_reach`；`#6` 的验证也直接调用 `#9`，不消费旧近似式。
- 当前状态：`LevelGeometry` 无 `can_reach` ✓；`level_validator._can_reach_any()` 调 `MoonReach.find_candidate(...)` ✓（但注释说 "swap to MoonReach.can_reach_any once #9 exposes it"）；`MoonReach` 只有 `find_candidate`，没有 `can_reach_any`。
- 本 story 的工作：验证/固化所有权 —— 把 `level_validator` 的注释与调用对齐（确保直接用 #9 的 `MoonReach.find_candidate`，或补 `MoonReach.can_reach_any` 并让 validator 用它）；加测试断言 `LevelGeometry` 无 `can_reach` 符号（`get_method_list` / 源码扫描）；`REACH_HALF_BODY`/`REACH_EPS` 只在 `moon_reach.gd` 定义，`level_validator` 不复制。
- 测试 `godot/tests/unit/scene-and-level-structure/moon-reach-ownership_test.gd`。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 003：段一枝条断言
- Story 004：月亮断言

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `godot/tests/unit/scene-and-level-structure/moon-reach-ownership_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present — `godot/tests/unit/scene-and-level-structure/moon-reach-ownership_test.gd` (11 `test_*` functions; gdUnit4 unit suite passing, full suite 151/151)

---

## Dependencies

- Depends on: None
- Unlocks: None

---

## Completion Notes
**Completed**: 2026-12-22
**Criteria**: 3/3 passing (all COVERED by unit tests)
**Deviations**: None
**Test Evidence**: Logic: test file at `godot/tests/unit/scene-and-level-structure/moon-reach-ownership_test.gd`
**Code Review**: Skipped (review_mode lean)
