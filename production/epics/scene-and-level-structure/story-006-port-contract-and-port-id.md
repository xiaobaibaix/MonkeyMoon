# Story 006: Port 契约与端口 ID

> **Epic**: 场景与关卡结构
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-22

## Context

**GDD**: `design/gdd/scene-and-level-structure.md`
**Requirement**: `TR-scene-level-016`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Coordinate, Port and Geometry Authority
**Governing ADRs**: ADR-0003 (primary), ADR-0004
**ADR Decision Summary**: 端口/坐标几何唯一实现：`port_id(owner_id, type) = owner_id + ":" + 枚举名`；`PortType = {HAND, TAIL_A, TAIL_B, LIFT}`；`Port` 只读记录 `{id, type, owner, anchor_pos(世界 px), normal(数据格单位朝向), accepts(kind)}`；`accepts` 真当且仅当 HAND/TAIL_A/TAIL_B 接任意 kind、LIFT 只接托举请求且不进链。
**ADR Version**: 2026-12-21
**Traceability note**: TR-scene-level-016 为 partial（ADR-0003 端口权威）；按 GDD 接口契约实现。

**Engine**: Godot 4.7.1 | **Risk**: LOW（纯数学）
**Engine Notes**: 纯 GDScript 字典/枚举；无 post-cutoff API。

**Control Manifest Rules (this layer)**:
- Required: `port_id` 全局唯一且确定（`owner_id + ":" + 枚举名`）；端口生成规则运行时与离线共用
- Forbidden: Never 在第二处重算 port_id 或锚点公式
- Guardrail: 纯函数 O(1)

---

## Acceptance Criteria

*From GDD `design/gdd/scene-and-level-structure.md`, scoped to this story:*

- [x] **GIVEN** `owner_id` 与 `PortType`，**WHEN** 调 `port_id(owner_id, type)`，**THEN** 返回 `owner_id + ":" + 枚举名`（如 `br:<branch_id>:HAND`、`mn:<pool_id>:TAIL_A`），全局唯一且确定；`PortType = {HAND, TAIL_A, TAIL_B, LIFT}`。
- [x] **GIVEN** 端口记录，**WHEN** 读取，**THEN** 只读字段 `{id, type, owner, anchor_pos: Vector2（世界 px）, normal: Vector2（数据格单位朝向，+y 上）, accepts(kind)}`；`accepts(kind)` 为真当且仅当 HAND 接任意 kind、TAIL_A/TAIL_B 接任意 kind、LIFT 只接托举请求且不进链。
- [x] **GIVEN** 枝根端口，**THEN** 按 `branch.anchor`：`tail → TAIL_A`，否则 `HAND`；无该尾锚的 kind 不生成该端口。

---

## Implementation Notes

*Derived from ADR-0003 Implementation Guidelines:*

- 在 `godot/scripts/core/level_geometry.gd` 增加 `enum PortType { HAND, TAIL_A, TAIL_B, LIFT }`（保持现有字符串 `"HAND"` 等调用点兼容）；`static func port_id(owner_id: String, type: String) -> String` = `owner_id + ":" + type`；`_make_port` 已按此生成 id，复用它。
- 给 port 字典加 `accepts`（`Callable` 或方法名）：`accepts(kind)` 对 HAND/TAIL_A/TAIL_B 恒 true（任意 kind），LIFT 仅接受托举请求且不进 hand/tail 集合。现有 `is_legal(port, child_kind_id)` 对所有 `PORT_TYPES` 恒 true — 保留兼容并让它委托 `accepts`。
- 补 `Port` 只读记录语义：运行时 `owner` 为 Object（ChainNode 或枝根）；离线 `PortSpec.owner_id` 是字符串（Story 007）。本 story 的 `port_id`/`accepts` 两种形态共用。
- 测试 `godot/tests/unit/scene-and-level-structure/port-contract-and-port-id_test.gd`：`port_id("br:b1","HAND")=="br:b1:HAND"`、`port_id("mn:p1","TAIL_A")=="mn:p1:TAIL_A"`；PortType 四值；`accepts` 表（HAND/TAIL_A/TAIL_B 对 normal/longtail/twintail 等为 true；LIFT 仅接受托举请求）；枝根端口按 anchor（`tail → TAIL_A`，否则 `HAND`）；无该尾锚的 kind 不生成该端口。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 007：`ports_at` 离线纯投影
- Story 012：`all_ports()` 运行时（含 LIFT 生成）

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `godot/tests/unit/scene-and-level-structure/port-contract-and-port-id_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present — `godot/tests/unit/scene-and-level-structure/port-contract-and-port-id_test.gd` (17 `test_*` functions; gdUnit4 unit suite passing, full suite 196/196)

---

## Dependencies

- Depends on: None
- Unlocks: Story 007, Story 009, Story 012

---

## Completion Notes
**Completed**: 2026-12-22
**Criteria**: 3/3 passing (all COVERED by unit tests)
**Deviations**: None
**Test Evidence**: Logic: test file at `godot/tests/unit/scene-and-level-structure/port-contract-and-port-id_test.gd`
**Code Review**: Skipped (review_mode lean)
