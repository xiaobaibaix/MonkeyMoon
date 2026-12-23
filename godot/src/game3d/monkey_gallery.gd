extends Node3D
## 3D 猴子画廊（throwaway 原型）：把 10 种形状的猴子摆出来看绒毛效果（I/L/T/X/W + 上凸/下凸/上凹/下凹/团）
## 右上角 FurPanel 实时调 sofluffy 参数（F2 收起/展开）。
## 连接 demo：抓点 / 挂点分开 ——
##   抓点 = 被拖猴子身上的 5 个固定抓取点（左右手掌 / 左右脚掌 / 尾巴尖），用上就把手/脚/尾巴卷起来；
##   挂点 = 别的猴子身上能被抓的地方：预设挂点（头顶/手/脚…）+ 表面任意一点（最近顶点），树枝也算一个固定挂点。
##   拖一只猴子 → 它的抓点靠近挂点就吸附。

const MonkeyBody3D := preload("res://src/game3d/monkey3d.gd")

const SHAPES: Array = [
	["I", Color("#f0bf5a")],
	["L", Color("#9f8bf0")],
	["T", Color("#e37f5a")],
	["X", Color("#78b4e0")],
	["W", Color("#7fbf6f")],
	["上凸", Color("#e0a0c0")],
	["下凸", Color("#a0d8c0")],
	["上凹", Color("#d0b070")],
	["下凹", Color("#90a0d8")],
	["团", Color("#d8c8a0")],
]

## 形状色往白里调一半再乘到贴图上：保留模型自带的毛色细节（太满会把贴图盖成一片纯色）
const TINT_WHITEN := 0.5

## 三列四行：I/L/T ｜ X/W/上凸 ｜ 下凸/上凹/下凹 ｜ 团 居中（给顶部树枝和调参面板留空）
const SLOTS: Array = [
	Vector3(-2.1, 2.2, 0.0),
	Vector3(0.0, 2.2, 0.0),
	Vector3(2.1, 2.2, 0.0),
	Vector3(-2.1, -0.3, 0.0),
	Vector3(0.0, -0.3, 0.0),
	Vector3(2.1, -0.3, 0.0),
	Vector3(-2.1, -2.8, 0.0),
	Vector3(0.0, -2.8, 0.0),
	Vector3(2.1, -2.8, 0.0),
	Vector3(0.0, -5.3, 0.0),
]

## 树枝（固定挂点）世界坐标：顶部中间的空档（调参面板下面）
const BRANCH_POS := Vector3(0.0, 3.8, 0.0)
## 松手吸附半径（世界单位；猴子约 2 单位高）
const SNAP_RADIUS := 0.5
## 鼠标拾取半径：射线离骨骼质点多近算点到（世界单位）
const PICK_RADIUS := 0.45
## 连接约束每帧迭代次数
const JOINT_ITERATIONS := 4

## 绒毛默认参数（重置用，与 monkey3d.gd / sofluffy 的默认值一致）
const FUR_DEFAULTS := {
	"number_of_shells": 64,
	"length": 0.05 / 0.4,  # monkey3d 的毛长 0.05 ÷ 模型缩放 0.4（sofluffy 用网格局部单位）
	"density": 0.3,
	"scruffiness": 0.2,
	"thickness_scale": 2.0,
	"curls_twist": 48.0,
	"curls_fill": PI / 4.0,
	"turbulence_strength": 0.3,
	"jitter_strength": 0.0,
	"normal_strength": 1.0,
}

var monkeys: Array = []
## 连接：两只猴子的挂点对挂点 [{ma, ai, mb, bi}]
## 连接：抓点 ↔ 挂点 [{ma, gi, mb, hang}]；hang = {kind: "preset", hi} 或 {kind: "surface", sim, off}
var _joints: Array = []
## 挂在树枝上的连接 [{m, ai}]
var _branch_links: Array = []
var _branch_used := false
var _dragging = null
## 当前选中的猴子（最后一次点到的；没在拖时 Q/E/A/D/W/S 转它）
var _selected = null
## 每次按键旋转的角度（度）
const ROTATE_STEP := 15.0
var _drag_offset := Vector3.ZERO
var _drag_z := 0.0
## 拖动速度（世界单位/秒）：松手吸附时交给软体，挂上去会顺着惯性摆
var _drag_vel := Vector3.ZERO
var _drag_prev := Vector3.ZERO
## 猴子 → 原位（松手没吸附就回原位）
var _home: Dictionary = {}
## 拖动时显示的空闲挂点小球 / 被拖猴子的空闲抓点小球 / 吸附目标高亮
var _anchor_dots: Array = []
var _grab_dots: Array = []
var _snap_marker: MeshInstance3D


func _ready() -> void:
	# 数值越大越晚：要在所有猴子的 _physics_process 之后解连接约束
	process_physics_priority = 10
	$DirectionalLight3D.rotation_degrees = Vector3(-38.0, 28.0, 0.0)
	_make_branch()
	_make_markers()
	for i in range(SHAPES.size()):
		var m = MonkeyBody3D.new()
		m.shape_id = SHAPES[i][0]
		m.tint = SHAPES[i][1].lerp(Color(1, 1, 1), TINT_WHITEN)
		m.position = SLOTS[i]
		add_child(m)
		monkeys.append(m)
		_home[m] = SLOTS[i]
	$UI/FurPanel.refresh()


func reset_fur() -> void:
	for i in range(monkeys.size()):
		var m = monkeys[i]
		m.tint = SHAPES[i][1].lerp(Color(1, 1, 1), TINT_WHITEN)
		for fur in m.furs:
			for k in FUR_DEFAULTS.keys():
				if k == "number_of_shells":
					fur.number_of_shells = int(FUR_DEFAULTS[k])
				else:
					fur.set(k, float(FUR_DEFAULTS[k]))
			fur.height_gradient = m.make_height_gradient()
			fur.curls_enabled = false


# ---------------------------------------------------------------- 树枝 & 挂点标记

func _make_sphere(radius: float, color: Color, emissive: float, through := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = radius
	sph.height = radius * 2.0
	mi.mesh = sph
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if emissive > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emissive
	if through:
		# 挂点标记要盖在绒毛上（挂点在模型体内，正常深度测试会被挡掉）
		mat.no_depth_test = true
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.render_priority = 1
	mi.material_override = mat
	return mi


func _make_branch() -> void:
	# 横杆
	var bar := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.05
	cyl.bottom_radius = 0.05
	cyl.height = 1.3
	bar.mesh = cyl
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("#8a6a45")
	bar.material_override = wood
	bar.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	bar.position = BRANCH_POS + Vector3(0.0, 0.22, 0.0)
	add_child(bar)
	# 树枝上的挂点小球
	var ball := _make_sphere(0.11, Color("#ffcf5a"), 1.2)
	ball.position = BRANCH_POS
	add_child(ball)


func _make_markers() -> void:
	for i in range(20):
		var dot := _make_sphere(0.055, Color("#ffe08a"), 1.0, true)
		dot.visible = false
		add_child(dot)
		_anchor_dots.append(dot)
	for i in range(8):
		var dot2 := _make_sphere(0.06, Color("#8ad8ff"), 1.2, true)
		dot2.visible = false
		add_child(dot2)
		_grab_dots.append(dot2)
	_snap_marker = _make_sphere(0.16, Color("#7dff9a"), 1.6, true)
	_snap_marker.visible = false
	add_child(_snap_marker)


# ---------------------------------------------------------------- 输入

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pick(event.position)
		elif _dragging != null:
			_drop()
		return
	if event is InputEventMouseMotion and _dragging != null:
		_drag_to(event.position)
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F2:
		$UI/FurPanel.visible = not $UI/FurPanel.visible
	elif event.keycode == KEY_G:
		# 重力软体 开/关：对比硬姿势和垂下来的软体（重新摆姿势会清掉连接）
		_clear_connections()
		for m in monkeys:
			m.软体启用 = not m.软体启用
	elif event.keycode == KEY_SPACE:
		# 推一把：给自由质点一个横向冲量，看猴子晃
		for m in monkeys:
			var dir := Vector3(1.0 if randf() < 0.5 else -1.0, 0.0, 0.0)
			m.poke(dir * randf_range(8.0, 16.0))
	elif event.keycode == KEY_Q:
		_rotate_selected(Vector3(0, 0, 1), ROTATE_STEP)
	elif event.keycode == KEY_E:
		_rotate_selected(Vector3(0, 0, 1), -ROTATE_STEP)
	elif event.keycode == KEY_A:
		_rotate_selected(Vector3(0, 1, 0), -ROTATE_STEP)
	elif event.keycode == KEY_D:
		_rotate_selected(Vector3(0, 1, 0), ROTATE_STEP)
	elif event.keycode == KEY_W:
		_rotate_selected(Vector3(1, 0, 0), ROTATE_STEP)
	elif event.keycode == KEY_S:
		_rotate_selected(Vector3(1, 0, 0), -ROTATE_STEP)


## 旋转选中的猴子（正在拖就转被拖的那只）：绕身体中心转，画面位置不动。
func _rotate_selected(axis: Vector3, deg: float) -> void:
	var m = _dragging if _dragging != null else _selected
	if m == null:
		return
	if _dragging == null and m._attached:
		return  # 已挂着的猴子先拖起来再转（否则连接约束会把它拽回去）
	var c0: Vector3 = _body_center_world(m)
	m.rotate(axis, deg_to_rad(deg))
	var c1: Vector3 = _body_center_world(m)
	m.position += c0 - c1
	if _dragging != null:
		_update_dots()


func _body_center_world(m) -> Vector3:
	var xf: Transform3D = m.skeleton.global_transform
	var sum := Vector3.ZERO
	var n: int = m._sim_pos.size()
	for p in m._sim_pos:
		sum += p
	return xf * (sum / float(maxi(1, n)))


func _mouse_on_z(mouse_pos: Vector2, z: float) -> Vector3:
	var cam: Camera3D = $Camera3D
	var o: Vector3 = cam.project_ray_origin(mouse_pos)
	var d: Vector3 = cam.project_ray_normal(mouse_pos)
	if absf(d.z) < 1e-5:
		return o
	return o + d * ((z - o.z) / d.z)


## 鼠标射线最近（离骨骼质点最近）的猴子 → 开始拖
func _pick(mouse_pos: Vector2) -> void:
	var cam: Camera3D = $Camera3D
	var o: Vector3 = cam.project_ray_origin(mouse_pos)
	var d: Vector3 = cam.project_ray_normal(mouse_pos)
	var best = null
	var best_d: float = PICK_RADIUS
	for m in monkeys:
		var xf: Transform3D = m.skeleton.global_transform
		for k in range(m._sim_pos.size()):
			var wp: Vector3 = xf * m._sim_pos[k]
			var t: float = maxf((wp - o).dot(d), 0.0)
			var dist: float = wp.distance_to(o + d * t)
			if dist < best_d:
				best_d = dist
				best = m
	if best == null:
		return
	_selected = best
	_dragging = best
	_detach_monkey(best)
	best.begin_drag()
	_drag_z = best.position.z
	_drag_offset = best.position - _mouse_on_z(mouse_pos, _drag_z)
	_drag_vel = Vector3.ZERO
	_drag_prev = best.position
	_update_dots()


func _drag_to(mouse_pos: Vector2) -> void:
	if _dragging == null:
		return
	_dragging.position = _mouse_on_z(mouse_pos, _drag_z) + _drag_offset
	_update_dots()


## 每帧估一次拖动速度（平滑一下，手抖不算）
func _process(delta: float) -> void:
	if _dragging == null:
		return
	if delta > 0.0:
		var v: Vector3 = (_dragging.position - _drag_prev) / delta
		_drag_vel = _drag_vel.lerp(v, 0.4)
	_drag_prev = _dragging.position


## 被拖猴子的空闲抓点 + 别的猴子的空闲预设挂点 + 最近的吸附目标高亮
func _update_dots() -> void:
	var snap: Dictionary = _find_snap()
	if snap.is_empty():
		_snap_marker.visible = false
	elif snap["kind"] == "branch":
		_snap_marker.position = BRANCH_POS
		_snap_marker.visible = true
	elif snap["kind"] == "preset":
		_snap_marker.position = snap["m"].hang_world(snap["hi"])
		_snap_marker.visible = true
	else:
		_snap_marker.position = snap["hang"]["world"]
		_snap_marker.visible = true
	# 被拖猴子的空闲抓点（蓝）
	var gi := 0
	if _dragging != null:
		for k in range(_dragging.grab_count()):
			if _dragging._grabs[k]["used"]:
				continue
			if gi >= _grab_dots.size():
				break
			_grab_dots[gi].position = _dragging.grab_world(k)
			_grab_dots[gi].visible = true
			gi += 1
	for j in range(gi, _grab_dots.size()):
		_grab_dots[j].visible = false
	# 别的猴子的空闲预设挂点（黄）+ 树枝
	var i := 0
	for m in monkeys:
		if m == _dragging:
			continue
		for hi in range(m.hang_count()):
			if m._hang_presets[hi]["used"]:
				continue
			if i >= _anchor_dots.size():
				break
			_anchor_dots[i].position = m.hang_world(hi)
			_anchor_dots[i].visible = true
			i += 1
	if not _branch_used and i < _anchor_dots.size():
		_anchor_dots[i].position = BRANCH_POS
		_anchor_dots[i].visible = true
		i += 1
	for j in range(i, _anchor_dots.size()):
		_anchor_dots[j].visible = false


func _hide_dots() -> void:
	for dot in _anchor_dots:
		dot.visible = false
	for dot in _grab_dots:
		dot.visible = false
	_snap_marker.visible = false


# ---------------------------------------------------------------- 吸附 & 连接

## 被拖猴子的空闲抓点 × （树枝 + 其他猴子的空闲预设挂点 + 其他猴子的表面任意点）→ 最近的一对
func _find_snap() -> Dictionary:
	var best := {}
	var best_d: float = SNAP_RADIUS
	if _dragging == null:
		return best
	var dm = _dragging
	for gi in range(dm.grab_count()):
		if dm._grabs[gi]["used"]:
			continue
		var wa: Vector3 = dm.grab_world(gi)
		if not _branch_used:
			var d0: float = _snap_dist(wa, BRANCH_POS)
			if d0 < best_d:
				best_d = d0
				best = {"kind": "branch", "gi": gi}
		for m in monkeys:
			if m == dm:
				continue
			for hi in range(m.hang_count()):
				if m._hang_presets[hi]["used"]:
					continue
				var d1: float = _snap_dist(wa, m.hang_world(hi))
				if d1 < best_d:
					best_d = d1
					best = {"kind": "preset", "gi": gi, "m": m, "hi": hi}
			# 表面任意点：离抓点最近的网格顶点
			var hs: Dictionary = m.nearest_surface(wa, best_d)
			if not hs.is_empty():
				best_d = hs["dist"]
				best = {"kind": "surface", "gi": gi, "m": m, "hang": hs}
	return best


## 吸附判定用 3D 距离：猴子能任意角度旋转，抓点 / 挂点的 z 也各不相同
func _snap_dist(a: Vector3, b: Vector3) -> float:
	return a.distance_to(b)


func _drop() -> void:
	var m = _dragging
	var snap: Dictionary = _find_snap()
	_dragging = null
	_hide_dots()
	if snap.is_empty():
		m.position = _home[m]
		m.end_drag()
		_kick_drag_velocity(m, false)
		return
	if snap["kind"] == "branch":
		m.position += BRANCH_POS - m.grab_world(snap["gi"])
		_attach_branch(m, snap["gi"])
	elif snap["kind"] == "preset":
		var mb0 = snap["m"]
		m.position += mb0.hang_world(snap["hi"]) - m.grab_world(snap["gi"])
		_attach_joint(m, snap["gi"], mb0, {"kind": "preset", "hi": snap["hi"]})
	else:
		var mb = snap["m"]
		m.position += snap["hang"]["world"] - m.grab_world(snap["gi"])
		_attach_joint(m, snap["gi"], mb, {"kind": "surface", "sim": snap["hang"]["sim"], "off": snap["hang"]["off"]})
	m.end_drag()
	_kick_drag_velocity(m, true)


## 松手时把手上真实的拖动速度交给软体（甩出去的惯性）；不额外补任何力，
## 挂上后的摆动来自重力（monkey3d 里挂着的用形状匹配弹簧，不锁朝向 → 钟摆）。
func _kick_drag_velocity(m, _attached: bool) -> void:
	var v: Vector3 = _drag_vel
	if v.length() < 0.2:
		return
	var v_local: Vector3 = m.skeleton.global_transform.basis.orthonormalized().inverse() * v
	m.poke(v_local.limit_length(20.0))


func _attach_branch(m, gi: int) -> void:
	m._grabs[gi]["used"] = true
	m._attached = true
	m._branch_grab = gi
	m._branch_pin_world = BRANCH_POS
	m._apply_grab_pose()
	m._refresh_pins()
	_branch_links.append({"m": m, "gi": gi})
	_branch_used = true


func _attach_joint(ma, gi: int, mb, hang: Dictionary) -> void:
	ma._grabs[gi]["used"] = true
	if hang["kind"] == "preset":
		mb._hang_presets[hang["hi"]]["used"] = true
	_joints.append({"ma": ma, "gi": gi, "mb": mb, "hang": hang})
	ma._apply_grab_pose()
	_refresh_attached(ma)
	_refresh_attached(mb)


## 拖动前：把这个猴子身上的连接全部拆掉（对方的挂点也一起放开）
func _detach_monkey(m) -> void:
	var kept: Array = []
	var others: Array = []
	for j in _joints:
		if j["ma"] == m or j["mb"] == m:
			j["ma"]._grabs[j["gi"]]["used"] = false
			if j["hang"]["kind"] == "preset":
				j["mb"]._hang_presets[j["hang"]["hi"]]["used"] = false
			var other = j["mb"] if j["ma"] == m else j["ma"]
			if not others.has(other):
				others.append(other)
		else:
			kept.append(j)
	_joints = kept
	var kept_links: Array = []
	for l in _branch_links:
		if l["m"] == m:
			_branch_used = false
		else:
			kept_links.append(l)
	_branch_links = kept_links
	m.clear_attachments()
	for other in others:
		_refresh_attached(other)


## 这个猴子是否「被吊着」：挂了树枝，或它的抓点连在别的猴子身上（joint 的 ma 侧）
func _is_held(m) -> bool:
	for l in _branch_links:
		if l["m"] == m:
			return true
	for j in _joints:
		if j["ma"] == m:
			return true
	return false


## 这个猴子还有没有任何连接（被吊着，或者被别人当成挂点）
func _has_any_link(m) -> bool:
	for l in _branch_links:
		if l["m"] == m:
			return true
	for j in _joints:
		if j["ma"] == m or j["mb"] == m:
			return true
	return false


func _refresh_attached(m) -> void:
	if not _has_any_link(m):
		# 没任何连接了：回原位、软体复位成静止姿势
		m._attached = false
		m._branch_grab = -1
		for g in m._grabs:
			g["used"] = false
		m._apply_grab_pose()
		m.position = _home[m]
		m.reset_to_rest()
		m._refresh_pins()
		return
	# 只有「被吊着」的才放开钉子；只被当挂点的（mb 侧）保持钉住 → 别人挂在它身上
	m._attached = _is_held(m)
	m._refresh_pins()


func _clear_connections() -> void:
	for m in monkeys:
		m.clear_attachments()
		m.position = _home[m]
		m.reset_to_rest()
	_joints.clear()
	_branch_links.clear()
	_branch_used = false


# ---------------------------------------------------------------- 跨猴子焊接约束

func _physics_process(_delta: float) -> void:
	if _joints.is_empty():
		return
	for _it in range(JOINT_ITERATIONS):
		for j in _joints:
			_solve_joint(j)
	var touched: Array = []
	for j in _joints:
		if not touched.has(j["ma"]):
			touched.append(j["ma"])
		if not touched.has(j["mb"]):
			touched.append(j["mb"])
	for m in touched:
		m._apply_soft_pose()


## 抓点 ↔ 挂点拉到重合（抓点被钉在树枝上就只动挂点那边；否则两边各让一半）
func _solve_joint(j: Dictionary) -> void:
	var ma = j["ma"]
	var mb = j["mb"]
	var gi: int = j["gi"]
	var wa: Vector3 = ma.grab_world(gi)
	var hang: Dictionary = j["hang"]
	var wb: Vector3
	if hang["kind"] == "preset":
		wb = mb.hang_world(hang["hi"])
	else:
		wb = mb.surface_hang_world(hang)
	var err: Vector3 = wb - wa
	if err.length_squared() < 1e-12:
		return
	if ma._branch_grab == gi:
		_shift_hang(mb, hang, -err)
	elif not mb._attached:
		# 挂点那只没被吊着（它自己钉住、摆着当挂点）→ 它不动，抓点那边全让
		ma.shift_grab_world(gi, err)
	else:
		ma.shift_grab_world(gi, err * 0.5)
		_shift_hang(mb, hang, -err * 0.5)


func _shift_hang(mb, hang: Dictionary, delta_world: Vector3) -> void:
	if hang["kind"] == "preset":
		mb.shift_hang_world(hang["hi"], delta_world)
	else:
		mb.shift_surface_hang_world(hang, delta_world)
