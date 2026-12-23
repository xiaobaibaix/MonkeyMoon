# Story 007: 断链写入、BreakEvent 与同帧多断全序

> **Epic**: 挂载状态机
> **Status**: Ready
> **Layer**: Core
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: 2026-12-22
> **Last Updated**: — (set by /dev-story when implementation begins)

## Context

**GDD**: `design/gdd/mounting-state-machine.md`
**Requirement**: `TR-mounting-fsm-018`, `TR-mounting-fsm-019`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0006: Attempt Lifecycle Gates, Win Settlement and Failure-Data Clear
**Governing ADRs**: ADR-0006 (primary), ADR-0002, ADR-0007
**ADR Decision Summary**: 入口 B 断链写入边界：收集全部 `window_left` 到 0 的候选，按 `(window_left 升序, depth 升序, String(joint.id) 升序)` 排全序只断第一个；同帧先置 `break_pending=true`，再标关节与整棵子树 `BROKEN`、发恰好一个 `BreakEvent` 给 #8 与只读 `BROKEN{joint_id, frame}` 给 #4/#7；此后冻结。
**ADR Version**: 2026-12-21

**Engine**: Godot 4.7.1 | **Risk**: LOW（状态）/ HIGH（时序假设）
**Engine Notes**: 纯 `RefCounted` 事件字典；不建 Node；事件只交 `#8`/`#4`/`#7` 的回调接口（可注入 spy）。

**Control Manifest Rules (this layer)**:
- Required: 同帧多断按三键全序只断第一个；只发一单 `BreakEvent{joint_id, child_id, cause:OVERLOAD, overload_since}`（唯一消费者 #8）与只读 `BROKEN{joint_id, frame}` 给 #4/#7
- Forbidden: Never 同帧断第二个；Never 让 #5 直接调 #8 的坠落逻辑 / 启动归位钟；Never 在 `break_pending` 置位后继续写窗口/state/used/supporter
- Guardrail: 每 tick 至多一次 `WinEvent` 候选、至多一个 `BreakEvent`；候选排序 O(候选数 log 候选数)

---

## Acceptance Criteria

*From GDD `design/gdd/mounting-state-machine.md`, scoped to this story:*

- [ ] **GIVEN** `window_left` 从 0.05 归零，**WHEN** 下一 tick，**THEN** J → BROKEN，子树脱钩，`BreakEvent` 在 1 帧内发出。
- [ ] **GIVEN** 同 tick 3 个关节同时到 0，**WHEN** 求解，**THEN** 按 `(window_left 升序, depth 升序即更靠根优先, String(joint.id) 升序)` 取全序第一个断；其余保持 STRAINING 且窗口不重置（与 R8 一致）；例外是本次有仍有效 T 失去 supporter 并执行 R8 一次性清理时，T 的 state/window 以重读 #3 的结果为准（即使 T 也在候选集中且未被选中，也不受“不重置”约束，但不构成第二次断链）。
- [ ] **GIVEN** 拖拽途中别处 BROKEN，**THEN** 取消拖拽、不产生第二次断链；位置态按 `#7 R3/R4`（节点 BROKEN 则记 Restoring，非 BROKEN 回起点）。
- [ ] **GIVEN** 同一 tick 的两个超限关节 `window_left` 与 `depth` 均相同但 `String(joint.id)` 不同，**WHEN** 收集候选排序，**THEN** id 字典序更小者先断，仅断这一个；无 id 第三键的二键排序不算通过。

---

## Implementation Notes

*Derived from ADR-0006 Implementation Guidelines:*

- 入口 B 在 `tick_windows(t)` 内：先对全部 `STRAINING` 关节按 tick 递减并收集 `window_left` 到 0 的候选（仍超载）；若 `#9.check(now_frame)` 返回 `WinEvent` → 走 Story 013 的判胜冻结（不发 BreakEvent）；否则按 `(window_left 升序, depth 升序, String(joint.id) 升序)` 排序，只取第一个。
- 选定后同帧：`break_pending = true` → 该 `Joint.state = BROKEN` → 其下整棵子树所有 `ChainNode.state = BROKEN` → 从活动承载/求值树摘除（`BROKEN` 只读记录保留到 R14，可按 `joint_id` 查询）→ 发 `BreakEvent{joint_id, child_id, cause: "OVERLOAD", overload_since}` 给 `#8`（唯一消费者）→ 发只读 `BROKEN{joint_id, frame}` 给 `#4` 与 `#7`（不交 `#8`/`#10`）。
- 其余候选保持 `STRAINING` 且窗口不重置（唯一例外见 Story 009 的 supporter 一次性清理）；`break_pending` 置位后本 tick 不再写窗口/state/used/supporter、不再发第二条事件。
- `#5` 不启动归位钟、不调 `#10.start_restore`、不调 `#8` 的坠落推进；`#4` 收到 `BROKEN` 通知后取消拖拽（AC11 的 `#4` 侧），`#5` 只发通知并保证不再产生第二次断链。
- `depth` 在关节建立时按 `parent.depth + 1` 计算（根枝握点关节 depth 按 `#1` 约定），排序用整数。
- 测试 `godot/tests/integration/mounting-state-machine/break-write-break-event-and-tick-ordering_test.gd`：窗口归零→BROKEN/子树 BROKEN/一单 BreakEvent/BROKEN 通知；3 候选三键全序只断第一个、其余窗口不重置；同窗同深按 id 字典序；BROKEN 记录保留可查；事件数量与字段（cause/overload_since）断言；`break_pending==true` 后不再写。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 009: 断链导致的 supporter 一次性清理
- Story 011: `used/decoy_used` 快照
- Story 013: 入口 B 的 `#9.check` 判胜

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- `godot/tests/integration/mounting-state-machine/break-write-break-event-and-tick-ordering_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: Story 005, Story 006
- Unlocks: Story 009, Story 011, Story 012, Story 013, Story 014, Story 015
