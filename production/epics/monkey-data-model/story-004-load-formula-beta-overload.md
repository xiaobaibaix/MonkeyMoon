# Story 004: F1 有效负载、β_eff 与超载判定

> **Epic**: 猴子数据模型与图鉴
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-22

## Context

**GDD**: `design/gdd/monkey-data-model.md`
**Requirement**: `TR-monkey-data-010`, `TR-monkey-data-011`, `TR-monkey-data-012`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Coordinate, Port and Geometry Authority
**Governing ADRs**: ADR-0003 (primary), ADR-0002
**ADR Decision Summary**: 所有数值比较用取整后的十分位整数（`l_tenths > c_tenths`，相等不超载）；`#3` 的 `evaluate_all` 是求值唯一实现并持有 `(chain_version, wind_active)` 缓存，`#3` 不回写 `#5`。
**ADR Version**: 2026-12-21

**Engine**: Godot 4.7.1 | **Risk**: LOW
**Engine Notes**: 纯算术求值，无 `Node`/物理/时钟 API（architecture 模块表）；缓存键 `(chain_version, wind_active)`。

**Control Manifest Rules (this layer)**:
- Required: `chain_version` 只归 #5；`#3` 缓存键是 `(chain_version, wind_active)`，缓存归 #3；`evaluate_all` 不回写 #5
- Forbidden: Never 让非 owner 模块给 owner 字段赋值（#3 不得写 #5 的字段）
- Guardrail: `#3 evaluate_all` ≤50 µs / `preview_ratio` ≤5 µs

---

## Acceptance Criteria

*From GDD `design/gdd/monkey-data-model.md`, scoped to this story:*

- [x] **GIVEN** 某关节下方**链式**挂 3 只普通猴（每层 1 个下家，合法）、水平偏移 0，**WHEN** 用 F1 计算，**THEN** `L_eff = 3.0`，F4 判定为不超载（相等不超载）。
- [x] **GIVEN** 普通猴挂两只幼崽在 `x = ±1.0`，**WHEN** 用 F1 计算，**THEN** `Δx = 0`、`L_eff = 0.8`；**GIVEN** 两只幼崽在 `x = 1.0 / 2.0`，**THEN** `Δx = 1.5`、`L_eff = 1.2`（整段质心，不是按子关节各算一次）。
- [x] **GIVEN** 风关 + 链中含 spring 作为下家（child），**WHEN** 用 F1 的 β 组合，**THEN** `β_eff = 0.225`（系数不取整）。

---

## Implementation Notes

*Derived from ADR-0003 Implementation Guidelines:*

- 求值唯一实现是 #3 `godot/scripts/core/load_solver.gd`（`LoadEvaluator.evaluate_all`）；本 story 把切片 dict 版迁到 `MonkeyKind` + 常量表，并补全/验证 F1/F4/F11 的黄金测试；不得另写第二份公式。
- F1：`L_eff(joint) = round1(Σ_below w_eff + β_eff × |Δx|)`；`Δx = |CoM_x − x(joint)|`；`CoM_x = Σ(x_i·w_eff_i)/Σw_eff_i`；`x_i = ChainNode.position.x`（猴体中心，数据格 +x 右）；`x(joint) = joint.parent_anchor.x`；`L` 不参与 `Δx`；分叉按下方整段算一次（不是按子关节各算一次）；无下家无关节无 `L_eff`；`Δx ≤ 10` 格暂定上限。
- β_eff（F1/F11）：`0.25 × (wind ? 1.5 : 1.0) × child.kind.shear_factor`；风只乘一次不叠加；shear 只取该关节下方那只（child），不递归继承；系数不取整（`β_eff` 可为 0.15/0.225/0.25/0.375）。
- 超载 F4：`overloaded = (L_eff > C_eff)` 严格大于；实现用十分位整数比较 `l_tenths > c_tenths`，禁止 float 比较；`L_eff == C_eff` 不超载、不进窗口；`c_tenths` 无穷 = `0x7fffffff`（architecture 6.2）；`ratio` 只调试用。
- 常量 `BETA=0.25`、`WIND_MULT=1.5` 来自常量表（Story 002）；缓存键 `(chain_version, wind_active)`；`evaluate_all` 不回写 #5（ADR-0002）。
- 测试 `godot/tests/unit/monkey-data-model/load-formula-beta-overload_test.gd`：F1a（链式 3 普通猴，`Δx=0` → `L_eff=3.0`，不超载）、F1b（两幼崽 `±1.0` → `Δx=0`、`L_eff=0.8`；`1.0/2.0` → `Δx=1.5`、`L_eff=1.2`）、F11（风关 + spring child → `β_eff=0.225`）。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 005: F5 临界窗口公式
- Story 006: F6 托举分担
- Story 007: 负载档位与位置态

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `godot/tests/unit/monkey-data-model/load-formula-beta-overload_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present — `godot/tests/unit/monkey-data-model/load-formula-beta-overload_test.gd` (13 `test_*` functions; `/dev-story` recorded gdUnit4 13/13 and full suite 45/45 passing)

---

## Dependencies

- Depends on: Story 001, Story 002
- Unlocks: Story 005, Story 006

---

## Completion Notes
**Completed**: 2026-12-22
**Criteria**: 3/3 passing (all COVERED by unit tests; 13 test_* total)
**Deviations**: None (C_eff 沿用切片 child.capacity 口径；grip 上限与 LIFT 属后续 story)
**Test Evidence**: Logic: test file at `godot/tests/unit/monkey-data-model/load-formula-beta-overload_test.gd`
**Code Review**: Skipped (review_mode lean; `/code-review` not run for this story)
