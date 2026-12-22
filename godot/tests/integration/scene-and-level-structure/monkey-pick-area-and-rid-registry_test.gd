extends GdUnitTestSuite
## Story 013 — MonkeyPickArea and the RID pick registry.
## GDD: design/gdd/scene-and-level-structure.md (TR-scene-level-019, AC12)
## ADR-0007 / ADR-0008: the pickable Area2D + centred CircleShape2D live in the
## monkey_view.tscn template (scene first); LevelView owns the RID -> Node map
## and #4's single headless intersect_shape hit resolves through it.

const LEVEL_SCENE_PATH := "res://scenes/level.tscn"
const MONKEY_SCENE_PATH := "res://scenes/monkey_view.tscn"
const MONKEY_VIEW_SCRIPT := "res://scripts/presentation/monkey_view.gd"

## #4 drag-and-snap PICK_RADIUS: 0.45 grid cells, one cell = 100 px -> 45 px.
const EXPECTED_PICK_RADIUS_PX := 45.0
const EPSILON := 0.000001
const VECTOR_EPSILON := Vector2(0.000001, 0.000001)
const QUERY_LIMIT := 32

const MONKEY_A_POS := Vector2(-180.0, -120.0)
const MONKEY_B_POS := Vector2(160.0, -60.0)
const MONKEY_C_POS := Vector2(0.0, 80.0)


# ---------------------------------------------------------------------------
# AC1 — MonkeyPickArea (layer/mask/monitorable/input_pickable) + centred circle
# ---------------------------------------------------------------------------

func test_ac1_monkey_view_template_has_pick_area_and_centred_pick_radius_circle() -> void:
	assert_int(MonkeyView.LAYER_MONKEY).is_equal(1)
	assert_int(MonkeyView.MONKEY_LAYER_MASK).is_equal(2)
	assert_float(MonkeyView.PICK_RADIUS_CELLS).is_equal_approx(0.45, EPSILON)
	assert_float(MonkeyView.PICK_RADIUS_PX).is_equal_approx(EXPECTED_PICK_RADIUS_PX, EPSILON)
	var packed := load(MONKEY_SCENE_PATH) as PackedScene
	assert_object(packed).is_not_null()
	var monkey := packed.instantiate() as MonkeyView
	assert_object(monkey).is_not_null()
	auto_free(monkey)
	# The template is a scene: root Node2D + script, Area2D child, shape child.
	assert_bool(monkey is Node2D).is_true()
	assert_str((monkey.get_script() as Script).resource_path).is_equal(MONKEY_VIEW_SCRIPT)
	var area := monkey.get_node_or_null("MonkeyPickArea") as Area2D
	assert_object(area).is_not_null()
	assert_object(area.get_parent()).is_same(monkey)
	assert_int(area.collision_layer).is_equal(1 << MonkeyView.LAYER_MONKEY)
	assert_int(area.collision_layer).is_equal(2)
	assert_int(area.collision_mask).is_equal(0)
	assert_bool(area.monitorable).is_true()
	assert_bool(area.input_pickable).is_false()
	# Exactly one CollisionShape2D under the area, holding a CircleShape2D whose
	# radius is #4's PICK_RADIUS and whose centre is the monkey's centre.
	var shape_nodes: Array[CollisionShape2D] = []
	for child in area.get_children():
		if child is CollisionShape2D:
			shape_nodes.append(child as CollisionShape2D)
	assert_int(shape_nodes.size()).is_equal(1)
	if shape_nodes.size() == 1:
		var shape_node := shape_nodes[0]
		var circle := shape_node.shape as CircleShape2D
		assert_object(circle).is_not_null()
		if circle != null:
			assert_float(circle.radius).is_equal_approx(EXPECTED_PICK_RADIUS_PX, EPSILON)
		assert_vector(shape_node.position).is_equal_approx(Vector2.ZERO, VECTOR_EPSILON)
		assert_vector(area.position).is_equal_approx(Vector2.ZERO, VECTOR_EPSILON)
		# The pick body is the circle shape, never a Sprite boundary.
		assert_bool(shape_node.shape is CircleShape2D).is_true()


func test_ac1_each_spawned_monkey_gets_its_own_pick_area_and_circle() -> void:
	var view := _instantiate_level()
	await _settle()
	var monkeys: Array = []
	for position: Vector2 in [MONKEY_A_POS, MONKEY_B_POS, MONKEY_C_POS]:
		monkeys.append(_spawn_monkey(view, position))
	await _settle()
	var rids: Dictionary = {}
	var areas: Array = []
	for monkey: MonkeyView in monkeys:
		var area := monkey.get_node("MonkeyPickArea") as Area2D
		var shape := area.get_node("PickShape") as CollisionShape2D
		var circle := shape.shape as CircleShape2D
		assert_object(area).is_not_null()
		assert_object(circle).is_not_null()
		if circle == null:
			continue
		assert_int(area.collision_layer).is_equal(1 << MonkeyView.LAYER_MONKEY)
		assert_int(area.collision_mask).is_equal(0)
		assert_bool(area.monitorable).is_true()
		assert_bool(area.input_pickable).is_false()
		assert_float(circle.radius).is_equal_approx(EXPECTED_PICK_RADIUS_PX, EPSILON)
		assert_vector(shape.position).is_equal_approx(Vector2.ZERO, VECTOR_EPSILON)
		# @onready references point at the scene nodes.
		assert_object(monkey.pick_area).is_same(area)
		assert_object(monkey.pick_shape).is_same(shape)
		# Each monkey owns a distinct area/RID.
		assert_bool(rids.has(area.get_rid())).is_false()
		rids[area.get_rid()] = true
		areas.append(area)
	assert_int(areas.size()).is_equal(3)
	assert_int(rids.size()).is_equal(3)


# ---------------------------------------------------------------------------
# AC2 — LevelView RID -> Node registry, chain_node_for_rid, rebuild invalidation
# ---------------------------------------------------------------------------

func test_ac2_level_view_registers_each_monkey_rid_and_resolves_it_to_its_node() -> void:
	var view := _instantiate_level()
	await _settle()
	var a := _spawn_monkey(view, MONKEY_A_POS)
	var b := _spawn_monkey(view, MONKEY_B_POS)
	var c := _spawn_monkey(view, MONKEY_C_POS)
	await _settle()
	view.rebuild_pick_registry([a, b, c])
	for monkey: MonkeyView in [a, b, c]:
		var area := monkey.get_node("MonkeyPickArea") as Area2D
		assert_object(view.chain_node_for_rid(area.get_rid())).is_same(monkey)
	# An empty/unknown RID and an unrelated Area2D are not in the registry.
	assert_object(view.chain_node_for_rid(RID())).is_null()
	var other := Area2D.new()
	auto_free(other)
	view.add_child(other)
	assert_object(view.chain_node_for_rid(other.get_rid())).is_null()
	# Values are plain Nodes: the future #5 ChainNode can take this role.
	assert_bool(view.chain_node_for_rid(a.pick_area.get_rid()) is MonkeyView).is_true()


func test_ac2_register_unregister_and_rebuild_refresh_the_registry() -> void:
	var view := _instantiate_level()
	await _settle()
	var a := _spawn_monkey(view, MONKEY_A_POS)
	var b := _spawn_monkey(view, MONKEY_B_POS)
	await _settle()
	var a_area := a.pick_area
	var b_area := b.pick_area
	# register_pickable / unregister_pickable roundtrip.
	assert_bool(view.register_pickable(a, a_area)).is_true()
	assert_object(view.chain_node_for_rid(a_area.get_rid())).is_same(a)
	# Re-registering the same pair is allowed; another node cannot steal the RID.
	assert_bool(view.register_pickable(a, a_area)).is_true()
	assert_bool(view.register_pickable(b, a_area)).is_false()
	assert_object(view.chain_node_for_rid(a_area.get_rid())).is_same(a)
	# Null arguments are rejected without touching the registry.
	assert_bool(view.register_pickable(null, a_area)).is_false()
	assert_bool(view.register_pickable(a, null)).is_false()
	assert_object(view.chain_node_for_rid(a_area.get_rid())).is_same(a)
	view.unregister_pickable(a_area)
	assert_object(view.chain_node_for_rid(a_area.get_rid())).is_null()
	# Unregistering twice or with null is a harmless no-op.
	view.unregister_pickable(a_area)
	view.unregister_pickable(null)
	# rebuild accepts explicit {node, area} dictionaries as well as MonkeyViews.
	view.rebuild_pick_registry([{"node": b, "area": b_area}])
	assert_object(view.chain_node_for_rid(b_area.get_rid())).is_same(b)
	assert_object(view.chain_node_for_rid(a_area.get_rid())).is_null()
	# Unresolvable entries are skipped; the registry still starts cleared.
	view.rebuild_pick_registry([null, {}, {"node": a}, {"area": a_area}, 42])
	assert_object(view.chain_node_for_rid(b_area.get_rid())).is_null()
	assert_object(view.chain_node_for_rid(a_area.get_rid())).is_null()


func test_ac2_rebuild_and_clear_invalidate_old_rids_even_while_old_nodes_live() -> void:
	var view := _instantiate_level()
	await _settle()
	var old_a := _spawn_monkey(view, MONKEY_A_POS)
	var old_b := _spawn_monkey(view, MONKEY_B_POS)
	await _settle()
	view.rebuild_pick_registry([old_a, old_b])
	var old_a_rid := old_a.pick_area.get_rid()
	var old_b_rid := old_b.pick_area.get_rid()
	assert_object(view.chain_node_for_rid(old_a_rid)).is_same(old_a)
	assert_object(view.chain_node_for_rid(old_b_rid)).is_same(old_b)
	# Rebuild for a new set: the old monkey nodes are still alive in the scene
	# and their areas still exist, yet the old RIDs no longer resolve.
	var fresh := _spawn_monkey(view, MONKEY_C_POS)
	await _settle()
	view.rebuild_pick_registry([fresh])
	assert_object(view.chain_node_for_rid(old_a_rid)).is_null()
	assert_object(view.chain_node_for_rid(old_b_rid)).is_null()
	assert_object(view.chain_node_for_rid(fresh.pick_area.get_rid())).is_same(fresh)
	assert_bool(old_a.pick_area.get_rid() != fresh.pick_area.get_rid()).is_true()
	# Rebuild with an empty list clears everything.
	view.rebuild_pick_registry([])
	assert_object(view.chain_node_for_rid(fresh.pick_area.get_rid())).is_null()
	# clear_pick_registry behaves the same.
	view.rebuild_pick_registry([fresh])
	assert_object(view.chain_node_for_rid(fresh.pick_area.get_rid())).is_same(fresh)
	view.clear_pick_registry()
	assert_object(view.chain_node_for_rid(fresh.pick_area.get_rid())).is_null()


func test_cleanup_a_freed_monkey_cannot_be_resolved_through_the_registry() -> void:
	var view := _instantiate_level()
	await _settle()
	var a := _spawn_monkey(view, MONKEY_A_POS)
	var b := _spawn_monkey(view, MONKEY_B_POS)
	await _settle()
	view.rebuild_pick_registry([a, b])
	var a_rid := a.pick_area.get_rid()
	var b_rid := b.pick_area.get_rid()
	# Free A without unregistering: the stale entry must not be returned.
	a.queue_free()
	await _settle()
	assert_object(view.chain_node_for_rid(a_rid)).is_null()
	assert_object(view.chain_node_for_rid(b_rid)).is_same(b)
	# Unregistering B by its live area, then clearing, leave nothing behind.
	view.unregister_pickable(b.pick_area)
	assert_object(view.chain_node_for_rid(b_rid)).is_null()
	view.clear_pick_registry()
	assert_object(view.chain_node_for_rid(b_rid)).is_null()
	assert_object(view.chain_node_for_rid(a_rid)).is_null()


# ---------------------------------------------------------------------------
# AC3 — headless shape query hits a MonkeyPickArea, hit.rid resolves to the node
# ---------------------------------------------------------------------------

func test_ac3_headless_shape_query_hit_rid_resolves_to_its_monkey_node() -> void:
	var view := _instantiate_level()
	await _settle()
	var a := _spawn_monkey(view, MONKEY_A_POS)
	var b := _spawn_monkey(view, MONKEY_B_POS)
	await _settle()
	view.rebuild_pick_registry([a, b])
	await _physics_settle()
	var a_rid := a.pick_area.get_rid()
	var b_rid := b.pick_area.get_rid()
	# A query centred on monkey A hits only A's MonkeyPickArea.
	var hits_a := _intersect_at(view, a.global_position, MonkeyView.PICK_RADIUS_PX)
	assert_int(hits_a.size()).is_equal(1)
	if hits_a.size() == 1:
		var hit_a: Dictionary = hits_a[0]
		assert_bool(hit_a["rid"] == a_rid).is_true()
		assert_object(view.chain_node_for_rid(hit_a["rid"])).is_same(a)
	# A query centred on monkey B resolves to B, not A.
	var hits_b := _intersect_at(view, b.global_position, MonkeyView.PICK_RADIUS_PX)
	assert_int(hits_b.size()).is_equal(1)
	if hits_b.size() == 1:
		var hit_b: Dictionary = hits_b[0]
		assert_bool(hit_b["rid"] == b_rid).is_true()
		assert_object(view.chain_node_for_rid(hit_b["rid"])).is_same(b)
	# The hit radius is the 45 px pick circle: with a 45 px query circle the
	# two circles still overlap at 89 px centre distance (89 < 45 + 45) but
	# not at 91 px, so the pick radius is 45 px and not a sprite-sized box.
	var near_hits := _intersect_at(
		view, a.global_position + Vector2(EXPECTED_PICK_RADIUS_PX * 2.0 - 1.0, 0.0),
		MonkeyView.PICK_RADIUS_PX)
	assert_int(near_hits.size()).is_equal(1)
	if near_hits.size() == 1:
		assert_bool(near_hits[0]["rid"] == a_rid).is_true()
	var far_hits := _intersect_at(
		view, a.global_position + Vector2(EXPECTED_PICK_RADIUS_PX * 2.0 + 1.0, 0.0),
		MonkeyView.PICK_RADIUS_PX)
	assert_int(far_hits.size()).is_equal(0)
	# Without collide_with_areas (the default) the query never sees the areas.
	var body_only_hits := _intersect_at(
		view, a.global_position, MonkeyView.PICK_RADIUS_PX, false)
	assert_int(body_only_hits.size()).is_equal(0)
	# After a rebuild that drops A the stale RID is null even though A's area
	# is still physically present and the query still returns its RID.
	view.rebuild_pick_registry([b])
	assert_object(view.chain_node_for_rid(a_rid)).is_null()
	var stale_hits := _intersect_at(view, a.global_position, MonkeyView.PICK_RADIUS_PX)
	assert_int(stale_hits.size()).is_equal(1)
	if stale_hits.size() == 1:
		assert_bool(stale_hits[0]["rid"] == a_rid).is_true()
		assert_object(view.chain_node_for_rid(stale_hits[0]["rid"])).is_null()


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

func _instantiate_level() -> LevelView:
	var packed := load(LEVEL_SCENE_PATH) as PackedScene
	assert_object(packed).is_not_null()
	var view := packed.instantiate() as LevelView
	assert_object(view).is_not_null()
	auto_free(view)
	add_child(view)
	return view


func _spawn_monkey(view: LevelView, position: Vector2) -> MonkeyView:
	var packed := load(MONKEY_SCENE_PATH) as PackedScene
	assert_object(packed).is_not_null()
	var monkey := packed.instantiate() as MonkeyView
	assert_object(monkey).is_not_null()
	auto_free(monkey)
	monkey.position = position
	view.monkey_layer.add_child(monkey)
	return monkey


func _intersect_at(
		view: LevelView, center: Vector2, radius: float, collide_with_areas: bool = true) -> Array:
	var circle := CircleShape2D.new()
	circle.radius = radius
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = circle
	params.transform = Transform2D(0.0, center)
	params.collision_mask = 1 << MonkeyView.LAYER_MONKEY
	params.collide_with_areas = collide_with_areas
	params.collide_with_bodies = false
	params.exclude = []
	return view.get_world_2d().direct_space_state.intersect_shape(params, QUERY_LIMIT)


func _settle(frames: int = 2) -> void:
	for i in frames:
		await get_tree().process_frame


func _physics_settle(frames: int = 2) -> void:
	for i in frames:
		await get_tree().physics_frame
