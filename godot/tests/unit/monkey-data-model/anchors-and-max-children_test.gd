extends GdUnitTestSuite
## Story 003 — F9 static anchor geometry and derived max_children.
## GDD: design/gdd/monkey-data-model.md (TR-monkey-data-007, -009, -015)
## ADR-0003: LevelGeometry is the only formula host for ports and snap centres.

const EPSILON := 0.000001
const VEC_EPSILON := Vector2(0.001, 0.001)
## Vector2 is float32; pixel anchors around 100 px need a float32-sized tolerance.
const PX_EPSILON := 0.001

## GDD #2 Rule 2 / F7: max_children = hand_anchors + tail_anchors, derived.
const EXPECTED_PORTS := {
	"normal": ["HAND"],
	"longtail": ["HAND", "TAIL_A"],
	"fat": ["HAND"],
	"baby": ["HAND"],
	"twintail": ["HAND", "TAIL_A", "TAIL_B"],
	"spring": ["HAND"],
}

const EXPECTED_MAX_CHILDREN := {
	"normal": 1, "longtail": 2, "fat": 1, "baby": 1, "twintail": 3, "spring": 1,
}

const BRANCH_1 := {"id": "br1", "pos": Vector2(1.0, 7.0), "angle": -90.0, "length": 2.0, "anchor": "hand"}
const BRANCH_2 := {"id": "br2", "pos": Vector2(9.0, 7.0), "angle": -90.0, "length": 2.0, "anchor": "hand"}


func _monkey(id: String, kind: String) -> Dictionary:
	return {"id": id, "kind": kind}


func _branch(id: String, pos: Variant, angle: float, length: float, anchor: String) -> Dictionary:
	return {"id": id, "pos": pos, "angle": angle, "length": length, "anchor": anchor}


func _level(pool: Array, branches: Array = []) -> Dictionary:
	return {"pool": pool, "branches": branches}


func _edge(child: String, parent: String, port: String) -> Dictionary:
	return {"child": child, "parent": parent, "port": port}


func _ports_by_id(ports: Array) -> Dictionary:
	var by_id: Dictionary = {}
	for port in ports:
		by_id[String(port.id)] = port
	return by_id


func _assert_vec(actual: Variant, expected: Vector2) -> void:
	assert_vector(actual).is_equal_approx(expected, VEC_EPSILON)


func _children_by_parent(layout: Dictionary) -> Dictionary:
	var children: Dictionary = {}
	for child in layout.joints.keys():
		var parent := String(layout.joints[child].parent_node)
		if not children.has(parent):
			children[parent] = []
		children[parent].append(String(child))
	return children


func _weight_of(level: Dictionary, node_id: String) -> float:
	var pool_id := node_id.substr(3)
	for item in level.pool:
		if String(item.id) == pool_id:
			var kind: MonkeyKind = MonkeyCatalog.get_kind(String(item.kind))
			assert_object(kind).is_not_null()
			return kind.weight
	assert_bool(false).override_failure_message("unknown pool id %s" % pool_id).is_true()
	return 0.0


func _assert_failed(layout: Dictionary, expected_error: String) -> void:
	assert_bool(bool(layout.ok)).is_false()
	assert_str(String(layout.error)).is_equal(expected_error)
	assert_dict(layout.nodes).is_empty()
	assert_dict(layout.joints).is_empty()


## GDD #2 F9 golden: twintail centre (1.0, 2.0), length 2.4.
func test_twintail_ports_match_f9_golden() -> void:
	var level := _level([_monkey("tt", "twintail")])
	var ports := LevelGeometry.ports_at(level, {"mn:tt": Vector2(1.0, 2.0)})
	assert_int(ports.size()).is_equal(3)
	var by_id := _ports_by_id(ports)
	assert_array(by_id.keys()).is_equal(["mn:tt:HAND", "mn:tt:TAIL_A", "mn:tt:TAIL_B"])

	var hand: Dictionary = by_id["mn:tt:HAND"]
	assert_str(String(hand.type)).is_equal("HAND")
	assert_str(String(hand.owner_id)).is_equal("mn:tt")
	_assert_vec(hand.anchor_pos, Vector2(100.0, -80.0))
	_assert_vec(hand.anchor_grid, Vector2(1.0, 0.8))
	_assert_vec(hand.normal, Vector2(0.0, -1.0))
	assert_float(float(hand.anchor_pos.x)).is_equal_approx(100.0, PX_EPSILON)
	assert_float(float(hand.anchor_pos.y)).is_equal_approx(-80.0, PX_EPSILON)

	var tail_a: Dictionary = by_id["mn:tt:TAIL_A"]
	assert_str(String(tail_a.type)).is_equal("TAIL_A")
	assert_str(String(tail_a.owner_id)).is_equal("mn:tt")
	_assert_vec(tail_a.anchor_pos, Vector2(220.0, -200.0))
	_assert_vec(tail_a.anchor_grid, Vector2(2.2, 2.0))
	_assert_vec(tail_a.normal, Vector2(1.0, 0.0))

	var tail_b: Dictionary = by_id["mn:tt:TAIL_B"]
	assert_str(String(tail_b.type)).is_equal("TAIL_B")
	assert_str(String(tail_b.owner_id)).is_equal("mn:tt")
	_assert_vec(tail_b.anchor_pos, Vector2(-20.0, -200.0))
	_assert_vec(tail_b.anchor_grid, Vector2(-0.2, 2.0))
	_assert_vec(tail_b.normal, Vector2(-1.0, 0.0))

	# anchor_pos_px is always the grid anchor flipped to the world px axis.
	for port in ports:
		_assert_vec(port.anchor_pos, LevelGeometry.grid_to_world_px(port.anchor_grid))


## F9 / F7: the child centre sits below the contact point by its own L/2.
## HAND is the parent's outgoing socket, never the child's top contact point.
func test_snap_center_is_below_contact_by_child_half_length() -> void:
	var level := _level([_monkey("tt", "twintail")])
	var ports := _ports_by_id(LevelGeometry.ports_at(level, {"mn:tt": Vector2(1.0, 2.0)}))
	var hand: Dictionary = ports["mn:tt:HAND"]
	var contact: Vector2 = hand.anchor_grid
	for kind_id in ["normal", "longtail", "fat", "baby", "twintail", "spring"]:
		var kind: MonkeyKind = MonkeyCatalog.get_kind(kind_id)
		assert_object(kind).is_not_null()
		var center := LevelGeometry.snap_center(hand, kind_id)
		_assert_vec(center, contact - Vector2(0.0, kind.length * 0.5))
		assert_float(center.x).is_equal_approx(contact.x, PX_EPSILON)
		assert_bool(center.y < contact.y).is_true()
		_assert_vec(contact - center, Vector2(0.0, kind.length * 0.5))
		assert_bool(center.is_equal_approx(contact)).is_false()

	# normal child L=2.0 -> centre (1.0, 0.8 - 1.0) = (1.0, -0.2).
	_assert_vec(LevelGeometry.snap_center(hand, "normal"), Vector2(1.0, -0.2))
	# The same downward rule applies to a tail port (it is still the child's top).
	var tail_a: Dictionary = ports["mn:tt:TAIL_A"]
	_assert_vec(LevelGeometry.snap_center(tail_a, "normal"), Vector2(2.2, 1.0))


## F7 port set and count per kind; max_children is derived from the same counts.
func test_each_kind_emits_ports_matching_derived_max_children() -> void:
	assert_int(EXPECTED_PORTS.size()).is_equal(6)
	for kind_id in EXPECTED_PORTS:
		var level := _level([_monkey("m", kind_id)])
		var ports := LevelGeometry.ports_at(level, {"mn:m": Vector2(0.0, 0.0)})
		var types: Array = []
		for port in ports:
			types.append(String(port.type))
		types.sort()
		var expected_types: Array = (EXPECTED_PORTS[kind_id] as Array).duplicate()
		expected_types.sort()
		assert_array(types).is_equal(expected_types)
		assert_int(ports.size()).is_equal((EXPECTED_PORTS[kind_id] as Array).size())
		assert_int(MonkeyCatalog.max_children(kind_id)).is_equal(ports.size())
		assert_int(MonkeyCatalog.max_children(kind_id)).is_equal(EXPECTED_MAX_CHILDREN[kind_id])

		# The ports are the only slots: their ids carry the kind's port types.
		var expected_ids: Array = []
		for type_name in expected_types:
			expected_ids.append("mn:m:%s" % type_name)
		var ids: Array = []
		for port in ports:
			ids.append(String(port.id))
			assert_str(String(port.owner_id)).is_equal("mn:m")
		ids.sort()
		assert_array(ids).is_equal(expected_ids)


func test_longtail_hand_and_tail_anchor_positions_follow_length() -> void:
	var level := _level([_monkey("lt", "longtail")])
	var ports := _ports_by_id(LevelGeometry.ports_at(level, {"mn:lt": Vector2(1.0, 2.0)}))
	assert_array(ports.keys()).is_equal(["mn:lt:HAND", "mn:lt:TAIL_A"])
	# L=3.5 -> half 1.75: HAND (1.0, 0.25), TAIL_A (2.75, 2.0).
	var hand: Dictionary = ports["mn:lt:HAND"]
	_assert_vec(hand.anchor_grid, Vector2(1.0, 0.25))
	_assert_vec(hand.anchor_pos, Vector2(100.0, -25.0))
	_assert_vec(hand.normal, Vector2(0.0, -1.0))
	var tail_a: Dictionary = ports["mn:lt:TAIL_A"]
	_assert_vec(tail_a.anchor_grid, Vector2(2.75, 2.0))
	_assert_vec(tail_a.anchor_pos, Vector2(275.0, -200.0))
	_assert_vec(tail_a.normal, Vector2(1.0, 0.0))


## F9: anchors derive from centre + length; no coordinate arrays are stored.
func test_anchor_offsets_are_derived_from_length_without_stored_arrays() -> void:
	for kind_id in EXPECTED_PORTS:
		var kind: MonkeyKind = MonkeyCatalog.get_kind(kind_id)
		assert_object(kind).is_not_null()
		var script: Script = kind.get_script() as Script
		assert_object(script).is_not_null()
		for prop in script.get_script_property_list():
			if int(prop.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE:
				assert_int(int(prop.type)).override_failure_message(
					"%s must not store anchor coordinate arrays" % kind_id
				).is_not_equal(TYPE_ARRAY)

	var level := _level([_monkey("tt", "twintail")])
	var base := _ports_by_id(LevelGeometry.ports_at(level, {"mn:tt": Vector2(1.0, 2.0)}))
	var shifted := _ports_by_id(LevelGeometry.ports_at(level, {"mn:tt": Vector2(4.0, 1.0)}))
	assert_array(base.keys()).is_equal(shifted.keys())
	for port_id in base.keys():
		var delta: Vector2 = shifted[port_id].anchor_grid - base[port_id].anchor_grid
		_assert_vec(delta, Vector2(3.0, -1.0))
		var px_delta: Vector2 = shifted[port_id].anchor_pos - base[port_id].anchor_pos
		_assert_vec(px_delta, Vector2(300.0, 100.0))


func test_ports_order_is_deterministic_regardless_of_placement_order() -> void:
	var level := _level(
		[_monkey("a", "normal"), _monkey("b", "longtail"), _monkey("c", "twintail")],
		[BRANCH_1])
	var first := {"mn:a": Vector2(0.0, 0.0), "mn:b": Vector2(1.0, 0.0), "mn:c": Vector2(2.0, 0.0)}
	var second := {"mn:c": Vector2(2.0, 0.0), "mn:a": Vector2(0.0, 0.0), "mn:b": Vector2(1.0, 0.0)}
	var ports_a := LevelGeometry.ports_at(level, first)
	var ports_b := LevelGeometry.ports_at(level, second)
	assert_array(ports_a).is_equal(ports_b)
	var ids: Array = []
	for port in ports_a:
		ids.append(String(port.id))
	var sorted_ids: Array = ids.duplicate()
	sorted_ids.sort()
	assert_array(ids).is_equal(sorted_ids)


## F5: branch roots always come from level.branches and keep their port ids.
func test_branch_ports_use_f5_anchor_and_branch_port_ids() -> void:
	var level := _level([], [
		_branch("br1", Vector2(1.0, 7.0), -90.0, 2.0, "hand"),
		_branch("tail_branch", [2.0, 6.0], 0.0, 1.5, "tail"),
	])
	var ports := LevelGeometry.ports_at(level, {})
	assert_int(ports.size()).is_equal(2)
	var by_id := _ports_by_id(ports)
	assert_array(by_id.keys()).is_equal(["br:br1:HAND", "br:tail_branch:TAIL_A"])

	var hand: Dictionary = by_id["br:br1:HAND"]
	assert_str(String(hand.owner_id)).is_equal("br:br1")
	_assert_vec(hand.anchor_grid, Vector2(1.0, 5.0))
	_assert_vec(hand.anchor_pos, Vector2(100.0, -500.0))
	_assert_vec(hand.normal, Vector2(0.0, -1.0))

	var tail: Dictionary = by_id["br:tail_branch:TAIL_A"]
	assert_str(String(tail.owner_id)).is_equal("br:tail_branch")
	assert_str(String(tail.type)).is_equal("TAIL_A")
	_assert_vec(tail.anchor_grid, Vector2(3.5, 6.0))
	_assert_vec(tail.anchor_pos, Vector2(350.0, -600.0))


## GDD #1: a missing kind/anchor resource yields an empty Array, never estimates.
func test_missing_kind_resource_returns_empty_ports_without_estimating() -> void:
	var level := _level(
		[_monkey("m", "ghost_kind")],
		[_branch("br1", Vector2(1.0, 7.0), -90.0, 2.0, "hand")])
	assert_bool(MonkeyCatalog.has_kind("ghost_kind")).is_false()
	assert_array(LevelGeometry.ports_at(level, {"mn:m": Vector2(1.0, 2.0)})).is_empty()
	# A placement key without a pool item also has no kind resource.
	assert_array(LevelGeometry.ports_at(level, {"mn:absent": Vector2(1.0, 2.0)})).is_empty()


## F7: normal max_children = 1 (HAND only). The 2nd child is rejected.
func test_normal_parent_rejects_second_child_after_hand_is_filled() -> void:
	var level := _level(
		[_monkey("p", "normal"), _monkey("c1", "normal"), _monkey("c2", "normal")],
		[BRANCH_1])
	var filled := [
		_edge("mn:p", "br:br1", "br:br1:HAND"),
		_edge("mn:c1", "mn:p", "mn:p:HAND"),
	]
	var layout := LevelGeometry.layout_chain(level, filled)
	assert_bool(bool(layout.ok)).is_true()
	assert_str(String(layout.error)).is_equal("OK")
	assert_int(layout.nodes.size()).is_equal(2)
	assert_int(layout.joints.size()).is_equal(2)
	assert_bool(layout.nodes.has("mn:c1")).is_true()
	_assert_vec(layout.nodes["mn:c1"], Vector2(1.0, 2.0))

	# 2nd child on the already occupied HAND slot.
	_assert_failed(
		LevelGeometry.layout_chain(level, filled + [_edge("mn:c2", "mn:p", "mn:p:HAND")]),
		"BAD_EDGE")
	# normal has no TAIL_A port at all.
	_assert_failed(
		LevelGeometry.layout_chain(level, filled + [_edge("mn:c2", "mn:p", "mn:p:TAIL_A")]),
		"UNKNOWN_PORT")


## F7: longtail max_children = 2 (HAND + TAIL_A). The 3rd child is rejected.
func test_longtail_accepts_hand_and_tail_children_but_rejects_a_third() -> void:
	var level := _level(
		[_monkey("p", "longtail"), _monkey("c1", "normal"), _monkey("c2", "normal"), _monkey("c3", "normal")],
		[BRANCH_1])
	var filled := [
		_edge("mn:p", "br:br1", "br:br1:HAND"),
		_edge("mn:c1", "mn:p", "mn:p:HAND"),
		_edge("mn:c2", "mn:p", "mn:p:TAIL_A"),
	]
	var layout := LevelGeometry.layout_chain(level, filled)
	assert_bool(bool(layout.ok)).is_true()
	assert_int(layout.nodes.size()).is_equal(3)
	assert_int(layout.joints.size()).is_equal(3)
	# p centre (1.0, 3.25); HAND P=(1.0, 1.5) -> c1 (1.0, 0.5);
	# TAIL_A P=(2.75, 3.25) -> c2 (2.75, 2.25).
	_assert_vec(layout.nodes["mn:p"], Vector2(1.0, 3.25))
	_assert_vec(layout.nodes["mn:c1"], Vector2(1.0, 0.5))
	_assert_vec(layout.nodes["mn:c2"], Vector2(2.75, 2.25))

	# Both real slots are occupied; longtail emits no TAIL_B.
	_assert_failed(
		LevelGeometry.layout_chain(level, filled + [_edge("mn:c3", "mn:p", "mn:p:HAND")]),
		"BAD_EDGE")
	_assert_failed(
		LevelGeometry.layout_chain(level, filled + [_edge("mn:c3", "mn:p", "mn:p:TAIL_A")]),
		"BAD_EDGE")
	_assert_failed(
		LevelGeometry.layout_chain(level, filled + [_edge("mn:c3", "mn:p", "mn:p:TAIL_B")]),
		"UNKNOWN_PORT")


## F7: twintail max_children = 3 (HAND + TAIL_A + TAIL_B). The 4th child is rejected.
func test_twintail_accepts_three_children_but_rejects_a_fourth() -> void:
	var level := _level(
		[
			_monkey("p", "twintail"), _monkey("c1", "normal"), _monkey("c2", "normal"),
			_monkey("c3", "normal"), _monkey("c4", "normal"),
		],
		[BRANCH_1])
	var filled := [
		_edge("mn:p", "br:br1", "br:br1:HAND"),
		_edge("mn:c1", "mn:p", "mn:p:HAND"),
		_edge("mn:c2", "mn:p", "mn:p:TAIL_A"),
		_edge("mn:c3", "mn:p", "mn:p:TAIL_B"),
	]
	var layout := LevelGeometry.layout_chain(level, filled)
	assert_bool(bool(layout.ok)).is_true()
	assert_int(layout.nodes.size()).is_equal(4)
	assert_int(layout.joints.size()).is_equal(4)
	# p centre (1.0, 3.8); P HAND (1.0, 2.6) -> c1 (1.0, 1.6);
	# P TAIL_A (2.2, 3.8) -> c2 (2.2, 2.8); P TAIL_B (-0.2, 3.8) -> c3 (-0.2, 2.8).
	_assert_vec(layout.nodes["mn:p"], Vector2(1.0, 3.8))
	_assert_vec(layout.nodes["mn:c1"], Vector2(1.0, 1.6))
	_assert_vec(layout.nodes["mn:c2"], Vector2(2.2, 2.8))
	_assert_vec(layout.nodes["mn:c3"], Vector2(-0.2, 2.8))

	for port_id in ["mn:p:HAND", "mn:p:TAIL_A", "mn:p:TAIL_B"]:
		_assert_failed(
			LevelGeometry.layout_chain(level, filled + [_edge("mn:c4", "mn:p", port_id)]),
			"BAD_EDGE")
	_assert_failed(
		LevelGeometry.layout_chain(level, filled + [_edge("mn:c4", "mn:p", "mn:p:TAIL_C")]),
		"UNKNOWN_PORT")
	# The occupied ports still exist in the projection (caller decides occupancy):
	# branch root 1 + twintail 3 + three normal children 1 each = 7.
	assert_int(LevelGeometry.ports_at(level, layout.nodes).size()).is_equal(7)


## TR-monkey-data-007: a node may never have two parents (DAG is void).
func test_child_with_two_parents_is_rejected_as_bad_edge() -> void:
	var level := _level([_monkey("c", "normal")], [BRANCH_1, BRANCH_2])
	var edges := [
		_edge("mn:c", "br:br1", "br:br1:HAND"),
		_edge("mn:c", "br:br2", "br:br2:HAND"),
	]
	_assert_failed(LevelGeometry.layout_chain(level, edges), "BAD_EDGE")

	# The same child cannot hang from a monkey parent and a branch root either.
	var monkey_level := _level(
		[_monkey("p", "normal"), _monkey("c", "normal")],
		[BRANCH_1, BRANCH_2])
	var mixed := [
		_edge("mn:p", "br:br1", "br:br1:HAND"),
		_edge("mn:c", "br:br2", "br:br2:HAND"),
		_edge("mn:c", "mn:p", "mn:p:HAND"),
	]
	_assert_failed(LevelGeometry.layout_chain(monkey_level, mixed), "BAD_EDGE")

	# Duplicate identical edge is also a second edge for the same child.
	_assert_failed(
		LevelGeometry.layout_chain(level, [
			_edge("mn:c", "br:br1", "br:br1:HAND"),
			_edge("mn:c", "br:br1", "br:br1:HAND"),
		]),
		"BAD_EDGE")


## TR-monkey-data-007: two branch roots form one forest; each joint has exactly
## one parent and 0..max_children children; a post-order traversal is safe.
func test_two_branch_forest_is_single_parent_forest_with_postorder_sums() -> void:
	var level := _level(
		[
			_monkey("n1", "normal"), _monkey("l1", "longtail"), _monkey("t1", "twintail"),
			_monkey("b1", "baby"), _monkey("n2", "normal"), _monkey("n3", "normal"),
			_monkey("f1", "fat"),
		],
		[BRANCH_1, BRANCH_2])
	var edges := [
		_edge("mn:n1", "br:br1", "br:br1:HAND"),
		_edge("mn:l1", "mn:n1", "mn:n1:HAND"),
		_edge("mn:t1", "mn:l1", "mn:l1:TAIL_A"),
		_edge("mn:b1", "mn:t1", "mn:t1:HAND"),
		_edge("mn:n2", "mn:t1", "mn:t1:TAIL_A"),
		_edge("mn:n3", "br:br2", "br:br2:HAND"),
		_edge("mn:f1", "mn:n3", "mn:n3:HAND"),
	]
	var layout := LevelGeometry.layout_chain(level, edges)
	assert_bool(bool(layout.ok)).is_true()
	assert_str(String(layout.error)).is_equal("OK")
	assert_int(layout.nodes.size()).is_equal(7)
	assert_int(layout.joints.size()).is_equal(7)

	var children := _children_by_parent(layout)
	# Every joint names exactly one parent: a branch root or an already placed monkey.
	var branch_roots := ["br:br1", "br:br2"]
	var roots: Array = []
	for child in layout.joints.keys():
		var joint: Dictionary = layout.joints[child]
		var parent := String(joint.parent_node)
		assert_bool(parent == "").is_false()
		assert_bool(branch_roots.has(parent) or layout.nodes.has(parent)).is_true()
		if branch_roots.has(parent):
			roots.append(String(child))
		assert_bool(layout.nodes.has(child)).is_true()
		assert_str(String(joint.port)).is_not_equal("")
	assert_array(roots).is_equal(["mn:n1", "mn:n3"])

	# Each child shows up under exactly one parent; child counts obey max_children.
	var child_occurrences := 0
	for parent in children.keys():
		child_occurrences += (children[parent] as Array).size()
		if layout.nodes.has(parent):
			var kind_id := _kind_of_node(level, String(parent))
			var max_children := MonkeyCatalog.max_children(kind_id)
			var count := (children[parent] as Array).size()
			assert_bool(count >= 0).is_true()
			assert_bool(count <= max_children).is_true()
			# Never more children than the parent has HAND/TAIL ports.
			var parent_ports := 0
			for port in LevelGeometry.ports_at(level, layout.nodes):
				if String(port.owner_id) == String(parent):
					parent_ports += 1
			assert_bool(count <= parent_ports).is_true()
			assert_int(parent_ports).is_equal(max_children)
	assert_int(child_occurrences).is_equal(layout.joints.size())
	assert_int((children["mn:n1"] as Array).size()).is_equal(1)
	assert_int((children["mn:l1"] as Array).size()).is_equal(1)
	assert_int((children["mn:t1"] as Array).size()).is_equal(2)
	assert_int((children["mn:n3"] as Array).size()).is_equal(1)
	assert_bool(children.has("mn:b1")).is_false()
	assert_bool(children.has("mn:n2")).is_false()
	assert_bool(children.has("mn:f1")).is_false()

	# Iterative post-order: visiting a node twice would mean a cycle/two parents.
	var sums: Dictionary = {}
	var visited: Dictionary = {}
	for root in roots:
		var stack: Array = [[String(root), false]]
		while not stack.is_empty():
			var frame: Array = stack.pop_back()
			var node_id := String(frame[0])
			if bool(frame[1]):
				var total := _weight_of(level, node_id)
				for child in children.get(node_id, []):
					total += float(sums[child])
				sums[node_id] = total
				visited[node_id] = true
				continue
			assert_bool(visited.has(node_id)).override_failure_message(
				"node %s reached twice (cycle or two parents)" % node_id).is_false()
			stack.append([node_id, true])
			for child in children.get(node_id, []):
				stack.append([String(child), false])
	assert_int(visited.size()).is_equal(layout.nodes.size())
	assert_int(sums.size()).is_equal(7)
	assert_float(float(sums["mn:b1"])).is_equal_approx(0.4, EPSILON)
	assert_float(float(sums["mn:n2"])).is_equal_approx(1.0, EPSILON)
	assert_float(float(sums["mn:t1"])).is_equal_approx(2.6, EPSILON)
	assert_float(float(sums["mn:l1"])).is_equal_approx(3.4, EPSILON)
	assert_float(float(sums["mn:n1"])).is_equal_approx(4.4, EPSILON)
	assert_float(float(sums["mn:f1"])).is_equal_approx(2.0, EPSILON)
	assert_float(float(sums["mn:n3"])).is_equal_approx(3.0, EPSILON)
	assert_float(float(sums["mn:n1"]) + float(sums["mn:n3"])).is_equal_approx(7.4, EPSILON)


## R16: nodes[child] is the child centre, joints hold the contact point (not the centre).
func test_layout_nodes_are_child_centers_and_joints_are_contact_points() -> void:
	var level := _level(
		[_monkey("p", "longtail"), _monkey("c", "normal"), _monkey("d", "baby")],
		[BRANCH_1])
	var edges := [
		_edge("mn:p", "br:br1", "br:br1:HAND"),
		_edge("mn:c", "mn:p", "mn:p:HAND"),
		_edge("mn:d", "mn:p", "mn:p:TAIL_A"),
	]
	var layout := LevelGeometry.layout_chain(level, edges)
	assert_bool(bool(layout.ok)).is_true()
	var ports := _ports_by_id(LevelGeometry.ports_at(level, layout.nodes))
	for child in layout.joints.keys():
		var joint: Dictionary = layout.joints[child]
		var port: Dictionary = ports[String(joint.port)]
		var kind_id := _kind_of_node(level, String(child))
		var kind: MonkeyKind = MonkeyCatalog.get_kind(kind_id)
		assert_object(kind).is_not_null()
		# Both anchors are the same contact point.
		_assert_vec(joint.parent_anchor, port.anchor_grid)
		_assert_vec(joint.child_anchor, port.anchor_grid)
		_assert_vec(joint.parent_anchor, joint.child_anchor)
		# The centre is snap_pose = P - (0, child L/2), not P.
		_assert_vec(layout.nodes[child], port.anchor_grid - Vector2(0.0, kind.length * 0.5))
		_assert_vec(layout.nodes[child], LevelGeometry.snap_center(port, kind_id))
		assert_bool((layout.nodes[child] as Vector2).is_equal_approx(joint.child_anchor)).is_false()
		assert_str(String(joint.parent_node)).is_equal(String(port.owner_id))

	# Explicit golden: p centre (1.0, 3.25), HAND P=(1.0, 1.5), c centre (1.0, 0.5).
	_assert_vec(layout.joints["mn:c"].parent_anchor, Vector2(1.0, 1.5))
	_assert_vec(layout.nodes["mn:c"], Vector2(1.0, 0.5))
	_assert_vec(layout.joints["mn:d"].parent_anchor, Vector2(2.75, 3.25))
	_assert_vec(layout.nodes["mn:d"], Vector2(2.75, 2.65))


## R16: edge order never changes the result; keys come out in String lexicographic order.
func test_layout_chain_is_edge_order_independent_and_outputs_sorted_keys() -> void:
	var level := _level(
		[_monkey("a", "normal"), _monkey("b", "normal"), _monkey("c", "normal"), _monkey("d", "longtail")],
		[BRANCH_1, BRANCH_2])
	var edges := [
		_edge("mn:d", "mn:a", "mn:a:HAND"),
		_edge("mn:a", "br:br1", "br:br1:HAND"),
		_edge("mn:b", "mn:d", "mn:d:TAIL_A"),
		_edge("mn:c", "br:br2", "br:br2:HAND"),
	]
	var reversed_edges: Array = edges.duplicate()
	reversed_edges.reverse()
	var forward := LevelGeometry.layout_chain(level, edges)
	var backward := LevelGeometry.layout_chain(level, reversed_edges)
	assert_bool(bool(forward.ok)).is_true()
	assert_bool(bool(backward.ok)).is_true()
	assert_dict(forward.nodes).is_equal(backward.nodes)
	assert_dict(forward.joints).is_equal(backward.joints)
	var expected_keys := ["mn:a", "mn:b", "mn:c", "mn:d"]
	assert_array(forward.nodes.keys()).is_equal(expected_keys)
	assert_array(forward.joints.keys()).is_equal(expected_keys)
	assert_array(backward.nodes.keys()).is_equal(expected_keys)
	assert_array(backward.joints.keys()).is_equal(expected_keys)

	# The inputs are untouched by the pure layout.
	assert_int(edges.size()).is_equal(4)
	assert_int(reversed_edges.size()).is_equal(4)
	assert_dict(edges[0]).is_equal(_edge("mn:d", "mn:a", "mn:a:HAND"))


func test_layout_chain_reports_cycle_and_rejects_self_parent() -> void:
	var level := _level([_monkey("a", "normal"), _monkey("b", "normal")], [BRANCH_1])
	# a -> b -> a (no branch root involved).
	_assert_failed(
		LevelGeometry.layout_chain(level, [
			_edge("mn:a", "mn:b", "mn:b:HAND"),
			_edge("mn:b", "mn:a", "mn:a:HAND"),
		]),
		"CYCLE")
	# Self-parent loop.
	_assert_failed(
		LevelGeometry.layout_chain(level, [_edge("mn:a", "mn:a", "mn:a:HAND")]),
		"CYCLE")
	# A cycle hanging off a valid branch root is still a cycle.
	_assert_failed(
		LevelGeometry.layout_chain(level, [
			_edge("mn:a", "br:br1", "br:br1:HAND"),
			_edge("mn:b", "mn:b", "mn:b:HAND"),
		]),
		"CYCLE")
	# A monkey parent that is known but never placed cannot become a root.
	_assert_failed(
		LevelGeometry.layout_chain(level, [_edge("mn:b", "mn:a", "mn:a:HAND")]),
		"CYCLE")


func test_layout_chain_reports_unknown_parent_and_unknown_port() -> void:
	var level := _level([_monkey("c", "normal")], [BRANCH_1])
	_assert_failed(
		LevelGeometry.layout_chain(level, [_edge("mn:c", "br:nope", "br:nope:HAND")]),
		"UNKNOWN_PARENT")
	_assert_failed(
		LevelGeometry.layout_chain(level, [_edge("mn:c", "mn:ghost", "mn:ghost:HAND")]),
		"UNKNOWN_PARENT")
	_assert_failed(
		LevelGeometry.layout_chain(level, [_edge("mn:c", "mn:", "mn::HAND")]),
		"UNKNOWN_PARENT")
	# br1 emits only HAND; TAIL_B does not exist on a branch root.
	_assert_failed(
		LevelGeometry.layout_chain(level, [_edge("mn:c", "br:br1", "br:br1:TAIL_B")]),
		"UNKNOWN_PORT")
	# The port exists but is owned by another node.
	_assert_failed(
		LevelGeometry.layout_chain(level, [_edge("mn:c", "br:br1", "mn:other:HAND")]),
		"UNKNOWN_PORT")
	# Child id must be "mn:"+pool_id and exist in the pool.
	_assert_failed(
		LevelGeometry.layout_chain(level, [_edge("c", "br:br1", "br:br1:HAND")]),
		"BAD_EDGE")
	_assert_failed(
		LevelGeometry.layout_chain(level, [_edge("mn:ghost", "br:br1", "br:br1:HAND")]),
		"BAD_EDGE")
	# Malformed edge: missing the port field.
	_assert_failed(
		LevelGeometry.layout_chain(level, [{"child": "mn:c", "parent": "br:br1"}]),
		"BAD_EDGE")


func _kind_of_node(level: Dictionary, node_id: String) -> String:
	var pool_id := node_id.substr(3)
	for item in level.pool:
		if String(item.id) == pool_id:
			return String(item.kind)
	assert_bool(false).override_failure_message("unknown pool id %s" % pool_id).is_true()
	return ""
