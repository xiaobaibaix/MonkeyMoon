# Story 005: 13 对校验夹具

> **Epic**: 场景与关卡结构
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-22

## Context

**GDD**: `design/gdd/scene-and-level-structure.md`
**Requirement**: `TR-scene-level-012`, `TR-scene-level-013`, `TR-scene-level-015`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0004: Level Content Pipeline, Strict Parsing and Offline Validation
**Governing ADRs**: ADR-0004 (primary), ADR-0003
**ADR Decision Summary**: 断言表 13 码各一正一负夹具（`fixture: true`）；夹具是完整关卡 JSON；`LVL_MISSING` 属 #6 D2（`level_json.parse`），`LVL_CHAIN_BAND` 是 warning；已撤回的 `LVL_BRANCH_PILE` 永不产码。
**ADR Version**: 2026-12-21
**Traceability note**: TR-012/013/015 由 ADR-0003/0004 覆盖。

**Engine**: Godot 4.7.1 | **Risk**: HIGH（夹具走 D1 strict gate）
**Engine Notes**: 夹具 JSON 必须过 D1（RFC 8259 严格门、`schema_version:1`）；`fixture: true`。

**Control Manifest Rules (this layer)**:
- Required: `godot/data/levels/fixtures/` 下每码一正一负；负例只触发对应码
- Forbidden: Never 为夹具改 `validate_geometry` 语义；Never 在正式关卡目录放 `fixture:true`
- Guardrail: 13 对夹具 = 26 个小 JSON；测试逐对断言

---

## Acceptance Criteria

*From GDD `design/gdd/scene-and-level-structure.md`, scoped to this story:*

- [x] **GIVEN** 断言表 13 个码，**WHEN** 跑夹具，**THEN** `godot/data/levels/fixtures/` 下每个码各有一正一负夹具（`fixture: true`），负例触发对应码、正例通过（无该 issue）。
- [x] **GIVEN** 已撤回的 `LVL_BRANCH_PILE`，**WHEN** 合法极端枝（`pos.y = water_y+3.0`、`length=3.0`、`angle=−90°`）跑校验，**THEN** 不产生该码。
- [x] **GIVEN** `ΣL` 超带高的负例夹具，**WHEN** 校验，**THEN** 产生 `LVL_CHAIN_BAND` warning 且不阻断加载。

---

## Implementation Notes

*Derived from ADR-0004 Implementation Guidelines:*

- 新建 `godot/data/levels/fixtures/`，13 个码各一对正/负夹具（共 26 个 JSON；命名如 `branch_count_ok.json` / `branch_count_fail.json`）。每个夹具是完整关卡 JSON（含 `schema_version: 1`、必填字段齐全、`fixture: true`；可按 #6 GDD 加 `solution`/`assert` 字段）。
- 13 个码：`LVL_BRANCH_COUNT`、`LVL_BRANCH_X`、`LVL_BRANCH_Y`、`LVL_BRANCH_DUP`、`LVL_BRANCH_UNDER_WATER`、`LVL_BRANCH_LEN`、`LVL_ANCHOR_ENUM`、`LVL_MOON_RADIUS`、`LVL_MOON_SIDE`、`LVL_MOON_X`、`LVL_MOON_UI`、`LVL_CHAIN_BAND`（warning）、`LVL_MISSING`（#6 D2 产生：用 `LevelJson.parse()` 的缺键负例）。
- 测试 `godot/tests/integration/scene-and-level-structure/validation-fixtures_test.gd`：读每个夹具 JSON，正例 `LevelGeometry.validate_geometry(level)` 无该 code；负例出现该 code（`LVL_CHAIN_BAND` 为 warning）；`LVL_MISSING` 负例用 `LevelJson.parse` 走 D2 产生。另断言 `LVL_BRANCH_PILE` 永不出现（合法极端枝：`pos.y=water_y+3.0`、`length=3.0`、`angle=−90°`）。
- 夹具数据要过 D1 strict JSON；不要为了夹具改 `validate_geometry` 语义。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 003/004：校验器实现
- Story 006/007：端口几何

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- `godot/tests/integration/scene-and-level-structure/validation-fixtures_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present and passing (286/286 full suite, 2026-12-22)

---

## Dependencies

- Depends on: Story 003, Story 004
- Unlocks: None

---

## Completion Notes
**Completed**: 2026-12-22
**Criteria**: 3/3 passing (COVERED by integration tests)
**Deviations**: Geometry negative fixtures are validated directly via LevelGeometry.validate_geometry on the raw parsed dict (existing LevelJson.parse still carries legacy thin-slice geometry gates and would reject 11 of them early — recorded as known slice state, parse unchanged). LVL_BRANCH_UNDER_WATER negative also triggers LVL_BRANCH_Y because the GDD conditions overlap (y<=water_y implies y<water_y+3.0); all other 11 geometry negatives emit only their own code. D2 LVL_MISSING issues carry no severity key.
**Test Evidence**: Integration: test file at `godot/tests/integration/scene-and-level-structure/validation-fixtures_test.gd` (11 cases; 26 fixtures; full 286/286)
**Code Review**: Skipped (review_mode lean)
