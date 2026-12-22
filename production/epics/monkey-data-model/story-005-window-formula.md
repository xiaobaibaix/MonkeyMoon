# Story 005: F5 临界窗口

> **Epic**: 猴子数据模型与图鉴
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-22
> **Last Updated**: — (set by /dev-story when implementation begins)

## Context

**GDD**: `design/gdd/monkey-data-model.md`
**Requirement**: `TR-monkey-data-013`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Coordinate, Port and Geometry Authority
**ADR Decision Summary**: 数值舍入/比较沿用 `foundation/units.gd` 的 `round1`/`tenths` 与十分位整数纪律（ADR-0003）；窗口计时归 `#5`，本 story 只提供 T 公式契约。
**ADR Version**: 2026-12-21
**Traceability note**: TR-monkey-data-013 为 gap（无专门 ADR）；窗口公式与仅超载求值按 GDD F5 实现，舍入沿用 ADR-0003。

**Engine**: Godot 4.7.1 | **Risk**: LOW
**Engine Notes**: 纯算术 `round1`/`clampf`，无场景 API（ADR-0003 的 LOW 风险部分）。

**Control Manifest Rules (this layer)**:
- Required: `chain_version` 只归 #5；`#3` 缓存键是 `(chain_version, wind_active)`，缓存归 #3
- Forbidden: Never 让非 owner 模块给 owner 字段赋值
- Guardrail: `#3 evaluate_all` ≤50 µs / `preview_ratio` ≤5 µs

---

## Acceptance Criteria

*From GDD `design/gdd/monkey-data-model.md`, scoped to this story:*

- [x] **GIVEN** `L_eff = 3.6`、`C_eff = 3.0`，**WHEN** 用 F5 计算，**THEN** `T = 3.1 s`；**GIVEN** 比值 ≥ 2.15，**THEN** `T` 夹到 1.2 s。

---

## Implementation Notes

*Derived from ADR-0003 Implementation Guidelines:*

- F5：`T = round1(clamp(3.5 − 2.0 × (L_eff/C_eff − 1), 1.2, 3.5))` 秒；**仅超载时**求值，未超载不进窗口；比值 `1.0→3.5`、`1.2→3.1`、`≥2.15→1.2`；`T` 是窗口不是断裂延迟；表现层提前 0.3–0.5 s 的演出不进公式。
- 已有 `godot/scripts/foundation/units.gd` 的 `window_of(l_tenths, c_tenths)` 实现该式（用取整后的 l_tenths/c_tenths 比值，clamp 1.2..3.5，round1）；本 story 只补 golden 与「仅超载求值」的调用约束（#3/#5 侧）。
- 常量：窗口上界 `3.5`、下界 `1.2`、斜率系数 `2.0` 入常量表（`WINDOW_BASE`/`WINDOW_MIN`/`WINDOW_SLOPE`，名字以 GDD 常量表为准）；惊恐 0.8 s 见 Story 007。
- 测试 `godot/tests/unit/monkey-data-model/window-formula_test.gd`：`L_eff=3.6`、`C_eff=3.0` → `T=3.1`；比值 `≥2.15` → `T=1.2`；`L_eff==C_eff` → 不进窗口。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 004: F1/F4/F11 求值
- Story 006: F6 托举分担
- Story 007: 档位/惊恐 0.8 s

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `godot/tests/unit/monkey-data-model/window-formula_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present — `godot/tests/unit/monkey-data-model/window-formula_test.gd` (8 `test_*` functions; `/dev-story` recorded 8/8 and full suite 70/70 passing)

---

## Dependencies

- Depends on: Story 004
- Unlocks: None

---

## Completion Notes
**Completed**: 2026-12-22
**Criteria**: 1/1 passing (all COVERED by tests; 8 test_* total)
**Deviations**: None (窗口字面量单一来源放 foundation Units，MonkeyConstants 同名转发；evaluate_all 新增 `window_s` 字段；Units.window_of 签名行为不变)
**Test Evidence**: test file at `godot/tests/unit/monkey-data-model/window-formula_test.gd` (8 `test_*` functions; `/dev-story` recorded 8/8 and full suite 70/70 passing)`
**Code Review**: Skipped (review_mode lean; `/code-review` not run for this story)
