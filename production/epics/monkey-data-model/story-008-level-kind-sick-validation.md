# Story 008: 关卡 kind 与 sick 白名单校验（D10/D11）

> **Epic**: 猴子数据模型与图鉴
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-22

## Context

**GDD**: `design/gdd/monkey-data-model.md`
**Requirement**: `TR-monkey-data-004`, `TR-monkey-data-019`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0004: Level Content Pipeline, Strict Parsing and Offline Validation
**Governing ADRs**: ADR-0004 (primary), ADR-0003
**ADR Decision Summary**: D10/D11 是加载期 `parse()` 的解析错误（不是搜索）：kind 经 `kind_db` 解析为 `MonkeyKind`，未知 → D10；sick 只在 normal → D11；失败返回完整 issues 的 `ParseResult`，无半成品。
**ADR Version**: 2026-12-21

**Engine**: Godot 4.7.1 | **Risk**: HIGH
**Engine Notes**: 4.7.1 的 `JSON` 行为已探针（ADR-0008）；D1 严格 gate 不用引擎 JSON 作准入；D10/D11 是 parse() 解析错误（ADR-0004 HIGH）。

**Control Manifest Rules (this layer)**:
- Required: 解析顺序 D1→D2→#1→D3–D4，失败立即停在该段；术语对齐：parse() 将 kind 经 kind_db 解析为 MonkeyKind（未知 → D10；sick 只在 normal → D11）
- Forbidden: Never 在运行时 ContentGateway.load_level 里跑 D5–D14 或 R1–R11
- Guardrail: 运行时加载每关一次线性扫描 + parse + #1 几何，无搜索；60 Hz tick 不承担加载

---

## Acceptance Criteria

*From GDD `design/gdd/monkey-data-model.md`, scoped to this story:*

- [x] **GIVEN** 关卡数据里出现 `sick: true` 且 `kind != normal`，**WHEN** 跑关卡校验，**THEN** FAIL 并给出 `level.index`、`piece.id` 与原因「首版只允许 normal 病态」。
- [x] **GIVEN** 一个未知 `kind` 字符串，**WHEN** 关卡被加载，**THEN** 校验 FAIL 并指出该 `piece.id`；加载被中止，不使用默认值。
- [x] **GIVEN** `kind: normal` 的件同时带 `sick: true` 与 `decoy: true`（或只带 `sick: true`），**WHEN** 解析该关卡，**THEN** 校验通过——`sick ∧ decoy` 合法，不被 D11 拒绝（GDD Q6 / TR-monkey-data-004）。

---

## Implementation Notes

*Derived from ADR-0004 Implementation Guidelines:*

- D10/D11 是加载期解析错误（ADR-0004）：`level_json.parse(bytes, kind_db)` 把 kind 经 `kind_db: Dictionary[StringName, MonkeyKind]` 解析为 `MonkeyKind`；未知 kind → D10 FAIL 指出 `piece.id`，加载中止、不用默认值；`sick:true` 且 `kind != normal` → D11 FAIL，报 `level.index`、`piece.id` 与原因「首版只允许 normal 病态」。
- 接口名以 GDD 为准：`parse(bytes: PackedByteArray, kind_db: Dictionary[StringName, MonkeyKind]) -> ParseResult`；Issue `{code, level_id, field, message}`（architecture 6.2）；失败返回带完整 issues 的 `ParseResult`，无半成品、不抛异常。
- 切片 `level_json.gd` 现用 `LEVEL_FIELD` 报未知 kind（150–151）和非 normal sick（163–164），入参是 `String`；迁移到 `bytes` + `kind_db`，错误码按 ADR 的 D10/D11 统一。
- 运行时只跑 D1–D4 + D10/D11，不跑 D5–D14 / R1–R11（manifest Forbidden）。
- `sick ∧ decoy` 合法（GDD Q6）——不得把 sick+decoy 判错。
- 测试 `godot/tests/integration/monkey-data-model/level-kind-sick-validation_test.gd`：R4（sick+非 normal → FAIL 含 level.index、piece.id、原因）、R5（未知 kind → FAIL 指出 piece.id，加载中止，无默认值）。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 001: `MonkeyKind` 资源
- Story 009: decoy/sick 计数与可达性规则
- Story 010: 缺键边界

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- `godot/tests/integration/monkey-data-model/level-kind-sick-validation_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present — `godot/tests/integration/monkey-data-model/level-kind-sick-validation_test.gd` (8 `test_*` functions; `/dev-story` recorded gdUnit4 8/8 and full suite 45/45 passing)

---

## Dependencies

- Depends on: Story 001
- Unlocks: Story 009, Story 010

---

## Completion Notes
**Completed**: 2026-12-22
**Criteria**: 3/3 passing (all COVERED by integration tests; 8 test_* total)
**Deviations**: None (parse 签名迁到 bytes+kind_db；load_file 保留包装；D1–D4 与旧错误码未改，属后续 story)
**Test Evidence**: Integration: test file at `godot/tests/integration/monkey-data-model/level-kind-sick-validation_test.gd`
**Code Review**: Skipped (review_mode lean; `/code-review` not run for this story)
