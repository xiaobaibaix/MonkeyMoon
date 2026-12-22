extends Node
## Probe 03 — PinJoint2D + two RigidBody2D in headless 4.7.1.
## Numerical sanity ONLY: not a claim about game collision/feel.
## Two circles (r=20) at (-50,0)/(50,0), PinJoint2D node at global (0,0), softness checked.

var _world: Node2D
var _a: RigidBody2D
var _b: RigidBody2D
var _joint: PinJoint2D
var _anchor_a: Vector2
var _anchor_b: Vector2
var _setup_ok: bool = false

func _wait_physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _circle_body(radius: float) -> RigidBody2D:
	var b := RigidBody2D.new()
	b.mass = 1.0
	b.gravity_scale = 0.0
	b.linear_damp = 0.0
	b.angular_damp = 0.0
	b.can_sleep = false
	b.collision_layer = 0
	b.collision_mask = 0
	var cs := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	cs.shape = circle
	b.add_child(cs)
	return b

func _gap() -> float:
	var pa: Vector2 = _a.to_global(_anchor_a)
	var pb: Vector2 = _b.to_global(_anchor_b)
	return pa.distance_to(pb)

func _ready() -> void:
	get_tree().create_timer(25.0).timeout.connect(func() -> void: print("[03] WATCHDOG"); get_tree().quit(99))
	print("[03] engine 2d physics setting = ", ProjectSettings.get_setting("physics/2d/physics_engine"))
	var prop_names: Array[String] = []
	for p in ClassDB.class_get_property_list("PinJoint2D"):
		prop_names.append(str(p.name))
	print("[03] PinJoint2D property names = ", prop_names)
	_world = Node2D.new()
	_world.name = "World"
	add_child(_world)
	_a = _circle_body(20.0)
	_a.name = "BodyA"
	_world.add_child(_a)
	_a.position = Vector2(-50, 0)
	_b = _circle_body(20.0)
	_b.name = "BodyB"
	_world.add_child(_b)
	_b.position = Vector2(50, 0)
	await _wait_physics(2)
	print("[03] bodies reset: a=", _a.position, " b=", _b.position, " a.mass=", _a.mass, " a.gravity_scale=", _a.gravity_scale, " can_sleep=", _a.can_sleep)

	# Joint node is placed at the global anchor; node_a/node_b are NodePaths relative to the joint.
	_joint = PinJoint2D.new()
	_joint.name = "PinAtOrigin"
	_world.add_child(_joint)
	_joint.global_position = Vector2.ZERO
	_joint.softness = 0.0
	print("[03] joint properties before link: softness=", _joint.softness, " motor_enabled=", _joint.motor_enabled, " angular_limit_enabled=", _joint.angular_limit_enabled)
	_joint.node_a = _joint.get_path_to(_a)
	_joint.node_b = _joint.get_path_to(_b)
	print("[03] node_a=", _joint.node_a, " (", _joint.get_node(_joint.node_a).name, ") node_b=", _joint.node_b, " get_path_to(a)=", _joint.get_path_to(_a))
	_anchor_a = _a.to_local(_joint.global_position)
	_anchor_b = _b.to_local(_joint.global_position)
	print("[03] local anchors: a=", _anchor_a, " b=", _anchor_b, " joint.global=", _joint.global_position)
	print("[03] initial gap=", _gap(), " dist a-center to joint=", _a.global_position.distance_to(_joint.global_position), " dist b-center to joint=", _b.global_position.distance_to(_joint.global_position))
	_setup_ok = true

	# --- rest 1: no external force for 30 physics frames ---
	var rest_max_gap: float = 0.0
	for i in 30:
		await get_tree().physics_frame
		rest_max_gap = maxf(rest_max_gap, _gap())
	print("[03] after 30 frames at rest: gap=", _gap(), " max_rest_gap=", rest_max_gap, " a=", _a.global_position, " b=", _b.global_position)

	# --- force: impulse on B only; the pin should keep the anchor points together ---
	var pre_impulse_gap: float = _gap()
	_b.apply_central_impulse(Vector2(0, 600))
	var max_gap: float = 0.0
	var max_gap_frame: int = 0
	var min_center_dist: float = 999999.0
	var max_center_dist: float = 0.0
	for i in 120:
		await get_tree().physics_frame
		var g: float = _gap()
		if g > max_gap:
			max_gap = g
			max_gap_frame = i
		var da: float = _a.to_global(_anchor_a).distance_to(_a.global_position)
		var db: float = _b.to_global(_anchor_b).distance_to(_b.global_position)
		min_center_dist = minf(min_center_dist, minf(da, db))
		max_center_dist = maxf(max_center_dist, maxf(da, db))
	print("[03] after impulse (120 frames): gap=", _gap(), " pre_impulse_gap=", pre_impulse_gap, " max_gap=", max_gap, " at_frame=", max_gap_frame)
	print("[03] center-to-anchor distance range over impulse run: min=", min_center_dist, " max=", max_center_dist, " (expected 50 each)")
	print("[03] final positions a=", _a.global_position, " b=", _b.global_position, " a_vel=", _a.linear_velocity, " b_vel=", _b.linear_velocity, " b_angvel=", _b.angular_velocity)
	print("[03] gap after impulse is ", ("<= 1px" if max_gap <= 1.0 else "> 1px"), " (threshold 1px, informational)")

	# Another small impulse to confirm it still holds under a second pull.
	_a.apply_central_impulse(Vector2(0, -300))
	var max_gap2: float = 0.0
	for i in 60:
		await get_tree().physics_frame
		max_gap2 = maxf(max_gap2, _gap())
	print("[03] after second impulse (60 frames): max_gap=", max_gap2)

	# --- release ---
	_gap()  # no-op read before freeing
	_joint.queue_free()
	await get_tree().process_frame
	await get_tree().physics_frame
	print("[03] after queue_free + process/physics frame: joint still in tree=", is_instance_valid(_joint), " is_queued_for_deletion=", _joint.is_queued_for_deletion() if is_instance_valid(_joint) else "n/a")
	if is_instance_valid(_joint):
		print("[03] joint still valid after one await; waiting process_frame x2")
		await get_tree().process_frame
		await get_tree().process_frame
	print("[03] after release: is_instance_valid(joint)=", is_instance_valid(_joint))
	var gap_at_release: float = _gap()
	_b.apply_central_impulse(Vector2(0, 300))
	for i in 30:
		await get_tree().physics_frame
	print("[03] after release + impulse: gap=", _gap(), " gap_at_release=", gap_at_release)
	print("[03] release separates bodies: ", _gap() > gap_at_release + 1.0)
	var joints_left: int = 0
	for c in _world.get_children():
		if c is PinJoint2D: joints_left += 1
	print("[03] PinJoint2D children remaining in world = ", joints_left)
	print("[03] RESULT: joint setup ok=", _setup_ok, " max_gap=", max_gap, " after_release_gap=", _gap())
	print("[03] DONE")
	get_tree().quit(0)
