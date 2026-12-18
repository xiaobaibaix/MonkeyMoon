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
	# 没挂上去的自由盘块保持静止外形；冻结/睡着也不步进，醒来从当前外形重新起算速度。
	if freeze or sleeping or not _has_used_pin():
		if soft_was_active:
			for i in range(soft_prev.size()):
				soft_prev[i] = lattice_nodes[i]
			soft_accum = 0.0
			soft_motion = 0.0
			soft_was_active = false
		return
	if not soft_was_active:
		for i in range(soft_prev.size()):
			soft_prev[i] = lattice_nodes[i]
		soft_accum = 0.0
		soft_was_active = true
	soft_accum = minf(soft_accum + delta, SOFT_DT * 3.0)
	var steps := 0
	while soft_accum >= SOFT_DT and steps < 3:
		soft_accum -= SOFT_DT
		_soft_step(SOFT_DT)
		steps += 1


func _soft_step(dt: float) -> void:
	var n: int = lattice_nodes.size()
	if n == 0 or n != soft_rest.size() or lattice_rods.size() != soft_rod_rest.size():
		return
	var grav: float = float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)) \
		* gravity_scale * soft_load_scale
	var gdt: Vector2 = Vector2(0.0, grav).rotated(-rotation) * dt * dt
	var damp: float = exp(-linear_damp * dt)
	for i in range(n):
		if soft_pin[i] == 1:
			soft_prev[i] = lattice_nodes[i]
			continue
		var cur: Vector2 = lattice_nodes[i]
		var vel: Vector2 = (cur - soft_prev[i]) * damp
		soft_prev[i] = cur
		lattice_nodes[i] = cur + vel + gdt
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
	queue_redraw()


func _update_collision_polygon() -> void:
	var nb: int = soft_boundary_ids.size()
	if nb == 0 or nb != soft_boundary_rest.size():
		return
	var poly := PackedVector2Array()
	poly.resize(nb)
	for i in range(nb):
		var ni: int = soft_boundary_ids[i]
		if ni < 0 or ni >= lattice_nodes.size():
			return
		poly[i] = lattice_nodes[ni]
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


func _draw() -> void:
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
