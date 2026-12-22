extends GdUnitTestSuite
## Story 007 — ports_at offline pure projection.
## GDD: design/gdd/scene-and-level-structure.md
## TR-scene-level-018 / ADR-0003 / ADR-0004.
## ports_at(level, placements) is the offline, pure port projection shared with
## runtime all_ports(): owner_id is a "br:"/"mn:" string, anchor_pos is world
## px, normal is a data-grid unit direction, and accepts(kind) is a Callable.

const VEC_EPSILON := Vector2(0.0001, 0.0001)
const KIND_IDS := ["normal", "longtail", "twintail", "fat", "baby", "spring"]

const BRANCH_HAND := {
	"id": "b1", "pos": Vector2(-2.0, 5.0), "angle": -90.0, "length": 2.0, "anchor": "hand",
}
const BRANCH_TAIL := {
	"id": "b2", "pos": Vector2(2.0, 5.0), "angle": -90.0, "length": 2.0, "anchor": "tail",
}
const BRANCH_LEFT := {
	"id": "b3", "pos": Vector2(1.5, 4.0), "angle": 180.0, "length": 1.5,
}


func _level(pool: Array, branches: Array = []) -> Dictionary:
	return {"pool": pool, "branches": branches}


func _monkey(id: String, kind: String) -> Dictionary:
	return {"id": id, "kind": kind}


func _ports_by_id(ports: Array) -> Dictionary:
	var by_id: Dictionary = {}
	for port in ports:
		by_id[String(port.id)] = port
	return by_id


func _types(ports: Array) -> Array:
	var types: Array = []
	for port in ports:
		types.append(String(port.type))
	types.sort()
	return types


func _ids(ports: Array) -> Array:
	var ids: Array = []
	for port in ports:
		ids.append(String(port.id))
	return ids


# ---------------------------------------------------------------------------
# AC1 — ports_at returns Array[PortSpec]: owner_id is the offline string
#       "br:<branch_id>" / "mn:<pool_id>" (never an Object), anchor_pos is
#       world px, normal is a data-grid unit direction, and accepts(kind)
#       is present; only HAND / TAIL_A / TAIL_B are emitted, never LIFT.
# ---------------------------------------------------------------------------

func test_ac1_ports_at_returns_port_specs_with_offline_string_owners_and_world_px() -> void:
	var level := _level([_monkey("tt", "twintail")], [BRANCH_HAND, BRANCH_TAIL])
	var ports := LevelGeometry.ports_at(level, {"mn:tt": Vector2(1.0, 2.0)})
	assert_int(ports.size()).is_equal(5)
	var owners: Dictionary = {}
	for port in ports:
		for field in ["id", "type", "owner_id", "anchor_pos", "anchor_grid", "normal", "accepts"]:
			assert_bool(port.has(field)).override_failure_message(
				"port %s lacks field %s" % [port.get("id", "?"), field]).is_true()
		var owner_id := String(port.owner_id)
		owners[owner_id] = true
		# owner_id is an offline string with a prefix, never a runtime Object.
		assert_bool(port.owner_id is String).is_true()
		assert_bool(port.owner_id is Object).is_false()
		assert_bool(owner_id.begins_with("br:") or owner_id.begins_with("mn:")).is_true()
		assert_str(String(port.id)).is_equal(owner_id + ":" + String(port.type))
		assert_str(String(port.id)).is_equal(LevelGeometry.port_id(owner_id, String(port.type)))
		# anchor_pos is world px (+y down), derived from the data-grid anchor.
		assert_vector(port.anchor_pos).is_equal_approx(
			LevelGeometry.to_world_px(port.anchor_grid), VEC_EPSILON)
		# normal is a data-grid unit direction, not pixels.
		assert_float((port.normal as Vector2).length()).is_equal_approx(1.0, 0.0001)
		# accepts(kind) is a live Callable on every projected record.
		assert_bool(port.accepts is Callable).is_true()
		assert_bool((port.accepts as Callable).is_valid()).is_true()
	assert_bool(owners.has("br:b1")).is_true()
	assert_bool(owners.has("br:b2")).is_true()
	assert_bool(owners.has("mn:tt")).is_true()


func test_ac1_ports_at_only_emits_hand_and_tail_ports_and_never_lift() -> void:
	var level := _level(
		[_monkey("n", "normal"), _monkey("l", "longtail"), _monkey("t", "twintail")],
		[BRANCH_HAND, BRANCH_TAIL])
	var ports := LevelGeometry.ports_at(level, {
		"mn:n": Vector2(-2.0, 1.0),
		"mn:l": Vector2(0.0, 1.0),
		"mn:t": Vector2(2.0, 1.0),
	})
	assert_int(ports.size()).is_equal(1 + 2 + 3 + 2)
	for port in ports:
		var type_name := String(port.type)
		assert_bool(LevelGeometry.PORT_TYPES.has(type_name)).is_true()
		assert_bool(type_name == "LIFT").is_false()
		assert_bool(String(port.id).ends_with(":LIFT")).is_false()
		assert_bool(String(port.id).ends_with(":" + type_name)).is_true()


func test_ac1_port_accepts_callable_matches_accepts_helper_and_is_legal() -> void:
	# Story 012 contract: the record's accepts(kind) predicate is the single
	# source is_legal() delegates to, and accepts_for(type) rebuilds it.
	var level := _level(
		[_monkey("n", "normal"), _monkey("t", "twintail")],
		[BRANCH_HAND, BRANCH_TAIL])
	var ports := LevelGeometry.ports_at(level, {
		"mn:n": Vector2(-2.0, 1.0),
		"mn:t": Vector2(2.0, 1.0),
	})
	assert_int(ports.size()).is_equal(1 + 3 + 2)
	for port in ports:
		var predicate: Callable = port.accepts
		assert_bool(predicate == LevelGeometry.accepts_for(String(port.type))).is_true()
		for kind_id in KIND_IDS:
			assert_bool(predicate.call(kind_id)).is_true()
			assert_bool(LevelGeometry.accepts(port, kind_id)).is_true()
			assert_bool(LevelGeometry.is_legal(port, kind_id)).is_true()
			# A MonkeyKind object is accepted as well as its id string.
			assert_bool(predicate.call(MonkeyCatalog.get_kind(kind_id))).is_true()
		# Even for non-kind strings the predicate and is_legal agree.
		for kind_id in ["ghost_kind", "", LevelGeometry.LIFT_REQUEST]:
			assert_bool(bool(predicate.call(kind_id))) \
				.is_equal(LevelGeometry.is_legal(port, kind_id))
			assert_bool(LevelGeometry.accepts(port, kind_id)) \
				.is_equal(LevelGeometry.is_legal(port, kind_id))


# ---------------------------------------------------------------------------
# AC2 — normal/longtail/twintail -> 1/2/3 ports per monkey (hand+tail slots);
#       each branch -> exactly 1 port following its anchor; kinds without a
#       tail anchor generate no tail port; deterministic, independent of the
#       placements insertion order.
# ---------------------------------------------------------------------------

func test_ac2_normal_longtail_twintail_generate_one_two_three_ports_per_monkey() -> void:
	var expected := {
		"normal": ["HAND"],
		"longtail": ["HAND", "TAIL_A"],
		"twintail": ["HAND", "TAIL_A", "TAIL_B"],
	}
	for kind_id in expected.keys():
		var single := LevelGeometry.ports_at(
			_level([_monkey("p", kind_id)], []), {"mn:p": Vector2(0.0, 0.0)})
		assert_int(single.size()).is_equal((expected[kind_id] as Array).size())
		assert_array(_types(single)).is_equal(expected[kind_id])
		assert_int(single.size()).is_equal(
			MonkeyCatalog.get_kind(kind_id).hand_anchors + MonkeyCatalog.get_kind(kind_id).tail_anchors)

	var level := _level([
		_monkey("n", "normal"), _monkey("l", "longtail"), _monkey("t", "twintail"),
	], [])
	var ports := LevelGeometry.ports_at(level, {
		"mn:n": Vector2(-2.0, 1.0),
		"mn:l": Vector2(0.0, 1.0),
		"mn:t": Vector2(2.0, 1.0),
	})
	assert_int(ports.size()).is_equal(1 + 2 + 3)
	var by_owner: Dictionary = {}
	for port in ports:
		var owner_id := String(port.owner_id)
		if not by_owner.has(owner_id):
			by_owner[owner_id] = []
		(by_owner[owner_id] as Array).append(String(port.type))
	for owner_id in ["mn:n", "mn:l", "mn:t"]:
		(by_owner[owner_id] as Array).sort()
	assert_array(by_owner["mn:n"]).is_equal(["HAND"])
	assert_array(by_owner["mn:l"]).is_equal(["HAND", "TAIL_A"])
	assert_array(by_owner["mn:t"]).is_equal(["HAND", "TAIL_A", "TAIL_B"])


func test_ac2_each_branch_generates_exactly_one_port_following_its_anchor() -> void:
	var level := _level([], [BRANCH_HAND, BRANCH_TAIL, BRANCH_LEFT])
	var ports := LevelGeometry.ports_at(level, {})
	assert_int(ports.size()).is_equal(3)
	var by_id := _ports_by_id(ports)
	assert_array(by_id.keys()).is_equal(["br:b1:HAND", "br:b2:TAIL_A", "br:b3:HAND"])
	for branch in [BRANCH_HAND, BRANCH_TAIL, BRANCH_LEFT]:
		var type_name := "TAIL_A" if String(branch.get("anchor", "hand")) == "tail" else "HAND"
		var id := LevelGeometry.port_id("br:" + String(branch.id), type_name)
		assert_bool(by_id.has(id)).is_true()
		var port: Dictionary = by_id[id]
		assert_str(String(port.owner_id)).is_equal("br:" + String(branch.id))
		assert_str(String(port.type)).is_equal(type_name)
		assert_vector(port.anchor_grid).is_equal_approx(
			LevelGeometry.branch_anchor_grid(branch), VEC_EPSILON)
		assert_vector(port.anchor_pos).is_equal_approx(
			LevelGeometry.to_world_px(LevelGeometry.branch_anchor_grid(branch)), VEC_EPSILON)
		# A branch HAND and a branch TAIL_A both point up in data-grid space.
		assert_vector(port.normal).is_equal_approx(Vector2(0.0, -1.0), VEC_EPSILON)
	# Each branch contributes exactly one port, never zero and never two.
	var per_branch: Dictionary = {}
	for port in ports:
		var owner_id := String(port.owner_id)
		per_branch[owner_id] = int(per_branch.get(owner_id, 0)) + 1
	for owner_id in ["br:b1", "br:b2", "br:b3"]:
		assert_int(per_branch[owner_id]).is_equal(1)


func test_ac2_twintail_and_longtail_anchors_and_normals_match_the_adr_golden() -> void:
	# ADR-0003 AC-3.2: twintail centre (1,2), L=2.4 ->
	# HAND=(1,0.8)px(100,-80), TAIL_A=(2.2,2)px(220,-200), TAIL_B=(-0.2,2)px(-20,-200).
	var twintail := LevelGeometry.ports_at(
		_level([_monkey("tt", "twintail")], []), {"mn:tt": Vector2(1.0, 2.0)})
	assert_int(twintail.size()).is_equal(3)
	var by_id := _ports_by_id(twintail)
	var golden := {
		"mn:tt:HAND": {"grid": Vector2(1.0, 0.8), "px": Vector2(100.0, -80.0), "normal": Vector2(0.0, -1.0)},
		"mn:tt:TAIL_A": {"grid": Vector2(2.2, 2.0), "px": Vector2(220.0, -200.0), "normal": Vector2(1.0, 0.0)},
		"mn:tt:TAIL_B": {"grid": Vector2(-0.2, 2.0), "px": Vector2(-20.0, -200.0), "normal": Vector2(-1.0, 0.0)},
	}
	for id in golden.keys():
		assert_bool(by_id.has(id)).is_true()
		var port: Dictionary = by_id[id]
		assert_vector(port.anchor_grid).is_equal_approx(golden[id].grid, VEC_EPSILON)
		assert_vector(port.anchor_pos).is_equal_approx(golden[id].px, VEC_EPSILON)
		assert_vector(port.anchor_pos).is_equal_approx(
			LevelGeometry.to_world_px(port.anchor_grid), VEC_EPSILON)
		assert_vector(port.normal).is_equal_approx(golden[id].normal, VEC_EPSILON)

	# longtail centre (0,1), L=3.5 -> HAND=(0,-0.75), TAIL_A=(1.75,1).
	var longtail := _ports_by_id(LevelGeometry.ports_at(
		_level([_monkey("lt", "longtail")], []), {"mn:lt": Vector2(0.0, 1.0)}))
	assert_array(longtail.keys()).is_equal(["mn:lt:HAND", "mn:lt:TAIL_A"])
	assert_vector(longtail["mn:lt:HAND"].anchor_grid).is_equal_approx(Vector2(0.0, -0.75), VEC_EPSILON)
	assert_vector(longtail["mn:lt:TAIL_A"].anchor_grid).is_equal_approx(Vector2(1.75, 1.0), VEC_EPSILON)
	assert_vector(longtail["mn:lt:TAIL_A"].normal).is_equal_approx(Vector2(1.0, 0.0), VEC_EPSILON)


func test_ac2_kinds_without_a_tail_anchor_generate_no_tail_ports() -> void:
	for kind_id in ["normal", "fat", "baby", "spring"]:
		var kind: MonkeyKind = MonkeyCatalog.get_kind(kind_id)
		assert_int(kind.tail_anchors).is_equal(0)
		var ports := LevelGeometry.ports_at(
			_level([_monkey("p", kind_id)], []), {"mn:p": Vector2(0.0, 0.0)})
		assert_array(_types(ports)).is_equal(["HAND"])
		assert_int(ports.size()).is_equal(1)
		assert_str(String(ports[0].id)).is_equal("mn:p:HAND")
		# The only port is the HAND below the centre by half the body length.
		assert_vector(ports[0].anchor_grid).is_equal_approx(
			Vector2(0.0, -kind.length * 0.5), VEC_EPSILON)


func test_ac2_result_is_deterministic_and_independent_of_placements_insertion_order() -> void:
	var level := _level(
		[_monkey("n", "normal"), _monkey("l", "longtail"), _monkey("t", "twintail")],
		[BRANCH_HAND, BRANCH_TAIL])
	var order_a := {
		"mn:n": Vector2(-2.0, 1.0), "mn:l": Vector2(0.0, 1.0), "mn:t": Vector2(2.0, 1.0),
	}
	var order_b := {
		"mn:t": Vector2(2.0, 1.0), "mn:n": Vector2(-2.0, 1.0), "mn:l": Vector2(0.0, 1.0),
	}
	var order_c := {
		"mn:l": Vector2(0.0, 1.0), "mn:t": Vector2(2.0, 1.0), "mn:n": Vector2(-2.0, 1.0),
	}
	assert_array(order_a.keys()).is_not_equal(order_b.keys())
	assert_array(order_b.keys()).is_not_equal(order_c.keys())
	var ports_a := LevelGeometry.ports_at(level, order_a)
	var ports_b := LevelGeometry.ports_at(level, order_b)
	var ports_c := LevelGeometry.ports_at(level, order_c)
	assert_array(ports_a).is_equal(ports_b)
	assert_array(ports_a).is_equal(ports_c)
	# Results come back sorted by id (String order).
	var ids := _ids(ports_a)
	var sorted_ids := ids.duplicate()
	sorted_ids.sort()
	assert_array(ids).is_equal(sorted_ids)
	assert_int(ids.size()).is_equal(1 + 2 + 3 + 2)
	# Repeating the same call projects the exact same records.
	assert_array(LevelGeometry.ports_at(level, order_a)).is_equal(ports_a)


# ---------------------------------------------------------------------------
# AC3 — missing kind/anchor resource -> empty Array (caller reports
#       UNKNOWN_PORT, no estimation); ports_at creates/reads no Node, never
#       reads get_tree(), never calls #5 commit checks, and writes no state.
# ---------------------------------------------------------------------------

func test_ac3_missing_kind_or_anchor_resource_returns_empty_array_without_estimating() -> void:
	# A kind id the catalog does not know.
	var unknown := _level([_monkey("m", "ghost_kind")], [BRANCH_HAND])
	assert_bool(MonkeyCatalog.has_kind("ghost_kind")).is_false()
	var unknown_ports: Variant = LevelGeometry.ports_at(unknown, {"mn:m": Vector2(1.0, 2.0)})
	assert_bool(unknown_ports is Array).is_true()
	assert_array(unknown_ports).is_empty()
	# A pool item with no kind at all.
	var empty_kind := _level([_monkey("m", "")], [BRANCH_HAND])
	assert_array(LevelGeometry.ports_at(empty_kind, {"mn:m": Vector2(1.0, 2.0)})).is_empty()
	# A placement whose pool id has no kind resource in level.pool.
	var known := _level([_monkey("n", "normal")], [BRANCH_HAND])
	assert_array(LevelGeometry.ports_at(known, {"mn:absent": Vector2(1.0, 2.0)})).is_empty()
	# The failed lookup neither adds a kind nor mutates the catalog.
	assert_bool(MonkeyCatalog.has_kind("ghost_kind")).is_false()
	assert_int(MonkeyCatalog.all_ids().size()).is_equal(KIND_IDS.size())


func test_ac3_ports_at_is_pure_and_does_not_mutate_its_inputs() -> void:
	var level := _level(
		[_monkey("n", "normal"), _monkey("t", "twintail")], [BRANCH_HAND])
	var placements := {"mn:n": Vector2(-2.0, 1.0), "mn:t": Vector2(2.0, 1.0)}
	var level_before: Dictionary = level.duplicate(true)
	var placements_before: Dictionary = placements.duplicate(true)
	var first := LevelGeometry.ports_at(level, placements)
	assert_dict(level).is_equal(level_before)
	assert_dict(placements).is_equal(placements_before)
	assert_array(placements.keys()).is_equal(["mn:n", "mn:t"])
	assert_int(first.size()).is_equal(1 + 1 + 3)
	# Repeated calls project identical values.
	var second := LevelGeometry.ports_at(level, placements)
	assert_array(second).is_equal(first)
	# Results are fresh records: mutating one never changes the next projection.
	first[0]["type"] = "LIFT"
	first[0]["anchor_pos"] = Vector2(999.0, 999.0)
	assert_array(LevelGeometry.ports_at(level, placements)).is_equal(second)
	assert_dict(level).is_equal(level_before)
	assert_dict(placements).is_equal(placements_before)


func test_ac3_ports_at_source_is_static_and_never_touches_nodes_tree_or_commit_checks() -> void:
	var source := FileAccess.get_file_as_string("res://scripts/core/level_geometry.gd")
	assert_bool(source.is_empty()).is_false()
	var start := source.find("static func ports_at(")
	assert_int(start).is_greater(0)
	var rest := source.substr(start)
	var end := rest.find("\nstatic func ")
	assert_int(end).is_greater(0)
	var body := rest.substr(0, end)
	assert_bool(body.is_empty()).is_false()
	# TR-scene-level-018: pure projection — no Node/tree access, no #5
	# commit/pick/legality calls, no runtime side effects.
	for forbidden in [
		"get_tree", "get_node", "add_child", "instantiate", "Node",
		"commit_check", "can_pick", "is_legal", "AttemptRuntime",
	]:
		assert_bool(body.contains(forbidden)).override_failure_message(
			"ports_at body must not reference '%s'" % forbidden).is_false()
