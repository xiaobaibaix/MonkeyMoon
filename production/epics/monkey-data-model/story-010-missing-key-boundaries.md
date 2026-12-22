# Story 010: 缺键边界：D2 与 .tres CI lint

> **Epic**: 猴子数据模型与图鉴
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: S
> **Manifest Version**: 2026-12-22
> **Last Updated**: — (set by /dev-story when implementation begins)

## Context

**GDD**: `design/gdd/monkey-data-model.md`
**Requirement**: `TR-monkey-data-018`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0004: Level Content Pipeline, Strict Parsing and Offline Validation
**ADR Decision Summary**: D1 是自写严格 RFC 8259 gate；D2 在原始字典上先必填后缺省（`LVL_MISSING`）；`@export` 默认值无法区分缺键与显式默认，所以 `.tres` 缺键由 CI 文本 lint 判。
**ADR Version**: 2026-12-21

**Engine**: Godot 4.7.1 | **Risk**: HIGH
**Engine Notes**: 4.7.1 `JSON` 探针已证明宽松（尾逗号/重复键等）→ 不能当 D1 准入门；`FileAccess`/`PackedByteArray` 读字节（ADR-0004 HIGH）。

**Control Manifest Rules (this layer)**:
- Required: D2 读原始字典，先必填后缺省（必填 id/act/index/title/branches/pool/moon_type/moon_pos/moon_radius/water_y/par/optimal；branch 必填 id/pos/angle/length/grip/anchor）
- Forbidden: Never 用 Godot JSON.parse_string / JSON.parse() 当 D1 准入门；Never 用 JSON.stringify 当 R11 canonical
- Guardrail: 运行时加载每关一次线性扫描 + parse + #1 几何，无搜索；60 Hz tick 不承担加载

---

## Acceptance Criteria

*From GDD `design/gdd/monkey-data-model.md`, scoped to this story:*

- [x] **GIVEN** 一份缺 `branches[].grip` 键的关卡 JSON，**WHEN** 跑校验，**THEN** 报 `missing field` 并停在该关，不回退默认值。
- [x] **GIVEN** 一份缺 `shear_factor` 键的 `MonkeyKind.tres`，**WHEN** 跑 CI lint，**THEN** FAIL 并指出文件与键（运行期不做此校验；`@export` 默认值不可用作判据）。

---

## Implementation Notes

*Derived from ADR-0004 Implementation Guidelines:*

- 关卡 JSON 缺键在源 JSON 上由 #6 D2 判：必填逐键 `LVL_MISSING`（消息形如 `missing field branches[i].grip`），停在该关、不加载、不回退默认值；缺省只按 #1 E10（`teaches=[]`、`wind=0.0`、`env={}`、`tutorial=null`）；关卡 JSON 不携带 `w`/`C`/`L`/`shear_factor`。
- `MonkeyKind.tres` 缺键由 **CI 文本 lint** 逐键校验 `res://data/monkeys/*.tres`（FAIL 并报文件+键）；运行期不判空（`@export` 默认值无法区分缺键与显式默认）。
- D2 读原始字典，先必填后缺省（ADR-0004）；D1 严格 RFC 8259 gate 先行；`FileAccess` 读字节 → `PackedByteArray`。
- 测试 `godot/tests/integration/monkey-data-model/missing-key-boundaries_test.gd`：R10（缺 `branches[].grip` 的关卡 JSON → `missing field` 且停在该关）、R11（缺 `shear_factor` 的 `.tres` → CI lint FAIL 并指出文件与键）。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 008: D10/D11 解析期 kind/sick 校验
- Story 009: decoy/sick 计数与可达性规则

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- `godot/tests/integration/monkey-data-model/missing-key-boundaries_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present — `godot/tests/integration/monkey-data-model/missing-key-boundaries_test.gd` (14 `test_*` functions; `/dev-story` recorded 14/14 and full suite 84/84 passing) + `godot/tools/lint_monkey_tres.gd` CI lint

---

## Dependencies

- Depends on: Story 001
- Unlocks: Story 011

---

## Completion Notes
**Completed**: 2026-12-22
**Criteria**: 2/2 passing (all COVERED by integration tests; 14 test_* total)
**Deviations**: None (pool[].kind 缺键改报 LVL_MISSING；新增 monkey_tres_lint.gd + lint_monkey_tres.gd + CI step；CI 未在 GitHub 上实跑)
**Test Evidence**: Integration: test file at `godot/tests/integration/monkey-data-model/missing-key-boundaries_test.gd`
**Code Review**: Skipped (review_mode lean; `/code-review` not run for this story)
