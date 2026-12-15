# Monkey Shapes prototype (throwaway)
# 验证问题：多锚点“拼块猴”（手/脚/尾）互相咬合挂树，比单点珠子串更好玩吗？
extends Node2D

const Piece := preload("res://prototypes/monkey-shapes/shapes_piece.gd")

const TYPE_HAND := 0
const TYPE_FOOT := 1
const TYPE_TAIL := 2

const SNAP_RADIUS := 64.0
const FLOOR_Y := 1700.0
const GRAV := 1400.0
const INERTIA := 12000.0
const MOON_RADIUS := 96.0

var pieces: Array = []
var slots: Array = []  # [{pos: Vector2, used: bool}]
var links: Array = []  # [{a, ao, b, target_piece}]
var dragging: Node2D = null
var drag_offset := Vector2.ZERO
var connections := 0
var won := false
var moon_pos := Vector2(620, 250)
var status_label: Label


func _ready() -> void:
	_build_ui()
	_restart()


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	status_label = Label.new()
	status_label.position = Vector2(40, 30)
	status_label.add_theme_font_size_override("font_size", 34)
	status_label.add_theme_color_override("font_color", Color("#f5e6c8"))
	layer.add_child(status_label)
	var hint := Label.new()
	hint.position = Vector2(40, 70)
	hint.text = "拖动手脚尾巴对准锚点；R 重开"
	hint.add_theme_font_size_override("font_size", 22)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	layer.add_child(hint)


func _restart() -> void:
	for c in get_children():
		if not (c is CanvasLayer):
			c.queue_free()
	pieces.clear()
	slots.clear()
	links.clear()
	connections = 0
	won = false
	dragging = null
	for x in [340.0, 480.0, 620.0, 760.0, 900.0]:
		slots.append({"pos": Vector2(x, 780), "used": false})
	var defs := _shape_defs()
	for i in range(defs.size()):
		var p = Piece.new()
		p.setup(defs[i])
		add_child(p)
		p.position = Vector2(180.0 + float(i) * 190.0, 1580.0)
		pieces.append(p)
	queue_redraw()
	_update_label()


func _shape_defs() -> Array:
	return [
		{
			"id": "I", "name": "长条", "color": Color("#d98b5f"),
			"polygon": PackedVector2Array([Vector2(-45, -135), Vector2(45, -135), Vector2(45, 135), Vector2(-45, 135)]),
			"anchors": [{"off": Vector2(0, -135), "type": TYPE_HAND}, {"off": Vector2(0, 135), "type": TYPE_FOOT}],
		},
		{
			"id": "L", "name": "L 型", "color": Color("#e0a35c"),
			"polygon": PackedVector2Array([
				Vector2(-45, -135), Vector2(45, -135), Vector2(45, 45),
				Vector2(135, 45), Vector2(135, 135), Vector2(-45, 135),
			]),
			"anchors": [
				{"off": Vector2(0, -135), "type": TYPE_HAND},
				{"off": Vector2(135, 135), "type": TYPE_FOOT},
				{"off": Vector2(-45, 135), "type": TYPE_TAIL},
			],
		},
		{
			"id": "T", "name": "T 型", "color": Color("#c98fa8"),
			"polygon": PackedVector2Array([
				Vector2(-135, -45), Vector2(135, -45), Vector2(135, 45), Vector2(45, 45),
				Vector2(45, 135), Vector2(-45, 135), Vector2(-45, 45), Vector2(-135, 45),
			]),
			"anchors": [
				{"off": Vector2(-135, 0), "type": TYPE_HAND},
				{"off": Vector2(135, 0), "type": TYPE_HAND},
				{"off": Vector2(0, 135), "type": TYPE_FOOT},
				{"off": Vector2(0, -45), "type": TYPE_TAIL},
			],
		},
		{
			"id": "P", "name": "十字", "color": Color("#9bbf7a"),
			"polygon": PackedVector2Array([
				Vector2(-45, -135), Vector2(45, -135), Vector2(45, -45), Vector2(135, -45),
				Vector2(135, 45), Vector2(45, 45), Vector2(45, 135), Vector2(-45, 135),
				Vector2(-45, 45), Vector2(-135, 45), Vector2(-135, -45), Vector2(-45, -45),
			]),
			"anchors": [
				{"off": Vector2(-135, 0), "type": TYPE_HAND},
				{"off": Vector2(135, 0), "type": TYPE_HAND},
				{"off": Vector2(0, -135), "type": TYPE_HAND},
				{"off": Vector2(0, 135), "type": TYPE_FOOT},
			],
		},
		{
			"id": "W", "name": "双尾", "color": Color("#8f9fd8"),
			"polygon": PackedVector2Array([Vector2(-135, -45), Vector2(135, -45), Vector2(135, 45), Vector2(-135, 45)]),
			"anchors": [
				{"off": Vector2(-135, 0), "type": TYPE_HAND},
				{"off": Vector2(135, 0), "type": TYPE_HAND},
				{"off": Vector2(-45, 45), "type": TYPE_TAIL},
				{"off": Vector2(45, 45), "type": TYPE_TAIL},
			],
		},
	]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		_restart()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var m := get_global_mouse_position()
		if event.pressed:
			_try_pick(m)
		else:
			_try_drop(m)
	elif event is InputEventMouseMotion and dragging != null:
		dragging.position = get_global_mouse_position() + drag_offset
		queue_redraw()


func _process(delta: float) -> void:
	if won:
		return
	for p in pieces:
		if p == dragging:
			continue
		var conns := []
		for l in links:
			if l["a"] == p or l["target_piece"] == p:
				conns.append(l)
		if conns.is_empty():
			# 未挂上的块受重力落到地面
			if p.position.y < FLOOR_Y:
				p.position.y = minf(p.position.y + 1400.0 * delta, FLOOR_Y)
				p.rotation = lerp_angle(p.rotation, 0.0, 6.0 * delta)
		elif conns.size() == 1:
			var l: Dictionary = conns[0]
			var pivot: Vector2
			var hanging := false
			if l["a"] == p:
				pivot = p.anchor_world({"off": l["ao"]})
				hanging = l["target_piece"] != null
			else:
				pivot = l["b"]
				hanging = true
			if hanging:
				# 单锚点悬挂：绕锚点像钟摆一样转到“朝下”
				var c: Vector2 = _centroid(p.polygon)
				var r: Vector2 = p.position + c.rotated(p.rotation) - pivot
				if r.length() > 2.0:
					# 绕锚点的角加速度由质心位置决定：质量偏向哪边就朝哪边垂
					var w: float = p.get_meta("ang_vel", 0.0)
					w += (r.x * GRAV) / INERTIA * delta
					w *= exp(-1.4 * delta)
					p.set_meta("ang_vel", w)
					var d := w * delta
					p.position = pivot + (p.position - pivot).rotated(d)
					p.rotation += d


func piece_at(pos: Vector2) -> Node2D:
	for i in range(pieces.size() - 1, -1, -1):
		var p: Node2D = pieces[i]
		if Geometry2D.is_point_in_polygon(pos - p.position, p.polygon):
			return p
	return null


func _try_pick(pos: Vector2) -> void:
	if won:
		return
	var p := piece_at(pos)
	if p == null:
		return
	dragging = p
	drag_offset = p.position - pos
	move_child(p, get_child_count() - 1)


func _try_drop(pos: Vector2) -> void:
	if dragging == null or won:
		dragging = null
		return
	var p := dragging
	dragging = null
	var best := _best_snap(p, pos)
	if best.is_empty():
		_update_label()
		return
	p.position = best["piece_pos"]
	best["anchor"]["used"] = true
	if best["target_kind"] == "slot":
		best["target"]["used"] = true
	else:
		best["target"]["used"] = true
	connections += 1
	links.append({"a": p, "ao": best["anchor"]["off"], "b": best["target_pos"], "target_piece": best.get("target_piece", null)})
	_recompute_loads()
	_check_win()
	queue_redraw()
	_update_label()


func _best_snap(p: Node2D, pos: Vector2) -> Dictionary:
	var best := {}
	var best_d := SNAP_RADIUS
	var piece_pos := pos + drag_offset
	for a in p.free_anchors():
		var anchor_world: Vector2 = piece_pos + a["off"].rotated(p.rotation)
		for s in slots:
			if s["used"]:
				continue
			if not _slot_accepts(a["type"]):
				continue
			var d: float = anchor_world.distance_to(s["pos"])
			if d < best_d and not _overlaps(p, s["pos"] - a["off"]):
				best_d = d
				best = {"anchor": a, "target": s, "target_kind": "slot", "target_pos": s["pos"], "piece_pos": s["pos"] - a["off"]}
		for q in pieces:
			if q == p:
				continue
			for b in q.free_anchors():
				if not _anchors_match(a["type"], b["type"]):
					continue
				var wb: Vector2 = q.anchor_world(b)
				var d2: float = anchor_world.distance_to(wb)
				if d2 < best_d and not _overlaps(p, wb - a["off"], q):
					best_d = d2
					best = {"anchor": a, "target": b, "target_kind": "anchor", "target_pos": wb, "piece_pos": wb - a["off"], "target_piece": q}
	return best


func _overlaps(p: Node2D, new_pos: Vector2, ignore: Node2D = null) -> bool:
	var moved := PackedVector2Array()
	for v in p.polygon:
		moved.append(v + new_pos)
	for q in pieces:
		if q == p or q == ignore:
			continue
		var other := PackedVector2Array()
		for v in q.polygon:
			other.append(v + q.position)
		var inter := Geometry2D.intersect_polygons(moved, other)
		var area := 0.0
		for poly in inter:
			area += _poly_area(poly)
		if area > 600.0:
			return true
	return false


func _centroid(poly: PackedVector2Array) -> Vector2:
	var area := 0.0
	var c := Vector2.ZERO
	for i in range(poly.size()):
		var j := (i + 1) % poly.size()
		var cross := poly[i].x * poly[j].y - poly[j].x * poly[i].y
		area += cross
		c += (poly[i] + poly[j]) * cross
	if absf(area) < 1e-6:
		return Vector2.ZERO
	return c / (3.0 * area)


func _poly_area(poly: PackedVector2Array) -> float:
	var a := 0.0
	for i in range(poly.size()):
		var j := (i + 1) % poly.size()
		a += poly[i].x * poly[j].y - poly[j].x * poly[i].y
	return absf(a) * 0.5


func _recompute_loads() -> void:
	# 简化承重：从挂在枝上的块开始，统计每个连接下方挂了几块；超过 2 块就把承接那块掰弯
	var adj := {}
	for l in links:
		if l["target_piece"] == null:
			continue
		var a: Node2D = l["a"]
		var b: Node2D = l["target_piece"]
		adj.get_or_add(a, []).append(b)
		adj.get_or_add(b, []).append(a)
	for p in pieces:
		p.rotation = 0.0
	var seen := {}
	var queue: Array = []
	for l in links:
		if l["target_piece"] != null and l["a"] not in seen:
			# 与枝相连的块作为支撑方
			var vs = l["a"]
			var has_slot := false
			for l2 in links:
				if l2["a"] == vs and l2["target_piece"] == null:
					has_slot = true
			if has_slot:
				seen[vs] = true
				queue.append(vs)
	while not queue.is_empty():
		var v = queue.pop_front()
		for w in adj.get(v, []):
			if seen.has(w):
				continue
			seen[w] = v
			queue.append(w)
	# 子树大小
	var size := {}
	for v in seen:
		size[v] = 1
	var order: Array = []
	for v in seen:
		order.append(v)
	order.sort_custom(func(a, b): return _depth(a, seen) > _depth(b, seen))
	for v in order:
		var par = seen[v]
		if par is Node2D and size.has(par):
			size[par] += size[v]
	for l in links:
		if l["target_piece"] == null:
			continue
		var hanging: Node2D = l["target_piece"]
		var support: Node2D = l["a"]
		var load: int = size.get(hanging, 1)
		if load > 2 and is_instance_valid(support):
			var tp: Vector2 = l.get("target_pos", l["b"])
			var dir := signf(tp.x - support.anchor_world({"off": l["ao"]}).x)
			support.rotation += dir * minf(0.35, 0.12 * float(load - 2))


func _depth(v, parents: Dictionary) -> int:
	var d := 0
	var cur = v
	while parents.get(cur) is Node2D:
		cur = parents[cur]
		d += 1
		if d > 50:
			break
	return d


func _slot_accepts(t: int) -> bool:
	return t == TYPE_FOOT or t == TYPE_TAIL


func _anchors_match(a: int, b: int) -> bool:
	if a == TYPE_HAND and b == TYPE_HAND:
		return true
	if a == TYPE_HAND and b == TYPE_TAIL:
		return true
	if a == TYPE_TAIL and b == TYPE_HAND:
		return true
	return false


func _check_win() -> void:
	for p in pieces:
		for a in p.anchors:
			if p.anchor_world(a).distance_to(moon_pos) <= MOON_RADIUS:
				won = true
				_update_label()
				return


func _update_label() -> void:
	if status_label == null:
		return
	var txt := "连接 %d  ·  剩余 %d 块" % [connections, pieces.size()]
	if won:
		txt = "够到月亮了！ R 重开"
	status_label.text = txt


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1080, 1920), Color("#26303d"))
	draw_circle(moon_pos, MOON_RADIUS, Color("#f3e2a8"))
	# 树枝
	draw_rect(Rect2(220, 770, 780, 22), Color("#6b4a34"))
	for s in slots:
		var c := Color("#e9c27a") if not s["used"] else Color("#6b7280")
		draw_circle(s["pos"], 14.0, c)
		draw_arc(s["pos"], 14.0, 0.0, TAU, 22, Color(0, 0, 0, 0.5), 2.0)
	# 地面
	draw_rect(Rect2(0, FLOOR_Y + 20, 1080, 220), Color(0, 0, 0, 0.22))
	# 托盘
	draw_rect(Rect2(60, 1500, 960, 200), Color(0, 0, 0, 0.18))
	for l in links:
		draw_line(l["a"].position + l["ao"], l["b"], Color("#f0d9a6"), 3.0)
	if dragging != null:
		for a in dragging.free_anchors():
			draw_arc(dragging.anchor_world(a), SNAP_RADIUS, 0.0, TAU, 24, Color(1, 1, 1, 0.35), 2.0)
		for s in slots:
			if not s["used"]:
				draw_arc(s["pos"], 30.0, 0.0, TAU, 18, Color(0.9, 0.8, 0.5, 0.5), 2.0)
		for q in pieces:
			if q == dragging:
				continue
			for b in q.free_anchors():
				draw_arc(q.anchor_world(b), 26.0, 0.0, TAU, 16, Color(0.92, 0.7, 0.85, 0.45), 2.0)
