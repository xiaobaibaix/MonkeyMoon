extends GdUnitTestSuite
## Story 014 — load-time three-state pending / loaded / rejected.
## GDD: design/gdd/scene-and-level-structure.md (TR-scene-level-010)
## ADR-0004: strict parsing + geometry validation; ADR-0007: presentation
## binding stays read-only and the scene owns every node.
##
## AC mapping:
##   AC1  a fresh LevelView starts PENDING; begin_load() stays PENDING;
##        load_level(legal level) validates, binds and returns LOADED.
##   AC2  any severity=="error" issue -> REJECTED: no bind, no node tree, no
##        _level mutation; a warning-only issue (LVL_CHAIN_BAND) does not block.
##   AC3  LOADED never regresses (begin_load/load_level/bind_level/reload);
##        REJECTED only restarts through reload() or a new instance.
##   AC4  LOADED binds WaterSurfaceView.bind_water(water_y) and, when
##        moon_type/moon_pos/moon_radius all exist, MoonView.bind_moon(...);
##        missing moon fields keep the scene default without error.
##
## The legal level comes from a real fixture through LevelJson.parse (the same
## path production loading uses) and is re-based to water_y = -8.8 so the
## binding is observable against the scene defaults (water 880 px, moon 900 px).

const LEVEL_SCENE_PATH := "res://scenes/level.tscn"
const VALID_FIXTURE := "res://data/levels/fixtures/branch_count_ok.json"
const WARNING_FIXTURE := "res://data/levels/fixtures/chain_band_fail.json"
const WATER_Y := -8.8
const PIXELS_PER_CELL := 100.0
const EPSILON := 0.0001
const PIXEL_TOLERANCE := 0.01
const VECTOR_TOLERANCE := Vector2(0.01, 0.01)


func _settle(frames: int = 2) -> void:
	for i in frames:
		await get_tree().process_frame


func _read_bytes(path: String) -> PackedByteArray:
	assert_bool(FileAccess.file_exists(path)).override_failure_message(
		"missing file: %s" % path).is_true()
	return FileAccess.get_file_as_bytes(path)


## Parses a fixture through the production runtime loader (D1-D4 + D10/D11).
func _parsed_fixture(path: String) -> Dictionary:
	var result := LevelJson.parse(_read_bytes(path), MonkeyCatalog.kind_db())
	assert_bool(bool(result.get("ok", false))).override_failure_message(
		"fixture %s did not parse: %s" % [path, String(result.get("error", ""))]).is_true()
	var level: Variant = result.get("level", {})
	assert_bool(level is Dictionary).is_true()
	return level if level is Dictionary else {}


## Complete legal level with moon fields and water_y = -8.8 (validate_geometry
## clean). The branch/moon are moved with the water line so every assertion
## table rule still holds.
func _legal_level(water_y: float = WATER_Y) -> Dictionary:
	var level := _parsed_fixture(VALID_FIXTURE)
	level["water_y"] = water_y
	level["branches"] = [{
		"id": "br1",
		"pos": Vector2(0.0, water_y + 5.0),
		"angle": 90.0,
		"length": 1.5,
		"grip": 0.0,
		"anchor": "hand",
	}]
	level["moon_type"] = "reflection"
	level["moon_pos"] = Vector2(0.0, water_y - 1.0)
	level["moon_radius"] = 0.5
	return level


## Legal level with one severity=="error" issue: empty branches ->
## LVL_BRANCH_COUNT (validate_geometry), while keeping the rest intact so the
## rejection is attributable to that one code.
func _invalid_level() -> Dictionary:
	var level := _legal_level()
	level["branches"] = []
	return level


func _instantiate_view() -> LevelView:
	var packed := load(LEVEL_SCENE_PATH) as PackedScene
	assert_object(packed).is_not_null()
	var view := packed.instantiate() as LevelView
	assert_object(view).is_not_null()
	auto_free(view)
	add_child(view)
	await _settle(2)
	return view


# ---------------------------------------------------------------------------
# AC1 — PENDING -> LOADED
# ---------------------------------------------------------------------------

func test_ac1_fresh_view_is_pending_and_legal_load_reaches_loaded() -> void:
	var view := await _instantiate_view()
	assert_int(view.load_state).is_equal(LevelView.LoadState.PENDING)
	view.begin_load()
	assert_int(view.load_state).is_equal(LevelView.LoadState.PENDING)
	var level := _legal_level()
	var state := view.load_level(level)
	assert_int(state).is_equal(LevelView.LoadState.LOADED)
	assert_int(view.load_state).is_equal(LevelView.LoadState.LOADED)
	assert_array(view.load_error_codes()).is_empty()
	# load_level ran bind_level: water line, camera pose and level data are bound.
	assert_float(view.water_y).is_equal_approx(WATER_Y, EPSILON)
	var cam := view.get_node("Camera2D") as Camera2D
	var pose := LevelGeometry.camera_pose(WATER_Y, view.view_height_cells())
	assert_vector(cam.position).is_equal_approx(pose["position"], VECTOR_TOLERANCE)
	assert_int(view.all_ports().size()).is_equal(1)


# ---------------------------------------------------------------------------
# AC2 — PENDING -> REJECTED
# ---------------------------------------------------------------------------

func test_ac2_error_level_is_rejected_without_binding_or_building_nodes() -> void:
	var view := await _instantiate_view()
	var cam := view.get_node("Camera2D") as Camera2D
	var water := view.get_node("Pond/WaterSurface") as WaterSurfaceView
	var moon := view.get_node("Moon") as MoonView
	var tree := view.get_node("Tree")
	var cam_before := cam.position
	var water_before := water.position
	var moon_before := moon.position
	var tree_children_before := tree.get_child_count()
	var level := _invalid_level()
	var state := view.load_level(level)
	assert_int(state).is_equal(LevelView.LoadState.REJECTED)
	assert_int(view.load_state).is_equal(LevelView.LoadState.REJECTED)
	# bind_level did not run: water_y stayed at its default and no pose applied.
	assert_float(view.water_y).is_equal_approx(0.0, EPSILON)
	assert_array(view.load_error_codes()).is_equal(["LVL_BRANCH_COUNT"])
	# No presentation binding either.
	assert_vector(cam.position).is_equal_approx(cam_before, VECTOR_TOLERANCE)
	assert_vector(water.position).is_equal_approx(water_before, VECTOR_TOLERANCE)
	assert_vector(moon.position).is_equal_approx(moon_before, VECTOR_TOLERANCE)
	assert_bool(moon.is_bound()).is_false()
	# No node tree was built and _level stayed empty (no partial level).
	assert_int(tree.get_child_count()).is_equal(tree_children_before)
	assert_array(view.all_ports()).is_empty()


func test_ac2_warning_only_level_is_not_rejected() -> void:
	var view := await _instantiate_view()
	var level := _parsed_fixture(WARNING_FIXTURE)
	var issues := LevelGeometry.validate_geometry(level)
	assert_array(issues).is_not_empty()
	for issue: Dictionary in issues:
		assert_str(String(issue.get("severity", ""))).is_equal("warning")
	var state := view.load_level(level)
	assert_int(state).is_equal(LevelView.LoadState.LOADED)
	assert_int(view.load_state).is_equal(LevelView.LoadState.LOADED)
	assert_array(view.load_error_codes()).is_empty()


# ---------------------------------------------------------------------------
# AC3 — LOADED never regresses; REJECTED only restarts explicitly
# ---------------------------------------------------------------------------

func test_ac3_loaded_level_never_regresses() -> void:
	var view := await _instantiate_view()
	assert_int(view.load_level(_legal_level())).is_equal(LevelView.LoadState.LOADED)
	# begin_load after LOADED is ignored.
	view.begin_load()
	assert_int(view.load_state).is_equal(LevelView.LoadState.LOADED)
	# An invalid level after LOADED cannot flip it to REJECTED.
	assert_int(view.load_level(_invalid_level())).is_equal(LevelView.LoadState.LOADED)
	assert_int(view.load_state).is_equal(LevelView.LoadState.LOADED)
	# Another legal level does not restart the state either.
	assert_int(view.load_level(_legal_level(-6.0))).is_equal(LevelView.LoadState.LOADED)
	assert_int(view.load_state).is_equal(LevelView.LoadState.LOADED)
	# bind_level is the low-level entry point and never drives load_state.
	view.bind_level(_legal_level())
	assert_int(view.load_state).is_equal(LevelView.LoadState.LOADED)
	# reload() is only for REJECTED: ignored once LOADED.
	view.reload()
	assert_int(view.load_state).is_equal(LevelView.LoadState.LOADED)
	# The first load is still the one in effect (water line locked, no rebind).
	assert_float(view.water_y).is_equal_approx(WATER_Y, EPSILON)
	assert_array(view.load_error_codes()).is_empty()


func test_ac3_rejected_only_reload_or_new_instance_can_restart() -> void:
	var view := await _instantiate_view()
	assert_int(view.load_level(_invalid_level())).is_equal(LevelView.LoadState.REJECTED)
	# Calling load_level / begin_load / bind_level on a REJECTED view cannot
	# silently restart or load the valid level.
	assert_int(view.load_level(_legal_level())).is_equal(LevelView.LoadState.REJECTED)
	assert_int(view.load_state).is_equal(LevelView.LoadState.REJECTED)
	view.begin_load()
	assert_int(view.load_state).is_equal(LevelView.LoadState.REJECTED)
	# bind_level still applies presentation (low-level compat) but must not
	# flip a REJECTED view to LOADED.
	view.bind_level(_legal_level())
	assert_int(view.load_state).is_equal(LevelView.LoadState.REJECTED)
	assert_float(view.water_y).is_equal_approx(WATER_Y, EPSILON)
	# reload() is the only in-instance restart: REJECTED -> PENDING.
	view.reload()
	assert_int(view.load_state).is_equal(LevelView.LoadState.PENDING)
	assert_array(view.load_error_codes()).is_empty()
	# PENDING -> LOADED once a legal level is loaded again.
	assert_int(view.load_level(_legal_level())).is_equal(LevelView.LoadState.LOADED)
	assert_int(view.load_state).is_equal(LevelView.LoadState.LOADED)
	# reload() is ignored from PENDING as well (only REJECTED may restart).
	var pending_view := await _instantiate_view()
	pending_view.reload()
	assert_int(pending_view.load_state).is_equal(LevelView.LoadState.PENDING)
	# A rejected view does not poison a brand-new instance.
	var rejected_view := await _instantiate_view()
	assert_int(rejected_view.load_level(_invalid_level())).is_equal(LevelView.LoadState.REJECTED)
	var fresh := await _instantiate_view()
	assert_int(fresh.load_state).is_equal(LevelView.LoadState.PENDING)
	assert_int(fresh.load_level(_legal_level())).is_equal(LevelView.LoadState.LOADED)
	assert_int(fresh.load_state).is_equal(LevelView.LoadState.LOADED)


# ---------------------------------------------------------------------------
# AC4 — presentation wiring on LOADED
# ---------------------------------------------------------------------------

func test_ac4_loaded_binds_water_surface_and_moon_from_level_data() -> void:
	var view := await _instantiate_view()
	var water := view.get_node("Pond/WaterSurface") as WaterSurfaceView
	var moon := view.get_node("Moon") as MoonView
	var level := _legal_level()
	assert_int(view.load_level(level)).is_equal(LevelView.LoadState.LOADED)
	# WaterSurfaceView.bind_water(level.water_y).
	assert_float(water.position.y).is_equal_approx(
		-WATER_Y * PIXELS_PER_CELL, PIXEL_TOLERANCE)
	var rect := water.water_world_rect()
	assert_float(rect.position.y).is_equal_approx(
		-WATER_Y * PIXELS_PER_CELL, PIXEL_TOLERANCE)
	# MoonView.bind_moon(moon_type, moon_pos, moon_radius).
	assert_bool(moon.is_bound()).is_true()
	assert_str(moon.moon_type()).is_equal(String(level["moon_type"]))
	assert_vector(moon.moon_pos_grid()).is_equal_approx(
		level["moon_pos"] as Vector2, VECTOR_TOLERANCE)
	assert_float(moon.moon_radius_cells()).is_equal_approx(
		float(level["moon_radius"]), EPSILON)
	assert_vector(moon.position).is_equal_approx(
		LevelGeometry.to_world_px(level["moon_pos"] as Vector2), VECTOR_TOLERANCE)


func test_ac4_missing_moon_fields_keep_scene_default_without_error() -> void:
	var view := await _instantiate_view()
	var water := view.get_node("Pond/WaterSurface") as WaterSurfaceView
	var moon := view.get_node("Moon") as MoonView
	var moon_before := moon.position
	var level := _legal_level()
	level.erase("moon_type")
	level.erase("moon_pos")
	level.erase("moon_radius")
	assert_int(view.load_level(level)).is_equal(LevelView.LoadState.LOADED)
	# Water still follows water_y ...
	assert_float(water.position.y).is_equal_approx(
		-WATER_Y * PIXELS_PER_CELL, PIXEL_TOLERANCE)
	# ... while the moon keeps the scene default (unbound, position unchanged).
	assert_bool(moon.is_bound()).is_false()
	assert_vector(moon.position).is_equal_approx(moon_before, VECTOR_TOLERANCE)


func test_ac4_partial_moon_fields_are_skipped_without_error() -> void:
	for missing_key: String in ["moon_type", "moon_pos", "moon_radius"]:
		var view := await _instantiate_view()
		var moon := view.get_node("Moon") as MoonView
		var moon_before := moon.position
		var level := _legal_level()
		level.erase(missing_key)
		assert_int(view.load_level(level)).is_equal(LevelView.LoadState.LOADED)
		assert_bool(moon.is_bound()).is_false()
		assert_vector(moon.position).is_equal_approx(moon_before, VECTOR_TOLERANCE)
		view.queue_free()
		await _settle()


# ---------------------------------------------------------------------------
# Compatibility — bind_level stays the unconditional low-level entry point
# ---------------------------------------------------------------------------

func test_bind_level_stays_low_level_and_does_not_drive_load_state() -> void:
	var view := await _instantiate_view()
	assert_int(view.load_state).is_equal(LevelView.LoadState.PENDING)
	# Legacy minimal dictionary (story-008 tests): water line + camera apply,
	# no moon fields -> no moon binding, and load_state is untouched.
	view.bind_level({"water_y": WATER_Y})
	assert_int(view.load_state).is_equal(LevelView.LoadState.PENDING)
	assert_float(view.water_y).is_equal_approx(WATER_Y, EPSILON)
	var cam := view.get_node("Camera2D") as Camera2D
	var pose := LevelGeometry.camera_pose(WATER_Y, view.view_height_cells())
	assert_vector(cam.position).is_equal_approx(pose["position"], VECTOR_TOLERANCE)
	var moon := view.get_node("Moon") as MoonView
	assert_bool(moon.is_bound()).is_false()
	# A full level through bind_level still applies presentation (guarded) but
	# never moves the state machine.
	var water := view.get_node("Pond/WaterSurface") as WaterSurfaceView
	view.bind_level(_legal_level())
	assert_int(view.load_state).is_equal(LevelView.LoadState.PENDING)
	assert_float(water.position.y).is_equal_approx(
		-WATER_Y * PIXELS_PER_CELL, PIXEL_TOLERANCE)
	assert_bool(moon.is_bound()).is_true()
