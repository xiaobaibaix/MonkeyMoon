extends SceneTree
# 断言：给已挂的 T 块下方再挂一块，受力必须变大（而不是变小）

func _init() -> void:
	var ok := true
	var scene = load("res://prototypes/monkey-shapes/shapes_board.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await physics_frame
	var t = scene.pieces[2]
	var a: Dictionary = t.anchors[0]
	var slot: Dictionary = scene.slots[1]
	scene._attach(t, {"anchor": a, "target": slot["node"], "target_kind": "slot",
		"pos": slot["pos"], "piece_pos": slot["pos"] - a["off"]})
	await physics_frame
	await physics_frame
	var before: float = t.max_stress
	var foot := {}
	for an in t.anchors:
		if an["normal"].y < -0.5:
			foot = an
	if foot.is_empty():
		print("STRESS TEST: FAIL (no foot anchor)"); quit(); return
	var i = scene.pieces[0]
	var ia: Dictionary = i.anchors[0]
	var world: Vector2 = t.anchor_world(foot)
	scene._attach(i, {"anchor": ia, "target": t, "target_kind": "piece", "target_anchor": foot,
		"pos": world, "piece_pos": world - ia["off"]})
	await physics_frame
	await physics_frame
	var after: float = t.max_stress
	if not (after > before + 0.01):
		ok = false
	print("STRESS TEST: %s (before=%.2f after=%.2f)" % ["PASS" if ok else "FAIL", before, after])
	quit()
