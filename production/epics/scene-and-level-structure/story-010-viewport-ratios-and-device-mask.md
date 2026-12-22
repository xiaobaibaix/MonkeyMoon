# Story 010: 视口比例、可玩带与 DeviceMask

> **Epic**: 场景与关卡结构
> **Status**: Complete
> **Layer**: Foundation
> **Type**: UI
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-22

## Context

**GDD**: `design/gdd/scene-and-level-structure.md`
**Requirement**: `TR-scene-level-002`, `TR-scene-level-004`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Scene Composition, Input Routing and Presentation Boundary
**Governing ADRs**: ADR-0007 (primary), ADR-0003
**ADR Decision Summary**: 设计基准视口 10.8×19.2 格（`canvas_items+expand`），宽固定 10.8 格；只支持 9:16 ≤ 宽高比 ≤ 9:20 竖屏；9:19.5/9:20 只放宽可见高与可玩带上界、不裁内容；更宽（4:3、3:2、横屏）一律 `UI/DeviceMask` 全屏遮罩并阻断玩法输入。
**ADR Version**: 2026-12-21
**Traceability note**: TR-scene-level-002 covered；TR-004 为 gap（无专门 ADR）——按 ADR-0007 的视口/遮罩与 GDD F4 实现。

**Engine**: Godot 4.7.1 | **Risk**: HIGH（真实窗口/宽高比假设）
**Engine Notes**: `get_viewport().get_visible_rect()` / `size_changed` / `Control.mouse_filter` 可用；真实窗口行为 NOT ASSESSED。

**Control Manifest Rules (this layer)**:
- Required: `UI/DeviceMask` 最上层全屏；modal 阻断在 controller（本 story 只提供表现层 + 只读 `is_device_blocked()`）；`UILayer/UI` 是唯一 Control 根（`mouse_filter=IGNORE`）
- Forbidden: Never 靠全屏 `mouse_filter` 替代 controller gate；Never 做宽屏裁剪或承诺部分可玩
- Guardrail: 视口变化时才重算；不在每帧查询

---

## Acceptance Criteria

*From GDD `design/gdd/scene-and-level-structure.md`, scoped to this story:*

- [x] **GIVEN** 三档竖屏 `9:16 / 9:19.5 / 9:20`，**WHEN** headless 设窗尺寸，**THEN** 可玩带内容不裁切、水面在底上方 3.6 格、猴山贴右边（bbox 断言）；`band_height` = h_v − 5.7（9:16 → 13.5；9:19.5 → 17.7；9:20 → 18.3，h_v = 19.2 / 23.4 / 24.0）。
- [x] **GIVEN** 宽高比 > 9:16（含 4:3）的窗口，**THEN** `UI/DeviceMask` 可见并阻断玩法输入；9:16–9:20 不遮罩。
- [x] **GIVEN** 9:19.5 / 9:20，**THEN** 宽度固定 10.8 格、多出的高度填背景，可玩带上界随 `h_v` 增大，不裁切内容。

---

## Implementation Notes

*Derived from ADR-0007 Implementation Guidelines:*

- 在 `LevelView`/场景里实现视口比例响应：`get_viewport().size_changed` 时按 `h_v = get_viewport().get_visible_rect().size.y / 100.0` 重算 `cam_y`、`usable_band`、`DeviceMask`；宽高比 `> 9:16`（`w_v/h_v > 10.8/19.2 = 0.5625`，容差 EPS）→ `UI/DeviceMask` 可见（全屏、最上层）并阻断玩法输入；9:16–9:20（`0.45 ≤ ratio ≤ 0.5625`）不遮罩。
- `UI/DeviceMask` 是 `UILayer/UI` 下的 ColorRect（全屏、`mouse_filter=STOP`、默认 hidden）；project.godot 的 stretch 设置保持 `canvas_items` + `expand`（先看现配置）。
- 设备遮罩的输入阻断按 ADR-0007 由 controller gate 负责（#4/#5 尚无生产 controller）；本 story 只做表现层可见 + `LevelView.is_device_blocked() -> bool` 只读查询供未来 gate 用。
- **UI story 需要 retained screenshot**：`production/qa/evidence/` 下保存 4:3 遮罩与 9:19.5 可玩的截图（`*.png`），可用 Godot 窗口运行 + `get_viewport().get_texture().get_image().save_png()` 脚本或 Godot MCP screenshot。
- 测试 `godot/tests/integration/scene-and-level-structure/viewport-ratios-and-device-mask_test.gd`：headless 设窗口尺寸（`get_window().size` 或 `get_tree().root.size = Vector2i(...)`；若不可，用 `LevelGeometry.usable_band` 断言 + 手动调 `_on_viewport_size_changed()`）三种 9:16/9:19.5/9:20 → 可玩带不裁切、水面 3.6、猴山贴右、`DeviceMask.visible == false`；4:3 → `DeviceMask.visible == true` + `is_device_blocked() == true`。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 008：场景与 Camera2D
- Story 011：背景/水面/Reskin

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: UI
**Required evidence**:
- `godot/tests/integration/scene-and-level-structure/viewport-ratios-and-device-mask_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)
- `production/qa/evidence/viewport-ratios-and-device-mask-4x3.png` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)
- `production/qa/evidence/viewport-ratios-and-device-mask-9x19.5.png` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present — `godot/tests/integration/scene-and-level-structure/viewport-ratios-and-device-mask_test.gd` (7 `test_*` functions; 16/16 scene integration, full suite 233/233) + `production/qa/evidence/viewport-ratios-and-device-mask-4x3.png` (800×600) + `viewport-ratios-and-device-mask-9x19.5.png` (360×780)

---

## Dependencies

- Depends on: Story 008
- Unlocks: None

---

## Completion Notes
**Completed**: 2026-12-22
**Criteria**: 3/3 passing (all COVERED by integration tests + retained screenshots)
**Deviations**: AC1 band numbers corrected to F4 (h_v−5.7: 13.5 / 17.7 / 18.3 for h_v 19.2 / 23.4 / 24.0; the earlier 13.8 / 14.3 were for h_v 19.5 / 20.0). project.godot gained `window/stretch/aspect="expand"` per GDD/ADR-0007.
**Test Evidence**: UI: `godot/tests/integration/scene-and-level-structure/viewport-ratios-and-device-mask_test.gd`, `production/qa/evidence/viewport-ratios-and-device-mask-4x3.png`, `production/qa/evidence/viewport-ratios-and-device-mask-9x19.5.png`
**Code Review**: Skipped (review_mode lean)
