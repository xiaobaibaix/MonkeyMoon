extends SceneTree

func _max_ratio(p: RigidBody2D) -> float:
	var mx := 0.0
	for v in p.lattice_ratio:
		mx = maxf(mx, float(v))
	return mx
# 断言：给已挂的 T 块下方再挂一块，受力必须变大（而不是变小）

func _init() -> void:
	var ok := true
	var scene = load("res://src/game/board.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await physics_frame
	var t = scene.pieces[2]
	# 用最靠上的锚点挂到树枝，最靠下的锚点挂子块，避免载荷落在支点上
	var a: Dictionary = t.anchors[0]
	for an in t.anchors:
		if an["off"].y < a["off"].y:
			a = an
	var slot: Dictionary = scene.slots[1]
	scene._attach(t, {"anchor": a, "target": slot["node"], "target_kind": "slot",
		"pos": slot["pos"], "piece_pos": slot["pos"] - a["off"]})
	for w in range(120):
		await physics_frame
		if scene._stress_queue.is_empty():
			break
	var before: float = _max_ratio(t)
	var foot := {}
	for an in t.anchors:
		if an == a:
			continue
		if foot.is_empty() or an["off"].y > foot["off"].y:
			foot = an
	if foot.is_empty():
		print("STRESS TEST: FAIL (no foot anchor)"); quit(); return
	var i = scene.pieces[0]
	var ia: Dictionary = i.anchors[0]
	var world: Vector2 = t.anchor_world(foot)
	scene._attach(i, {"anchor": ia, "target": t, "target_kind": "piece", "target_anchor": foot,
		"pos": world, "piece_pos": world - ia["off"]})
	# PBD：挂上去只登记新载荷（_stress_queue 清空）；节点应变要等随后的物理帧才长出来。
	# 所以采样一段时间的应力峰值，而不是在队列刚清空、杆网尚未变形那一帧就读数。
	var after: float = before
	for w in range(180):
		await physics_frame
		after = maxf(after, _max_ratio(t))
	if not (after > before + 0.01):
		ok = false
	print("STRESS TEST: %s (before=%.2f after=%.2f)" % ["PASS" if ok else "FAIL", before, after])
	quit()
