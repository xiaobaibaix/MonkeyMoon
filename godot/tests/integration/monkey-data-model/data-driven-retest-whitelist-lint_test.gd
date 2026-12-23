extends GdUnitTestSuite
## Story 011 — 数据驱动重测与数值白名单 lint（Integration）.
## GDD: design/gdd/monkey-data-model.md (TR-monkey-data-003 / TR-monkey-data-020).
## ADR-0002 / ADR-0003: numbers come only from MonkeyKind + the constant table.
##
## AC mapping:
##   AC1 test_ac1_...  changing fat capacity 4.0 -> 5.0 in memory moves the first
##                     breaking joint of the specified fixture level from the
##                     fixture's expected `J_a` to its expected `J_b`, with no
##                     code change. Level id and both expected break points live
##                     in the fixture JSON, not in this test.
##   AC2 test_ac2_...  the whitelist lint passes on the real tree and fails on
##                     constructed hardcoded monkey numbers outside the whitelist
##                     (file + line + token reported).

const FIXTURE_PATH := "res://tests/fixtures/monkey-data-model/fat-capacity-retest.json"
const FAT_TRES_PATH := "res://data/monkeys/fat.tres"
const EPSILON := 0.000001

var _fat: MonkeyKind
var _saved_capacity := -1.0


func before_test() -> void:
	_fat = MonkeyCatalog.get_kind("fat")
	if _fat != null:
		_saved_capacity = _fat.capacity


func after_test() -> void:
	# The in-memory override simulates a data edit; always restore the shared
	# catalog resource so other suites see the real 4.0 value again.
	if _fat != null and _saved_capacity >= 0.0:
		_fat.capacity = _saved_capacity


# ---------------------------------------------------------------------------
# AC1 — 数据驱动重测：fat C 4.0 -> 5.0，指定夹具关的断点从 J_a 移到 J_b
# ---------------------------------------------------------------------------

func test_ac1_fat_capacity_4_to_5_moves_fixture_break_from_j_a_to_j_b() -> void:
	# Arrange — fixture carries the level id, chain data and both expected breaks.
	var fixture := _load_fixture()
	var level_id := String(fixture.get("level_id", ""))
	assert_str(level_id).is_not_empty()
	assert_str(level_id).is_equal("fixture-fat-capacity-retest")
	var override: Dictionary = fixture.get("capacity_override", {})
	assert_str(String(override.get("kind_id", ""))).is_equal("fat")
	var capacity_from := float(override.get("from", -1.0))
	var capacity_to := float(override.get("to", -1.0))
	var expected_at_4 := String(fixture.get("expected_break_at_capacity_4", ""))
	var expected_at_5 := String(fixture.get("expected_break_at_capacity_5", ""))
	# The expected break points are explicit and distinct, not "something changed".
	assert_str(expected_at_4).is_equal("J_a")
	assert_str(expected_at_5).is_equal("J_b")
	assert_str(expected_at_4).is_not_equal(expected_at_5)
	var joints: Dictionary = fixture.get("joints", {})
	assert_bool(joints.has(expected_at_4)).is_true()
	assert_bool(joints.has(expected_at_5)).is_true()

	# The repository data is the starting point (never edited by this test).
	assert_object(_fat).is_not_null()
	assert_float(_fat.capacity).is_equal_approx(capacity_from, EPSILON)
	assert_float(capacity_from).is_equal_approx(4.0, EPSILON)
	assert_float(capacity_to).is_equal_approx(5.0, EPSILON)
	var fat_tres_before := _read_text(FAT_TRES_PATH)
	assert_str(fat_tres_before).contains("capacity = 4.0")

	var chain := _build_chain(fixture)
	var wind_active := bool(fixture.get("wind_active", false))

	# Act (C = 4.0) — real repo data, no code change.
	var evals_at_4 := LoadEvaluator.new().evaluate_all(chain, 1, wind_active)
	var first_at_4 := _first_break(evals_at_4, chain)

	# Assert (C = 4.0) — the fixture's first break is J_a, with the documented windows.
	assert_str(first_at_4).is_equal(expected_at_4)
	assert_bool(bool(evals_at_4[expected_at_4]["overloaded"])).is_true()
	assert_bool(bool(evals_at_4[expected_at_5]["overloaded"])).is_true()
	assert_float(float(evals_at_4[expected_at_4]["window_s"])).is_equal_approx(3.2, EPSILON)
	assert_float(float(evals_at_4[expected_at_5]["window_s"])).is_equal_approx(3.4, EPSILON)
	_assert_fixture_windows(evals_at_4, fixture.get("expected_windows_at_capacity_4", {}))
	assert_float(float(evals_at_4[expected_at_4]["l_eff"])).is_equal_approx(4.6, EPSILON)
	assert_float(float(evals_at_4[expected_at_4]["c_eff"])).is_equal_approx(4.0, EPSILON)
	assert_float(float(evals_at_4[expected_at_5]["l_eff"])).is_equal_approx(3.2, EPSILON)
	assert_float(float(evals_at_4[expected_at_5]["c_eff"])).is_equal_approx(3.0, EPSILON)

	# Act (C = 5.0) — data-only change: in-memory override on the cached fat kind,
	# new chain_version so the (chain_version, wind_active) cache is not reused.
	_fat.capacity = capacity_to
	var evals_at_5 := LoadEvaluator.new().evaluate_all(chain, 2, wind_active)
	var first_at_5 := _first_break(evals_at_5, chain)

	# Assert (C = 5.0) — the fixture's first break is now J_b (explicit, different).
	assert_str(first_at_5).is_equal(expected_at_5)
	assert_str(first_at_5).is_not_equal(expected_at_4)
	assert_bool(bool(evals_at_5[expected_at_5]["overloaded"])).is_true()
	# Parent-capacity kernel (GDD load-solver R2/F2): J_a's parent is fat, so raising
	# fat C 4.0 -> 5.0 makes J_a safe (4.6 <= 5.0) and J_b becomes the first break.
	assert_bool(bool(evals_at_5[expected_at_4]["overloaded"])).is_false()
	assert_float(float(evals_at_5[expected_at_4]["c_eff"])).is_equal_approx(5.0, EPSILON)
	assert_float(float(evals_at_5[expected_at_4]["window_s"])).is_equal_approx(0.0, EPSILON)
	assert_float(float(evals_at_5[expected_at_5]["window_s"])).is_equal_approx(3.4, EPSILON)
	_assert_fixture_windows(evals_at_5, fixture.get("expected_windows_at_capacity_5", {}))
	# Under the parent-capacity kernel J_a (parent fat) and J_b (parent normal) are the
	# only joints that ever overload; J_c/J_d/J_e and the branch-root J_r (INF) stay safe.
	assert_bool(bool(evals_at_5["J_c"]["overloaded"])).is_false()
	assert_bool(bool(evals_at_5["J_d"]["overloaded"])).is_false()
	assert_bool(bool(evals_at_5["J_e"]["overloaded"])).is_false()
	assert_bool(bool(evals_at_5["J_r"]["overloaded"])).is_false()
	assert_int(evals_at_5.size()).is_equal(6)

	# The repo .tres was never rewritten: the change was data in memory only.
	var fat_tres_after := _read_text(FAT_TRES_PATH)
	assert_str(fat_tres_after).is_equal(fat_tres_before)


func _assert_fixture_windows(evals: Dictionary, expected: Dictionary) -> void:
	assert_bool(expected.is_empty()).is_false()
	for jid in expected:
		assert_float(float(evals[jid]["window_s"])).is_equal_approx(float(expected[jid]), EPSILON)


func _load_fixture() -> Dictionary:
	var text := _read_text(FIXTURE_PATH)
	assert_str(text).is_not_empty()
	var parsed: Variant = JSON.parse_string(text)
	assert_bool(parsed is Dictionary).is_true()
	return parsed


func _read_text(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	assert_object(file).is_not_null()
	if file == null:
		return ""
	var text := file.get_as_text()
	file.close()
	return text


func _build_chain(fixture: Dictionary) -> Dictionary:
	var nodes: Dictionary = {}
	for nid in fixture.get("nodes", {}):
		var raw: Dictionary = fixture["nodes"][nid]
		var pos: Array = raw.get("position", [0.0, 0.0])
		nodes[String(nid)] = {
			"kind_id": String(raw.get("kind_id", "")),
			"position": Vector2(float(pos[0]), float(pos[1])),
			"sick": bool(raw.get("sick", false)),
			"state": String(raw.get("state", "MOUNTED")),
			"parent_joint": String(raw.get("parent_joint", "")),
		}
	var joints: Dictionary = {}
	for jid in fixture.get("joints", {}):
		var raw: Dictionary = fixture["joints"][jid]
		var anchor: Array = raw.get("parent_anchor", [0.0, 0.0])
		joints[String(jid)] = {
			"state": String(raw.get("state", "STABLE")),
			"parent_owner": String(raw.get("parent_owner", "")),
			"child_node": String(raw.get("child_node", "")),
			"parent_anchor": Vector2(float(anchor[0]), float(anchor[1])),
		}
	return {"nodes": nodes, "joints": joints}


## Mirrors `attempt_runtime._break_before` / `_joint_depth`
## (godot/scripts/application/attempt_runtime.gd:595-621): a STRAINING joint's
## `window_left` starts at `window_s` when it enters the state
## (`_refresh_load_state`, same file 458-466) and every joint ticks down by the
## same LOGICAL_TICK, so same-tick selection compares `window_s` first, then the
## shallower joint, then the lexicographic joint id.
func _first_break(evals: Dictionary, chain: Dictionary) -> String:
	var exhausted: Array = []
	for jid in evals:
		if bool(evals[jid]["overloaded"]):
			exhausted.append(String(jid))
	if exhausted.is_empty():
		return ""
	var joints: Dictionary = chain["joints"]
	var nodes: Dictionary = chain["nodes"]
	exhausted.sort_custom(func(a, b): return _break_before(String(a), String(b), evals, joints, nodes))
	return String(exhausted[0])


func _break_before(a: String, b: String, evals: Dictionary, joints: Dictionary, nodes: Dictionary) -> bool:
	var wa := float(evals[a]["window_s"])
	var wb := float(evals[b]["window_s"])
	if absf(wa - wb) > 1e-9:
		return wa < wb
	var da := _joint_depth(a, joints, nodes)
	var db := _joint_depth(b, joints, nodes)
	if da != db:
		return da < db
	return a < b


func _joint_depth(jid: String, joints: Dictionary, nodes: Dictionary) -> int:
	var depth := 0
	if not joints.has(jid):
		return 0
	var node_id := String(joints[jid]["child_node"])
	var cur_joint := String(nodes[node_id].get("parent_joint", ""))
	while cur_joint != "" and joints.has(cur_joint):
		depth += 1
		var owner := String(joints[cur_joint]["parent_owner"])
		if not owner.begins_with("mn:"):
			break
		node_id = owner.substr(3)
		cur_joint = String(nodes[node_id].get("parent_joint", ""))
	return depth


# ---------------------------------------------------------------------------
# AC2 — 白名单 lint：真实代码树 PASS；白名单外的猴子数值 FAIL（文件+行+token）
# ---------------------------------------------------------------------------

func test_ac2_lint_passes_on_real_tree_and_reports_no_offenders() -> void:
	var result: Dictionary = MonkeyNumbersLint.check_tree()
	var files := int(result.get("files", 0))
	var issues: Array = result.get("issues", [])
	assert_int(files).is_greater(0)
	assert_array(issues).is_empty()
	# The real whitelist is still present and recognized.
	assert_bool(MonkeyNumbersLint.is_whitelisted("res://data/monkeys/fat.tres")).is_true()
	assert_bool(MonkeyNumbersLint.is_whitelisted("res://scripts/core/monkey_constants.gd")).is_true()
	assert_bool(MonkeyNumbersLint.is_whitelisted("res://scripts/core/monkey_numbers_lint.gd")).is_false()


func test_ac2_lint_fails_on_hardcoded_monkey_numbers_outside_whitelist() -> void:
	var cases := [
		{
			"path": "res://scripts/gameplay/example.gd",
			"text": "func f():\n\tcapacity = 4.0\n",
			"line": 2,
			"token": "4.0",
		},
		{
			"path": "res://scripts/gameplay/example.gd",
			"text": "const SICK_C := 0.67\n",
			"line": 1,
			"token": "0.67",
		},
		{
			"path": "res://scripts/gameplay/example.gd",
			"text": "var beta = 0.25\n",
			"line": 1,
			"token": "0.25",
		},
		{
			"path": "res://scripts/gameplay/example.gd",
			"text": "func f(kind: MonkeyKind):\n\tvar shear := kind.shear_factor * 0.6\n",
			"line": 2,
			"token": "0.6",
		},
		{
			"path": "res://scripts/gameplay/example.gd",
			"text": "func f(kind: MonkeyKind):\n\treturn kind.capacity * 0.67\n",
			"line": 2,
			"token": "0.67",
		},
		{
			"path": "res://scripts/gameplay/example.gd",
			"text": "var table := {\"weight\": 0.6}\n",
			"line": 1,
			"token": "0.6",
		},
		{
			"path": "res://scripts/gameplay/example.gd",
			"text": "const FAT_CAPACITY := 4.0\n",
			"line": 1,
			"token": "4.0",
		},
		{
			"path": "res://data/other/fat_copy.tres",
			"text": "[resource]\ncapacity = 4.0\n",
			"line": 2,
			"token": "4.0",
		},
	]
	for c in cases:
		var issues: Array[String] = MonkeyNumbersLint.check_text(String(c["path"]), String(c["text"]))
		assert_int(issues.size()).is_equal(1)
		if issues.is_empty():
			continue
		assert_str(issues[0]).contains(String(c["path"]))
		assert_str(issues[0]).contains(":%d:" % int(c["line"]))
		assert_str(issues[0]).contains("'%s'" % String(c["token"]))
	# A non-.tres file under the monkey data directory is not whitelisted.
	var fake := MonkeyNumbersLint.check_text("res://data/monkeys/fat.gd", "capacity = 4.0\n")
	assert_int(fake.size()).is_equal(1)
	# A look-alike constant script path is not whitelisted either.
	var copy := MonkeyNumbersLint.check_text("res://scripts/core/monkey_constants_copy.gd", "const SICK_C := 0.67\n")
	assert_int(copy.size()).is_equal(1)


func test_ac2_lint_allows_whitelist_and_unrelated_numeric_contexts() -> void:
	# Whitelist: the six MonkeyKind .tres files and the constant table may carry numbers.
	var whitelisted_tres := MonkeyNumbersLint.check_text(
		"res://data/monkeys/fat.tres",
		"[resource]\nweight = 2.0\ncapacity = 4.0\nshear_factor = 1.0\n"
	)
	assert_array(whitelisted_tres).is_empty()
	var whitelisted_constants := MonkeyNumbersLint.check_text(
		"res://scripts/core/monkey_constants.gd",
		"const SICK_C := 0.67\nconst SICK_W := 0.6\nconst BETA := 0.25\nconst WIND_MULT := 1.5\nconst LIFT_SHARE := 0.5\n"
	)
	assert_array(whitelisted_constants).is_empty()
	# Same-valued numbers in non-monkey contexts must NOT be flagged: colours,
	# geometry, window/animation constants, and snake-case unrelated names.
	var unrelated := MonkeyNumbersLint.check_text(
		"res://scripts/presentation/example.gd",
		"\tvar c := Color(0.67, 0.6, 0.25, 1.0)\n"
			+ "\tvar p := Vector2(0.4, 0.8)\n"
			+ "\tvar r := Rect2(0.25, 0.4, 0.8, 4.0)\n"
			+ "\tconst SNAP_ENTER := 0.6\n"
			+ "\tconst WINDOW_MIN := 1.2\n"
			+ "\tconst SNAP_RADIUS := 0.25\n"
			+ "\t# capacity = 4.0 in a comment is documentation, not data\n"
			+ "\tprint(\"capacity = 4.0 is not code\")\n"
	)
	assert_array(unrelated).is_empty()
	# Level-validation rules whose names merely start with `sick` are NOT monkey
	# balance numbers (level_validator.gd SICK_MAX_PER_LEVEL := 3, sick_count := 0).
	var level_rules := MonkeyNumbersLint.check_text(
		"res://scripts/core/example_validator.gd",
		"const SICK_MAX_PER_LEVEL := 3\n"
			+ "const SICK_FREE_MAX_GLOBAL_ORDINAL := 10\n"
			+ "func f():\n\tvar sick_count := 0\n"
	)
	assert_array(level_rules).is_empty()
	# Reading the numbers through the constant table is the allowed path.
	var via_constants := MonkeyNumbersLint.check_text(
		"res://scripts/core/load_solver.gd",
		"func f(kind: MonkeyKind, sick: bool) -> float:\n"
			+ "\tvar c: float = MonkeyConstants.effective_capacity(kind, sick)\n"
			+ "\tvar w: float = MonkeyConstants.effective_weight(kind, sick)\n"
			+ "\treturn c * MonkeyConstants.SICK_C + w * MonkeyConstants.SICK_W + MonkeyConstants.BETA\n"
	)
	assert_array(via_constants).is_empty()
