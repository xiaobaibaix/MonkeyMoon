extends GdUnitTestSuite
## Story 010 — missing-key boundaries.
##
## R10 (D2): a missing required level JSON field reports `LVL_MISSING` naming
## the real field path and stops at that level; it is never defaulted.
## R11 (CI): a `MonkeyKind` `.tres` missing a required key fails the text lint,
## which names the file and the key.
##
## All inputs are in-memory strings/dictionaries — no file, clock or RNG access.

const LEVEL_ID := "level-missing-key-fixture"
const TRES_PATH := "res://data/monkeys/fat.tres"


func _base_level() -> Dictionary:
	return {
		"schema_version": 1,
		"id": LEVEL_ID,
		"act": 1,
		"index": 1,
		"title": "missing-key fixture",
		"branches": [
			{"id": "br1", "pos": [1, 7], "angle": -90, "length": 2, "grip": 0, "anchor": "hand"},
			{"id": "br2", "pos": [-1, 6], "angle": -90, "length": 2, "grip": 1.5, "anchor": "hand"},
		],
		"pool": [
			{"id": "n1", "kind": "normal"},
			{"id": "f1", "kind": "fat"},
		],
		"moon_type": "water",
		"moon_pos": [1, 2.5],
		"moon_radius": 0.45,
		"water_y": 1.2,
		"teaches": [],
		"wind": 0.0,
		"env": {},
		"tutorial": null,
		"par": 1,
		"optimal": 1,
	}


func _parse(level: Dictionary) -> Dictionary:
	return LevelJson.parse(JSON.stringify(level).to_utf8_buffer(), MonkeyCatalog.kind_db())


func _tres_text() -> String:
	return "\n".join([
		"[gd_resource type=\"Resource\" script_class=\"MonkeyKind\" load_steps=2 format=3]",
		"",
		"[ext_resource type=\"Script\" path=\"res://scripts/core/monkey_kind.gd\" id=\"1_monkey_kind\"]",
		"",
		"[resource]",
		"script = ExtResource(\"1_monkey_kind\")",
		"id = &\"fat\"",
		"display_name = \"胖猴\"",
		"weight = 2.0",
		"capacity = 4.0",
		"length = 2.2",
		"hand_anchors = 1",
		"tail_anchors = 0",
		"shear_factor = 1.0",
	])


func _tres_without(key: String) -> String:
	var kept: Array[String] = []
	for line in _tres_text().split("\n"):
		if line.begins_with(key + " = "):
			continue
		kept.append(line)
	return "\n".join(kept)


func test_fixture_is_valid_before_any_key_is_removed() -> void:
	var result := _parse(_base_level())
	assert_bool(result.ok).is_true()
	assert_array(result.issues).is_empty()
	assert_dict(result.level).is_not_empty()


func test_missing_branch_grip_reports_missing_field_and_stops_at_that_level() -> void:
	var level := _base_level()
	var branch: Dictionary = level.branches[1]
	branch.erase("grip")
	var result := _parse(level)
	assert_bool(result.ok).is_false()
	assert_array(result.issues).has_size(1)
	var issue: Dictionary = result.issues[0]
	assert_str(String(issue.code)).is_equal("LVL_MISSING")
	assert_str(String(issue.level_id)).is_equal(LEVEL_ID)
	assert_str(String(issue.field)).is_equal("branches[1].grip")
	assert_str(String(issue.message)).is_equal("missing field branches[1].grip")
	assert_str(String(result.error)).is_equal("LVL_MISSING: missing field branches[1].grip")
	# The level is not built at all, so no default (grip = 0) can leak downstream.
	assert_dict(result.level).is_empty()
	assert_bool(result.level.has("branches")).is_false()


func test_explicit_default_grip_is_valid_while_missing_grip_is_not() -> void:
	var explicit := _base_level()
	var branch: Dictionary = explicit.branches[0]
	branch["grip"] = 0
	assert_bool(_parse(explicit).ok).is_true()
	var missing := _base_level()
	var dropped: Dictionary = missing.branches[0]
	dropped.erase("grip")
	var bad := _parse(missing)
	assert_bool(bad.ok).is_false()
	assert_str(String(bad.issues[0].code)).is_equal("LVL_MISSING")
	assert_str(String(bad.issues[0].field)).is_equal("branches[0].grip")


func test_every_required_branch_key_is_reported_at_its_real_index() -> void:
	for key in LevelJson.REQUIRED_BRANCH:
		var level := _base_level()
		var branch: Dictionary = level.branches[1]
		branch.erase(key)
		var result := _parse(level)
		assert_bool(result.ok).is_false()
		assert_array(result.issues).has_size(1)
		var issue: Dictionary = result.issues[0]
		assert_str(String(issue.code)).is_equal("LVL_MISSING")
		assert_str(String(issue.field)).is_equal("branches[1]." + key)
		assert_str(String(issue.message)).is_equal("missing field branches[1]." + key)
		assert_dict(result.level).is_empty()


func test_every_required_top_level_key_is_reported_as_missing_field() -> void:
	for key in LevelJson.REQUIRED_TOP:
		var level := _base_level()
		level.erase(key)
		var result := _parse(level)
		assert_bool(result.ok).is_false()
		assert_array(result.issues).has_size(1)
		var issue: Dictionary = result.issues[0]
		assert_str(String(issue.code)).is_equal("LVL_MISSING")
		assert_str(String(issue.field)).is_equal(key)
		assert_str(String(issue.message)).is_equal("missing field " + key)
		assert_dict(result.level).is_empty()


func test_missing_schema_version_is_owned_by_d1_not_lvl_missing() -> void:
	var level := _base_level()
	level.erase("schema_version")
	var result := _parse(level)
	assert_bool(result.ok).is_false()
	assert_array(result.issues).has_size(1)
	var issue: Dictionary = result.issues[0]
	assert_str(String(issue.code)).is_equal("LEVEL_SCHEMA_VERSION")
	assert_bool(String(issue.message).contains("missing field")).is_false()


func test_missing_pool_kind_is_lvl_missing_with_pool_index() -> void:
	var level := _base_level()
	var piece: Dictionary = level.pool[1]
	piece.erase("kind")
	var result := _parse(level)
	assert_bool(result.ok).is_false()
	assert_array(result.issues).has_size(1)
	var issue: Dictionary = result.issues[0]
	assert_str(String(issue.code)).is_equal("LVL_MISSING")
	assert_str(String(issue.field)).is_equal("pool[1].kind")
	assert_str(String(issue.message)).is_equal("missing field pool[1].kind")
	assert_dict(result.level).is_empty()


func test_strict_json_gate_runs_before_missing_key_reports() -> void:
	var level := _base_level()
	var branch: Dictionary = level.branches[0]
	branch.erase("grip")
	var text := JSON.stringify(level)
	# trailing comma: invalid JSON and a missing grip at the same time
	text = text.substr(0, text.length() - 1) + ",}"
	var result := LevelJson.parse(text.to_utf8_buffer(), MonkeyCatalog.kind_db())
	assert_bool(result.ok).is_false()
	assert_array(result.issues).has_size(1)
	assert_str(String(result.issues[0].code)).is_equal("LEVEL_JSON_STRICT")
	assert_bool(String(result.issues[0].message).contains("missing field")).is_false()


func test_only_e10_optional_keys_are_defaulted() -> void:
	var level := _base_level()
	for key in ["teaches", "wind", "env", "tutorial"]:
		level.erase(key)
	var result := _parse(level)
	assert_bool(result.ok).is_true()
	assert_array(result.issues).is_empty()
	var parsed: Dictionary = result.level
	assert_array(parsed.teaches).is_empty()
	assert_float(float(parsed.wind)).is_equal(0.0)
	assert_dict(parsed.env).is_empty()
	assert_bool(parsed.has("tutorial")).is_true()
	assert_bool(parsed.tutorial == null).is_true()
	# Required branch keys are not defaulted: the explicit grip survives as given.
	assert_float(float(parsed.branches[0].grip)).is_equal(0.0)
	assert_float(float(parsed.branches[1].grip)).is_equal(1.5)


func test_complete_tres_passes_lint_without_optional_color_or_scene() -> void:
	var issues: Array[String] = MonkeyTresLint.check_text(TRES_PATH, _tres_text())
	assert_array(issues).is_empty()


func test_tres_missing_shear_factor_fails_lint_naming_file_and_key() -> void:
	var issues: Array[String] = MonkeyTresLint.check_text(TRES_PATH, _tres_without("shear_factor"))
	assert_array(issues).has_size(1)
	assert_str(issues[0]).contains(TRES_PATH)
	assert_str(issues[0]).contains("shear_factor")
	assert_str(issues[0]).contains("missing key")


func test_tres_lint_reports_every_required_key() -> void:
	for key in MonkeyTresLint.REQUIRED_KEYS:
		var issues: Array[String] = MonkeyTresLint.check_text(TRES_PATH, _tres_without(key))
		assert_array(issues).has_size(1)
		assert_str(issues[0]).contains(TRES_PATH)
		assert_str(issues[0]).contains(key)


func test_tres_lint_ignores_comments_and_other_sections() -> void:
	var text := _tres_text().replace("shear_factor = 1.0", "; shear_factor = 1.0")
	text = text.replace(
		"[ext_resource type=\"Script\"",
		"shear_factor = 1.0\n[ext_resource type=\"Script\""
	)
	var issues: Array[String] = MonkeyTresLint.check_text(TRES_PATH, text)
	assert_array(issues).has_size(1)
	assert_str(issues[0]).contains("shear_factor")


func test_tres_without_resource_section_fails_lint() -> void:
	var issues: Array[String] = MonkeyTresLint.check_text(
		TRES_PATH, "[gd_resource type=\"Resource\" format=3]\n"
	)
	assert_array(issues).has_size(1)
	assert_str(issues[0]).contains("missing [resource] section")
