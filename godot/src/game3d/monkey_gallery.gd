extends Node3D
## 3D 猴子画廊（throwaway 原型）：把 10 种形状的猴子摆出来看绒毛效果（I/L/T/X/W + 上凸/下凸/上凹/下凹/团）
## 右上角 FurPanel 实时调 sofluffy 参数（F2 收起/展开）。
## 连接 demo：抓点 / 挂点分开 ——
##   抓点 = 被拖猴子身上的 5 个固定抓取点（左右手掌 / 左右脚掌 / 尾巴尖），用上就把手/脚/尾巴卷起来；
##   挂点 = 别的猴子身上能被抓的地方：预设挂点（头顶/手/脚…）+ 表面任意一点（最近顶点），树枝也算一个固定挂点。
##   拖一只猴子 → 它的抓点靠近挂点就吸附。
##   反向也成立：别的已挂着猴子的空闲抓点，也能抓住被拖猴子的空闲挂点（双向吸附）。
##   松手时**够得着的抓点全部连上**（不互斥）：手、脚同时对准两个挂点 → 两个都抓住。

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
## 地面（Ground 节点）高度：猴子堆在这上面
const FLOOR_Y := -4.95
## 地面摩擦：接触时每 tick 衰减掉的切向速度比例（0=无摩擦一直滑，1=立刻停）
const FLOOR_FRICTION := 0.12
## 地上那一堆猴子块：与 SHAPES 一一对应，每项 = [位置, 绕 Z 的倾角(度)]。
## 位置 y 按各形状最低点算好，刚好落在 FLOOR_Y 上（上排的落在下排头顶），堆成一个小垛。
const PILE_SLOTS: Array = [
	[Vector3(1.95, -3.624, 0.0), 8.0],     # I
	[Vector3(0.75, -3.624, 0.05), -5.0],   # L
	[Vector3(-2.0, -4.974, -0.30), 0.0],   # T
	[Vector3(0.30, -5.106, -0.35), 0.0],   # X
	[Vector3(2.25, -5.106, -0.30), 0.0],   # W
	[Vector3(-0.55, -3.416, -0.05), 0.0],  # 上凸
	[Vector3(-1.85, -3.416, 0.0), 0.0],    # 下凸
	[Vector3(-0.85, -5.45, 0.25), 0.0],    # 上凹
	[Vector3(1.30, -5.45, 0.25), 0.0],     # 下凹
	[Vector3(-1.2, -2.5, 0.15), 0.0],      # 团
]

## 树枝上的固定挂点（世界坐标，直接落在场景 Trees/Tree05、Tree06 两棵 arbol_2 的树枝上）：
## 每项 = 树摆位 + 树缩放 × arbol_2 本地枝点（绕 Y 按 yaw 旋转）。
##   Tree05（位置 (-3.6, -4.95, -9.2)，yaw 170°，scale 2.0）
##     left  = 左枝本地 (-0.83, 2.66, -0.53)（朝湖心）
##     fwd   = 前枝本地 (-0.135, 3.64, 0.72)
##     right = 右枝本地 (0.36, 4.10, -0.35)
##   Tree06（位置 (3.6, -4.95, -9.2)，yaw 170°，scale 1.9）同样三个本地枝点
## 三根树枝都在 tscn 里绕树干 Y 轴转过了（Circle_002/3/4 的 transform 覆盖）：
## 枝点全部落在 z = -9.2 这个平面上 = 正视相机（DRAG_FRONT_TARGET 所在）看的那一层，
## 正视下拖猴子横向对枝点，不用再前后凑深度。
const BRANCH_POINTS: Array = [
	Vector3(-1.632, 0.370, -9.182),   # Tree05 左枝（朝湖心）
	Vector3(-2.135, 2.330, -9.182),   # Tree05 前枝
	Vector3(-4.601, 3.250, -9.219),   # Tree05 右枝
	Vector3(1.731, 0.104, -9.217),    # Tree06 左枝
	Vector3(2.208, 1.966, -9.219),    # Tree06 前枝
	Vector3(4.551, 2.840, -9.180),    # Tree06 右枝（朝湖心）
]
## 松手吸附半径（世界单位；猴子约 2 单位高）
const SNAP_RADIUS := 0.5
## 相机环绕观测：按住右键（或中键）拖动 → 绕焦点转；滚轮 → 拉近/推远；R → 复位。
const ORBIT_SENSITIVITY := 0.006
## 俯仰限制（弧度，约 ±72°）
const ORBIT_PITCH_LIMIT := 1.25
const ORBIT_MIN_DIST := 3.0
const ORBIT_MAX_DIST := 45.0
## 默认视角：45° 俯视湖边（相机在焦点斜上方）
const CAMERA_HOME_TARGET := Vector3(0.0, -2.0, -6.0)
const CAMERA_HOME_DIST := 30.0
const CAMERA_HOME_PITCH := 0.7853982  # 45°（正 = 相机在焦点上方往下看）
## 拖动相机：拖到树枝区时平滑切正视（俯仰 45°→~3°，焦点移到枝点那一层），
## 正对着树枝瞄准；拖回湖边 / 松手 → 平滑回到进入前的视角。
const DRAG_FRONT_PITCH := 0.05
const DRAG_FRONT_TARGET := Vector3(0.0, 1.5, -9.2)
const DRAG_FRONT_DIST := 28.0
## 正视混合（连续映射）：抓点离最近树枝挂点的 3D 距离
##   ≥ FAR  → 完全俯视（t = 0）
##   ≤ NEAR → 完全正视（t = 1）
##   中间按距离连续过渡（smoothstep）——不再「到点才一下切过去」，越靠近越正视
const FRONT_BLEND_FAR := 6.0
const FRONT_BLEND_NEAR := 3.0
## 正视下「屏幕下方区域」的起点（占视口高度的比例）：湖面 / 猴子堆所在的下方。
## 拖拽自动切的正视挂完保持不切回；玩家点这块区域（点空处或点堆里的猴子）才切回原视角。
const FRONT_BACK_TAP_Y := 0.60
## 相机平滑过渡速度（指数逼近，越大越快）
const CAM_BLEND_RATE := 2.0

## 抓点「挨在一起」的判定半径（世界单位）：同一只猴子的两个抓点（手 / 脚 / 尾巴）离得比这近就算一簇。
## 一簇里只要有一个抓点抓住目标，同簇的其它空闲抓点也一起抓上同一个目标；
## 分开的抓点则各自单独抓（抓不同的挂点 / 只抓一个）。
const GRAB_CLUSTER_RADIUS := 0.5
## 鼠标拾取半径：射线离骨骼质点多近算点到（世界单位）
const PICK_RADIUS := 0.45
## 连接约束每帧迭代次数
const JOINT_ITERATIONS := 4
## 跨猴子碰撞每帧迭代次数
const COLLIDE_ITERATIONS := 3
## 碰撞允许的穿透余量（世界单位）：小于它就算「已经分开」，避免在 0 附近来回抖、白跑迭代
## （0.004 时形状弹簧每 tick 把堆叠的猴子又拉进对方一点 → 每次都要跑满 3 轮；0.012 世界单位≈1% 猴高，
##  肉眼看不出来，但落稳后一轮就 break，省掉大半开销）
const COLLIDE_SLOP := 0.012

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
var _dragging = null
## 当前选中的猴子（最后一次点到的；没在拖时 Q/E/A/D/W/S 转它）
var _selected = null
## 每次按键旋转的角度（度）
const ROTATE_STEP := 15.0
var _drag_offset := Vector3.ZERO
var _dots_frame := 0
## 拖动平面：过这个点、法线 = 相机视线方向（相机转过后拖动依然顺手）
var _drag_plane_point := Vector3.ZERO
## 相机环绕：焦点、偏航、俯仰、距离
var _cam_target := CAMERA_HOME_TARGET
var _cam_yaw := 0.0
var _cam_pitch := 0.0
var _cam_dist := CAMERA_HOME_DIST
var _orbiting := false
## 拖动时自动切正视（见 _update_drag_camera）
var _front_cam_on := false
## 正视混合系数（0 = 完全俯视，1 = 完全正视）：由抓点离树枝挂点的距离连续映射而来
var _front_blend := 0.0
## 手动切的正视（「视角」按钮 / V 键）：不随拖拽自动进出，直到再按一次或手动转相机
var _front_cam_manual := false
## 切正视前玩家自己的相机状态（退出时平滑回去）：{target, yaw, pitch, dist}
var _cam_saved: Dictionary = {}
## 相机平滑目标（非空 = 正在过渡）；key 同上
var _cam_goal: Dictionary = {}
## 最近一次拖动的鼠标位置（相机过渡时用它重锚拖动平面，让抓点世界位置保持不动）
var _drag_mouse := Vector2.ZERO
## 抓取瞬间「抓点屏幕位置 - 鼠标位置」（像素）：相机过渡时保持这个偏移，抓点一直跟着鼠标
var _drag_screen_gap := Vector2.ZERO
## 抓取时的「深度」（抓点沿相机视线离相机多远）：拖动平面一直放在这个深度上，相机怎么转都不变
var _drag_depth := 0.0
## 猴子 → 原位（松手没吸附就回原位）
var _home: Dictionary = {}
## 拖动时显示的空闲挂点小球 / 被拖猴子的空闲抓点小球 / 吸附目标高亮
var _anchor_dots: Array = []
var _grab_dots: Array = []
## 吸附目标高亮（每帧所有够得着的候选各一个；池子大小 = 最多同时画几个）
var _snap_markers: Array = []
## 骨骼调试显示（F3 开关）：黄线 = 软体骨段，绿点 = 自由质点，红点 = 被钉住（挂点/树枝）
var _bone_debug := false
var _bone_debug_mesh: MeshInstance3D
var _bone_debug_im: ImmediateMesh
## 跨猴子碰撞开关（测试用；关掉 = 旧行为）
var 碰撞启用 := true
## 性能：本场景把物理 tick 降到 60（项目默认 120）。软体步长本来就是 1/60，
## 关节 / 碰撞 / 接触抓取每个 tick 都跑一遍 → 120Hz 是白白两倍开销。
var _old_ticks := 0
var _contact_tick := 0


func _exit_tree() -> void:
	if _old_ticks > 0:
		Engine.physics_ticks_per_second = _old_ticks


func _ready() -> void:
	# 静默测试：MONKEY_SILENT=1 启动时窗口不抢焦点（自动化测试 / 截图用，正常玩不受影响）
	if OS.get_environment("MONKEY_SILENT") == "1":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	_old_ticks = Engine.physics_ticks_per_second
	Engine.physics_ticks_per_second = 60
	# 数值越大越晚：要在所有猴子的 _physics_process 之后解连接约束
	process_physics_priority = 10
	$DirectionalLight3D.rotation_degrees = Vector3(-50.0, 35.0, 0.0)
	_make_branch()
	_make_markers()
	_make_bone_debug()
	for i in range(SHAPES.size()):
		var m = MonkeyBody3D.new()
		m.shape_id = SHAPES[i][0]
		m.tint = SHAPES[i][1].lerp(Color(1, 1, 1), TINT_WHITEN)
		m.position = PILE_SLOTS[i][0]
		m.rotation_degrees = Vector3(0.0, 0.0, PILE_SLOTS[i][1])
		add_child(m)
		monkeys.append(m)
		_home[m] = PILE_SLOTS[i][0]
	_sync_camera_from_scene()
	$UI/FurPanel.refresh()
	$UI/CamButton.pressed.connect(_on_cam_button)
	_update_cam_button()


# ---------------------------------------------------------------- 相机环绕观测

## 从场景里的 Camera3D 当前摆位反推环绕参数（保持 tscn 里的相机位置为准）
func _sync_camera_from_scene() -> void:
	var cam: Camera3D = $Camera3D
	var off: Vector3 = cam.position - _cam_target
	_cam_dist = maxf(off.length(), 0.001)
	_cam_yaw = atan2(off.x, off.z)
	_cam_pitch = asin(clampf(off.y / _cam_dist, -1.0, 1.0))


## 按环绕参数摆相机：始终看向焦点
func _update_camera() -> void:
	var cam: Camera3D = $Camera3D
	var cp: float = cos(_cam_pitch)
	var dir := Vector3(sin(_cam_yaw) * cp, sin(_cam_pitch), cos(_cam_yaw) * cp)
	cam.position = _cam_target + dir * _cam_dist
	cam.look_at(_cam_target, Vector3.UP)


## 复位相机（R）
func _reset_camera() -> void:
	_cancel_cam_anim()
	_cam_target = CAMERA_HOME_TARGET
	_cam_yaw = 0.0
	_cam_pitch = CAMERA_HOME_PITCH
	_cam_dist = CAMERA_HOME_DIST
	_update_camera()


## 玩家自己动相机（右键环绕 / 滚轮 / R）→ 取消自动过渡，相机归玩家管
func _cancel_cam_anim() -> void:
	_cam_goal = {}
	_front_cam_on = false
	_front_cam_manual = false
	_front_blend = 0.0
	_cam_saved = {}


## 拖动相机：按「抓点离最近树枝挂点的距离」连续映射正视混合系数 t（越近越正视），
## 相机位姿 = 进入前视角 ↔ 正视 按 t 插值；t 回到 0 就平滑回进入前的视角。
func _update_drag_camera() -> void:
	if _dragging == null:
		return
	if _front_cam_manual:
		return  # 玩家手动切的正视：拖拽不自动切走
	var pin: Vector3 = _dragging.drag_pin_world
	var near := 1e9
	for bp in BRANCH_POINTS:
		near = minf(near, pin.distance_to(bp))
	var t := clampf((FRONT_BLEND_FAR - near) / (FRONT_BLEND_FAR - FRONT_BLEND_NEAR), 0.0, 1.0)
	t = t * t * (3.0 - 2.0 * t)  # smoothstep：两端慢、中间快，过渡不生硬
	if t <= 0.0:
		if _front_cam_on:
			_leave_front_cam()
		return
	if not _front_cam_on:
		_front_cam_on = true
		if not _cam_goal.is_empty():
			# 还在「回 45°」的过渡中又靠回树枝了：进入前视角 = 那次过渡的目标，别把半路状态记下来
			_cam_saved = _cam_goal.duplicate()
		else:
			_cam_saved = {"target": _cam_target, "yaw": _cam_yaw, "pitch": _cam_pitch, "dist": _cam_dist}
	_front_blend = t
	_cam_goal = {
		"target": (_cam_saved["target"] as Vector3).lerp(DRAG_FRONT_TARGET, t),
		"yaw": lerpf(_cam_saved["yaw"], 0.0, t),
		"pitch": lerpf(_cam_saved["pitch"], DRAG_FRONT_PITCH, t),
		"dist": lerpf(_cam_saved["dist"], DRAG_FRONT_DIST, t),
	}


## 退出正视：平滑回到切正视前玩家自己的相机状态
func _leave_front_cam() -> void:
	if not _front_cam_on or _front_cam_manual:
		return
	_front_cam_on = false
	_front_blend = 0.0
	_cam_goal = _cam_saved.duplicate()
	_cam_saved = {}


## 「视角」按钮 / V 键：手动在 45° 俯视 ↔ 正视之间平滑切换（不依赖拖到树枝附近才自动切）。
func _on_cam_button() -> void:
	if _dragging != null:
		_drop()
	if _front_cam_on:
		# 回 45°：有保存的进入前视角就回去，没有就回默认视角
		_front_cam_on = false
		_front_cam_manual = false
		_front_blend = 0.0
		if _cam_saved.is_empty():
			_cam_goal = {"target": CAMERA_HOME_TARGET, "yaw": 0.0, "pitch": CAMERA_HOME_PITCH, "dist": CAMERA_HOME_DIST}
		else:
			_cam_goal = _cam_saved.duplicate()
		_cam_saved = {}
	else:
		_front_cam_on = true
		_front_cam_manual = true
		_front_blend = 1.0
		_cam_saved = {"target": _cam_target, "yaw": _cam_yaw, "pitch": _cam_pitch, "dist": _cam_dist}
		_cam_goal = {"target": DRAG_FRONT_TARGET, "yaw": 0.0, "pitch": DRAG_FRONT_PITCH, "dist": DRAG_FRONT_DIST}
	_update_cam_button()


func _update_cam_button() -> void:
	var btn: Button = $UI/CamButton
	var want := "视角：正视（点击回 45°）" if _front_cam_on else "视角：45° 俯视（点击切正视）"
	if btn.text != want:
		btn.text = want


## 相机平滑过渡到 _cam_goal；过渡中若正在拖猴子 → 重锚拖动平面，让抓点世界位置保持不动
## （相机一转，视线方向就变了 → 平面法线变了，不重锚的话抓点会被弹走）。
func _blend_camera(delta: float) -> void:
	if _cam_goal.is_empty():
		return
	var k: float = 1.0 - exp(-CAM_BLEND_RATE * delta)
	_cam_target = _cam_target.lerp(_cam_goal["target"], k)
	_cam_yaw = lerpf(_cam_yaw, _cam_goal["yaw"], k)
	_cam_pitch = lerpf(_cam_pitch, _cam_goal["pitch"], k)
	_cam_dist = lerpf(_cam_dist, _cam_goal["dist"], k)
	var done: bool = _cam_target.distance_to(_cam_goal["target"]) < 0.02 and absf(_cam_yaw - _cam_goal["yaw"]) < 0.002 and absf(_cam_pitch - _cam_goal["pitch"]) < 0.002 and absf(_cam_dist - _cam_goal["dist"]) < 0.02
	if done:
		_cam_target = _cam_goal["target"]
		_cam_yaw = _cam_goal["yaw"]
		_cam_pitch = _cam_goal["pitch"]
		_cam_dist = _cam_goal["dist"]
		_cam_goal = {}
	_update_camera()
	if _dragging != null:
		_reanchor_drag_plane()


## 相机在动时：把抓点重新放回鼠标正下方（保留抓取时鼠标与抓点的屏幕偏移），深度固定为抓取时的深度。
## 相机一转，抓点跟着鼠标走，不会跟鼠标分离；也不会因为相机位置变了而「变深/变浅」。
func _reanchor_drag_plane() -> void:
	if _dragging == null:
		return
	var cam: Camera3D = $Camera3D
	var dir: Vector3 = -cam.global_transform.basis.z
	_drag_plane_point = cam.global_position + dir * _drag_depth
	# 鼠标射线（带抓取时的屏幕偏移）与固定深度平面的交点 → 屏幕位置 = 鼠标 + 偏移
	var p: Vector3 = _mouse_on_view_plane(_drag_mouse + _drag_screen_gap, _drag_plane_point)
	var pin_k: int = _dragging.drag_pin_sim
	if pin_k >= 0 and pin_k < _dragging._sim_radius.size():
		var sc: float = _dragging.skeleton.global_transform.basis.get_scale().x
		p.y = maxf(p.y, FLOOR_Y + _dragging._sim_radius[pin_k] * sc)
	_dragging.drag_pin_world = p
	# 重算世界偏移，使 _drag_to(同一个鼠标位置) 仍得到 p
	_drag_offset = p - _mouse_on_view_plane(_drag_mouse, _drag_plane_point)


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
	# 树枝挂点小球（树枝本身是场景 Trees/ 里的 arbol_2 模型，不再用横杆）
	# through=true：巨树的叶球会把枝点包在里面，不穿透深度测试就看不见黄球
	for p in BRANCH_POINTS:
		var ball := _make_sphere(0.13, Color("#ffcf5a"), 1.2, true)
		ball.position = p
		add_child(ball)


func _make_markers() -> void:
	for i in range(64):
		var dot := _make_sphere(0.085, Color("#ffe08a"), 1.0, true)
		dot.visible = false
		add_child(dot)
		_anchor_dots.append(dot)
	for i in range(64):
		var dot2 := _make_sphere(0.09, Color("#8ad8ff"), 1.2, true)
		dot2.visible = false
		add_child(dot2)
		_grab_dots.append(dot2)
	for i in range(12):
		var mk := _make_sphere(0.16, Color("#7dff9a"), 1.6, true)
		mk.visible = false
		add_child(mk)
		_snap_markers.append(mk)


## 骨骼调试用的 ImmediateMesh：每帧重画（F3 开关）。画在绒毛之上（no_depth_test），
## 黄线 = 软体质点之间的骨段，绿十字 = 自由质点，红十字 = 被钉住的质点（挂点/树枝 pin）。
func _make_bone_debug() -> void:
	_bone_debug_im = ImmediateMesh.new()
	_bone_debug_mesh = MeshInstance3D.new()
	_bone_debug_mesh.mesh = _bone_debug_im
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.no_depth_test = true
	mat.render_priority = 2
	_bone_debug_mesh.material_override = mat
	_bone_debug_mesh.visible = false
	add_child(_bone_debug_mesh)


func _update_bone_debug() -> void:
	var im := _bone_debug_im
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	for m in monkeys:
		var xf: Transform3D = m.skeleton.global_transform
		im.surface_set_color(Color("#ffd24a"))
		for e in range(m._sim_edge_a.size()):
			im.surface_add_vertex(xf * m._sim_pos[m._sim_edge_a[e]])
			im.surface_add_vertex(xf * m._sim_pos[m._sim_edge_b[e]])
		for k in range(m._sim_pos.size()):
			var p: Vector3 = xf * m._sim_pos[k]
			im.surface_set_color(Color("#ff5a5a") if m._sim_pinned[k] != 0 else Color("#7dffb0"))
			var r := 0.07
			im.surface_add_vertex(p - Vector3(r, 0.0, 0.0))
			im.surface_add_vertex(p + Vector3(r, 0.0, 0.0))
			im.surface_add_vertex(p - Vector3(0.0, r, 0.0))
			im.surface_add_vertex(p + Vector3(0.0, r, 0.0))
			im.surface_add_vertex(p - Vector3(0.0, 0.0, r))
			im.surface_add_vertex(p + Vector3(0.0, 0.0, r))
	im.surface_end()


# ---------------------------------------------------------------- 输入

## 鼠标点在「屏幕下方区域」吗？（正视下湖面 / 猴子堆所在的下面那块，占视口高度 FRONT_BACK_TAP_Y 以下）
func _in_front_back_area(pos: Vector2) -> bool:
	return pos.y >= get_viewport().get_visible_rect().size.y * FRONT_BACK_TAP_Y

## UI 控件（按钮 / 面板）会吃掉鼠标松开事件 → _unhandled_input 收不到，拖动会卡住；
## 在 _input 里兜底：拖动中左键一松就地放手。
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and _dragging != null:
		_drop()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				# 拖拽自动切的正视挂完会保持；点屏幕下方区域（湖面 / 猴子堆那块）才切回原视角
				if _front_cam_on and not _front_cam_manual and _in_front_back_area(event.position):
					_leave_front_cam()
				_pick(event.position)
			elif _dragging != null:
				_drop()
			return
		if event.button_index == MOUSE_BUTTON_RIGHT or event.button_index == MOUSE_BUTTON_MIDDLE:
			_orbiting = event.pressed
			return
		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cancel_cam_anim()
			_cam_dist = clampf(_cam_dist * 0.9, ORBIT_MIN_DIST, ORBIT_MAX_DIST)
			_update_camera()
			return
		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cancel_cam_anim()
			_cam_dist = clampf(_cam_dist * 1.1, ORBIT_MIN_DIST, ORBIT_MAX_DIST)
			_update_camera()
			return
	if event is InputEventMouseMotion:
		if _orbiting:
			# 按住右键（或中键）拖 → 绕着焦点转
			_cancel_cam_anim()
			_cam_yaw -= event.relative.x * ORBIT_SENSITIVITY
			_cam_pitch = clampf(_cam_pitch + event.relative.y * ORBIT_SENSITIVITY, -ORBIT_PITCH_LIMIT, ORBIT_PITCH_LIMIT)
			_update_camera()
			return
		if _dragging != null:
			_drag_to(event.position)
			return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F2:
		$UI/FurPanel.visible = not $UI/FurPanel.visible
	elif event.keycode == KEY_F3:
		_bone_debug = not _bone_debug
		_bone_debug_mesh.visible = _bone_debug
		if _bone_debug:
			_update_bone_debug()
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
	elif event.keycode == KEY_R:
		_reset_camera()
	elif event.keycode == KEY_V:
		_on_cam_button()


## 旋转选中的猴子（正在拖就转被拖的那只）：绕身体中心转，画面位置不动。
func _rotate_selected(axis: Vector3, deg: float) -> void:
	var m = _dragging if _dragging != null else _selected
	if m == null:
		return
	if _dragging == null and _has_any_link(m):
		return  # 挂上去的猴子锁定（连约束也会把它拽回去）—— 只能 G 重置后再摆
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


## 鼠标射线与「过 point、法线 = 相机视线方向」的平面的交点（相机转到哪边拖动都在屏幕平面上走）
func _mouse_on_view_plane(mouse_pos: Vector2, point: Vector3) -> Vector3:
	var cam: Camera3D = $Camera3D
	var o: Vector3 = cam.project_ray_origin(mouse_pos)
	var d: Vector3 = cam.project_ray_normal(mouse_pos)
	var n: Vector3 = -cam.global_transform.basis.z
	var denom: float = d.dot(n)
	if absf(denom) < 1e-5:
		return o
	return o + d * ((point - o).dot(n) / denom)


## 鼠标射线最近（离骨骼质点最近）的猴子 → 开始拖。
## 已经挂上去的猴子（挂在树枝上 / 连着别的猴子）锁定：玩家不能再抓住它拽下来 —— 挂上去了就是挂上去了。
## 只有完全自由的猴子能拖；要重新摆只能 G 重置。
func _pick(mouse_pos: Vector2) -> void:
	var cam: Camera3D = $Camera3D
	var o: Vector3 = cam.project_ray_origin(mouse_pos)
	var d: Vector3 = cam.project_ray_normal(mouse_pos)
	var best = null
	var best_k := -1
	var best_d: float = PICK_RADIUS
	for m in monkeys:
		if _has_any_link(m):
			continue
		var xf: Transform3D = m.skeleton.global_transform
		for k in range(m._sim_pos.size()):
			var wp: Vector3 = xf * m._sim_pos[k]
			var t: float = maxf((wp - o).dot(d), 0.0)
			var dist: float = wp.distance_to(o + d * t)
			if dist < best_d:
				best_d = dist
				best = m
				best_k = k
	if best == null:
		return
	_selected = best
	_dragging = best
	best.activated = true
	_detach_monkey(best)
	# 鼠标像一只手：抓住离鼠标最近的那颗质点，把它钉到鼠标位置。
	# 不复位软体、不给固定姿势 —— 身体保持现在躺着的姿势被提起来，其余质点照常受重力 → 悬垂、摆荡
	best.drag_pin_sim = best_k
	best._sim_pinned[best_k] = 1
	var gw: Vector3 = best.skeleton.global_transform * best._sim_pos[best_k]
	best.drag_pin_world = gw
	best.begin_drag()
	_drag_plane_point = gw
	_drag_offset = gw - _mouse_on_view_plane(mouse_pos, _drag_plane_point)
	_drag_mouse = mouse_pos
	_drag_screen_gap = cam.unproject_position(gw) - mouse_pos
	_drag_depth = (gw - cam.global_position).dot(-cam.global_transform.basis.z)
	_update_dots()


func _drag_to(mouse_pos: Vector2) -> void:
	if _dragging == null:
		return
	_drag_mouse = mouse_pos
	# 鼠标这只「手」的位置 → 被抓质点要去的世界位置（monkey3d 每 tick 把该质点钉到这里）
	var p: Vector3 = _mouse_on_view_plane(mouse_pos, _drag_plane_point) + _drag_offset
	# 手不能把抓点按到地板下面（不然被钉住的质点会穿进地面）
	var pin_k: int = _dragging.drag_pin_sim
	if pin_k >= 0 and pin_k < _dragging._sim_radius.size():
		var sc: float = _dragging.skeleton.global_transform.basis.get_scale().x
		p.y = maxf(p.y, FLOOR_Y + _dragging._sim_radius[pin_k] * sc)
	_dragging.drag_pin_world = p
	_update_dots()


## 悬垂的身体在晃 → 圆点位置跟着每帧重算（每 2 帧一次，够跟手也不至于每帧扫全部表面顶点）
func _process(delta: float) -> void:
	if _bone_debug:
		_update_bone_debug()
	if _dragging != null:
		_update_drag_camera()
	_blend_camera(delta)
	_update_cam_button()
	if _dragging == null:
		return
	_dots_frame += 1
	if _dots_frame % 2 == 0:
		_update_dots()


## 拖动时显示可用连接点（蓝 = 空闲抓点，黄 = 空闲预设挂点）+ 每个够得着的吸附目标高亮（绿点）。
## 正向：被拖猴子的抓点 → 别的猴子挂点 / 树枝；反向：别的已挂着猴子的抓点 → 被拖猴子的挂点。
func _update_dots() -> void:
	var cands: Array = _find_snaps()
	for j in range(_snap_markers.size()):
		if j < cands.size():
			_snap_markers[j].position = _snap_target_pos(cands[j])
			_snap_markers[j].visible = true
		else:
			_snap_markers[j].visible = false
	# 空闲抓点（蓝）：被拖猴子的 + 别的已挂着猴子的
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
		for m in monkeys:
			if m == _dragging or not _is_held(m):
				continue
			for k in range(m.grab_count()):
				if m._grabs[k]["used"]:
					continue
				if gi >= _grab_dots.size():
					break
				_grab_dots[gi].position = m.grab_world(k)
				_grab_dots[gi].visible = true
				gi += 1
	for j in range(gi, _grab_dots.size()):
		_grab_dots[j].visible = false
	# 空闲预设挂点（黄）：别的猴子的 + 被拖猴子的；再加树枝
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
	if _dragging != null:
		for hi in range(_dragging.hang_count()):
			if _dragging._hang_presets[hi]["used"]:
				continue
			if i >= _anchor_dots.size():
				break
			_anchor_dots[i].position = _dragging.hang_world(hi)
			_anchor_dots[i].visible = true
			i += 1
	for bi in range(BRANCH_POINTS.size()):
		if _branch_taken(bi):
			continue
		if i >= _anchor_dots.size():
			break
		_anchor_dots[i].position = BRANCH_POINTS[bi]
		_anchor_dots[i].visible = true
		i += 1
	for j in range(i, _anchor_dots.size()):
		_anchor_dots[j].visible = false


func _hide_dots() -> void:
	for dot in _anchor_dots:
		dot.visible = false
	for dot in _grab_dots:
		dot.visible = false
	for mk in _snap_markers:
		mk.visible = false


# ---------------------------------------------------------------- 吸附 & 连接

## 所有够得着的可连接点（距离 < SNAP_RADIUS，按距离从近到远，双向）：
##   正向：被拖猴子的空闲抓点 × （树枝 + 其他猴子的空闲预设挂点 + 其他猴子的表面任意点）；
##   反向：其他已挂着猴子的空闲抓点 × （被拖猴子的空闲预设挂点 + 被拖猴子的表面任意点）。
## 这里不互斥——松手时列表里的候选全部连上（同一抓点 / 挂点 / 树枝点还是只能被占一次，见 _drop）。
func _find_snaps() -> Array:
	var out: Array = []
	if _dragging == null:
		return out
	var dm = _dragging
	for gi in range(dm.grab_count()):
		if dm._grabs[gi]["used"]:
			continue
		var wa: Vector3 = dm.grab_world(gi)
		for bi in range(BRANCH_POINTS.size()):
			if _branch_taken(bi):
				continue
			var d0: float = _aim_dist(wa, BRANCH_POINTS[bi])
			if d0 < SNAP_RADIUS:
				out.append({"kind": "branch", "gi": gi, "bi": bi, "dist": d0})
		for m in monkeys:
			if m == dm:
				continue
			for hi in range(m.hang_count()):
				if m._hang_presets[hi]["used"]:
					continue
				var d1: float = _aim_dist(wa, m.hang_world(hi))
				if d1 < SNAP_RADIUS:
					out.append({"kind": "preset", "gi": gi, "m": m, "hi": hi, "dist": d1})
			# 表面任意点：离抓点最近的网格顶点
			var hs: Dictionary = _nearest_surface_snap(m, wa)
			if not hs.is_empty():
				out.append({"kind": "surface", "gi": gi, "m": m, "hang": hs, "dist": hs["dist"]})
	# 反向：别人的空闲抓点抓被拖猴子的挂点（只有已经挂着的猴子才伸得出手）
	for m in monkeys:
		if m == dm or not _is_held(m):
			continue
		for gi in range(m.grab_count()):
			if m._grabs[gi]["used"]:
				continue
			var wg: Vector3 = m.grab_world(gi)
			for hi in range(dm.hang_count()):
				if dm._hang_presets[hi]["used"]:
					continue
				var d2: float = _aim_dist(wg, dm.hang_world(hi))
				if d2 < SNAP_RADIUS:
					out.append({"kind": "grab_preset", "m": m, "gi": gi, "hi": hi, "dist": d2})
			var hs2: Dictionary = _nearest_surface_snap(dm, wg)
			if not hs2.is_empty():
				out.append({"kind": "grab_surface", "m": m, "gi": gi, "hang": hs2, "dist": hs2["dist"]})
	out.sort_custom(func(a, b): return a["dist"] < b["dist"])
	return out


## 候选的吸附目标点（绿点画哪）：树枝挂点 / 对方挂点 / 反向时对方的抓点
func _snap_target_pos(c: Dictionary) -> Vector3:
	if c["kind"] == "branch":
		return BRANCH_POINTS[c["bi"]]
	if c["kind"] == "preset":
		return c["m"].hang_world(c["hi"])
	if c["kind"] == "grab_preset" or c["kind"] == "grab_surface":
		return c["m"].grab_world(c["gi"])
	return c["hang"]["world"]


## 吸附判定用 3D 距离：猴子能任意角度旋转，抓点 / 挂点的 z 也各不相同
func _snap_dist(a: Vector3, b: Vector3) -> float:
	return a.distance_to(b)


## 拖动吸附判定：只算沿相机视线方向的「垂直距离」= 屏幕上离多近（忽略深度）。
## 拖动平面把深度锁死了（45° 时深度和高度绑在一起），3D 距离会把屏幕上明明对上的点判成够不着；
## 松手时 _drop 会把整只猴挪到目标深度 → 深度差由程序对齐。
func _aim_dist(a: Vector3, b: Vector3) -> float:
	var n: Vector3 = -$Camera3D.global_transform.basis.z
	var d: Vector3 = a - b
	return (d - n * d.dot(n)).length()


## 吸附用的最近表面点：正视图下只按屏幕平面距离找（忽略深度），其它视角仍按 3D 距离。
func _nearest_surface_snap(m, point_world: Vector3) -> Dictionary:
	if _front_blend > 0.5:
		return m.nearest_surface_planar(point_world, SNAP_RADIUS, -$Camera3D.global_transform.basis.z)
	return m.nearest_surface(point_world, SNAP_RADIUS)


func _drop() -> void:
	var m = _dragging
	var cands: Array = _find_snaps()
	_dragging = null
	_hide_dots()
	if cands.is_empty():
		# 没吸附到任何挂点：就地松手，软体自然落下（布娃娃），不再传送回空中原位
		# 拖动期间软体一直在跑（挂在鼠标那颗质点上）→ 松手时自带摆动 / 甩出的速度，不用再补力
		_leave_front_cam()  # 没挂上 → 回原视角
		m.end_drag()
		return
	# 挂上了 → 保持正视（不随松手切回），让玩家看清挂上的效果；
	# 玩家点屏幕下方区域（湖面 / 猴子堆）才切回原视角，见 _unhandled_input
	# 先用最近那一对把整只挪到位（其它候选跟着一起被带过去）
	var first: Dictionary = cands[0]
	var fk: String = first["kind"]
	if fk == "branch" or fk == "preset" or fk == "surface":
		m.position += _snap_target_pos(first) - m.grab_world(first["gi"])
	elif fk == "grab_preset":
		# 反向：别的猴子的空闲抓点抓住被拖猴子的预设挂点
		m.position += first["m"].grab_world(first["gi"]) - m.hang_world(first["hi"])
	else:
		# 反向：别的猴子的空闲抓点抓住被拖猴子的表面任意点
		m.position += first["m"].grab_world(first["gi"]) - m.surface_hang_world(first["hang"])
	# 够得着的抓点全部连上（不互斥）：手、脚同时对准两个挂点 → 两个都抓住。
	# 候选按距离从近到远；同一抓点 / 同一挂点 / 同一树枝点已被先到的占了就跳过。
	for c in cands:
		match c["kind"]:
			"branch":
				if m._grabs[c["gi"]]["used"] or _branch_taken_by_other(c["bi"], m):
					continue
				_attach_branch(m, c["gi"], c["bi"])
			"preset":
				var mb0 = c["m"]
				if m._grabs[c["gi"]]["used"] or _preset_taken_by_other(mb0, c["hi"], m):
					continue
				_attach_joint(m, c["gi"], mb0, {"kind": "preset", "hi": c["hi"]})
			"grab_preset":
				var mg0 = c["m"]
				if mg0._grabs[c["gi"]]["used"] or _preset_taken_by_other(m, c["hi"], mg0):
					continue
				_attach_joint(mg0, c["gi"], m, {"kind": "preset", "hi": c["hi"]}, true)
			"grab_surface":
				var mg1 = c["m"]
				if mg1._grabs[c["gi"]]["used"]:
					continue
				_attach_joint(mg1, c["gi"], m, {"kind": "surface", "sim": c["hang"]["sim"], "off": c["hang"]["off"]}, true)
			_:
				if m._grabs[c["gi"]]["used"]:
					continue
				_attach_joint(m, c["gi"], c["m"], {"kind": "surface", "sim": c["hang"]["sim"], "off": c["hang"]["off"]})
	m.end_drag()


## 这个树枝挂点（下标 bi）是否已经被占用
func _branch_taken(bi: int) -> bool:
	for l in _branch_links:
		if l["bi"] == bi:
			return true
	return false


## 这个树枝挂点是否被「别的猴子」占了。同一只猴子的多个抓点可以一起抓同一个挂点
## （手和脚凑在一个点上时两只手都抓上；挂点对别人才是独占的）。
func _branch_taken_by_other(bi: int, m) -> bool:
	for l in _branch_links:
		if l["bi"] == bi and l["m"] != m:
			return true
	return false


## 这只猴子的预设挂点 hi 是否被「别的猴子」的抓点占了（同一只猴子的多个抓点可共用）。
func _preset_taken_by_other(mb, hi: int, ma) -> bool:
	for j in _joints:
		if j["mb"] == mb and j["ma"] != ma and j["hang"]["kind"] == "preset" and j["hang"]["hi"] == hi:
			return true
	return false


func _attach_branch(m, gi: int, bi: int) -> void:
	m._grabs[gi]["used"] = true
	m._attached = true
	m._branch_pins.append({"gi": gi, "world": BRANCH_POINTS[bi]})
	m._apply_grab_pose()
	m._refresh_pins()
	_branch_links.append({"m": m, "gi": gi, "bi": bi})
	for gj in _clustered_free_grabs(m, gi, BRANCH_POINTS[bi]):
		_attach_branch(m, gj, bi)


## rev = false：ma 的抓点抓住 mb 的挂点（ma 被吊着）；
## rev = true：ma 的空闲抓点抓住 mb（被拖那只）的挂点 → 被吊着的是 mb。
func _attach_joint(ma, gi: int, mb, hang: Dictionary, rev := false) -> void:
	if _pair_has_other_hang(ma, mb, hang):
		return
	if ma._grabs[gi]["used"]:
		return
	ma._grabs[gi]["used"] = true
	if hang["kind"] == "preset":
		mb._hang_presets[hang["hi"]]["used"] = true
	_joints.append({"ma": ma, "gi": gi, "mb": mb, "hang": hang, "rev": rev})
	ma._apply_grab_pose()
	_refresh_attached(ma)
	_refresh_attached(mb)
	var target_world: Vector3 = mb.hang_world(hang["hi"]) if hang["kind"] == "preset" else mb.surface_hang_world(hang)
	for gj in _clustered_free_grabs(ma, gi, target_world):
		_attach_joint(ma, gj, mb, hang, rev)


## 同一对猴子之间只允许「抓住同一个目标点」的关节：同一只猴子的多个抓点可以一起抓住同一点（簇），
## 但 A 抓 B 的 preset#0、A 的另一只手又抓 B 的 preset#2 这种「多个不同目标点」的约束互相打架
## → 身体会被越拉越长（实测 5~8 倍，甚至爆炸），所以换目标点的一律跳过。
func _pair_has_other_hang(ma, mb, hang: Dictionary) -> bool:
	for j in _joints:
		var same_pair: bool = (j["ma"] == ma and j["mb"] == mb) or (j["ma"] == mb and j["mb"] == ma)
		if same_pair and (j["mb"] != mb or not _same_hang(j["hang"], hang)):
			return true
	return false


func _same_hang(a: Dictionary, b: Dictionary) -> bool:
	if a["kind"] != b["kind"]:
		return false
	if a["kind"] == "preset":
		return a["hi"] == b["hi"]
	return a["sim"] == b["sim"] and a["off"].distance_to(b["off"]) < 0.0001


## 同一只猴子身上能跟着抓点 gi 一起抓住同一个目标的其它空闲抓点：
##   - 离 gi 不到 GRAB_CLUSTER_RADIUS（挨在一起的手 / 脚 / 尾巴），或
##   - 自己也够得着这个目标（离目标不到 SNAP_RADIUS）——两只手一起凑到挂点上时两只都抓。
## 挂点被占的规则对它俩不互斥：同一个目标可以被同一只猴子的多个抓点一起抓住。
func _clustered_free_grabs(m, gi: int, target_world: Vector3) -> Array:
	var out: Array = []
	var p: Vector3 = m.grab_world(gi)
	for gj in range(m.grab_count()):
		if gj == gi or m._grabs[gj]["used"]:
			continue
		var q: Vector3 = m.grab_world(gj)
		if q.distance_to(p) <= GRAB_CLUSTER_RADIUS or _aim_dist(q, target_world) <= SNAP_RADIUS:
			out.append(gj)
	return out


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
		if l["m"] != m:
			kept_links.append(l)
	_branch_links = kept_links
	m.clear_attachments()
	for other in others:
		_refresh_attached(other)


## 这个猴子是否「被吊着」：挂了树枝，或它的抓点连在别的猴子身上（普通 joint 的 ma 侧：
## 它出的抓点），或它的挂点正被别的猴子的空闲抓点抓住（反向 joint 的 mb 侧）。
func _is_held(m) -> bool:
	for l in _branch_links:
		if l["m"] == m:
			return true
	for j in _joints:
		if j.get("rev", false):
			if j["mb"] == m:
				return true
		elif j["ma"] == m:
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
		# 没任何连接了：清掉连接状态就行 —— 猴子留在原地，自由软体自然落地（不传送回空中原位）
		m._attached = false
		m._branch_pins.clear()
		for g in m._grabs:
			g["used"] = false
		m._apply_grab_pose()
		m._refresh_pins()
		return
	# 只有「被吊着」的才放开钉子；只被当挂点的（mb 侧）保持钉住 → 别人挂在它身上
	m._attached = _is_held(m)
	m._refresh_pins()


func _clear_connections() -> void:
	for m in monkeys:
		m.clear_attachments()
		m.activated = false
		m.position = _home[m]
		m.reset_to_rest()
	_joints.clear()
	_branch_links.clear()


# ---------------------------------------------------------------- 跨猴子焊接约束

func _physics_process(_delta: float) -> void:
	if not _joints.is_empty():
		var touched: Array = []
		for j in _joints:
			if not touched.has(j["ma"]):
				touched.append(j["ma"])
			if not touched.has(j["mb"]):
				touched.append(j["mb"])
		for _it in range(JOINT_ITERATIONS):
			for j in _joints:
				_solve_joint(j)
			# 每轮解完立刻重算朝向：表面挂点的偏移很长（骨局部 ~1.15），
			# 朝向晚一轮更新会把已经对齐的点又转开 0.2~0.9
			for m in touched:
				m._refresh_sim_globals()
		for m in touched:
			m._apply_soft_pose()
	# 跨猴子碰撞：球和球重叠 → 推开（关节先解、碰撞后解；有直接关节的两只不碰）
	if 碰撞启用:
		_solve_collisions()
	# 地面碰撞：球压到 FLOOR_Y 以下就推回（没挂着的猴子是布娃娃，会自然落地堆在地上）
	_solve_floor()
	# 已经挂着的猴子在摆动时，空闲抓点扫到别的猴子够得着就自动抓住
	# 30Hz 扫一次就够（60Hz tick 下每 2 个 tick 一次）；每次要扫全部表面顶点，没必要每个 tick 都做
	_contact_tick += 1
	if _contact_tick % 2 == 0:
		_try_contact_grabs()


## 跨猴子碰撞：每只猴子的每根模拟骨 = 一个球（骨架局部 _sim_pos，半径 _sim_radius）。
## 两只猴子的球重叠 → 沿球心连线推开；挂在树枝上的抓点（世界硬约束）不动、只推另一颗，
## 其余情况两边各退一半。
## 直接通过关节相连的两只整对跳过（手掌抓在对方骨头上，碰了只会打架）。
## 碰撞修正同时加到 _sim_prev 上 → 不把修正当成速度（不然会凭空弹起来）。
func _solve_collisions() -> void:
	var bodies: Array = []
	for m in monkeys:
		if not m.软体启用 or not m._sim_ready or m._sim_radius.is_empty():
			continue
		bodies.append(m)
	if bodies.size() < 2:
		return
	var linked: Array = []
	for j in _joints:
		linked.append([j["ma"], j["mb"]])
	# 锚点：只有挂在树枝上的抓点（被硬约束在世界坐标里，推不动）；其余质点都能被推
	var anchors: Array = []
	for m in bodies:
		var anch := PackedByteArray()
		anch.resize(m._sim_pos.size())
		for bp in m._branch_pins:
			var bgi: int = bp["gi"]
			if bgi >= 0 and bgi < m._grabs.size():
				anch[m._grabs[bgi]["sim"]] = 1
		# 拖动中：被鼠标钉住的那颗质点也是锚点（推不动）
		if m.drag_pin_sim >= 0 and m.drag_pin_sim < anch.size():
			anch[m.drag_pin_sim] = 1
		anchors.append(anch)
	var moved: Array = []
	for _it in range(COLLIDE_ITERATIONS):
		var pts: Array = []
		var rads: Array = []
		var cents: Array = []
		var bounds := PackedFloat32Array()
		bounds.resize(bodies.size())
		for bi in range(bodies.size()):
			var m = bodies[bi]
			var xf: Transform3D = m.skeleton.global_transform
			var sc: float = xf.basis.get_scale().x
			var n: int = m._sim_pos.size()
			var p: Array = []
			p.resize(n)
			var r := PackedFloat32Array()
			r.resize(n)
			var c := Vector3.ZERO
			for k in range(n):
				p[k] = xf * m._sim_pos[k]
				r[k] = m._sim_radius[k] * sc
				c += p[k]
			c /= float(n)
			var br := 0.0
			for k in range(n):
				br = maxf(br, ((p[k] as Vector3).distance_to(c)) + r[k])
			pts.append(p)
			rads.append(r)
			cents.append(c)
			bounds[bi] = br
		var any := false
		for i in range(bodies.size()):
			for j2 in range(i + 1, bodies.size()):
				var a = bodies[i]
				var b = bodies[j2]
				if (cents[i] as Vector3).distance_to(cents[j2]) > bounds[i] + bounds[j2]:
					continue
				var skip := false
				for lp in linked:
					if (lp[0] == a and lp[1] == b) or (lp[0] == b and lp[1] == a):
						skip = true
						break
				if skip:
					continue
				if _collide_pair(a, b, pts[i], rads[i], cents[j2], bounds[j2], pts[j2], rads[j2], anchors[i], anchors[j2]):
					any = true
					if not moved.has(a):
						moved.append(a)
					if not moved.has(b):
						moved.append(b)
		if not any:
			break
	for m in moved:
		m._apply_soft_pose()


## 地面碰撞（布娃娃落地）：每颗模拟球 = 半径 _sim_radius（骨架局部，×缩放）的球。
## 球压到 FLOOR_Y 以下 → 沿 +Y 推回地面；修正同时加到 _sim_prev → 不把推开的位移当速度（不弹起）。
func _solve_floor() -> void:
	# 拖动中的猴子也参与地面碰撞：被提着晃的时候不会再和地板穿模
	for m in monkeys:
		if not m.软体启用 or not m._sim_ready or m._sim_radius.is_empty():
			continue
		var xf: Transform3D = m.skeleton.global_transform
		var sc: float = xf.basis.get_scale().x
		var inv_b: Basis = xf.basis.inverse()
		var n: int = m._sim_pos.size()
		var moved := false
		for k in range(n):
			if m._sim_pinned[k] == 1:
				continue
			var wp: Vector3 = xf * m._sim_pos[k]
			var r: float = m._sim_radius[k] * sc
			var pen: float = FLOOR_Y + r - wp.y
			if pen <= 0.0:
				continue
			var dl: Vector3 = inv_b * Vector3(0.0, pen, 0.0)
			m._sim_pos[k] += dl
			m._sim_prev[k] += dl
			# 速度处理：法向速度清 0（不反弹、也不累积向下的速度 → 不会一直「往地里掉」），
			# 切向速度衰减一点（地面摩擦 → 落地后滑两下就停）
			var nl: Vector3 = (inv_b * Vector3.UP).normalized()
			var v: Vector3 = m._sim_pos[k] - m._sim_prev[k]
			var vn: float = v.dot(nl)
			var vt: Vector3 = v - nl * vn
			m._sim_prev[k] += nl * vn + vt * FLOOR_FRICTION
			moved = true
		if moved:
			m._apply_soft_pose()


## 一对猴子的球-球碰撞（world 坐标），逐个重叠对推开。返回这一对有没有动过。
## cen_b / bound_b 是 b 的包围球：每只 a 球先跟它比一下，整个球在 b 包围球外面就跳过内层。
func _collide_pair(a, b, pa: Array, ra: PackedFloat32Array, cen_b: Vector3, bound_b: float, pb: Array, rb: PackedFloat32Array, anch_a: PackedByteArray, anch_b: PackedByteArray) -> bool:
	var any := false
	var inv_a: Basis = a.skeleton.global_transform.basis.inverse()
	var inv_b: Basis = b.skeleton.global_transform.basis.inverse()
	var na: int = a._sim_pos.size()
	var nb: int = b._sim_pos.size()
	for k in range(na):
		var rka: float = ra[k]
		if rka <= 0.0:
			continue
		var pin_a: bool = anch_a[k] == 1
		var pak: Vector3 = pa[k]
		# 粗筛：这颗球离 b 的中心比「半径 + b 的包围半径」还远 → 不可能碰到 b 的任何球
		if pak.distance_to(cen_b) - rka > bound_b:
			continue
		for l in range(nb):
			var rlb: float = rb[l]
			if rlb <= 0.0:
				continue
			if pin_a and anch_b[l] == 1:
				continue
			var pbl: Vector3 = pb[l]
			var dx: float = pak.x - pbl.x
			var dy: float = pak.y - pbl.y
			var dz: float = pak.z - pbl.z
			var sum_r: float = rka + rlb
			var d2: float = dx * dx + dy * dy + dz * dz
			var rr: float = sum_r - COLLIDE_SLOP
			if d2 >= rr * rr:
				continue
			var d: float = sqrt(d2)
			if d < 1e-6:
				dx = 0.0
				dy = 1.0
				dz = 0.0
				d = 1.0
			var invd: float = 1.0 / d
			var depth: float = sum_r - d
			var nx: float = dx * invd
			var ny: float = dy * invd
			var nz: float = dz * invd
			var ma_x: float = 0.0
			var ma_y: float = 0.0
			var ma_z: float = 0.0
			var mb_x: float = 0.0
			var mb_y: float = 0.0
			var mb_z: float = 0.0
			if pin_a:
				mb_x = -nx * depth
				mb_y = -ny * depth
				mb_z = -nz * depth
			elif anch_b[l] == 1:
				ma_x = nx * depth
				ma_y = ny * depth
				ma_z = nz * depth
			else:
				ma_x = nx * depth * 0.5
				ma_y = ny * depth * 0.5
				ma_z = nz * depth * 0.5
				mb_x = -ma_x
				mb_y = -ma_y
				mb_z = -ma_z
			if ma_x != 0.0 or ma_y != 0.0 or ma_z != 0.0:
				var dl: Vector3 = inv_a * Vector3(ma_x, ma_y, ma_z)
				a._sim_pos[k] += dl
				a._sim_prev[k] += dl
				pa[k] = Vector3(pak.x + ma_x, pak.y + ma_y, pak.z + ma_z)
				pak = pa[k]
			if mb_x != 0.0 or mb_y != 0.0 or mb_z != 0.0:
				var dl2: Vector3 = inv_b * Vector3(mb_x, mb_y, mb_z)
				b._sim_pos[l] += dl2
				b._sim_prev[l] += dl2
				pb[l] = Vector3(pbl.x + mb_x, pbl.y + mb_y, pbl.z + mb_z)
			any = true
	return any


## 摆动中的接触抓取：被吊着的猴子（树枝 / 别的猴子身上）空闲的抓点在摆动中扫到
## 别的猴子的空闲预设挂点或身体表面（距离 < SNAP_RADIUS）→ 自动连上。
## 规则同松手吸附：一个抓点 / 一个挂点只能被占一次，不同抓点互不排斥、全部抓住。
## 拖动过程中不跑（松手时 _drop 会统一处理）。
func _try_contact_grabs() -> void:
	if _dragging != null:
		return
	for m in monkeys:
		if not _is_held(m):
			continue
		if not m.activated:
			continue
		var free := false
		for gi in range(m.grab_count()):
			if not m._grabs[gi]["used"]:
				free = true
				break
		if not free:
			continue
		var cands: Array = []
		for gi in range(m.grab_count()):
			if m._grabs[gi]["used"]:
				continue
			var wa: Vector3 = m.grab_world(gi)
			for t in monkeys:
				if t == m or not t.activated:
					continue
				for hi in range(t.hang_count()):
					if t._hang_presets[hi]["used"]:
						continue
					var d1: float = _snap_dist(wa, t.hang_world(hi))
					if d1 < SNAP_RADIUS:
						cands.append({"kind": "preset", "gi": gi, "m": t, "hi": hi, "dist": d1})
				var hs: Dictionary = t.nearest_surface(wa, SNAP_RADIUS)
				if not hs.is_empty():
					cands.append({"kind": "surface", "gi": gi, "m": t, "hang": hs, "dist": hs["dist"]})
		if cands.is_empty():
			continue
		cands.sort_custom(func(a, b): return a["dist"] < b["dist"])
		for c in cands:
			if m._grabs[c["gi"]]["used"]:
				continue
			if c["kind"] == "preset":
				var tb = c["m"]
				if _preset_taken_by_other(tb, c["hi"], m):
					continue
				_attach_joint(m, c["gi"], tb, {"kind": "preset", "hi": c["hi"]})
			else:
				_attach_joint(m, c["gi"], c["m"], {"kind": "surface", "sim": c["hang"]["sim"], "off": c["hang"]["off"]})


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
	if ma.has_branch_grab(gi):
		_shift_hang(mb, hang, -err)
	else:
		# 两只现在都是自由软体（布娃娃落地后不再钉住）→ 两边各让一半
		ma.shift_grab_world(gi, err * 0.5)
		_shift_hang(mb, hang, -err * 0.5)


func _shift_hang(mb, hang: Dictionary, delta_world: Vector3) -> void:
	if hang["kind"] == "preset":
		mb.shift_hang_world(hang["hi"], delta_world)
	else:
		mb.shift_surface_hang_world(hang, delta_world)
