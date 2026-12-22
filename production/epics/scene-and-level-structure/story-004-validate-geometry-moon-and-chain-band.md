# Story 004: 段一月亮断言与 LVL_CHAIN_BAND

> **Epic**: 场景与关卡结构
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-22

## Context

**GDD**: `design/gdd/scene-and-level-structure.md`
**Requirement**: `TR-scene-level-013`, `TR-scene-level-015`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0004: Level Content Pipeline, Strict Parsing and Offline Validation
**Governing ADRs**: ADR-0004 (primary), ADR-0003
**ADR Decision Summary**: 段一月亮断言 `LVL_MOON_RADIUS/SIDE/X/UI` 与 `LVL_CHAIN_BAND` warning；`LVL_MOON_UI` 只与 `pile_rect`/`shelf_rect`/顶部 HUD 带三矩形判交（不是整条 3.0 格带）；`LVL_CHAIN_BAND` 不阻断加载。
**ADR Version**: 2026-12-21
**Traceability note**: TR-scene-level-013 为 partial（ADR-0004 管线 + GDD 断言表）；TR-015 covered by ADR-0004。

**Engine**: Godot 4.7.1 | **Risk**: HIGH（解析/校验假设）
**Engine Notes**: 纯 GDScript 运算，无 Node；矩形—圆用最近点法（`rect_hits_circle`）。

**Control Manifest Rules (this layer)**:
- Required: 段一唯一入口 `validate_geometry`；`LVL_CHAIN_BAND` 为 warning 不是 error
- Forbidden: Never 用外接方形近似或整条底部 3.0 格带判 `LVL_MOON_UI`；Never 在 `validate_geometry` 里跑可达性搜索
- Guardrail: 纯函数 O(1) 每关；不调 #6 搜索

---

## Acceptance Criteria

*From GDD `design/gdd/scene-and-level-structure.md`, scoped to this story:*

- [x] **GIVEN** `moon_pos`/`moon_radius`/`moon_type`，**WHEN** 校验，**THEN** `LVL_MOON_RADIUS`（`0.3 ≤ r ≤ 1.7`）、`LVL_MOON_X`（`|moon_pos.x| + r ≤ 4.5`）、`LVL_MOON_SIDE`（`reflection` → `moon_pos.y ≤ water_y`；`real` 或 `water` → `moon_pos.y − r ≥ water_y`）为 error。
- [x] **GIVEN** 判定圆，**WHEN** 校验，**THEN** `LVL_MOON_UI`：与 `pile_rect`、`shelf_rect`、顶部 HUD 带（基准 9:16 屏幕坐标）不相交（最近点距离 `< r`，不是外接方形，也不是整条 3.0 格带）。
- [x] **GIVEN** 池内理论最长链 `ΣL > band_height`（基准 9:16 的 `band_height = 13.5`），**WHEN** 校验，**THEN** 发 `LVL_CHAIN_BAND` warning 且不阻断加载；`ΣL ≤ band_height` 时不发。

---

## Implementation Notes

*Derived from ADR-0004 Implementation Guidelines:*

- 在 `level_geometry.gd` 的 `validate_geometry` 中追加月亮断言（4 码）与 `LVL_CHAIN_BAND` warning。月亮字段：`moon_pos`（Vector2 或 [x,y]）、`moon_radius`（float）、`moon_type`（String：`reflection` / `real` / `water`）。
- `LVL_MOON_RADIUS`：`0.3 <= moon_radius <= 1.7`；`LVL_MOON_X`：`abs(moon_pos.x) + moon_radius <= 4.5`；`LVL_MOON_SIDE`：`moon_type == "reflection"` → `moon_pos.y <= water_y`，`real` 或 `water` → `moon_pos.y - moon_radius >= water_y`（判定圆完全在水面以上）；`LVL_MOON_UI`：判定圆 `(moon_pos, moon_radius)` 与 `pile_rect(water_y)`、`shelf_rect(water_y)`、顶部 HUD 带（基准 9:16 屏幕坐标，数据格坐标 `Rect2(-HALF_W, water_y + VIEWPORT_GRID.y - 1.5, VIEWPORT_GRID.x, 1.5)`）不相交 — 用 Story 002 的 `rect_hits_circle`（最近点距离 `< r`），**不是**整条 3.0 格带、不是外接方形。
- `LVL_CHAIN_BAND`：warning（`severity = "warning"`，不是 error）；条件 `ΣL > band_height`，其中 `ΣL` 是池内理论最长链（按 GDD F8 / E14：把 `pool` 中所有猴的 `kind.length` 求和；`band_height = VIEWPORT_GRID.y - 5.7 = 13.5`）。**不阻断加载**；`ΣL <= band_height` 时不发。只算长度和，不做搜索（搜索是 #6 的事）。
- `ValidationIssue` 形状 `{code, level_id, field, message, severity}`（severity 在 Story 003 已定；若 Story 003 未含 severity，则本 story 加上并保持所有 issue 有 severity）。
- 测试 `godot/tests/unit/scene-and-level-structure/validate-geometry-moon-and-chain-band_test.gd`：每个月亮码一负例一正例（含 `real`/`water` 的 `moon_pos.y − r >= water_y` 边界、`reflection` 的 `moon_pos.y <= water_y` 边界）；`LVL_MOON_UI` 对 pile/shelf/顶部 HUD 三个矩形分别命中（含最近点法 vs 外接方形区分例）；`LVL_CHAIN_BAND` warning 且不阻断（只发 warning，不产生 error）；`ΣL == 13.5` 不发。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 003：段一枝条断言
- Story 005：13 对校验夹具
- Story 015：够月判据归属（#9）

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- `godot/tests/unit/scene-and-level-structure/validate-geometry-moon-and-chain-band_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present and passing (262/262 full suite, 2026-12-22)

---

## Dependencies

- Depends on: Story 003, Story 002
- Unlocks: Story 005

---

## Completion Notes
**Completed**: 2026-12-22
**Criteria**: 3/3 passing (COVERED by unit tests)
**Deviations**: Unknown moon_type skips LVL_MOON_SIDE without inventing a code; branches missing no longer early-returns so moon/chain-band checks still run; LVL_CHAIN_BAND uses fixed 9:16 band_height 13.5.
**Test Evidence**: Logic: test file at `godot/tests/unit/scene-and-level-structure/validate-geometry-moon-and-chain-band_test.gd` (22 cases; scene unit 113/113; full 262/262)
**Code Review**: Skipped (review_mode lean)
