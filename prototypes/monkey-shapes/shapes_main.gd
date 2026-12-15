# Monkey Shapes prototype (throwaway)
# 猴块 = 单位正方形拼成的俄罗斯方块形状；挂点 = 方块边的中点
extends Node2D

const U := 80.0
const SLOT_RADIUS := 24.0
const SNAP_RADIUS := 64.0
const BODY_SNAP_BRANCH := 170.0
const BODY_SNAP_MONKEY := 220.0
const SLOT_Y := 780.0
const TRAY_Y := 1580.0
const FLOOR_Y := 1700.0
const MOON_POS := Vector2(880, 240)

const SHAPES := [
	{"id": "I", "name": "长条", "color": Color("#f0bf5a"),
		"cells": [Vector2i(0, -2), Vector2i(0, -1), Vector2i(0, 0), Vector2i(0, 1)]},
	{"id": "L", "name": "弯钩", "color": Color("#9f8bf0"),
		"cells": [Vector2i(0, -1), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]},
	{"id": "T", "name": "宽条", "color": Color("#e37f5a"),
		"cells": [Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]},
	{"id": "X", "name": "十字", "color": Color("#78b4e0"),
		"cells": [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]},
	{"id": "W", "name": "双尾", "color": Color("#7fbf6f"),
		"cells": [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(0, 0), Vector2i(1, 0)]},
]

const PIECE_SCRIPT := preload("res://prototypes/monkey-shapes/shapes_piece.gd")
const PieceLatticeLib := preload("res://prototypes/monkey-shapes/piece_lattice.gd")

var pieces: Array = []
var slots: Array = []
var joints: Array = []
var connections_info: Array = []
var connections := 0
var won := false
var debug_truss := false
var dragging: RigidBody2D = null
var drag_offset := Vector2.ZERO


func _ready() -> void:
	if "--stress-demo" in OS.get_cmdline_args() or "--frame-demo" in OS.get_cmdline_args():
		_demo_attach.call_deferred()
	_build_ground()
	_build_slots()
	_build_pieces()
	if "--stress-demo" in OS.get_cmdline_args() or "--frame-demo" in OS.get_cmdline_args():
		debug_truss = true
		for p in pieces:
			p.show_truss = true
	queue_redraw()


func _build_ground() -> void:
	var ground := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(1400, 40)
	shape.shape = rect
	ground.position = Vector2(540, FLOOR_Y + 20.0)
	ground.add_child(shape)
	add_child(ground)


func _build_slots() -> void:
	for x in [540.0, 600.0, 660.0, 720.0, 780.0, 260.0, 900.0]:
		var body := StaticBody2D.new()
		body.collision_layer = 0
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 12.0
		shape.shape = circle
		body.position = Vector2(x, SLOT_Y)
		body.add_child(shape)
		add_child(body)
		slots.append({"node": body, "pos": body.position, "used": false})
	queue_redraw()


func _build_pieces() -> void:
	var xs := []
	var cursor := 16.0
	for def in SHAPES:
		var p: RigidBody2D = PIECE_SCRIPT.new()
		add_child(p)
		p.setup(def)
		p.position = Vector2(cursor + p.bounds_width() * 0.5, TRAY_Y)
		xs.append(p.position.x)
		cursor += p.bounds_width() + 8.0
		pieces.append(p)


func _draw() -> void:
	draw_rect(Rect2(80, SLOT_Y - 6, 920, 12), Color("#6b4a2b"))
	draw_rect(Rect2(80, SLOT_Y + 6, 920, 10), Color("#4e3620"))
	for s in slots:
		var c := Color("#6b7280") if s["used"] else Color("#d9c27a")
		draw_arc(s["pos"], SLOT_RADIUS, 0.0, TAU, 64, c, 6.0)
		draw_circle(s["pos"], 6.0, c)
	draw_circle(MOON_POS, 34.0, Color("#f2e7b0"))
	for j in joints:
		if j != null and is_instance_valid(j):
			draw_circle(j.global_position, 6.0, Color("#ffffff"))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(40, 50), "Monkey Shapes · 方格物理版", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)
	draw_string(font, Vector2(40, 90), "每只猴由 80px 单位方格组成；拖块 → 方块边上的挂点靠近树枝/猴子松手", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.7))
	draw_string(font, Vector2(40, 120), "连接 " + str(connections) + " · 拖动时 Q/E 旋转 · R 重开 · D 受力框架", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.7))
	if debug_truss:
		draw_string(font, Vector2(40, 150), "受力框架：绿=轻载 红=过载；只画在画面上，不参与物理", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#ffd166"))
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
	elif event is InputEventKey and event.pressed:
		if event.keycode == KEY_D:
			debug_truss = not debug_truss
			for p in pieces:
				p.show_truss = debug_truss
				p.queue_redraw()
			queue_redraw()
		elif event.keycode == KEY_R:
			get_tree().reload_current_scene()
		elif dragging != null and (event.keycode == KEY_Q or event.keycode == KEY_E):
			dragging.rotation += -PI / 2.0 if event.keycode == KEY_Q else PI / 2.0
			queue_redraw()


func _try_pick(mouse_pos: Vector2) -> void:
	for p in pieces:
		if p.has_meta("joint"):
			continue
		if p.contains_local(p.to_local(mouse_pos)):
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
	var best := _best_snap(p, piece_pos, SNAP_RADIUS)
	if best.is_empty():
		best = _best_snap(p, piece_pos, BODY_SNAP_BRANCH)
	if best.is_empty():
		best = _best_snap(p, piece_pos, BODY_SNAP_MONKEY)
	if best.is_empty():
		p.freeze = false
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
				# 两个挂点的朝向必须相对（面对面），否则两块身体会挤在同一侧
				var na: Vector2 = a["normal"].rotated(p.rotation)
				var nb: Vector2 = b["normal"].rotated(q.rotation)
				if na.dot(nb) > -0.2:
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
	p.angular_velocity = 0.02
	p.freeze = false
	p.sleeping = false
	p.can_sleep = false
	var anchor: Dictionary = best["anchor"]
	anchor["used"] = true
	var joint := PinJoint2D.new()
	joint.softness = 0.0
	joint.disable_collision = false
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
	var rec := {"a": p, "a_idx": p.anchors.find(anchor), "b_kind": best["target_kind"]}
	if best["target_kind"] == "slot":
		rec["b"] = null
		rec["b_idx"] = -1
	else:
		rec["b"] = best["target"]
		rec["b_idx"] = best["target"].anchors.find(best["target_anchor"])
	connections_info.append(rec)
	connections += 1
	_recompute_stress()
	queue_redraw()


const CELL_CAPACITY := 4.0

@export var lod_max := 2          # 挂点附近细分数（2 的幂）
@export var lod_falloff := 2      # 密度衰减圈数
@export var coarse_at_anchor := false   # 每格最多承几个格子的重量；调它=调杆厚


func _anchor_cell(p: RigidBody2D, off: Vector2) -> Vector2i:
	var best: Vector2i = Vector2i.ZERO
	var bd := 1e9
	for c in p.cells:
		var d: float = Vector2(c.x, c.y).distance_squared_to(off / U)
		if d < bd:
			bd = d
			best = c
	return best


func _piece_weight(p: RigidBody2D, memo: Dictionary) -> float:
	if memo.has(p):
		return memo[p]
	var w := float(p.cells.size())
	for r in connections_info:
		if r["b_kind"] != "piece":
			continue
		var child = null
		if r["a"] == p:
			child = r["b"]
		elif r["b"] == p:
			child = r["a"]
		if child == null:
			continue
		if _parent_of(child) == p:
			w += _piece_weight(child, memo)
	memo[p] = w
	return w


func _parent_of(p: RigidBody2D):
	for r in connections_info:
		if r["b_kind"] != "piece":
			continue
		if r["a"] == p:
			return r["b"]   # 近似：先连上的当父
	return null


func _recompute_stress() -> void:
	# 从树枝上的块出发，按连接关系建树
	var parent := {}
	var queue: Array = []
	for r in connections_info:
		if r["b_kind"] == "slot":
			parent[r["a"]] = {"p": null, "anchor": r["a_idx"]}
			queue.append(r["a"])
	var guard := 0
	while not queue.is_empty() and guard < 64:
		guard += 1
		var p = queue.pop_front()
		for r in connections_info:
			if r["b_kind"] != "piece":
				continue
			var other = null
			var other_idx := -1
			if r["a"] == p:
				other = r["b"]
				other_idx = r["a_idx"]   # 连接落在 p 这一侧的挂点
			elif r["b"] == p:
				other = r["a"]
				other_idx = r["b_idx"]   # 连接落在 p 这一侧的挂点
			if other == null or parent.has(other):
				continue
			parent[other] = {"p": p, "anchor": other_idx}
			queue.append(other)

	var memo: Dictionary = {}
	var structure_max := 0.0
	for p in pieces:
		if not parent.has(p):
			p.set_stress({}, 0.0)
			continue
		var sup_off: Vector2 = p.anchors[parent[p]["anchor"]]["off"]
		var sup_cell := _anchor_cell(p, sup_off)
		var dist := {sup_cell: 0}
		var q2: Array = [sup_cell]
		while not q2.is_empty():
			var c: Vector2i = q2.pop_front()
			for n in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var o: Vector2i = c + n
				if p.cells.has(o) and not dist.has(o):
					dist[o] = int(dist[c]) + 1
					q2.append(o)
		# 用桁架 FEM 算这块的应力：固定挂点，施加自重 + 下方子块重量
		var loads: Array = []
		for r in connections_info:
			if r["b_kind"] != "piece":
				continue
			var child = null
			var child_idx := -1
			if r["a"] == p:
				child = r["b"]
				child_idx = r["a_idx"]   # 子块挂在 p 的这个锚点上
			elif r["b"] == p:
				child = r["a"]
				child_idx = r["b_idx"]
			if child == null or parent.get(child, {}).get("p") != p:
				continue
			loads.append({
				"off": p.anchors[child_idx]["off"],
				"weight": _piece_weight(child, memo),
			})
		var fem: Dictionary = PieceLatticeLib.build(
			p.cells, sup_off, loads, lod_max, lod_falloff, coarse_at_anchor
		)
		p.set_lattice(fem["nodes"], fem["rods"], fem["rod_ratio"])
		var ratios: Dictionary = fem["cell_ratio"]
		var st: Dictionary = {}
		for c in p.cells:
			st[c] = ratios.get(c, 0.0)
		structure_max = maxf(structure_max, float(fem["max_ratio"]))
		p.set_stress(st, fem["max_ratio"])
	for p in pieces:
		p.set_global_stress(structure_max)


func _overlaps(p: RigidBody2D, cand: Vector2, other: RigidBody2D = null) -> bool:
	var mine: Array = p.cell_rects(cand)
	for q in pieces:
		if q == p or q == other:
			continue
		for r1 in mine:
			var ra: Rect2 = r1
			for r2 in q.cell_rects(q.position):
				var rb: Rect2 = r2
				var inter: Rect2 = ra.intersection(rb)
				if inter.size.x * inter.size.y > U * U * 0.5:
					return true
	return false


func debug_state() -> Dictionary:
	return {"connections": connections, "won": won, "joints": joints.size(), "pieces": pieces.size()}


func _demo_attach() -> void:
	var t: RigidBody2D = pieces[2]
	var a: Dictionary = t.anchors[0]
	var slot: Dictionary = slots[1]
	var best := {"anchor": a, "target": slot["node"], "target_kind": "slot",
		"pos": slot["pos"], "piece_pos": slot["pos"] - a["off"]}
	await get_tree().physics_frame
	_attach(t, best)
	if "--frame-demo" in OS.get_cmdline_args():
		return
	await get_tree().create_timer(1.5).timeout
	var i: RigidBody2D = pieces[0]
	var foot := {}
	for an in t.anchors:
		if an["normal"].y < -0.5:
			foot = an
	var ia: Dictionary = i.anchors[0]
	var world: Vector2 = t.anchor_world(foot)
	var best2 := {"anchor": ia, "target": t, "target_kind": "piece", "target_anchor": foot,
		"pos": world, "piece_pos": world - ia["off"]}
	_attach(i, best2)
	await get_tree().create_timer(1.0).timeout
	print("DEMO STATE ", debug_state(), " pos=", pieces[0].position, " ", pieces[2].position)
