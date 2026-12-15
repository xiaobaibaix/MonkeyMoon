# Monkey Frame prototype (throwaway): PBD 杆框架（位置约束，稳定）
extends Node2D

const U := 80.0
const ORIGIN := Vector2(270.0, 240.0)
const ANCHOR := Vector2(0.0, -0.5)
const TCELLS := [Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]

var pos: Array = []          # Vector2
var prev: Array = []
var pinned: Array = []       # bool
var index_at: Dictionary = {}  # 格坐标 -> index
var rods: Array = []         # {a, b, rest}
var anchor_i := -1

var stiff := 0.30            # 约束修正系数：越大越硬
var delta_ratio := 0.18      # 可伸缩范围（相对杆长），用来换红色
var iterations := 8
var gravity := 1800.0

var s_stiff: HSlider
var s_delta: HSlider
var s_iter: HSlider


func _ready() -> void:
	for a in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if a.begins_with("--stiff="):
			stiff = float(a.split("=")[1])
		elif a.begins_with("--delta="):
			delta_ratio = float(a.split("=")[1])
	_build_piece()
	_build_ui()
	queue_redraw()


func _key(p: Vector2) -> Vector2:
	return Vector2(snappedf(p.x, 0.001), snappedf(p.y, 0.001))


func _add_node(p: Vector2) -> int:
	index_at[_key(p)] = pos.size()
	pos.append(ORIGIN + p * U)
	prev.append(ORIGIN + p * U)
	pinned.append(false)
	return pos.size() - 1


func _build_piece() -> void:
	for c in TCELLS:
		for dx in [-0.5, 0.5]:
			for dy in [-0.5, 0.5]:
				var k := _key(Vector2(c.x + dx, c.y + dy))
				if not index_at.has(k):
					_add_node(Vector2(c.x + dx, c.y + dy))
	var seen := {}
	for c in TCELLS:
		var cs := []
		for dx in [-0.5, 0.5]:
			for dy in [-0.5, 0.5]:
				cs.append(_key(Vector2(c.x + dx, c.y + dy)))
		for pr in [[0, 1], [1, 3], [3, 2], [2, 0], [0, 3], [1, 2]]:
			var ka: Vector2 = cs[pr[0]]
			var kb: Vector2 = cs[pr[1]]
			var sk: String = str(ka) + "|" + str(kb) if str(ka) < str(kb) else str(kb) + "|" + str(ka)
			if seen.has(sk):
				continue
			seen[sk] = true
			var ia: int = index_at[ka]
			var ib: int = index_at[kb]
			rods.append({"a": ia, "b": ib, "rest": (pos[ia] - pos[ib]).length()})
	# 吊耳节点 + 两根短杆
	anchor_i = _add_node(ANCHOR)
	pinned[anchor_i] = true
	for k2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5)]:
		var ki: int = index_at[_key(k2)]
		rods.append({"a": anchor_i, "b": ki, "rest": (pos[anchor_i] - pos[ki]).length()})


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
			var diff := (dist - float(r["rest"])) / dist
			var corr := d * (diff * 0.5 * stiff)
			if not pinned[ia]:
				pos[ia] += corr
			if not pinned[ib]:
				pos[ib] -= corr
	queue_redraw()


func _cell_poly(c: Vector2i) -> PackedVector2Array:
	var out := PackedVector2Array()
	for pr in [Vector2(-0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5), Vector2(0.5, -0.5)]:
		out.append(pos[index_at[_key(Vector2(c.x + pr.x, c.y + pr.y))]])
	return out


func stress_of(r: Dictionary) -> float:
	var d: float = (pos[r["a"]] - pos[r["b"]]).length()
	return absf(d - float(r["rest"])) / maxf(1.0, float(r["rest"]) * delta_ratio)


func _draw() -> void:
	for c in TCELLS:
		draw_colored_polygon(_cell_poly(c), Color(0.95, 0.75, 0.45, 0.16))
	for r in rods:
		var s: float = clampf(stress_of(r), 0.0, 1.4)
		var col := Color("#7dff9a").lerp(Color("#ff3b2f"), clampf(s, 0.0, 1.0))
		draw_line(pos[r["a"]], pos[r["b"]], col, 3.5)
	for i in range(pos.size()):
		draw_circle(pos[i], 4.0, Color(0.08, 0.08, 0.1, 0.9))
	draw_circle(pos[anchor_i], 8.0, Color("#ffd166"))
	draw_line(ORIGIN + Vector2(-170, ANCHOR.y * U), ORIGIN + Vector2(170, ANCHOR.y * U), Color("#6b4a2b"), 10.0)


func _build_ui() -> void:
	var box := VBoxContainer.new()
	box.position = Vector2(20, 20)
	box.add_theme_constant_override("separation", 4)
	add_child(box)
	var l1 := Label.new(); l1.text = "刚度 %.2f" % stiff
	box.add_child(l1)
	s_stiff = HSlider.new(); s_stiff.min_value = 0.1; s_stiff.max_value = 1.0; s_stiff.value = stiff
	s_stiff.custom_minimum_size = Vector2(240, 20)
	s_stiff.value_changed.connect(func(v): stiff = v; l1.text = "刚度 %.2f" % stiff)
	box.add_child(s_stiff)
	var l2 := Label.new(); l2.text = "伸缩范围 %.0f%%" % (delta_ratio * 100.0)
	box.add_child(l2)
	s_delta = HSlider.new(); s_delta.min_value = 2; s_delta.max_value = 40; s_delta.value = delta_ratio * 100.0
	s_delta.custom_minimum_size = Vector2(240, 20)
	s_delta.value_changed.connect(func(v): delta_ratio = v / 100.0; l2.text = "伸缩范围 %.0f%%" % (delta_ratio * 100.0))
	box.add_child(s_delta)
	var l3 := Label.new(); l3.text = "约束迭代 %d" % iterations
	box.add_child(l3)
	s_iter = HSlider.new(); s_iter.min_value = 2; s_iter.max_value = 24; s_iter.value = iterations
	s_iter.custom_minimum_size = Vector2(240, 20)
	s_iter.value_changed.connect(func(v): iterations = int(v); l3.text = "约束迭代 %d" % iterations)
	box.add_child(s_iter)


func debug_state() -> Dictionary:
	var mx := 0.0
	for r in rods:
		mx = maxf(mx, stress_of(r))
	var miny := 1e9
	var maxy := -1e9
	for p in pos:
		miny = minf(miny, p.y)
		maxy = maxf(maxy, p.y)
	return {"nodes": pos.size(), "rods": rods.size(), "max_stress": mx,
		"top": miny, "bottom": maxy, "anchor": pos[anchor_i]}
