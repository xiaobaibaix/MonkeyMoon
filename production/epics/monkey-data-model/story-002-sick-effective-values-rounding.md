# Story 002: 病态有效值与取整纪律

> **Epic**: 猴子数据模型与图鉴
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-22

## Context

**GDD**: `design/gdd/monkey-data-model.md`
**Requirement**: `TR-monkey-data-004`, `TR-monkey-data-006`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Coordinate, Port and Geometry Authority
**Governing ADRs**: ADR-0003 (primary), ADR-0002
**ADR Decision Summary**: 数值舍入与阈值比较只有一个实现（`foundation/units.gd` 的 `round1`/`tenths`，F8 公式）；所有判档/超载用取整后的十分位整数比较；派生值不写回资源（ADR-0002）。
**ADR Version**: 2026-12-21

**Engine**: Godot 4.7.1 | **Risk**: LOW
**Engine Notes**: 纯数值/`floori`，无场景 API；浮点舍入用 F8 的 `1e-6` epsilon（ADR-0003）；Canvas 实机探针不涉及本 story。

**Control Manifest Rules (this layer)**:
- Required: 每个状态字段只有一个写者（`@export` 配置不属于状态）；派生值现算不写回
- Forbidden: Never 让非 owner 模块给 owner 字段赋值
- Guardrail: `#3 evaluate_all` ≤50 µs / `preview_ratio` ≤5 µs（ownership 层不得超此目标）

---

## Acceptance Criteria

*From GDD `design/gdd/monkey-data-model.md`, scoped to this story:*

- [x] **GIVEN** `normal + sick`，**WHEN** 用 F2/F3 计算，**THEN** `C_eff = 2.0`、`w_eff = 0.6`、`L = 2.0`（`3.0 × 0.67 = 2.01 → 2.0`，F8 取整生效）。
- [x] **GIVEN** 任意一对输入，**WHEN** 派生值末位为 5（如 2.25），**THEN** 结果为 `2.3`；**GIVEN** `1.15`，**THEN** 结果为 `1.2`（浮点陷阱，F8）。
- [x] **GIVEN** 某关节下方累计 3 份病幼崽重量（纯函数测试，不校验挂载合法性——首版 sick 只允许 normal），**WHEN** 用 F1/F3 计算，**THEN** `Σ w_eff = 0.72`、`L_eff = 0.7`（不是逐项取整后的 0.6——`w_eff` 不取整）。

---

## Implementation Notes

*Derived from ADR-0003 Implementation Guidelines:*

- F8 舍入纪律已在 `godot/scripts/foundation/units.gd`：`ROUND_EPS := 1e-6`、`round1(x)=floori(x*10+0.5+1e-6)/10`、`tenths(x)=floori(x*10+0.5+1e-6)`（x ≥ 0，非银行家舍入）。这是唯一实现（architecture 模块表 `Units`），本 story 不新增第二份；只补 golden 用例。
- sick 有效值（F2/F3）：`C_eff = round1(C × (sick ? 0.67 : 1.0))`（算完立即 `round1`）；`w_eff = w × (sick ? 0.6 : 1.0)` **不取整**；`L` 不变。`sick` 是布尔修饰，不是新 kind；数据层不禁非 normal 的 sick（关卡校验 D11 拒，见 Story 008）。
- 系数 `0.67` / `0.6` / `0.25` 属 #2 常量表（`SICK_C`、`SICK_W`、`BETA`）；放 `godot/scripts/core/monkey_constants.gd`（或等价常量表脚本，白名单见 Story 011）；不得散落字面量。
- `L_eff` 只取整一次：用未取整的 `Σ w_eff` 与 `β_eff·|Δx|` 求和后再 `round1`，不得逐项取整（N4：三份病幼崽 `Σw_eff=0.72` → `round1` → `0.7`，不是 `0.6`）。
- 纯 helper（放 `MonkeyKind` 或常量表/`Units`，不得复制 `round1`）：`effective_capacity(kind, sick) -> float`、`effective_weight(kind, sick) -> float`。
- 测试 `godot/tests/unit/monkey-data-model/sick-effective-values-rounding_test.gd`：N2（normal+sick → `C_eff=2.0`、`w_eff=0.6`、`L=2.0`）、N3（`2.25→2.3`、`1.15→1.2`）、N4（3 份病幼崽 `Σw_eff=0.72` → `L_eff=0.7`；只取整一次）。`sick ∧ decoy` 合法（GDD Q6）。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 001: `MonkeyKind` 资源与 `.tres`
- Story 004: F1 求和与超载判定
- Story 008: 关卡 D11（非 normal sick 的校验拒绝）

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `godot/tests/unit/monkey-data-model/sick-effective-values-rounding_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present — `godot/tests/unit/monkey-data-model/sick-effective-values-rounding_test.gd` (11 `test_*` functions; `/dev-story` recorded gdUnit4 24/24 passing)

---

## Dependencies

- Depends on: Story 001
- Unlocks: Story 004, Story 006

---

## Completion Notes
**Completed**: 2026-12-22
**Criteria**: 3/3 passing (all COVERED by unit tests)
**Deviations**: None
**Test Evidence**: Logic: test file at `godot/tests/unit/monkey-data-model/sick-effective-values-rounding_test.gd`
**Code Review**: Skipped (review_mode lean; `/code-review` not run for this story)
