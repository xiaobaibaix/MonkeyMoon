# Story 012: 判胜入口 A、terminal_won 冻结与单次转发

> **Epic**: 挂载状态机
> **Status**: Ready
> **Layer**: Core
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: — (set by /dev-story when implementation begins)

## Context

**GDD**: `design/gdd/mounting-state-machine.md`
**Requirement**: `TR-mounting-fsm-016`, `TR-mounting-fsm-017`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0006: Attempt Lifecycle Gates, Win Settlement and Failure-Data Clear
**Governing ADRs**: ADR-0006 (primary), ADR-0015, ADR-0002
**ADR Decision Summary**: 入口 A：成功提交写完状态、`chain_version += 1`、同调用栈 `evaluate_all` 完成后立即 `#9.check(now_frame)` 一次；任一入口返回 `WinEvent` → 同帧任何其它写入前 `terminal_won = true; last_win = e`，同一对象原样转发一次给 `#4/#11/#13`（#8 永不接收）；此后 `can_pick=false`、`commit_check→TERMINAL`；`#5` 不调 `set_input_locked`/`#10.start_restore`；每次尝试最多一个 `WinEvent`。
**ADR Version**: 2026-12-21

**Engine**: Godot 4.7.1 | **Risk**: LOW（状态）/ HIGH（时序假设）
**Engine Notes**: 纯 `RefCounted` 调用；`#9.check(now_frame)` 只接 `#5` 的整数 `now_frame`；不读时钟。

**Control Manifest Rules (this layer)**:
- Required: 入口 A 在成功提交同栈 `evaluate_all` 后立即 `#9.check` 一次；WinEvent → `terminal_won=true; last_win=e`、同对象转发一次给 `#4/#11/#13`、不再发 BreakEvent/改 window/state/used/supporter、不调 `set_input_locked`/`start_restore`
- Forbidden: Never 在 WinEvent 后继续本帧窗口/断链写入；Never 让 #8 收到 WinEvent；Never 多次转发同一 WinEvent；Never 让 #5 调 `set_input_locked`/`#10.start_restore`
- Guardrail: 每 tick 至多一次 `WinEvent` 候选；冻结判定 O(1)

---

## Acceptance Criteria

*From GDD `design/gdd/mounting-state-machine.md`, scoped to this story:*

- [ ] **GIVEN** 一次成功提交（普通挂接、换端口或托举）写入完成后同帧 `#3.evaluate_all` 已完成，**WHEN** 本次调用 `#9.check(frame)` 返回 `WinEvent`，**THEN** 本帧尚余窗口/断链写入都不执行，`terminal_won=true`、`last_win` 是同一对象；不再发 `BreakEvent`、不调用 `#10.start_restore`、不调用 `set_input_locked`。
- [ ] **GIVEN** 已终局冻结，**WHEN** 玩家再次拖拽、预览或提交（含入口 A 命中后的同帧再次提交），**THEN** `can_pick=false`、`commit_check` 返回 `TERMINAL`；`WinEvent` 只转发一次给 `#4/#11/#13`，`#4` 收到即取消拖拽。直到 `RestoreFinished` 或新一次 `reset_attempt()` 前，`used`、`decoy_used`、`window_left`、`Joint.state`、`supporter` 都不再变。
- [ ] **GIVEN** 普通挂接提交之后同帧没有窗口归零，**WHEN** 收到 `WinEvent`，**THEN** 不启动 `#10` 归位阶段；`#10.RestoreState` 仍为 `IDLE`，`#5` 独立以 `terminal_won` 冻结，直到新尝试或 `RestoreFinished`。

---

## Implementation Notes

*Derived from ADR-0006 Implementation Guidelines:*

- 入口 A（ADR-0015 局部取代 ADR-0006 的“同 tick 输入段”）：成功 `commit` 写完所有状态、`chain_version += 1`、同调用栈 `evaluate_all` 完成后，若 `frozen == false` 立即调 `#9.check(now_frame)` 一次（`now_frame` 由 `#4`/`#1` 传）；返回 `WinEvent` 走冻结；被拒/预览不计。
- `WinEvent` 返回时同帧任何其它写入前：`terminal_won = true; last_win = e`；把**同一对象**原样转发一次给 `#4`、`#11`、`#13`（`#8` 永不接收）；此后 `can_pick=false`、`commit_check→TERMINAL`；不再发 `BreakEvent`、不再改 `window/state/used/decoy_used/supporter`；`#5` 不调 `set_input_locked`、不调 `#10.start_restore`；每次尝试最多一个 `WinEvent`。
- 入口 B 的 `#9.check` 与 `break_pending` 冻结在 Story 013；本 story 只做入口 A 与 `terminal_won` 冻结。
- `#4` 收到 `WinEvent` 即取消拖拽；`#5` 只转发，不调 `#4.cancel`。
- 测试 `godot/tests/integration/mounting-state-machine/win-gate-a-terminal-freeze-and-single-forward_test.gd`：成功提交触发 `#9.check` 返回 WinEvent → `terminal_won=true`、`last_win` 同一对象、转发恰一次（`#4/#11/#13` 各一次、`#8` 0 次）、无 `BreakEvent`、`set_input_locked` 未调、`start_restore` 未调；冻结后 `can_pick=false`、`commit_check→TERMINAL`、字段不变；AC20 普通挂接判胜 → `RestoreState==IDLE`、`terminal_won` 冻结。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 013: 入口 B 判胜、`break_pending`/`timeout_closed` 冻结
- Story 014: R14 清 `terminal_won`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- `godot/tests/integration/mounting-state-machine/win-gate-a-terminal-freeze-and-single-forward_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: Story 005, Story 007
- Unlocks: Story 013, Story 014
