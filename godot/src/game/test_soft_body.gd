## 真软体回归：挂上 I 后节点真的受力位移，挂点/夹具节点焊死，
## 碰撞外轮廓和绘制格子角都取同一批变形节点（不再只是静止刚体换个朝向）。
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
	await process_frame
	await physics_frame
	await _wait_queue(b)

	var p = b.get_node("Pieces/PieceI")
	var cp: CollisionPolygon2D = p.get_node("Collision")
	_check("I 已有软体拓扑与场景里的碰撞多边形", p.soft_ready and not p.soft_rest.is_empty() and cp != null)
	if not p.soft_ready or cp == null:
		_finish()
		return

	var rest_poly: PackedVector2Array = cp.polygon.duplicate()
	var rest_draw: PackedVector2Array = p._cell_draw_points(0).duplicate()
	var ni: int = p.soft_anchor_nodes[0]
	var ci: int = p.soft_clamp_nodes[0]
	var weld_before: Vector2 = p.lattice_nodes[ni]
	var clamp_before: Vector2 = p.lattice_nodes[ci]
	_check("top 挂点选了真实桁架节点，另有不同节点的夹具", ni >= 0 and ci >= 0 and ni != ci)

	# 挂到 slot0（沿用 test_joint 的真实挂接路径）。
	var s0 = b.slots[0]
	var a0: Dictionary = p.anchors[0]
	b._attach(p, {"anchor": a0, "target": s0["node"], "target_kind": "slot",
		"pos": s0["pos"], "piece_pos": s0["pos"] - a0["off"]})
	_check("used 挂点把主节点和夹具节点都钉住", p.soft_pin[ni] == 1 and p.soft_pin[ci] == 1)
	_check("焊点目标就是挂接前该节点所在的本地位置", p.soft_anchor_targets[0].distance_to(weld_before) < 0.01)

	var max_disp := 0.0
	var max_pin_drift := 0.0
	var max_clamp_drift := 0.0
	var slept := false
	for f in range(900):
		await physics_frame
		max_disp = maxf(max_disp, p.max_soft_displacement())
		max_pin_drift = maxf(max_pin_drift, p.lattice_nodes[ni].distance_to(weld_before))
		if ci >= 0:
			max_clamp_drift = maxf(max_clamp_drift, p.lattice_nodes[ci].distance_to(clamp_before))
		if p.sleeping:
			slept = true
			break

	var poly: PackedVector2Array = cp.polygon.duplicate()
	var poly_follow_err := 0.0
	var poly_move := 0.0
	if poly.size() == p.soft_boundary_ids.size():
		for k in range(poly.size()):
			var nd: Vector2 = p.lattice_nodes[p.soft_boundary_ids[k]]
			poly_follow_err = maxf(poly_follow_err, poly[k].distance_to(nd))
			poly_move = maxf(poly_move, poly[k].distance_to(rest_poly[k]))
	else:
		poly_follow_err = 999.0

	var draw_now: PackedVector2Array = p._cell_draw_points(0)
	var draw_follow_err := 0.0
	var draw_move := 0.0
	for k in range(draw_now.size()):
		var di: int = p.soft_cell_corners[0][k]
		draw_follow_err = maxf(draw_follow_err, draw_now[k].distance_to(p.lattice_nodes[di]))
		draw_move = maxf(draw_move, draw_now[k].distance_to(rest_draw[k]))
	var anchor_follow_err: float = p.anchor_world(a0).distance_to(p.to_global(p.lattice_nodes[ni]))

	print("SOFT BODY METRICS disp=%.2f pin_drift=%.4f clamp_drift=%.4f poly_move=%.2f draw_move=%.2f slept=%s" % [max_disp, max_pin_drift, max_clamp_drift, poly_move, draw_move, slept])
	_check("受力后节点真的离开静止位置（最大位移 > 4 px）", max_disp > 4.0)
	_check("used 主节点没有随载荷移动（焊死）", max_pin_drift < 0.01)
	_check("与挂点配套的夹具节点也焊死", ci >= 0 and max_clamp_drift < 0.01)
	_check("anchor_world 使用变形后的挂点节点", anchor_follow_err < 0.01)
	_check("碰撞多边形逐点等于软体边界节点（跟随误差 < 0.01 px）", poly_follow_err < 0.01)
	_check("碰撞轮廓确实随形变改变（顶点最大位移 > 4 px）", poly_move > 4.0)
	_check("绘制格子角逐点来自同一软体节点，且真实变形（> 4 px）", draw_follow_err < 0.01 and draw_move > 4.0)
	_check("I 最终还能停稳睡着（软体不阻止静置）", slept)
	_finish()


func _finish() -> void:
	if fails.is_empty():
		print("SOFT BODY TEST: PASS")
	else:
		for f in fails:
			print("  FAIL: ", f)
		print("SOFT BODY TEST: FAIL ", fails)
	quit(0 if fails.is_empty() else 1)


func _check(name: String, ok: bool) -> void:
	if not ok:
		fails.append(name)
