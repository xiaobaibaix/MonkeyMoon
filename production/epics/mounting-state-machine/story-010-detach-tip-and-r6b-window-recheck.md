# Story 010: detach_tip 链尖取下与 R6b 窗口重读

> **Epic**: 挂载状态机
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: L
> **Manifest Version**: 2026-12-22
> **Last Updated**: — (set by /dev-story when implementation begins)

## Context

**GDD**: `design/gdd/mounting-state-machine.md`
**Requirement**: `TR-mounting-fsm-013`, `TR-mounting-fsm-022`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Authoritative State Ownership and Immutable Snapshots
**Governing ADRs**: ADR-0002 (primary), ADR-0006, ADR-0003
**ADR Decision Summary**: `detach_tip(node_id) -> bool` 是链尖取下唯一写者：前置 `state==PRE_PLACED ∧ child_count==0 ∧ protected==false ∧ frozen==false ∧ joint_of(node) 存在非 BROKEN ∧ joint_of(node).supporter==null`，任一不满足 → false 零写入零事件；成功同帧原子删旧关节、`used−=1`、`chain_version+=1` → `#3.evaluate_all`；剩余关节按取下前旧 `Joint.state/window_left` 快照判首次超载（STABLE→新超载给完整 `window_of`；旧 STRAINING 仍超载保留旧窗口；未超载→STABLE+0）。
**ADR Version**: 2026-12-21
**Traceability note**: TR-mounting-fsm-022 在 epic 覆盖审计中为 gap（无 ADR）；按 GDD R6b 与 ADR-0002 单一写者实现。

**Engine**: Godot 4.7.1 | **Risk**: LOW（状态）/ HIGH（时序假设）
**Engine Notes**: 纯 `RefCounted` 调用；不建 Node；不读手势/`_active_index`（调用契约由 `#4`/`#7` 保证）。

**Control Manifest Rules (this layer)**:
- Required: `detach_tip` 前置六条件、失败零写入零事件；成功同帧：删旧关节、`node.state=UNPLACED`、父 `child_count−1`（归 0→`PRE_PLACED`）、`used−=1`、`chain_version+=1`→`evaluate_all`；不调 `#9.check`、不造 `BreakEvent`、不写位置态
- Forbidden: Never 用 `detach_tip` 调 `#9.check`/发 `BreakEvent`/写位置态；Never 让被托举 T 或 `supporter!=null` 的链尖取下；Never 出现 `STRAINING` 且 `window_left==0`
- Guardrail: `detach_tip` O(1) + 一次 `evaluate_all`；不扫描全图

---

## Acceptance Criteria

*From GDD `design/gdd/mounting-state-machine.md`, scoped to this story:*

- [ ] **GIVEN** 一只已挂链尖（`PRE_PLACED`、`child_count==0`、非 PROTECTED、未冻结、`used` 含它），**WHEN** 拖到空栖架槽，**THEN** `shelf_drop` 在容量/占槽校验通过后先调 `#5.detach_tip(node)` 返回 true：旧父关节删除，`used -= 1`，`chain_version += 1` 且重读 #3；节点机制态 `UNPLACED`、位置态 `Staged` 并在目标槽，`drag_origin` 清；旧端口不再被占，不调 `record_drag_canceled`、不调 `#9.check`、不发 BreakEvent。原父节点若 child_count 降到 0，其机制态从 MOUNTED 回 PRE_PLACED。
- [ ] **GIVEN** 一只已挂链尖（同上）**WHEN** 拖进 `#1 F6 pile_rect` 松手，**THEN** #4 调 `#5.detach_tip(node)`；成功后同帧调 `#7.record_detach_to_pool(node)`：位置态 `Available`、追加在 `pile_stack` 尾为栈顶，`used -= 1`、旧关节删除、不清空其他池成员；失败则回滚为取消（位置回 Mounted、无写入）。
- [ ] **GIVEN** 空栖架槽但 `drag_origin==Mounted` 的节点是诱饵、有效托举者、自身正被托举（`joint_of(node).supporter != null`）或当前 `frozen==true`，**WHEN** `shelf_drop` 调用 `detach_tip`，**THEN** 返回 false 且零写入、零事件，`shelf_drop` 返回 `INVALID_NODE`，不写槽；#4 调 `record_drag_canceled` 回拖前 `Mounted`，旧关节与 `used` 保持。任一取消路径（空白、满架、占槽、非法槽）均不得退款或移动槽位。
- [ ] **GIVEN** 取下链尖后同帧重读 #3，另有剩余关节 J 旧态为 `STABLE` 且新 `l_eff>c_eff`，**WHEN** 按 R6b 更新，**THEN** J→`STRAINING` 且 `window_left=window_of(J)` 完整初值；**GIVEN** J 旧态为 `STRAINING`、旧 `window_left=0.8s` 且仍超载，**WHEN** 更新，**THEN** 保留 `0.8s` 不重置；**GIVEN** 旧 `STRAINING` 新未超载，**THEN** `STABLE` 且窗口 0。不得出现新进入却 0 窗或 STRAINING+0。

---

## Implementation Notes

*Derived from ADR-0002 Implementation Guidelines:*

- `detach_tip(node_id) -> bool`（`#5`）：前置 `state == PRE_PLACED ∧ child_count(node)==0 ∧ protected(node)==false ∧ frozen==false ∧ joint_of(node) != null ∧ joint_of(node).state != BROKEN ∧ joint_of(node).supporter == null`；任一不满足 → `return false`，零写入零事件。
- 成功同帧原子：`T = joint_of(node)`；从 `T.parent_node.child_joints` 移除 `T` 并删除 `T`；清 `node.parent_joint`；`node.state = UNPLACED`；父 `child_count−1`，若有父且归 0 → 父 `state` 由 `MOUNTED` 回 `PRE_PLACED`（位置态仍 `Mounted`）；`used −= 1`（`decoy_used` 不变）；`chain_version += 1` → `#3.evaluate_all(chain)` 读新求值。
- 剩余关节按**取下前旧 `Joint.state`/`window_left` 快照**更新（R6b）：新读数未超载（含旧 STRAINING 恢复）→ `STABLE`、`window_left=0`；旧 `STABLE` 新超载 → `STRAINING`、`window_left=window_of(joint)`；旧 `STRAINING` 仍超载 → 保留旧 `window_left`（不重置、不新开窗、不写 `STRAINING+0`）。
- 不调 `#9.check`、不造 `BreakEvent`、不写位置态；调用方（`#7.shelf_drop` 或 `#4 R14`）保证 `node` 是当前活动拖拽节点；成功返回后由调用方写 `Staged`/槽或 `record_detach_to_pool`。`detach_tip` 失败时调用方按 `#4` 取消语义调 `record_drag_canceled`（节点非 BROKEN 回 `Mounted`）。
- 测试 `godot/tests/unit/mounting-state-machine/detach-tip-and-r6b-window-recheck_test.gd`：成功取下（旧关节删除、`used−1`、`chain_version+1`、父归 0 回 `PRE_PLACED`、旧端口可再占）；六前置条件逐一失败→false 零写入；AC32 的三种旧态分支（含 `0.8s` 保留、STABLE→STRAINING 完整初值、STRAINING→STABLE 清 0）；无 `STRAINING+0`；不调 `#9.check`/不发 BreakEvent。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 011: `used` 记账规则（本 story 只做 `used−=1` 的取下退款）
- Story 015: `reset_attempt`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `godot/tests/unit/mounting-state-machine/detach-tip-and-r6b-window-recheck_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: Story 005, Story 006
- Unlocks: Story 011, Story 015
