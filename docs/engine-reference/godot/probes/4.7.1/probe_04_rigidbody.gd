extends Node
## Probe 04 — RigidBody2D runtime properties: gravity_scale, mass, sleeping, can_sleep.
## Does NOT assess collision feel; only that properties are settable at runtime and change simulation.

var _world: Node2D

func _circle_body(radius: float = 20.0) -> RigidBody2D:
	var b := RigidBody2D.new()
	b.collision_layer = 0
	b.collision_mask = 0
	b.linear_damp = 0.0
	b.angular_damp = 0.0
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = radius
	cs.shape = c
	b.add_child(cs)
	return b

func _wait_physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _ready() -> void:
	get_tree().create_timer(30.0).timeout.connect(func() -> void: print("[04] WATCHDOG"); get_tree().quit(99))
	for pl in ProjectSettings.get_property_list():
		if str(pl.get("name", "")) == "physics/2d/physics_engine":
			print("[04] physics_engine setting descriptor: name=", pl.get("name"), " type=", pl.get("type"), " hint=", pl.get("hint"), " hint_string=", pl.get("hint_string"))
	print("[04] physics_engine setting = ", ProjectSettings.get_setting("physics/2d/physics_engine"), " revert=", ProjectSettings.property_get_revert("physics/2d/physics_engine"))
	print("[04] default_linear_damp=", ProjectSettings.get_setting("physics/2d/default_linear_damp"), " default_angular_damp=", ProjectSettings.get_setting("physics/2d/default_angular_damp"))

	print("[04] ProjectSettings physics/2d/physics_engine = ", ProjectSettings.get_setting("physics/2d/physics_engine"))
	print("[04] PhysicsServer2D.get_class() = ", PhysicsServer2D.get_class())
	print("[04] ProjectSettings physics/2d/default_gravity = ", ProjectSettings.get_setting("physics/2d/default_gravity"))
	for k in ["physics/2d/sleep_threshold_linear", "physics/2d/sleep_threshold_angular", "physics/2d/time_before_sleep"]:
		print("[04] setting ", k, " = ", (ProjectSettings.get_setting(k) if ProjectSettings.has_setting(k) else "<absent>"))
	_world = Node2D.new()
	_world.name = "World"
	add_child(_world)

	# --- gravity_scale: three bodies dropped from rest for 30 physics frames ---
	var grav_bodies: Array[RigidBody2D] = []
	for i in 3:
		var b := _circle_body()
		b.name = "Grav%d" % i
		b.position = Vector2(i * 200.0, 0.0)
		b.gravity_scale = float(i)
		_world.add_child(b)
		grav_bodies.append(b)
	await _wait_physics(30)
	for i in 3:
		print("[04] gravity_scale=", i, " -> pos=", grav_bodies[i].position, " vel=", grav_bodies[i].linear_velocity)
	print("[04] gravity_scale runtime set visible: y0<y1<y2 = ", grav_bodies[0].position.y < grav_bodies[1].position.y and grav_bodies[1].position.y < grav_bodies[2].position.y)

	# --- mass: same impulse, different velocities ---
	var m1 := _circle_body()
	m1.name = "Mass1"
	m1.position = Vector2(1000, 0)
	m1.gravity_scale = 0.0
	_world.add_child(m1)
	var m4 := _circle_body()
	m4.name = "Mass4"
	m4.position = Vector2(1000, 300)
	m4.gravity_scale = 0.0
	m4.mass = 4.0
	_world.add_child(m4)
	await _wait_physics(2)
	print("[04] before impulse: mass1.mass=", m1.mass, " mass4.mass=", m4.mass, " v1=", m1.linear_velocity, " v4=", m4.linear_velocity)
	m1.apply_central_impulse(Vector2(600, 0))
	m4.apply_central_impulse(Vector2(600, 0))
	print("[04] right after apply_central_impulse(600,0): v1=", m1.linear_velocity, " v4=", m4.linear_velocity)
	await _wait_physics(2)
	print("[04] 2 physics frames later: v1=", m1.linear_velocity, " v4=", m4.linear_velocity)

	# --- manually set sleeping=true: visible effect (freezes under gravity until woken) ---
	var slp := _circle_body()
	slp.name = "ManualSleep"
	slp.position = Vector2(1400, 0)
	slp.gravity_scale = 1.0
	_world.add_child(slp)
	await _wait_physics(2)
	print("[04] sleep body defaults: sleeping=", slp.sleeping, " can_sleep=", slp.can_sleep)
	var y_before_sleep: float = slp.position.y
	slp.sleeping = true
	print("[04] set sleeping=true; sleeping now=", slp.sleeping, " y=", slp.position.y)
	await _wait_physics(30)
	print("[04] after 30 frames while sleeping=true: sleeping=", slp.sleeping, " y=", slp.position.y, " moved=", slp.position.y - y_before_sleep)
	slp.sleeping = false
	var y_wake: float = slp.position.y
	await _wait_physics(10)
	print("[04] after sleeping=false + 10 frames: sleeping=", slp.sleeping, " y=", slp.position.y, " moved_since_wake=", slp.position.y - y_wake)

	# --- auto-sleep: can_sleep true vs false, at rest, gravity off ---
	var auto_a := _circle_body()
	auto_a.name = "AutoSleepTrue"
	auto_a.position = Vector2(1700, 0)
	auto_a.gravity_scale = 0.0
	auto_a.can_sleep = true
	_world.add_child(auto_a)
	var auto_b := _circle_body()
	auto_b.name = "AutoSleepFalse"
	auto_b.position = Vector2(1700, 100)
	auto_b.gravity_scale = 0.0
	auto_b.can_sleep = false
	_world.add_child(auto_b)
	var saw_auto_sleep: bool = false
	for i in 240:
		await get_tree().physics_frame
		if auto_a.sleeping:
			saw_auto_sleep = true
			print("[04] auto-sleep observed for can_sleep=true at physics frame ", i + 1)
			break
	print("[04] after up-to-240 frames: auto_a.sleeping=", auto_a.sleeping, " auto_b.sleeping=", auto_b.sleeping, " saw_auto_sleep=", saw_auto_sleep)
	print("[04] can_sleep set at runtime: auto_a.can_sleep=", auto_a.can_sleep, " auto_b.can_sleep=", auto_b.can_sleep)
	# wake auto_a by setting sleeping=false and confirm it accepts motion again
	auto_a.sleeping = false
	auto_a.apply_central_impulse(Vector2(100, 0))
	await _wait_physics(5)
	print("[04] auto_a after wake + impulse: sleeping=", auto_a.sleeping, " pos=", auto_a.position, " vel=", auto_a.linear_velocity)

	print("[04] RESULT: physics_engine_setting=", ProjectSettings.get_setting("physics/2d/physics_engine"), " server_class=", PhysicsServer2D.get_class())
	print("[04] DONE")
	get_tree().quit(0)