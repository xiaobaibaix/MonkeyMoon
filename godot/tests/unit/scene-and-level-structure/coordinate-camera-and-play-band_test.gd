extends GdUnitTestSuite
## Story 001 — coordinate conversion, bottom-anchored camera and playable band.
## GDD: design/gdd/scene-and-level-structure.md (TR-scene-level-001, -003, -004)
## ADR-0003 / ADR-0007: LevelGeometry is the single host for these formulas.

const EPSILON := 0.000001
const GRID_ROUNDTRIP_EPSILON := Vector2(0.0001, 0.0001)
const PX_EPSILON := Vector2(0.001, 0.001)
const WATER_TOLERANCE := 0.01

## Acceptance grid: water_y x view height (9:16, 9:19.5, 9:20).
const WATER_YS := [-16.0, -8.8, -1.0]
const VIEW_HEIGHTS := [19.2, 19.5, 20.0]


# ---------------------------------------------------------------------------
# AC1 — F1: grid <-> world px is Vector2(x, -y) * 100, roundtrip <= 1e-4
# ---------------------------------------------------------------------------

func test_ac1_to_world_px_uses_100px_cells_and_flips_y() -> void:
	var cases: Array[Dictionary] = [
		{"grid": Vector2(0.0, 0.0), "world": Vector2(0.0, 0.0)},
		{"grid": Vector2(1.0, 2.0), "world": Vector2(100.0, -200.0)},
		{"grid": Vector2(-3.5, 4.25), "world": Vector2(-350.0, -425.0)},
		{"grid": Vector2(-0.25, -1.5), "world": Vector2(-25.0, 150.0)},
		{"grid": Vector2(12.34, -5.67), "world": Vector2(1234.0, 567.0)},
	]
	for item in cases:
		var grid: Vector2 = item["grid"]
		var expected: Vector2 = item["world"]
		assert_vector(LevelGeometry.to_world_px(grid)).is_equal_approx(expected, PX_EPSILON)


func test_ac1_to_grid_inverts_the_formula() -> void:
	assert_vector(LevelGeometry.to_grid(Vector2(100.0, -200.0))) \
		.is_equal_approx(Vector2(1.0, 2.0), GRID_ROUNDTRIP_EPSILON)
	assert_vector(LevelGeometry.to_grid(Vector2(-350.0, 425.0))) \
		.is_equal_approx(Vector2(-3.5, -4.25), GRID_ROUNDTRIP_EPSILON)
	assert_vector(LevelGeometry.to_grid(Vector2.ZERO)) \
		.is_equal_approx(Vector2.ZERO, GRID_ROUNDTRIP_EPSILON)


func test_ac1_grid_roundtrip_with_negative_and_fractional_points() -> void:
	var points: Array[Vector2] = [
		Vector2.ZERO,
		Vector2(1.0, 2.0),
		Vector2(-3.5, 4.25),
		Vector2(0.125, -0.875),
		Vector2(-12.34, 5.67),
		Vector2(-0.001, 12.345),
	]
	for point in points:
		var roundtripped := LevelGeometry.to_grid(LevelGeometry.to_world_px(point))
		assert_vector(roundtripped).is_equal_approx(point, GRID_ROUNDTRIP_EPSILON)


func test_ac1_world_px_roundtrip_stays_within_float32_precision() -> void:
	var pixels: Array[Vector2] = [
		Vector2.ZERO,
		Vector2(100.0, -200.0),
		Vector2(-350.0, 425.0),
		Vector2(-25.0, 150.0),
		Vector2(1234.5, -567.25),
	]
	for point_px in pixels:
		var roundtripped := LevelGeometry.to_world_px(LevelGeometry.to_grid(point_px))
		assert_vector(roundtripped).is_equal_approx(point_px, PX_EPSILON)


func test_ac1_legacy_aliases_match_the_canonical_conversion() -> void:
	var grid := Vector2(-3.5, 4.25)
	var px := Vector2(1234.0, 567.0)
	assert_vector(LevelGeometry.grid_to_world_px(grid)).is_equal(LevelGeometry.to_world_px(grid))
	assert_vector(LevelGeometry.world_px_to_grid(px)).is_equal(LevelGeometry.to_grid(px))


# ---------------------------------------------------------------------------
# AC2 — F2/F3: cam_y = water_y + h_v/2 - 3.6; water 3.6 cells from bottom
# ---------------------------------------------------------------------------

func test_ac2_camera_center_keeps_water_3_6_cells_from_bottom_for_nine_grid() -> void:
	for water_y in WATER_YS:
		for view_height in VIEW_HEIGHTS:
			var wy: float = water_y
			var hv: float = view_height
			var cam_y := LevelGeometry.camera_center_y(wy, hv)
			assert_float(cam_y).is_equal_approx(wy + hv / 2.0 - 3.6, EPSILON)
			# F3: water_from_bottom = h_v/2 - (cam_y - water_y) = 3.6 +/- 0.01
			var water_from_bottom := hv / 2.0 - (cam_y - wy)
			assert_float(water_from_bottom).is_equal_approx(3.6, WATER_TOLERANCE)


func test_ac2_camera_center_matches_gdd_worked_example_and_baseline_shift() -> void:
	assert_float(LevelGeometry.camera_center_y(-8.8, 19.2)).is_equal_approx(-2.8, EPSILON)
	# 9:16 baseline: h_v/2 - 3.6 = 6.0, so cam_y = water_y + 6.0 (GDD line 116).
	# NOTE: story-001's "water_y=-16 -> -7.2 / water_y=-1 -> 7.4" examples do not
	# satisfy cam_y = water_y + h_v/2 - 3.6 for any single h_v; the formula wins.
	assert_float(LevelGeometry.camera_center_y(-16.0, 19.2)).is_equal_approx(-10.0, EPSILON)
	assert_float(LevelGeometry.camera_center_y(-1.0, 19.2)).is_equal_approx(5.0, EPSILON)


func test_ac2_camera_pose_position_and_zoom_for_nine_grid() -> void:
	for water_y in WATER_YS:
		for view_height in VIEW_HEIGHTS:
			var wy: float = water_y
			var hv: float = view_height
			var pose := LevelGeometry.camera_pose(wy, hv)
			assert_bool(pose.has("cam_y")).is_true()
			assert_bool(pose.has("position")).is_true()
			assert_bool(pose.has("zoom")).is_true()
			var cam_y := float(pose["cam_y"])
			assert_float(cam_y).is_equal_approx(LevelGeometry.camera_center_y(wy, hv), EPSILON)
			assert_vector(pose["position"]).is_equal_approx(Vector2(0.0, -cam_y * 100.0), PX_EPSILON)
			assert_vector(pose["zoom"]).is_equal(Vector2.ONE)
			# Cross-check: the camera position is grid (0, cam_y) in world px.
			assert_vector(pose["position"]) \
				.is_equal_approx(LevelGeometry.to_world_px(Vector2(0.0, cam_y)), PX_EPSILON)


func test_ac2_camera_pose_is_static_within_a_level() -> void:
	# The camera neither follows, zooms nor shakes: the same inputs always
	# produce the same pose for the whole level.
	for view_height in VIEW_HEIGHTS:
		var hv: float = view_height
		var first := LevelGeometry.camera_pose(-8.8, hv)
		var second := LevelGeometry.camera_pose(-8.8, hv)
		assert_dict(second).is_equal(first)


# ---------------------------------------------------------------------------
# AC3 — F4: usable band for 9:16 / 9:19.5 / 9:20
# ---------------------------------------------------------------------------

func test_ac3_usable_band_three_view_heights_have_expected_band_height() -> void:
	var cases: Array[Dictionary] = [
		{"view_height": 19.2, "usable_bottom": -8.2, "usable_top": 5.3, "band_height": 13.5},
		{"view_height": 19.5, "usable_bottom": -8.2, "usable_top": 5.6, "band_height": 13.8},
		{"view_height": 20.0, "usable_bottom": -8.2, "usable_top": 6.1, "band_height": 14.3},
	]
	for item in cases:
		var hv: float = item["view_height"]
		var band := LevelGeometry.usable_band(-8.8, hv)
		assert_float(float(band["usable_bottom"])) \
			.is_equal_approx(float(item["usable_bottom"]), EPSILON)
		assert_float(float(band["usable_top"])) \
			.is_equal_approx(float(item["usable_top"]), EPSILON)
		assert_float(float(band["band_height"])) \
			.is_equal_approx(float(item["band_height"]), EPSILON)
		assert_float(float(band["usable_top"]) - float(band["usable_bottom"])) \
			.is_equal_approx(float(band["band_height"]), EPSILON)


func test_ac3_usable_band_formulas_hold_for_nine_grid() -> void:
	for water_y in WATER_YS:
		for view_height in VIEW_HEIGHTS:
			var wy: float = water_y
			var hv: float = view_height
			var band := LevelGeometry.usable_band(wy, hv)
			assert_bool(band.has("usable_bottom")).is_true()
			assert_bool(band.has("usable_top")).is_true()
			assert_bool(band.has("band_height")).is_true()
			assert_float(float(band["usable_bottom"])).is_equal_approx(wy + 0.6, EPSILON)
			assert_float(float(band["usable_top"])).is_equal_approx(wy + hv - 5.1, EPSILON)
			assert_float(float(band["band_height"])).is_equal_approx(hv - 5.7, EPSILON)
			assert_float(float(band["usable_top"]) - float(band["usable_bottom"])) \
				.is_equal_approx(float(band["band_height"]), EPSILON)


# ---------------------------------------------------------------------------
# AC4 — VIEWPORT_GRID is the fixed design baseline; real h_v is a parameter
# ---------------------------------------------------------------------------

func test_ac4_viewport_grid_and_formula_constants_are_fixed() -> void:
	assert_vector(LevelGeometry.VIEWPORT_GRID).is_equal(Vector2(10.8, 19.2))
	assert_float(LevelGeometry.WATER_FROM_BOTTOM).is_equal_approx(3.6, EPSILON)
	assert_float(LevelGeometry.HUD_TOP_CELLS).is_equal_approx(1.5, EPSILON)
	assert_float(LevelGeometry.PLAY_BAND_BOTTOM_OFFSET).is_equal_approx(0.6, EPSILON)
	assert_float(LevelGeometry.BAND_BOTTOM_UI).is_equal_approx(3.0, EPSILON)


func test_ac4_usable_band_takes_real_view_height_without_mutating_viewport_grid() -> void:
	var baseline := LevelGeometry.VIEWPORT_GRID
	var tall_band := LevelGeometry.usable_band(-8.8, 20.0)
	assert_float(float(tall_band["band_height"])).is_equal_approx(14.3, EPSILON)
	assert_vector(LevelGeometry.VIEWPORT_GRID).is_equal(baseline)
	assert_vector(LevelGeometry.VIEWPORT_GRID).is_equal(Vector2(10.8, 19.2))
	# Different heights are pure inputs: each call returns its own band.
	var short_band := LevelGeometry.usable_band(-8.8, 19.2)
	assert_float(float(short_band["band_height"])).is_equal_approx(13.5, EPSILON)
	assert_vector(LevelGeometry.VIEWPORT_GRID).is_equal(baseline)


func test_ac4_level_geometry_is_a_pure_refcounted_helper_not_a_node() -> void:
	# The formulas are static and need no scene tree, CanvasItem or viewport.
	var helper: Variant = LevelGeometry.new()
	assert_bool(helper is Node).is_false()
	assert_bool(helper is CanvasItem).is_false()
	# Static calls work without instantiating the helper at all.
	assert_float(LevelGeometry.camera_center_y(-8.8, 19.2)).is_equal_approx(-2.8, EPSILON)
