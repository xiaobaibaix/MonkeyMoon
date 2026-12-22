extends GdUnitTestSuite
## Story 002 — branch grip point, bounding box, pile/shelf rects and geometry
## comparison rules.
## GDD: design/gdd/scene-and-level-structure.md
## TR-scene-level-008, -009, -014 / ADR-0003, ADR-0004.
## LevelGeometry is the single host for these formulas.

const EPSILON := 0.000001
const ANCHOR_TOLERANCE := 0.0001
const RECT_TOLERANCE := 0.000001
const VEC_EPSILON := Vector2(0.000001, 0.000001)
const VEC_ANCHOR_TOLERANCE := Vector2(0.0001, 0.0001)
const VEC_RECT_TOLERANCE := Vector2(0.000001, 0.000001)


# ---------------------------------------------------------------------------
# AC1 — F5: anchor_pos = pos + (cos(deg_to_rad(angle)), sin(deg_to_rad(angle)))
#        * length, including negative angles.
# ---------------------------------------------------------------------------

func test_ac1_branch_anchor_positive_angle_matches_f5() -> void:
	var branch := {"id": "b1", "pos": Vector2(1.0, 2.0), "angle": 30.0, "length": 2.0}
	var anchor := LevelGeometry.branch_anchor_grid(branch)
	var expected := Vector2(1.0 + 2.0 * cos(deg_to_rad(30.0)), 2.0 + 2.0 * sin(deg_to_rad(30.0)))
	assert_vector(anchor).is_equal_approx(expected, VEC_ANCHOR_TOLERANCE)
	assert_vector(anchor).is_equal_approx(Vector2(2.7320508, 3.0), VEC_ANCHOR_TOLERANCE)


func test_ac1_branch_anchor_negative_angle_worked_example() -> void:
	var branch := {"id": "b1", "pos": Vector2(-1.8, 3.2), "angle": -8.0, "length": 2.0}
	var anchor := LevelGeometry.branch_anchor_grid(branch)
	# F5 worked example: theta = deg_to_rad(-8), anchor ~= (0.1805, 2.9217).
	assert_vector(anchor).is_equal_approx(Vector2(0.1805, 2.9217), VEC_ANCHOR_TOLERANCE)
	var theta := deg_to_rad(-8.0)
	var expected := Vector2(-1.8, 3.2) + Vector2(cos(theta), sin(theta)) * 2.0
	assert_vector(anchor).is_equal_approx(expected, VEC_ANCHOR_TOLERANCE)
	# Negative angle really points down/right here, not a reflected positive angle.
	assert_bool(anchor.y < 3.2).is_true()
	assert_bool(anchor.x > -1.8).is_true()


func test_ac1_branch_anchor_accepts_array_pos_and_axis_aligned_angles() -> void:
	var from_array := LevelGeometry.branch_anchor_grid(
		{"pos": [-1.8, 3.2], "angle": -8.0, "length": 2.0})
	var from_vector := LevelGeometry.branch_anchor_grid(
		{"pos": Vector2(-1.8, 3.2), "angle": -8.0, "length": 2.0})
	assert_vector(from_array).is_equal_approx(from_vector, VEC_EPSILON)
	# Pointing left (180 degrees).
	assert_vector(LevelGeometry.branch_anchor_grid(
		{"pos": Vector2(1.0, -2.0), "angle": 180.0, "length": 2.0})) \
		.is_equal_approx(Vector2(-1.0, -2.0), VEC_ANCHOR_TOLERANCE)
	# Pointing straight up (90 degrees).
	assert_vector(LevelGeometry.branch_anchor_grid(
		{"pos": Vector2.ZERO, "angle": 90.0, "length": 1.5})) \
		.is_equal_approx(Vector2(0.0, 1.5), VEC_ANCHOR_TOLERANCE)


# ---------------------------------------------------------------------------
# AC2 — branch_bbox: per-component min/max of pos and anchor, padded by 0.1;
#        geometry QA only, no LVL_* validation codes.
# ---------------------------------------------------------------------------

func test_ac2_branch_bbox_wraps_pos_and_anchor_with_point_one_padding() -> void:
	var cases: Array[Dictionary] = [
		{"pos": Vector2(1.0, 2.0), "angle": 30.0, "length": 2.0},
		{"pos": Vector2(-1.8, 3.2), "angle": -8.0, "length": 2.0},
		{"pos": Vector2(1.0, -2.0), "angle": 180.0, "length": 2.0},
		{"pos": Vector2(-3.0, 0.5), "angle": -135.0, "length": 1.25},
		{"pos": Vector2(0.0, 0.0), "angle": 90.0, "length": 1.5},
	]
	for item in cases:
		var pos: Vector2 = item["pos"]
		var anchor := LevelGeometry.branch_anchor_grid(item)
		var rect := LevelGeometry.branch_bbox(item)
		var lo := Vector2(minf(pos.x, anchor.x), minf(pos.y, anchor.y)) - Vector2(0.1, 0.1)
		var hi := Vector2(maxf(pos.x, anchor.x), maxf(pos.y, anchor.y)) + Vector2(0.1, 0.1)
		assert_float(rect.position.x).is_equal_approx(lo.x, RECT_TOLERANCE)
		assert_float(rect.position.y).is_equal_approx(lo.y, RECT_TOLERANCE)
		assert_float(rect.end.x).is_equal_approx(hi.x, RECT_TOLERANCE)
		assert_float(rect.end.y).is_equal_approx(hi.y, RECT_TOLERANCE)
		assert_float(rect.size.x).is_equal_approx(hi.x - lo.x, RECT_TOLERANCE)
		assert_float(rect.size.y).is_equal_approx(hi.y - lo.y, RECT_TOLERANCE)
		# Contains both endpoints with exactly the 0.1 padding on each side.
		assert_bool(rect.has_point(pos)).is_true()
		assert_bool(rect.has_point(anchor)).is_true()
		# Each endpoint sits exactly 0.1 inside the box on its outer side.
		if pos.x <= anchor.x:
			assert_float(pos.x - rect.position.x).is_equal_approx(0.1, RECT_TOLERANCE)
			assert_float(rect.end.x - anchor.x).is_equal_approx(0.1, RECT_TOLERANCE)
		else:
			assert_float(anchor.x - rect.position.x).is_equal_approx(0.1, RECT_TOLERANCE)
			assert_float(rect.end.x - pos.x).is_equal_approx(0.1, RECT_TOLERANCE)
		if pos.y <= anchor.y:
			assert_float(pos.y - rect.position.y).is_equal_approx(0.1, RECT_TOLERANCE)
			assert_float(rect.end.y - anchor.y).is_equal_approx(0.1, RECT_TOLERANCE)
		else:
			assert_float(anchor.y - rect.position.y).is_equal_approx(0.1, RECT_TOLERANCE)
			assert_float(rect.end.y - pos.y).is_equal_approx(0.1, RECT_TOLERANCE)


func test_ac2_branch_bbox_negative_angle_worked_example() -> void:
	var branch := {"pos": Vector2(-1.8, 3.2), "angle": -8.0, "length": 2.0}
	var rect := LevelGeometry.branch_bbox(branch)
	# Worked example corners: (-1.9, 2.8217) and (0.2805, 3.3).
	assert_vector(rect.position).is_equal_approx(Vector2(-1.9, 2.8217), VEC_ANCHOR_TOLERANCE)
	assert_vector(rect.end).is_equal_approx(Vector2(0.2805, 3.3), VEC_ANCHOR_TOLERANCE)
	assert_float(rect.size.x).is_equal_approx(2.1805, 0.0001)
	assert_float(rect.size.y).is_equal_approx(0.4783, 0.0001)
	assert_bool(rect.has_point(Vector2(-1.8, 3.2))).is_true()
	assert_bool(rect.has_point(LevelGeometry.branch_anchor_grid(branch))).is_true()


func test_ac2_branch_bbox_padding_is_point_one_on_every_side() -> void:
	var rect := LevelGeometry.branch_bbox(
		{"pos": Vector2(1.0, 2.0), "angle": 30.0, "length": 2.0})
	# anchor = (2.7320508, 3.0); padded corners (0.9, 1.9) and (2.8320508, 3.1).
	assert_float(rect.position.x).is_equal_approx(0.9, RECT_TOLERANCE)
	assert_float(rect.position.y).is_equal_approx(1.9, RECT_TOLERANCE)
	assert_float(rect.end.x).is_equal_approx(2.8320508, RECT_TOLERANCE)
	assert_float(rect.end.y).is_equal_approx(3.1, RECT_TOLERANCE)


func test_ac2_branch_bbox_handles_left_pointing_branch() -> void:
	var rect := LevelGeometry.branch_bbox(
		{"pos": Vector2(1.0, -2.0), "angle": 180.0, "length": 2.0})
	assert_vector(rect.position).is_equal_approx(Vector2(-1.1, -2.1), VEC_RECT_TOLERANCE)
	assert_vector(rect.end).is_equal_approx(Vector2(1.1, -1.9), VEC_RECT_TOLERANCE)


func test_ac2_branch_bbox_is_geometry_only_without_validation_codes() -> void:
	var rect := LevelGeometry.branch_bbox(
		{"pos": Vector2(-1.8, 3.2), "angle": -8.0, "length": 2.0})
	assert_bool(rect is Rect2).is_true()
	# TR-008: LVL_BRANCH_PILE was withdrawn; branch_bbox must never emit LVL_*.
	var source := FileAccess.get_file_as_string("res://scripts/core/level_geometry.gd")
	assert_bool(source.is_empty()).is_false()
	# Scope the check to branch_bbox only: the same file hosts validate_geometry (Story 003) which emits LVL_*.
	var start := source.find("static func branch_bbox(")
	assert_int(start).is_greater(-1)
	var end := source.find("static func ", start + 1)
	assert_int(end).is_greater(start)
	assert_bool(source.substr(start, end - start).contains("LVL_")).is_false()


# ---------------------------------------------------------------------------
# AC3 — pile_rect / shelf_rect: halfW = 5.4, water_y - 3.6, 2.8 x 3.0,
#        mirrored and edge-anchored.
# ---------------------------------------------------------------------------

func test_ac3_pile_rect_worked_example_water_y_minus_8_8() -> void:
	var rect := LevelGeometry.pile_rect(-8.8)
	assert_float(rect.position.x).is_equal_approx(2.2, RECT_TOLERANCE)
	assert_float(rect.position.y).is_equal_approx(-12.4, RECT_TOLERANCE)
	assert_float(rect.size.x).is_equal_approx(2.8, RECT_TOLERANCE)
	assert_float(rect.size.y).is_equal_approx(3.0, RECT_TOLERANCE)
	assert_float(rect.end.x).is_equal_approx(5.0, RECT_TOLERANCE)
	assert_float(rect.end.y).is_equal_approx(-9.4, RECT_TOLERANCE)


func test_ac3_shelf_rect_worked_example_water_y_minus_8_8() -> void:
	var rect := LevelGeometry.shelf_rect(-8.8)
	assert_float(rect.position.x).is_equal_approx(-5.0, RECT_TOLERANCE)
	assert_float(rect.position.y).is_equal_approx(-12.4, RECT_TOLERANCE)
	assert_float(rect.size.x).is_equal_approx(2.8, RECT_TOLERANCE)
	assert_float(rect.size.y).is_equal_approx(3.0, RECT_TOLERANCE)
	assert_float(rect.end.x).is_equal_approx(-2.2, RECT_TOLERANCE)
	assert_float(rect.end.y).is_equal_approx(-9.4, RECT_TOLERANCE)


func test_ac3_rects_are_mirrored_flush_to_edges_and_three_cells_tall() -> void:
	for water_y in [-16.0, -8.8, -1.0]:
		var wy: float = water_y
		var pile := LevelGeometry.pile_rect(wy)
		var shelf := LevelGeometry.shelf_rect(wy)
		# Left-right mirror across x = 0.
		assert_float(pile.position.x).is_equal_approx(-shelf.end.x, RECT_TOLERANCE)
		assert_float(pile.end.x).is_equal_approx(-shelf.position.x, RECT_TOLERANCE)
		assert_float(pile.position.y).is_equal_approx(shelf.position.y, RECT_TOLERANCE)
		assert_float(pile.end.y).is_equal_approx(shelf.end.y, RECT_TOLERANCE)
		assert_float(pile.size.x).is_equal_approx(shelf.size.x, RECT_TOLERANCE)
		assert_float(pile.size.y).is_equal_approx(shelf.size.y, RECT_TOLERANCE)
		# Edge-anchored: 0.4 cells in from the screen edge (HALF_W = 5.4).
		assert_float(LevelGeometry.HALF_W).is_equal_approx(5.4, RECT_TOLERANCE)
		assert_float(pile.end.x).is_equal_approx(LevelGeometry.HALF_W - 0.4, RECT_TOLERANCE)
		assert_float(shelf.position.x).is_equal_approx(-LevelGeometry.HALF_W + 0.4, RECT_TOLERANCE)
		# Height is 3.0 cells, top sits 3.6 cells below the water line's offset.
		assert_float(pile.size.y).is_equal_approx(3.0, RECT_TOLERANCE)
		assert_float(shelf.size.y).is_equal_approx(3.0, RECT_TOLERANCE)
		assert_float(pile.position.y).is_equal_approx(wy - 3.6, RECT_TOLERANCE)
		assert_float(shelf.position.y).is_equal_approx(wy - 3.6, RECT_TOLERANCE)
		assert_float(pile.end.y).is_equal_approx(wy - 0.6, RECT_TOLERANCE)
		assert_float(shelf.end.y).is_equal_approx(wy - 0.6, RECT_TOLERANCE)


func test_ac3_rects_follow_water_y_and_keep_formula_offsets() -> void:
	for water_y in [-20.0, -8.8, 0.0, 4.5]:
		var wy: float = water_y
		var pile := LevelGeometry.pile_rect(wy)
		var shelf := LevelGeometry.shelf_rect(wy)
		assert_float(pile.position.x).is_equal_approx(LevelGeometry.HALF_W - 3.2, RECT_TOLERANCE)
		assert_float(shelf.position.x).is_equal_approx(-LevelGeometry.HALF_W + 0.4, RECT_TOLERANCE)
		assert_float(pile.position.y).is_equal_approx(wy - 3.6, RECT_TOLERANCE)
		assert_float(shelf.position.y).is_equal_approx(wy - 3.6, RECT_TOLERANCE)
		assert_float(pile.size.x).is_equal_approx(2.8, RECT_TOLERANCE)
		assert_float(shelf.size.x).is_equal_approx(2.8, RECT_TOLERANCE)


# ---------------------------------------------------------------------------
# AC4 — comparison rules: round1 first then EPS = 1e-4; rect/circle uses the
#        closest point with strict `< r`; Rect2.intersects() excludes borders.
# ---------------------------------------------------------------------------

func test_ac4_eps_constant_is_one_tenth_of_a_milli_unit() -> void:
	assert_float(LevelGeometry.EPS).is_equal_approx(1e-4, 1e-9)


func test_ac4_approx_eq_rounds_to_one_decimal_before_comparing() -> void:
	# 1.04 rounds to 1.0, 1.06 rounds to 1.1; 1.05 is half-up to 1.1.
	assert_bool(LevelGeometry.approx_eq(1.04, 1.0)).is_true()
	assert_bool(LevelGeometry.approx_eq(1.06, 1.0)).is_false()
	assert_bool(LevelGeometry.approx_eq(1.06, 1.1)).is_true()
	assert_bool(LevelGeometry.approx_eq(1.05, 1.1)).is_true()
	assert_bool(LevelGeometry.approx_eq(1.05, 1.0)).is_false()
	assert_bool(LevelGeometry.approx_eq(0.14, 0.1)).is_true()
	assert_bool(LevelGeometry.approx_eq(0.16, 0.1)).is_false()
	# Negative values round half-up the same way: -1.04 -> -1.0.
	assert_bool(LevelGeometry.approx_eq(-1.04, -1.0)).is_true()
	assert_bool(LevelGeometry.approx_eq(-1.06, -1.0)).is_false()


func test_ac4_approx_eq_absorbs_float_noise_within_eps() -> void:
	# 0.1 + 0.2 = 0.30000000000000004; both sides round to 0.3.
	assert_bool(LevelGeometry.approx_eq(0.1 + 0.2, 0.3)).is_true()
	assert_bool(LevelGeometry.approx_eq(0.3, 0.1 + 0.2)).is_true()
	# Differences below one decimal step are absorbed by round1.
	assert_bool(LevelGeometry.approx_eq(1.0, 1.00001)).is_true()
	assert_bool(LevelGeometry.approx_eq(1.0, 0.99999)).is_true()
	# One whole tenth apart is not equal.
	assert_bool(LevelGeometry.approx_eq(1.0, 1.1)).is_false()
	assert_bool(LevelGeometry.approx_eq(0.3, 0.4)).is_false()


func test_ac4_rect_hits_circle_uses_closest_point_distance() -> void:
	var rect := Rect2(0.0, 0.0, 2.0, 2.0)
	# Centre inside the rect.
	assert_bool(LevelGeometry.rect_hits_circle(rect, Vector2(1.0, 1.0), 0.5)).is_true()
	# Circle whose centre is right of the rect, radius 1.5 > closest distance 1.0.
	assert_bool(LevelGeometry.rect_hits_circle(rect, Vector2(3.0, 1.0), 1.5)).is_true()
	# Just beyond the edge.
	assert_bool(LevelGeometry.rect_hits_circle(rect, Vector2(3.0, 1.0), 1.01)).is_true()
	# Corner region: closest point is (2, 2), distance sqrt(2) ~= 1.4142.
	assert_bool(LevelGeometry.rect_hits_circle(rect, Vector2(3.0, 3.0), 1.5)).is_true()
	# Left and bottom sides use the same closest-point rule.
	assert_bool(LevelGeometry.rect_hits_circle(rect, Vector2(-1.0, 1.0), 1.01)).is_true()
	assert_bool(LevelGeometry.rect_hits_circle(rect, Vector2(1.0, -1.0), 1.01)).is_true()


func test_ac4_rect_hits_circle_tangent_is_false() -> void:
	var rect := Rect2(0.0, 0.0, 2.0, 2.0)
	# Edge tangency: closest distance == radius -> not a hit.
	assert_bool(LevelGeometry.rect_hits_circle(rect, Vector2(3.0, 1.0), 1.0)).is_false()
	assert_bool(LevelGeometry.rect_hits_circle(rect, Vector2(-1.0, 1.0), 1.0)).is_false()
	assert_bool(LevelGeometry.rect_hits_circle(rect, Vector2(1.0, -1.0), 1.0)).is_false()
	assert_bool(LevelGeometry.rect_hits_circle(rect, Vector2(1.0, 3.0), 1.0)).is_false()
	# Corner tangency with an exact 3-4-5 distance (5.0): closest point (2, 2).
	assert_bool(LevelGeometry.rect_hits_circle(rect, Vector2(5.0, 6.0), 5.0)).is_false()
	assert_bool(LevelGeometry.rect_hits_circle(rect, Vector2(5.0, 6.0), 5.01)).is_true()
	# Zero radius never hits, even with the centre inside.
	assert_bool(LevelGeometry.rect_hits_circle(rect, Vector2(1.0, 1.0), 0.0)).is_false()


func test_ac4_rect_hits_circle_rejects_bounding_square_false_positive() -> void:
	var rect := Rect2(0.0, 0.0, 2.0, 2.0)
	var center := Vector2(3.0, 3.0)
	var radius := 1.2
	# The axis-aligned square approximation would report a hit here...
	assert_bool(rect.grow(radius).has_point(center)).is_true()
	# ...but the true closest-point distance (sqrt(2) ~= 1.4142) is > 1.2.
	assert_float(center.distance_to(center.clamp(rect.position, rect.end))) \
		.is_equal_approx(sqrt(2.0), 0.000001)
	assert_bool(LevelGeometry.rect_hits_circle(rect, center, radius)).is_false()
	# Symmetric false-positive on the top-left corner.
	assert_bool(LevelGeometry.rect_hits_circle(rect, Vector2(-1.0, 3.0), 1.2)).is_false()


func test_ac4_rect2_intersects_excludes_borders() -> void:
	var left := Rect2(0.0, 0.0, 2.0, 2.0)
	var touching := Rect2(2.0, 0.0, 2.0, 2.0)
	var overlapping := Rect2(1.9, 0.0, 2.0, 2.0)
	# Tangent rectangles do not intersect (TR-014); overlapping ones do.
	assert_bool(left.intersects(touching)).is_false()
	assert_bool(left.intersects(overlapping)).is_true()
