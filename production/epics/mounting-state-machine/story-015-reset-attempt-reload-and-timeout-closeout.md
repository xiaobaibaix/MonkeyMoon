# Story 015: reset_attempt：重载 / 超时离场复位

> **Epic**: 挂载状态机
> **Status**: Ready
> **Layer**: Core
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: — (set by /dev-story when implementation begins)

## Context

**GDD**: `design/gdd/mounting-state-machine.md`
**Requirement**: `TR-mounting-fsm-025`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0006: Attempt Lifecycle Gates, Win Settlement and Failure-Data Clear
**Governing ADRs**: ADR-0006 (primary), ADR-0002, ADR-0015
**ADR Decision Summary**: `reset_attempt()`（`#10 R1b` 重载 / `#19 R11` 超时离场，在 `#10.leave_timeout_closeout()` 之后依次 `#5 → #7` 调用）：与 R14 同字段清理、`chain_version += 1`、同帧调 `#9.reset_attempt()` 一次；不清 `timeout_closed`、不调 `set_input_locked`、不写池/架/位置态；`#5` 不调 `#7.reset_attempt()`。
**ADR Version**: 2026-12-21

**Engine**: Godot 4.7.1 | **Risk**: LOW（状态）/ HIGH（时序假设）
**Engine Notes**: 纯 `RefCounted` 调用；不建 Node；不调 `set_input_locked`（唯一调用归 #10）。

**Control Manifest Rules (this layer)**:
- Required: `reset_attempt()` 由 #10 R1b / #19 R11 在 `leave_timeout_closeout()` 后依次 #5→#7 调；与 R14 同字段清理 + `chain_version += 1` + 同帧 `#9.reset_attempt()` 一次；不清 `timeout_closed`、不调 `set_input_locked`、不写位置态、不调 `#7.reset_attempt`
- Forbidden: Never 清 `timeout_closed`；Never 调 `set_input_locked`；Never 让 #5 调 `#7.reset_attempt()`；Never 写 pool/shelf/位置态
- Guardrail: `reset_attempt` O(节点数)；`#9.reset_attempt()` 恰一次

---

## Acceptance Criteria

*From GDD `design/gdd/mounting-state-machine.md`, scoped to this story:*

- [ ] **GIVEN** 每日超时离场，**WHEN** #19 调 `#10.leave_timeout_closeout()`、`#5.reset_attempt()`、`#7.reset_attempt()`，**THEN** `timeout_closed=false`，`used/decoy_used=0`，所有 Joint 含 BROKEN 记录删除，`terminal_won/break_pending=false`，`chain_version` +1，`snapshots_frozen=false`、`drag_origin` 清空；下一局按 JSON 重建池且无旧链节点。
- [ ] **GIVEN** 主线关卡重载（`#10 R1b`）或每日超时离场（`#19 R11`），**WHEN** 解锁/leave 已完成，**THEN** 由 `#10`/`#19` 依次调 `#5.reset_attempt()`、`#7.reset_attempt()`，`#5` 不调 `#7.reset_attempt()`，只在自己的 reset 中调 `#9.reset_attempt()` 一次；`set_input_locked(false)` 的唯一调用仍归 `#10`（R1b、R8 ⑤ 或 R8b leave），`#5` 不自调。
- [ ] **GIVEN** 任意一次 `reset_attempt()`，**WHEN** 执行，**THEN** 与 R14 同字段清理（`used/decoy_used=0`、删全部 Joint 含 BROKEN、清 `supporter`/`parent_joint`、全 `ChainNode.state=UNPLACED`、`window_left=0`、`terminal_won=false`、`last_win=null`、`break_pending=false`）+ `chain_version += 1` + 同帧 `#9.reset_attempt()` 一次；不清 `timeout_closed`、不调 `set_input_locked`、不写池/架/位置态、不调 `#7.reset_attempt()`。

---

## Implementation Notes

*Derived from ADR-0006 Implementation Guidelines:*

- `MountingController.reset_attempt()`：与 R14 同字段清理（`used=decoy_used=0`；删全部 Joint 含 BROKEN；清 `supporter`/`parent_joint`；全 `ChainNode.state=UNPLACED`；`window_left=0`；`terminal_won=false`；`last_win=null`；`break_pending=false`）**再加** `chain_version += 1`，并同帧调 `#9.reset_attempt()` 一次。
- 不清 `timeout_closed`（它由 `#10.leave_timeout_closeout()` 清；`#5` 只读它）；不调 `set_input_locked`（唯一调用归 `#10`：R1b、R8 ⑤ 或 R8b leave）；不写 pool/shelf/位置态；`#5` 不调 `#7.reset_attempt()`（`#10`/`#19` 依次调 `#5.reset_attempt()`、`#7.reset_attempt()`）。
- 调用者：`#10 R1b` 重载与 `#19 R11` 超时离场（`leave_timeout_closeout()` 之后）；`#5` 不自己调用。
- 测试 `godot/tests/integration/mounting-state-machine/reset-attempt-reload-and-timeout-closeout_test.gd`：`reset_attempt()` 后字段清空、`chain_version` 前值 +1、`#9.reset_attempt()` 恰一次、`set_input_locked` 未被 `#5` 调、`#7.reset_attempt` 未被 `#5` 调、`timeout_closed` 不被 `#5` 清；超时离场路径 `timeout_closed==false`；新尝试入口 A 返回新 WinEvent。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 014: R14 RestoreFinished 路径

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- `godot/tests/integration/mounting-state-machine/reset-attempt-reload-and-timeout-closeout_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: Story 007, Story 009, Story 010, Story 011, Story 013, Story 014
- Unlocks: None
