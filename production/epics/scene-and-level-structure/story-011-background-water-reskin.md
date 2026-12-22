# Story 011: 三层静态背景、水面倒影与 Reskin

> **Epic**: 场景与关卡结构
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Visual/Feel
> **Estimate**: M
> **Manifest Version**: 2026-12-22
> **Last Updated**: 2026-12-22

## Context

**GDD**: `design/gdd/scene-and-level-structure.md`
**Requirement**: `TR-scene-level-020`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0007: Scene Composition, Input Routing and Presentation Boundary
**ADR Decision Summary**: 背景为 3 层静态贴图（星空/远山/芦苇），不做视差；单层全屏贴图 ≤900 KB、合计 ≤2.5 MB；水面整幅宽，倒影型月亮倒影与判定圆同屏位置、偏移由 shader 产生不改数据；Reskin 只换背景/树/水面贴图，坐标系与判定圆不变。
**ADR Version**: 2026-12-21
**Traceability note**: TR-scene-level-020 为 partial（ADR-0007 场景权威）；按 GDD Visual/Audio Requirements 落地。

**Engine**: Godot 4.7.1 | **Risk**: HIGH（渲染/真实窗口）
**Engine Notes**: Shader/TextureRect 4.7 可用；headless 不渲染，截图证据需窗口运行。

**Control Manifest Rules (this layer)**:
- Required: 场景优先：三层静态贴图与水面节点在 `.tscn` 摆好；参数走 `@export`；展示层只读，不改数据
- Forbidden: Never 做视差；Never 让倒影偏移改数据/判定圆；Never 运行时用脚本 new 静态层
- Guardrail: 静态贴图无每帧成本；单层 ≤900 KB、合计 ≤2.5 MB

---

## Acceptance Criteria

*From GDD `design/gdd/scene-and-level-structure.md`, scoped to this story:*

- [x] **GIVEN** Background 层，**THEN** 3 层静态贴图（星空/远山/芦苇）、无视差；单层全屏贴图 ≤ 900 KB、合计 ≤ 2.5 MB。
- [x] **GIVEN** 水面与倒影型月亮，**THEN** 水面整幅宽；倒影与判定圆同屏位置、偏移由 shader 产生、不改数据。
- [x] **GIVEN** 换皮（背景/树/水面贴图替换），**THEN** 坐标系与判定圆不变（重跑 AC1）。

---

## Implementation Notes

*Derived from ADR-0007 Implementation Guidelines:*

- 在 `Level` 场景的 `Background` 下放 3 个静态层（星空 / 远山 / 芦苇，`Sprite2D` 或 `TextureRect`），z 序按表（`Background` 整体 −20）；不做视差（`_process` 不移动它们）。贴图用仓库已有资源或生成占位 PNG（先看仓库是否已有美术目录；如无，放 `godot/assets/backgrounds/`）；每层全屏贴图 ≤ 900 KB、合计 ≤ 2.5 MB（文件大小可断言）。
- `Pond` / `WaterSurface`：整幅宽（x 覆盖 −HALF_W..HALF_W 或全屏宽）；倒影型月亮的倒影与判定圆同屏位置（`Moon` 下的倒影节点 / shader 偏移，不改数据）。
- `Reskin`：背景/树/水面三组贴图可整体更换（`@export var ...` 或 `reskin()` 方法），换皮后坐标与判定圆位置不变（重跑坐标断言）。
- Visual/Feel 证据：`production/qa/evidence/background-water-reskin.png`（截图）+ `production/qa/evidence/background-water-reskin-evidence.md`（按 test-evidence 模板，含 sign-off 表）。
- 测试 `godot/tests/integration/scene-and-level-structure/background-water-reskin_test.gd`（Logic/Integration 部分）：三层存在且 z/父节点正确、无视差（`position` 不随帧变化）；贴图字节大小 ≤ 预算；reskin 后 `Moon`/判定圆坐标与 `pile_rect` 不变。

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- Story 008：场景骨架
- Story 010：视口比例与 `DeviceMask`

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**:
- `godot/tests/integration/scene-and-level-structure/background-water-reskin_test.gd` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)
- `production/qa/evidence/background-water-reskin.png` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)
- `production/qa/evidence/background-water-reskin-evidence.md` — must exist and pass (`/story-done` checks that it EXISTS; pass/fail is established by `/gate-check` and `/smoke-check`, both later)

**Status**: [x] Present — `godot/tests/integration/scene-and-level-structure/background-water-reskin_test.gd` (7 `test_*` functions; 7/7 target, 47/47 scene-and-level-structure, 286/286 full suite) + `production/qa/evidence/background-water-reskin.png` (540×960) + `production/qa/evidence/background-water-reskin-alt.png` (540×960) + `production/qa/evidence/background-water-reskin-evidence.md` (sign-off: lead Approved 2026-12-22)

---

## Dependencies

- Depends on: Story 008
- Unlocks: None

---

## Completion Notes
**Completed**: 2026-12-22 
**Criteria**: 3/3 passing (all COVERED by integration tests + retained screenshots)
**Deviations**: `LevelView.bind_level()` (story-008, concurrently edited by the story-012 owner) was not changed; the presentation bind APIs (`WaterSurfaceView.bind_water`, `MoonView.bind_moon`, `BackgroundReskin.use_alternate_skin` / `reskin`) are called directly by the tests and the capture script. Wiring them into `bind_level()` / level loading remains a follow-up for the level-view / level-load story. Non-ASCII `@export` property names in `level.tscn` are quoted (`"换皮星空" = ExtResource(...)`) because Godot silently ignores unquoted non-ASCII scene keys.
**Test Evidence**: Visual/Feel: `godot/tests/integration/scene-and-level-structure/background-water-reskin_test.gd`, `production/qa/evidence/background-water-reskin.png`, `production/qa/evidence/background-water-reskin-alt.png`, `production/qa/evidence/background-water-reskin-evidence.md`
**Code Review**: Skipped (review_mode lean)
