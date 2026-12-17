# Monkey Shapes prototype (throwaway)
# 猴块 = 单位正方形拼成的俄罗斯方块形状；挂点 = 方块边的中点
extends Node2D

const U := 80.0

## 挂点吸附半径（像素）：松手时锚点离树枝挂点这么近就吸上
@export var 吸附半径 := 64.0
## 贴到树枝杆身的吸附半径（像素）
@export var 树枝吸附半径 := 170.0
## 贴到另一只猴子身上的吸附半径（像素）
@export var 猴子吸附半径 := 220.0

const PieceLatticeLib := preload("res://src/game/lattice.gd")

var pieces: Array = []
var slots: Array = []
var joints: Array = []
var connections_info: Array = []
var connections := 0
var won := false
@export_group("调试")
## 显示所有猴子的内部杆网；在编辑器“远程”检查器里开关（手机上不依赖按键）
@export var 显示受力框架 := false:
	set(v):
		显示受力框架 = v
		if has_node("Pieces"):
			for p in $Pieces.get_children():
				if p is RigidBody2D and p.get("显示杆网") != null:
					p.显示杆网 = v
var dragging: RigidBody2D = null
var drag_offset := Vector2.ZERO


func _ready() -> void:
	slots.clear()
	for node in $Slots.get_children():
		if node is StaticBody2D:
			slots.append({"node": node, "pos": node.position, "used": false})
	pieces = []
	for node in $Pieces.get_children():
		if node is RigidBody2D:
			pieces.append(node)
			node.params_changed.connect(_recompute_stress)
	_update_status()
	var args := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	_recompute_stress.call_deferred()
	if "--stress-demo" in args or "--frame-demo" in args:
		显示受力框架 = true
		_demo_attach.call_deferred()
	queue_redraw()


func _update_status() -> void:
	var label: Label = $UI/Status
	if label != null:
		label.text = "连接 %d · 拖动时 Q/E 旋转 · R 重开" % connections


func _draw() -> void:
	# 关节白点画在“块自己锚点的世界坐标”上，而不是画在 PinJoint2D 节点位置：
	# 两个刚体相连时它们的铰点是会跟着摇摆走的，节点本身停在落点不动，直接画节点就会留下
	# 一串和块脱开的幽灵白点。
	for rec in connections_info:
		var a: RigidBody2D = rec["a"]
		if a == null or not is_instance_valid(a):
			continue
		var idx: int = rec["a_idx"]
		if idx < 0 or idx >= a.anchors.size():
			continue
		draw_circle(a.to_global(a.anchors[idx]["off"]), 6.0, Color("#ffffff"))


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
		if event.keycode == KEY_R:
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
	var best := _best_snap(p, piece_pos, 吸附半径)
	if best.is_empty():
		best = _best_snap(p, piece_pos, 树枝吸附半径)
	if best.is_empty():
		best = _best_snap(p, piece_pos, 猴子吸附半径)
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
	p.can_sleep = true
	if best["target_kind"] == "piece":
		best["target"].sleeping = false
	var anchor: Dictionary = best["anchor"]
	anchor["used"] = true
	var joint := PinJoint2D.new()
	joint.softness = 0.0
	# 保持碰撞：相连块也必须互相顶住，否则会像“没有碰撞”一样互相穿插
	joint.disable_collision = false
	joint.position = best["pos"]
	add_child(joint)
	joint.node_a = joint.get_path_to(p)
	if best["target_kind"] == "slot":
		for s in slots:
			if s["node"] == best["target"]:
				s["used"] = true
				var snode: StaticBody2D = s["node"]
				snode.set("used", true)
				snode.queue_redraw()
				joint.node_b = joint.get_path_to(snode)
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
	_update_status()
	_mark_stress_ancestors(p)
	queue_redraw()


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


func _physics_process(_delta: float) -> void:
	_stress_tick()
	# 铰链结构不会自己睡：慢到一定程度后主动让它睡，止住残余抖动；拖动/连接时会被唤醒
	for p in pieces:
		if p.freeze or p == dragging:
			p.set_meta("quiet", 0)
			continue
		p.can_sleep = true
		var slow: bool = p.linear_velocity.length() < 40.0 and absf(p.angular_velocity) < 2.0
		var q: int = int(p.get_meta("quiet", 0))
		q = mini(q + 1, 120) if slow else 0
		p.set_meta("quiet", q)
		p.linear_damp = 6.0 if slow else 0.5
		p.angular_damp = 12.0 if slow else 3.0
		if q >= 60:
			p.linear_velocity = Vector2.ZERO
			p.angular_velocity = 0.0
			p.sleeping = true


var _stress_parent := {}
var _stress_queue: Array = []
var _stress_need_parent := true


func _recompute_stress() -> void:
	# 参数改了：所有块标脏，分帧重算，避免一帧里算 5 块造成明显掉帧
	_stress_need_parent = true
	for p in pieces:
		if not _stress_queue.has(p):
			_stress_queue.append(p)


func _mark_stress_ancestors(p) -> void:
	# 新块挂上后，只有它自己和上游祖先的载荷变了；下游块的应力不变
	_stress_need_parent = true
	var cur = p
	var guard := 0
	while cur != null and guard < 64:
		guard += 1
		if not _stress_queue.has(cur):
			_stress_queue.append(cur)
		cur = _parent_of(cur)


func _build_parent_map() -> Dictionary:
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
				other_idx = r["a_idx"]
			elif r["b"] == p:
				other = r["a"]
				other_idx = r["b_idx"]
			if other == null or parent.has(other):
				continue
			parent[other] = {"p": p, "anchor": other_idx}
			queue.append(other)
	return parent


func _stress_tick() -> void:
	if _stress_queue.is_empty():
		return
	if _stress_need_parent:
		_stress_parent = _build_parent_map()
		_stress_need_parent = false
	var t0 := Time.get_ticks_usec()
	while not _stress_queue.is_empty():
		var p = _stress_queue.pop_front()
		_build_lattice(p)
		# 每帧只给 8ms，剩余的下一帧继续，挂块时不再整帧卡住
		if Time.get_ticks_usec() - t0 > 8000:
			break


func _build_lattice(p) -> void:
	var parent := _stress_parent
	var memo: Dictionary = {}
	if not parent.has(p):
		var dbg: Dictionary = PieceLattice.build(
			p.cells, p.anchors[0]["off"], [], p.网格细度,
			p.抗拉刚度, p.迭代次数, p.屈服轴力
		)
		p.set_lattice(dbg["nodes"], dbg["rods"], dbg["rod_ratio"], {})
		return
	var sup_off: Vector2 = p.anchors[parent[p]["anchor"]]["off"]
	var loads: Array = []
	for r in connections_info:
		if r["b_kind"] != "piece":
			continue
		var child = null
		var child_idx := -1
		if r["a"] == p:
			child = r["b"]
			child_idx = r["a_idx"]
		elif r["b"] == p:
			child = r["a"]
			child_idx = r["b_idx"]
		if child == null or parent.get(child, {}).get("p") != p:
			continue
		loads.append({"off": p.anchors[child_idx]["off"], "weight": _piece_weight(child, memo)})
	var fem: Dictionary = PieceLattice.build(
		p.cells, sup_off, loads, p.网格细度,
		p.抗拉刚度, p.迭代次数, p.屈服轴力
	)
	p.set_lattice(fem["nodes"], fem["rods"], fem["rod_ratio"], fem["cell_ratio"])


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
