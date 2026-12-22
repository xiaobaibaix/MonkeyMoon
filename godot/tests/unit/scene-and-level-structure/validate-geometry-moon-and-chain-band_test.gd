extends GdUnitTestSuite
## Story 004 — validate_geometry segment-1 moon assertions and LVL_CHAIN_BAND.
## GDD: design/gdd/scene-and-level-structure.md (assertion table, F6/F8, E2/E7/E14).
## TR-scene-level-013, TR-scene-level-015 / ADR-0004.
##
## AC mapping:
##   AC1  LVL_MOON_RADIUS / LVL_MOON_X / LVL_MOON_SIDE are errors; inclusive
##        boundaries are legal; missing inputs are skipped (never LVL_MISSING).
##   AC2  LVL_MOON_UI uses the closest point on pile_rect / shelf_rect / the
##        fixed 9:16 top HUD band with a strict `< r` test: not the bounding
##        square, not the whole 3.0-cell bottom band, tangent is legal.
##   AC3  LVL_CHAIN_BAND is a warning when the sum of every pool kind length
##        exceeds 13.5; at or below 13.5 it is silent; it never becomes an error
##        and never suppresses other issues.

const LEVEL_ID := "a1-04"
const VEC_EPSILON := Vector2(0.000001, 0.000001)
const MOON_CODES := [
	"LVL_MOON_RADIUS",
	"LVL_MOON_X",
	"LVL_MOON_SIDE",
	"LVL_MOON_UI",
]


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------


func _branch(overrides: Dictionary = {}) -> Dictionary:
	var branch := {
		"id": "b1",
		"pos": Vector2(0.0, 5.0),
		"angle": 0.0,
		"length": 1.5,
		"grip": 0.0,
		"anchor": "hand",
	}
	for key in overrides:
		branch[key] = overrides[key]
	return branch


## A level that is legal for every segment-1 assertion (water_y = 0, one legal
## branch, reflection moon at (0, -1) with r 0.5, empty pool).
func _level(overrides: Dictionary = {}) -> Dictionary:
	var level := {
		"id": LEVEL_ID,
		"water_y": 0.0,
		"branches": [_branch()],
		"moon_type": "reflection",
		"moon_pos": Vector2(0.0, -1.0),
		"moon_radius": 0.5,
		"pool": [],
	}
	for key in overrides:
		level[key] = overrides[key]
	return level


func _level_without(keys: Array, overrides: Dictionary = {}) -> Dictionary:
	var level := _level(overrides)
	for key in keys:
		level.erase(key)
	return level


func _pool(kinds: Array) -> Array:
	var items: Array = []
	for i in kinds.size():
		items.append({"id": "p%d" % (i + 1), "kind": kinds[i]})
	return items


func _codes(issues: Array) -> Array:
	var out: Array = []
	for issue in issues:
		out.append(String(issue.get("code", "")))
	return out


func _issues_with_code(issues: Array, code: String) -> Array:
	var out: Array = []
	for issue in issues:
		if String(issue.get("code", "")) == code:
			out.append(issue)
	return out


func _assert_issue_contract(
		issue: Dictionary, code: String, field: String, severity: String = "error") -> void:
	assert_bool(issue.get("code") is StringName).is_true()
	assert_str(String(issue.get("code", ""))).is_equal(code)
	assert_str(String(issue.get("severity", ""))).is_equal(severity)
	assert_str(String(issue.get("level_id", ""))).is_equal(LEVEL_ID)
	assert_str(String(issue.get("field", ""))).is_equal(field)
	assert_bool(String(issue.get("message", "")).strip_edges() != "").is_true()


# ---------------------------------------------------------------------------
# AC1 — LVL_MOON_RADIUS / LVL_MOON_X / LVL_MOON_SIDE
# ---------------------------------------------------------------------------


func test_ac1_baseline_level_is_clean() -> void:
	assert_array(_codes(LevelGeometry.validate_geometry(_level()))).is_empty()


func test_ac1_moon_radius_fires_outside_0_3_to_1_7() -> void:
	for radius in [0.2, 1.8]:
		var issues: Array = LevelGeometry.validate_geometry(_level({"moon_radius": radius}))
		var hits := _issues_with_code(issues, "LVL_MOON_RADIUS")
		assert_int(hits.size()).is_equal(1)
		_assert_issue_contract(hits[0], "LVL_MOON_RADIUS", "moon_radius")
		# Only the radius rule fails: the fixture stays clear of the UI rects.
		assert_int(issues.size()).is_equal(1)
	# Inclusive boundaries are legal.
	for radius in [0.3, 1.7]:
		assert_array(_codes(LevelGeometry.validate_geometry(_level({"moon_radius": radius})))).is_empty()


func test_ac1_moon_x_fires_when_abs_x_plus_r_exceeds_4_5() -> void:
	for x in [4.1, -4.1]:
		# real moon high above the water so only LVL_MOON_X fails.
		var issues: Array = LevelGeometry.validate_geometry(_level({
			"moon_type": "real",
			"moon_pos": Vector2(x, 5.0),
			"moon_radius": 0.5,
		}))
		var hits := _issues_with_code(issues, "LVL_MOON_X")
		assert_int(hits.size()).is_equal(1)
		_assert_issue_contract(hits[0], "LVL_MOON_X", "moon_pos.x")
		assert_int(issues.size()).is_equal(1)
	# |x| + r == 4.5 is legal on both sides.
	for x in [4.0, -4.0]:
		assert_array(_codes(LevelGeometry.validate_geometry(_level({
			"moon_type": "real",
			"moon_pos": Vector2(x, 5.0),
			"moon_radius": 0.5,
		})))).is_empty()
	# moon_pos accepts the raw JSON [x, y] array form too.
	var raw: Array = LevelGeometry.validate_geometry(_level({
		"moon_type": "real",
		"moon_pos": [4.1, 5.0],
		"moon_radius": 0.5,
	}))
	assert_bool("LVL_MOON_X" in _codes(raw)).is_true()


func test_ac1_moon_side_reflection_boundary_is_water_y() -> void:
	var above: Array = LevelGeometry.validate_geometry(_level({
		"moon_type": "reflection",
		"moon_pos": Vector2(0.0, 0.1),
	}))
	var hits := _issues_with_code(above, "LVL_MOON_SIDE")
	assert_int(hits.size()).is_equal(1)
	_assert_issue_contract(hits[0], "LVL_MOON_SIDE", "moon_pos.y")
	assert_int(above.size()).is_equal(1)
	# moon_pos.y == water_y is legal for reflection.
	assert_array(_codes(LevelGeometry.validate_geometry(_level({
		"moon_type": "reflection",
		"moon_pos": Vector2(0.0, 0.0),
	})))).is_empty()
	# The rule follows water_y (GDD worked example: water_y = -8.8).
	var shifted_ok := _level({
		"water_y": -8.8,
		"branches": [_branch({"pos": Vector2(0.0, -4.0)})],
		"moon_type": "reflection",
		"moon_pos": Vector2(0.0, -8.8),
	})
	assert_array(_codes(LevelGeometry.validate_geometry(shifted_ok))).is_empty()
	shifted_ok["moon_pos"] = Vector2(0.0, -8.7)
	assert_bool("LVL_MOON_SIDE" in _codes(LevelGeometry.validate_geometry(shifted_ok))).is_true()
	# Reflection side needs no radius: the rule still fires when it is missing.
	var no_radius: Array = LevelGeometry.validate_geometry(_level_without(
		["moon_radius"], {"moon_type": "reflection", "moon_pos": Vector2(0.0, 0.1)}))
	assert_int(_issues_with_code(no_radius, "LVL_MOON_SIDE").size()).is_equal(1)
	assert_bool("LVL_MOON_RADIUS" in _codes(no_radius)).is_false()
	assert_bool("LVL_MISSING" in _codes(no_radius)).is_false()


func test_ac1_moon_side_real_and_water_must_be_fully_above_water() -> void:
	for moon_type in ["real", "water"]:
		# y - r == water_y is legal for both non-reflection types.
		assert_array(_codes(LevelGeometry.validate_geometry(_level({
			"moon_type": moon_type,
			"moon_pos": Vector2(0.0, 0.5),
			"moon_radius": 0.5,
		})))).is_empty()
		# 0.1 below the water line is an error.
		var below: Array = LevelGeometry.validate_geometry(_level({
			"moon_type": moon_type,
			"moon_pos": Vector2(0.0, 0.4),
			"moon_radius": 0.5,
		}))
		var hits := _issues_with_code(below, "LVL_MOON_SIDE")
		assert_int(hits.size()).is_equal(1)
		_assert_issue_contract(hits[0], "LVL_MOON_SIDE", "moon_pos.y")
		assert_int(below.size()).is_equal(1)
		# A larger radius moves the boundary: y = 1.0, r = 1.0 is exactly legal.
		assert_array(_codes(LevelGeometry.validate_geometry(_level({
			"moon_type": moon_type,
			"moon_pos": Vector2(0.0, 1.0),
			"moon_radius": 1.0,
		})))).is_empty()
		var big_below: Array = LevelGeometry.validate_geometry(_level({
			"moon_type": moon_type,
			"moon_pos": Vector2(0.0, 0.9),
			"moon_radius": 1.0,
		}))
		assert_bool("LVL_MOON_SIDE" in _codes(big_below)).is_true()


func test_ac1_unknown_moon_type_skips_side_without_inventing_a_code() -> void:
	assert_array(LevelGeometry.MOON_TYPES).is_equal(["reflection", "real", "water"])
	# A value that would fail both the reflection and the real/water side rules
	# produces no SIDE issue: the GDD assertion table has no enum code for
	# moon_type (#6 reports the enum failure). Radius/X/UI still run.
	var issues: Array = LevelGeometry.validate_geometry(_level({
		"moon_type": "bogus",
		"moon_pos": Vector2(0.0, 0.1),
		"moon_radius": 0.5,
	}))
	assert_bool("LVL_MOON_SIDE" in _codes(issues)).is_false()
	assert_array(_codes(issues)).is_empty()
	var bad_radius: Array = LevelGeometry.validate_geometry(_level({
		"moon_type": "bogus",
		"moon_radius": 2.0,
	}))
	assert_bool("LVL_MOON_RADIUS" in _codes(bad_radius)).is_true()
	assert_bool("LVL_MOON_SIDE" in _codes(bad_radius)).is_false()


func test_ac1_moon_rules_skip_missing_inputs_and_never_report_lvl_missing() -> void:
	# No moon keys at all: silent, never LVL_MISSING.
	var no_moon: Array = LevelGeometry.validate_geometry(_level_without(
		["moon_type", "moon_pos", "moon_radius"]))
	assert_array(_codes(no_moon)).is_empty()
	# Only radius: just the radius rule applies.
	var only_radius: Array = LevelGeometry.validate_geometry(_level_without(
		["moon_type", "moon_pos"], {"moon_radius": 5.0}))
	assert_array(_codes(only_radius)).is_equal(["LVL_MOON_RADIUS"])
	# Only pos: X/UI need a radius, SIDE needs a type -> silent.
	var only_pos: Array = LevelGeometry.validate_geometry(_level_without(
		["moon_type", "moon_radius"], {"moon_pos": Vector2(5.0, 5.0)}))
	assert_array(_codes(only_pos)).is_empty()
	# Only type + water: SIDE needs a pos -> silent.
	var only_type: Array = LevelGeometry.validate_geometry(_level_without(
		["moon_pos", "moon_radius"], {"moon_type": "real"}))
	assert_array(_codes(only_type)).is_empty()
	# Pos + radius without water_y: X still fires; SIDE/UI are skipped.
	var no_water: Array = LevelGeometry.validate_geometry(_level_without(
		["water_y", "moon_type"], {"moon_pos": Vector2(5.0, 5.0), "moon_radius": 0.5}))
	assert_array(_codes(no_water)).is_equal(["LVL_MOON_X"])
	# Malformed shapes are skipped, never a crash.
	var malformed: Array = LevelGeometry.validate_geometry(_level({
		"moon_pos": "nope",
		"moon_radius": "big",
		"moon_type": 123,
	}))
	assert_array(_codes(malformed)).is_empty()
	var short_pos: Array = LevelGeometry.validate_geometry(_level({"moon_pos": [1]}))
	assert_array(_codes(short_pos)).is_empty()
	for issue in [no_moon, only_radius, only_pos, only_type, no_water, malformed]:
		assert_bool("LVL_MISSING" in _codes(issue)).is_false()
	# Moon checks do not depend on branches being present: a level with only a
	# bad moon_radius still reports it (and still never reports LVL_MISSING).
	assert_array(_codes(LevelGeometry.validate_geometry({
		"id": LEVEL_ID,
		"moon_radius": 5.0,
	}))).is_equal(["LVL_MOON_RADIUS"])
	assert_array(_codes(LevelGeometry.validate_geometry({
		"id": LEVEL_ID,
		"branches": "nope",
		"moon_radius": 5.0,
	}))).is_equal(["LVL_MOON_RADIUS"])


func test_ac1_moon_comparisons_round_to_one_decimal_before_eps() -> void:
	# 0.24 -> 0.2 (illegal); 0.25 -> 0.3 (legal).
	assert_bool("LVL_MOON_RADIUS" in _codes(LevelGeometry.validate_geometry(
		_level({"moon_radius": 0.24})))).is_true()
	assert_array(_codes(LevelGeometry.validate_geometry(_level({"moon_radius": 0.25})))).is_empty()
	# 1.74 -> 1.7 (legal); 1.75 -> 1.8 (illegal).
	assert_array(_codes(LevelGeometry.validate_geometry(_level({"moon_radius": 1.74})))).is_empty()
	assert_bool("LVL_MOON_RADIUS" in _codes(LevelGeometry.validate_geometry(
		_level({"moon_radius": 1.75})))).is_true()
	# reflection y: 0.04 -> 0.0 (legal); 0.06 -> 0.1 (illegal).
	assert_array(_codes(LevelGeometry.validate_geometry(_level({
		"moon_type": "reflection", "moon_pos": Vector2(0.0, 0.04)})))).is_empty()
	assert_bool("LVL_MOON_SIDE" in _codes(LevelGeometry.validate_geometry(_level({
		"moon_type": "reflection", "moon_pos": Vector2(0.0, 0.06)})))).is_true()
	# real y - r: 0.46 rounds to 0.5 -> exactly on the water line (legal);
	# 0.44 rounds to 0.4 -> 0.1 below the water line (illegal).
	assert_array(_codes(LevelGeometry.validate_geometry(_level({
		"moon_type": "real", "moon_pos": Vector2(0.0, 0.46), "moon_radius": 0.5})))).is_empty()
	assert_bool("LVL_MOON_SIDE" in _codes(LevelGeometry.validate_geometry(_level({
		"moon_type": "real", "moon_pos": Vector2(0.0, 0.44), "moon_radius": 0.5})))).is_true()
	# X: 4.04 rounds to 4.0 -> 4.5 (legal); 4.06 rounds to 4.1 -> 4.6 (illegal).
	assert_array(_codes(LevelGeometry.validate_geometry(_level({
		"moon_type": "real", "moon_pos": Vector2(4.04, 5.0), "moon_radius": 0.5})))).is_empty()
	assert_bool("LVL_MOON_X" in _codes(LevelGeometry.validate_geometry(_level({
		"moon_type": "real", "moon_pos": Vector2(4.06, 5.0), "moon_radius": 0.5})))).is_true()


func test_ac1_moon_and_branch_issues_coexist() -> void:
	var level := _level({
		"branches": [_branch({"pos": Vector2(5.0, 5.0)})],
		"moon_radius": 0.1,
	})
	var issues: Array = LevelGeometry.validate_geometry(level)
	assert_bool("LVL_BRANCH_X" in _codes(issues)).is_true()
	assert_bool("LVL_MOON_RADIUS" in _codes(issues)).is_true()
	for issue in issues:
		_assert_issue_contract(issue, String(issue.code), String(issue.field))


# ---------------------------------------------------------------------------
# AC2 — LVL_MOON_UI: closest point against pile_rect, shelf_rect, top HUD band
# ---------------------------------------------------------------------------


func test_ac2_moon_ui_hits_pile_rect() -> void:
	# Centre inside the pile rect.
	var inside: Array = LevelGeometry.validate_geometry(_level({
		"moon_type": "reflection",
		"moon_pos": Vector2(3.0, -2.0),
		"moon_radius": 0.5,
	}))
	var hits := _issues_with_code(inside, "LVL_MOON_UI")
	assert_int(hits.size()).is_equal(1)
	_assert_issue_contract(hits[0], "LVL_MOON_UI", "moon_pos")
	assert_int(inside.size()).is_equal(1)
	# Centre outside but within r of the pile's left edge (1.4 + 0.8 = 2.2).
	var edge: Array = LevelGeometry.validate_geometry(_level({
		"moon_type": "reflection",
		"moon_pos": Vector2(1.4, -1.4),
		"moon_radius": 1.0,
	}))
	assert_int(_issues_with_code(edge, "LVL_MOON_UI").size()).is_equal(1)


func test_ac2_moon_ui_hits_shelf_rect() -> void:
	# Centre inside the shelf rect.
	var inside: Array = LevelGeometry.validate_geometry(_level({
		"moon_type": "reflection",
		"moon_pos": Vector2(-3.0, -2.0),
		"moon_radius": 0.5,
	}))
	var hits := _issues_with_code(inside, "LVL_MOON_UI")
	assert_int(hits.size()).is_equal(1)
	_assert_issue_contract(hits[0], "LVL_MOON_UI", "moon_pos")
	assert_int(inside.size()).is_equal(1)
	# Centre outside but within r of the shelf's right edge (-1.4 - 0.8 = -2.2).
	var edge: Array = LevelGeometry.validate_geometry(_level({
		"moon_type": "reflection",
		"moon_pos": Vector2(-1.4, -1.4),
		"moon_radius": 1.0,
	}))
	assert_int(_issues_with_code(edge, "LVL_MOON_UI").size()).is_equal(1)


func test_ac2_moon_ui_hits_top_hud_band() -> void:
	# HUD band (9:16 baseline, water_y = 0) is y in [17.7, 19.2].
	var hud := Rect2(-LevelGeometry.HALF_W, 17.7, LevelGeometry.VIEWPORT_GRID.x, 1.5)
	var level := _level({
		"moon_type": "real",
		"moon_pos": Vector2(0.0, 16.4),
		"moon_radius": 1.4,
	})
	var issues: Array = LevelGeometry.validate_geometry(level)
	var hits := _issues_with_code(issues, "LVL_MOON_UI")
	assert_int(hits.size()).is_equal(1)
	_assert_issue_contract(hits[0], "LVL_MOON_UI", "moon_pos")
	assert_int(issues.size()).is_equal(1)
	# Sanity: the circle really reaches the band (nearest point (0, 17.7)).
	assert_float(Vector2(0.0, 17.7).distance_to(Vector2(0.0, 16.4))).is_less(1.4)
	assert_bool(hud.has_point(Vector2(0.0, 17.7))).is_true()


func test_ac2_moon_ui_uses_closest_point_not_bounding_square() -> void:
	# Centre (1.3, -0.1), r 1.0, reflection. The bounding square [0.3, 2.3] x
	# [-1.1, 0.9] overlaps pile_rect (x 2.2..5.0, y -3.6..-0.6), but the
	# closest point (2.2, -0.6) is sqrt(0.81 + 0.25) = 1.0296 > r away.
	var center := Vector2(1.3, -0.1)
	var radius := 1.0
	var pile := LevelGeometry.pile_rect(0.0)
	var bounding_square := Rect2(center.x - radius, center.y - radius, radius * 2.0, radius * 2.0)
	assert_bool(bounding_square.intersects(pile)).is_true()
	assert_bool(LevelGeometry.rect_hits_circle(pile, center, radius)).is_false()
	var issues: Array = LevelGeometry.validate_geometry(_level({
		"moon_type": "reflection",
		"moon_pos": center,
		"moon_radius": radius,
	}))
	assert_bool("LVL_MOON_UI" in _codes(issues)).is_false()
	assert_array(_codes(issues)).is_empty()


func test_ac2_moon_ui_is_not_the_whole_bottom_ui_band() -> void:
	# (0, -2.0) sits inside the 3.0-cell bottom band but between the pile and
	# the shelf rects: it must stay legal.
	var band := Rect2(-LevelGeometry.HALF_W, -3.6, LevelGeometry.VIEWPORT_GRID.x, 3.0)
	assert_bool(band.has_point(Vector2(0.0, -2.0))).is_true()
	var issues: Array = LevelGeometry.validate_geometry(_level({
		"moon_type": "reflection",
		"moon_pos": Vector2(0.0, -2.0),
		"moon_radius": 0.5,
	}))
	assert_array(_codes(issues)).is_empty()
	# Same for a small moon deep in the band.
	assert_array(_codes(LevelGeometry.validate_geometry(_level({
		"moon_type": "reflection",
		"moon_pos": Vector2(0.0, -3.2),
		"moon_radius": 0.3,
	})))).is_empty()


func test_ac2_moon_ui_tangent_circle_is_not_an_intersection() -> void:
	# Tangent to the pile's left edge x = 2.2: distance == radius 1.2.
	var tangent_pile: Array = LevelGeometry.validate_geometry(_level({
		"moon_type": "reflection",
		"moon_pos": Vector2(1.0, -2.0),
		"moon_radius": 1.2,
	}))
	assert_bool("LVL_MOON_UI" in _codes(tangent_pile)).is_false()
	assert_array(_codes(tangent_pile)).is_empty()
	# Tangent to the top HUD band's bottom edge y = 17.7: distance == radius 1.2.
	var tangent_hud: Array = LevelGeometry.validate_geometry(_level({
		"moon_type": "real",
		"moon_pos": Vector2(0.0, 16.5),
		"moon_radius": 1.2,
	}))
	assert_bool("LVL_MOON_UI" in _codes(tangent_hud)).is_false()
	assert_array(_codes(tangent_hud)).is_empty()
	# Just inside the same pile edge (distance 1.2 < radius 1.3) is an error.
	var inside: Array = LevelGeometry.validate_geometry(_level({
		"moon_type": "reflection",
		"moon_pos": Vector2(1.0, -2.0),
		"moon_radius": 1.3,
	}))
	assert_int(_issues_with_code(inside, "LVL_MOON_UI").size()).is_equal(1)


func test_ac2_moon_ui_skips_without_water_y_and_uses_fixed_baseline() -> void:
	# Without water_y there are no pile/shelf/HUD rects to test: skip, no crash.
	var no_water: Array = LevelGeometry.validate_geometry(_level_without(
		["water_y"], {"moon_type": "reflection", "moon_pos": Vector2(3.0, -2.0)}))
	assert_bool("LVL_MOON_UI" in _codes(no_water)).is_false()
	assert_array(_codes(no_water)).is_empty()
	# The HUD band always uses the fixed 9:16 baseline, never the viewport_grid
	# argument: with a 9:20 height the same moon still hits the HUD at 17.7.
	var level := _level({
		"moon_type": "real",
		"moon_pos": Vector2(0.0, 16.4),
		"moon_radius": 1.4,
	})
	assert_int(_issues_with_code(
		LevelGeometry.validate_geometry(level, Vector2(10.8, 22.0)), "LVL_MOON_UI").size()).is_equal(1)
	assert_int(_issues_with_code(
		LevelGeometry.validate_geometry(level, LevelGeometry.VIEWPORT_GRID), "LVL_MOON_UI").size()).is_equal(1)


# ---------------------------------------------------------------------------
# AC3 — LVL_CHAIN_BAND warning (sum of every pool kind length vs 13.5)
# ---------------------------------------------------------------------------


func test_ac3_chain_band_warns_when_sum_exceeds_13_5() -> void:
	# 4 x longtail (3.5) = 14.0 > 13.5.
	var level := _level({"pool": _pool(["longtail", "longtail", "longtail", "longtail"])})
	var issues: Array = LevelGeometry.validate_geometry(level)
	assert_int(issues.size()).is_equal(1)
	_assert_issue_contract(issues[0], "LVL_CHAIN_BAND", "pool", "warning")
	# Warning, never an error: this level has no error-severity issue.
	for issue in issues:
		assert_str(String(issue.get("severity", ""))).is_not_equal("error")
	# Pure: the level is untouched and repeated calls agree.
	var before: Dictionary = level.duplicate(true)
	assert_array(LevelGeometry.validate_geometry(level)).is_equal(issues)
	assert_dict(level).is_equal(before)


func test_ac3_chain_band_just_over_and_at_boundary() -> void:
	# 2 x longtail (7.0) + 3 x fat (6.6) = 13.6 -> warning.
	var just_over: Array = LevelGeometry.validate_geometry(
		_level({"pool": _pool(["longtail", "longtail", "fat", "fat", "fat"])}))
	assert_array(_codes(just_over)).is_equal(["LVL_CHAIN_BAND"])
	# 1 x longtail (3.5) + 5 x normal (10.0) = 13.5 -> silent.
	assert_array(_codes(LevelGeometry.validate_geometry(
		_level({"pool": _pool(["longtail", "normal", "normal", "normal", "normal", "normal"])})))).is_empty()
	# 13.5 equals the baseline band height (VIEWPORT_GRID.y - 5.7).
	assert_float(LevelGeometry.usable_band(0.0, LevelGeometry.VIEWPORT_GRID.y).band_height) \
		.is_equal_approx(13.5, 0.0001)


func test_ac3_chain_band_sums_every_kind_and_stays_quiet_below_13_5() -> void:
	# All six kinds: 1.2 + 2.2 + 3.5 + 2.0 + 2.0 + 2.4 = 13.3 -> silent.
	var all_six := ["baby", "fat", "longtail", "normal", "spring", "twintail"]
	assert_array(_codes(LevelGeometry.validate_geometry(_level({"pool": _pool(all_six)})))).is_empty()
	# One more normal (2.0) -> 15.3 -> warning.
	var plus_one: Array = all_six.duplicate()
	plus_one.append("normal")
	assert_array(_codes(LevelGeometry.validate_geometry(_level({"pool": _pool(plus_one)})))) \
		.is_equal(["LVL_CHAIN_BAND"])
	# Empty pool and single-piece pool stay silent.
	assert_array(_codes(LevelGeometry.validate_geometry(_level({"pool": []})))).is_empty()
	assert_array(_codes(LevelGeometry.validate_geometry(_level({"pool": _pool(["normal"])})))).is_empty()


func test_ac3_chain_band_counts_every_pool_item_and_skips_unknown_kinds() -> void:
	# Duplicate kinds still count per item; sick/decoy flags do not change length.
	var flagged: Array = []
	for i in 4:
		flagged.append({"id": "p%d" % (i + 1), "kind": "longtail", "sick": false, "decoy": true})
	assert_array(_codes(LevelGeometry.validate_geometry(_level({"pool": flagged})))) \
		.is_equal(["LVL_CHAIN_BAND"])
	# Unknown kind is #6 D10, not a geometry issue: skipped, no crash.
	assert_array(_codes(LevelGeometry.validate_geometry(_level({
		"pool": [{"id": "x", "kind": "dragon"}]})))).is_empty()
	var three_and_unknown := _pool(["longtail", "longtail", "longtail"])
	three_and_unknown.append({"id": "x", "kind": "dragon"})
	assert_array(_codes(LevelGeometry.validate_geometry(_level({"pool": three_and_unknown})))).is_empty()
	three_and_unknown.append({"id": "y", "kind": "longtail"})
	assert_array(_codes(LevelGeometry.validate_geometry(_level({"pool": three_and_unknown})))) \
		.is_equal(["LVL_CHAIN_BAND"])
	# Missing / non-array pool and malformed items are skipped, never LVL_MISSING.
	for level in [
		_level_without(["pool"]),
		_level({"pool": "nope"}),
		_level({"pool": [42, "x", {}]}),
	]:
		var issues: Array = LevelGeometry.validate_geometry(level)
		assert_bool("LVL_CHAIN_BAND" in _codes(issues)).is_false()
		assert_bool("LVL_MISSING" in _codes(issues)).is_false()
		assert_array(_codes(issues)).is_empty()


func test_ac3_chain_band_warning_coexists_with_errors_and_never_blocks() -> void:
	var level := _level({
		"branches": [_branch({"pos": Vector2(5.0, 5.0)})],
		"moon_radius": 0.1,
		"pool": _pool(["longtail", "longtail", "longtail", "longtail"]),
	})
	var issues: Array = LevelGeometry.validate_geometry(level)
	assert_bool("LVL_BRANCH_X" in _codes(issues)).is_true()
	assert_bool("LVL_MOON_RADIUS" in _codes(issues)).is_true()
	var band := _issues_with_code(issues, "LVL_CHAIN_BAND")
	assert_int(band.size()).is_equal(1)
	_assert_issue_contract(band[0], "LVL_CHAIN_BAND", "pool", "warning")
	assert_str(String(_issues_with_code(issues, "LVL_BRANCH_X")[0].severity)).is_equal("error")
	assert_str(String(_issues_with_code(issues, "LVL_MOON_RADIUS")[0].severity)).is_equal("error")
	# The warning never turns into an error-severity issue, and the level still
	# returns a plain issue array (nothing throws or short-circuits).
	for issue in issues:
		if String(issue.code) == "LVL_CHAIN_BAND":
			assert_str(String(issue.severity)).is_equal("warning")
	assert_int(issues.size()).is_equal(3)


func test_ac3_chain_band_uses_fixed_baseline_not_viewport_grid() -> void:
	var level := _level({"pool": _pool(["longtail", "longtail", "longtail", "longtail"])})
	assert_array(_codes(LevelGeometry.validate_geometry(level, Vector2(10.8, 22.0)))) \
		.is_equal(["LVL_CHAIN_BAND"])
	assert_array(_codes(LevelGeometry.validate_geometry(level, LevelGeometry.VIEWPORT_GRID))) \
		.is_equal(["LVL_CHAIN_BAND"])
