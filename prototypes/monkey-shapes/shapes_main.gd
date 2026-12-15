# Monkey Shapes prototype (throwaway)
# 真物理版：每块 = RigidBody2D；挂上 = PinJoint2D（零软度，像怠速轴承）
extends Node2D

const SLOT_RADIUS := 24.0
const SNAP_RADIUS := 64.0
const BODY_SNAP_BRANCH := 170.0
const BODY_SNAP_MONKEY := 220.0
const SLOT_Y := 780.0
const TRAY_Y := 1580.0
const FLOOR_Y := 1700.0
const MOON_POS := Vector2(880, 240)
const COL_WIDTH := 1080.0

# type: 0 手 1 脚 2 尾
const SHAPES := [
	{"id": "I", "name": "长条", "color": Color("#f0bf5a"),
		"polygon": [Vector2(-135, -95), Vector2(135, -95), Vector2(135, 95), Vector2(-135, 95)],
		"anchors": [{"off": Vector2(0, -95), "type": 0}, {"off": Vector2(0, 95), "type": 1}]},
	{"id": "L", "name": "弯钩", "color": Color("#9f8bf0"),
		"polygon": [Vector2(-135, -95), Vector2(135, -95), Vector2(135, 95), Vector2(-135, 95), Vector2(-135, -135)],
		"anchors": [{"off": Vector2(0, -135), "type": 0}, {"off": Vector2(-135, 0), "type": 2}, {"off": Vector2(0, 95), "type": 1}]},
	{"id": "T", "name": "宽条", "color": Color("#e37f5a"),
		"polygon": [Vector2(-170, -95), Vector2(170, -95), Vector2(170, 95), Vector2(-170, 95)],
		"anchors": [{"off": Vector2(0, -95), "type": 0}, {"off": Vector2(-170, 0), "type": 2}, {"off": Vector2(170, 0), "type": 2}, {"off": Vector2(0, 95), "type": 1}]},
	{"id": "X", "name": "十字", "color": Color("#78b4e0"),
		"polygon": [Vector2(-40, -95), Vector2(40, -95), Vector2(40, -40), Vector2(95, -40), Vector2(95, 40), Vector2(40, 40), Vector2(40, 95), Vector2(-40, 95), Vector2(-40, 40), Vector2(-95, 40), Vector2(-95, -40), Vector2(-40, -40)],
		"anchors": [{"off": Vector2(0, -95), "type": 0}, {"off": Vector2(0, 95), "type": 1}, {"off": Vector2(-95, 0), "type": 2}, {"off": Vector2(95, 0), "type": 2}]},
	{"id": "W", "name": "双尾", "color": Color("#7fbf6f"),
		"polygon": [Vector2(-160, -95), Vector2(160, -95), Vector2(160, -25), Vector2(-15, -25), Vector2(-15, 95), Vector2(-160, 95)],
		"anchors": [{"off": Vector2(0, -95), "type": 0}, {"off": Vector2(-160, 0), "type": 2}, {"off": Vector2(-80, 95), "type": 1}, {"off": Vector2(160, -60), "type": 2}]},
]

const PIECE_SCRIPT := preload("res://prototypes/monkey-shapes/shapes_piece.gd")

var pieces: Array = []
var slots: Array = []
var joints: Array = []
var connections := 0
var won := false
var dragging: RigidBody2D = null
var drag_offset := Vector2.ZERO


func _ready() -> void:
	_build_ground()
	_build_slots()
	_build_pieces()
	queue_redraw()


func _build_ground() -> void:
	var ground := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(1400, 40)
	shape.shape = rect
	ground.position = Vector2(COL_WIDTH / 2.0, FLOOR_Y + 20.0)
	ground.add_child(shape)
	add_child(ground)


func _build_slots() -> void:
	var z := 0.0
	for x in [540.0, 600.0, 660.0, 720.0, 780.0, 260.0, 900.0]:
		var body := StaticBody2D.new()
		# 挂点只做关节锚，不参与碰撞，否则会“托住”方块不让它摆
		body.collision_layer = 0
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 12.0
		shape.shape = circle
		body.position = Vector2(x, SLOT_Y + z * 1.5)
		body.add_child(shape)
		add_child(body)
		slots.append({"node": body, "pos": body.position, "used": false, "type": 0})
		z += 1.0


const PIECE_SCALE := 0.62


func _scale_def(def: Dictionary) -> Dictionary:
	var poly := []
	for v in def["polygon"]:
		poly.append(v * PIECE_SCALE)
	var anchors := []
	for a in def["anchors"]:
		anchors.append({"off": a["off"] * PIECE_SCALE, "type": a["type"]})
	return {"id": def["id"], "name": def["name"], "color": def["color"], "polygon": poly, "anchors": anchors}


func _build_pieces() -> void:
	var scaled: Array = []
	for def in SHAPES:
		scaled.append(_scale_def(def))
	var xs := []
	var cursor := 50.0
	for def in scaled:
		var half := 0.0
		for v in def["polygon"]:
			half = max(half, abs(v.x))
		xs.append(cursor + half)
		cursor += half * 2.0 + 30.0
	for i in range(5):
		var p: RigidBody2D = PIECE_SCRIPT.new()
		p.position = Vector2(xs[i], TRAY_Y + (30.0 if i % 2 == 1 else 0.0))
		add_child(p)
		p.setup(scaled[i])
		pieces.append(p)


func _draw() -> void:
	draw_rect(Rect2(80, SLOT_Y - 6, 920, 12), Color("#6b4a2b"))
	draw_rect(Rect2(80, SLOT_Y + 6, 920, 10), Color("#4e3620"))
	for s in slots:
		var c := Color("#d9c27a") if not s["used"] else Color("#6b7280")
		draw_arc(s["pos"], SLOT_RADIUS, 0.0, TAU, 64, c, 6.0)
		draw_circle(s["pos"], 6.0, c)
	draw_circle(MOON_POS, 34.0, Color("#f2e7b0"))
	if dragging != null:
		draw_arc(dragging.position, SLOT_RADIUS, 0.0, TAU, 64, Color("#ffe9a3"), 4.0)
	for j in joints:
		if j != null:
			draw_circle(j.global_position, 6.0, Color("#ffffff"))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(40, 50), "Monkey Shapes · 物理版", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)
	draw_string(font, Vector2(40, 90), "拖块 → 锚点对准树枝/别的猴子松手 → 挂上，然后让重力自己摆", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.7))
	draw_string(font, Vector2(40, 120), "连接 " + str(connections) + " · R 重开", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.7))
	if won:
		draw_string(font, Vector2(240, 420), "WIN", HORIZONTAL_ALIGNMENT_LEFT, -1, 80, Color("#ffe9a3"))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if won:
				return
			_try_pick(event.position)
		else:
			_try_drop(event.position)
	elif event is InputEventMouseMotion and dragging != null:
		dragging.position = event.position + drag_offset
		queue_redraw()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_R:
		get_tree().reload_current_scene()


func _try_pick(mouse_pos: Vector2) -> void:
	for p in pieces:
		if p.get("joint") != null:
			continue
		if _covers(p, mouse_pos):
			dragging = p
			p.freeze = true
			p.freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
			p.linear_velocity = Vector2.ZERO
			drag_offset = p.position - mouse_pos
			queue_redraw()
			return


func _try_drop(mouse_pos: Vector2) -> void:
	var p: RigidBody2D = dragging
	dragging = null
	if p == null:
		return
	var piece_pos := p.position
	# 1) 锚点精确吸附
	var best := _best_snap(p, piece_pos, SNAP_RADIUS)
	# 2) 宽松：整块落在树枝/别的猴身上 → 就近锚点
	if best.is_empty():
		best = _best_snap(p, piece_pos, BODY_SNAP_BRANCH)
	if best.is_empty():
		best = _best_snap(p, piece_pos, BODY_SNAP_MONKEY)
	if best.is_empty():
		p.freeze = false  # 没挂上 → 掉落
		queue_redraw()
		return
	_attach(p, best)


func _best_snap(p: RigidBody2D, piece_pos: Vector2, radius: float) -> Dictionary:
	var best := {}
	var best_score := radius
	for s in slots:
		if s["used"]:
			continue
		for a in p.free_anchors():
			if a["type"] == 0:
				continue
			var cand: Vector2 = s["pos"] - a["off"].rotated(p.rotation)
			var disp: float = cand.distance_to(piece_pos)
			if disp < best_score and not _overlaps(p, cand):
				best_score = disp
				best = {"anchor": a, "target": s["node"], "target_kind": "slot", "pos": s["pos"], "piece_pos": cand}
	for q in pieces:
		if q == p:
			continue
		for a in p.free_anchors():
			for b in q.free_anchors():
				if a["type"] == 2 and b["type"] == 2:
					continue
				if a["type"] == 0 and b["type"] == 0:
					continue
				var wb: Vector2 = q.anchor_world(b)
				var cand2: Vector2 = wb - a["off"].rotated(p.rotation)
				var disp2: float = cand2.distance_to(piece_pos)
				if disp2 < best_score and not _overlaps(p, cand2, q):
					best_score = disp2
					best = {"anchor": a, "target": q, "target_kind": "piece", "target_anchor": b, "pos": wb, "piece_pos": cand2}
	return best


func _attach(p: RigidBody2D, best: Dictionary) -> void:
	p.position = best["piece_pos"]
	p.linear_velocity = Vector2.ZERO
	p.angular_velocity = 0.02  # 打破完美平衡，让它自己摆起来
	p.freeze = false
	p.sleeping = false
	p.can_sleep = false  # 挂着的东西要一直受重力/能摆，不能被物理引擎判定“睡着”
	var anchor: Dictionary = best["anchor"]
	anchor["used"] = true
	var joint := PinJoint2D.new()
	joint.softness = 0.0
	joint.disable_collision = false  # 关节两端仍然互相碰撞，防止穿模
	joint.position = best["pos"]
	add_child(joint)
	joint.node_a = joint.get_path_to(p)
	if best["target_kind"] == "slot":
		for s in slots:
			if s["node"] == best["target"]:
				s["used"] = true
				joint.node_b = joint.get_path_to(s["node"])
				break
	else:
		var b: Dictionary = best["target_anchor"]
		b["used"] = true
		joint.node_b = joint.get_path_to(best["target"])
	p.set_meta("joint", joint)
	joints.append(joint)
	connections += 1
	queue_redraw()
	_check_win()


func _check_win() -> void:
	if won:
		return
	for p in pieces:
		for a in p.free_anchors():
			if p.anchor_world(a).distance_to(MOON_POS) < 40.0:
				won = true
				get_tree().paused = false
				queue_redraw()
				return


func _covers(p: RigidBody2D, point: Vector2) -> bool:
	var local := p.to_local(point)
	# 凹形块（L/W/十字）中心可能不在多边形内，给一个中心附近容差
	if Geometry2D.is_point_in_polygon(local, p.polygon):
		return true
	return local.length() < 140.0 * PIECE_SCALE


func _overlaps(p: RigidBody2D, cand: Vector2, other: RigidBody2D = null) -> bool:
	var pts := PackedVector2Array()
	for v in p.polygon:
		pts.append(v + cand)
	for q in pieces:
		if q == p or q == other:
			continue
		var o := PackedVector2Array()
		for v in q.polygon:
			o.append(v + q.position)
		var area: Array = Geometry2D.intersect_polygons(pts, o)
		var total := 0.0
		for poly in area:
			total += abs(_poly_area(poly))
		if total > 600.0:
			return true
	return false


func _poly_area(points: PackedVector2Array) -> float:
	var a := 0.0
	for i in range(points.size()):
		var p1: Vector2 = points[i]
		var p2: Vector2 = points[(i + 1) % points.size()]
		a += p1.x * p2.y - p2.x * p1.y
	return a * 0.5


func debug_state() -> Dictionary:
	return {"connections": connections, "won": won, "joints": joints.size(), "pieces": pieces.size()}
