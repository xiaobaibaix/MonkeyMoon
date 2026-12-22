# Story 001: MonkeyKind 资源与六种只读图鉴

> **Epic**: 猴子数据模型与图鉴
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-22

## Context

**GDD**: `design/gdd/monkey-data-model.md`
**Requirement**: `TR-monkey-data-001`, `TR-monkey-data-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Authoritative State Ownership and Immutable Snapshots
**Governing ADRs**: ADR-0002 (primary), ADR-0003
**ADR Decision Summary**: 单一写者、拒绝零写入、公开读取返回副本或新 DTO；`MonkeyKind` 是加载后只读的 `Resource`（frozen input），运行期不可被玩法改写，只能经 catalog 读取。
**ADR Version**: 2026-12-21
**Traceability note**: TR-monkey-data-002 在 epic 的 ADR 覆盖审计中为 gap（无专门 ADR）；本 story 按 ADR-0002 的只读资源 + ADR-0003 的数据权威实现。

**Engine**: Godot 4.7.1 | **Risk**: LOW/MEDIUM
**Engine Notes**: 无 post-cutoff API；只用 GDScript 4 类、`Resource`/`@export`/`ResourceLoader` 与 `duplicate(true)`；单写者用 grep/代码审查验证（ADR-0002）。

**Control Manifest Rules (this layer)**:
- Required: 每个状态字段只有一个写者（`@export` 配置不属于状态）；公开读取返回副本（`duplicate(true)` 或新构造的 DTO，不暴露 owner 的内部 `Array`/`Dictionary` 引用）
- Forbidden: Never 让非 owner 模块给 owner 字段赋值
- Guardrail: `duplicate(true)` 只在低频边界，不进每帧

---

## Acceptance Criteria

*From GDD `design/gdd/monkey-data-model.md`, scoped to this story:*

- [x] **GIVEN** 六份 `MonkeyKind` 资源全部加载，**WHEN** 逐项读取 `weight / capacity / length / hand_anchors / tail_anchors / shear_factor`，**THEN** 与 Detailed Design 的权威表逐格相等（normal 1.0/3.0/2.0；longtail 0.8/2.0/3.5；fat 2.0/4.0/2.2；baby 0.4/1.0/1.2；twintail 1.2/3.5/2.4；spring 1.0/2.5/2.0；spring `shear_factor = 0.6`，其余 1.0），且 `max_children` 由 `hand+tail` 派生（1/2/1/1/3/1）。
- [x] **GIVEN** `twintail`，**WHEN** 读取锚点，**THEN** `hand_anchors = 1`、`tail_anchors = 2`；**GIVEN** `longtail`，**THEN** `1 / 1`；**GIVEN** `normal/fat/baby/spring`，**THEN** `tail_anchors = 0`。
- [x] **GIVEN** 六份 `MonkeyKind` 资源，**WHEN** 检查其字段与 id，**THEN** 字段只有 `id / display_name / weight / capacity / length / hand_anchors / tail_anchors / shear_factor` 与可选 `color` / `scene`（没有 `max_children` 字段、没有 `name` 字段），`id` 只取六种（normal / longtail / fat / baby / twintail / spring），且 `display_name` 是显示字符串而非 `Node.name`。

---

## Implementation Notes

*Derived from ADR-0002 Implementation Guidelines:*

- 新增 `godot/scripts/core/monkey_kind.gd`：`class_name MonkeyKind extends Resource`。`@export` 字段按 GDD 字段表：`id: StringName`、`display_name: String`、`weight: float`、`capacity: float`、`length: float`、`hand_anchors: int`、`tail_anchors: int`、`shear_factor: float`；可选 `color`、`scene`（不参与数值）。不得有 `max_children` 字段，不得把 `name` 当显示名（与 `Node.name` 混淆）。
- 六份 `.tres`：`godot/data/monkeys/normal.tres`、`longtail.tres`、`fat.tres`、`baby.tres`、`twintail.tres`、`spring.tres`（白名单路径 `res://data/monkeys/*.tres`；`godot/` 是 `res://` 物理根 — ADR-0004）。数值取 GDD Detailed Design 权威表；`spring.shear_factor=0.6`，其余 `1.0`；`baby.display_name` 用「幼崽」（切片 `monkey_catalog.gd` 里的「小猴」改掉）。
- 改 `godot/scripts/core/monkey_catalog.gd`：删掉 `_KINDS` 常量字典，改为启动时用 `load()`/`ResourceLoader` 读取六份资源并缓存；`has_kind(id) -> bool`、`get_kind(id) -> MonkeyKind`（未知 id 返回 `null` 并给结构化错误，不返回默认/半配置对象 — architecture 6.2 API 边界）、`all_ids() -> Array`、`max_children(id) -> int`（`= hand_anchors + tail_anchors`，现算不落字段）。调用方拿到的资源运行期只读，不得改写字段。
- 切片里 `MonkeyCatalog` 的字典访问（`kind.weight` 等）散在 `load_solver.gd`、`level_geometry.gd`、`level_json.gd` 等；本 story 只改 `monkey_catalog.gd` + 新增 `monkey_kind.gd` + 六份 `.tres`，调用点必须跟着改到能加载为止（保持现有行为），不要顺手改公式。
- 验证只读：grep 确认没有任何对 `MonkeyKind` 字段的赋值；`get_kind` 返回的资源不得被 `duplicate` 后写回；派生值（`w_eff`/`C_eff`/`max_children`）现算不写回（ADR-0002）。
- 测试 `godot/tests/unit/monkey-data-model/monkey-kind-resource-catalog_test.gd`（`extends GdUnitTestSuite`，参考 `godot/tests/unit/foundation/foundation_units_test.gd`）：六份资源逐项字段与 GDD 表相等；`max_children` = 1/2/1/1/3/1；锚点数 HAND/TAIL 与表一致；未知 id → `has_kind == false`、`get_kind == null`；资源未被改写。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 002: `sick` 有效值（`C_eff`/`w_eff`）与 `round1` 纪律
- Story 003: 锚点几何 F9、`max_children` 使用侧拒绝
- Story 004: F1/F4/F11 求值
- Story 008: 关卡 kind / sick 校验

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `godot/tests/unit/monkey-data-model/monkey-kind-resource-catalog_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present — `godot/tests/unit/monkey-data-model/monkey-kind-resource-catalog_test.gd` (10 `test_*` functions; `/dev-story` recorded gdUnit4 unit 13/13 passing)

---

## Dependencies

- Depends on: None
- Unlocks: Story 002, Story 003, Story 004

---

## Completion Notes
**Completed**: 2026-12-22
**Criteria**: 3/3 passing (all COVERED by unit tests)
**Deviations**: None
**Test Evidence**: Logic: test file at `godot/tests/unit/monkey-data-model/monkey-kind-resource-catalog_test.gd`
**Code Review**: Skipped (review_mode lean; user chose to skip `/code-review` for this story)
