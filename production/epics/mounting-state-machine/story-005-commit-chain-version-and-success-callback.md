# Story 005: commit 提交、chain_version 与成功回调

> **Epic**: 挂载状态机
> **Status**: Complete
> **Layer**: Core
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-23

## Context

**GDD**: `design/gdd/mounting-state-machine.md`
**Requirement**: `TR-mounting-fsm-014`, `TR-mounting-fsm-029`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Authoritative State Ownership and Immutable Snapshots
**Governing ADRs**: ADR-0002 (primary), ADR-0006, ADR-0007, ADR-0015
**ADR Decision Summary**: 单一写者事务：成功 `commit` 才写状态；先 `chain_version += 1` 再同调用栈 `#3.evaluate_all(chain)`，再立即入口 A `#9.check(now_frame)`；成功写入全部完成后同帧调 `#7.record_mount_success(node_id)` 恰一次；被拒/预览/窗口迁移不改版本。
**ADR Version**: 2026-12-21

**Engine**: Godot 4.7.1 | **Risk**: LOW（状态）/ HIGH（时序假设）
**Engine Notes**: 纯 `RefCounted` 调用链（`#3`/`#9`/`#7` 回调）；不建 Node、不读时钟；`now_frame` 由调用方传逻辑 tick。

**Control Manifest Rules (this layer)**:
- Required: 成功提交：`chain_version += 1` 先于 `evaluate_all`；`checked` 非空时只免第二次 `commit_check`，不得省 `chain_version+=1`、同栈 `evaluate_all`、入口 A `#9.check`；`#7.record_mount_success(node_id)` 同帧恰一次
- Forbidden: Never 让被拒/预览/窗口迁移改 `chain_version`；Never 用命中挂载前缓存求值；Never 跳过入口 A
- Guardrail: 成功路径一次 `evaluate_all`；`commit_check` 不调 `solve()`

---

## Acceptance Criteria

*From GDD `design/gdd/mounting-state-machine.md`, scoped to this story:*

- [x] **GIVEN** 一只 UNPLACED 的普通猴、空 `hand` 锚点，**WHEN** 拖到 55 px 处松手，**THEN** 建关节、节点 `PRE_PLACED`、`child_count == 0`、可再次拖动。
- [x] **GIVEN** PRE_PLACED（链尖），**WHEN** 从 A 拖到 B，**THEN** 旧关节销毁、新关节建立、状态不变。
- [x] **GIVEN** `chain_version=v`，**WHEN** 普通挂接/换端口/托举成功，**THEN** #5 先写 `chain_version=v+1` 再调 #3 `evaluate_all(chain)`，返回的 `JointEval` 来自本次版本；被拒提交、预览、窗口/状态迁移不改变版本。
- [x] **GIVEN** 一次成功提交（普通挂接/换端口/托举）写完所有状态，**WHEN** 返回前，**THEN** 同帧调 `#7.record_mount_success(node_id)` 恰一次（`commit_check` 不调、被拒不调）；`commit(..., checked)` 非空时不再跑第二次 `commit_check`，但 `chain_version+=1`、同调用栈 `evaluate_all`、入口 A `#9.check` 仍执行；`replacing_joint` 换端口时旧关节销毁、新关节建立、`used` 不增不减。

---

## Implementation Notes

*Derived from ADR-0002 Implementation Guidelines:*

- `commit(parent, piece, port, replacing_joint = null, checked = null) -> CommitResult`：`checked` 为 `#4` 同一次松手 `commit_check` 的结果；非空时只免第二次 `commit_check`/提交判定，不改 `checked`、仍必须做 `chain_version += 1` → 同调用栈 `evaluate_all(chain)` → 入口 A `#9.check(now_frame)`。
- 成功写入：新建 `Joint{state: PRE, window_left: 0}`（`parent_owner`、`child_node`、`parent_anchor`、`parent_port_id` 等沿用薄切片 `_commit_mount` 的字典形状），`piece.parent_joint = joint`，`parent.child_joints.append(joint)`，`piece.state = PRE_PLACED`（普通挂接；换端口保持 `PRE_PLACED`）；`replacing_joint` 非空时先销毁旧关节（从 `parent.child_joints` 移除、清 `piece.parent_joint`）再建新关节。
- `chain_version` 唯一写者 `#5`；每次成功结构变更（含 `replacing_joint`）先 `+= 1` 再 `evaluate_all(chain)`；被拒提交、预览、窗口/状态迁移不改版本。
- 入口 A（ADR-0015 局部取代 ADR-0006 的“同 tick 输入段”）：成功提交写完全部状态、`chain_version += 1`、同调用栈 `evaluate_all` 完成后立即 `#9.check(now_frame)`；本 story 可先调用并返回结果（`WinEvent` 的冻结/转发归 Story 012）。
- 成功写入完成后同帧 `#7.record_mount_success(node_id)` 恰一次（普通/换端口/托举）；`commit_check` 不调；`#7` 只记位置态 `Mounted`，不回写机制态。`used` 记账归 Story 011。
- 测试 `godot/tests/integration/mounting-state-machine/commit-chain-version-and-success-callback_test.gd`：成功 commit 后 `chain_version == v+1`、`evaluate_all` 用新版本、`record_mount_success` 调用一次；被拒/预览不改版本、不回调；换端口旧关节删新关节建、`used` 不变、`chain_version` +1；`checked` 非空时不二次 `commit_check` 但 `evaluate_all`/`#9.check` 仍被调。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 006: 窗口迁移（STABLE/STRAINING）
- Story 011: `used/decoy_used` 记账
- Story 012: `WinEvent` 冻结与转发

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- `godot/tests/integration/mounting-state-machine/commit-chain-version-and-success-callback_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present — `godot/tests/integration/mounting-state-machine/commit-chain-version-and-success-callback_test.gd` (13 `test_*` functions; full suite 376/376 passing)

---

## Dependencies

- Depends on: Story 001, Story 003, Story 004
- Unlocks: Story 006, Story 007, Story 008, Story 010, Story 011, Story 012

---

## Completion Notes
**Completed**: 2026-12-23
**Criteria**: 4/4 passing (all COVERED by integration tests)
**Deviations / 接缝**: 新增可空注入字段 `pool_state`（`record_mount_success`）、`moon_reach`（`check(now_frame)`）、`now_frame: int`、`load_evaluator`（便于测试 spy 版本/次数）；`commit` 成功路径按序：写关节/节点/父 child_joints → `chain_version += 1` → `evaluate_all(新版本)` → `pool_state.record_mount_success(piece_id)` → `moon_reach.check(now_frame)`（只调用，WinEvent 冻结/转发归 012）。按 GDD R2/R6b 附带：新父 PRE_PLACED 挂上第一个下家 → MOUNTED；换端口后旧父 child_count 归零且原 MOUNTED → 退回 PRE_PLACED。`checked.ok==false` → 原样返回、零写入、零回调、版本不变。used 未动（011）。
**Test Evidence**: Integration: test file at `godot/tests/integration/mounting-state-machine/commit-chain-version-and-success-callback_test.gd`
**Code Review**: Skipped (review_mode lean)
