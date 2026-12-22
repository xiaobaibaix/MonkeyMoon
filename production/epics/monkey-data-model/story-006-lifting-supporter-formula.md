# Story 006: F6 托举分担

> **Epic**: 猴子数据模型与图鉴
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: — (set by /dev-story when implementation begins)

## Context

**GDD**: `design/gdd/monkey-data-model.md`
**Requirement**: `TR-monkey-data-008`, `TR-monkey-data-014`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Coordinate, Port and Geometry Authority
**Governing ADRs**: ADR-0003 (primary), ADR-0002
**ADR Decision Summary**: 托举是运行期关系 `Joint.supporter`；`#5` 只记 supporter 结构与 `chain_version`，`#3` 的 `evaluate_all` 是 F6 求值的唯一 owner，`#3` 不得读写 `window_left`/`Joint.state`。
**ADR Version**: 2026-12-21
**Traceability note**: TR-monkey-data-014 为 gap（无专门 ADR）；F6 托举公式按 GDD 实现，舍入沿用 ADR-0003。

**Engine**: Godot 4.7.1 | **Risk**: LOW
**Engine Notes**: 纯算术 + `Joint.supporter` 结构字段，无新引擎 API；`supporter` 是运行期关系不是场景节点引用。

**Control Manifest Rules (this layer)**:
- Required: `chain_version` 只归 #5（成功 commit 含换端口、托举时递增）；`evaluate_all` 不回写 #5
- Forbidden: Never 让非 owner 模块给 owner 字段赋值
- Guardrail: `#3 evaluate_all` ≤50 µs / `preview_ratio` ≤5 µs

---

## Acceptance Criteria

*From GDD `design/gdd/monkey-data-model.md`, scoped to this story:*

- [x] **GIVEN** 一段 `L_base=3.6` 的关节 T 有 `supporter`、`C_eff(T)=2.0`，**WHEN** 用 F6，**THEN** `L_eff(T)=1.8` 且判 ≤2.0；**GIVEN** S 的 `L_base=2.8`，**THEN** `L_in(S)=4.6`；**GIVEN** `C_eff(S)=4.0`，**THEN** S 超载进窗口；**GIVEN** 第三只猴托举 S，**THEN** `L_eff(S)=2.3` 且 T 仍为 1.8；**GIVEN** 同一关节请求第二个 supporter，**THEN** #5 拒绝。

---

## Implementation Notes

*Derived from ADR-0003 Implementation Guidelines:*

- F6：`L_base` 同 F1 未取整；`A(j)=L_eff(T)` 当 `j.child_node` 是某被托关节 `T` 的 supporter，否则 0；`L_in(j)=L_base(j)+A(j)`（不重算 `Δx`/`β_eff`；质心仍只由原下方子树决定）；`L_eff(j)=round1(L_in(j)×0.5)` 当 `j.supporter≠null`，否则 `round1(L_in(j))`；每关节至多 1 个 supporter，被托关节只折半一次；托举者必须真实已挂（有 S、parent_joint、`w_eff`/`C_eff`、`used+1`）；链式救援把含 `A` 的 `L_in(S)` 整体再折半。
- `Joint.supporter` 是运行期关系（不新增 `lift_only` 字段）；supporter 只作为标量 `A` 进入，不成为目标关节子节点；#5 只记结构事实与 `chain_version`，不写 `A`/`L_in`/`L_eff`。
- 切片 `load_solver.gd` 的 `supported` 恒 `false`、无 supporter 分支 —— 本 story 把 F6 补进 `evaluate_all`（#3 模块，唯一求值入口），不新增第二份公式。
- 测试 `godot/tests/unit/monkey-data-model/lifting-supporter-formula_test.gd`：F6 AC 的全部 GIVEN（T `L_base 3.6`、`C_eff 2.0`、supporter → `L_eff 1.8`；S `L_base 2.8` → `L_in 4.6`；`C_eff 4.0` → S 超载；第三只托 S → `L_eff(S) 2.3`、T 仍 1.8；同一关节请求第二个 supporter → #5 拒绝）。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 004: F1/F4/F11 求值
- Story 005: F5 临界窗口
- Story 007: 档位/惊恐

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `godot/tests/unit/monkey-data-model/lifting-supporter-formula_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present — `godot/tests/unit/monkey-data-model/lifting-supporter-formula_test.gd` (9 `test_*` functions; `/dev-story` recorded 9/9 and full suite 116/116 passing)

---

## Dependencies

- Depends on: Story 004, Story 005
- Unlocks: None

---

## Completion Notes
**Completed**: 2026-12-22
**Criteria**: 1/1 AC block passing (9 test_* covering every GIVEN clause)
**Deviations**: #5 挂载状态机不存在 → 在 #3 侧提供 `LoadEvaluator.can_attach_supporter(joint)` 纯规则，真正拒绝/状态写入留给 #5；非法数据（多目标/自指）有防御性兜底
**Test Evidence**: Logic: test file at `godot/tests/unit/monkey-data-model/lifting-supporter-formula_test.gd`
**Code Review**: Skipped (review_mode lean)
