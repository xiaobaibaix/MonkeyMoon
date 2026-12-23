# Monkey Shapes prototype (throwaway)
# 每只猴 = 若干个“单位正方形”拼成（俄罗斯方块式），碰撞/外形都按格子
extends RigidBody2D

const U := 80.0
## 内部软框架固定按 60Hz 步进，和原型 PBD 的稳定区间一致；外部 120Hz 物理只是把 steps 攒起来。
const SOFT_DT := 1.0 / 60.0
## 每 4e6 抗拉刚度对应 0.30 的每轮 PBD 修正比例；默认 12e6 -> 0.90（原型默认 stiff=0.30）。
const SOFT_BASE_STIFFNESS := 0.30
const SOFT_BASE_EA := 4000000.0
## 显示用标定：PBD 的位移约束等效模量比旧 FEM 的 EA 低，按 20 万换算后默认自重最紧的杆约 1.3。
const SOFT_STRESS_SCALE := 200000.0

@export_group("外形")
## 形状代号（I / L / T / X / W，调试用）
@export var shape_id := ""
## 形状中文名（只显示在调试信息里）
@export var shape_name := ""
## 方块颜色
@export var tint := Color("#e8b04b")
## 组成形状的格子坐标（每个格子中心 = 坐标 × 80px）
@export var cells: Array[Vector2i] = []

@export_group("物理手感")
## 重力倍数：越大越沉
@export var 重力倍数 := 2.4:
	set(v):
		重力倍数 = v
		gravity_scale = v
## 旧的每块线性阻尼。实战被 Board 的“摆动/静置线性阻尼”每帧覆盖，请用调参面板的全局项。
@export var 线性阻尼 := 0.15
## 旧的每块角阻尼。实战被 Board 的“摆动/静置角阻尼”每帧覆盖，请用调参面板的全局项。
@export var 角阻尼 := 3.2
## 惯性晃动：刚体加速/转动时桁架节点滞后、停下回弹。0 = 关（节点死贴刚体，硬邦邦）。
@export_range(0.0, 3.0, 0.05) var 惯性晃动 := 0.7
## 桁架内部阻尼（叠在刚体 linear_damp 上）：给惯性晃动收尾，免得拖拽时越晃越大。
@export_range(0.0, 20.0, 0.05) var 软体阻尼 := 4.0
## 摩擦：0 打滑，1 很涩
@export var 摩擦 := 1.0:
	set(v):
		摩擦 = v
		if physics_material_override != null:
			physics_material_override.friction = v

@export_group("受力框架")

## 任一受力参数被改时发出；Board 收到后立刻重算（编辑器远程检查器里调参即时生效）。
signal params_changed
## 调试开关：显示内部软体杆网。PBD 距离约束一直在用这张网求解；关掉只是不叠画。
@export var 显示杆网 := false:
	set(v):
		显示杆网 = v
		queue_redraw()
## 网格细度：1/N 格（2=1/2 格，4=1/4 格，整块统一，越大越细）。
## 下限 2：所有挂点才都有真实的桁架节点可焊；1 时格边中点是空的。
@export_range(2, 4, 1) var 网格细度: int = 2:
	set(v):
		网格细度 = v
		params_changed.emit()
## 杆的抗拉刚度 EA：越大越“硬”；到每轮修正上限后靠“迭代次数”继续加硬
@export var 抗拉刚度: float = 12000000.0:
	set(v):
		抗拉刚度 = v
		params_changed.emit()
## 每软步的 PBD 约束迭代次数：越大越硬越贵（原型手感默认 6）。
@export var 迭代次数: int = 6:
	set(v):
		迭代次数 = v
		params_changed.emit()
## 单根杆的屈服轴力：应力比 = 应变 × 抗拉刚度 / (这个值 × SOFT_STRESS_SCALE)，≥1 算过载
@export var 屈服轴力: float = 4.0:
	set(v):
		屈服轴力 = v
		params_changed.emit()
@export_group("毛绒外观")
## 毛绒外观原型开关：SDF 软枕 + 绒毛边 + 受力泛红；关掉回到旧的半透明格子填充。
@export var 毛绒外观 := true:
	set(v):
		毛绒外观 = v
		if _fluff_mi != null:
			_fluff_mi.visible = v
		queue_redraw()
const TYPE_COLORS := [
	Color("#e8b04b"),  # hand
	Color("#7fd1ff"),  # foot
	Color("#ff8bd1"),  # tail
]

var color := Color.WHITE
var anchors: Array = []    # [{off: Vector2, type: int, used: bool}]
var lattice_nodes: Array = []   # 桁架节点（本地像素）
var lattice_rods: Array = []    # [[i, j], ...]
var lattice_ratio: Array = []   # 每根杆的应力比
var cell_ratio: Dictionary = {}   # cell -> 0..1，从杆应力聚合，用于格子热度

# 真软体框架状态：lattice_nodes 是当前节点位置；soft_rest 是造网时的静止位置。
var soft_ready := false
var soft_rest := PackedVector2Array()
var soft_prev := PackedVector2Array()
var soft_rod_rest := PackedFloat32Array()
var soft_pin := PackedByteArray()
var soft_anchor_nodes := PackedInt32Array()
var soft_anchor_targets: Array[Vector2] = []
## 每个挂点再钉住最近的一根邻居节点当“夹具”：单点固定是机构，框体会绕挂点整体转、怎么调都软。
var soft_clamp_nodes := PackedInt32Array()
var soft_clamp_targets: Array[Vector2] = []
var soft_cell_corners: Array = []
var soft_boundary_ids := PackedInt32Array()
var soft_boundary_rest := PackedVector2Array()
var soft_accum := 0.0
var soft_was_active := false
## 子树重量 / 自重（由 Board 在挂接后按父树累计）；软节点把额外载荷平摊到自身重力里。
var soft_load_scale := 1.0
## 上一软步里最大的节点速度（px/s）；供调试与静置判定观察。
var soft_motion := 0.0
var soft_max_ratio := 0.0
# 惯性晃动：世界变换二阶差分出来的刚体加速度/角速度（拖拽时块被 freeze，读不到 velocity）。
const SOFT_ACC_LIMIT := 6000.0
const SOFT_ANG_ACC_LIMIT := 40.0
const SOFT_ANG_VEL_LIMIT := 8.0
## 自由块（没有挂点）时，每个桁架节点拴回自己在刚体上的静止位置的弹簧刚度（1/s²）。
## 没有它整张网被惯性一推就整体飘走、再也回不来；~246 → 约 2.5Hz 的抖动。
const SOFT_FREE_ANCHOR := 240.0
var _soft_last_world := Vector2.ZERO
var _soft_last_rot := 0.0
var _soft_world_vel := Vector2.ZERO
var _soft_world_ang := 0.0
var _soft_lin_acc := Vector2.ZERO
var _soft_ang_acc := 0.0
var _soft_ang_vel := 0.0
## 自由块的持续加速度基线（自由落体 = g、落地后 = 0）：只吃“突变”，不吃稳态。
var _soft_acc_base := Vector2.ZERO
var _soft_track_ready := false

# —— 毛绒外观（throwaway 原型）——
## 外圈裙边比轮廓多出来的像素：shader 的 puff 外扩 + fuzz 毛边 + 外层毛壳 + 抗锯齿余量。
const FLUFF_MARGIN := 30.0
## 软枕边的厚度：轮廓向里倒角这么多像素（整块不向外扩，相邻块不会互相盖住）。
const FLUFF_BEVEL := 18.0
## shader 里 poly[36] 的容量上限。
const FLUFF_POLY_MAX := 36
## 毛绒外观的可调默认值（F2 面板滑杆初值）：键 = shader uniform 名。
const FLUFF_DEFAULTS := {
	"fuzz": 9.0,
	"bevel": FLUFF_BEVEL,
	"strand_freq": 1.0,
	"tuft_freq": 1.0,
	"grain_amt": 0.09,
	"fur_amt": 1.0,
	"dome_amt": 0.55,
	"rim_amt": 0.16,
	"spec_amt": 0.06,
	"shell_offset": 2.6,
	"shell_growth": 0.70,
	"shell_alpha": 0.62,
	"shell_count": 2,
}
const FLUFF_SHADER := preload("res://src/game/canvas_character_fluff.gdshader")
var _fluff_mi: MeshInstance2D
var _fluff_mesh: ArrayMesh
var _fluff_mat: ShaderMaterial
var _fluff_indices := PackedInt32Array()
var _fluff_uvs := PackedVector2Array()
var _fluff_loop := PackedInt32Array()
var _fluff_loop_n := PackedVector2Array()
var _fluff_heat := -1.0
var _fluff_ready := false
var _fluff_rot_last := 0.0
var _fluff_tune: Dictionary = FLUFF_DEFAULTS.duplicate()


func _process(_delta: float) -> void:
	# 拖动时块被 freeze，软步不跑；但 Q/E 旋转仍会改 rotation。这里补喂光照方向，
	# 否则拖着一块转的时候光会跟着块一起转（软体一停就不会再刷新 uniform）。
	if _fluff_ready and _fluff_mat != null and not is_equal_approx(rotation, _fluff_rot_last):
		_fluff_rot_last = rotation
		_fluff_mat.set_shader_parameter("piece_rot", rotation)


func _ready() -> void:
	if cells.is_empty():
		return
	color = tint
	_compute_anchors()
	soft_anchor_targets.clear()
	for a in anchors:
		soft_anchor_targets.append(a["off"])
	soft_clamp_targets.clear()
	for a in anchors:
		# 夹具目标要等真正选到夹具节点才算得出来；未记录时用 INF 当哨兵。
		# 若挂接发生时杆网还没算完（pin_used_anchors 因 soft_ready=false 直接返回），
		# _init_soft 必须取那个邻居节点的静止坐标，绝不能拿挂点坐标去硬拽它。
		soft_clamp_targets.append(Vector2.INF)
	# Godot 4.7 的 AUTO 质心只认 CollisionShape2D 的形状，不认 CollisionPolygon2D：
	# 实测 direct state 的 center_of_mass 恒为 (0,0)，重力永远过质心 → L/W 这种锚点在质心旁边的
	# 形状挂上去纹丝不动（一直竖挂）。按格心平均自己算质心（每格等面积）后 L 会垂落到约 8°。
	var com := Vector2.ZERO
	for cell in cells:
		com += Vector2(cell) * U
	center_of_mass_mode = RigidBody2D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = com / float(cells.size())
	mass = maxf(1.5, float(cells.size()) * 0.9)
	collision_layer = 1
	collision_mask = 1
	# 更“重”的手感：重力拉满、阻尼降低、角阻尼加大（摆几下就停）
	gravity_scale = 重力倍数
	freeze = true
	freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
	linear_damp = 线性阻尼
	angular_damp = 角阻尼
	var pm := PhysicsMaterial.new()
	pm.friction = 摩擦
	pm.bounce = 0.0
	physics_material_override = pm
	# 碰撞体在场景里已手写好（CollisionPolygon2D）；缺省时才按格子补矩形
	if not _has_collision_child():
		for c in cells:
			var cs := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = Vector2(U, U)
			cs.shape = rect
			cs.position = Vector2(c.x, c.y) * U
			add_child(cs)
	# 原始外轮廓用于生成变形碰撞体。必须在第一次写 polygon 之前缓存。
	var cp := get_node_or_null("Collision") as CollisionPolygon2D
	if cp != null:
		soft_boundary_rest = cp.polygon.duplicate()
	queue_redraw()


func _has_collision_child() -> bool:
	for child in get_children():
		if child is CollisionShape2D or child is CollisionPolygon2D:
			return true
	return false


func _compute_anchors() -> void:
	var top: Vector2i = cells[0]
	var bottom: Vector2i = cells[0]
	var left: Vector2i = cells[0]
	var right: Vector2i = cells[0]
	for c in cells:
		if c.y < top.y:
			top = c
		if c.y > bottom.y:
			bottom = c
		if c.x < left.x:
			left = c
		if c.x > right.x:
			right = c
	anchors = [
		{"off": Vector2(top.x * U, top.y * U - U * 0.5), "type": 0, "normal": Vector2(0, -1), "used": false},
		{"off": Vector2(bottom.x * U, bottom.y * U + U * 0.5), "type": 1, "normal": Vector2(0, 1), "used": false},
		{"off": Vector2(left.x * U - U * 0.5, left.y * U), "type": 2, "normal": Vector2(-1, 0), "used": false},
		{"off": Vector2(right.x * U + U * 0.5, right.y * U), "type": 2, "normal": Vector2(1, 0), "used": false},
	]


func free_anchors() -> Array:
	var out := []
	for a in anchors:
		if not a["used"]:
			out.append(a)
	return out


func anchor_world(a: Dictionary) -> Vector2:
	var ai: int = anchors.find(a)
	if ai >= 0 and soft_ready and ai < soft_anchor_nodes.size():
		var ni: int = soft_anchor_nodes[ai]
		if ni >= 0 and ni < lattice_nodes.size():
			return to_global(lattice_nodes[ni])
	return position + a["off"].rotated(rotation)


func cell_rects(offset: Vector2 = Vector2.ZERO) -> Array:
	var out := []
	for c in cells:
		out.append(Rect2(offset + Vector2(c.x, c.y) * U - Vector2(U, U) * 0.5, Vector2(U, U)))
	return out


func contains_local(point: Vector2) -> bool:
	for c in cells:
		var r := Rect2(Vector2(c.x, c.y) * U - Vector2(U, U) * 0.5, Vector2(U, U))
		if r.has_point(point):
			return true
	return false


func _nearest_cell(off: Vector2) -> Vector2i:
	var best: Vector2i = Vector2i.ZERO
	var bd := 1e9
	for c in cells:
		var d: float = Vector2(c).distance_squared_to(off)
		if d < bd:
			bd = d
			best = c
	return best




func set_lattice(nodes: Array, rods: Array, ratio: Array, cells_ratio: Dictionary = {}) -> void:
	if soft_ready and _same_soft_topology(nodes, rods):
		# 同拓扑的 FEM 重算只是静力旧快照：保留 PBD 当前形变位置与应力，别把节点拽回静止位。
		return
	lattice_nodes = nodes.duplicate()
	lattice_rods = rods
	lattice_ratio = ratio.duplicate()
	cell_ratio = cells_ratio.duplicate()
	_init_soft(nodes, rods)
	# 杆网常常是在首帧之后才算出（call_deferred），必须显式重绘，否则永远不显示
	queue_redraw()


func _same_soft_topology(nodes: Array, rods: Array) -> bool:
	if nodes.size() != soft_rest.size() or rods.size() != lattice_rods.size():
		return false
	for i in range(nodes.size()):
		if soft_rest[i].distance_squared_to(nodes[i]) > 0.0001:
			return false
	for k in range(rods.size()):
		if lattice_rods[k][0] != rods[k][0] or lattice_rods[k][1] != rods[k][1]:
			return false
	return true


func _nearest_soft_node(p: Vector2) -> int:
	var best := -1
	var bd := 1e30
	for i in range(soft_rest.size()):
		var d: float = soft_rest[i].distance_squared_to(p)
		if d < bd:
			bd = d
			best = i
	return best


func _anchor_target(ai: int) -> Vector2:
	if ai < soft_anchor_targets.size():
		return soft_anchor_targets[ai]
	return anchors[ai]["off"]


func _init_soft(nodes: Array, rods: Array) -> void:
	soft_ready = true
	soft_rest = PackedVector2Array(nodes)
	soft_prev = soft_rest.duplicate()
	soft_rod_rest.resize(rods.size())
	for k in range(rods.size()):
		var e: Array = rods[k]
		soft_rod_rest[k] = soft_rest[e[0]].distance_to(soft_rest[e[1]])
	soft_pin.resize(soft_rest.size())
	for i in range(soft_pin.size()):
		soft_pin[i] = 0
	# 挂点 -> 最近的桁架节点。挂接时这个节点被钉死在当时的本地坐标，真正“焊”在框上。
	soft_anchor_nodes.resize(anchors.size())
	soft_clamp_nodes.resize(anchors.size())
	for ai in range(anchors.size()):
		var ni := _nearest_soft_node(anchors[ai]["off"])
		soft_anchor_nodes[ai] = ni
		var ci := -1
		var bd := 1e30
		for j in range(soft_rest.size()):
			if j == ni:
				continue
			var dd := soft_rest[j].distance_to(soft_rest[ni])
			if dd > 12.0 and dd < bd:
				bd = dd
				ci = j
		soft_clamp_nodes[ai] = ci
	# 格子四角 -> 节点，用来随形变重画每个格子。
	soft_cell_corners.clear()
	for c in cells:
		var cc := Vector2(c) * U
		var ids := PackedInt32Array()
		for h in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
			ids.append(_nearest_soft_node(cc + h * U))
		soft_cell_corners.append(ids)
	# 场景里手写的碰撞外轮廓 -> 同一个附近的节点，逐帧把 polygon 改成变形后的点。
	soft_boundary_ids.resize(soft_boundary_rest.size())
	for i in range(soft_boundary_rest.size()):
		soft_boundary_ids[i] = _nearest_soft_node(soft_boundary_rest[i])
	soft_accum = 0.0
	soft_was_active = false
	soft_motion = 0.0
	soft_max_ratio = 0.0
	for ai in range(anchors.size()):
		if anchors[ai]["used"]:
			var ni: int = soft_anchor_nodes[ai]
			if ni >= 0:
				soft_pin[ni] = 1
				lattice_nodes[ni] = _anchor_target(ai)
				soft_prev[ni] = _anchor_target(ai)
			var ci: int = soft_clamp_nodes[ai]
			if ci >= 0 and soft_pin[ci] == 0:
				var ct: Vector2 = soft_rest[ci]
				if ai < soft_clamp_targets.size() and soft_clamp_targets[ai].is_finite():
					ct = soft_clamp_targets[ai]
				else:
					soft_clamp_targets[ai] = ct
				soft_pin[ci] = 1
				lattice_nodes[ci] = ct
				soft_prev[ci] = ct
	_update_collision_polygon()
	_build_fluff()


func pin_used_anchors() -> void:
	# Board 在 anchor.used=true 之后调用：把当时那个已变形的位置钉住，别拉回静止位。
	if not soft_ready:
		return
	for ai in range(anchors.size()):
		if not anchors[ai]["used"] or ai >= soft_anchor_nodes.size():
			continue
		var ni: int = soft_anchor_nodes[ai]
		if ni >= 0 and ni < lattice_nodes.size():
			if soft_pin[ni] == 0:
				soft_anchor_targets[ai] = lattice_nodes[ni]
				soft_pin[ni] = 1
				soft_prev[ni] = lattice_nodes[ni]
			var ci: int = soft_clamp_nodes[ai]
			if ci >= 0 and ci < lattice_nodes.size() and soft_pin[ci] == 0:
				soft_clamp_targets[ai] = lattice_nodes[ci]
				soft_pin[ci] = 1
				soft_prev[ci] = lattice_nodes[ci]


func _has_used_pin() -> bool:
	if not soft_ready:
		return false
	for a in anchors:
		if a["used"]:
			return true
	return false


func max_soft_displacement() -> float:
	var mx := 0.0
	if not soft_ready:
		return mx
	for i in range(soft_rest.size()):
		mx = maxf(mx, lattice_nodes[i].distance_to(soft_rest[i]))
	return mx


func _physics_process(delta: float) -> void:
	if not soft_ready:
		return
	_track_inertia(delta)
	# 没挂上去的自由块也要步进：拖拽/落地时刚体在加速，节点滞后再回弹才有“晃动”感。
	# 只有睡着、冻结且没在动、或者完全静下来（既没挂点也没惯性）才停。
	var pinned := _has_used_pin()
	var moving := _soft_lin_acc.length() > 250.0 or absf(_soft_ang_acc) > 3.0
	var wobbling := soft_was_active and (soft_motion > 10.0 or max_soft_displacement() > 1.0)
	var active := pinned or moving or wobbling
	if sleeping or not active:
		if soft_was_active:
			_stop_soft()
		return
	if not soft_was_active:
		_start_soft()
	soft_accum = minf(soft_accum + delta, SOFT_DT * 3.0)
	var steps := 0
	while soft_accum >= SOFT_DT and steps < 3:
		soft_accum -= SOFT_DT
		_soft_step(SOFT_DT)
		steps += 1


func _start_soft() -> void:
	for i in range(soft_prev.size()):
		soft_prev[i] = lattice_nodes[i]
	soft_accum = 0.0
	soft_was_active = true


func _stop_soft() -> void:
	for i in range(soft_prev.size()):
		soft_prev[i] = lattice_nodes[i]
	soft_accum = 0.0
	soft_motion = 0.0
	soft_was_active = false


func _track_inertia(delta: float) -> void:
	# 刚体（含拖拽时被 freeze 的块）读不到可信的 velocity：直接对世界变换做二阶差分。
	# 惯性项只在 _soft_step 里用，所以睡着/冻结时也算着，醒来第一帧就有正确的速度基线。
	var gp: Vector2 = global_position
	if not _soft_track_ready:
		_soft_track_ready = true
		_soft_last_world = gp
		_soft_last_rot = rotation
		_soft_world_vel = Vector2.ZERO
		_soft_world_ang = 0.0
		_soft_lin_acc = Vector2.ZERO
		_soft_ang_acc = 0.0
		_soft_ang_vel = 0.0
		return
	var d: float = maxf(delta, 1e-4)
	var wv: Vector2 = (gp - _soft_last_world) / d
	var ww: float = wrapf(rotation - _soft_last_rot, -PI, PI) / d
	_soft_last_world = gp
	_soft_last_rot = rotation
	# 低通一下：接触抖动是逐帧反号的噪声，直接喂进去会把桁架一直抽得停不下来。
	_soft_lin_acc = _soft_lin_acc.lerp((wv - _soft_world_vel) / d, 0.35)
	_soft_ang_acc = lerpf(_soft_ang_acc, (ww - _soft_world_ang) / d, 0.35)
	_soft_world_vel = wv
	_soft_world_ang = ww
	_soft_ang_vel = lerpf(_soft_ang_vel, ww, 0.5)
	# 自由块的持续加速度基线：自由落体 = g、落地静止 = 0，稳态不算惯性，只吃突变。
	_soft_acc_base = _soft_acc_base.lerp(_soft_lin_acc, 0.15)


func _soft_step(dt: float) -> void:
	var n: int = lattice_nodes.size()
	if n == 0 or n != soft_rest.size() or lattice_rods.size() != soft_rod_rest.size():
		return
	var pinned := _has_used_pin()
	var grav: float = float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)) \
		* gravity_scale * soft_load_scale
	var gdt: Vector2 = Vector2(0.0, grav).rotated(-rotation) * dt * dt
	if not pinned:
		# 自由块：局部系里的重力会把整张桁架往下拖（没有钉点托着）→ 不叠，靠惯性项晃。
		gdt = Vector2.ZERO
	# 惯性伪力（局部系）：-a（线性加速）、-α×r（角加速）、+ω²r（离心）、-2ω×v（科氏）。
	var a_world: Vector2 = _soft_lin_acc
	if not pinned:
		a_world -= _soft_acc_base
	a_world = a_world.limit_length(SOFT_ACC_LIMIT)
	var a_local: Vector2 = a_world.rotated(-rotation) * 惯性晃动
	var alpha: float = clampf(_soft_ang_acc, -SOFT_ANG_ACC_LIMIT, SOFT_ANG_ACC_LIMIT) * 惯性晃动
	var omega: float = clampf(_soft_ang_vel, -SOFT_ANG_VEL_LIMIT, SOFT_ANG_VEL_LIMIT)
	var damp: float = exp(-(linear_damp + 软体阻尼) * dt)
	for i in range(n):
		if soft_pin[i] == 1:
			soft_prev[i] = lattice_nodes[i]
			continue
		var cur: Vector2 = lattice_nodes[i]
		var vel: Vector2 = (cur - soft_prev[i]) * damp
		soft_prev[i] = cur
		var pv: Vector2 = vel / dt
		var f: Vector2 = -a_local - alpha * Vector2(-cur.y, cur.x) + cur * (omega * omega) \
			- 2.0 * omega * Vector2(-pv.y, pv.x)
		if not pinned:
			# 自由块没有钉点：把每个节点用弱弹簧拴回它在刚体上的静止位，整张网才不会飘走。
			f -= (cur - soft_rest[i]) * SOFT_FREE_ANCHOR
		lattice_nodes[i] = cur + vel + gdt + f * dt * dt
	var stiff: float = clampf(SOFT_BASE_STIFFNESS * 抗拉刚度 / SOFT_BASE_EA, 0.01, 1.0)
	var iters: int = maxi(1, 迭代次数)
	for _it in range(iters):
		for k in range(lattice_rods.size()):
			var e: Array = lattice_rods[k]
			var ia: int = e[0]
			var ib: int = e[1]
			var pa: Vector2 = lattice_nodes[ia]
			var pb: Vector2 = lattice_nodes[ib]
			var d: Vector2 = pb - pa
			var dist: float = d.length()
			if dist < 1e-6:
				continue
			var rest: float = soft_rod_rest[k]
			var corr: Vector2 = d * ((dist - rest) / dist * 0.5 * stiff)
			var afree: bool = soft_pin[ia] == 0
			var bfree: bool = soft_pin[ib] == 0
			if afree and bfree:
				lattice_nodes[ia] = pa + corr
				lattice_nodes[ib] = pb - corr
			elif afree:
				lattice_nodes[ia] = pa + corr * 2.0
			elif bfree:
				lattice_nodes[ib] = pb - corr * 2.0
	# 从节点当前位置重新算应变/应力：应力配色和杆网跟着真实形变走。
	var cr: Dictionary = {}
	for c in cells:
		cr[c] = 0.0
	var maxr := 0.0
	var norm: float = maxf(1e-6, 屈服轴力 * SOFT_STRESS_SCALE)
	for k in range(lattice_rods.size()):
		var e: Array = lattice_rods[k]
		var dist: float = lattice_nodes[e[1]].distance_to(lattice_nodes[e[0]])
		var rest: float = soft_rod_rest[k]
		var strain: float = absf(dist / rest - 1.0) if rest > 1e-6 else 0.0
		var ratio: float = strain * 抗拉刚度 / norm
		if k < lattice_ratio.size():
			lattice_ratio[k] = ratio
		maxr = maxf(maxr, ratio)
		for ci in range(cells.size()):
			var cc: Vector2 = Vector2(cells[ci]) * U
			if soft_rest[e[0]].distance_to(cc) < U * 0.9 or soft_rest[e[1]].distance_to(cc) < U * 0.9:
				var ckey: Vector2i = cells[ci]
				if ratio > float(cr[ckey]):
					cr[ckey] = ratio
	cell_ratio = cr
	soft_max_ratio = maxr
	var mx := 0.0
	for i in range(n):
		mx = maxf(mx, lattice_nodes[i].distance_to(soft_prev[i]))
	soft_motion = mx / dt
	_update_collision_polygon()
	_update_fluff_vertices()
	queue_redraw()


func _update_collision_polygon() -> void:
	var nb: int = soft_boundary_ids.size()
	if nb == 0 or nb != soft_boundary_rest.size():
		return
	var poly := PackedVector2Array()
	poly.resize(nb)
	# 自由块（没挂点）的碰撞轮廓保持静止形状：否则形变→轮廓变→被地面顶得摇晃→再激励形变，
	# 会形成一个永不衰减的小极限环，块永远睡不着。挂着的块才让轮廓跟着桁架走。
	var pinned := _has_used_pin()
	for i in range(nb):
		var ni: int = soft_boundary_ids[i]
		if ni < 0 or ni >= lattice_nodes.size():
			return
		poly[i] = lattice_nodes[ni] if pinned else soft_boundary_rest[i]
	var cp := get_node_or_null("Collision") as CollisionPolygon2D
	if cp != null:
		cp.polygon = poly


func bounds_width() -> float:
	var mn := 9999.0
	var mx := -9999.0
	for c in cells:
		mn = min(mn, c.x * U - U * 0.5)
		mx = max(mx, c.x * U + U * 0.5)
	return mx - mn


## 造毛绒外观的网格：每格按桁架细度切三角，再沿静止外轮廓加一圈“裙边”。
## 裙边的 UV 和位置一起外扩 FLUFF_MARGIN，shader 的绒边噪声才有地方长出轮廓。
func _build_fluff() -> void:
	var mi := get_node_or_null("Fluff") as MeshInstance2D
	if mi == null:
		_fluff_ready = false
		return
	var n: int = soft_rest.size()
	if n == 0 or soft_boundary_rest.size() < 3:
		_fluff_ready = false
		return
	# 网格步长：桁架节点都在 U/div 的整数网格上（细度 2 → 40px，细度 4 → 20px）
	var xs: Array[float] = []
	for p in soft_rest:
		xs.append(p.x)
	xs.sort()
	var step: float = U
	for i in range(1, xs.size()):
		var dx: float = xs[i] - xs[i - 1]
		if dx > 0.5 and dx < step:
			step = dx
	var div: int = maxi(1, int(round(U / step)))
	var half: int = div >> 1
	var lookup := {}
	for i in range(n):
		lookup[Vector2i(int(round(soft_rest[i].x / step)), int(round(soft_rest[i].y / step)))] = i
	var idx := PackedInt32Array()
	for c in cells:
		var cx: int = c.x * div
		var cy: int = c.y * div
		for j in range(-half, half):
			for i in range(-half, half):
				var tl: int = lookup.get(Vector2i(cx + i, cy + j), -1)
				var tr: int = lookup.get(Vector2i(cx + i + 1, cy + j), -1)
				var br: int = lookup.get(Vector2i(cx + i + 1, cy + j + 1), -1)
				var bl: int = lookup.get(Vector2i(cx + i, cy + j + 1), -1)
				if tl < 0 or tr < 0 or br < 0 or bl < 0:
					continue
				idx.append_array(PackedInt32Array([tl, tr, br, tl, br, bl]))
	# 外圈裙边：把场景里手写的静止轮廓按步长重采样，找到对应节点和朝外的法线
	var loop := PackedInt32Array()
	var nsum := {}
	var bp: PackedVector2Array = soft_boundary_rest
	var m: int = bp.size()
	for k in range(m):
		var a: Vector2 = bp[k]
		var b: Vector2 = bp[(k + 1) % m]
		var dir: Vector2 = b - a
		var length: float = dir.length()
		if length < 1.0:
			continue
		var nrm: Vector2 = Vector2(dir.y, -dir.x) / length
		var cnt: int = maxi(1, int(round(length / step)))
		for s in range(cnt):
			var ni: int = _nearest_soft_node(a + dir * (float(s) / float(cnt)))
			if ni < 0:
				continue
			if loop.is_empty() or loop[loop.size() - 1] != ni:
				loop.append(ni)
			nsum[ni] = nsum.get(ni, Vector2.ZERO) + nrm
	if loop.size() > 1 and loop[0] == loop[loop.size() - 1]:
		loop.resize(loop.size() - 1)
	if loop.size() < 3:
		_fluff_ready = false
		return
	var loop_n := PackedVector2Array()
	for ni in loop:
		var ns: Vector2 = nsum.get(ni, Vector2.ZERO)
		loop_n.append(ns.normalized())
	# 裙边顶点：UV 和位置都外扩 FLUFF_MARGIN，噪声才有地方“长出轮廓”
	var uvs := PackedVector2Array()
	for i in range(n):
		uvs.append(soft_rest[i])
	for k in range(loop.size()):
		uvs.append(soft_rest[loop[k]] + loop_n[k] * FLUFF_MARGIN)
	var outer0: int = n
	for k in range(loop.size()):
		var a: int = loop[k]
		var b: int = loop[(k + 1) % loop.size()]
		var oa: int = outer0 + k
		var ob: int = outer0 + (k + 1) % loop.size()
		idx.append_array(PackedInt32Array([a, b, ob, a, ob, oa]))
	_fluff_indices = idx
	_fluff_uvs = uvs
	_fluff_loop = loop
	_fluff_loop_n = loop_n
	_fluff_mesh = ArrayMesh.new()
	_fluff_mat = ShaderMaterial.new()
	_fluff_mat.shader = FLUFF_SHADER
	_fluff_mat.set_shader_parameter("base_color", tint)
	_fluff_mat.set_shader_parameter("shade_color", tint.darkened(0.55).lerp(Color(0.28, 0.16, 0.32), 0.35))
	_fluff_mat.set_shader_parameter("seed", float(absi(hash(shape_id)) % 997) * 0.0137)
	# 所有可调项（F2 面板改过的值也在这里重新写回；改 bevel 会重建材质，不能丢）
	for key in _fluff_tune:
		_fluff_mat.set_shader_parameter(key, _fluff_tune[key])
	# 整块轮廓：把静止外轮廓向内收 FLUFF_BEVEL（JOIN_ROUND 把凹角也磨圆），喂给 shader
	# 再减 bevel 鼓回来 → 凸角磨圆、整体不向外扩（相邻块不互相盖），同一只块的格子连成一整块。
	var bevel_v: float = float(_fluff_tune.get("bevel", FLUFF_BEVEL))
	var eroded := Geometry2D.offset_polygon(soft_boundary_rest, -bevel_v, Geometry2D.JOIN_ROUND)
	var shape := PackedVector2Array()
	var best_area := 0.0
	for cand in eroded:
		var area := absf(_polygon_area(cand))
		if area > best_area:
			best_area = area
			shape = cand
	if shape.size() < 3:
		push_warning("piece %s: 轮廓内收失败，毛绒外观不启用" % name)
		_fluff_mat = null
		mi.material = null
		return
	var pts := PackedVector2Array()
	pts.resize(FLUFF_POLY_MAX)
	for i in range(mini(shape.size(), FLUFF_POLY_MAX)):
		pts[i] = shape[i]
	_fluff_mat.set_shader_parameter("poly", pts)
	_fluff_mat.set_shader_parameter("poly_count", mini(shape.size(), FLUFF_POLY_MAX))
	# 整块中心（毛向从这里向外梳；不再一格一个中心）
	var mid := Vector2.ZERO
	for c in cells:
		mid += Vector2(c) * U
	mid /= float(cells.size())
	_fluff_mat.set_shader_parameter("center", mid)
	# 整块最远点到中心的距离：给整块的“鼓包”法线做归一化
	var far := 0.0
	for pt in shape:
		far = maxf(far, (pt - mid).length())
	_fluff_mat.set_shader_parameter("radius", far + bevel_v)
	_fluff_mi = mi
	mi.material = _fluff_mat
	mi.mesh = _fluff_mesh
	mi.visible = 毛绒外观
	_fluff_ready = true
	_fluff_heat = -1.0
	_update_fluff_vertices()


## 设一个毛绒外观参数（shader uniform）；改 bevel 要重建内收轮廓。
func set_fluff_param(field_name: String, value: float) -> void:
	var v: Variant = value
	if field_name == "shell_count":
		v = int(round(value))  # int uniform 要真 int，float 参数类型会把 int 转回 float
	_fluff_tune[field_name] = v
	if field_name == "bevel":
		_build_fluff()
	elif _fluff_mat != null:
		_fluff_mat.set_shader_parameter(field_name, v)


func fluff_value(field_name: String) -> float:
	return float(_fluff_tune.get(field_name, 0.0))


## 多边形有向面积（鞋带公式）；只用来挑面积最大的那块。
static func _polygon_area(poly: PackedVector2Array) -> float:
	var a := 0.0
	var n: int = poly.size()
	for i in range(n):
		var p0: Vector2 = poly[i]
		var p1: Vector2 = poly[(i + 1) % n]
		a += p0.x * p1.y - p1.x * p0.y
	return a * 0.5


## 每软步把变形后的桁架节点（+裙边）写回网格；顺带更新受力泛红。
func _update_fluff_vertices() -> void:
	if not _fluff_ready:
		return
	var n: int = soft_rest.size()
	var m: int = _fluff_loop.size()
	var verts := PackedVector2Array()
	verts.resize(n + m)
	for i in range(n):
		verts[i] = lattice_nodes[i]
	for k in range(m):
		verts[n + k] = lattice_nodes[_fluff_loop[k]] + _fluff_loop_n[k] * FLUFF_MARGIN
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = _fluff_uvs
	arrays[Mesh.ARRAY_INDEX] = _fluff_indices
	_fluff_mesh.clear_surfaces()
	_fluff_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_fluff_mat.set_shader_parameter("piece_rot", rotation)
	_fluff_rot_last = rotation
	var hot: float = clampf((soft_max_ratio - 0.6) / 0.4, 0.0, 1.0)
	if absf(hot - _fluff_heat) > 0.01:
		_fluff_heat = hot
		_fluff_mat.set_shader_parameter("heat", hot)


func _draw() -> void:
	# 毛绒外观由子节点 Fluff（MeshInstance2D + shader）画；这里只留调试叠层。
	if not (_fluff_ready and 毛绒外观):
		for i in range(cells.size()):
			var c = cells[i]
			var s: float = cell_ratio.get(c, 0.0)
			# 只有受压严重的格子才变红，其余保持本色
			var hot: float = clampf((s - 0.6) / 0.4, 0.0, 1.0)
			var fill := color.lerp(Color("#e6412e"), hot)
			var pts := _cell_draw_points(i)
			draw_colored_polygon(pts, Color(fill.r, fill.g, fill.b, 0.55))
			# 打开杆网时不再描格子边：否则“粗格线 + 桁架线”会叠成两版框线
			if not 显示杆网:
				var outline := PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]])
				draw_polyline(outline, fill.darkened(0.35), 2.0, true)
	# 杆网默认只隐藏绘制，不隐藏物理：上面的节点与碰撞仍按这张网变形。
	if 显示杆网:
		for k in range(lattice_rods.size()):
			var e: Array = lattice_rods[k]
			var a: Vector2 = lattice_nodes[e[0]]
			var b: Vector2 = lattice_nodes[e[1]]
			var q: float = lattice_ratio[k] if k < lattice_ratio.size() else 0.0
			var hotq: float = clampf((q - 0.6) / 0.4, 0.0, 1.0)
			var col: Color = color.lerp(Color("#ff3b2f"), hotq)
			draw_line(a, b, col, 2.5 + hotq * 2.0)
	for ai in range(anchors.size()):
		var a: Dictionary = anchors[ai]
		var col: Color = TYPE_COLORS[a["type"]]
		if a["used"]:
			col = Color("#6b7280")
		var off: Vector2 = a["off"]
		if soft_ready and ai < soft_anchor_nodes.size() and soft_anchor_nodes[ai] >= 0:
			off = lattice_nodes[soft_anchor_nodes[ai]]
		draw_circle(off, 10.0, col)
		draw_arc(off, 10.0, 0.0, TAU, 18, Color(0, 0, 0, 0.7), 2.0)


func _cell_draw_points(i: int) -> PackedVector2Array:
	var c: Vector2i = cells[i]
	var cc := Vector2(c) * U
	var out := PackedVector2Array()
	if soft_ready and i < soft_cell_corners.size():
		for ni in soft_cell_corners[i]:
			if ni >= 0 and ni < lattice_nodes.size():
				out.append(lattice_nodes[ni])
	if out.size() == 4:
		return out
	return PackedVector2Array([cc + Vector2(-40, -40), cc + Vector2(40, -40), cc + Vector2(40, 40), cc + Vector2(-40, 40)])
