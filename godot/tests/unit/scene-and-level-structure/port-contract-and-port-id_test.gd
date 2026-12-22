extends GdUnitTestSuite
## Story 006 — Port contract and port IDs.
## GDD: design/gdd/scene-and-level-structure.md
## TR-scene-level-016 / ADR-0003.
## LevelGeometry is the single host for port_id, the PortType enum, the
## `accepts` predicate and the port record shape.

const VEC_EPSILON := Vector2(0.0001, 0.0001)
const KIND_IDS := ["normal", "longtail", "twintail", "fat", "baby", "spring"]

const BRANCH_HAND := {
	"id": "b1", "pos": Vector2(-2.0, 5.0), "angle": -90.0, "length": 2.0, "anchor": "hand",
}
const BRANCH_TAIL := {
	"id": "b2", "pos": Vector2(2.0, 5.0), "angle": -90.0, "length": 2.0, "anchor": "tail",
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


# ---------------------------------------------------------------------------
# AC1 — port_id(owner_id, type) = owner_id + ":" + PortType name;
#        PortType = {HAND, TAIL_A, TAIL_B, LIFT}; unique and deterministic.
# ---------------------------------------------------------------------------

func test_ac1_port_id_appends_colon_and_type_name() -> void:
	assert_str(LevelGeometry.port_id("br:b1", "HAND")).is_equal("br:b1:HAND")
	assert_str(LevelGeometry.port_id("mn:p1", "TAIL_A")).is_equal("mn:p1:TAIL_A")
	assert_str(LevelGeometry.port_id("mn:p1", "TAIL_B")).is_equal("mn:p1:TAIL_B")
	assert_str(LevelGeometry.port_id("mn:p1", "LIFT")).is_equal("mn:p1:LIFT")


func test_ac1_port_id_is_deterministic_and_unique_per_owner_and_type() -> void:
	var owner_id := "mn:p1"
	var type_names: Array = LevelGeometry.PortType.keys()
	var ids: Dictionary = {}
	for type_name in type_names:
		var first := LevelGeometry.port_id(owner_id, String(type_name))
		var second := LevelGeometry.port_id(owner_id, String(type_name))
		assert_str(first).is_equal(second)
		assert_bool(ids.has(first)).is_false()
		ids[first] = true
	# Same type on a different owner must yield a different id.
	for type_name in type_names:
		var other := LevelGeometry.port_id("br:b1", String(type_name))
		assert_bool(ids.has(other)).is_false()
		ids[other] = true
	assert_int(ids.size()).is_equal(type_names.size() * 2)


func test_ac1_port_id_accepts_port_type_enum_values() -> void:
	for type_name in LevelGeometry.PortType.keys():
		var type_value: int = LevelGeometry.PortType[type_name]
		assert_str(LevelGeometry.port_id("mn:p1", type_value)) \
			.is_equal("mn:p1:" + String(type_name))


func test_ac1_port_type_enum_has_exactly_four_values() -> void:
	assert_array(LevelGeometry.PortType.keys()) \
		.is_equal(["HAND", "TAIL_A", "TAIL_B", "LIFT"])
	assert_int(LevelGeometry.PortType.HAND).is_equal(0)
	assert_int(LevelGeometry.PortType.TAIL_A).is_equal(1)
	assert_int(LevelGeometry.PortType.TAIL_B).is_equal(2)
	assert_int(LevelGeometry.PortType.LIFT).is_equal(3)


func test_ac1_port_types_chain_set_excludes_lift() -> void:
	assert_array(LevelGeometry.PORT_TYPES).is_equal(["HAND", "TAIL_A", "TAIL_B"])
	assert_bool(LevelGeometry.PORT_TYPES.has("LIFT")).is_false()


func test_ac1_make_port_ids_are_built_by_port_id() -> void:
	var level := _level(
		[_monkey("p1", "twintail")], [BRANCH_HAND, BRANCH_TAIL])
	var ports := LevelGeometry.ports_at(level, {"mn:p1": Vector2(0.0, 0.0)})
	assert_int(ports.size()).is_equal(5)
	for port in ports:
		var owner_id := String(port.owner_id)
		var type_name := String(port.type)
		assert_str(String(port.id)).is_equal(LevelGeometry.port_id(owner_id, type_name))
		assert_str(String(port.id)).is_equal(owner_id + ":" + type_name)
	# Deterministic order and no duplicate ids across repeated calls.
	var ids: Array = []
	for port in ports:
		ids.append(String(port.id))
	var sorted_ids := ids.duplicate()
	sorted_ids.sort()
	assert_array(ids).is_equal(sorted_ids)
	var second_ids: Array = []
	for port in LevelGeometry.ports_at(level, {"mn:p1": Vector2(0.0, 0.0)}):
		second_ids.append(String(port.id))
	assert_array(second_ids).is_equal(ids)


# ---------------------------------------------------------------------------
# AC2 — Port record {id, type, owner, anchor_pos (world px), normal (data-grid
#        unit, +y up), accepts(kind)}; accepts table; LIFT never enters a chain.
# ---------------------------------------------------------------------------

func test_ac2_port_record_has_required_fields_and_world_px_anchor() -> void:
	var level := _level(
		[_monkey("p1", "twintail")], [BRANCH_HAND])
	var ports := LevelGeometry.ports_at(level, {"mn:p1": Vector2(1.0, 2.0)})
	assert_int(ports.size()).is_equal(4)
	for port in ports:
		for field in ["id", "type", "owner_id", "anchor_pos", "anchor_grid", "normal", "accepts"]:
			assert_bool(port.has(field)).override_failure_message(
				"port %s lacks field %s" % [port.get("id", "?"), field]).is_true()
		assert_bool(port.id is String).is_true()
		assert_bool(port.type is String).is_true()
		assert_bool(port.owner_id is String).is_true()
		assert_bool(port.anchor_pos is Vector2).is_true()
		assert_bool(port.normal is Vector2).is_true()
		assert_bool(port.accepts is Callable).is_true()
		assert_bool((port.accepts as Callable).is_valid()).is_true()
		# anchor_pos is world px (+y down), derived from the data-grid anchor.
		assert_vector(port.anchor_pos).is_equal_approx(
			LevelGeometry.to_world_px(port.anchor_grid), VEC_EPSILON)
		# normal is a data-grid unit direction, not pixels.
		assert_float((port.normal as Vector2).length()).is_equal_approx(1.0, 0.0001)
		# owner_id is the offline string form, not an Object (Story 007 owns runtime).
		assert_bool(port.owner_id is String).is_true()


func test_ac2_port_records_are_independent_value_copies() -> void:
	var level := _level(
		[_monkey("p1", "twintail")], [BRANCH_HAND])
	var placements := {"mn:p1": Vector2(1.0, 2.0)}
	var first := LevelGeometry.ports_at(level, placements)
	var second := LevelGeometry.ports_at(level, placements)
	assert_array(first).is_equal(second)
	# Mutating a duplicate must not reach the source record.
	var copy: Dictionary = first[0].duplicate(true)
	var original_type := String(first[0].type)
	copy["type"] = "LIFT"
	assert_str(String(first[0].type)).is_equal(original_type)
	# Mutating one result must not reach another result.
	first[0]["type"] = "LIFT"
	assert_array(second).is_equal(LevelGeometry.ports_at(level, placements))


func test_ac2_chain_ports_accept_every_kind() -> void:
	var level := _level(
		[_monkey("n", "normal"), _monkey("l", "longtail"), _monkey("t", "twintail")],
		[BRANCH_HAND, BRANCH_TAIL])
	var ports := LevelGeometry.ports_at(level, {
		"mn:n": Vector2(-2.0, 1.0),
		"mn:l": Vector2(0.0, 1.0),
		"mn:t": Vector2(2.0, 1.0),
	})
	var seen_types: Dictionary = {}
	for port in ports:
		seen_types[String(port.type)] = true
		var predicate: Callable = port.accepts
		for kind_id in KIND_IDS:
			assert_bool(predicate.call(kind_id)).is_true()
			assert_bool(LevelGeometry.accepts(port, kind_id)).is_true()
			assert_bool(LevelGeometry.is_legal(port, kind_id)).is_true()
			# A MonkeyKind object is accepted as well as its id string.
			assert_bool(predicate.call(MonkeyCatalog.get_kind(kind_id))).is_true()
	assert_bool(seen_types.has("HAND")).is_true()
	assert_bool(seen_types.has("TAIL_A")).is_true()
	assert_bool(seen_types.has("TAIL_B")).is_true()


func test_ac2_lift_accepts_only_a_lift_request() -> void:
	var lift_accepts := LevelGeometry.accepts_for("LIFT")
	assert_bool(lift_accepts.is_valid()).is_true()
	assert_bool(lift_accepts.call(LevelGeometry.LIFT_REQUEST)).is_true()
	assert_bool(lift_accepts.call(StringName(LevelGeometry.LIFT_REQUEST))).is_true()
	for kind_id in KIND_IDS:
		assert_bool(lift_accepts.call(kind_id)).is_false()
		assert_bool(lift_accepts.call(MonkeyCatalog.get_kind(kind_id))).is_false()
		assert_bool(LevelGeometry.port_accepts("LIFT", kind_id)).is_false()
		assert_bool(LevelGeometry.port_accepts("LIFT", MonkeyCatalog.get_kind(kind_id))).is_false()
	# The LIFT port record carries the same predicate.
	var lift_port := LevelGeometry._make_port("mn:t", "LIFT", Vector2(1.0, 2.0))
	assert_str(String(lift_port.id)).is_equal("mn:t:LIFT")
	assert_str(String(lift_port.type)).is_equal("LIFT")
	var predicate: Callable = lift_port.accepts
	assert_bool(predicate.call(LevelGeometry.LIFT_REQUEST)).is_true()
	assert_bool(predicate.call("normal")).is_false()
	assert_bool(predicate.call("longtail")).is_false()
	assert_bool(predicate.call("twintail")).is_false()


func test_ac2_lift_port_never_enters_hand_or_tail_chain_set() -> void:
	var lift_port := LevelGeometry._make_port("mn:t", "LIFT", Vector2(1.0, 2.0))
	# is_legal is the chain prefilter: a LIFT port is never chain-legal.
	assert_bool(LevelGeometry.is_legal(lift_port, "normal")).is_false()
	assert_bool(LevelGeometry.is_legal(lift_port, LevelGeometry.LIFT_REQUEST)).is_false()
	# ports_at only projects hand/tail ports; LIFT is runtime-only (Story 012).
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
		assert_bool(String(port.type) == "LIFT").is_false()
		assert_bool(LevelGeometry.PORT_TYPES.has(String(port.type))).is_true()


func test_ac2_is_legal_delegates_to_the_record_accepts_predicate() -> void:
	var level := _level([_monkey("p1", "twintail")], [BRANCH_HAND])
	var ports := LevelGeometry.ports_at(level, {"mn:p1": Vector2(0.0, 0.0)})
	var hand_port: Dictionary = ports[0]
	for port in ports:
		if String(port.type) == "HAND":
			hand_port = port
	var rejecting: Dictionary = hand_port.duplicate(true)
	rejecting["accepts"] = func(_kind: Variant) -> bool: return false
	assert_bool(LevelGeometry.is_legal(rejecting, "normal")).is_false()
	var accepting: Dictionary = hand_port.duplicate(true)
	accepting["accepts"] = func(_kind: Variant) -> bool: return true
	assert_bool(LevelGeometry.is_legal(accepting, "normal")).is_true()
	# Unknown port types accept nothing.
	assert_bool(LevelGeometry.port_accepts("UNKNOWN", "normal")).is_false()
	assert_bool(LevelGeometry.port_accepts("", "normal")).is_false()


# ---------------------------------------------------------------------------
# AC3 — branch root port by branch.anchor: tail -> TAIL_A, otherwise HAND;
#        a kind without the tail anchor does not generate that port.
# ---------------------------------------------------------------------------

func test_ac3_branch_root_port_follows_branch_anchor() -> void:
	var level := _level([], [BRANCH_HAND, BRANCH_TAIL])
	var ports := LevelGeometry.ports_at(level, {})
	assert_int(ports.size()).is_equal(2)
	var by_id := _ports_by_id(ports)
	assert_bool(by_id.has("br:b1:HAND")).is_true()
	assert_bool(by_id.has("br:b2:TAIL_A")).is_true()
	assert_bool(by_id.has("br:b1:TAIL_A")).is_false()
	assert_bool(by_id.has("br:b2:HAND")).is_false()
	assert_str(String(by_id["br:b1:HAND"].type)).is_equal("HAND")
	assert_str(String(by_id["br:b2:TAIL_A"].type)).is_equal("TAIL_A")
	# Anchor positions still come from F5 and are converted to world px.
	for branch in [BRANCH_HAND, BRANCH_TAIL]:
		var port: Dictionary = by_id[LevelGeometry.port_id(
			"br:" + String(branch.id), "TAIL_A" if branch.anchor == "tail" else "HAND")]
		assert_vector(port.anchor_pos).is_equal_approx(
			LevelGeometry.to_world_px(LevelGeometry.branch_anchor_grid(branch)), VEC_EPSILON)
		# A branch TAIL_A points up in data-grid space, like a branch HAND.
		assert_vector(port.normal).is_equal_approx(Vector2(0.0, -1.0), VEC_EPSILON)


func test_ac3_branch_tail_anchor_generates_tail_a_only() -> void:
	var level := _level([], [BRANCH_TAIL])
	var ports := LevelGeometry.ports_at(level, {})
	assert_int(ports.size()).is_equal(1)
	assert_str(String(ports[0].id)).is_equal("br:b2:TAIL_A")
	assert_str(String(ports[0].type)).is_equal("TAIL_A")


func test_ac3_branch_without_tail_anchor_defaults_to_hand() -> void:
	var branch := {"id": "b3", "pos": Vector2(0.0, 5.0), "angle": -90.0, "length": 2.0}
	var ports := LevelGeometry.ports_at(_level([], [branch]), {})
	assert_int(ports.size()).is_equal(1)
	assert_str(String(ports[0].id)).is_equal("br:b3:HAND")
	assert_str(String(ports[0].type)).is_equal("HAND")


func test_ac3_kinds_without_tail_anchor_generate_no_tail_ports() -> void:
	var no_tail := ["normal", "fat", "baby", "spring"]
	for kind_id in no_tail:
		var level := _level([_monkey("p1", kind_id)], [])
		var ports := LevelGeometry.ports_at(level, {"mn:p1": Vector2(0.0, 0.0)})
		assert_array(_types(ports)).is_equal(["HAND"])
		assert_str(String(ports[0].id)).is_equal("mn:p1:HAND")


func test_ac3_tail_anchor_count_controls_tail_a_and_tail_b() -> void:
	var longtail := _level([_monkey("p1", "longtail")], [])
	var longtail_ports := LevelGeometry.ports_at(longtail, {"mn:p1": Vector2(0.0, 0.0)})
	assert_array(_types(longtail_ports)).is_equal(["HAND", "TAIL_A"])
	assert_bool(_ports_by_id(longtail_ports).has("mn:p1:TAIL_B")).is_false()

	var twintail := _level([_monkey("p1", "twintail")], [])
	var twintail_ports := LevelGeometry.ports_at(twintail, {"mn:p1": Vector2(0.0, 0.0)})
	assert_array(_types(twintail_ports)).is_equal(["HAND", "TAIL_A", "TAIL_B"])
	assert_bool(_ports_by_id(twintail_ports).has("mn:p1:HAND")).is_true()
	assert_bool(_ports_by_id(twintail_ports).has("mn:p1:TAIL_A")).is_true()
	assert_bool(_ports_by_id(twintail_ports).has("mn:p1:TAIL_B")).is_true()
