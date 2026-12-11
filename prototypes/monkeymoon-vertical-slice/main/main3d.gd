# VERTICAL SLICE - NOT FOR PRODUCTION
# Validation Question: 用 3D 场景搭建“树枝 + 水塘 + 岸边”，玩法逻辑沿用 2D 版核心，能否跑通？
# Date: 2026-12-11
extends Node3D

const LEVEL_PATH := "res://prototypes/monkeymoon-vertical-slice/data/levels/art-01.json"
const PX := 100.0

var level: Dictionary = {}
var state: TreeState
var cam: Camera3D
var pool: Array = []
var dragging: Node3D = null
var root_nodes: Array = []
var message: Label
var water_y2d := 1480.0

func _ready() -> void:
	var f := FileAccess.open(LEVEL_PATH, FileAccess.READ)
	if f:
		level = JSON.parse_string(f.get_as_text())
	water_y2d = float(level.get("water_y", 1480.0))
	_build_env()
	_build_sky()
	_build_water()
	_build_shore()
	_build_tree()
	_build_monkeys()
	_build_hud()
	state = TreeState.new()
	state.placed.connect(_on_placed)
	state.break_happened.connect(_on_break)
	state.won.connect(_on_won)
	state.setup(level)
	state.slots_changed.connect(_rebuild_markers)
	_rebuild_markers()

func to_w(p: Vector2) -> Vector3:
	return Vector3((p.x - 540.0) / PX, (960.0 - p.y) / PX, 0.0)

func to_2d(w: Vector3) -> Vector2:
	return Vector2(w.x * PX + 540.0, 960.0 - w.y * PX)

func _material(c: Color, emission := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emission
	return m

func _quad(size: Vector2, pos: Vector2, color: Color, z: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.position = Vector3(pos.x, pos.y, z)
	mi.material_override = _material(color)
	add_child(mi)
	return mi

func _build_env() -> void:
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 19.2
	cam.position = Vector3(0, 0, 20)
	cam.near = 0.05
	cam.far = 100.0
	add_child(cam)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.06, 0.16)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.42, 0.60)
	env.ambient_light_energy = 0.6
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -30, 0)
	sun.light_color = Color(1.0, 0.86, 0.62)
	sun.light_energy = 1.1
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-15, 150, 0)
	fill.light_color = Color(0.35, 0.55, 0.85)
	fill.light_energy = 0.5
	add_child(fill)

func _build_sky() -> void:
	_quad(Vector2(10.8, 19.2), Vector2(0, 0), Color(0.05, 0.10, 0.26), -9.0)
	_quad(Vector2(10.8, 9.6), Vector2(0, -4.8), Color(0.08, 0.18, 0.34), -8.9)
	for i in range(40):
		var s := SphereMesh.new()
		s.radius = 0.02
		s.height = 0.04
		var mi := MeshInstance3D.new()
		mi.mesh = s
		mi.position = Vector3(-5.2 + float((i * 137) % 1040) / 100.0, -4.0 + float((i * 61) % 760) / 100.0, -8.5)
		mi.material_override = _material(Color(1, 1, 1), 1.5)
		add_child(mi)

func _waterline_y() -> float:
	var shore: Array = level.get("art", {}).get("shore", [])
	var min_y := 1e9
	for p in shore:
		min_y = minf(min_y, float(p[1]))
	return min_y if min_y < 1e8 else water_y2d

func _build_water() -> void:
	var top2d := float(level.get("art", {}).get("horizon", 690.0))
	var wy := to_w(Vector2(0, _waterline_y())).y
	var ty := to_w(Vector2(0, top2d)).y
	var h := wy - ty
	_quad(Vector2(10.8, h), Vector2(0, (wy + ty) * 0.5), Color(0.10, 0.34, 0.52, 0.92), -1.2)
	# 倒影
	var ref: Dictionary = level.get("art", {}).get("reflection", {})
	if not ref.is_empty():
		var p := to_w(Vector2(float(ref.get("x", 700.0)), float(ref.get("y", 1000.0))))
		var glow := _quad(Vector2(1.2, 2.6), Vector2(p.x, p.y), Color(1.0, 0.82, 0.42, 0.30), -1.1)
		glow.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var disc := CylinderMesh.new()
		disc.top_radius = 0.30
		disc.bottom_radius = 0.30
		disc.height = 0.02
		var mi := MeshInstance3D.new()
		mi.mesh = disc
		mi.rotation_degrees = Vector3(90, 0, 0)
		mi.position = p + Vector3(0, 0, -0.9)
		mi.material_override = _material(Color(1.0, 0.92, 0.65), 1.2)
		add_child(mi)

func _build_shore() -> void:
	var wy := to_w(Vector2(0, _waterline_y())).y
	var bottom := -9.8
	# 沙滩：水面线以下整片
	_quad(Vector2(10.8, wy - bottom), Vector2(0, (wy + bottom) * 0.5), Color(0.93, 0.82, 0.62), -0.9)
	# 草坡：岸线一条带
	_quad(Vector2(10.8, 0.7), Vector2(0, wy + 0.35), Color(0.24, 0.52, 0.28), -0.8)
	# 左侧草岸
	var bank_w := float(level.get("art", {}).get("bank_width", 2.4))
	_quad(Vector2(bank_w, wy - (-1.0)), Vector2(-5.4 + bank_w * 0.5, (wy - 1.0) * 0.5 + (wy - 1.0) * 0.0), Color(0.22, 0.48, 0.26), -0.75)

func _build_tree() -> void:
	var branch: Array = level.get("art", {}).get("branch", [])
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.55
	trunk.bottom_radius = 0.95
	trunk.height = 15.0
	trunk.radial_segments = 16
	var t := MeshInstance3D.new()
	t.mesh = trunk
	t.position = Vector3(-5.0, -2.0, -0.3)
	t.material_override = _material(Color(0.34, 0.20, 0.12))
	add_child(t)
	for i in range(branch.size() - 1):
		var a := to_w(Vector2(float(branch[i][0]), float(branch[i][1])))
		var b := to_w(Vector2(float(branch[i + 1][0]), float(branch[i + 1][1])))
		_cylinder_between(a + Vector3(0, 0, 0.2), b + Vector3(0, 0, 0.2), 0.42, Color(0.40, 0.25, 0.14))
	var fork: Array = level.get("art", {}).get("fork_branch", [])
	for i in range(fork.size() - 1):
		var fa := to_w(Vector2(float(fork[i][0]), float(fork[i][1])))
		var fb := to_w(Vector2(float(fork[i + 1][0]), float(fork[i + 1][1])))
		_cylinder_between(fa + Vector3(0, 0, 0.25), fb + Vector3(0, 0, 0.25), 0.28, Color(0.40, 0.25, 0.14))
	# 叶子
	for i in range(branch.size()):
		if i == 0:
			continue
		var p := to_w(Vector2(float(branch[i][0]), float(branch[i][1]))) + Vector3(0, 0.35, 0.3)
		var s := SphereMesh.new()
		s.radius = 0.5
		s.height = 0.9
		var mi := MeshInstance3D.new()
		mi.mesh = s
		mi.position = p
		mi.material_override = _material(Color(0.20, 0.45, 0.24))
		add_child(mi)

func _cylinder_between(a: Vector3, b: Vector3, radius: float, color: Color) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = a.distance_to(b)
	cyl.radial_segments = 12
	var mi := MeshInstance3D.new()
	mi.mesh = cyl
	mi.material_override = _material(color)
	add_child(mi)
	var mid := (a + b) * 0.5
	var dir := b - a
	if dir.length() > 0.001:
		var y_axis := dir.normalized()
		var x_axis := Vector3.UP.cross(y_axis)
		if x_axis.length() < 0.01:
			x_axis = Vector3.RIGHT
		x_axis = x_axis.normalized()
		var z_axis := x_axis.cross(y_axis).normalized()
		mi.transform = Transform3D(Basis(x_axis, y_axis, z_axis), mid)
	else:
		mi.position = mid

func _build_loops() -> void:
	for l in level.get("art", {}).get("loops", []):
		var p := to_w(Vector2(float(l[0]), float(l[1])))
		var rope_len := 0.95
		_cylinder_between(p + Vector3(0, rope_len, 0.35), p + Vector3(0, 0.18, 0.35), 0.05, Color(0.82, 0.66, 0.38))
		var tor := TorusMesh.new()
		tor.inner_radius = 0.16
		tor.outer_radius = 0.26
		var mi := MeshInstance3D.new()
		mi.mesh = tor
		mi.position = p + Vector3(0, 0.0, 0.35)
		mi.rotation_degrees = Vector3(90, 0, 0)
		mi.material_override = _material(Color(0.85, 0.68, 0.40))
		add_child(mi)

func _build_monkeys() -> void:
	_build_loops()
	var k := 0
	for item in level.get("pool", []):
		var kind := String(item.get("kind", "normal"))
		var sick := bool(item.get("sick", false))
		var m := Node3D.new()
		m.set_meta("kind_id", kind)
		m.set_meta("sick", sick)
		var body := CapsuleMesh.new()
		body.radius = 0.30
		body.height = 0.86
		var mi := MeshInstance3D.new()
		mi.mesh = body
		mi.material_override = _material(MonkeyKindData.color_of(kind))
		m.add_child(mi)
		var tail := CylinderMesh.new()
		tail.top_radius = 0.03
		tail.bottom_radius = 0.05
		tail.height = 0.6
		var ti := MeshInstance3D.new()
		ti.mesh = tail
		ti.position = Vector3(0.28, 0.1, 0)
		ti.rotation_degrees = Vector3(0, 0, -35)
		ti.material_override = mi.material_override
		m.add_child(ti)
		m.position = to_w(Vector2(180.0 + float(k) * 150.0, 1700.0))
		m.set_meta("home", m.position)
		add_child(m)
		pool.append({"node": m, "used": false, "home": m.position})
		k += 1

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	message = Label.new()
	message.text = "拖到绳环或尾巴上；R 重开"
	message.position = Vector2(40, 40)
	message.modulate = Color(0.85, 0.9, 1.0)
	layer.add_child(message)

func _rebuild_markers() -> void:
	for n in root_nodes:
		if is_instance_valid(n):
			n.queue_free()
	root_nodes.clear()
	for s in state.free_slots():
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.12
		sm.height = 0.24
		mi.mesh = sm
		mi.position = to_w(Vector2(float(s["x"]), float(s["y"]))) + Vector3(0, 0, 0.4)
		mi.material_override = _material(Color(1.0, 0.85, 0.45), 0.8)
		add_child(mi)
		root_nodes.append(mi)

func _process(_delta: float) -> void:
	state.tick(_delta)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_try_pick(event.position)
		else:
			_try_drop(event.position)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_R:
		get_tree().reload_current_scene()

func _mouse_2d(screen: Vector2) -> Vector2:
	var o := cam.project_ray_origin(screen)
	var d := cam.project_ray_normal(screen)
	var t := -o.z / d.z
	return to_2d(o + d * t)

func _try_pick(screen: Vector2) -> void:
	var p := _mouse_2d(screen)
	for item in pool:
		if item["used"]:
			continue
		var n: Node3D = item["node"]
		if p.distance_to(to_2d(n.position)) <= 70.0:
			dragging = n
			return

func _try_drop(screen: Vector2) -> void:
	if dragging == null:
		return
	var n := dragging
	dragging = null
	var p := _mouse_2d(screen)
	var idx := state.nearest_slot(p)
	if idx < 0:
		n.position = n.get_meta("home")
		message.text = "没挂上，松手太远"
		return
	var res := state.try_place(String(n.get_meta("kind_id")), bool(n.get_meta("sick")), idx)
	if res != "ok":
		n.position = n.get_meta("home")
		message.text = "超重，这只猴扛不住"
		return
	_pending = n

var _pending: Node3D = null

func _on_placed(index: int, kind_id: String) -> void:
	if _pending == null:
		return
	var slot: Dictionary = state.nodes[index]
	_pending.position = to_w(Vector2(float(slot["x"]), float(slot["y"]))) + Vector3(0, 0, 0.5)
	_pending.set_meta("used", true)
	for item in pool:
		if item["node"] == _pending:
			item["used"] = true
	_pending = null
	message.text = "挂上了：" + MonkeyKindData.display_name(kind_id)

func _on_break(break_index: int, restored: Array) -> void:
	message.text = "断了！"
	for item in pool:
		item["used"] = false
		var n: Node3D = item["node"]
		n.position = n.get_meta("home")
		state._input_locked = false

func _on_won() -> void:
	message.text = "通了！再按 R 重开"
