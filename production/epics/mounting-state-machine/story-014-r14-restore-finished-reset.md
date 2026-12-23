# Story 014: R14 RestoreFinished 复位与 #9.reset_attempt

> **Epic**: 挂载状态机
> **Status**: Ready
> **Layer**: Core
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: — (set by /dev-story when implementation begins)

## Context

**GDD**: `design/gdd/mounting-state-machine.md`
**Requirement**: `TR-mounting-fsm-024`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0006: Attempt Lifecycle Gates, Win Settlement and Failure-Data Clear
**Governing ADRs**: ADR-0006 (primary), ADR-0002
**ADR Decision Summary**: R14：仅 `#10.RestoreFinished`（`RestoreState` 已回 IDLE）到达时——`used=decoy_used=0`；删全部活动 Joint（含 BROKEN）及 `supporter`/`parent_joint` 引用；全 `ChainNode.state=UNPLACED`；`window_left=0`；`terminal_won=false, last_win=null, break_pending=false`；随后同处理内调 `#9.reset_attempt()` 恰一次；`#5` 不写 pool/shelf/位置态、不调 `#7.reset_attempt`。
**ADR Version**: 2026-12-21

**Engine**: Godot 4.7.1 | **Risk**: LOW（状态）/ HIGH（时序假设）
**Engine Notes**: 纯 `RefCounted` 调用；不建 Node；不写 `#7` 位置态。

**Control Manifest Rules (this layer)**:
- Required: 仅 `#10.RestoreFinished` 到达时 R14；清 `used/decoy_used`、删全部 Joint（含 BROKEN）、清 `supporter`/`parent_joint`、`ChainNode.state=UNPLACED`、`window_left=0`、`terminal_won=false/last_win=null/break_pending=false`；同处理内调 `#9.reset_attempt()` 恰一次；不调 `#7.reset_attempt`
- Forbidden: Never 写 pool/shelf/位置态；Never 调 `#7.reset_attempt`；Never 在 `RestoreFinished` 之外做 R14 清理（`reset_attempt()` 另有 Story 015）
- Guardrail: R14 O(节点数)；`#9.reset_attempt()` 恰一次

---

## Acceptance Criteria

*From GDD `design/gdd/mounting-state-machine.md`, scoped to this story:*

- [ ] **GIVEN** 断链后 `#8` 已发 `FallFinishedEvent`，**WHEN** `#10` 在 ⑤ 将 `RestoreState=IDLE`、解锁并发出 `RestoreFinished`，**THEN** `#7` 先恢复 `pile_snapshot`/`shelf_snapshot`（含栖架槽位），再把既不在二者中的节点按 `String(id)` 升序遍历追加到 `pile_stack` 尾且置 `Available`；`#5` 随后清空 `used/decoy_used`、删除全部关节（含 BROKEN）、清 `supporter/parent_joint`、节点置 `UNPLACED`、窗口清零；事件返回后链上无节点、每个猴只在一个容器内。
- [ ] **GIVEN** 一次断链，**WHEN** 查断点和整棵坠落子树，**THEN** 两类的 `ChainNode.state` 均为 `BROKEN`；BROKEN `Joint` 只读记录仍存在直到 R14，但不在承载/求值树、不作为父节点参与吸附/提交。
- [ ] **GIVEN** #9 已判胜、`won != null`，**WHEN** #5 处理 `RestoreFinished`（R14）或调用 `reset_attempt()`，**THEN** 同帧调用 `#9.reset_attempt()` 一次，#9 的 `won` 回到 null；随后新一次尝试中按相同合法几何提交并到达入口 A，**THEN** 再次返回新 `WinEvent`（不是 null）。#10 R1b 的 reload 与 #19 超时离场经 #5.reset_attempt() 也清到 #9；#10/#19 不直接调 #9。

---

## Implementation Notes

*Derived from ADR-0006 Implementation Guidelines:*

- R14 入口：`#10.RestoreFinished` 到达（`RestoreState` 已回 IDLE）；`#5` 的 `on_restore_finished()`（或 `reset_after_restore()`）执行：`used = 0; decoy_used = 0`；删全部活动 Joint（含 BROKEN 记录）并清 `supporter`/`parent_joint` 引用；全部 `ChainNode.state = UNPLACED`；`window_left = 0`（所有关节）；`terminal_won = false; last_win = null; break_pending = false`；随后同处理内调 `#9.reset_attempt()` 恰一次。
- `#5` 不写 pool/shelf/位置态，不调 `#7.reset_attempt()`（`#7` 的 `on_restore_finished` 在固定 ⑤ 顺序中先于 `#5` 执行）。`#5` 也不清 `timeout_closed`（`reset_attempt` 另见 Story 015）。
- `#9.reset_attempt()` 只在 `#5` 的 R14/reset 内调一次（`#10/#19` 不直接调）；清 `won` latch 后新一次尝试同几何提交到达入口 A 会返回新 `WinEvent`。
- 测试 `godot/tests/integration/mounting-state-machine/r14-restore-finished-reset_test.gd`：R14 后 `used/decoy_used==0`、无 Joint、节点全 `UNPLACED`、`window_left==0`、`terminal_won==false`、`last_win==null`、`break_pending==false`；`#9.reset_attempt()` 恰一次；`#7.reset_attempt` 未调；`#7` 快照恢复/`Available` 排序由 `#7` 侧验证，本测试用 spy 断言调用顺序；新尝试入口 A 返回新 WinEvent。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 015: `reset_attempt()` 重载/超时离场路径
- Story 013: `break_pending` 置位

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- `godot/tests/integration/mounting-state-machine/r14-restore-finished-reset_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: Story 007, Story 009, Story 011, Story 012, Story 013
- Unlocks: Story 015
