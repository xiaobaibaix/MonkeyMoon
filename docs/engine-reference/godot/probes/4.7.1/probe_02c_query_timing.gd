extends Node
## Probe 02c — intersect_shape called from _process vs _physics_process.
## Determines whether the pick query is usable from an idle-frame handler.

var _area: Area2D
var _space: PhysicsDirectSpaceState2D
var _idle_calls: int = 0
var _phys_calls: int = 0
var _reported: bool = false

func _ready() -> void:
	get_tree().create_timer(15.0).timeout.connect(func() -> void: print("[02c] WATCHDOG"); get_tree().quit(99))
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
	_space = get_viewport().world_2d.direct_space_state

func _query(tag: String) -> void:
	var params := PhysicsShapeQueryParameters2D.new()
	var c := CircleShape2D.new()
	c.radius = 45.0
	params.shape = c
	params.transform = Transform2D(0.0, Vector2.ZERO)
	params.collision_mask = 1
	params.collide_with_areas = true
	params.collide_with_bodies = false
	var hits: Array[Dictionary] = _space.intersect_shape(params, 32)
	print("[02c] ", tag, " => count=", hits.size(), " idle_calls=", _idle_calls, " phys_calls=", _phys_calls)

func _process(_delta: float) -> void:
	_idle_calls += 1
	if _idle_calls == 2:
		_query("from_process_frame_2")
	if _idle_calls == 4 and not _reported:
		_reported = true
		_query("from_process_frame_4")
		print("[02c] DONE")
		get_tree().quit(0)

func _physics_process(_delta: float) -> void:
	_phys_calls += 1
	if _phys_calls == 1:
		print("[02c] first _physics_process _idle_calls=", _idle_calls)
		_query("from_physics_frame_1")
