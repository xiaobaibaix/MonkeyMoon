# Story 009: 断链导致的托举者失效一次性清理

> **Epic**: 挂载状态机
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: — (set by /dev-story when implementation begins)

## Context

**GDD**: `design/gdd/mounting-state-machine.md`
**Requirement**: `TR-mounting-fsm-021`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0006: Attempt Lifecycle Gates, Win Settlement and Failure-Data Clear
**Governing ADRs**: ADR-0006 (primary), ADR-0002, ADR-0003
**ADR Decision Summary**: 同帧一次性 supporter 失效清理：本次选中断链使仍有效 T 的 supporter 上方关节 S 失效 → 只清 `T.supporter`、`chain_version += 1` 后重调 `#3.evaluate_all` 读 T 的 `JointEval`：超载 → `STRAINING` + 全新完整 `window_of(T)`，否则 `STABLE`/0；不二次折半、不造第二条 `BreakEvent`、不发 `SUPPORTER_LOST`；优先于“窗口不重置”，不成为第二次断链。
**ADR Version**: 2026-12-21

**Engine**: Godot 4.7.1 | **Risk**: LOW（状态）/ HIGH（时序假设）
**Engine Notes**: 纯 `RefCounted` 调用；不建 Node；`window_of` 从 `#2/#3` 读 `L_eff/C_eff`（不自己算）。

**Control Manifest Rules (this layer)**:
- Required: 清理只做一次；清 `T.supporter`、`chain_version += 1`、重调 `evaluate_all`、写 T 的 `STABLE` 或 `STRAINING`+完整窗口；不二次折半/不重算 Δx/β_eff
- Forbidden: Never 造第二条 `BreakEvent` / `SUPPORTER_LOST`；Never 在 `break_pending` 下递减新窗口；Never 重算 `A/L_in/L_eff`
- Guardrail: 每 tick 至多一次清理、至多一个 `BreakEvent`；清理 O(1) + 一次 `evaluate_all`

---

## Acceptance Criteria

*From GDD `design/gdd/mounting-state-machine.md`, scoped to this story:*

- [ ] **GIVEN** 同一帧入口 B 选中断链的 S 是仍有效 T 的 supporter 上方关节，**WHEN** 该帧处理断链，**THEN** 同帧清 `T.supporter`、`chain_version+1`、重调 `#3.evaluate_all` 并按新 `JointEval` 写 T 的 STABLE 或 STRAINING+完整窗口（仅一次、属破断例外）；随后冻结，T 的窗口不递减、不再发第二条 BreakEvent/WinEvent、不判胜，直到 R14/reset_attempt 清链；T 不在坠落子树中故其 `ChainNode.state` 不被标 BROKEN。
- [ ] **GIVEN** 本次断链使仍有效 T 失去 supporter，**WHEN** 清理后重读 `#3` 的 `JointEval`，**THEN** `l_eff > c_eff` → `T.state = STRAINING` 且 `window_left = window_of(T)`（完整新窗口，只一次）；否则 `T.state = STABLE`、`window_left = 0`；不二次折半、不重算 `Δx/β_eff`；即使 T 本 tick 也在零窗候选集中且未中选，清理结果优先于“其余候选窗口不重置”。
- [ ] **GIVEN** 清理发生，**WHEN** 断言事件与保护，**THEN** 不再发第二条 `BreakEvent`、不发 `SUPPORTER_LOST`；`T.supporter` 清后该托举者解除 `PROTECTED`（`is_supporter` false、`can_pick` 恢复按普通规则）；`break_pending==true` 下 T 的新窗口只记录不递减、本轮不再断第二个关节、不判胜。

---

## Implementation Notes

*Derived from ADR-0006 Implementation Guidelines:*

- 在 Story 007 的断链处理中追加：选中断链的 `S = joint_of(s)`（`s` 是 supporter）若使某仍有效 `T.supporter == s` 失效（T 不在本次坠落子树），则同帧清理：`T.supporter = null` → `chain_version += 1` → `#3.evaluate_all(chain)` → 读 T 的求值：`overloaded` → `T.state = STRAINING; T.window_left = window_of(T)`；否则 `T.state = STABLE; T.window_left = 0`。
- 只做一次，不二次折半、不重算 `Δx/β_eff`（那是 `#3` 的事）；不发第二条 `BreakEvent`、不发 `SUPPORTER_LOST`；T 不在坠落子树中，其 `ChainNode.state` 不标 `BROKEN`。
- 优先级：即使 T 也在本 tick 零窗候选集中且未被选中，清理结果仍写 T 的 state/window（新的完整窗口或 STABLE/0），优先于“其余候选窗口不重置”；但 T 不成为第二次断链。`break_pending` 置位后新窗口只记录不递减。
- 清理后 `T.supporter` 为 null → `is_supporter(s)` false、`protected(T)` 解除（`can_pick` 恢复按普通规则）。
- 测试 `godot/tests/unit/mounting-state-machine/supporter-lost-one-shot-cleanup_test.gd`：构造 T 被 s 托举、s 的上方关节 S 在本 tick 断链 → 断言 `T.supporter == null`、`chain_version` +1、`T.state`/`window_left` 按新求值（超载 → STRAINING+完整 `window_of(T)`；否则 STABLE/0）、事件只有一条 `BreakEvent`、无 `SUPPORTER_LOST`、T 的 `ChainNode.state != BROKEN`、`break_pending` 后窗口不递减、`is_supporter(s)==false`。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 007: 断链写入与全序
- Story 012/013: 判胜冻结
- Story 014/015: R14/reset_attempt 清 supporter

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `godot/tests/unit/mounting-state-machine/supporter-lost-one-shot-cleanup_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: Story 007, Story 008
- Unlocks: Story 013, Story 014, Story 015
