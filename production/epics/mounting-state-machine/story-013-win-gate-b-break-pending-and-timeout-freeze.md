# Story 013: 入口 B 判胜、break_pending 与 timeout_closed 冻结

> **Epic**: 挂载状态机
> **Status**: Ready
> **Layer**: Core
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: — (set by /dev-story when implementation begins)

## Context

**GDD**: `design/gdd/mounting-state-machine.md`
**Requirement**: `TR-mounting-fsm-023`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0006: Attempt Lifecycle Gates, Win Settlement and Failure-Data Clear
**Governing ADRs**: ADR-0006 (primary), ADR-0002, ADR-0015
**ADR Decision Summary**: 入口 B：本 tick 有 `window_left` 将到 0 时、写 `BROKEN`/发 `BreakEvent` 前调 `#9.check(now_frame)` 一次，返回 `null` 才断链；若同帧窗口到 0 且 `#9` 判胜 → 不发 `BreakEvent`、窗口停止、`used` 取判胜帧快照；`break_pending` 冻结（`can_pick=false`、`commit_check→TERMINAL`、不调 `#9.check`、不再写），直到 R14/reset；`timeout_closed` 同冻结但 `terminal_won` 保持 false，`#5` 不自行清它。
**ADR Version**: 2026-12-21

**Engine**: Godot 4.7.1 | **Risk**: LOW（状态）/ HIGH（时序假设）
**Engine Notes**: 纯 `RefCounted` 调用；`#9.check` 只接整数 `now_frame`；不读时钟。

**Control Manifest Rules (this layer)**:
- Required: 入口 B 在窗口归零写 BROKEN/BreakEvent 前调 `#9.check` 一次，返回 null 才断链；同帧窗口到 0 且判胜 → 不发 BreakEvent、窗口停止；`break_pending`/`timeout_closed` 冻结；`#5` 不调 `set_input_locked`、不自行清 `timeout_closed`
- Forbidden: Never 在入口 B 判胜后发 `BreakEvent`；Never 在 `break_pending` 下继续写窗口/state/used/supporter；Never 让 `timeout_closed` 置 `terminal_won`
- Guardrail: 每 tick 至多一次 `WinEvent` 候选、至多一个 `BreakEvent`；`#9.check` 每 tick 至多两次（A/B 各一次）

---

## Acceptance Criteria

*From GDD `design/gdd/mounting-state-machine.md`, scoped to this story:*

- [ ] **GIVEN** 同一帧窗口到 0 且 `#9` 判胜成立，**WHEN** 处理该帧，**THEN** 不发 `BreakEvent`、窗口停止、`used` 取判胜帧快照（`R13`）。
- [ ] **GIVEN** 入口 B 的 `#9.check` 返回 null 且本 tick 有窗口归零，**WHEN** 处理该帧，**THEN** 同帧先置 `break_pending=true`，再标选中关节及整棵 downhill 子树 BROKEN、发 `BreakEvent` 和只读 `BROKEN` 通知给 #4/#7；如本次断链使有效 T 的 supporter 上方关节 S 失效，同帧还执行一次 R8 清理（清 `T.supporter`、版本 +1、重读 #3，写 T 的 STABLE 或 STRAINING+新窗口），然后冻结；从下一 tick 起 #5 不再调 `#9.check`、不改窗口/状态/used/supporter、不发 `BreakEvent/WinEvent`，直到 R14 或 `reset_attempt()`。清理后的新窗口只记录不递减，本轮不再断第二个关节、不判胜。
- [ ] **GIVEN** `break_pending==true` 或 `timeout_closed==true`，**WHEN** 查 `can_pick`/`commit_check`/`tick_windows`，**THEN** `can_pick=false`、`commit_check→TERMINAL`、不调 `#9.check`、不改 `window/state/used/decoy_used/supporter`、不发 `BreakEvent/WinEvent`；`break_pending` 不是输入锁（不调 `set_input_locked`）；`timeout_closed` 冻结但 `terminal_won` 保持 false；`#5` 不自行清 `timeout_closed`（由 `#10.leave_timeout_closeout()` 清后 `#19` 调 `#5.reset_attempt()`）。

---

## Implementation Notes

*Derived from ADR-0006 Implementation Guidelines:*

- 入口 B（在 `tick_windows(t)` 内）：当本 tick 有 `STRAINING` 关节 `window_left` 将到 0 时，在写 `BROKEN`/发 `BreakEvent` **前** 调 `#9.check(now_frame)` 一次；若返回 `WinEvent` → 同帧 `terminal_won=true; last_win=e`、同一对象转发一次给 `#4/#11/#13`，**不发 `BreakEvent`**、窗口停止、`used/decoy_used` 取判胜帧快照；若返回 `null` → 按 Story 007 断链（`break_pending=true` → BROKEN → `BreakEvent` → `BROKEN` 通知 → supporter 清理）。
- `break_pending` 冻结：`can_pick=false`、`commit_check→TERMINAL`、不调 `#9.check`、不改 `window/state/used/decoy_used/supporter`、不发 `BreakEvent/WinEvent`，直到 R14 或 `reset_attempt()`；**不是**输入锁，不调 `set_input_locked`。
- `timeout_closed`（读 `#10`）：与 `break_pending` 同冻结 #5 写入但 `terminal_won` 保持 false；`#5` 不自行清它；`#10.leave_timeout_closeout()` 清后 `#19` 必须调 `#5.reset_attempt()`。
- `frozen` 谓词仍用 Story 001 的唯一定义，不另建。
- 测试 `godot/tests/integration/mounting-state-machine/win-gate-b-break-pending-and-timeout-freeze_test.gd`：入口 B `#9.check` 返回 WinEvent → 无 BreakEvent、窗口停止、`used` 快照、`terminal_won=true`；返回 null → `break_pending=true`、BROKEN、一单 BreakEvent、下一 tick 起冻结（`#9.check` 不再被调）；`break_pending` 不调 `set_input_locked`；`timeout_closed` 冻结且 `terminal_won==false`。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 012: 入口 A 与 `terminal_won` 冻结
- Story 014: R14 清 `break_pending`
- Story 015: `reset_attempt` 清 `break_pending`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- `godot/tests/integration/mounting-state-machine/win-gate-b-break-pending-and-timeout-freeze_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: Story 006, Story 007, Story 009, Story 011, Story 012
- Unlocks: Story 014, Story 015
