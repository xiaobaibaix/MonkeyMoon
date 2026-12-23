# Story 011: used / decoy_used 记账与断链帧快照

> **Epic**: 挂载状态机
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: — (set by /dev-story when implementation begins)

## Context

**GDD**: `design/gdd/mounting-state-machine.md`
**Requirement**: `TR-mounting-fsm-027`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Authoritative State Ownership and Immutable Snapshots
**Governing ADRs**: ADR-0002 (primary), ADR-0006
**ADR Decision Summary**: `used`/`decoy_used` 的唯一写者是 #5：首次提交 +1 并登记 id（含诱饵；`decoy_used` 含链尖），换端口不再加，取下链尖 `used−1` 退款，`BreakEvent` 帧读脱钩前快照、整段归位期不变直到 R14/reset 清零；诱饵挂上即 PROTECTED 不可拆不退款；托举者按正常节点计 `used`。
**ADR Version**: 2026-12-21

**Engine**: Godot 4.7.1 | **Risk**: LOW（状态）/ HIGH（时序假设）
**Engine Notes**: 纯 `RefCounted` 整数计数；不建 Node。

**Control Manifest Rules (this layer)**:
- Required: `used`/`decoy_used` 唯一写者 #5；首次提交 +1（含诱饵）；换端口不再加；取下 `used−1`；断链帧读脱钩前快照；R14/reset 清零
- Forbidden: Never 按猴 id 永久去重；Never 在归位期间改 `used`；Never 让诱饵被取下退款；Never 让 #7 写 `used`
- Guardrail: 计数 O(1)；快照只读拷贝

---

## Acceptance Criteria

*From GDD `design/gdd/mounting-state-machine.md`, scoped to this story:*

- [ ] **GIVEN** 本关首次提交（任意来源：猴山→链、栖架→链），**THEN** `used += 1` 并登记该猴 id；**WHEN** 同一只猴被换端口重挂，**THEN** `used` 不再增加；**WHEN** 断链归位完成，**THEN** `used` 清零重计；**GIVEN** 诱饵提交，**THEN** 同样 `used += 1`，并同时维护 `decoy_used`（判胜帧已挂载诱饵数，**含链尖**，按 `#11 R3`）供 `#9` 在判胜帧一并快照（`#9 R5/R6`、`#11 F2`）。
- [ ] **GIVEN** `BreakEvent` 发出的那一帧，**WHEN** 任意系统读 `used`，**THEN** 读到**脱钩前**的快照值且整段归位期不变，直到 `#10` 的 ⑤ 完成才清零（冻结/清零时点唯一）。
- [ ] **GIVEN** 同一只猴被取下后再提交，**WHEN** 计数，**THEN** `used` 重新 +1（不按 id 永久去重）；托举者按正常节点计 `used`（提交 +1）；诱饵挂上即 `PROTECTED`、不可拆、不退款；`decoy_used` 只计已挂载诱饵（含链尖），取下链尖只减 `used`、不减 `decoy_used`。

---

## Implementation Notes

*Derived from ADR-0002 Implementation Guidelines:*

- `used`/`decoy_used` 由 `#5` 唯一写：`commit` 成功（普通/换端口/托举）时若该 `piece` 之前未计入当前已挂集合则 `used += 1` 并登记 id（含诱饵）；`replacing_joint` 换端口不增不减；`detach_tip` 成功 `used −= 1`；`decoy` 挂上即 `PROTECTED` 不可拆、不退款；托举者（`s`）按正常节点 `used += 1`。
- `decoy_used` = 当前已挂载诱饵数（含链尖），由 `#5` 维护；`#9` 在判胜帧快照 `used/decoy_used`（`#11 F2`）。
- `BreakEvent` 帧：`used` 读脱钩前快照（断链不退款），整段归位期不变直到 `#10` 的 ⑤ `RestoreFinished` 由 `#5` R14 清零（Story 014）。`used` 不按 id 永久去重：取下后再提交重新 +1。
- 测试 `godot/tests/unit/mounting-state-machine/used-and-decoy-used-accounting_test.gd`：首次提交 +1（普通/诱饵/托举者）；换端口不变；取下 −1 后再提交重新 +1；`decoy_used` 含链尖；断链帧与归位期 `used` 不变；R14 清零。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 014: R14 清零实现
- Story 013: 判胜帧 `used` 快照

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `godot/tests/unit/mounting-state-machine/used-and-decoy-used-accounting_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: Story 005, Story 007, Story 008, Story 010
- Unlocks: Story 013, Story 014, Story 015
