# Story 002: 枝条握点、包围盒与猴山/栖架矩形

> **Epic**: 场景与关卡结构
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-22

## Context

**GDD**: `design/gdd/scene-and-level-structure.md`
**Requirement**: `TR-scene-level-008`, `TR-scene-level-009`, `TR-scene-level-014`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Coordinate, Port and Geometry Authority
**Governing ADRs**: ADR-0003 (primary), ADR-0004
**ADR Decision Summary**: 枝条握点 `anchor_pos = pos + (cosθ, sinθ)·length`（`θ=deg_to_rad(angle)`）；`branch_bbox` 由 `pos` 与 `anchor_pos` 逐分量 min/max 外扩 0.1 构造；`pile_rect`/`shelf_rect` 贴屏幕边、左右镜像；比较先 `round1` 再 `EPS=1e-4`，矩形—圆用最近点距离 `< r`。
**ADR Version**: 2026-12-21
**Traceability note**: TR-scene-level-009/014 为 partial（ADR-0003 几何权威 + ADR-0004 比较口径）；按 GDD 公式落地。

**Engine**: Godot 4.7.1 | **Risk**: LOW（纯数学）
**Engine Notes**: 纯 Vector2/Rect2/float；`Rect2.intersects()` 不含边界（4.7 headless 探针已验证）；无 post-cutoff API。

**Control Manifest Rules (this layer)**:
- Required: 几何规则集中 `LevelGeometry`，下游只调用；`pile_rect`/`shelf_rect` 由 `HALF_W` 与 `water_y` 导出
- Forbidden: Never 复制第二份几何公式；`branch_bbox` 不得发校验码（`LVL_BRANCH_PILE` 已撤回）
- Guardrail: 纯函数 O(1)

---

## Acceptance Criteria

*From GDD `design/gdd/scene-and-level-structure.md`, scoped to this story:*

- [x] **GIVEN** 枝条 `pos/angle/length`，**WHEN** 按 F5 算 `anchor_pos`，**THEN** `θ = deg_to_rad(angle)`、`anchor_pos = pos + Vector2(cosθ, sinθ) × length`；负角例 `pos=(−1.8, 3.2)`、`angle=−8°`、`length=2.0` → `anchor_pos ≈ (0.1805, 2.9217)`。
- [x] **GIVEN** 任意合法枝条（含负角/向左），**WHEN** 算 `branch_bbox`，**THEN** `lo/hi` 取 `pos` 与 `anchor_pos` 逐分量 min/max 外扩 0.1 → `Rect2(lo, hi−lo)`，含 `pos` 与握点（负角例对角 `(−1.9, 2.8217)`、`(0.2805, 3.3)`）；`branch_bbox` 仅几何 QA，不得发校验码（`LVL_BRANCH_PILE` 已撤回）。
- [x] **GIVEN** `halfW = 5.4` 与 `water_y`，**WHEN** 算 `pile_rect`/`shelf_rect`，**THEN** `pile_rect = Rect2(halfW−3.2, water_y−3.6, 2.8, 3.0)`、`shelf_rect = Rect2(−halfW+0.4, water_y−3.6, 2.8, 3.0)`；左右镜像、贴边、高 3.0 格（x∈[2.2,5.0] / [−5.0,−2.2]）。
- [x] **GIVEN** 两个待比较值或矩形—圆，**WHEN** 比较，**THEN** 先 `round1` 到一位小数再 `EPS=1e-4`；`Rect2.intersects()` 不含边界（相切=不相交）；矩形—圆相交用最近点距离 `< r`，不用外接方形近似。

---

## Implementation Notes

*Derived from ADR-0003 Implementation Guidelines:*

- `level_geometry.gd` 已有 `branch_anchor_grid(branch)`（F5 已实现，含负角）；补 `branch_bbox(branch: Dictionary) -> Rect2`：`lo = Vector2(min(pos.x, anchor.x), min(pos.y, anchor.y)) - Vector2(0.1, 0.1)`、`hi = Vector2(max(pos.x, anchor.x), max(pos.y, anchor.y)) + Vector2(0.1, 0.1)`、`Rect2(lo, hi - lo)`；`pos` 用 `_as_vec2(branch.get("pos"))`，`anchor` 用 `branch_anchor_grid(branch)`；`branch_bbox` 只用于几何 QA，任何地方都不得据它发 `LVL_*`。
- 补 `pile_rect(water_y: float) -> Rect2` = `Rect2(HALF_W - 3.2, water_y - 3.6, 2.8, 3.0)`；`shelf_rect(water_y: float) -> Rect2` = `Rect2(-HALF_W + 0.4, water_y - 3.6, 2.8, 3.0)`。用 `HALF_W := 5.4`（= 10.8/2）。
- 比较口径（TR-014）：`Units.round1` 已在 `godot/scripts/foundation/units.gd`（`ROUND_EPS=1e-6`）；本 story 只新增 `EPS := 1e-4` 的几何比较 helper（`approx_eq(a, b) -> bool` 先 round1 再 `abs(a−b) ≤ EPS`；`rect_hits_circle(rect: Rect2, center: Vector2, radius: float) -> bool` 用最近点 `center.clamp(rect.position, rect.end)` 距离 `< radius`（不含边界），不得用 `rect.grow(radius).has_point(center)` 或 `Rect2.intersects` 的方形近似）。注意 GDD 的「矩形—圆相交用最近点距离 `< r`」；`Rect2.intersects()` 不含边界（相切=不相交）只用于矩形—矩形。
- 负角算例：`pos=(−1.8, 3.2)`、`angle=−8°`、`length=2.0` → `anchor ≈ (0.1805, 2.9217)`，bbox 对角 `(−1.9, 2.8217)` 与 `(0.2805, 3.3)`。
- 测试 `godot/tests/unit/scene-and-level-structure/branch-anchor-bbox-and-rects_test.gd`：F5 正/负角算例；bbox 包含 `pos` 与 `anchor_pos`、0.1 外扩；`pile_rect`/`shelf_rect` 数值（halfW=5.4, water_y=−8.8 等）；左右镜像、贴边、高 3.0；`rect_hits_circle` 最近点法（相切 false、外接方形命中但圆不命中 false）；round1+EPS 比较。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 003：段一枝条断言（`LVL_*` 码）
- Story 004：月亮断言与 `LVL_CHAIN_BAND`
- Story 008：场景节点摆放

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `godot/tests/unit/scene-and-level-structure/branch-anchor-bbox-and-rects_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present — `godot/tests/unit/scene-and-level-structure/branch-anchor-bbox-and-rects_test.gd` (19 `test_*` functions; gdUnit4 unit suite passing, full suite 170/170)

---

## Dependencies

- Depends on: None
- Unlocks: Story 003, Story 004

---

## Completion Notes
**Completed**: 2026-12-22
**Criteria**: 4/4 passing (all COVERED by unit tests)
**Deviations**: None
**Test Evidence**: Logic: test file at `godot/tests/unit/scene-and-level-structure/branch-anchor-bbox-and-rects_test.gd`
**Code Review**: Skipped (review_mode lean)
