extends GdUnitTestSuite
## Story 005 — 13 validation-fixture pairs (26 JSON files).
## GDD: design/gdd/scene-and-level-structure.md (assertion table; TR-scene-level-012/013/015)
## ADR-0004: fixtures live under data/levels/fixtures/, are full level JSON with
## schema_version 1 and fixture:true, and pass D1 strict JSON.
## LVL_MISSING is produced by D2 in LevelJson.parse; LVL_CHAIN_BAND is a
## non-blocking warning; the withdrawn LVL_BRANCH_PILE is never produced.
##
## AC mapping:
##   AC1  one ok + one fail fixture for each of the 13 codes; all are complete
##        strict-JSON levels with fixture:true; each ok fixture is clean, each
##        fail fixture emits its target code; LVL_MISSING goes through D2.
##   AC2  the legal extreme branch (pos.y = water_y + 3.0, length = 3.0,
##        angle = -90) never produces LVL_BRANCH_PILE.
##   AC3  the over-band pool fixture emits only a LVL_CHAIN_BAND warning and
##        still parses (loading is not blocked).
##
## Loader boundary (known thin-slice state, not a fixture defect): the 12
## geometry codes are validated directly with LevelGeometry.validate_geometry
## on the fixture dictionary. LevelJson.parse still carries legacy geometry
## gates (LEVEL_BRANCH_COUNT, LEVEL_BRANCH_POS, LEVEL_BRANCH_LENGTH,
## LEVEL_BRANCH_ID, LEVEL_FIELD, LEVEL_BRANCH_ANCHOR, LVL_MOON_SIZE,
## LVL_MOON_SIDE, LVL_MOON_X, LVL_MOON_HUD, LVL_MOON_OVERLAP), so the 11
## geometry-negative fixtures that are invalid on one of those rules are
## rejected by parse before validate_geometry can run; they are still
## D1-valid and are checked here directly. The 13 ok fixtures and
## chain_band_fail are geometry-legal and must (and do) parse.
##
## GDD coupling: LVL_BRANCH_UNDER_WATER is a strict sub-condition of the
## LVL_BRANCH_Y lower bound (pos.y <= water_y implies pos.y < water_y + 3.0),
## so branch_under_water_fail emits both codes and nothing else. Every other
## negative emits exactly its own target code.

const FIXTURES_DIR := "res://data/levels/fixtures"
const LEVELS_DIR := "res://data/levels"
const BRANCH_PILE := "LVL_BRANCH_PILE"

## The 13 assertion-table codes with their fixture slug. Each pair is
## <slug>_ok.json / <slug>_fail.json.
const FIXTURE_PAIRS: Array = [
	{"code": "LVL_BRANCH_COUNT", "slug": "branch_count"},
	{"code": "LVL_BRANCH_X", "slug": "branch_x"},
	{"code": "LVL_BRANCH_Y", "slug": "branch_y"},
	{"code": "LVL_BRANCH_DUP", "slug": "branch_dup"},
	{"code": "LVL_BRANCH_UNDER_WATER", "slug": "branch_under_water"},
	{"code": "LVL_BRANCH_LEN", "slug": "branch_len"},
	{"code": "LVL_ANCHOR_ENUM", "slug": "anchor_enum"},
	{"code": "LVL_MOON_RADIUS", "slug": "moon_radius"},
	{"code": "LVL_MOON_SIDE", "slug": "moon_side"},
	{"code": "LVL_MOON_X", "slug": "moon_x"},
	{"code": "LVL_MOON_UI", "slug": "moon_ui"},
	{"code": "LVL_CHAIN_BAND", "slug": "chain_band"},
	{"code": "LVL_MISSING", "slug": "missing"},
]


func _read_bytes(path: String) -> PackedByteArray:
	assert_bool(FileAccess.file_exists(path)).is_true()
	return FileAccess.get_file_as_bytes(path)


func _read_json(path: String) -> Dictionary:
	var text := _read_bytes(path).get_string_from_utf8()
	var strict := StrictJson.new().parse(text)
	assert_bool(bool(strict.get("ok", false))).is_true()
	var value: Variant = strict.get("value")
	assert_bool(value is Dictionary).is_true()
	if not (value is Dictionary):
		return {}
	return value


func _parse_fixture(path: String) -> Dictionary:
	return LevelJson.parse(_read_bytes(path), MonkeyCatalog.kind_db())


func _codes(issues: Array) -> Array:
	var codes: Array = []
	for issue in issues:
		codes.append(String(issue.get("code", "")))
	return codes


func _json_file_names(dir_path: String) -> Array:
	var names: Array = []
	var dir := DirAccess.open(dir_path)
	assert_bool(dir != null).is_true()
	if dir == null:
		return names
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if not entry.begins_with(".") and not dir.current_is_dir() and entry.ends_with(".json"):
			names.append(entry)
		entry = dir.get_next()
	dir.list_dir_end()
	names.sort()
	return names


func _sorted(entries: Array) -> Array:
	var copy := entries.duplicate()
	copy.sort()
	return copy


func test_ac1_fixture_directory_has_exactly_one_ok_and_one_fail_for_each_of_the_13_codes() -> void:
	var expected: Array = []
	for pair in FIXTURE_PAIRS:
		var slug := String(pair["slug"])
		expected.append("%s_ok.json" % slug)
		expected.append("%s_fail.json" % slug)
	expected.sort()
	assert_int(FIXTURE_PAIRS.size()).is_equal(13)
	assert_array(_json_file_names(FIXTURES_DIR)).is_equal(expected)


func test_ac1_every_fixture_is_strict_json_with_schema_version_1_and_fixture_true() -> void:
	var names := _json_file_names(FIXTURES_DIR)
	assert_int(names.size()).is_equal(26)
	for file_name in names:
		var data := _read_json(FIXTURES_DIR.path_join(String(file_name)))
		assert_int(int(data.get("schema_version", 0))).is_equal(1)
		assert_bool(data.get("fixture", false) is bool).is_true()
		assert_bool(bool(data.get("fixture", false))).is_true()


func test_ac1_fixtures_are_complete_levels_except_the_single_missing_negative() -> void:
	for pair in FIXTURE_PAIRS:
		var slug := String(pair["slug"])
		for state in ["ok", "fail"]:
			var file_name := "%s_%s.json" % [slug, state]
			var data := _read_json(FIXTURES_DIR.path_join(file_name))
			if file_name == "missing_fail.json":
				# The LVL_MISSING negative omits exactly one required key.
				var absent: Array = []
				for key in LevelJson.REQUIRED_TOP:
					if not data.has(key):
						absent.append(String(key))
				assert_array(absent).is_equal(["water_y"])
				continue
			for key in LevelJson.REQUIRED_TOP:
				assert_bool(data.has(key)).is_true()
			assert_bool(data.get("branches") is Array).is_true()
			for branch in data.get("branches", []):
				for key in LevelJson.REQUIRED_BRANCH:
					assert_bool(branch.has(key)).is_true()
			assert_bool(data.get("pool") is Array).is_true()
			for item in data.get("pool", []):
				for key in LevelJson.REQUIRED_POOL:
					assert_bool(item.has(key)).is_true()


func test_ac1_positive_fixtures_are_clean_and_never_emit_their_target_code() -> void:
	for pair in FIXTURE_PAIRS:
		var code := String(pair["code"])
		var data := _read_json(FIXTURES_DIR.path_join("%s_ok.json" % String(pair["slug"])))
		var issues: Array = LevelGeometry.validate_geometry(data)
		var codes := _codes(issues)
		assert_bool(code in codes).is_false()
		assert_array(codes).is_equal([])


func test_ac1_negative_fixtures_emit_their_target_code_with_expected_severity() -> void:
	for pair in FIXTURE_PAIRS:
		var code := String(pair["code"])
		if code == "LVL_MISSING":
			continue
		var data := _read_json(FIXTURES_DIR.path_join("%s_fail.json" % String(pair["slug"])))
		var issues: Array = LevelGeometry.validate_geometry(data)
		var hits: Array = []
		for issue in issues:
			if String(issue.get("code", "")) == code:
				hits.append(issue)
		assert_int(hits.size()).is_equal(1)
		if hits.is_empty():
			continue
		var expected_severity := "warning" if code == "LVL_CHAIN_BAND" else "error"
		assert_str(String(hits[0].get("severity", ""))).is_equal(expected_severity)


func test_ac1_negative_fixtures_emit_no_unrelated_codes() -> void:
	for pair in FIXTURE_PAIRS:
		var code := String(pair["code"])
		if code == "LVL_MISSING":
			continue
		var data := _read_json(FIXTURES_DIR.path_join("%s_fail.json" % String(pair["slug"])))
		var codes := _codes(LevelGeometry.validate_geometry(data))
		var expected: Array = [code]
		if code == "LVL_BRANCH_UNDER_WATER":
			# GDD coupling: pos.y <= water_y also violates the LVL_BRANCH_Y
			# lower bound; the validator reports both codes and nothing else.
			expected = ["LVL_BRANCH_Y", "LVL_BRANCH_UNDER_WATER"]
		assert_array(_sorted(codes)).is_equal(_sorted(expected))
		assert_bool(BRANCH_PILE in codes).is_false()


func test_ac1_missing_negative_is_reported_by_d2_through_level_json_parse() -> void:
	var fail_path := FIXTURES_DIR.path_join("missing_fail.json")
	var result := _parse_fixture(fail_path)
	assert_bool(bool(result.get("ok", true))).is_false()
	var issues: Array = result.get("issues", [])
	assert_int(issues.size()).is_equal(1)
	if issues.size() == 1:
		var issue: Dictionary = issues[0]
		assert_str(String(issue.get("code", ""))).is_equal("LVL_MISSING")
		assert_str(String(issue.get("field", ""))).is_equal("water_y")
		assert_str(String(issue.get("message", ""))).is_equal("missing field water_y")
		# D2's _issue shape is {code, level_id, field, message}; severity is a
		# LevelGeometry.validate_geometry concept and is absent here.
		assert_bool(issue.has("severity")).is_false()
	assert_str(String(result.get("error", ""))).is_equal("LVL_MISSING: missing field water_y")
	assert_bool((result.get("level", {}) as Dictionary).is_empty()).is_true()
	# validate_geometry does not own missing keys; D2 does.
	var raw := _read_json(fail_path)
	assert_bool("LVL_MISSING" in _codes(LevelGeometry.validate_geometry(raw))).is_false()
	# The matching positive fixture is complete and parses cleanly.
	var ok := _parse_fixture(FIXTURES_DIR.path_join("missing_ok.json"))
	assert_bool(bool(ok.get("ok", false))).is_true()
	assert_array(ok.get("issues", [])).is_empty()


func test_ac1_geometry_legal_fixtures_parse_through_level_json() -> void:
	var names: Array = []
	for pair in FIXTURE_PAIRS:
		names.append("%s_ok.json" % String(pair["slug"]))
	names.append("chain_band_fail.json")
	for file_name in names:
		var result := _parse_fixture(FIXTURES_DIR.path_join(String(file_name)))
		assert_bool(bool(result.get("ok", false))).is_true()
		assert_array(result.get("issues", [])).is_empty()
		assert_dict(result.get("level", {})).is_not_empty()


func test_ac2_legal_extreme_branch_never_produces_lvl_branch_pile() -> void:
	for pair in FIXTURE_PAIRS:
		var data := _read_json(FIXTURES_DIR.path_join("%s_ok.json" % String(pair["slug"])))
		var water_y := float(data.get("water_y", 0.0))
		var branch: Dictionary = data["branches"][0]
		branch["pos"] = [0, water_y + 3.0]
		branch["length"] = 3.0
		branch["angle"] = -90
		# Pin the AC's exact legal extreme values.
		assert_float(float(branch["pos"][1])).is_equal(water_y + 3.0)
		assert_float(float(branch["length"])).is_equal(3.0)
		assert_float(float(branch["angle"])).is_equal(-90.0)
		var codes := _codes(LevelGeometry.validate_geometry(data))
		assert_bool(BRANCH_PILE in codes).is_false()
		assert_array(codes).is_equal([])


func test_ac3_chain_band_negative_is_warning_only_and_does_not_block_parse() -> void:
	var kind_db: Dictionary[StringName, MonkeyKind] = MonkeyCatalog.kind_db()
	var fail_path := FIXTURES_DIR.path_join("chain_band_fail.json")
	var fail_data := _read_json(fail_path)
	var fail_total := 0.0
	for item in fail_data.get("pool", []):
		fail_total += float(kind_db[StringName(String(item["kind"]))].length)
	assert_float(fail_total).is_greater(13.5)
	var issues: Array = LevelGeometry.validate_geometry(fail_data)
	assert_int(issues.size()).is_equal(1)
	if issues.size() == 1:
		assert_str(String(issues[0].get("code", ""))).is_equal("LVL_CHAIN_BAND")
		assert_str(String(issues[0].get("severity", ""))).is_equal("warning")
	var errors := 0
	for issue in issues:
		if String(issue.get("severity", "")) == "error":
			errors += 1
	assert_int(errors).is_equal(0)
	# Loading is not blocked: the over-band fixture still parses.
	var result := _parse_fixture(fail_path)
	assert_bool(bool(result.get("ok", false))).is_true()
	assert_array(result.get("issues", [])).is_empty()
	assert_int(int((result.get("level", {}) as Dictionary).get("pool", []).size())).is_equal(4)
	# The matching positive fixture sits at or below the band.
	var ok_data := _read_json(FIXTURES_DIR.path_join("chain_band_ok.json"))
	var ok_total := 0.0
	for item in ok_data.get("pool", []):
		ok_total += float(kind_db[StringName(String(item["kind"]))].length)
	assert_float(ok_total).is_less_equal(13.5)
	assert_array(_codes(LevelGeometry.validate_geometry(ok_data))).is_equal([])


func test_formal_level_directories_never_mark_a_level_fixture_true() -> void:
	var checked := 0
	var dir := DirAccess.open(LEVELS_DIR)
	assert_bool(dir != null).is_true()
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if not entry.begins_with(".") and dir.current_is_dir() and entry != "fixtures":
			var sub_path := LEVELS_DIR.path_join(entry)
			for file_name in _json_file_names(sub_path):
				var data := _read_json(sub_path.path_join(String(file_name)))
				assert_bool(bool(data.get("fixture", false))).is_false()
				checked += 1
		entry = dir.get_next()
	dir.list_dir_end()
	assert_bool(checked >= 1).is_true()
