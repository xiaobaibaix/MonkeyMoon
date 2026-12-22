extends Node
## Probe 02b — is intersect_shape usable in _ready / immediately after add_child?
## Documentation says direct space state access is only safe inside _physics_process
## or after awaiting physics_frame. This probe measures what actually happens.

var _area: Area2D
var _space: PhysicsDirectSpaceState2D

func _build_area() -> void:
	_area = Area2D.new()
	_area.name = "PickArea"
	_area.collision_layer = 1
	_area.collision_mask = 0
	add_child(_area)
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 45.0
	cs.shape = c
	_area.add_child(cs)

func _query(tag: String) -> int:
	var params := PhysicsShapeQueryParameters2D.new()
	var c := CircleShape2D.new()
	c.radius = 45.0
	params.shape = c
	params.transform = Transform2D(0.0, Vector2.ZERO)
	params.collision_mask = 1
	params.collide_with_areas = true
	params.collide_with_bodies = false
	var hits: Array[Dictionary] = _space.intersect_shape(params, 32)
	print("[02b] ", tag, " => count=", hits.size())
	for h in hits:
		var col = h.get("collider")
		print("[02b]   collider=", col.name if col != null else "<null>")
	return hits.size()

func _ready() -> void:
	get_tree().create_timer(15.0).timeout.connect(func() -> void: print("[02b] WATCHDOG"); get_tree().quit(99))
	_build_area()
	_space = get_viewport().world_2d.direct_space_state
	print("[02b] space_state valid=", _space != null)
	_query("ready_immediately_after_add_child")
	await get_tree().physics_frame
	_query("after_await_physics_frame")
	await get_tree().process_frame
	_query("after_await_process_frame")
	await get_tree().physics_frame
	_query("after_second_physics_frame")
	print("[02b] DONE")
	get_tree().quit(0)
