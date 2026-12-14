# Monkey Shapes prototype (throwaway)
# 验证问题：多锚点“拼块猴”（手/脚/尾）互相咬合挂树，比单点珠子串更好玩吗？
extends Node2D

const Piece := preload("res://prototypes/monkey-shapes/shapes_piece.gd")

const TYPE_HAND := 0
const TYPE_FOOT := 1
const TYPE_TAIL := 2

const SNAP_RADIUS := 48.0
const MOON_RADIUS := 96.0

var pieces: Array = []
var slots: Array = []  # [{pos: Vector2, used: bool}]
var links: Array = []  # [{a: Node2D, ao: Vector2, b: Vector2}]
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
		if event.pressed:
			_try_pick(event.position)
		else:
			_try_drop(event.position)
	elif event is InputEventMouseMotion and dragging != null:
		dragging.position = event.position + drag_offset
		queue_redraw()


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
	links.append({"a": p, "ao": best["anchor"]["off"], "b": best["target_pos"]})
	_check_win()
	queue_redraw()
	_update_label()


func _best_snap(p: Node2D, pos: Vector2) -> Dictionary:
	var best := {}
	var best_d := SNAP_RADIUS
	var piece_pos := pos + drag_offset
	for a in p.free_anchors():
		var anchor_world: Vector2 = piece_pos + a["off"]
		for s in slots:
			if s["used"]:
				continue
			if not _slot_accepts(a["type"]):
				continue
			var d: float = anchor_world.distance_to(s["pos"])
			if d < best_d:
				best_d = d
				best = {"anchor": a, "target": s, "target_kind": "slot", "target_pos": s["pos"], "piece_pos": s["pos"] - a["off"]}
		for q in pieces:
			if q == p:
				continue
			for b in q.free_anchors():
				if not _anchors_match(a["type"], b["type"]):
					continue
				var wb: Vector2 = q.position + b["off"]
				var d2: float = anchor_world.distance_to(wb)
				if d2 < best_d:
					best_d = d2
					best = {"anchor": a, "target": b, "target_kind": "anchor", "target_pos": wb, "piece_pos": wb - a["off"]}
	return best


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
	# 托盘
	draw_rect(Rect2(60, 1500, 960, 200), Color(0, 0, 0, 0.18))
	for l in links:
		draw_line(l["a"].position + l["ao"], l["b"], Color("#f0d9a6"), 3.0)
	if dragging != null:
		for a in dragging.free_anchors():
			draw_arc(dragging.anchor_world(a), SNAP_RADIUS, 0.0, TAU, 24, Color(1, 1, 1, 0.35), 2.0)
