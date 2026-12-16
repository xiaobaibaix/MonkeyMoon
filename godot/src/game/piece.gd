# Monkey Shapes prototype (throwaway)
# 每只猴 = 若干个“单位正方形”拼成（俄罗斯方块式），碰撞/外形都按格子
extends RigidBody2D

const U := 80.0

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
@export var 重力倍数 := 2.4
## 线性阻尼：越大平移越快停
@export var 线性阻尼 := 0.15
## 角阻尼：越大摆动越快停
@export var 角阻尼 := 3.2
## 摩擦：0 打滑，1 很涩
@export var 摩擦 := 1.0

@export_group("受力框架")

## 任一受力参数被改时发出；Board 收到后立刻重算（编辑器远程检查器里调参即时生效）。
signal params_changed
## 调试开关：显示内部三角杆网（只画，不参与物理）
@export var 显示杆网 := false:
	set(v):
		显示杆网 = v
		queue_redraw()
## 挂点密度：1/N 格（2=1/2 格，4=1/4 格，8=1/8 格；越大越细）
@export var 挂点密度: int = 4:
	set(v):
		挂点密度 = v
		params_changed.emit()
## 细网格向外衰减的圈数
@export var 衰减圈数: int = 2:
	set(v):
		衰减圈数 = v
		params_changed.emit()
## 挂点处改用粗网格（省杆，但峰值应力会被抹平）
@export var 挂点粗网格: bool = false:
	set(v):
		挂点粗网格 = v
		params_changed.emit()
## 杆的抗拉刚度 EA：越大越“硬”，受力越集中
@export var 抗拉刚度: float = 4000000.0:
	set(v):
		抗拉刚度 = v
		params_changed.emit()
## 平衡方程最多迭代多少次：越大越准、越慢
@export var 迭代次数: int = 200:
	set(v):
		迭代次数 = v
		params_changed.emit()
## 单根杆的屈服轴力：应力比 = 轴力 / 这个值，≥1 算过载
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
var stress: Dictionary = {}  # cell -> 0..1，虚拟杆网的受力
var max_stress := 0.0
var lattice_nodes: Array = []   # 桁架节点（本地像素）
var lattice_rods: Array = []    # [[i, j], ...]
var lattice_ratio: Array = []   # 每根杆的应力比


func _ready() -> void:
	if cells.is_empty():
		return
	color = tint
	_compute_anchors()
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


func _draw_truss(_t: float) -> void:
	# 塔吊式框架：格子的四个角是节点，边是杆，每格一条斜撑；
	# 挂点是边中点上的“吊耳节点”，用两根短杆接到该边的两个角，框架与外轮廓同尺寸。
	var segs: Array = []   # [{a: Vector2(格), b: Vector2(格), s: float, w: float}]
	var nodes: Array = []
	for c in cells:
		var cen := Vector2(c)
		var s: float = stress.get(c, 0.0)
		var cs := [cen + Vector2(-0.5, -0.5), cen + Vector2(0.5, -0.5),
			cen + Vector2(0.5, 0.5), cen + Vector2(-0.5, 0.5)]
		nodes.append_array(cs)
		for k in range(4):
			segs.append({"a": cs[k], "b": cs[(k + 1) % 4], "s": s, "w": 6.0})
		if (c.x + c.y) % 2 == 0:
			segs.append({"a": cs[0], "b": cs[2], "s": s, "w": 4.0})
		else:
			segs.append({"a": cs[1], "b": cs[3], "s": s, "w": 4.0})
	for a in anchors:
		var cen2 := _nearest_cell(a["off"])
		var s2: float = stress.get(cen2, 0.0)
		var n: Vector2 = a["normal"]
		var tan := Vector2(-n.y, n.x) * 0.5
		nodes.append(a["off"])
		segs.append({"a": a["off"], "b": a["off"] + tan, "s": s2, "w": 5.0})
		segs.append({"a": a["off"], "b": a["off"] - tan, "s": s2, "w": 5.0})
	for sg in segs:
		var s3: float = sg["s"]
		var col := Color("#58d68d").lerp(Color("#ff3b2f"), s3)
		draw_line(sg["a"] * U, sg["b"] * U, col, sg["w"])
	for p in nodes:
		var v: Vector2 = p
		draw_circle(v * U, 4.0, Color(0.05, 0.05, 0.06, 0.85))
	for a in anchors:
		var col2: Color = Color("#ffd166")
		if a["used"]:
			col2 = Color("#e6412e")
		draw_arc(a["off"] * U, 9.0, 0.0, TAU, 16, col2, 3.0)


func set_stress(st: Dictionary, mx: float) -> void:
	stress = st
	max_stress = mx
	queue_redraw()


func set_lattice(nodes: Array, rods: Array, ratio: Array) -> void:
	lattice_nodes = nodes
	lattice_rods = rods
	lattice_ratio = ratio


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
		var s: float = stress.get(c, 0.0)
		var r := Rect2(Vector2(c.x, c.y) * U - Vector2(U, U) * 0.5, Vector2(U, U))
		# 只有受压严重的格子才变红，其余保持本色
		var hot: float = clampf((s - 0.6) / 0.4, 0.0, 1.0)
		var fill := color.lerp(Color("#e6412e"), hot)
		draw_rect(r, Color(fill.r, fill.g, fill.b, 0.55))
		# 打开杆网时不再描格子边：否则“粗格线 + 桁架线”会叠成两版框线
		if not 显示杆网:
			draw_rect(r, fill.darkened(0.35), false, 2.0)
	# 桁架杆网只用于调试：默认不画，避免把压力配色误当“框架框线”
	if 显示杆网:
		for k in range(lattice_rods.size()):
			var e: Array = lattice_rods[k]
			var a: Vector2 = lattice_nodes[e[0]]
			var b: Vector2 = lattice_nodes[e[1]]
			var q: float = lattice_ratio[k] if k < lattice_ratio.size() else 0.0
			var hotq: float = clampf((q - 0.6) / 0.4, 0.0, 1.0)
			var col: Color = color.lerp(Color("#ff3b2f"), hotq)
			draw_line(a, b, col, 2.5 + hotq * 2.0)
	for a in anchors:
		var col: Color = TYPE_COLORS[a["type"]]
		if a["used"]:
			col = Color("#6b7280")
		draw_circle(a["off"], 10.0, col)
		draw_arc(a["off"], 10.0, 0.0, TAU, 18, Color(0, 0, 0, 0.7), 2.0)
	if 显示杆网:
		_draw_truss(0.0)
