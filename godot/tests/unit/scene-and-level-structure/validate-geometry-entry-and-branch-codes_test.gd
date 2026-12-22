extends GdUnitTestSuite
## Story 003 — validate_geometry entry and segment-1 branch assertions.
## GDD: design/gdd/scene-and-level-structure.md (assertion table, interface contract)
## TR-scene-level-011, TR-scene-level-012 / ADR-0004, ADR-0003.
## LevelGeometry.validate_geometry is the single segment-1 validation entry.
##
## AC mapping:
##   AC1  validate_geometry returns ValidationIssue-shaped Dictionaries, is pure,
##        returns every issue, never checks missing keys, exports no can_reach.
##   AC2  each of the 7 branch rules fires as an error on a violating level and
##        stays quiet on a legal one.
##   AC3  multiple violations are returned together; every issue is filled;
##        LVL_BRANCH_PILE is never produced.
##   AC4  inclusive boundaries are legal, just-outside values are illegal;
##        VIEWPORT_GRID (10.8 x 19.2) is the fixed design baseline.

const LEVEL_ID := "a1-01"
const GEOMETRY_PATH := "res://scripts/core/level_geometry.gd"
const BRANCH_CODES := [
	"LVL_BRANCH_COUNT",
	"LVL_BRANCH_X",
	"LVL_BRANCH_Y",
	"LVL_BRANCH_UNDER_WATER",
	"LVL_BRANCH_LEN",
	"LVL_BRANCH_DUP",
	"LVL_ANCHOR_ENUM",
]
const VEC_EPSILON := Vector2(0.000001, 0.000001)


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


func _level(branches: Array = [], water_y: float = 0.0) -> Dictionary:
	return {
		"id": LEVEL_ID,
		"water_y": water_y,
		"branches": branches,
	}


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


func _assert_issue_contract(issue: Dictionary, code: String, field: String) -> void:
	assert_bool(issue.get("code") is StringName).is_true()
	assert_str(String(issue.get("code", ""))).is_equal(code)
	assert_str(String(issue.get("severity", ""))).is_equal("error")
	assert_str(String(issue.get("level_id", ""))).is_equal(LEVEL_ID)
	assert_str(String(issue.get("field", ""))).is_equal(field)
	assert_bool(String(issue.get("message", "")).strip_edges() != "").is_true()


func _script_method_names(script: Script) -> Array:
	var names: Array = []
	for method in script.get_script_method_list():
		names.append(String(method.get("name", "")))
	return names


# ---------------------------------------------------------------------------
# AC1 — single entry, pure, all issues, no missing-key check, no can_reach
# ---------------------------------------------------------------------------


func test_ac1_validate_geometry_returns_issue_array_with_contract_fields() -> void:
	var level := _level([_branch({"pos": Vector2(5.0, 5.0), "length": 4.0})])
	var issues: Variant = LevelGeometry.validate_geometry(level)
	assert_bool(issues is Array).is_true()
	assert_bool(issues.size() >= 2).is_true()
	for issue in issues:
		assert_bool(issue is Dictionary).is_true()
		assert_bool(issue.get("code") is StringName).is_true()
		assert_bool(String(issue.get("code", "")).begins_with("LVL_")).is_true()
		assert_str(String(issue.get("severity", ""))).is_equal("error")
		assert_str(String(issue.get("level_id", ""))).is_equal(LEVEL_ID)
		assert_bool(String(issue.get("field", "")) != "").is_true()
		assert_bool(String(issue.get("message", "")) != "").is_true()


func test_ac1_validate_geometry_is_pure_and_leaves_input_untouched() -> void:
	var level := _level([
		_branch({"id": "b1", "pos": Vector2(5.0, 5.0), "length": 4.0}),
		_branch({"id": "b1", "pos": Vector2(-5.0, -2.0), "anchor": "claw"}),
	])
	var before: Dictionary = level.duplicate(true)
	var first: Array = LevelGeometry.validate_geometry(level)
	var second: Array = LevelGeometry.validate_geometry(level)
	assert_dict(level).is_equal(before)
	assert_array(first).is_equal(second)
	# The input is still usable as-is: its vectors and arrays were not swapped.
	assert_bool(level.branches[0].pos is Vector2).is_true()
	assert_bool(level.branches[0].pos == Vector2(5.0, 5.0)).is_true()


func test_ac1_validate_geometry_never_reports_missing_keys_and_never_crashes() -> void:
	var empty: Array = LevelGeometry.validate_geometry({})
	assert_bool("LVL_MISSING" in _codes(empty)).is_false()
	assert_array(empty).is_empty()
	# branches present but every branch field missing: no rule has an input.
	var bare: Array = LevelGeometry.validate_geometry({"id": LEVEL_ID, "branches": [{}]})
	assert_bool("LVL_MISSING" in _codes(bare)).is_false()
	assert_array(bare).is_empty()
	# water_y missing: the Y / UNDER_WATER rules are skipped, not reported missing.
	var no_water: Array = LevelGeometry.validate_geometry({
		"id": LEVEL_ID,
		"branches": [_branch({"pos": Vector2(0.0, 0.0)})],
	})
	assert_bool("LVL_MISSING" in _codes(no_water)).is_false()
	assert_bool("LVL_BRANCH_Y" in _codes(no_water)).is_false()
	assert_bool("LVL_BRANCH_UNDER_WATER" in _codes(no_water)).is_false()
	# Level without id: level_id falls back to the empty StringName.
	var no_id: Array = LevelGeometry.validate_geometry({"branches": [_branch({"pos": Vector2(5.0, 5.0)})]})
	assert_bool(no_id.is_empty()).is_false()
	assert_str(String(no_id[0].level_id)).is_equal("")
	# branches is not an Array: skip branch checks instead of crashing.
	var bad_branches: Array = LevelGeometry.validate_geometry({"id": LEVEL_ID, "branches": "nope"})
	assert_array(bad_branches).is_empty()


func test_ac1_validate_geometry_ignores_unknown_fields() -> void:
	var level := _level([_branch({"pos": Vector2(0.0, 5.0), "unknown_branch_field": 1})], 0.0)
	level["unknown_top_field"] = {"anything": true}
	assert_array(LevelGeometry.validate_geometry(level)).is_empty()


func test_ac1_level_geometry_defines_no_can_reach() -> void:
	var script: Script = load(GEOMETRY_PATH)
	assert_object(script).is_not_null()
	var names := _script_method_names(script)
	assert_bool("can_reach" in names).is_false()
	assert_bool("validate_geometry" in names).is_true()
	var instance: Object = LevelGeometry.new()
	assert_bool(instance.has_method("can_reach")).is_false()
	var source := FileAccess.get_file_as_string(GEOMETRY_PATH)
	var definition := RegEx.create_from_string("(?m)^\\s*(?:@\\w+(?:\\([^\\n]*\\))?\\s+)*(?:static\\s+)?func\\s+can_reach\\b")
	assert_bool(definition.search(source) == null).is_true()


# ---------------------------------------------------------------------------
# AC2 — each of the 7 branch codes fires as error; legal levels stay quiet
# ---------------------------------------------------------------------------


func test_ac2_branch_count_fires_for_empty_and_for_more_than_three() -> void:
	var empty: Array = LevelGeometry.validate_geometry(_level([]))
	var empty_hits := _issues_with_code(empty, "LVL_BRANCH_COUNT")
	assert_int(empty_hits.size()).is_equal(1)
	_assert_issue_contract(empty_hits[0], "LVL_BRANCH_COUNT", "branches")

	var four: Array = []
	for i in 4:
		four.append(_branch({"id": "b%d" % i, "pos": Vector2(-3.0 + i * 2.0, 5.0)}))
	var many: Array = LevelGeometry.validate_geometry(_level(four))
	var many_hits := _issues_with_code(many, "LVL_BRANCH_COUNT")
	assert_int(many_hits.size()).is_equal(1)
	_assert_issue_contract(many_hits[0], "LVL_BRANCH_COUNT", "branches")

	for branch_count in [1, 3]:
		var branches: Array = []
		for i in branch_count:
			branches.append(_branch({"id": "b%d" % i, "pos": Vector2(-3.0 + i * 3.0, 5.0)}))
		var issues: Array = LevelGeometry.validate_geometry(_level(branches))
		assert_bool("LVL_BRANCH_COUNT" in _codes(issues)).is_false()


func test_ac2_branch_x_fires_outside_half_width() -> void:
	for x in [4.6, -4.6]:
		var issues: Array = LevelGeometry.validate_geometry(_level([_branch({"pos": Vector2(x, 5.0)})]))
		var hits := _issues_with_code(issues, "LVL_BRANCH_X")
		assert_int(hits.size()).is_equal(1)
		_assert_issue_contract(hits[0], "LVL_BRANCH_X", "branches[0].pos.x")
	for x in [0.0, 4.0, -4.0]:
		var ok: Array = LevelGeometry.validate_geometry(_level([_branch({"pos": Vector2(x, 5.0)})]))
		assert_bool("LVL_BRANCH_X" in _codes(ok)).is_false()


func test_ac2_branch_y_fires_outside_water_relative_band() -> void:
	for y in [2.9, 13.1]:
		var issues: Array = LevelGeometry.validate_geometry(_level([_branch({"pos": Vector2(0.0, y)})], 0.0))
		var hits := _issues_with_code(issues, "LVL_BRANCH_Y")
		assert_int(hits.size()).is_equal(1)
		_assert_issue_contract(hits[0], "LVL_BRANCH_Y", "branches[0].pos.y")
	for y in [3.1, 8.0, 12.9]:
		var ok: Array = LevelGeometry.validate_geometry(_level([_branch({"pos": Vector2(0.0, y)})], 0.0))
		assert_bool("LVL_BRANCH_Y" in _codes(ok)).is_false()
	# The band follows water_y: -8.8 -> [-5.8, 4.2] (GDD worked example).
	var shifted: Array = LevelGeometry.validate_geometry(_level([_branch({"pos": Vector2(0.0, 4.2)})], -8.8))
	assert_bool("LVL_BRANCH_Y" in _codes(shifted)).is_false()
	var shifted_bad: Array = LevelGeometry.validate_geometry(_level([_branch({"pos": Vector2(0.0, 4.3)})], -8.8))
	assert_bool("LVL_BRANCH_Y" in _codes(shifted_bad)).is_true()


func test_ac2_branch_under_water_fires_at_or_below_water() -> void:
	for y in [0.0, -0.5]:
		var issues: Array = LevelGeometry.validate_geometry(_level([_branch({"pos": Vector2(0.0, y)})], 0.0))
		var hits := _issues_with_code(issues, "LVL_BRANCH_UNDER_WATER")
		assert_int(hits.size()).is_equal(1)
		_assert_issue_contract(hits[0], "LVL_BRANCH_UNDER_WATER", "branches[0].pos.y")
	# Strictly above water is legal; the minimum legal y is water_y + 3.0.
	var ok: Array = LevelGeometry.validate_geometry(_level([_branch({"pos": Vector2(0.0, 3.0)})], 0.0))
	assert_bool("LVL_BRANCH_UNDER_WATER" in _codes(ok)).is_false()
	var shifted_ok: Array = LevelGeometry.validate_geometry(_level([_branch({"pos": Vector2(0.0, 3.1)})], -8.8))
	assert_bool("LVL_BRANCH_UNDER_WATER" in _codes(shifted_ok)).is_false()


func test_ac2_branch_len_fires_outside_half_to_three() -> void:
	for length in [0.4, 3.1]:
		var issues: Array = LevelGeometry.validate_geometry(_level([_branch({"length": length})]))
		var hits := _issues_with_code(issues, "LVL_BRANCH_LEN")
		assert_int(hits.size()).is_equal(1)
		_assert_issue_contract(hits[0], "LVL_BRANCH_LEN", "branches[0].length")
	for length in [0.5, 1.5, 3.0]:
		var ok: Array = LevelGeometry.validate_geometry(_level([_branch({"length": length})]))
		assert_bool("LVL_BRANCH_LEN" in _codes(ok)).is_false()


func test_ac2_branch_dup_fires_for_repeated_ids() -> void:
	var issues: Array = LevelGeometry.validate_geometry(_level([
		_branch({"id": "b1", "pos": Vector2(-1.0, 5.0)}),
		_branch({"id": "b1", "pos": Vector2(1.0, 5.0)}),
	]))
	var hits := _issues_with_code(issues, "LVL_BRANCH_DUP")
	assert_int(hits.size()).is_equal(1)
	_assert_issue_contract(hits[0], "LVL_BRANCH_DUP", "branches[1].id")
	# Three copies: the second and third entries are both reported.
	var triples: Array = LevelGeometry.validate_geometry(_level([
		_branch({"id": "b1", "pos": Vector2(-2.0, 5.0)}),
		_branch({"id": "b1", "pos": Vector2(0.0, 5.0)}),
		_branch({"id": "b1", "pos": Vector2(2.0, 5.0)}),
	]))
	assert_int(_issues_with_code(triples, "LVL_BRANCH_DUP").size()).is_equal(2)
	var ok: Array = LevelGeometry.validate_geometry(_level([
		_branch({"id": "b1", "pos": Vector2(-2.0, 5.0)}),
		_branch({"id": "b2", "pos": Vector2(2.0, 5.0)}),
	]))
	assert_bool("LVL_BRANCH_DUP" in _codes(ok)).is_false()


func test_ac2_anchor_enum_fires_outside_hand_tail() -> void:
	for anchor in ["foot", "HAND", ""]:
		var issues: Array = LevelGeometry.validate_geometry(_level([_branch({"anchor": anchor})]))
		var hits := _issues_with_code(issues, "LVL_ANCHOR_ENUM")
		assert_int(hits.size()).is_equal(1)
		_assert_issue_contract(hits[0], "LVL_ANCHOR_ENUM", "branches[0].anchor")
	for anchor in ["hand", "tail"]:
		var ok: Array = LevelGeometry.validate_geometry(_level([_branch({"anchor": anchor})]))
		assert_bool("LVL_ANCHOR_ENUM" in _codes(ok)).is_false()


# ---------------------------------------------------------------------------
# AC3 — all applicable issues together; every field filled; no LVL_BRANCH_PILE
# ---------------------------------------------------------------------------


func test_ac3_all_applicable_issues_are_returned_together() -> void:
	var level := _level([
		_branch({"id": "b1", "pos": Vector2(5.0, 2.0), "length": 4.0, "anchor": "claw"}),
		_branch({"id": "b1", "pos": Vector2(-5.0, -1.0), "length": 0.1, "anchor": "foot"}),
	])
	var issues: Array = LevelGeometry.validate_geometry(level)
	var codes := _codes(issues)
	for code in ["LVL_BRANCH_X", "LVL_BRANCH_Y", "LVL_BRANCH_UNDER_WATER", "LVL_BRANCH_LEN", "LVL_BRANCH_DUP", "LVL_ANCHOR_ENUM"]:
		assert_bool(code in codes).is_true()
	# No first-error short circuit: one issue per failing rule per branch.
	assert_int(_issues_with_code(issues, "LVL_BRANCH_X").size()).is_equal(2)
	assert_int(_issues_with_code(issues, "LVL_BRANCH_LEN").size()).is_equal(2)
	# Every returned issue is fully filled and uses only GDD LVL_* branch codes.
	for issue in issues:
		_assert_issue_contract(issue, String(issue.code), String(issue.field))
		assert_bool(String(issue.code) in BRANCH_CODES).is_true()
	assert_int(issues.size()).is_equal(10)


func test_ac3_count_and_branch_issues_coexist() -> void:
	var four: Array = [
		_branch({"id": "b1", "pos": Vector2(5.0, 5.0), "length": 4.0, "anchor": "claw"}),
		_branch({"id": "b2", "pos": Vector2(0.0, 5.0)}),
		_branch({"id": "b3", "pos": Vector2(1.0, 5.0)}),
		_branch({"id": "b4", "pos": Vector2(2.0, 5.0)}),
	]
	var issues: Array = LevelGeometry.validate_geometry(_level(four))
	var codes := _codes(issues)
	assert_bool("LVL_BRANCH_COUNT" in codes).is_true()
	assert_bool("LVL_BRANCH_X" in codes).is_true()
	assert_bool("LVL_BRANCH_LEN" in codes).is_true()
	assert_bool("LVL_ANCHOR_ENUM" in codes).is_true()


func test_ac3_branch_pile_is_never_produced() -> void:
	var levels: Array = [
		_level([]),
		_level([_branch({"pos": Vector2(9.0, 20.0), "length": 9.0, "anchor": "x"})]),
		_level([_branch({"pos": Vector2(-9.0, -20.0), "length": 0.01, "anchor": "y"})], -8.8),
		_level([_branch({"id": "b1"}), _branch({"id": "b1"}), _branch({"id": "b1"}), _branch({"id": "b1"})]),
	]
	for level in levels:
		var codes := _codes(LevelGeometry.validate_geometry(level))
		assert_bool("LVL_BRANCH_PILE" in codes).is_false()
		for code in codes:
			assert_bool(code.begins_with("LVL_")).is_true()
			assert_bool(code in BRANCH_CODES).is_true()


# ---------------------------------------------------------------------------
# AC4 — inclusive boundaries; fixed VIEWPORT_GRID design baseline
# ---------------------------------------------------------------------------


func test_ac4_inclusive_boundaries_are_legal() -> void:
	for x in [4.5, -4.5]:
		var issues: Array = LevelGeometry.validate_geometry(_level([_branch({"pos": Vector2(x, 5.0)})]))
		assert_array(_codes(issues)).is_empty()
	for y in [3.0, 13.0]:
		var issues: Array = LevelGeometry.validate_geometry(_level([_branch({"pos": Vector2(0.0, y)})]))
		assert_array(_codes(issues)).is_empty()
	for length in [0.5, 3.0]:
		var issues: Array = LevelGeometry.validate_geometry(_level([_branch({"length": length})]))
		assert_array(_codes(issues)).is_empty()
	var one: Array = LevelGeometry.validate_geometry(_level([_branch({"id": "b1", "pos": Vector2(-4.5, 3.0)})]))
	assert_array(_codes(one)).is_empty()
	var three: Array = LevelGeometry.validate_geometry(_level([
		_branch({"id": "b1", "pos": Vector2(-4.5, 3.0), "length": 0.5, "anchor": "hand"}),
		_branch({"id": "b2", "pos": Vector2(0.0, 13.0), "length": 3.0, "anchor": "tail"}),
		_branch({"id": "b3", "pos": Vector2(4.5, 8.0), "length": 1.5, "anchor": "hand"}),
	]))
	assert_array(_codes(three)).is_empty()


func test_ac4_just_outside_each_boundary_is_illegal() -> void:
	assert_bool("LVL_BRANCH_X" in _codes(LevelGeometry.validate_geometry(_level([_branch({"pos": Vector2(4.6, 5.0)})])))).is_true()
	assert_bool("LVL_BRANCH_X" in _codes(LevelGeometry.validate_geometry(_level([_branch({"pos": Vector2(-4.6, 5.0)})])))).is_true()
	assert_bool("LVL_BRANCH_Y" in _codes(LevelGeometry.validate_geometry(_level([_branch({"pos": Vector2(0.0, 2.9)})])))).is_true()
	assert_bool("LVL_BRANCH_Y" in _codes(LevelGeometry.validate_geometry(_level([_branch({"pos": Vector2(0.0, 13.1)})])))).is_true()
	assert_bool("LVL_BRANCH_LEN" in _codes(LevelGeometry.validate_geometry(_level([_branch({"length": 0.4})])))).is_true()
	assert_bool("LVL_BRANCH_LEN" in _codes(LevelGeometry.validate_geometry(_level([_branch({"length": 3.1})])))).is_true()
	var four: Array = []
	for i in 4:
		four.append(_branch({"id": "b%d" % i, "pos": Vector2(-3.0 + i * 2.0, 5.0)}))
	assert_bool("LVL_BRANCH_COUNT" in _codes(LevelGeometry.validate_geometry(_level(four)))).is_true()


func test_ac4_comparisons_round_to_one_decimal_before_eps() -> void:
	# 4.54 rounds to 4.5 (legal); 4.55 rounds to 4.6 (illegal).
	assert_array(_codes(LevelGeometry.validate_geometry(_level([_branch({"pos": Vector2(4.54, 5.0)})])))).is_empty()
	assert_bool("LVL_BRANCH_X" in _codes(LevelGeometry.validate_geometry(_level([_branch({"pos": Vector2(4.55, 5.0)})])))).is_true()
	# length 3.04 -> 3.0 legal; 3.05 -> 3.1 illegal.
	assert_array(_codes(LevelGeometry.validate_geometry(_level([_branch({"length": 3.04})])))).is_empty()
	assert_bool("LVL_BRANCH_LEN" in _codes(LevelGeometry.validate_geometry(_level([_branch({"length": 3.05})])))).is_true()
	# pos.y 2.96 -> 3.0 legal; 2.94 -> 2.9 illegal.
	assert_array(_codes(LevelGeometry.validate_geometry(_level([_branch({"pos": Vector2(0.0, 2.96)})])))).is_empty()
	assert_bool("LVL_BRANCH_Y" in _codes(LevelGeometry.validate_geometry(_level([_branch({"pos": Vector2(0.0, 2.94)})])))).is_true()


func test_ac4_viewport_grid_default_is_fixed_design_baseline() -> void:
	assert_vector(LevelGeometry.VIEWPORT_GRID).is_equal_approx(Vector2(10.8, 19.2), VEC_EPSILON)
	# The top branch boundary stays water_y + 13.0 no matter which viewport_grid
	# is passed: an actual device height (e.g. 9:20 -> 20.0) never changes it.
	var top := _level([_branch({"pos": Vector2(0.0, 13.0)})], 0.0)
	assert_array(_codes(LevelGeometry.validate_geometry(top))).is_empty()
	assert_array(_codes(LevelGeometry.validate_geometry(top, Vector2(10.8, 22.0)))).is_empty()
	var over := _level([_branch({"pos": Vector2(0.0, 13.1)})], 0.0)
	assert_bool("LVL_BRANCH_Y" in _codes(LevelGeometry.validate_geometry(over, Vector2(10.8, 22.0)))).is_true()
	# Passing the explicit default gives the same result as omitting it.
	var mixed := _level([
		_branch({"id": "b1", "pos": Vector2(5.0, 2.0), "length": 4.0}),
		_branch({"id": "b1", "pos": Vector2(0.0, 5.0), "anchor": "claw"}),
	])
	assert_array(LevelGeometry.validate_geometry(mixed, LevelGeometry.VIEWPORT_GRID)) \
		.is_equal(LevelGeometry.validate_geometry(mixed))
