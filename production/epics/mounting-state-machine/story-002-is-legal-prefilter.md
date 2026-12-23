# Story 002: is_legal 纯结构预筛

> **Epic**: 挂载状态机
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-23

## Context

**GDD**: `design/gdd/mounting-state-machine.md`
**Requirement**: `TR-mounting-fsm-008`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Coordinate, Port and Geometry Authority
**Governing ADRs**: ADR-0003 (primary), ADR-0004, ADR-0007, ADR-0015
**ADR Decision Summary**: 端口是几何与结构的唯一权威：`is_legal(port, kind) := port.accepts(kind)` 只是纯结构预筛（HAND/TAIL 接任意 kind、`LIFT` 不接链），不读距离/迟滞/缓存；占用/容量/成环/父已挂载只归 `commit_check`。
**ADR Version**: 2026-12-21

**Engine**: Godot 4.7.1 | **Risk**: LOW（纯结构判定）
**Engine Notes**: 纯 `RefCounted`/枚举/`Callable` 判定；不建 Node、不读距离/场景。

**Control Manifest Rules (this layer)**:
- Required: `is_legal` 只查 `port.accepts(kind)`，运行时 `Port` 与离线 `PortSpec` 同形
- Forbidden: Never 在 `is_legal` 里查占用/容量/成环/距离；Never 复制第二份端口/坐标公式
- Guardrail: 纯函数 O(1)；不触发 `solve()`/`evaluate_all`

---

## Acceptance Criteria

*From GDD `design/gdd/mounting-state-machine.md`, scoped to this story:*

- [x] **GIVEN** 运行时 `Port` 或离线 `PortSpec`，**WHEN** 调 `is_legal(port, kind)`，**THEN** 返回 `port.accepts(kind)`：HAND 接任意 kind、TAIL_A/TAIL_B 接任意 kind、`PortType.LIFT` 只接托举请求且不进链。
- [x] **GIVEN** 端口已被占用、父 `child_count` 已达 `max_children`、父未挂载或会成环，**WHEN** 只调 `is_legal(port, kind)`，**THEN** 仍只按 `accepts(kind)` 返回（不判这些）；这些拒绝只由 `commit_check` 决定。

---

## Implementation Notes

*Derived from ADR-0003 Implementation Guidelines:*

- `MountingController.is_legal(port, kind) -> bool` 直接 `return port.accepts(kind)`（`LevelGeometry.port_accepts(port.type, kind)` 或 port 的 `accepts` Callable；`PortSpec.accepts(kind)` 同义）。不读占用、`child_count`、距离或 `SNAP_*`。
- 距离/迟滞常量（`SNAP_ENTER=0.6`、`SNAP_EXIT=0.8`、`DRAG_HOLD=0.15s`）归 `#4`，本系统不定义、不读取（GDD 常量表已删 `SNAP_DIST`/`DRAG_HOLD`）。
- 容量检查（`child_count(parent) >= max_children(parent.kind)`）在 Story 004 的 `commit_check` 里做；`max_children(kind)` 读 `MonkeyKind.hand_anchors + tail_anchors`（`MonkeyCatalog.max_children(kind_id)`），不硬编码。
- 测试 `godot/tests/unit/mounting-state-machine/is-legal-prefilter_test.gd`：六 kind × 端口类型 `accepts` 真值表（HAND/TAIL_A/TAIL_B 任意 kind true、`LIFT` 对链 false）；端口已占用/父已满/父未挂载/会成环时 `is_legal` 仍只看 accepts；调用前后状态快照相同（无写入）。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 003/004: `commit_check` 判序与容量/占用/成环
- Story 001: 状态模型与 `can_pick`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `godot/tests/unit/mounting-state-machine/is-legal-prefilter_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present — `godot/tests/unit/mounting-state-machine/is-legal-prefilter_test.gd` (8 `test_*` functions; `/dev-story` recorded gdUnit4 unit 28/28 in the mounting suite, full 335/335 passing)

---

## Dependencies

- Depends on: Story 001
- Unlocks: Story 003, Story 004, Story 016

---

## Completion Notes
**Completed**: 2026-12-23
**Criteria**: 2/2 passing (all COVERED by unit tests)
**Scope note**: 原第 1 条 AC「GIVEN 同上，WHEN 松手时 65 px，THEN 不建关节…」是 GDD AC2 的 #4 拖拽松手行为（距离/迟滞 `SNAP_*` 归 #4，本 story Implementation Notes 明确不实现）；已从本 story 移除，保留在 GDD，由 drag-and-snap epic 覆盖。
**Deviations**: 无 — 语义按 TR-008 原文：HAND/TAIL 端口对任意 kind（含 LIFT_REQUEST 字面）accepts=true；只有 LIFT 端口对链 kind 为 false。不委托 `LevelGeometry.is_legal`（它把 LIFT 一律拒掉）。
**Test Evidence**: Logic: test file at `godot/tests/unit/mounting-state-machine/is-legal-prefilter_test.gd`
**Code Review**: Skipped (review_mode lean)
