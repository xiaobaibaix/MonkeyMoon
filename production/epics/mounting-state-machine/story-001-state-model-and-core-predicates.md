# Story 001: 状态模型、单父树与核心谓词

> **Epic**: 挂载状态机
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-23

## Context

**GDD**: `design/gdd/mounting-state-machine.md`
**Requirement**: `TR-mounting-fsm-001`, `TR-mounting-fsm-002`, `TR-mounting-fsm-003`, `TR-mounting-fsm-004`, `TR-mounting-fsm-005`, `TR-mounting-fsm-006`, `TR-mounting-fsm-007`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Authoritative State Ownership and Immutable Snapshots
**Governing ADRs**: ADR-0002 (primary), ADR-0006, ADR-0007
**ADR Decision Summary**: 单一写者与只读快照：`#5` 是 `ChainNode.state` / `Joint.state` / `window_left` 的唯一写者，`#3` 只读纯求值；`locked`/`detachable`/`protected`/`is_supporter`/`frozen`/`can_pick` 是从当前 Joint 关系派生的只读谓词；拒绝零写入。
**ADR Version**: 2026-12-21
**Traceability note**: TR-mounting-fsm-003 与 TR-mounting-fsm-006 在 epic 覆盖审计中为 gap（无 ADR）；按 GDD R5/R11a 与 ADR-0002 单一写者实现。

**Engine**: Godot 4.7.1 | **Risk**: LOW/MEDIUM（GDScript 状态与谓词）
**Engine Notes**: 纯 GDScript `RefCounted`/`Dictionary`/`Array`/`StringName`；不建 Node、不读时钟/场景。

**Control Manifest Rules (this layer)**:
- Required: 单写者：`MountingController` 是 `ChainNode.state`、`Joint.state/window_left` 的唯一写者；`frozen` 谓词只在 #5；`#3` 不写 state
- Forbidden: Never 让 #3/#7 写机制态或复制第二份 `frozen` 谓词；Never 让 #5 调用 `set_input_locked`
- Guardrail: 谓词 O(1)：只读当前 Joint 关系；`can_pick` 不遍历全图

---

## Acceptance Criteria

*From GDD `design/gdd/mounting-state-machine.md`, scoped to this story:*

- [x] **GIVEN** 节点 J 已挂 1 个下家（`child_count == 1`），**WHEN** 尝试拖动 J，**THEN** 拒绝；**GIVEN** J 的下家是链尖，**THEN** 链尖可被取下（J 仍锁死）。
- [x] **GIVEN** `ChainNode` 与 `Joint` 各有两套状态枚举，**WHEN** 检查实现，**THEN** 节点 `state ∈ {UNPLACED, PRE_PLACED, MOUNTED, BROKEN}`、关节 `state ∈ {PRE, STABLE, STRAINING, BROKEN}`，互不混用；`ChainNode.state`/`Joint.state`/`window_left` 的写点只在 `MountingController`。
- [x] **GIVEN** 任一节点，**WHEN** 查 `locked(node)`/`detachable(node)`/`protected(node)`/`is_supporter(node)`/`frozen`，**THEN** `locked = child_count >= 1`、`detachable = child_count == 0`、`protected = 已挂载诱饵 or is_supporter(node) or joint_of(node).supporter != null`、`is_supporter(node) = ∃ 活动 Joint j: j.supporter == node`、`frozen = terminal_won or break_pending or timeout_closed or input_locked`；全部从当前 Joint 关系派生、不写回节点。
- [x] **GIVEN** `can_pick(node)`，**WHEN** 节点为 UNPLACED、PRE_PLACED 链尖、已挂有子、已挂载诱饵、有效托举者、正被托举链尖、BROKEN 或 `frozen == true`，**THEN** 仅 UNPLACED 与链尖（非终局、非 PROTECTED、`joint_of(node).supporter == null`）返回 true，其余 false；挂 1 个下家的节点锁死，链尖可被取下/换端口/放栖架。

---

## Implementation Notes

*Derived from ADR-0002 Implementation Guidelines:*

- 状态两套、互不混用（GDD R2）：`ChainNode.state ∈ {UNPLACED, PRE_PLACED, MOUNTED, BROKEN}`；`Joint.state ∈ {PRE, STABLE, STRAINING, BROKEN}`。两者只由 `MountingController`（#5）写；`#3` 只读纯求值、`#7` 只写位置态、`#4` 不写。
- 谓词全部从当前 Joint 关系派生、不落持久字段（GDD R5/R6/R11a）：`locked(node) = child_count(node) >= 1`；`detachable(node) = child_count(node) == 0`；`protected(node) = (已挂载诱饵) or is_supporter(node) or (joint_of(node) != null and joint_of(node).supporter != null)`；`is_supporter(node) = ∃ 活动 Joint j: j.supporter == node`；`frozen = terminal_won or break_pending or timeout_closed or input_locked`（唯一实现，ADR-0006）。关系清除后下一帧自动解除。
- `can_pick(node) -> bool`：`not frozen and node.state != BROKEN and not protected(node) and (node.state == UNPLACED or child_count(node) == 0)`；挂 1 个下家的节点锁死，链尖（child_count==0、非终局/非 PROTECTED/未被托举）可取下/换端口/放栖架；被托举链尖（`joint_of(node).supporter != null`）不可拖。
- `child_count(node)` 数 `node.child_joints`（或等价：以 node 为 child 的 Joint 数）；`joint_of(node)` 返回 `node.parent_joint`。`supporter` 为空串/null 视为无。不得新增第二套 locked/protected 布尔缓存。
- 测试 `godot/tests/unit/mounting-state-machine/state-model-and-core-predicates_test.gd`：两套枚举集合；`locked`/`detachable` 边界（child_count 0/1/2）；`protected` 三来源（诱饵/有效托举者/被托举链尖）与关系清除后自动解除；`is_supporter`；`frozen` 四 flag 的 16 组合真值表；`can_pick` 对 UNPLACED/PRE_PLACED 链尖/已挂有子/诱饵/托举者/被托举 T/BROKEN/终局；写权扫描断言除 `mounting_controller.gd` 外没有对 `window_left`/`state` 的赋值。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 002: `is_legal` 纯预筛
- Story 003/004: `commit_check`
- Story 005: `commit` 与 `chain_version`
- Story 007: 断链与 `BreakEvent`
- Story 008: 托举 `supporter`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `godot/tests/unit/mounting-state-machine/state-model-and-core-predicates_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present — `godot/tests/unit/mounting-state-machine/state-model-and-core-predicates_test.gd` (20 `test_*` functions; `/dev-story` recorded gdUnit4 unit 20/20 passing)

---

## Dependencies

- Depends on: None
- Unlocks: Story 002, Story 003, Story 004, Story 005, Story 016

---

## Completion Notes
**Completed**: 2026-12-23
**Criteria**: 4/4 passing (all COVERED by unit tests)
**Deviations**: None — 实现者说明：`is_supporter` 当前为 O(J) 遍历 joints（n≤9，story-008 引入 supporter 索引时改 O(1)）；`timeout_closed` 为 story-001 的本地 seam，story-013 接入 #10 时改为只读引用 #10 的 flag；写权扫描豁免旧薄切片 `attempt_runtime.gd`（头两行标 NOT FOR PRODUCTION，集成 story 删除）。
**Test Evidence**: Logic: test file at `godot/tests/unit/mounting-state-machine/state-model-and-core-predicates_test.gd`
**Code Review**: Skipped (review_mode lean; 已做 godot-gdscript-specialist 引擎复核 PASS WITH NOTES 并完成小修)
