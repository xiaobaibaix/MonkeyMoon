extends GdUnitTestSuite
## Story 009 — decoy and sick level rules (Integration).
## GDD: design/gdd/monkey-data-model.md (TR-monkey-data-005),
##      design/gdd/level-data-and-validation.md (D5/D6/D12b data rules, R1/R5 reachability).
## ADR-0004: the rules run ONLY offline in LevelValidator; runtime never calls it.
##
## AC mapping:
##   AC1 (R5/R1, R3)  decoy/sick pieces never enter a solution; no solution => FAIL "no reachable solution".
##   AC2 (D5)         global ordinals 1..10 must have sick_count == 0.
##   AC3 (D6)         per-level sick_count must be <= 3.
##   AC4 (D12b)       a level must not mix decoy:true with non-decoy sick:true.
##
## Fixtures are raw JSON-compatible dictionaries parsed through LevelJson.parse,
## so every fixture also satisfies the parse contract (branches 1..3, pool 1..9, ...).

const MOON_POS: Array = [1, 2.5]
const MOON_RADIUS := 0.45
const WATER_Y := 1.2
## Default geometry (same band as slice level 01): branch anchor [1,5];
## one normal piece hangs at centre [1,4], its HAND reach point is [1,2.5] == moon.
const DEFAULT_BRANCH := {"id": "br1", "pos": [1, 7], "angle": -90, "length": 2, "grip": 0, "anchor": "hand"}
## Taller branch: anchor [1,7]; one normal piece hangs at [1,6] and CANNOT reach.
## A second normal piece hung from its HAND lands at [1,4] and reaches [1,2.5].
const CHAIN_BRANCH := {"id": "br1", "pos": [1, 8], "angle": -90, "length": 1, "grip": 0, "anchor": "hand"}


func _piece(id: String, sick: bool = false, decoy: bool = false) -> Dictionary:
	return {"id": id, "kind": "normal", "sick": sick, "decoy": decoy}


func _raw_level(index: int, pool: Array, opts: Dictionary = {}) -> Dictionary:
	var branch: Dictionary = opts.get("branch", DEFAULT_BRANCH)
	var par := int(opts.get("par", 1))
	return {
		"schema_version": 1,
		"id": "story-009-fixture",
		"act": int(opts.get("act", 1)),
		"index": index,
		"title": "story 009 fixture",
		"teaches": [],
		"branches": [branch.duplicate(true)],
		"pool": pool,
		"moon_type": "water",
		"moon_pos": MOON_POS.duplicate(),
		"moon_radius": MOON_RADIUS,
		"water_y": WATER_Y,
		"wind": 0,
		"env": {},
		"tutorial": null,
		"par": par,
		"optimal": int(opts.get("optimal", 1)),
	}


func _parse_valid(raw: Dictionary) -> Dictionary:
	var parsed := LevelJson.parse(JSON.stringify(raw).to_utf8_buffer(), MonkeyCatalog.kind_db())
	assert_bool(parsed.ok).is_true()
	return parsed.level


func _validate(raw: Dictionary, options: Dictionary = {}) -> Dictionary:
	return LevelValidator.validate_level(_parse_valid(raw), MonkeyCatalog.kind_db(), options)


func _codes(report: Dictionary) -> Array:
	var out: Array = []
	for issue in report.get("issues", []):
		out.append(String(issue.get("code", "")))
	return out


func _messages(report: Dictionary) -> String:
	var parts: PackedStringArray = []
	for issue in report.get("issues", []):
		parts.append(String(issue.get("message", "")))
	return "\n".join(parts)


func _has_code(report: Dictionary, code: String) -> bool:
	return code in _codes(report)


# ---------------------------------------------------------------------------
# AC1 — R5 reachability search excludes decoy and sick pieces; R1 FAIL message
# ---------------------------------------------------------------------------


func test_ac1_healthy_one_piece_level_is_reachable() -> void:
	var report := _validate(_raw_level(11, [_piece("n1")]))
	assert_str(report.status).is_equal("PASS")
	assert_int(report.found_min_used).is_equal(1)
	assert_int(report.states_explored).is_equal(2)
	assert_array(report.issues).is_empty()
	assert_str(report.segments.reach.status).is_equal("PASS")


func test_ac1_two_healthy_piece_chain_is_reachable_at_depth_2() -> void:
	# Neither piece alone reaches: n1 sits at [1,6], its reach point is [1,4.5].
	# n1 + n2 (n2 on n1's HAND) reaches [1,2.5]. Proves the search explores chains.
	var report := _validate(_raw_level(11, [_piece("n1"), _piece("n2")], {"branch": CHAIN_BRANCH, "par": 2, "optimal": 2}))
	assert_str(report.status).is_equal("PASS")
	assert_int(report.found_min_used).is_equal(2)
	assert_bool(report.states_explored > 1).is_true()
	assert_str(report.segments.reach.status).is_equal("PASS")


func test_ac1_decoy_piece_never_enters_a_solution() -> void:
	# Only n1 + d1 would reach the moon; d1 is decoy:true, so no solution exists.
	var report := _validate(_raw_level(11, [_piece("n1"), _piece("d1", false, true)], {"branch": CHAIN_BRANCH, "par": 2, "optimal": 2}))
	assert_str(report.status).is_equal("FAIL")
	assert_bool(_has_code(report, "R1")).is_true()
	assert_str(_messages(report)).contains("no reachable solution")
	assert_int(report.found_min_used).is_equal(-1)
	assert_str(report.segments.reach.status).is_equal("FAIL")


func test_ac1_sick_piece_never_enters_a_solution() -> void:
	# Only n1 + s1 would reach the moon; s1 is sick:true, so no solution exists.
	var report := _validate(_raw_level(11, [_piece("n1"), _piece("s1", true, false)], {"branch": CHAIN_BRANCH, "par": 2, "optimal": 2}))
	assert_str(report.status).is_equal("FAIL")
	assert_bool(_has_code(report, "R1")).is_true()
	assert_str(_messages(report)).contains("no reachable solution")
	assert_int(report.found_min_used).is_equal(-1)


func test_ac1_sick_and_decoy_piece_never_enters_a_solution() -> void:
	var report := _validate(_raw_level(11, [_piece("n1"), _piece("sd1", true, true)], {"branch": CHAIN_BRANCH, "par": 2, "optimal": 2}))
	assert_str(report.status).is_equal("FAIL")
	assert_bool(_has_code(report, "R1")).is_true()
	assert_str(_messages(report)).contains("no reachable solution")
	assert_int(report.found_min_used).is_equal(-1)


func test_ac1_decoy_only_and_sick_only_levels_have_no_solution() -> void:
	var decoy_only := _validate(_raw_level(11, [_piece("d1", false, true)]))
	assert_str(decoy_only.status).is_equal("FAIL")
	assert_bool(_has_code(decoy_only, "R1")).is_true()
	assert_str(_messages(decoy_only)).contains("no reachable solution")
	assert_int(decoy_only.found_min_used).is_equal(-1)

	var sick_only := _validate(_raw_level(11, [_piece("s1", true, false)]))
	assert_str(sick_only.status).is_equal("FAIL")
	assert_bool(_has_code(sick_only, "R1")).is_true()
	assert_str(_messages(sick_only)).contains("no reachable solution")
	assert_int(sick_only.found_min_used).is_equal(-1)


func test_ac1_healthy_solution_survives_when_decoy_and_sick_pieces_are_also_in_pool() -> void:
	# n1 alone solves; the extra decoy/sick pieces are simply not used.
	var report := _validate(_raw_level(11, [_piece("n1"), _piece("s1", true, false), _piece("d1", false, true)]))
	assert_str(report.status).is_equal("FAIL")  # only the D12b mix fails, not reachability
	assert_bool(_has_code(report, "D12b")).is_true()
	assert_bool(_has_code(report, "R1")).is_false()
	assert_int(report.found_min_used).is_equal(1)
	assert_str(report.segments.reach.status).is_equal("PASS")


func test_ac1_optimal_is_an_integer_count_not_a_piece_set() -> void:
	# `optimal` is only an integer count; no fixture `solution` field is needed.
	var level := _parse_valid(_raw_level(11, [_piece("n1"), _piece("n2")], {"branch": CHAIN_BRANCH, "par": 2, "optimal": 2}))
	assert_bool(level.has("solution")).is_false()
	var report := LevelValidator.validate_level(level, MonkeyCatalog.kind_db())
	assert_int(report.declared_optimal).is_equal(2)
	assert_int(report.found_min_used).is_equal(2)
	assert_str(report.status).is_equal("PASS")


func test_ac1_search_is_deterministic_and_reports_state_budget() -> void:
	var raw := _raw_level(11, [_piece("n1"), _piece("n2"), _piece("n3")], {"branch": CHAIN_BRANCH, "par": 2, "optimal": 2})
	var first := _validate(raw)
	var second := _validate(raw)
	assert_str(first.status).is_equal("PASS")
	assert_int(first.found_min_used).is_equal(second.found_min_used)
	assert_int(first.states_explored).is_equal(second.states_explored)
	assert_int(LevelValidator.SEARCH_STATE_CAP).is_equal(250000)
	assert_int(LevelValidator.VALIDATE_TIMEOUT_MS).is_equal(120000)


func test_ac1_state_cap_override_fails_with_v8_instead_of_no_solution() -> void:
	# Deterministic budget probe: the initial state already fills a cap of 1, so
	# the first expansion must fail with V8 (never be misreported as R1 no solution).
	var report := _validate(_raw_level(11, [_piece("n1"), _piece("n2")], {"branch": CHAIN_BRANCH, "par": 2, "optimal": 2}), {"state_cap": 1})
	assert_str(report.status).is_equal("FAIL")
	assert_bool(_has_code(report, "V8")).is_true()
	assert_bool(_has_code(report, "R1")).is_false()
	assert_str(report.segments.reach.status).is_equal("FAIL")
	assert_int(report.found_min_used).is_equal(-1)


# ---------------------------------------------------------------------------
# AC2 — global ordinals 1..10 must have sick_count == 0
# ---------------------------------------------------------------------------


func test_ac2_sick_piece_in_ordinals_1_to_10_fails() -> void:
	for index in [1, 5, 10]:
		var report := _validate(_raw_level(index, [_piece("n1"), _piece("s1", true, false)]))
		assert_str(report.status).is_equal("FAIL")
		assert_bool(_has_code(report, "D5")).is_true()
		assert_str(report.segments.data.status).is_equal("FAIL")
		# The level is still solvable through n1: only the data rule fails.
		assert_bool(_has_code(report, "R1")).is_false()
		assert_int(report.found_min_used).is_equal(1)


func test_ac2_ordinal_11_is_the_first_level_allowed_to_have_sick_pieces() -> void:
	var report := _validate(_raw_level(11, [_piece("n1"), _piece("s1", true, false)]))
	assert_str(report.status).is_equal("PASS")
	assert_bool(_has_code(report, "D5")).is_false()
	assert_int(report.found_min_used).is_equal(1)


func test_ac2_ordinal_10_without_sick_pieces_passes() -> void:
	var report := _validate(_raw_level(10, [_piece("n1")]))
	assert_str(report.status).is_equal("PASS")
	assert_bool(_has_code(report, "D5")).is_false()


func test_ac2_three_sick_pieces_at_ordinal_10_still_fail_the_early_sick_rule() -> void:
	var report := _validate(_raw_level(10, [_piece("n1"), _piece("s1", true), _piece("s2", true), _piece("s3", true)]))
	assert_str(report.status).is_equal("FAIL")
	assert_bool(_has_code(report, "D5")).is_true()
	assert_bool(_has_code(report, "D6")).is_false()


func test_ac2_rule_uses_global_ordinal_act_offset_plus_index() -> void:
	# act 2 index 1 => global ordinal 25 > 10, so sick pieces are allowed.
	var report := _validate(_raw_level(1, [_piece("n1"), _piece("s1", true, false)], {"act": 2}))
	assert_str(report.status).is_equal("PASS")
	assert_bool(_has_code(report, "D5")).is_false()
	assert_int(report.found_min_used).is_equal(1)


# ---------------------------------------------------------------------------
# AC3 — per-level sick_count must be <= 3
# ---------------------------------------------------------------------------


func test_ac3_more_than_three_sick_pieces_fails() -> void:
	var report := _validate(_raw_level(11, [
		_piece("n1"),
		_piece("s1", true), _piece("s2", true), _piece("s3", true), _piece("s4", true),
	]))
	assert_str(report.status).is_equal("FAIL")
	assert_bool(_has_code(report, "D6")).is_true()
	assert_str(_messages(report)).contains("sick_count=4")
	assert_str(report.segments.data.status).is_equal("FAIL")
	# Still solvable through n1: the failure is the sick-count rule alone.
	assert_int(report.found_min_used).is_equal(1)
	assert_bool(_has_code(report, "R1")).is_false()


func test_ac3_exactly_three_sick_pieces_passes() -> void:
	var report := _validate(_raw_level(11, [
		_piece("n1"),
		_piece("s1", true), _piece("s2", true), _piece("s3", true),
	]))
	assert_str(report.status).is_equal("PASS")
	assert_bool(_has_code(report, "D6")).is_false()
	assert_int(report.found_min_used).is_equal(1)


func test_ac3_zero_sick_pieces_passes() -> void:
	var report := _validate(_raw_level(11, [_piece("n1")]))
	assert_str(report.status).is_equal("PASS")
	assert_bool(_has_code(report, "D6")).is_false()


func test_ac3_sick_count_is_per_level_not_per_pool_position() -> void:
	# Four sick pieces spread over the pool still count as 4 in one level.
	var report := _validate(_raw_level(20, [
		_piece("s1", true), _piece("s2", true), _piece("s3", true), _piece("s4", true), _piece("n1"),
	]))
	assert_str(report.status).is_equal("FAIL")
	assert_bool(_has_code(report, "D6")).is_true()
	assert_str(_messages(report)).contains("sick_count=4")


# ---------------------------------------------------------------------------
# AC4 — decoy:true must not share a level with non-decoy sick:true
# ---------------------------------------------------------------------------


func test_ac4_decoy_with_non_decoy_sick_piece_fails() -> void:
	var report := _validate(_raw_level(11, [
		_piece("n1"), _piece("s1", true, false), _piece("d1", false, true),
	]))
	assert_str(report.status).is_equal("FAIL")
	assert_bool(_has_code(report, "D12b")).is_true()
	assert_str(report.segments.data.status).is_equal("FAIL")
	# n1 still solves, so reachability is not the failing segment.
	assert_int(report.found_min_used).is_equal(1)
	assert_str(report.segments.reach.status).is_equal("PASS")


func test_ac4_sick_and_decoy_piece_may_be_the_levels_sole_sick_piece() -> void:
	var report := _validate(_raw_level(11, [_piece("n1"), _piece("sd1", true, true)]))
	assert_str(report.status).is_equal("PASS")
	assert_bool(_has_code(report, "D12b")).is_false()
	assert_int(report.found_min_used).is_equal(1)


func test_ac4_sick_and_decoy_piece_with_another_decoy_passes() -> void:
	# Both "decoy" flags: there is no non-decoy sick piece, so D12b is satisfied.
	var report := _validate(_raw_level(11, [_piece("n1"), _piece("sd1", true, true), _piece("d2", false, true)]))
	assert_str(report.status).is_equal("PASS")
	assert_bool(_has_code(report, "D12b")).is_false()


func test_ac4_decoy_alone_with_no_sick_pieces_passes() -> void:
	var report := _validate(_raw_level(11, [_piece("n1"), _piece("d1", false, true)]))
	assert_str(report.status).is_equal("PASS")
	assert_bool(_has_code(report, "D12b")).is_false()
	assert_int(report.found_min_used).is_equal(1)


func test_ac4_mixing_rule_is_independent_of_level_ordinal() -> void:
	# Even a level whose ordinal would allow sick pieces (11+) must not mix the two.
	var report := _validate(_raw_level(11, [
		_piece("n1"), _piece("s1", true, false), _piece("d1", false, true),
	]))
	assert_bool(_has_code(report, "D5")).is_false()
	assert_bool(_has_code(report, "D12b")).is_true()
