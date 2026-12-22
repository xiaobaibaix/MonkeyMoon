extends GdUnitTestSuite
## Story 015 — moon-reach ownership (Logic).
## GDD: design/gdd/scene-and-level-structure.md (TR-scene-level-011),
##      design/gdd/moon-reach.md (F1/F2/F4, R1), design/gdd/level-data-and-validation.md (#6 R5).
## ADR-0004 / ADR-0003: #9 is the single owner of the moon-reach criterion;
## #1 never defines/exports `can_reach`; #6 calls #9 directly.
##
## AC mapping:
##   AC1  LevelGeometry defines/exports no `can_reach` (method table + source scan).
##   AC2  #6 LevelValidator calls MoonReach.can_reach_any; REACH_HALF_BODY/REACH_EPS
##        are defined only in moon_reach.gd and are not copied into the validator.
##   AC3  F1/R1 fixture: anchor + 0.5 outward reaches a moon circle of radius + 0.02.

const GeometryPath := "res://scripts/core/level_geometry.gd"
const ValidatorPath := "res://scripts/core/level_validator.gd"
const MoonReachPath := "res://scripts/core/moon_reach.gd"
const MOON_RADIUS := 0.55


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------


func _source(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _script_method_names(script: Script) -> Array:
	var names: Array = []
	for method in script.get_script_method_list():
		names.append(String(method.get("name", "")))
	return names


func _gd_files(root: String) -> Array:
	var out: Array = []
	var dir := DirAccess.open(root)
	if dir == null:
		return out
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if not entry.begins_with("."):
			var full := root.path_join(entry)
			if dir.current_is_dir():
				out.append_array(_gd_files(full))
			elif entry.ends_with(".gd"):
				out.append(full)
		entry = dir.get_next()
	dir.list_dir_end()
	return out


func _reach_fixture(moon_pos: Vector2, moon_radius: float = MOON_RADIUS) -> Dictionary:
	# Node centre (0,0), HAND anchor at (0,0.5) -> F1 dir (0,1) -> p_reach (0,1.0).
	return {
		"level": {"moon_pos": moon_pos, "moon_radius": moon_radius},
		"nodes": {"n1": {"state": "MOUNTED", "position_state": "Mounted", "position": Vector2.ZERO}},
		"ports": [{
			"id": "mn:n1:HAND",
			"type": "HAND",
			"owner_id": "mn:n1",
			"anchor_grid": Vector2(0.0, 0.5),
			"anchor_pos": Vector2(0.0, -50.0),
			"normal": Vector2(0.0, 1.0),
		}],
	}


func _raw_reachable_level() -> Dictionary:
	# Same geometry band as slice level 01: branch anchor [1,5], one normal
	# piece hangs at [1,4]; its HAND anchor is [1,3] (0.5 away from the moon)
	# and its F1 reach point is [1,2.5] == moon_pos. The anchor alone is outside
	# moon_radius + REACH_EPS = 0.47, so this fixture only passes via F1.
	return {
		"schema_version": 1,
		"id": "story-015-fixture",
		"act": 1,
		"index": 11,
		"title": "story 015 fixture",
		"teaches": [],
		"branches": [{"id": "br1", "pos": [1, 7], "angle": -90, "length": 2, "grip": 0, "anchor": "hand"}],
		"pool": [{"id": "n1", "kind": "normal", "sick": false, "decoy": false}],
		"moon_type": "water",
		"moon_pos": [1, 2.5],
		"moon_radius": 0.45,
		"water_y": 1.2,
		"wind": 0,
		"env": {},
		"tutorial": null,
		"par": 1,
		"optimal": 1,
	}


# ---------------------------------------------------------------------------
# AC1 — LevelGeometry does not define/export `can_reach`
# ---------------------------------------------------------------------------


func test_ac1_level_geometry_method_table_has_no_can_reach() -> void:
	var script: Script = load(GeometryPath)
	assert_object(script).is_not_null()
	assert_bool("can_reach" in _script_method_names(script)).is_false()
	var instance: Object = LevelGeometry.new()
	assert_bool(instance.has_method("can_reach")).is_false()
	var instance_names: Array = []
	for method in instance.get_method_list():
		instance_names.append(String(method.get("name", "")))
	assert_bool("can_reach" in instance_names).is_false()


func test_ac1_level_geometry_source_defines_no_can_reach() -> void:
	var definition := RegEx.create_from_string("(?m)^\\s*(?:@\\w+(?:\\([^\\n]*\\))?\\s+)*(?:static\\s+)?(?:func|var)\\s+can_reach\\b")
	assert_bool(definition.search(_source(GeometryPath)) != null).is_false()


# ---------------------------------------------------------------------------
# AC2 — #6 calls #9 directly; reach constants live only in moon_reach.gd
# ---------------------------------------------------------------------------


func test_ac2_moon_reach_exposes_the_f4_entry_point() -> void:
	var names := _script_method_names(load(MoonReachPath))
	assert_bool("can_reach_any" in names).is_true()
	assert_bool("find_candidate" in names).is_true()


func test_ac2_validator_calls_moon_reach_and_keeps_no_reach_formula() -> void:
	var source := _source(ValidatorPath)
	assert_bool(RegEx.create_from_string("MoonReach\\.can_reach_any\\s*\\(").search(source) != null).is_true()
	assert_bool(source.contains("REACH_HALF_BODY")).is_false()
	assert_bool(source.contains("REACH_EPS")).is_false()
	assert_bool(RegEx.create_from_string("(?m)^\\s*const\\s+REACH_\\w+").search(source) != null).is_false()
	assert_bool(RegEx.create_from_string("(?m)^\\s*(?:static\\s+)?func\\s+(?:fits_moon|can_reach)\\b").search(source) != null).is_false()


func test_ac2_reach_constants_defined_only_in_moon_reach() -> void:
	var definition := RegEx.create_from_string("(?m)^\\s*const\\s+(?:REACH_HALF_BODY|REACH_EPS)\\b")
	var owners: Array = []
	for path in _gd_files("res://scripts"):
		if definition.search(_source(path)) != null:
			owners.append(path)
	owners.sort()
	assert_array(owners).contains_exactly([MoonReachPath])
	assert_float(MoonReach.REACH_HALF_BODY).is_equal_approx(0.5, 0.0000001)
	assert_float(MoonReach.REACH_EPS).is_equal_approx(0.02, 0.0000001)


func test_ac2_validator_reach_uses_f1_extension_via_moon_reach() -> void:
	# Anchor is 0.5 from the moon (outside 0.45 + 0.02) while p_reach is exactly
	# at moon_pos, so PASS proves #6 consumes #9's F1 extension, not an old anchor
	# approximation.
	var raw := _raw_reachable_level()
	var parsed := LevelJson.parse(JSON.stringify(raw).to_utf8_buffer(), MonkeyCatalog.kind_db())
	assert_bool(parsed.ok).is_true()
	var report := LevelValidator.validate_level(parsed.level, MonkeyCatalog.kind_db())
	assert_str(report.status).is_equal("PASS")
	assert_int(report.found_min_used).is_equal(1)
	assert_str(report.segments.reach.status).is_equal("PASS")


func test_ac2_validator_terminal_check_follows_f1_r1_geometry() -> void:
	var level := {"pool": [{"id": "n1", "kind": "normal"}], "branches": [], "moon_radius": MOON_RADIUS}
	var layout := {"nodes": {"mn:n1": Vector2.ZERO}}
	var ports: Array = LevelGeometry.ports_at(level, layout.nodes)
	assert_array(ports).is_not_empty()
	# HAND anchor (0,-1) -> F1 reach point (0,-1.5).
	# Moon at (0,-2.05): d(p_reach)=0.55 <= 0.57 -> reachable.
	var reachable := {"moon_pos": Vector2(0.0, -2.05), "moon_radius": MOON_RADIUS}
	assert_bool(LevelValidator._can_reach_any(reachable, layout, ports, {})).is_true()
	# Moon at (0,-2.10): d(p_reach)=0.60 > 0.57 -> not reachable.
	var too_far := {"moon_pos": Vector2(0.0, -2.10), "moon_radius": MOON_RADIUS}
	assert_bool(LevelValidator._can_reach_any(too_far, layout, ports, {})).is_false()


# ---------------------------------------------------------------------------
# AC3 — F1/R1 fixture: anchor + REACH_HALF_BODY must enter radius + REACH_EPS
# ---------------------------------------------------------------------------


func test_ac3_f1_reach_point_extends_half_body_outward() -> void:
	var fixture := _reach_fixture(Vector2(0.0, 1.55))
	var point := MoonReach.reach_point(fixture.ports[0], fixture.nodes["n1"])
	assert_float(point.x).is_equal_approx(0.0, 0.000001)
	assert_float(point.y).is_equal_approx(1.0, 0.000001)
	# Anchor alone is 1.05 from the moon, outside r+eps=0.57; only the 0.5
	# extension puts p_reach inside the circle.
	assert_float(Vector2(0.0, 0.5).distance_to(fixture.level.moon_pos)).is_greater(MOON_RADIUS + 0.02)
	var candidate := MoonReach.find_candidate(fixture.level, fixture.nodes, fixture.ports)
	assert_bool(candidate.is_empty()).is_false()
	assert_str(String(candidate.get("node_id", ""))).is_equal("n1")
	assert_str(String(candidate.get("port_id", ""))).is_equal("mn:n1:HAND")
	var candidate_point: Vector2 = candidate.point
	assert_float(candidate_point.distance_to(fixture.level.moon_pos)).is_less_equal(MOON_RADIUS + 0.02)
	assert_bool(MoonReach.can_reach_any(fixture.level, fixture.nodes, fixture.ports)).is_true()


func test_ac3_boundary_radius_plus_eps_is_reachable() -> void:
	# d = 1.5 - 1.0 = 0.5 == 0.48 + REACH_EPS -> win (<=). 0.48 + 0.02 and the
	# float32 Vector2 coordinates are exactly representable, so this is a true
	# equality-boundary fixture rather than a value rounded inside the circle.
	var fixture := _reach_fixture(Vector2(0.0, 1.5), 0.48)
	var distance := Vector2(0.0, 1.0).distance_to(fixture.level.moon_pos)
	assert_float(distance).is_equal_approx(0.48 + MoonReach.REACH_EPS, 0.0000001)
	assert_bool(MoonReach.can_reach_any(fixture.level, fixture.nodes, fixture.ports)).is_true()
	assert_bool(MoonReach.find_candidate(fixture.level, fixture.nodes, fixture.ports).is_empty()).is_false()


func test_ac3_beyond_radius_plus_eps_is_not_reachable() -> void:
	# d = 1.60 - 1.0 = 0.60 > moon_radius + REACH_EPS -> not a win.
	var fixture := _reach_fixture(Vector2(0.0, 1.60))
	assert_bool(MoonReach.can_reach_any(fixture.level, fixture.nodes, fixture.ports)).is_false()
	assert_bool(MoonReach.find_candidate(fixture.level, fixture.nodes, fixture.ports).is_empty()).is_true()


func test_ac3_tail_anchor_uses_direction_from_node_centre() -> void:
	# GDD F1 example: TAIL_A anchor (1.2, 5.6), node centre (0, 5.6)
	# -> dir (1,0) -> p_reach (1.7, 5.6).
	var port := {
		"id": "mn:n1:TAIL_A",
		"type": "TAIL_A",
		"owner_id": "mn:n1",
		"anchor_grid": Vector2(1.2, 5.6),
		"anchor_pos": Vector2(120.0, -560.0),
		"normal": Vector2(1.0, 0.0),
	}
	var node := {"state": "MOUNTED", "position_state": "Mounted", "position": Vector2(0.0, 5.6)}
	var point := MoonReach.reach_point(port, node)
	assert_float(point.x).is_equal_approx(1.7, 0.000001)
	assert_float(point.y).is_equal_approx(5.6, 0.000001)
	# Put the moon circle so only p_reach (not the anchor) is inside it.
	var level := {"moon_pos": Vector2(2.27, 5.6), "moon_radius": 0.55}
	var nodes := {"n1": node}
	assert_bool(MoonReach.can_reach_any(level, nodes, [port])).is_true()
