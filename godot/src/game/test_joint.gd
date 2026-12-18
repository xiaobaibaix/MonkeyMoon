## 铰接回归：挂到已睡父块要能唤醒并摆动；父块锚点索引要对；旋转重叠要被挡住；
## 相连块保留碰撞 + 弹簧轴软度（不再穿模，也不再被接缝碰撞顶死）
extends SceneTree
const SCENE := preload("res://src/game/board.tscn")

var fails: Array = []


func _initialize() -> void:
	call_deferred("_run")


func _wait_queue(b) -> void:
	for k in range(600):
		if b._stress_queue.is_empty():
			return
		await physics_frame


func _run() -> void:
	var b = SCENE.instantiate()
	root.add_child(b)
	if OS.get_cmdline_user_args().size() > 0:
		b.铰点软度 = float(OS.get_cmdline_user_args()[0])
	if OS.get_cmdline_user_args().size() > 1:
		b.摆动角阻尼 = float(OS.get_cmdline_user_args()[1])
	await process_frame
	await physics_frame
	await _wait_queue(b)

	var i_piece = b.get_node("Pieces/PieceI")
	var t_piece = b.get_node("Pieces/PieceT")

	# 1) 旋转重叠检测（临时挪到空地，避开托盘里其他块）
	var si: Vector2 = i_piece.position
	var st: Vector2 = t_piece.position
	i_piece.position = Vector2(1200.0, 3000.0)
	t_piece.rotation = deg_to_rad(30.0)
	t_piece.position = i_piece.position + Vector2(9.3, -85.4)
	_check("旋转 30° 后重叠 1 格以上会被 _overlaps 识别", b._overlaps(t_piece, t_piece.position))
	i_piece.position = si
	t_piece.position = st
	t_piece.rotation = 0.0
	await physics_frame

	# 2) 挂 I 到 slot0，等它真的睡着
	var s0 = b.slots[0]
	var a0: Dictionary = i_piece.anchors[0]
	b._attach(i_piece, {"anchor": a0, "target": s0["node"], "target_kind": "slot",
		"pos": s0["pos"], "piece_pos": s0["pos"] - a0["off"]})
	var slept := false
	for k in range(900):
		await physics_frame
		if i_piece.sleeping:
			slept = true
			break
	_check("I 挂上树枝后能睡着（回归前置）", slept)
	await _wait_queue(b)

	# 3) 在已睡着的 I 下面挂 T（top→bottom）
	var i_anchor: Dictionary = i_piece.anchors[1]
	var t_anchor: Dictionary = t_piece.anchors[0]
	var w: Vector2 = i_piece.to_global(i_anchor["off"])
	b._attach(t_piece, {"anchor": t_anchor, "target": i_piece, "target_kind": "piece",
		"target_anchor": i_anchor, "pos": w, "piece_pos": w - t_anchor["off"]})
	var joint: PinJoint2D = t_piece.get_meta("joint")
	_check("相连块保留碰撞（disable_collision=false）", not joint.disable_collision)
	_check("块间铰点是弹簧轴（softness = 铰点软度）", is_equal_approx(joint.softness, b.铰点软度))
	_check("挂上已睡的父块立刻唤醒", not i_piece.sleeping and not t_piece.sleeping)

	var rel0: float = t_piece.rotation - i_piece.rotation
	var max_rel := 0.0
	var max_overlap := 0.0
	var max_gap := 0.0
	var slept_early := false
	for f in range(120):
		await physics_frame
		if f < 5 and i_piece.sleeping:
			slept_early = true
		max_rel = maxf(max_rel, absf(t_piece.rotation - i_piece.rotation - rel0))
		max_overlap = maxf(max_overlap, _cell_overlap_area(t_piece, i_piece))
		max_gap = maxf(max_gap, t_piece.to_global(t_anchor["off"]).distance_to(i_piece.to_global(i_anchor["off"])))
	print("JOINT swing metrics max_rel=%.4f overlap=%.3f gap=%.3f" % [max_rel, max_overlap, max_gap])
	_check("唤醒后 5 帧内没有立刻又被按睡（quiet 已清零）", not slept_early)
	_check("T 真的绕着弹簧轴摆起来（相对角变化 > 0.15 rad）", max_rel > 0.15)
	_check("摆动时相连块不穿模（格面积重叠 < 5 px²）", max_overlap < 5.0)
	_check("弹簧轴只让开一点点（锚点最大间隙 < 24 px）", max_gap < 24.0)

	await _wait_queue(b)
	var parent_ok: bool = b._stress_parent.has(t_piece) and b._stress_parent[t_piece]["anchor"] == 0
	_check("杆网父节点锚点索引 = T 自己的 top(0)", parent_ok)

	# 4) 等整条链自然睡着，再在 T 下方合法挂 L：整条已睡的链必须被唤醒并重新受力
	var slept_all := false
	for k in range(1400):
		await physics_frame
		if i_piece.sleeping and t_piece.sleeping:
			slept_all = true
			break
	_check("T 挂上后摆动一阵，最后 I+T 一起睡着（约 6.8s）", slept_all)

	var l_piece = b.get_node("Pieces/PieceL")
	var tb: Dictionary = {}
	for an in t_piece.free_anchors():
		if an["normal"].y > 0.5:
			tb = an
			break
	_check("T 下方留有空闲锚点给 L", not tb.is_empty())
	if not tb.is_empty():
		l_piece.rotation = t_piece.rotation
		var lw: Vector2 = t_piece.anchor_world(tb) - l_piece.anchors[0]["off"].rotated(l_piece.rotation)
		var cand: Dictionary = b._best_snap(l_piece, lw, b.猴子吸附半径)
		_check("L 的天然下挂位通过 _best_snap 校验", not cand.is_empty() and cand["target"] == t_piece and cand["target_anchor"] == tb)
		if not cand.is_empty():
			b._attach(l_piece, cand)
			_check("挂 L 后整条已经睡着的链被唤醒", not i_piece.sleeping and not t_piece.sleeping and not l_piece.sleeping)
			var rot_before: float = t_piece.rotation
			var swing := 0.0
			var slept_again := false
			for k in range(120):
				await physics_frame
				swing = maxf(swing, absf(t_piece.rotation - rot_before))
				if k < 5 and (i_piece.sleeping or t_piece.sleeping or l_piece.sleeping):
					slept_again = true
			_check("新挂 L 后老链重新受力摆动（T 转角变化 > 0.02 rad）", swing > 0.02)
			_check("L 挂上后 5 帧内没有立刻又睡", not slept_again)

	if fails.is_empty():
		print("JOINT TEST: PASS")
	else:
		for f in fails:
			print("  FAIL: ", f)
		print("JOINT TEST: FAIL ", fails)
	quit(0 if fails.is_empty() else 1)


func _cell_overlap_area(a: RigidBody2D, b: RigidBody2D) -> float:
	var total := 0.0
	for ca in a.cells:
		var pa := PackedVector2Array()
		for corner in [Vector2(-40, -40), Vector2(40, -40), Vector2(40, 40), Vector2(-40, 40)]:
			pa.append(a.to_global(Vector2(ca.x, ca.y) * 80.0 + corner))
		for cb in b.cells:
			var pb := PackedVector2Array()
			for corner in [Vector2(-40, -40), Vector2(40, -40), Vector2(40, 40), Vector2(-40, 40)]:
				pb.append(b.to_global(Vector2(cb.x, cb.y) * 80.0 + corner))
			for part in Geometry2D.intersect_polygons(pa, pb):
				total += _area(part)
	return total


func _area(poly: PackedVector2Array) -> float:
	var s := 0.0
	for i in range(poly.size()):
		var p := poly[i]
		var q := poly[(i + 1) % poly.size()]
		s += p.x * q.y - q.x * p.y
	return absf(s) * 0.5


func _check(name: String, ok: bool) -> void:
	if not ok:
		fails.append(name)
