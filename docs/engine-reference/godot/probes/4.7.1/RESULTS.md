# Godot 4.7.1 Engine API Probes — RESULTS

**Date:** 2026-12-21 (UTC)  
**Engine:** `4.7.1.stable.official.a13da4feb` (`Engine.get_version_info()["string"]` = `4.7.1-stable (official)`)  
**Platform:** macOS, `--headless` (`DisplayServer: headless`)  
**Probe project:** `docs/engine-reference/godot/probes/4.7.1/` — self-contained, does not read the `godot/` project  
**Raw evidence:** [`results.txt`](results.txt) (latest full stdout+stderr of every run)

> Evidence only for ADR-0008. No ADR text is written here. A PASS below is a test-result verdict, not a game-feel or risk sign-off.

## How to reproduce

From the repository root:

```bash
bash docs/engine-reference/godot/probes/4.7.1/run.sh
```

`run.sh` uses `GODOT="${GODOT:-/Volumes/KingstonXS1000Media/app/Godot.app/Contents/MacOS/Godot}"`, wipes and recreates `/tmp/monkeymoon-godot-probe`, and exports `HOME=/tmp/monkeymoon-godot-probe/home` plus isolated `XDG_DATA_HOME`, `XDG_CONFIG_HOME`, `XDG_CACHE_HOME` before any Godot invocation. It runs `--version`, one `--headless --import` (creates the `.gd.uid` sidecars), then each scene with `timeout 90` and records its exit code. Set `GODOT=/path/to/Godot` to use another binary.

Recorded run: `VERSION_EXIT:0`, `IMPORT_EXIT:0`, 11/11 scene `EXIT:0`. The only stderr text is deliberate: the JSON parse-failure print from probe 06b, the failed attempt to instantiate the abstract `InputEvent` base class in probe 07, and the `NaN` stringify warning in probe 06.

Equivalent direct invocation for one scene (env values shown as in the script):

```bash
HOME=/tmp/monkeymoon-godot-probe/home \
XDG_DATA_HOME=/tmp/monkeymoon-godot-probe/home/.local/share \
XDG_CONFIG_HOME=/tmp/monkeymoon-godot-probe/home/.config \
XDG_CACHE_HOME=/tmp/monkeymoon-godot-probe/home/.cache \
"/Volumes/KingstonXS1000Media/app/Godot.app/Contents/MacOS/Godot" \
  --headless --path docs/engine-reference/godot/probes/4.7.1 res://probe_01_clock_pause.tscn
```

`project.godot` sets viewport 1080x1920, window override 540x960, stretch mode `canvas_items`, `emulate_touch_from_mouse=true`, `physics/common/physics_ticks_per_second=120`; no `physics/2d/physics_engine` override (setting reads `DEFAULT`).

## Status summary

| # | Probe question | Status | Headline finding |
|---|---|---|---|
| 1 | 120 Hz `_physics_process(delta)` + Tree pause | PASS | delta = 0.008333333 fixed; headless frames NOT wall-clock throttled to 120 Hz; pausable freezes while ALWAYS advances |
| 2 | `intersect_shape` area picking | PASS | 1 hit; exclude RID and mask mismatch each give 0; new area needs a physics step |
| 3 | `PinJoint2D` two-body constraint + release | PASS (numerical sanity only) | anchor gap ≤ 0.52 px in impulse test; release separates bodies; not a feel test |
| 4 | Runtime RigidBody2D knobs + backend name | PASS | gravity_scale 0/1/2 gives 1:2; mass affects impulse response; sleeping/can_sleep work; setting is `DEFAULT`, space state exposes GodotPhysics 2D |
| 5 | Canvas transform arithmetic | PASS | formula gives world (-160, -930); `get_global_transform_with_canvas().origin` equals visual (180, 130) |
| 6a | JSON parse / stringify measurements | PASS | measured; see 6b/6c for D1/R11 gaps |
| 6b | Does `JSON.parse_string` alone enforce GDD D1 (strict RFC 8259)? | FAIL | accepts trailing commas, raw newlines/tabs, leading zeros, `1.`, raw U+0001 |
| 6c | Is `JSON.stringify` alone a canonical R11 writer? | FAIL | alphabetical top-level sort, floats as `3.0`, no trailing newline, raw U+0001/U+001F |
| 7 | `InputEvent.device` defaults/constants | PASS (capability only) | device 0 is a valid default for touch/drag/action/joypad; keyboard=16, mouse=32, emulation=-1 |
| 8 | Built-in 2D soft-body API | PASS (inventory) | none: only `SoftBody3D`; `PhysicsServer2D` has no soft methods |
| 8b | Pure-GDScript PBD performance/visual | NOT ASSESSED | not implemented or benchmarked |

## 1. Physics clock and pause — PASS

Scene: `probe_01_clock_pause.tscn` / `.gd`. Observed:

- `ProjectSettings physics/common/physics_ticks_per_second = 120`; `Engine.physics_ticks_per_second = 120`; `Engine.max_physics_steps_per_frame = 8`; `Engine.physics_jitter_fix = 0.5`; `Engine.max_fps = 0`.
- Over 24 `_physics_process` calls: `delta_min = delta_max = delta_avg = 0.008333333`; expected 1/120 = 0.008333333.
- Headless wall time from the first to last of those 24 calls was 146501 µs → 156.996 Hz effective; idle `_process` ran 23 times (~157/s). (A previous run measured 125.8 ms / 182.8 Hz.) The headless loop runs faster than wall-clock realtime, while `delta` remains the fixed 1/120 tick. **Use frame counts, not wall time, for headless timing tests.**
- With `get_tree().paused = true`: awaited 16 `get_tree().physics_frame` signals took 137071 µs; the PAUSABLE node saw delta sum 0, the PROCESS_MODE_ALWAYS node saw delta sum 16. After `paused = false`, awaited 8 frames → pausable 8, always 8.
- So `physics_frame` still fires while paused; pausable nodes stop receiving `_physics_process`, ALWAYS nodes keep running.
- Not assessed: vsync / real window pacing, rendered frame pacing, per-device timing.

## 2. `intersect_shape` area picking — PASS

Scene: `probe_02_picking.tscn`; timing follow-ups `probe_02b_ready_query.tscn`, `probe_02c_query_timing.tscn`.

Setup: `PickArea` Area2D at (0,0), collision_layer 1, `CircleShape2D` radius 45; a frozen `RigidBody2D` `BodyAt400` at (400,0), layer 1, radius 45. Query: `PhysicsShapeQueryParameters2D` with `CircleShape2D` radius 45, transform `Transform2D(0.0, center)`, `collision_mask = 1`, `collide_with_areas = true`, `collide_with_bodies = false`, called in `_physics_process` at physics frame 3. `space_state = <GodotPhysicsDirectSpaceState2D#...>` (valid, even in `_ready` per 02b).

| Query | Count | Colliders |
|---|---:|---|
| baseline at (0,0) | 1 | PickArea |
| `exclude = [PickArea.get_rid()]` | 0 | — |
| mask = 2 (mismatch) | 0 | — |
| areas-only at (400,0) (the body) | 0 | — |
| bodies-only at (400,0) | 1 | BodyAt400 |
| far away at (900,0) | 0 | — |
| centres 90 px apart (45+45), boundary touch | 1 | PickArea (inclusive) |

Hit dictionary keys: `["rid", "collider_id", "collider", "shape"]`; first baseline hit: `rid=RID(94489280512)`, `collider_id=26591888845`, `collider=PickArea`, `shape=0`.

Timing:

- 02b: immediately after `add_child` + `add_child(area)` inside `_ready` (before a physics step) → count 0; after `await get_tree().physics_frame` → 1; after `await get_tree().process_frame` → 1; second physics frame → 1. The space state is valid at once, but the new area is registered only after a physics step.
- 02c: from `_physics_process` (phys_calls=1) → 1; from `_process` at idle_calls=2 → 1; from `_process` at idle_calls=4 → 1. The query was usable from both in this probe (no "locked while flushing" error).

Recommendation: run gameplay picking in `_physics_process`, and ensure newly added areas had at least one physics step. Limit: only flat, unrotated circles with one layer were tested; no 2D transform rotation/scale, multi-layer, or collision-response case was measured.

## 3. `PinJoint2D` with two RigidBody2D — PASS (numerical sanity only)

Scene: `probe_03_pin_joint.tscn` / `.gd`. Bodies (mass 1, gravity_scale 0, linear/angular damp 0, collision layer/mask 0, can_sleep false) at A (-50,0), B (50,0). Joint added to the world node, then `joint.global_position = (0,0)`, `joint.softness = 0.0`, `motor_enabled=false`, `angular_limit_enabled=false`, and:

```gdscript
joint.node_a = joint.get_path_to(body_a)   # "../BodyA"
joint.node_b = joint.get_path_to(body_b)   # "../BodyB"
```

`get_path_to` is relative to the joint, not the scene root. Local anchors computed with `to_local`: A (50,0), B (-50,0); initial gap 0, center-to-joint 50 each.

- Rest: 30 frames → gap 0, max_gap 0.
- After B `apply_central_impulse(Vector2(0,600))`, over 120 frames: final gap 0.374929, max gap 0.491112 at frame 17; center-to-joint range 49.9999847 .. 50.0000114; ends A=(-17.52776,332.387), B=(17.52776,238.3392). After a second impulse on A, 60 frames → max gap 0.515403.
- Release: `joint.queue_free()`, await `process_frame` + `physics_frame` → in tree false, `is_instance_valid=false`. Gap at release 0.636297; an impulse then separated them to gap 145.687408 in 30 frames; no `PinJoint2D` children left.
- Properties present (ClassDB list): `softness`, `angular_limit_enabled/lower/upper`, `motor_enabled`, `motor_target_velocity`, `node_a`, `node_b`, `bias`, `disable_collision` and transforms. Only `softness=0.0` was used; **nonzero softness was not characterised**.
- This is a small isolated numerical check only; it says nothing about collision feel, hinge visuals, or gameplay tuning. Not assessed: collisions between jointed bodies, motor/limit values, other scenes/game layout.

## 4. RigidBody2D runtime knobs and 2D physics engine — PASS

Scene: `probe_04_rigidbody.tscn`.

- `physics/2d/physics_engine` descriptor: type 4, hint 2, hint_string `DEFAULT,GodotPhysics2D,Dummy`; value `DEFAULT` (`revert=DEFAULT`). `PhysicsServer2D.get_class()` returns only `PhysicsServer2D`; no active-backend-name getter found. The returned space state is `<GodotPhysicsDirectSpaceState2D#...>`, i.e. the GodotPhysics 2D implementation is in use for DEFAULT in this build.
- Settings read: `default_gravity=980.0`, `default_linear_damp=0.1`, `default_angular_damp=1.0`, `sleep_threshold_linear=2.0`, `sleep_threshold_angular=0.13962634015955`, `time_before_sleep=0.5`.
- gravity_scale set at runtime, 30 frames each (body x start differs; y is comparable): scale 0 → y 0, vy 0; scale 1 → y 29.37521, vy 234.0909; scale 2 → y 58.75042, vy 468.1819. `y0<y1<y2 = true`, exact 1:2.
- Mass: 1 vs 4; `apply_central_impulse(Vector2(600,0))`. Immediately after the call both velocities still 0; 2 physics frames later v1=599.0004, v4=149.7501 (about 4:1, slightly below 600 due to default damping). Effect is visible one tick later.
- Sleeping: defaults `sleeping=false`, `can_sleep=true`. Set `sleeping=true` at y=0.20411; after 30 frames still true and moved 0.0. Set `sleeping=false` + 10 frames → y 3.93782 (moved 3.73371).
- Auto-sleep with gravity_scale 0: the `can_sleep=true` body was asleep at physics frame 61; `can_sleep=false` body stayed awake through 240 frames. Setting `can_sleep` at runtime works. After wake + impulse the body went to pos (1704.156, 0), vel (99.58403, 0).
- Not assessed: collision response, contacts, stacking, friction, restitution, gameplay feel, cross-platform determinism.

## 5. Canvas transform arithmetic — PASS

Scene: `probe_05_canvas.tscn`; structure includes `World` Node2D + `Camera2D` (current, pos (200,-100), zoom 1), a `CanvasLayer` named `DragLayer` (layer 20, offset (50,30), follow_viewport_enabled=false), a `DragBody` Node2D child at position (130,100), and a `WorldMarker` used to check the inverse result.

Verified formula and numbers (headless):

```gdscript
world = get_viewport().get_canvas_transform().affine_inverse() * drag_layer.get_final_transform() * drag_body.position
# canvas_transform = X(1,0) Y(0,1) O(340,1060); its inverse has O(-340,-1060)
# layer final        = X(1,0) Y(0,1) O(50,30)
# (50,30) transform applied to (130,100) -> visual (180,130)
# world = (-160,-930)
```

- Cross-check: analytic camera inverse `camera_pos + (visual - viewport_center)/zoom` = (-160,-930); `WorldMarker` placed at that computed world position has `get_global_transform_with_canvas().origin == (180,130)` and `canvas_transform * position == (180,130)`.
- `DragBody.get_global_transform_with_canvas().origin` = (180,130) (equals visual); `DragBody.global_position` = (130,100) in drag-layer space (it does **not** include the CanvasLayer offset or camera).
- Headless initial `window.size=(64,64)` even though project override is 540x960; visible rect 1080x1920, content_scale_size (1080,1920), `viewport.get_final_transform()` = scale(0.033333). After `win.size = Vector2i(540,960)` + 2 process frames: window 540x960, visible rect still 1080x1920, `get_final_transform()` scale (0.5,0.5), while canvas_transform, layer final transform, and the formula result stay unchanged. The formula is in 1080x1920 viewport units, independent of window content scale.
- `get_screen_transform().origin` remained (180,130) both before and after the content-scale change, and `screen == visual*0.5` was false. **Do not use `get_screen_transform()` to derive world coords** in this setup; use the formula above.
- Not assessed: actual pointer events on a display, physics interpolation, subviewport canvases, scaled/rotated cameras, other stretch modes.

## 6. JSON behavior vs GDD D1 (strict RFC 8259) and R11 (canonical writer)

Scenes: `probe_06_json.tscn`, `probe_06b_json_edges.tscn`. Measured API signatures: `JSON.parse_string(json_string)`; `JSON.stringify(data, indent="", sort_keys=true, full_precision=false)`.

### 6a. Parsing facts — PASS (measurement)

- Duplicate keys: **last wins**, no error. `{"a":1,"a":2}` → a=2.0; a third duplicate → 3.0; nested duplicates also last-wins.
- All JSON numbers arrive as GDScript `float` (TYPE_FLOAT): `3` → 3.0, `1e3` → 1000.0, `-0` → 0.0, `9007199254740993` → 9007199254740992.0 (precision loss over 2^53). `1e400` parses OK to `inf`, `1e-400` to 0.0 — no range error.
- `null` → TYPE_NIL; top-level `true`, string, number and array all accepted. `\u4e2d` → 中, surrogate pair → 😀, unescaped slash accepted.
- Rejected with err=43 (Parse error): line/block comments, single quotes, unquoted key, trailing garbage, two top-level values, missing colon, BOM-prefixed input, empty input, `+1`, `.5`, NaN/Infinity literals, truncated tokens. Message examples: `Unexpected character`, `Expected 'EOF'`, `Expected key`, `Expected ':'`.
- **Accepted although RFC 8259 forbids them:** trailing comma in object/array; raw newline, tab or CR inside a string; leading zeros (`01`→1.0, `-01`→-1.0, `00`→0.0, `00.5`→0.5); `1.`→1.0; raw U+0001 inside a string. See results.txt lines 201, 216, 218, 225 and the 06b grammar samples.
- `JSON.parse_string` returns null both for valid `null` and for a parse failure (and prints `ERROR: Parse JSON failed...` on failure). Use `JSON.new().parse(text)` and check `err`; do not use `parse_string(...) == null` as an error test. Also observed: after reusing a JSON instance, `data` / `get_error_message()` can be stale after an earlier call — rely on the returned error code.

**D1 verdict: FAIL if the design relies on the built-in parser alone.** Godot 4.7.1 `JSON.parse_string` is not a strict RFC 8259 validator. A strict pre-validator (or a strict JSON parser) is required; comments and trailing commas are only part of the gap.

### 6b. Stringify facts — PASS (measurement)

- Default: compact (no indent), **sort_keys=true** recursively (alphabetical / Unicode codepoint order: observed A,Z,a,aa,b,é,中,😀 = UTF-8 byte order); `sort_keys=false` preserves insertion order; arrays keep order. `indent="  "` produces 2-space multiline; default is no indentation. Output has **no trailing newline and no BOM**.
- Numbers: a GDScript float is written `3.0` (not `3`), 1000.0 → `1000.0`; integer-typed 3 → `3`. With default `full_precision=false`: 0.1+0.2 → `0.3` (lossy), 1/3 → `0.333333333333333`; with `true`: `0.30000000000000004`, `0.3333333333333333`. Large/small values are written as long decimals by default (1e20 → `100000000000000000000.0`; 1e-7 → `0.0000001`; full precision uses `1e+20` / `1e-07`). After parse, `3` → 3.0 → stringify `3.0`, so R11 "3 not 3.0" cannot be met directly.
- `NaN` is replaced by `null` with a WARNING (`core/io/json.cpp:86`); ±INF become `1e99999` / `-1e99999`. Both precisions same.
- Escaping: quote, backslash, newline, tab work; unicode/emoji stay raw UTF-8; slash raw. **Control U+0001 is emitted as a raw byte 0x01** (`utf8_hex=220122` for the quoted string) and U+001F also raw (`221f22`). U+0008/U+000C/U+000A/U+000D/U+0009 use `\b`, `\f`, `\n`, `\r`, `\t`. Re-parsing that output was accepted by Godot, but it is invalid RFC 8259.
- `JSON.stringify` with sorted keys is stable byte-for-byte twice, and whitespace variants of the same input compare equal. But it cannot produce the R11 canonical form:
  - R11 requires a fixed top-level key order (`schema_version`, `id`, `act`, ...); `sort_keys=true` puts example keys as `{"act":1,"id":"x","schema_version":1,"title":"t"}`. Top-level and nested cannot both be handled by this flag.
  - R11 wants 2-space indent, LF, no BOM, a single trailing newline, shortest-roundtrip numbers (`3` not `3.0`), nested keys sorted; `JSON.stringify` lacks the trailing newline, is lossy at default precision, writes floats with `.0`, and does not escape raw C0 controls.
  - R11 unknown top-level keys go after the last known key; this needs a custom writer anyway.

**R11 verdict: FAIL if the design relies on `JSON.stringify`.** A custom canonical serializer (plus a strict validation gate) is required. Not implemented in this probe.

### GDD wording used for the verdict

From `design/gdd/level-data-and-validation.md`: D1 (line 106) = strict RFC 8259, comments/trailing commas must fail; R11 (lines 184–195) = fixed top-level order `schema_version, id, act, index, title, teaches, branches, pool, moon_type, moon_pos, moon_radius, water_y, wind, env, tutorial, par, optimal, fixture, solution, assert`; unknown top-level keys appended after the known ones in their original order; missing optional keys omitted; nested object keys sorted by UTF-8 codepoint; arrays preserve order; standard JSON (double quotes, no comments, 2-space indent, LF, no BOM, single trailing newline); shortest round-trip numbers; same input `--write` twice must be byte-identical (AC12). Line 265 requires a BOM be stripped before parsing (Godot JSON itself rejects BOM).

## 7. `InputEvent.device` in 4.7.1 — PASS (capability check only)

Scene: `probe_07_input_device.tscn`.

| Event type (default instance) | default `device` |
|---|---:|
| `InputEventScreenTouch` | 0 |
| `InputEventScreenDrag` | 0 |
| `InputEventAction` | 0 |
| `InputEventJoypadButton` | 0 |
| `InputEventKey` | 16 |
| `InputEventMouseButton` | 32 |
| `InputEventMouseMotion` | 32 |

Integer constants: `InputEvent.DEVICE_ID_EMULATION = -1`, `DEVICE_ID_KEYBOARD = 16`, `DEVICE_ID_MOUSE = 32` (also present in `ClassDB.class_get_integer_constant_list("InputEvent")`). Setting `device = 0`, `7`, or `-1` on a ScreenTouch was accepted and read it. `device == 0` must not be used as "unset": touch/drag/action/joypad default to 0. Use `DEVICE_ID_EMULATION` when checking emulated input. `emulate_touch_from_mouse` is true in this project. Attempting to instantiate the abstract `InputEvent` base class logs an error and returns null; test sample only.

Not assessed: real touch/mouse/key propagation, screen-touch emulation behavior, whether real events actually carry these default values, input mapping. Do not treat this as a full input test.

## 8. Built-in 2D soft body — PASS (inventory)

Scene: `probe_08_softbody_api.tscn`.

- `ClassDB.get_class_list()` has 1054 classes. Classes whose name contains `soft`: only `SoftBody3D`. `SoftBody2D` does not exist. `SpringBoneSimulator2D` does not exist; `SpringBoneSimulator3D` does. `DampedSpringJoint2D` is a spring joint, not a soft body. No class name contains `pbd`.
- `PhysicsServer2D` (181 own methods) has no method with `soft` in its name; `class_has_method("PhysicsServer2D", "soft_body_create")` = false. `PhysicsServer3D` has 39 soft methods (e.g. `soft_body_create`), 3D only. There is no built-in 2D soft-body solver/API in Godot 4.7.1.
- A pure-GDScript PBD presentation layer would be user code; it was not implemented or benchmarked here. Performance and visual result: **NOT ASSESSED**. Do not present PBD as an engine feature.

## Limits and explicitly NOT ASSESSED

- No rendering/window/vsync, real input pipeline, Android/Web, export templates, or cross-platform determinism.
- No collision feel, friction/restitution, stacking, joint feel, nonzero softness, motor/limits, or collisions between joint-linked bodies.
- No PBD solver, performance, memory, or visual quality.
- No actual level data / schema validation run; only representative JSON edge cases.
- No strict validator or canonical serializer implemented — only shown necessary by the measured behavior.
- No editor GUI, no Godot project integration tests (the probe project is independent).

## Exact facts usable in ADR-0008

1. Verified locally on Godot `4.7.1.stable.official.a13da4feb`, macOS headless (`DisplayServer= headless`). `project.godot`: 120 physics ticks, 1080x1920, override 540x960, `canvas_items`.
2. At 120 ticks, `_physics_process(delta)` delta is 0.008333333 = 1/120. Headless does not throttle to wall-clock 120 Hz (24 physics frames took 146.5 ms → 157 Hz; earlier 125.8 ms → 183 Hz). Tests must await a number of `physics_frame`s / process steps, not elapsed seconds. Tree pause: awaiting 16 physics frames while paused advances ALWAYS nodes 16 but PAUSABLE nodes 0; after unpause 8 frames advance both by 8.
3. Picking: Area2D on layer 1 with `CircleShape2D` radius 45, query `CircleShape2D` radius 45, mask 1, `collide_with_areas=true`, `collide_with_bodies=false` gives 1 hit; `exclude=[area.get_rid()]` → 0; mask 2 → 0. Query works in `_physics_process`; works from `_process` in the probe too; a newly add_child-ed area is counted only after one physics step (0 → 1). Boundary-touching circles 90 px apart are a hit. Result hit dict has `rid`, `collider_id`, `collider`, `shape`.
4. `PinJoint2D`: add joint to tree, set `joint.global_position = anchor_world`; set `node_a = joint.get_path_to(body_a)`, `node_b = joint.get_path_to(body_b)` (relative to the joint); `softness=0.0` exists and was used. In the 2-body isolated test, max anchor gap was 0.49 px (first impulse, 120 frames) and 0.52 px (second); bodies swung about the anchor (center-to-anchor 50 ± 0.00002). `queue_free()` then one process + one physics frame → removed (`is_instance_valid=false`), and a later impulse separated bodies to gap 145.69 px. Numerical sanity only; no feel proof.
5. Physics backend: `physics/2d/physics_engine = DEFAULT`; hint allows `DEFAULT,GodotPhysics2D,Dummy`; space state is `GodotPhysicsDirectSpaceState2D`; there is no dedicated getter name beyond the setting. `gravity_scale` 0/1/2 gave y 0 / 29.37521 / 58.75042; mass 1 vs 4 with central impulse 600 gave v 599.0004 vs 149.7501 two physics frames later; `sleeping` true froze the body, false resumed; auto-sleep occurred at physics frame 61 for can_sleep=true and `can_sleep=false` stayed awake 240 frames.
6. Canvas: `canvas_transform` = X(1,0) Y(0,1) O(340,1060); `CanvasLayer.get_final_transform()` = translate(50,30); `DragBody.position`=(130,100) → visual (180,130) → world = `canvas_transform.affine_inverse() * layer.get_final_transform() * drag_body.position` = (-160,-930). `get_global_transform_with_canvas().origin`=(180,130) matches. Headless window starts 64x64; after setting 540x960, `viewport.get_final_transform()` is scale 0.5 but the formula and canvas/layer transforms do not change. `get_screen_transform().origin` stayed (180,130) and did not include the 0.5 content scale — do not use it for world inversion.
7. JSON: `JSON.parse_string` accepts trailing commas, raw newline/tab/CR in strings, leading zeros, `1.`, raw U+0001; duplicate keys last-wins; all numbers are floats; 9007199254740993 → 9007199254740992.0; 1e400 → inf; null and parse failure both return null. `JSON.stringify` default sorts keys alphabetically (breaks fixed R11 top-level order), outputs 3.0 for numbers parsed from 3, drops default float precision, adds no trailing newline, and emits U+0001/U+001F raw (invalid RFC 8259). Therefore the Godot JSON built-ins **cannot by themselves satisfy D1 or R11**; need a strict validator/pre-scan and a custom canonical serializer.
8. `InputEvent.device`: ScreenTouch/ScreenDrag/Action/JoypadButton default 0; Key default 16 (`DEVICE_ID_KEYBOARD`); MouseButton/MouseMotion default 32 (`DEVICE_ID_MOUSE`); `DEVICE_ID_EMULATION=-1`. Treat 0 as a valid device, not a sentinel; check `DEVICE_ID_EMULATION` explicitly. No real input pipeline test was done.
9. No built-in 2D soft body in 4.7.1: only `SoftBody3D`; `PhysicsServer2D` has no soft-based methods. Custom GDScript PBD is allowed only as custom code; its performance/visual quality is NOT ASSESSED.

## Files

- `project.godot` — probe settings (120 ticks, 1080x1920, override, canvas_items, emulate_touch_from_mouse).
- `run.sh` — repeatable isolated runner; writes `results.txt`.
- `results.txt` — latest raw stdout/stderr, all exit codes.
- `RESULTS.md` — this file.
- `probe_01_clock_pause.{gd,tscn}`, `probe_02_picking.{gd,tscn}`, `probe_02b_ready_query.{gd,tscn}`, `probe_02c_query_timing.{gd,tscn}`, `probe_03_pin_joint.{gd,tscn}`, `probe_04_rigidbody.{gd,tscn}`, `probe_05_canvas.{gd,tscn}`, `probe_06_json.{gd,tscn}`, `probe_06b_json_edges.{gd,tscn}`, `probe_07_input_device.{gd,tscn}`, `probe_08_softbody_api.{gd,tscn}` — one script and one minimal wrapper scene per probe.
- `probe_*.gd.uid` — generated by the one-shot `--import`; leave in place (do not hand-edit).
- `.gitignore` — ignores `.godot/`.