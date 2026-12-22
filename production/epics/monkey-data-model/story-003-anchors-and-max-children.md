# Story 003: 静态锚点几何 F9 与下家上限 F7

> **Epic**: 猴子数据模型与图鉴
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-22

## Context

**GDD**: `design/gdd/monkey-data-model.md`
**Requirement**: `TR-monkey-data-007`, `TR-monkey-data-009`, `TR-monkey-data-015`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Coordinate, Port and Geometry Authority
**Governing ADRs**: ADR-0003 (primary), ADR-0002
**ADR Decision Summary**: `#1` 几何层是坐标/端口/几何公式的唯一宿主；`#2` 的 `MonkeyKind` 只提供 `length` 与锚点表；端口 id、`anchor_grid`、`snap_pose`、`layout_chain` 与 `ports_at` 共用同一 helper，不得另写一份。
**ADR Version**: 2026-12-21
**Traceability note**: TR-monkey-data-015 为 gap；max_children 派生与 max+1 拒绝按 GDD 规则实现（#5 执行拒绝）。

**Engine**: Godot 4.7.1 | **Risk**: LOW
**Engine Notes**: 纯数学：`Vector2` 网格↔世界换算；无 Node2D/RID/Canvas 访问；真实窗口/设备坐标仍 HIGH、未测（ADR-0003）。

**Control Manifest Rules (this layer)**:
- Required: 每个状态字段只有一个写者；公开读取返回副本
- Forbidden: Never 让非 owner 模块给 owner 字段赋值
- Guardrail: `#3 evaluate_all` ≤50 µs / `preview_ratio` ≤5 µs

---

## Acceptance Criteria

*From GDD `design/gdd/monkey-data-model.md`, scoped to this story:*

- [x] **GIVEN** `twintail` 猴体中心 `(1.0,2.0)`，**WHEN** 用 F9/`ports_at` 取端口，**THEN** HAND `anchor_pos=(100,−80)`（offset `(0,−1.2)` 朝下）、TAIL_A `(220,−200)`、TAIL_B `(−20,−200)`，对应 `normal` 为 `(0,−1)/(1,0)/(−1,0)`；孩子吸附时中心在接触点下方 `L/2`（HAND 不是孩子的上接触点）。
- [x] **GIVEN** 普通猴（上限 1）已挂 1 个下家，**WHEN** 再尝试挂第 2 个，**THEN** 被拒；**GIVEN** 长尾猴手锚已挂 1 个，**THEN** 仍可用尾锚挂第 2 个，第 3 个被拒；**GIVEN** 双尾猴，**THEN** 可挂 3 个，第 4 个被拒。
- [x] **GIVEN** 单父森林的挂载结构（双枝关为多根），**WHEN** 检查任一节点与关节，**THEN** 每个关节恰 1 个父、0..max_children 个子，不允许一个节点有两个父（DAG 已作废），且遍历拓扑安全（可按后序求子树和）。

---

## Implementation Notes

*Derived from ADR-0003 Implementation Guidelines:*

- F9 锚点偏移是 #2 的数据（`MonkeyKind.length`）；端口生成与坐标换算的唯一公式宿主是 #1 几何层 `godot/scripts/core/level_geometry.gd`（ADR-0003）。偏移：`HAND (0,−L/2)`，normal `(0,−1)`；`TAIL_A (+L/2,0)`，normal `(+1,0)`；`TAIL_B (−L/2,0)`，normal `(−1,0)`；无该尾锚的 kind 不生成端口；`anchor_pos_px = Vector2(center.x + offset.x, −(center.y + offset.y)) × 100`（center 是数据格猴体中心，+y 上；世界 px +y 下）。
- 孩子中心：`snap_pose(port, child_kind) = anchor_grid(port) − Vector2(0, child_kind.length/2)`；HAND 不是孩子上的接触点；不得把圆心与接触点混为一谈。
- 切片 `level_geometry.gd` 的 `ports_at(level, placements)` / `snap_center(port, child_kind_id)` 已按 `kind.tail`、`kind.length` 实现该偏移；迁到 `MonkeyKind`（Story 001 后 `get_kind` 返回 Resource）时 `kind.tail` → `kind.tail_anchors`、`kind.hand` → `kind.hand_anchors`；不得新增坐标数组字段（F9：不存坐标数组）。
- `max_children(kind) = hand_anchors + tail_anchors` 派生不落字段：normal 1 / longtail 2 / fat 1 / baby 1 / twintail 3 / spring 1；第 `max+1` 个下家必须被拒（#5 执行）；`ports_at` 对 twintail 给 HAND+TAIL_A+TAIL_B，longtail 给 HAND+TAIL_A，其余给 HAND。port id：`mn:<pool_id>:HAND|TAIL_A|TAIL_B`、`br:<branch_id>:HAND|TAIL_A`（ADR-0003）。
- 单父森林：每个关节恰 1 父、`0..max_children` 个子；双枝关多根；不允许双父（DAG 作废）；遍历拓扑安全（后序求子树和）；`layout_chain` 错误码含 `CYCLE`/`BAD_EDGE`/`UNKNOWN_PARENT`/`UNKNOWN_PORT`。
- 测试 `godot/tests/unit/monkey-data-model/anchors-and-max-children_test.gd`：R2（twintail center `(1.0,2.0)` → HAND `(100,−80)`、TAIL_A `(220,−200)`、TAIL_B `(−20,−200)`；normal 偏移）；R3（normal/longtail/twintail 的 max_children 与端口数；挂满后再挂第 `max+1` 个被拒）；单父森林不变量（TR-007 派生 AC）。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 001: `MonkeyKind` 资源与 `.tres`
- Story 004: F1/F4/F11 求值
- Story 008: 关卡 kind / sick 校验

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `godot/tests/unit/monkey-data-model/anchors-and-max-children_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present — `godot/tests/unit/monkey-data-model/anchors-and-max-children_test.gd` (17 `test_*` functions; `/dev-story` recorded 17/17 and full suite 70/70 passing)

---

## Dependencies

- Depends on: Story 001
- Unlocks: Story 004, Story 006

---

## Completion Notes
**Completed**: 2026-12-22
**Criteria**: 3/3 passing (all COVERED by tests; 17 test_* total)
**Deviations**: None (layout_chain 输出键改为 `mn:<pool_id>` / `br:<branch_id>` 以匹配 GDD #4 R16；ports_at 缺 kind 返回 [] 不回退估算；未改公开签名)
**Test Evidence**: test file at `godot/tests/unit/monkey-data-model/anchors-and-max-children_test.gd` (17 `test_*` functions; `/dev-story` recorded 17/17 and full suite 70/70 passing)`
**Code Review**: Skipped (review_mode lean; `/code-review` not run for this story)
