# Story 011: 数据驱动重测与数值白名单 lint

> **Epic**: 猴子数据模型与图鉴
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-22

## Context

**GDD**: `design/gdd/monkey-data-model.md`
**Requirement**: `TR-monkey-data-003`, `TR-monkey-data-020`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Authoritative State Ownership and Immutable Snapshots
**Governing ADRs**: ADR-0002 (primary), ADR-0003
**ADR Decision Summary**: 数值单一来源：只读 `MonkeyKind` + F1–F8 + 常量表；`res://` 物理根是 `godot/`（`godot/data/monkeys/*.tres`）；下游不得在代码里写死数值或自行扩字段。
**ADR Version**: 2026-12-21

**Engine**: Godot 4.7.1 | **Risk**: LOW
**Engine Notes**: `FileAccess`/`ResourceLoader` 读 `.tres`；`res://` 根是 `godot/`；文本 lint 用 Node 工具，不进运行时。

**Control Manifest Rules (this layer)**:
- Required: 物理工程根是 `godot/`（`res://` 映射它）；接口冻结：下游不得自行扩字段、不得在代码写死数值
- Forbidden: Never 把仓库根当 Godot 根或移动 project.godot
- Guardrail: 运行时加载每关一次线性扫描 + parse + #1 几何，无搜索；60 Hz tick 不承担加载

---

## Acceptance Criteria

*From GDD `design/gdd/monkey-data-model.md`, scoped to this story:*

- [x] **GIVEN** 把 `fat.tres` 的 `C` 从 4.0 改为 5.0，**WHEN** 重跑一个**指定的夹具关**（关卡 id 与期望断点写在夹具里），**THEN** 断点从 `J_a` 移到 `J_b`，且代码零改动。不允许只断言“断点有变化”。
- [x] **GIVEN** 全局搜索 `src/`，**WHEN** 用「白名单 lint」扫描猴子数值，**THEN** 只允许命中 `res://data/monkeys/*.tres` 与常量表脚本（如 `res://scripts/model/monkey_constants.gd`）；白名单外出现 `0.67` / `0.6` / `0.25` / 各 `C` 值 → FAIL。不得用“搜 `1.0` 有没有命中”这种会满屏假阳性的判据。

---

## Implementation Notes

*Derived from ADR-0002 Implementation Guidelines:*

- D1：把 `fat.tres` 的 `capacity` 从 `4.0` 改 `5.0` → 重跑指定夹具关（关卡 id 与期望断点写在夹具里）→ 断点从 `J_a` 移到 `J_b`，代码零改动；不允许只断言「断点有变化」。
- D2：白名单 lint 扫 `res://`（GDD 写 `src/`，本工程 `godot/` 是 `res://` 根、无 `src/` 目录；以 ADR-0004 物理根为准）：只允许 `res://data/monkeys/*.tres` 与常量表脚本命中 `0.67`/`0.6`/`0.25`/各 C 值；白名单外 → FAIL；不得用「搜 `1.0`」。
- 下游只读 `MonkeyKind` 与常量表，不得在代码写死 `1.0`/`3.0`；数值参数不写死在场景脚本。
- 测试 `godot/tests/integration/monkey-data-model/data-driven-retest-whitelist-lint_test.gd`（或 `tools/` 下 lint 脚本 + CI 调用）；数据驱动重测走指定夹具断点断言。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 004: F1/F4/F11 求值实现
- Story 009: decoy/sick 关卡规则
- Story 010: 缺键边界

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- `godot/tests/integration/monkey-data-model/data-driven-retest-whitelist-lint_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present — `godot/tests/integration/monkey-data-model/data-driven-retest-whitelist-lint_test.gd` (4 `test_*` functions; `/dev-story` recorded 4/4 and full suite 126/126 passing)

---

## Dependencies

- Depends on: Story 001, Story 002, Story 004, Story 009
- Unlocks: None

---

## Completion Notes
**Completed**: 2026-12-22
**Criteria**: 2/2 AC blocks passing (4 test_* functions)
**Deviations**: 白名单常量表路径按实际 `res://scripts/core/monkey_constants.gd`（故事示例写 `scripts/model/`）；lint 用语义上下文判据避免 Color/几何/动画同值误报；新增 `monkey_numbers_lint.gd` + `tools/lint_monkey_numbers.gd` + CI 步 + 夹具 `fat-capacity-retest.json`
**Test Evidence**: Integration: test file at `godot/tests/integration/monkey-data-model/data-driven-retest-whitelist-lint_test.gd`
**Code Review**: Skipped (review_mode lean)
