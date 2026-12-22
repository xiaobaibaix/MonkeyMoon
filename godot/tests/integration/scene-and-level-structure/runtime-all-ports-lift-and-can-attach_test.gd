extends GdUnitTestSuite
## Story 012 — runtime all_ports(), LIFT and can_attach.
## GDD: design/gdd/scene-and-level-structure.md (TR-scene-level-017)
## ADR-0003: LevelView projects every runtime port (HAND/TAIL_A/TAIL_B per
## mountable monkey, one per branch, LIFT per supported target joint) with the
## same ids/anchors/normals/accepts as the offline ports_at, plus a live owner
## Node. all_ports() never judges availability (#5.commit_check owns that) and
## LIFT never enters the hand/tail set. can_attach is only the port.accepts
## structural prefilter.

const LEVEL_SCENE_PATH := "res://scenes/level.tscn"
const MONKEY_SCENE_PATH := "res://scenes/monkey_view.tscn"
const WATER_Y := -8.8
const EPSILON := 0.000001
const VECTOR_EPSILON := Vector2(0.000001, 0.000001)
const PIXEL_EPSILON := Vector2(0.001, 0.001)
const LIFT_REQUEST := "LIFT"

const NORMAL_CENTER := Vector2(-2.0, 1.0)
const LONGTAIL_CENTER := Vector2(0.0, 2.0)
const TWINTAIL_CENTER := Vector2(2.5, 3.0)
const SUPPORTER_CENTER := Vector2(3.5, 4.5)

## Branch b1 (hand): pos (-1.5, 1.0) + length 2.0 at 0 deg -> anchor (0.5, 1.0).
const B1_POS := Vector2(-1.5, 1.0)
const B1_ANCHOR := Vector2(0.5, 1.0)
## Branch b2 (tail): pos (1.0, 4.0) + length 1.5 at 180 deg -> anchor (-0.5, 4.0).
const B2_POS := Vector2(1.0, 4.0)
const B2_ANCHOR := Vector2(-0.5, 4.0)

## Target joint T on p1 (normal, centre (-2, 1)) with parent anchor (0, 2):
## dir_to_parent = (2, 1).normalized(), lift_anchor = centre + (0, 0.5) + dir*0.5.
const JOINT_PARENT_ANCHOR := Vector2(0.0, 2.0)

const KIND_IDS := ["normal", "longtail", "twintail"]
const CHAIN_KIND_IDS := ["normal", "longtail", "twintail", "baby", "spring"]
## Slots per kind: HAND only (normal), HAND + TAIL_A (longtail), HAND + both tails (twintail).
const SLOTS_BY_KIND := {"normal": 1, "longtail": 2, "twintail": 3}


# ---------------------------------------------------------------------------
# AC1 — port counts per kind and per branch
# ---------------------------------------------------------------------------

func test_ac1_each_kind_generates_exactly_its_hand_and_tail_slots() -> void:
	for kind_id in KIND_IDS:
		var level := _level_for_kinds([kind_id])
		var view := _instantiate_level(level)
		var node := _spawn_monkey(view, NORMAL_CENTER)
		view.set_runtime_monkeys([
			{"node": node, "pool_id": "p1", "kind_id": kind_id, "center_grid": NORMAL_CENTER},
		])
		var ports := view.all_ports()
		var chain := _chain_ports(ports)
		# Two branch ports (b1 hand + b2 tail) + the kind's hand/tail slots.
		assert_int(chain.size()).is_equal(2 + int(SLOTS_BY_KIND[kind_id]))
		var ids := _ids(chain)
		assert_bool(ids.has("br:b1:HAND")).is_true()
		assert_bool(ids.has("br:b2:TAIL_A")).is_true()
		assert_bool(ids.has("mn:p1:HAND")).is_true()
		assert_bool(ids.has("mn:p1:TAIL_A")).is_equal(kind_id != "normal")
		assert_bool(ids.has("mn:p1:TAIL_B")).is_equal(kind_id == "twintail")
		assert_int(_ports_of_type(ports, "HAND").size()).is_equal(2)  # b1 + the monkey
		# No kind without a tail anchor gets a tail port; only b2's branch
		# port carries TAIL_A and nothing carries TAIL_B.
		if kind_id == "normal":
			assert_int(_ports_of_type(ports, "TAIL_A").size()).is_equal(1)
			assert_int(_ports_of_type(ports, "TAIL_B").size()).is_equal(0)


func test_ac1_all_ports_counts_hand_tail_slots_and_branches_for_three_kinds() -> void:
	var fixture := _three_monkey_fixture()
	var view: LevelView = fixture["view"]
	var ports := view.all_ports()
	var chain := _chain_ports(ports)
	# Branch b1 (HAND) + b2 (TAIL_A) = 2; normal 1 + longtail 2 + twintail 3 = 6.
	assert_int(chain.size()).is_equal(2 + 1 + 2 + 3)
	assert_int(_ports_of_type(ports, "HAND").size()).is_equal(4)  # b1 + normal + longtail + twintail
	assert_int(_ports_of_type(ports, "TAIL_A").size()).is_equal(3)  # b2 + longtail + twintail
	assert_int(_ports_of_type(ports, "TAIL_B").size()).is_equal(1)  # twintail only
	assert_int(_ports_of_type(ports, "LIFT").size()).is_equal(0)
	for port in ports:
		assert_str(String(port["id"])).is_equal(
			LevelGeometry.port_id(String(port["owner_id"]), String(port["type"])))
		assert_bool(port.has("owner")).is_true()
		assert_bool(port.has("anchor_pos")).is_true()
		assert_bool(port.has("anchor_grid")).is_true()
		assert_bool(port.has("normal")).is_true()
		assert_bool(port.has("accepts")).is_true()


func test_ac1_branch_ports_follow_anchor_one_port_per_branch() -> void:
	var view := _instantiate_level(_level_for_kinds(["normal"]))
	view.set_runtime_monkeys([])
	var ports := view.all_ports()
	assert_int(ports.size()).is_equal(2)
	var by_id := _ports_by_id(ports)
	assert_bool(by_id.has("br:b1:HAND")).is_true()
	assert_bool(by_id.has("br:b2:TAIL_A")).is_true()
	assert_bool(by_id.has("br:b1:TAIL_A")).is_false()
	assert_bool(by_id.has("br:b2:HAND")).is_false()
	assert_str(String(by_id["br:b1:HAND"]["owner_id"])).is_equal("br:b1")
	assert_str(String(by_id["br:b2:TAIL_A"]["owner_id"])).is_equal("br:b2")
	# The branch root owner is a live scene node under Tree, at the grip point.
	for entry in [["br:b1", B1_ANCHOR], ["br:b2", B2_ANCHOR]]:
		var port: Dictionary = by_id[String(entry[0]) + (":HAND" if entry[0] == "br:b1" else ":TAIL_A")]
		var owner := port["owner"] as Node
		assert_object(owner).is_not_null()
		assert_bool(owner.is_inside_tree()).is_true()
		assert_bool(view.is_ancestor_of(owner)).is_true()
		assert_object(owner.get_parent()).is_same(view.get_node("Tree"))
		assert_str(String(owner.get_meta("owner_id", ""))).is_equal(String(entry[0]))
		assert_vector((owner as Node2D).position).is_equal_approx(
			LevelGeometry.to_world_px(entry[1]), PIXEL_EPSILON)


func test_ac1_all_ports_includes_occupied_and_temporarily_illegal_ports() -> void:
	# Two monkeys share one centre (their anchors overlap) and a third sits far
	# outside the playable band: all of them still contribute every port.
	var view := _instantiate_level(_level_for_kinds(KIND_IDS))
	var n1 := _spawn_monkey(view, NORMAL_CENTER)
	var n2 := _spawn_monkey(view, NORMAL_CENTER)
	var n3 := _spawn_monkey(view, Vector2(40.0, 40.0))
	view.set_runtime_monkeys([
		{"node": n1, "pool_id": "p1", "kind_id": "normal", "center_grid": NORMAL_CENTER},
		{"node": n2, "pool_id": "p2", "kind_id": "longtail", "center_grid": NORMAL_CENTER},
		{"node": n3, "pool_id": "p3", "kind_id": "twintail", "center_grid": Vector2(40.0, 40.0)},
	])
	var first := view.all_ports()
	var second := view.all_ports()
	assert_int(_chain_ports(first).size()).is_equal(2 + 1 + 2 + 3)
	assert_array(_ids(first)).is_equal(_ids(second))
	for port in first:
		# No availability/legality field is added or filtered on here.
		assert_bool(port.has("available")).is_false()
		assert_bool(port.has("legal")).is_false()
		assert_bool(port.has("occupied")).is_false()
	# The overlapping port anchors are kept verbatim (nothing de-duplicates them).
	assert_bool(_ids(first).has("mn:p1:TAIL_A")).is_false()
	assert_bool(_ids(first).has("mn:p2:TAIL_A")).is_true()
	assert_vector((_ports_by_id(first)["mn:p2:HAND"] as Dictionary)["anchor_grid"]).is_equal_approx(
		NORMAL_CENTER + Vector2(0.0, -1.75), VECTOR_EPSILON)


# ---------------------------------------------------------------------------
# AC2 — LIFT port: only for can_support(T), R13 formula, never a chain port
# ---------------------------------------------------------------------------

func test_ac2_lift_port_follows_the_r13_formula_and_owner_rules() -> void:
	var fixture := _three_monkey_fixture()
	var view: LevelView = fixture["view"]
	var nodes: Dictionary = fixture["nodes"]
	var joint := {
		"child_node": nodes["p1"], "pool_id": "p1",
		"center_grid": NORMAL_CENTER, "parent_anchor": JOINT_PARENT_ANCHOR,
	}
	view.set_runtime_joints([joint])
	view.set_can_support(func(_candidate: Dictionary) -> bool: return true)
	var ports := view.all_ports()
	var lifts := _ports_of_type(ports, "LIFT")
	assert_int(lifts.size()).is_equal(1)
	var lift: Dictionary = lifts[0]
	var dir := (JOINT_PARENT_ANCHOR - NORMAL_CENTER).normalized()
	var lift_anchor := NORMAL_CENTER + Vector2(0.0, LevelView.SUPPORT_MIN_DY) \
		+ dir * LevelView.SUPPORT_MIN_DY
	assert_str(String(lift["id"])).is_equal("mn:p1:LIFT")
	assert_str(String(lift["type"])).is_equal("LIFT")
	assert_str(String(lift["owner_id"])).is_equal("mn:p1")
	assert_object(lift["owner"]).is_same(nodes["p1"])
	assert_vector(lift["anchor_grid"]).is_equal_approx(lift_anchor, VECTOR_EPSILON)
	# anchor_pos = Vector2(lift_anchor.x, -lift_anchor.y) * 100 (world px).
	assert_vector(lift["anchor_pos"]).is_equal_approx(
		Vector2(lift_anchor.x, -lift_anchor.y) * 100.0, PIXEL_EPSILON)
	assert_vector(lift["anchor_pos"]).is_equal_approx(
		LevelGeometry.to_world_px(lift_anchor), PIXEL_EPSILON)
	assert_vector(lift["normal"]).is_equal_approx(dir, VECTOR_EPSILON)
	assert_float((lift["normal"] as Vector2).length()).is_equal_approx(1.0, EPSILON)
	assert_bool(lift["accepts"].call(LIFT_REQUEST)).is_true()
	assert_bool(lift["accepts"].call("normal")).is_false()
	assert_bool(lift["accepts"].call("LIFT")).is_true()
	# LIFT is never part of the hand/tail set and never chain-legal.
	assert_bool(String(lift["type"]) in LevelGeometry.PORT_TYPES).is_false()
	assert_bool(_ids(_chain_ports(ports)).has("mn:p1:LIFT")).is_false()
	assert_bool(LevelGeometry.is_legal(lift, "normal")).is_false()
	assert_bool(LevelGeometry.is_legal(lift, LIFT_REQUEST)).is_false()
	assert_int(_chain_ports(ports).size()).is_equal(2 + 1 + 2 + 3)


func test_ac2_lift_zero_vector_parent_direction_falls_back_to_zero_normal() -> void:
	var fixture := _three_monkey_fixture()
	var view: LevelView = fixture["view"]
	var nodes: Dictionary = fixture["nodes"]
	view.set_runtime_joints([{
		"child_node": nodes["p1"], "pool_id": "p1",
		"center_grid": NORMAL_CENTER, "parent_anchor": NORMAL_CENTER,
	}])
	view.set_can_support(func(_candidate: Dictionary) -> bool: return true)
	var lifts := _ports_of_type(view.all_ports(), "LIFT")
	assert_int(lifts.size()).is_equal(1)
	var lift: Dictionary = lifts[0]
	assert_vector(lift["normal"]).is_equal_approx(Vector2.ZERO, VECTOR_EPSILON)
	var expected_anchor := NORMAL_CENTER + Vector2(0.0, LevelView.SUPPORT_MIN_DY)
	assert_vector(lift["anchor_grid"]).is_equal_approx(expected_anchor, VECTOR_EPSILON)
	assert_vector(lift["anchor_pos"]).is_equal_approx(
		LevelGeometry.to_world_px(expected_anchor), PIXEL_EPSILON)


func test_ac2_lift_is_generated_only_when_can_support_is_true() -> void:
	var fixture := _three_monkey_fixture()
	var view: LevelView = fixture["view"]
	var nodes: Dictionary = fixture["nodes"]
	view.set_runtime_joints([{
		"child_node": nodes["p1"], "pool_id": "p1",
		"center_grid": NORMAL_CENTER, "parent_anchor": JOINT_PARENT_ANCHOR,
	}])
	# Default: no injected predicate -> no LIFT port at all.
	assert_int(_ports_of_type(view.all_ports(), "LIFT").size()).is_equal(0)
	# Injected predicate returning false -> still no LIFT.
	view.set_can_support(func(_candidate: Dictionary) -> bool: return false)
	assert_int(_ports_of_type(view.all_ports(), "LIFT").size()).is_equal(0)
	var chain_before := _ids(_chain_ports(view.all_ports()))
	# Injected predicate returning true -> exactly one LIFT, chain ports unchanged.
	view.set_can_support(func(candidate: Dictionary) -> bool:
		return String(candidate.get("pool_id", "")) == "p1")
	var ports := view.all_ports()
	assert_int(_ports_of_type(ports, "LIFT").size()).is_equal(1)
	assert_array(_ids(_chain_ports(ports))).is_equal(chain_before)
	# Removing the injection removes the LIFT port again.
	view.set_can_support(Callable())
	assert_int(_ports_of_type(view.all_ports(), "LIFT").size()).is_equal(0)
	# A predicate that accepts every joint yields one LIFT per distinct target
	# (duplicate joint entries for the same target still yield one port).
	view.set_runtime_joints([
		{"child_node": nodes["p1"], "pool_id": "p1", "center_grid": NORMAL_CENTER,
			"parent_anchor": JOINT_PARENT_ANCHOR},
		{"child_node": nodes["p1"], "pool_id": "p1", "center_grid": NORMAL_CENTER,
			"parent_anchor": JOINT_PARENT_ANCHOR},
		{"child_node": nodes["p2"], "pool_id": "p2", "center_grid": LONGTAIL_CENTER,
			"parent_anchor": JOINT_PARENT_ANCHOR},
	])
	view.set_can_support(func(_candidate: Dictionary) -> bool: return true)
	var lift_ids := _ids(_ports_of_type(view.all_ports(), "LIFT"))
	assert_array(lift_ids).is_equal(["mn:p1:LIFT", "mn:p2:LIFT"])


func test_ac2_ports_rebuild_after_successful_lift_adds_supporter() -> void:
	# A target joint T on p1 starts as a LIFT candidate; after a successful lift
	# a supporter S (p4) joins the runtime monkeys and T is no longer eligible.
	var level := _level_for_kinds(["normal", "baby"])
	level["pool"][1]["id"] = "p4"
	var view := _instantiate_level(level)
	var target_node := _spawn_monkey(view, NORMAL_CENTER)
	var supported := [true]
	view.set_runtime_monkeys([
		{"node": target_node, "pool_id": "p1", "kind_id": "normal", "center_grid": NORMAL_CENTER},
	])
	# Joint given without child_node: the registered runtime monkey resolves it.
	view.set_runtime_joints([{
		"pool_id": "p1", "center_grid": NORMAL_CENTER, "parent_anchor": JOINT_PARENT_ANCHOR,
	}])
	view.set_can_support(func(_candidate: Dictionary) -> bool: return bool(supported[0]))
	var before := view.all_ports()
	assert_int(_ports_of_type(before, "LIFT").size()).is_equal(1)
	assert_object(_ports_of_type(before, "LIFT")[0]["owner"]).is_same(target_node)
	assert_array(_ids(_chain_ports(before))).is_equal([
		"br:b1:HAND", "br:b2:TAIL_A", "mn:p1:HAND"])
	# Lift succeeds: supporter S is added and T.supporter is now set.
	var supporter_node := _spawn_monkey(view, SUPPORTER_CENTER)
	supported[0] = false
	view.set_runtime_monkeys([
		{"node": target_node, "pool_id": "p1", "kind_id": "normal", "center_grid": NORMAL_CENTER},
		{"node": supporter_node, "pool_id": "p4", "kind_id": "baby",
			"center_grid": SUPPORTER_CENTER},
	])
	var rebuilt := view.refresh_ports()
	assert_int(_ports_of_type(rebuilt, "LIFT").size()).is_equal(0)
	assert_array(_ids(_chain_ports(rebuilt))).is_equal([
		"br:b1:HAND", "br:b2:TAIL_A", "mn:p1:HAND", "mn:p4:HAND"])
	# all_ports() derives from the current inputs on every call (no stale cache).
	assert_array(_ids(view.all_ports())).is_equal(_ids(rebuilt))
	# If T becomes eligible again, the LIFT port comes back on the next rebuild.
	supported[0] = true
	assert_int(_ports_of_type(view.all_ports(), "LIFT").size()).is_equal(1)


# ---------------------------------------------------------------------------
# AC3 — can_attach == port.accepts; anchor_pos / owner are live and resolvable
# ---------------------------------------------------------------------------

func test_ac3_can_attach_matches_port_accepts_for_every_port_and_kind() -> void:
	var fixture := _three_monkey_fixture()
	var view: LevelView = fixture["view"]
	var nodes: Dictionary = fixture["nodes"]
	view.set_runtime_joints([{
		"child_node": nodes["p1"], "pool_id": "p1",
		"center_grid": NORMAL_CENTER, "parent_anchor": JOINT_PARENT_ANCHOR,
	}])
	view.set_can_support(func(_candidate: Dictionary) -> bool: return true)
	var ports := view.all_ports()
	assert_int(_ports_of_type(ports, "LIFT").size()).is_equal(1)
	for port in ports:
		var predicate: Variant = port["accepts"]
		assert_bool(predicate is Callable and (predicate as Callable).is_valid()).is_true()
		for kind in CHAIN_KIND_IDS + [LIFT_REQUEST]:
			var expected := bool((predicate as Callable).call(kind))
			assert_bool(LevelGeometry.accepts(port, kind)).is_equal(expected)
			assert_bool(view.can_attach(port["owner"] as Node, {"kind": kind}, port)) \
				.is_equal(expected)
			# can_attach ignores the parent: it is a structural prefilter only.
			assert_bool(view.can_attach(null, {"kind": kind}, port)).is_equal(expected)
			if String(port["type"]) == "LIFT":
				assert_bool(expected).is_equal(kind == LIFT_REQUEST)
			else:
				assert_bool(expected).is_true()
		# A MonkeyKind instance works like its id.
		assert_bool(view.can_attach(
			null, {"kind": MonkeyCatalog.get_kind("normal")}, port)).is_equal(
			String(port["type"]) != "LIFT")


func test_ac3_owner_is_a_live_reachable_node_and_anchor_pos_is_world_px() -> void:
	var fixture := _three_monkey_fixture()
	var view: LevelView = fixture["view"]
	var nodes: Dictionary = fixture["nodes"]
	var ports := view.all_ports()
	var seen_owner_ids := {}
	for port in ports:
		var owner_value: Variant = port.get("owner", null)
		assert_bool(owner_value is Node).is_true()
		var owner := owner_value as Node
		assert_object(owner).is_not_null()
		assert_bool(is_instance_valid(owner)).is_true()
		assert_bool(owner.is_inside_tree()).is_true()
		assert_bool(view.is_ancestor_of(owner)).is_true()
		var owner_id := String(port["owner_id"])
		assert_str(owner_id).is_equal(String(port["id"]).get_slice(":", 0) + ":" \
			+ String(port["id"]).get_slice(":", 1))
		assert_str(String(port["id"])).is_equal(
			LevelGeometry.port_id(owner_id, String(port["type"])))
		# anchor_pos is exactly the data-grid anchor converted to world px.
		assert_vector(port["anchor_pos"]).is_equal_approx(
			LevelGeometry.to_world_px(port["anchor_grid"]), PIXEL_EPSILON)
		if owner_id.begins_with("mn:"):
			var pool_id := owner_id.substr(3)
			assert_object(owner).is_same(nodes[pool_id])
			assert_bool(owner is MonkeyView).is_true()
		else:
			assert_bool(owner_id.begins_with("br:")).is_true()
			assert_str(String(owner.get_meta("owner_id", ""))).is_equal(owner_id)
			assert_int(owner.get_child_count()).is_equal(0)
		seen_owner_ids[owner_id] = true
	# Every branch and runtime monkey has at least one port, and ids are unique.
	assert_bool(seen_owner_ids.has("br:b1")).is_true()
	assert_bool(seen_owner_ids.has("br:b2")).is_true()
	assert_bool(seen_owner_ids.has("mn:p1")).is_true()
	assert_bool(seen_owner_ids.has("mn:p2")).is_true()
	assert_bool(seen_owner_ids.has("mn:p3")).is_true()
	var ids := _ids(ports)
	var unique := {}
	for id in ids:
		unique[id] = true
	assert_int(unique.size()).is_equal(ids.size())
	var sorted := ids.duplicate()
	sorted.sort()
	assert_array(ids).is_equal(sorted)


func test_ac1_ac3_runtime_ports_match_offline_ports_at_for_same_placement() -> void:
	var level := _level_for_kinds(KIND_IDS)
	var view := _instantiate_level(level)
	var nodes := _register_three_monkeys(view, level)
	view.set_runtime_joints([{
		"child_node": nodes["p1"], "pool_id": "p1",
		"center_grid": NORMAL_CENTER, "parent_anchor": JOINT_PARENT_ANCHOR,
	}])
	view.set_can_support(func(_candidate: Dictionary) -> bool: return true)
	var placements := {
		"mn:p1": NORMAL_CENTER,
		"mn:p2": LONGTAIL_CENTER,
		"mn:p3": TWINTAIL_CENTER,
	}
	var offline := LevelGeometry.ports_at(level, placements)
	var runtime_chain := _chain_ports(view.all_ports())
	assert_int(runtime_chain.size()).is_equal(offline.size())
	assert_int(runtime_chain.size()).is_equal(8)
	# LIFT exists at runtime but ports_at never projects LIFT.
	assert_int(_ports_of_type(view.all_ports(), "LIFT").size()).is_equal(1)
	assert_int(_ports_of_type(offline, "LIFT").size()).is_equal(0)
	for index in offline.size():
		var runtime_port: Dictionary = runtime_chain[index]
		var offline_port: Dictionary = offline[index]
		assert_str(String(runtime_port["id"])).is_equal(String(offline_port["id"]))
		assert_str(String(runtime_port["type"])).is_equal(String(offline_port["type"]))
		assert_str(String(runtime_port["owner_id"])).is_equal(String(offline_port["owner_id"]))
		assert_vector(runtime_port["anchor_pos"]).is_equal_approx(
			offline_port["anchor_pos"], PIXEL_EPSILON)
		assert_vector(runtime_port["anchor_grid"]).is_equal_approx(
			offline_port["anchor_grid"], VECTOR_EPSILON)
		assert_vector(runtime_port["normal"]).is_equal_approx(
			offline_port["normal"], VECTOR_EPSILON)
		# The accepts predicate is the same by value and by behaviour.
		assert_bool(runtime_port["accepts"] == offline_port["accepts"]).is_true()
		for kind in CHAIN_KIND_IDS + [LIFT_REQUEST]:
			assert_bool(runtime_port["accepts"].call(kind)).is_equal(
				offline_port["accepts"].call(kind))
		# Only the runtime record carries the live owner Node.
		assert_bool(runtime_port.has("owner")).is_true()
		assert_bool(offline_port.has("owner")).is_false()
	# Representative id formats: branch root uses br:<branch_id>, monkey uses mn:<pool_id>.
	var runtime_ids := _ids(runtime_chain)
	for expected_id in ["br:b1:HAND", "br:b2:TAIL_A", "mn:p1:HAND",
			"mn:p2:HAND", "mn:p2:TAIL_A", "mn:p3:TAIL_A", "mn:p3:TAIL_B"]:
		assert_bool(runtime_ids.has(expected_id)).is_true()
		assert_bool(_ids(offline).has(expected_id)).is_true()


func test_ac1_port_ids_are_sorted_unique_and_independent_of_registration_order() -> void:
	var level := _level_for_kinds(KIND_IDS)
	var view := _instantiate_level(level)
	var nodes := _register_three_monkeys(view, level)
	var forward := _ids(view.all_ports())
	var entries := [
		{"node": nodes["p1"], "pool_id": "p1", "kind_id": "normal", "center_grid": NORMAL_CENTER},
		{"node": nodes["p2"], "pool_id": "p2", "kind_id": "longtail", "center_grid": LONGTAIL_CENTER},
		{"node": nodes["p3"], "pool_id": "p3", "kind_id": "twintail", "center_grid": TWINTAIL_CENTER},
	]
	entries.reverse()
	view.set_runtime_monkeys(entries)
	var reversed := _ids(view.all_ports())
	assert_array(reversed).is_equal(forward)
	var sorted := forward.duplicate()
	sorted.sort()
	assert_array(forward).is_equal(sorted)
	var unique := {}
	for id in forward:
		unique[id] = true
	assert_int(unique.size()).is_equal(forward.size())
	# kind_id may be omitted: the level pool supplies it.
	view.set_runtime_monkeys([
		{"node": nodes["p3"], "pool_id": "p3", "center_grid": TWINTAIL_CENTER},
	])
	var derived := _ids(view.all_ports())
	assert_bool(derived.has("mn:p3:HAND")).is_true()
	assert_bool(derived.has("mn:p3:TAIL_A")).is_true()
	assert_bool(derived.has("mn:p3:TAIL_B")).is_true()


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

func _level_for_kinds(kind_ids: Array) -> Dictionary:
	var pool: Array = []
	for index in kind_ids.size():
		pool.append({"id": "p%d" % (index + 1), "kind": String(kind_ids[index])})
	return {
		"id": "story-012-fixture",
		"water_y": WATER_Y,
		"branches": [
			{"id": "b1", "anchor": "hand", "pos": B1_POS, "angle": 0.0, "length": 2.0},
			{"id": "b2", "anchor": "tail", "pos": B2_POS, "angle": 180.0, "length": 1.5},
		],
		"pool": pool,
	}


func _instantiate_level(level: Dictionary) -> LevelView:
	var packed := load(LEVEL_SCENE_PATH) as PackedScene
	assert_object(packed).is_not_null()
	var view := packed.instantiate() as LevelView
	assert_object(view).is_not_null()
	auto_free(view)
	add_child(view)
	view.bind_level(level)
	return view


func _spawn_monkey(view: LevelView, center_grid: Vector2) -> MonkeyView:
	var packed := load(MONKEY_SCENE_PATH) as PackedScene
	assert_object(packed).is_not_null()
	var monkey := packed.instantiate() as MonkeyView
	assert_object(monkey).is_not_null()
	auto_free(monkey)
	monkey.position = LevelGeometry.to_world_px(center_grid)
	view.monkey_layer.add_child(monkey)
	return monkey


func _register_three_monkeys(view: LevelView, _level: Dictionary) -> Dictionary:
	var nodes := {
		"p1": _spawn_monkey(view, NORMAL_CENTER),
		"p2": _spawn_monkey(view, LONGTAIL_CENTER),
		"p3": _spawn_monkey(view, TWINTAIL_CENTER),
	}
	view.set_runtime_monkeys([
		{"node": nodes["p1"], "pool_id": "p1", "kind_id": "normal", "center_grid": NORMAL_CENTER},
		{"node": nodes["p2"], "pool_id": "p2", "kind_id": "longtail", "center_grid": LONGTAIL_CENTER},
		{"node": nodes["p3"], "pool_id": "p3", "kind_id": "twintail", "center_grid": TWINTAIL_CENTER},
	])
	return nodes


func _three_monkey_fixture() -> Dictionary:
	var level := _level_for_kinds(KIND_IDS)
	var view := _instantiate_level(level)
	var nodes := _register_three_monkeys(view, level)
	return {"view": view, "nodes": nodes, "level": level}


func _ports_of_type(ports: Array, port_type: String) -> Array:
	var result: Array = []
	for port in ports:
		if String(port.get("type", "")) == port_type:
			result.append(port)
	return result


func _chain_ports(ports: Array) -> Array:
	var result: Array = []
	for port in ports:
		if String(port.get("type", "")) in LevelGeometry.PORT_TYPES:
			result.append(port)
	return result


func _ids(ports: Array) -> Array:
	var result: Array = []
	for port in ports:
		result.append(String(port.get("id", "")))
	return result


func _ports_by_id(ports: Array) -> Dictionary:
	var by_id := {}
	for port in ports:
		by_id[String(port.get("id", ""))] = port
	return by_id
