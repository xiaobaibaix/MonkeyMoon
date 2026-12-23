# Story 016: offline_structural_check 离线结构检查

> **Epic**: 挂载状态机
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: — (set by /dev-story when implementation begins)

## Context

**GDD**: `design/gdd/mounting-state-machine.md`
**Requirement**: `TR-mounting-fsm-026`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0004: Level Content Pipeline, Strict Parsing and Offline Validation
**Governing ADRs**: ADR-0004 (primary), ADR-0003, ADR-0001
**ADR Decision Summary**: 离线搜索只复用可离线判定的规则：`offline_structural_check(level, edges, parent_key, piece_key, piece_kind, port_spec) -> OfflineCheck{ok, reason}` 是 #5 的纯函数，只读 level/已选边/父键/待挂键与 `PortSpec`；只判 R1/R3/子数/根 grip，假设新边后从零重建森林；只返回 `NONE/NO_PORT/PORT_TAKEN/CYCLE/NOT_MOUNTED`；不读运行时状态、不调 `commit_check`/`can_pick`/`check`、不写状态、不判超载。
**ADR Version**: 2026-12-21

**Engine**: Godot 4.7.1 | **Risk**: HIGH（严格解析假设）
**Engine Notes**: 纯函数；无 Node、无 `ChainModel` 运行时实例、无时钟；只读 `level` 与 `PortSpec`。

**Control Manifest Rules (this layer)**:
- Required: `offline_structural_check` 归属 #5、纯函数；只返回 `NONE/NO_PORT/PORT_TAKEN/CYCLE/NOT_MOUNTED`；不读运行时 `used/window/state/flags`、不调运行时 `commit_check/can_pick/check`、不改 `edges`
- Forbidden: Never 让离线检查读运行时状态 / 返 `PROTECTED`/`TERMINAL`/`OVERLOAD_WARN`；Never 判超载/容量；Never 改写 `edges`
- Guardrail: 纯函数；无状态；调用方保证 `piece_key` 未用；不建运行时 `ChainModel` 全局实例

---

## Acceptance Criteria

*From GDD `design/gdd/mounting-state-machine.md`, scoped to this story:*

- [ ] **GIVEN** `level`、已选边集 `edges`、`parent_key`、`piece_key`、`piece_kind` 与 `port_spec`，**WHEN** 调 `offline_structural_check(...)`，**THEN** 返回 `OfflineCheck{ok: bool, reason: RejectReason}`，`reason` 只取 `NONE/NO_PORT/PORT_TAKEN/CYCLE/NOT_MOUNTED`；不读运行时 `used/window/state/flags`，不调 `commit_check/can_pick/check`，不改 `edges`。
- [ ] **GIVEN** 父为枝条根或已挂在 `edges` 中的 child，**WHEN** 判结构，**THEN** 父不合法（不在根/`edges` 中）→ `NOT_MOUNTED`；`port_spec` 不属于 `parent_key` 或 `accepts(piece_kind)` 为假 → `NO_PORT`；`(parent_key, port.id)` 已有边 → `PORT_TAKEN`；假设新边后沿 `edges` 上溯成环 → `CYCLE`；子数超过 `max_children(piece_kind)` 或根 `grip` 不合法 → 拒绝；否则 `ok=true`、`reason=NONE`。
- [ ] **GIVEN** 调用方传入 `piece_key` 已在 `edges` 的 child 中，**WHEN** 调 `offline_structural_check`，**THEN** 返回 `ok=false, reason=CYCLE`（同一只猴不可有第二条父边）且不改写 `edges`；`piece_key` 未用时按 R1/R3 从零重建森林，不依赖任何运行时 `ChainModel`。

---

## Implementation Notes

*Derived from ADR-0004 Implementation Guidelines:*

- 签名（ADR-0004/architecture）：`offline_structural_check(level, edges: Array[MountEdge], parent_key: String, piece_key: String, piece_kind: MonkeyKind, port_spec: PortSpec) -> OfflineCheck`；`OfflineCheck` 字段 `{ok: bool, reason: StringName}`；`edges` 元素 `MountEdge{child, parent, port}`；`parent_key` 形如 `"br:"+branch.id` / `"mn:"+pool_id`。
- 只判：R1（单父/无环）、R3（端口 accepts、父状态）、子数上限（`max_children(piece_kind)`）、根 `grip`；从零重建森林（不读运行时 `ChainModel`）。
- 返回 reason 仅 `NONE/NO_PORT/PORT_TAKEN/CYCLE/NOT_MOUNTED`；不返 `PROTECTED/TERMINAL/OVERLOAD_WARN`，不判超载/容量（`#6` 接 `ok` 后自调 `#3.evaluate_all` 剪枝）；不读 `used/window_left/state/terminal_won/break_pending/timeout_closed/input_locked`；不调运行时 `commit_check/can_pick/check`；不改 `edges`。
- 调用方保证 `piece_key` 是未用的池成员；若违反（已在 `edges` child 中）→ `ok=false, reason=CYCLE`。
- 测试 `godot/tests/unit/mounting-state-machine/offline-structural-check_test.gd`：`NONE/NO_PORT/PORT_TAKEN/CYCLE/NOT_MOUNTED` 各一例；根 `grip`/子数边界；`edges` 前后深度相等（不改写）；用 spy 断言未调运行时接口、未读运行时状态；`piece_key` 已用 → CYCLE。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 004: `commit_check` 运行时检查（离线不调它）
- Story 001: 状态模型

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `godot/tests/unit/mounting-state-machine/offline-structural-check_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: Story 001, Story 002
- Unlocks: None
