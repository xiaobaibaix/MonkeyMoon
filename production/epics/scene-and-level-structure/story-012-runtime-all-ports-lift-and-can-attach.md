# Story 012: 运行时 all_ports()、LIFT 与 can_attach

> **Epic**: 场景与关卡结构
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-22

## Context

**GDD**: `design/gdd/scene-and-level-structure.md`
**Requirement**: `TR-scene-level-017`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Coordinate, Port and Geometry Authority
**Governing ADRs**: ADR-0003 (primary), ADR-0007
**ADR Decision Summary**: `all_ports()` 返回当前场景所有端口（含已占用/暂时非法者，可用性归 #5.commit_check）；每个可挂载 ChainNode 1 个 HAND + 按 kind 的 TAIL_A/TAIL_B；枝根按 anchor 1 个；对每个 `#5.can_support(T)` 为真的目标关节另生成 1 个 `PortType.LIFT`（`owner=T.child_node`、`anchor_pos=Vector2(lift_anchor.x,−lift_anchor.y)×100`、`normal=dir_to_parent`，不进 hand/tail 集合）；`can_attach` 只是 `port.accepts(piece.kind)` 的结构预筛。
**ADR Version**: 2026-12-21
**Traceability note**: TR-scene-level-017 为 partial（ADR-0003 端口权威）；按 GDD 接口契约实现。

**Engine**: Godot 4.7.1 | **Risk**: HIGH（场景/物理假设）
**Engine Notes**: 节点 `Node2D`/`Area2D`；`owner` 为 Object；无 post-cutoff 依赖。

**Control Manifest Rules (this layer)**:
- Required: 端口生成规则运行时与离线 `ports_at` 共用同一 `port_id`；`all_ports()` 含已占用/暂时非法者
- Forbidden: Never 在 `all_ports()` 里做可用性判定/写状态；Never 让 LIFT 进 hand/tail 集合
- Guardrail: O(端口数) 扫描；重建只在托举成功/端口变化时

---

## Acceptance Criteria

*From GDD `design/gdd/scene-and-level-structure.md`, scoped to this story:*

- [x] **GIVEN** normal/longtail/twintail 的运行时场景，**WHEN** `all_ports()`，**THEN** 端口数分别为 hand+tail 槽位（1/2/3），每个 branch 按 anchor 生成 1 个；无该尾锚的 kind 不生成；含已占用/暂时非法的端口（可用性归 #5.commit_check）。
- [x] **GIVEN** 某目标关节 `#5.can_support(T)` 为真，**THEN** 另生成 1 个 `PortType.LIFT`：`owner = T.child_node`、`anchor_pos = Vector2(lift_anchor.x, −lift_anchor.y)×100`、`normal = dir_to_parent`，只参与 `DragMode.SUPPORT` 吸附候选、不进 hand/tail 集合；托举成功新增 S 后重建端口集合。
- [x] **GIVEN** `can_attach(parent, piece, port)`，**THEN** 它只是 `port.accepts(piece.kind)` 的结构预筛（最终合法性 #5.commit_check）；每个端口 `accepts(kind)` 与 `can_attach` 一致；`port.anchor_pos` 来自 #2 锚点解算的 world px、`owner` 可反查节点。

---

## Implementation Notes

*Derived from ADR-0003 Implementation Guidelines:*

- 运行时 `all_ports()` 归 `LevelView`：给每个可挂载 `ChainNode` 生成 1 个 HAND、按 kind 生成 TAIL_A/TAIL_B；每个枝根 1 个（anchor: tail→TAIL_A 否则 HAND）；端口 `owner` 为实际 Node（ChainNode 或枝根节点），`anchor_pos` 世界 px 来自 #2 锚点解算，`normal` 数据格单位朝向；`accepts(kind)` 与 `can_attach(parent, piece, port)` 一致（`can_attach` 只是 `port.accepts(piece.kind)` 结构预筛）。
- `all_ports()` 返回当前场景所有端口（含已占用/暂时非法者，可用性归 #5.commit_check）；对每个 `#5.can_support(T)` 为真的目标关节另生成 1 个 `PortType.LIFT`：`owner = T.child_node`、`anchor_pos = Vector2(lift_anchor.x, −lift_anchor.y)×100`、`normal = dir_to_parent`，仅参与 `DragMode.SUPPORT` 吸附候选、不进 hand/tail 集合；托举成功新增 S 后重建端口集合。
- 注意：当前切片没有生产 `ChainNode` 节点类（`attempt_runtime` 是数据模型）；本 story 需在 `presentation/` 建最小 `ChainNode` 节点（Node2D，可被 `all_ports` 引用）或在 `LevelView` 里以 `MonkeyView`（Node2D）作为 owner。按 GDD：`owner` 可反查节点（ChainNode 或枝根）。不实现 `#5.can_support` 的完整判定 — 用可注入判定（`_can_support` 回调/字典 `joints`）或 `set_supporter_eligibility` 接口；测试注入即可。
- 与 `ports_at` 同 placement 逐项相等（`id`/`type`/锚点/`accepts`）——写测试对比。
- 测试 `godot/tests/integration/scene-and-level-structure/runtime-all-ports-lift-and-can-attach_test.gd`：实例化 Level + bind + 放 3 kind（normal/longtail/twintail）→ `all_ports()` 数量 = hand+tail 槽位（1/2/3）+ 枝数；`accepts` 与 `can_attach` 一致；`owner` 可反查节点；LIFT 端口生成规则与 `anchor_pos`/`normal`；LIFT 不进 hand/tail 集合。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 006/007：端口契约与 `ports_at`
- Story 008：场景骨架
- Story 013：拾取与 RID 表

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- `godot/tests/integration/scene-and-level-structure/runtime-all-ports-lift-and-can-attach_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present and passing (12/12 target; full 298/298, 26 suites, 2026-12-22)

---

## Dependencies

- Depends on: Story 006, Story 007, Story 008
- Unlocks: None

---

## Completion Notes
**Completed**: 2026-12-22
**Criteria**: 3/3 passing (COVERED by integration tests)
**Deviations**: No production ChainNode exists yet — LevelView exposes set_runtime_monkeys / set_runtime_joints / set_can_support / refresh_ports, uses MonkeyView (Node2D) as runtime owner and lazily creates a minimal Node2D BranchRoot_<id> placeholder for branch ports (to be replaced by #8 branch roots / #5 ChainNode). can_support is an injected predicate (joint dict {child_node, pool_id, center_grid, parent_anchor}); no #5 can_support body. LIFT ports are type LIFT, not in PORT_TYPES, is_legal false for chained kinds, accepts only LIFT_REQUEST. DragMode.SUPPORT integration is out of scope (no drag mode in code yet).
**Test Evidence**: Integration: test file at `godot/tests/integration/scene-and-level-structure/runtime-all-ports-lift-and-can-attach_test.gd` (12 cases; full 298/298)
**Code Review**: Skipped (review_mode lean)