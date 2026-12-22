# Test Evidence: 三层静态背景、水面倒影与 Reskin

> **Story**: `production/epics/scene-and-level-structure/story-011-background-water-reskin.md`
> **Story Type**: Visual/Feel
> **Date**: 2026-12-22
> **Tester**: engine-programmer-023 (gdUnit4 integration suite + scripted windowed capture)
> **Build / Commit**: working tree on `main` (base `e261a6e`; story-011 changes uncommitted)

---

## What Was Tested

The `Level` scene (`godot/scenes/level.tscn`) background / water / moon presentation and the
reskin path, bound to a reflection-moon level (`water_y = -8.8`, `moon_type = "reflection"`,
`moon_pos = (0, -9)`, `moon_radius = 0.6`):

- **AC-1** — three static background layers (sky / far hills / reeds) under `Background`
  (z −20), no parallax, per-layer PNG ≤ 900 KB and total ≤ 2.5 MB.
- **AC-2** — the water surface spans the full design width and sits on the water line; the
  reflection moon is on the judgement circle with the 0.05-cell sink + ripple produced by
  the shader only (no node offset, no data mutation).
- **AC-3** — reskin swaps background / tree / water textures (5 textures) and leaves the
  coordinate system, camera pose and judgement circle untouched (AC-1 re-run on the alt set).

**Acceptance criteria covered**: AC-1, AC-2, AC-3

---

## Acceptance Criteria Results

| # | Criterion (from story) | Result | Notes |
|---|----------------------|--------|-------|
| AC-1 | GIVEN Background 层，THEN 3 层静态贴图（星空/远山/芦苇）、无视差；单层全屏贴图 ≤ 900 KB、合计 ≤ 2.5 MB。 | PASS | `Background` has exactly 3 children (`Sky` / `FarHills` / `Reeds`), each a `Sprite2D` placed in the scene, `z_index` 0 relative to `Background` (−20). Layer transforms unchanged after 30 frames, after switching 9:16 → 9:20 (camera moves, layers do not) and back. PNG bytes: sky 83 949, far_hills 14 179, reeds 26 086 → total 124 214 B (single ≤ 921 600 B, total ≤ 2 621 440 B). No `_process` / `_physics_process` on the reskin node. |
| AC-2 | GIVEN 水面与倒影型月亮，THEN 水面整幅宽；倒影与判定圆同屏位置、偏移由 shader 产生、不改数据。 | PASS | `Pond/WaterSurface` at world y 880 (= −water_y × 100), `Water` sprite top-left anchored, world rect x −540…540, 1080 px wide, 360 px deep; screen-space left/right edges 0 / 1080; same width at 9:20. `Moon` at world (0, 900) = `to_world_px(moon_pos)`; `Reflection` at local (0,0), scaled to radius 60 px, `Body` hidden; `sink_px` shader parameter = 5.0 (0.05 cell × 100) and `wave_amplitude_px` > 0 come from `canvas_moon_reflection.gdshader` (`VERTEX.y`); level data dictionary unchanged by binding. `water` / `real` moon types show the body and hide the reflection. |
| AC-3 | GIVEN 换皮（背景/树/水面贴图替换），THEN 坐标系与判定圆不变（重跑 AC1）。 | PASS | `BackgroundReskin.use_alternate_skin()` swaps the 3 background layers + `Tree/TrunkSprite` + `Water` to the exported `换皮*` textures (5/5). Geometry snapshot (layer transforms, water rect, moon position/scale, body/reflection visibility, camera pose, judgement-circle centre/radius, `pile_rect`, `shelf_rect`) identical before/after and after 20 further frames; `restore_default_skin()` restores the scene textures; a partial or null `reskin()` request is rejected atomically; AC-1 checks re-run on the alt set (3 layers, visible, full coverage). |

---

## Screenshots / Video

| # | Filename | What It Shows | Acceptance Criterion |
|---|----------|--------------|----------------------|
| 1 | `background-water-reskin.png` | Default skin at 9:16 (540×960 window, 1080×1920 design canvas): star field, far hills, reeds, tree trunk, full-width water starting at the water line, and the translucent reflection moon sitting on the judgement circle at the water line with shader ripple/sink. | AC-1, AC-2 |
| 2 | `background-water-reskin-alt.png` | Same scene after `BackgroundReskin.use_alternate_skin()`: dusk-purple sky, alternate hills/reeds/tree/water — geometry, water line and moon position unchanged. | AC-3 |

Capture script: `godot/.tmp/capture_story011.gd` (temporary, run windowed: `godot --path godot -s res://.tmp/capture_story011.gd`).

---

## Test Conditions

- **Game state at start**: fresh `res://scenes/level.tscn` instance; `LevelView.bind_level({water_y: -8.8, moon_type: "reflection", moon_pos: Vector2(0, -9), moon_radius: 0.6})`, then `WaterSurfaceView.bind_water(-8.8)` and `MoonView.bind_moon("reflection", Vector2(0, -9), 0.6)` (the story-011 presentation bind APIs; see Observations on wiring).
- **Platform / hardware**: macOS, Apple M4; Godot 4.7.1 stable; Compatibility renderer (OpenGL 4.1 Metal).
- **Window**: 540×960 px with `content_scale_size = 1080×1920` (9:16); 40 idle frames awaited before the first capture, 10 frames after the reskin.
- **Automated tests**: headless Godot 4.7.1 + gdUnit4 6.2.3, isolated `HOME`/XDG, run from the repo root:
  - target: `GdUnitCmdTool.gd -a res://tests/integration/scene-and-level-structure/background-water-reskin_test.gd` → **7 test cases, 0 errors, 0 failures, 0 flaky, 0 skipped, 0 orphans — PASSED** (report_116).
  - directory: `-a res://tests/integration/scene-and-level-structure` → **47/47 PASSED**.
  - full suite: `-a res://tests` → **286/286 PASSED**.
- **Screenshot capture**: windowed run (not headless), `root.get_texture().get_image().save_png(...)` after `RenderingServer.frame_post_draw`.

---

## Observations

- **Non-ASCII `@export` keys in `.tscn` must be quoted.** The five `换皮*` texture exports and the five `*节点` NodePath exports are written as `"换皮星空" = ExtResource("11_sky_alt")` in `godot/scenes/level.tscn`. With unquoted non-ASCII keys Godot's text-scene parser silently skipped them (textures loaded as `null`, `use_alternate_skin()` returned false). Quoting fixed it; the AC-3 test covers the loaded values.
- **Wiring gap (not a failure of the ACs as tested, but needs a follow-up).** `LevelView.bind_level()` (story-008, currently being modified by the story-012 owner) only reads `water_y` and applies the camera; it does not call `WaterSurfaceView.bind_water()`, `MoonView.bind_moon()` or `BackgroundReskin.use_alternate_skin()`. The story-011 tests and the capture script call these presentation bind APIs directly. Until `LevelView.bind_level()` (or the level-load story 014) calls them after a level is loaded, the running game shows the scene's default node placement: water at its authored y, moon body at its authored position/scale and no reflection. Suggested wiring (guarded — story-008 tests call `bind_level({"water_y": …})` without moon fields):
  ```gdscript
  (water_surface as WaterSurfaceView).bind_water(water_y)
  if level.has("moon_type") and level.has("moon_pos") and level.has("moon_radius"):
      (moon as MoonView).bind_moon(String(level["moon_type"]), level["moon_pos"], float(level["moon_radius"]))
  ```
  `level_view.gd` was not edited by story-011 to avoid a concurrent-edit conflict with the story-012 agent.
- Reflection appearance: alpha 0.62, sink 5 px, wave amplitude small relative to the 60 px disc at 540×960; the disc reads as a soft translucent moon on the water line in the screenshot.
- The story's `Level` scene owns every node/texture (`Background/Sky|FarHills|Reeds/Sprite`, `Tree/TrunkSprite`, `Pond/WaterSurface/Water`, `Moon/Body`, `Moon/Reflection`); no static layer is created at runtime.

---

## Sign-Off

| Role | Name | Date | Signature |
|------|------|------|-----------|
| Lead (art-director / designer) | lead | 2026-12-22 | [x] Approved — reviewed default + alt screenshots (background-water-reskin.png / -alt.png) |

**Any sign-off can be marked "Deferred — [reason]"** if the person is unavailable. Deferred sign-offs must be resolved before the story advances past the sprint review.

---

*Template: `.dsh/docs/templates/test-evidence.md`*
*Used for: Visual/Feel and UI story type evidence records*
*Location: `production/qa/evidence/[story-slug]-evidence.md`*
