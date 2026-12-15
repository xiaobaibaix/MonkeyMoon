# Monkey Frame prototype (throwaway): PBD 杆框架，两块用吊耳对接
extends Node2D

const U := 80.0
const ORIGIN := Vector2(270.0, 240.0)
const TCELLS := [Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]
const LCELLS := [Vector2i(0, -1), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]
const L_BASE := Vector2(0.0, 3.0)      # L 的上吊耳正好落在 T 的下吊耳上

var pos: Array = []
var prev: Array = []
var pinned: Array = []
var piece_of: Array = []
var index_at: Dictionary = {}
var rods: Array = []
var weld: Dictionary = {}
var anchor_i := -1
var bottom_lug := -1
var lug2 := -1

var stiff := 0.30
var delta_ratio := 0.10
var iterations := 8
var gravity := 1800.0


func _ready() -> void:
	for a in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if a.begins_with("--stiff="):
			stiff = float(a.split("=")[1])
	_build()
	_build_ui()
	queue_redraw()


func _key(p: Vector2) -> Vector2:
	return Vector2(snappedf(p.x, 0.001), snappedf(p.y, 0.001))


func _add_node(p: Vector2, tag: int) -> int:
	index_at[_key(p)] = pos.size()
	pos.append(ORIGIN + p * U)
	prev.append(ORIGIN + p * U)
	pinned.append(false)
	piece_of.append(tag)
	return pos.size() - 1


func _add_cells(cells: Array, base: Vector2, tag: int, seen: Dictionary) -> void:
	# 密度加倍：每个格拆成 2x2 个半格，挂点(边中点)就落在格点上
	for c in cells:
		for sx in [0.0, 0.5]:
			for sy in [0.0, 0.5]:
				var ctr := Vector2(c.x + sx - 0.25, c.y + sy - 0.25)
				var cs: Array = []
				for dx in [-0.25, 0.25]:
					for dy in [-0.25, 0.25]:
						var k := _key(Vector2(ctr.x + dx + base.x, ctr.y + dy + base.y))
						cs.append(k)
						if not index_at.has(k):
							_add_node(Vector2(ctr.x + dx + base.x, ctr.y + dy + base.y), tag)
				for pr in [[0, 1], [1, 3], [3, 2], [2, 0], [0, 3]]:
					var ka: Vector2 = cs[pr[0]]
					var kb: Vector2 = cs[pr[1]]
					var sk: String = str(ka) + "|" + str(kb) if str(ka) < str(kb) else str(kb) + "|" + str(ka)
					if seen.has(sk):
						continue
					seen[sk] = true
					rods.append({"a": index_at[ka], "b": index_at[kb], "rest": (pos[index_at[ka]] - pos[index_at[kb]]).length(), "w": 2.2})


func _build() -> void:
	var seen := {}
	_add_cells(TCELLS, Vector2.ZERO, 0, seen)
	_add_cells(LCELLS, L_BASE, 1, seen)
	# 上挂点：T 顶边的格点（密度加倍后它就是框架节点）
	anchor_i = index_at[_key(Vector2(0.0, -0.5))]
	pinned[anchor_i] = true
	# 下挂点：T 底边的格点
	bottom_lug = index_at[_key(Vector2(0.0, 1.5))]
	# L 顶边格点与 T 底边格点重合，零长度杆焊住（平移约束、转动自由）
	lug2 = index_at[_key(Vector2(0.0, 1.5 + 0.0))]
	weld = {"a": bottom_lug, "b": lug2, "rest": 0.0, "w": 5.0, "weld": true}
	if lug2 != bottom_lug:
		rods.append(weld)


func _physics_process(delta: float) -> void:
	var dt := delta
	var g := gravity * dt * dt
	for i in range(pos.size()):
		if pinned[i]:
			prev[i] = pos[i]
			continue
		var v: Vector2 = pos[i] - prev[i]
		v *= 0.995
		prev[i] = pos[i]
		pos[i] += v + Vector2(0.0, g)
	for _it in range(iterations):
		for r in rods:
			var ia: int = r["a"]
			var ib: int = r["b"]
			var d: Vector2 = pos[ib] - pos[ia]
			var dist: float = maxf(d.length(), 0.001)
			var rest: float = r["rest"]
			var diff := (dist - rest) / dist
			var k: float = 1.0 if r.get("weld", false) else stiff
			var corr := d * (diff * 0.5 * k)
			if not pinned[ia]:
				pos[ia] += corr
			if not pinned[ib]:
				pos[ib] -= corr
	queue_redraw()


func _stress(r: Dictionary) -> float:
	var d: float = (pos[r["a"]] - pos[r["b"]]).length()
	return absf(d - float(r["rest"])) / maxf(1.0, float(r["rest"]) * delta_ratio)


func _cell_poly(c: Vector2i, base: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for pr in [Vector2(-0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5), Vector2(0.5, -0.5)]:
		out.append(pos[index_at[_key(Vector2(c.x + pr.x + base.x, c.y + pr.y + base.y))]])
	return out


func _draw() -> void:
	for c in TCELLS:
		draw_colored_polygon(_cell_poly(c, Vector2.ZERO), Color(0.95, 0.75, 0.45, 0.16))
	for c in LCELLS:
		draw_colored_polygon(_cell_poly(c, L_BASE), Color(0.55, 0.75, 0.95, 0.16))
	for r in rods:
		if r.get("weld", false):
			draw_circle(pos[r["a"]], 6.0, Color("#ffd166"))
			continue
		var s: float = clampf(_stress(r), 0.0, 1.4)
		var col := Color("#7dff9a").lerp(Color("#ff3b2f"), clampf(s, 0.0, 1.0))
		draw_line(pos[r["a"]], pos[r["b"]], col, float(r["w"]))
	for i in range(pos.size()):
		draw_circle(pos[i], 4.0, Color(0.08, 0.08, 0.1, 0.9))
	draw_circle(pos[anchor_i], 8.0, Color("#ffd166"))


func _build_ui() -> void:
	var box := VBoxContainer.new()
	box.position = Vector2(20, 20)
	box.add_theme_constant_override("separation", 2)
	add_child(box)
	var l1 := Label.new(); l1.text = "刚度 %.2f" % stiff
	box.add_child(l1)
	var s1 := HSlider.new(); s1.min_value = 0.1; s1.max_value = 1.0; s1.value = stiff
	s1.custom_minimum_size = Vector2(240, 18)
	s1.value_changed.connect(func(v): stiff = v; l1.text = "刚度 %.2f" % stiff)
	box.add_child(s1)
	var l2 := Label.new(); l2.text = "伸缩范围 %.0f%%" % (delta_ratio * 100.0)
	box.add_child(l2)
	var s2 := HSlider.new(); s2.min_value = 2; s2.max_value = 40; s2.value = delta_ratio * 100.0
	s2.custom_minimum_size = Vector2(240, 18)
	s2.value_changed.connect(func(v): delta_ratio = v / 100.0; l2.text = "伸缩范围 %.0f%%" % (delta_ratio * 100.0))
	box.add_child(s2)
	var l3 := Label.new(); l3.text = "约束迭代 %d" % iterations
	box.add_child(l3)
	var s3 := HSlider.new(); s3.min_value = 2; s3.max_value = 24; s3.value = iterations
	s3.custom_minimum_size = Vector2(240, 18)
	s3.value_changed.connect(func(v): iterations = int(v); l3.text = "约束迭代 %d" % iterations)
	box.add_child(s3)


func debug_state() -> Dictionary:
	var mx := 0.0
	for r in rods:
		if not r.get("weld", false):
			mx = maxf(mx, _stress(r))
	var miny := 1e9
	var maxy := -1e9
	for p in pos:
		miny = minf(miny, p.y)
		maxy = maxf(maxy, p.y)
	return {"nodes": pos.size(), "rods": rods.size(), "max_stress": mx,
		"top": miny, "bottom": maxy, "anchor": pos[anchor_i],
		"weld_gap": (pos[weld["a"]] - pos[weld["b"]]).length()}
