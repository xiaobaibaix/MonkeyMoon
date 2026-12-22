extends Node
## Probe 02 — PhysicsDirectSpaceState2D.intersect_shape for drag-picking.
## Setup: Area2D at (0,0), layer 1, CircleShape2D radius 45px; frozen RigidBody2D at (400,0), layer 1.
## Query: CircleShape2D radius 45px, mask 1, collide_with_areas=true, collide_with_bodies=false.
## Run: Godot --headless --path <probe dir> res://probe_02_picking.tscn

var _area: Area2D
var _body: RigidBody2D
var _frames: int = 0
var _done: bool = false
var _space: PhysicsDirectSpaceState2D

func _make_circle_shape(radius: float) -> CollisionShape2D:
	var cs := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	cs.shape = circle
	return cs

func _ready() -> void:
	get_tree().create_timer(15.0).timeout.connect(func() -> void: print("[02] WATCHDOG"); get_tree().quit(99))
	_area = Area2D.new()
	_area.name = "PickArea"
	_area.collision_layer = 1
	_area.collision_mask = 0
	add_child(_area)
	_area.add_child(_make_circle_shape(45.0))
	_area.position = Vector2.ZERO

	_body = RigidBody2D.new()
	_body.name = "BodyAt400"
	_body.collision_layer = 1
	_body.collision_mask = 0
	_body.freeze = true
	_body.freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
	add_child(_body)
	_body.add_child(_make_circle_shape(45.0))
	_body.position = Vector2(400, 0)

	_space = get_viewport().world_2d.direct_space_state
	print("[02] setup: area radius=45 layer=", _area.collision_layer, " shape=", _area.get_child(0).shape, " radius=", (_area.get_child(0).shape as CircleShape2D).radius)
	print("[02] setup: body radius=45 layer=", _body.collision_layer, " freeze=", _body.freeze, " pos=", _body.position)
	print("[02] world_2d = ", get_viewport().world_2d, " space_state = ", _space)

func _make_query(center: Vector2, mask: int, areas: bool, bodies: bool) -> PhysicsShapeQueryParameters2D:
	var params := PhysicsShapeQueryParameters2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 45.0
	params.shape = circle
	params.transform = Transform2D(0.0, center)
	params.collision_mask = mask
	params.collide_with_areas = areas
	params.collide_with_bodies = bodies
	params.exclude = []
	return params

func _names(hits: Array[Dictionary]) -> String:
	var names: Array[String] = []
	for h in hits:
		var c: Object = h.get("collider")
		names.append(str(c.name) if c != null else "<null>")
	return ", ".join(names)

func _run_queries() -> void:
	# 1) Baseline hit with the required parameters.
	var q1 := _make_query(Vector2.ZERO, 1, true, false)
	var r1: Array[Dictionary] = _space.intersect_shape(q1, 32)
	print("[02] baseline count=", r1.size(), " colliders=", _names(r1), " first=", r1[0] if r1.size() > 0 else {})

	# 2) Exclude the Area2D RID.
	var q2 := _make_query(Vector2.ZERO, 1, true, false)
	q2.exclude = [_area.get_rid()]
	var r2: Array[Dictionary] = _space.intersect_shape(q2, 32)
	print("[02] exclude(area_rid) count=", r2.size(), " colliders=", _names(r2))

	# 3) Mask mismatch: area is layer 1, query mask 2.
	var q3 := _make_query(Vector2.ZERO, 2, true, false)
	var r3: Array[Dictionary] = _space.intersect_shape(q3, 32)
	print("[02] mask_mismatch(2) count=", r3.size(), " colliders=", _names(r3))

	# 4) Bodies disabled => the frozen body at 400 is invisible while area at 0 is visible.
	var q4 := _make_query(Vector2(400, 0), 1, true, false)
	var r4: Array[Dictionary] = _space.intersect_shape(q4, 32)
	print("[02] at_body_only_areas count=", r4.size(), " colliders=", _names(r4))

	# 5) Bodies enabled => the frozen body is hit.
	var q5 := _make_query(Vector2(400, 0), 1, false, true)
	var r5: Array[Dictionary] = _space.intersect_shape(q5, 32)
	print("[02] at_body_only_bodies count=", r5.size(), " colliders=", _names(r5))

	# 6) Negative: query moved far away (900,0) => nothing.
	var q6 := _make_query(Vector2(900, 0), 1, true, false)
	var r6: Array[Dictionary] = _space.intersect_shape(q6, 32)
	print("[02] far_away count=", r6.size(), " colliders=", _names(r6))

	# 7) Boundary check: centers 90px apart with radii 45+45 => exactly touching. Informational only.
	var q7 := _make_query(Vector2(90, 0), 1, true, false)
	var r7: Array[Dictionary] = _space.intersect_shape(q7, 32)
	print("[02] touching_boundary_90px count=", r7.size(), " colliders=", _names(r7))

	# 8) Hit content field names for documentation.
	if r1.size() > 0:
		print("[02] hit dict keys=", r1[0].keys())

	print("[02] RESULT baseline_hit=", r1.size(), " exclude_hit=", r2.size(), " mask_mismatch_hit=", r3.size())
	print("[02] DONE")
	_done = true
	get_tree().quit(0)

func _physics_process(_delta: float) -> void:
	if _done:
		return
	_frames += 1
	if _frames == 3:
		print("[02] query called inside _physics_process at physics frame ", _frames)
		_run_queries()
