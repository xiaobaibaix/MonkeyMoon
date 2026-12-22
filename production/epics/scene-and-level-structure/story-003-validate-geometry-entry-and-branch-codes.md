# Story 003: validate_geometry 入口与段一枝条断言

> **Epic**: 场景与关卡结构
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: L
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-22

## Context

**GDD**: `design/gdd/scene-and-level-structure.md`
**Requirement**: `TR-scene-level-011`, `TR-scene-level-012`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0004: Level Content Pipeline, Strict Parsing and Offline Validation
**Governing ADRs**: ADR-0004 (primary), ADR-0003
**ADR Decision Summary**: `validate_geometry(level, viewport_grid = VIEWPORT_GRID) -> Array[ValidationIssue]` 是段一唯一入口：纯函数、返 issue 全集、不抛异常；`VIEWPORT_GRID=Vector2(10.8,19.2)` 固定基准，永不把实际可见高传入；只在 #6 D1/D2 通过后运行，不检查缺键、不定义/导出 `can_reach`；`ValidationIssue={code,level_id,field,message}`。
**ADR Version**: 2026-12-21
**Traceability note**: TR-011/012 covered by ADR-0003/0004。

**Engine**: Godot 4.7.1 | **Risk**: HIGH（解析/校验假设）
**Engine Notes**: 纯 GDScript 字典/数组运算，无 Node、无 post-cutoff API；不调用 `level_json.parse`。

**Control Manifest Rules (this layer)**:
- Required: `validate_geometry` 为段一唯一入口，返回 issue 全集；`code` 用 `LVL_*` 表；`viewport_grid` 默认 `VIEWPORT_GRID` 固定设计基准
- Forbidden: Never 在 `validate_geometry` 里查缺键（#6 D2 的 `LVL_MISSING`）或定义/导出 `can_reach`
- Guardrail: 运行时每关一次线性扫描 + 几何校验，无搜索；不跑 D5–D14/R1–R11

---

## Acceptance Criteria

*From GDD `design/gdd/scene-and-level-structure.md`, scoped to this story:*

- [x] **GIVEN** 已过 D1/D2 的关卡数据，**WHEN** 调 `validate_geometry(level, viewport_grid = VIEWPORT_GRID)`，**THEN** 返回 `Array[ValidationIssue]`（`{code, level_id, field, message}`）：纯函数、返回 issue 全集（不首错即返）、不抛异常；不检查缺键、不定义或导出 `can_reach`。
- [x] **GIVEN** 违反枝条规则的关卡，**WHEN** 校验，**THEN** 对应码 `LVL_BRANCH_COUNT`（`1 ≤ branches.size() ≤ 3`）、`LVL_BRANCH_X`（`|pos.x| ≤ 4.5`）、`LVL_BRANCH_Y`（`water_y+3.0 ≤ pos.y ≤ water_y+13.0`）、`LVL_BRANCH_UNDER_WATER`（合法要求 `pos.y > water_y`）、`LVL_BRANCH_LEN`（`0.5 ≤ length ≤ 3.0`）、`LVL_BRANCH_DUP`（`id` 唯一）、`LVL_ANCHOR_ENUM`（`anchor ∈ {hand, tail}`）全部为 error。
- [x] **GIVEN** 同时违反多条规则的关卡，**WHEN** 校验，**THEN** 返回全部适用 issue（不是首错即返）；每个 issue 的 `code`/`level_id`/`field`/`message` 均填充；`LVL_BRANCH_PILE` 永不产生。
- [x] **GIVEN** 边界值 `pos.x=±4.5`、`pos.y=water_y+3.0` 或 `water_y+13.0`、`length=0.5/3.0`、`branches.size()=1/3`，**WHEN** 校验，**THEN** 判为合法（闭区间）；`viewport_grid` 默认 `VIEWPORT_GRID = Vector2(10.8, 19.2)` 为固定设计基准（GDD 要求永不把 9:19.5/9:20 的实际可见高传入）。

---

## Implementation Notes

*Derived from ADR-0004 Implementation Guidelines:*

- 在 `godot/scripts/core/level_geometry.gd` 新增静态函数 `validate_geometry(level: Dictionary, viewport_grid: Vector2 = VIEWPORT_GRID) -> Array`（不新建第二份几何模块）：返回 `Array[ValidationIssue]`（用 Dictionary 形状 `{code, level_id, field, message}`，字段名与 GDD 一致；`code` 用 StringName `&"LVL_..."`）。**纯函数**：不抛异常、不改 `level`、返回全部 issue（不首错即返）。
- 段一枝条断言（7 个码，均为 error）：`LVL_BRANCH_COUNT`：`1 <= branches.size() <= 3`；`LVL_BRANCH_X`：`abs(branch.pos.x) <= 4.5`；`LVL_BRANCH_Y`：`water_y + 3.0 <= branch.pos.y <= water_y + 13.0`；`LVL_BRANCH_UNDER_WATER`：合法要求 `branch.pos.y > water_y`（`pos.y <= water_y` 为违规）；`LVL_BRANCH_LEN`：`0.5 <= length <= 3.0`；`LVL_BRANCH_DUP`：`branches[].id` 唯一；`LVL_ANCHOR_ENUM`：`anchor in ["hand", "tail"]`。
- `level` 是 `godot/scripts/core/level_json.gd` 解析后的 Dictionary（`water_y` 顶层 float；`branches` 是 Array[Dictionary]；`pos` 可能是 Vector2 或 `[x,y]` 数组 — 用 `LevelGeometry._as_vec2` 归一）。不查缺键（缺键由 #6 D2 报 `LVL_MISSING`）；未知字段忽略。
- 不要重定义 `LEVEL_BRANCH_COUNT`/`LEVEL_BRANCH_LEN` 等切片旧码（`level_json.gd` 里有旧切片码，保持不动；`validate_geometry` 一律用 GDD 的 `LVL_*`）。不要实现月亮断言（Story 004）与夹具（Story 005）。
- 测试 `godot/tests/unit/scene-and-level-structure/validate-geometry-entry-and-branch-codes_test.gd`：每个码一负例（断言 code 出现、`severity == "error"`、`level_id`/`field`/`message` 有值）与正例；多违规同返（例如同时超 X 与超 LEN 返回 ≥2 issue）；边界（`pos.x=±4.5`、`pos.y=water_y+3.0` 或 `+13.0`、`length=0.5/3.0`、`branches.size()=1/3`）合法、超界非法；空 branches → `LVL_BRANCH_COUNT`；`anchor` 非 hand/tail → `LVL_ANCHOR_ENUM`；`LVL_BRANCH_PILE` 永不出现。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 004：月亮断言（`LVL_MOON_*`）与 `LVL_CHAIN_BAND`
- Story 005：13 对校验夹具
- Story 015：够月判据归属（#9）

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `godot/tests/unit/scene-and-level-structure/validate-geometry-entry-and-branch-codes_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present — `godot/tests/unit/scene-and-level-structure/validate-geometry-entry-and-branch-codes_test.gd` (19 `test_*` functions; scene unit 91/91, full suite 233/233)

---

## Dependencies

- Depends on: Story 001, Story 002
- Unlocks: Story 004, Story 005, Story 014, Story 015

---

## Completion Notes
**Completed**: 2026-12-22
**Criteria**: 4/4 passing (all COVERED by unit tests)
**Deviations**: ValidationIssue carries an extra `severity: "error"` key (GDD assertion table has a severity column). `viewport_grid` accepted but unused (fixed VIEWPORT_GRID baseline).
**Test Evidence**: Logic: test file at `godot/tests/unit/scene-and-level-structure/validate-geometry-entry-and-branch-codes_test.gd`
**Code Review**: Skipped (review_mode lean)
