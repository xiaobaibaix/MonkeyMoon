extends SceneTree
## 回归：挂一块不能卡整帧（FEM 必须分帧），单次 _attach 应远小于 50ms

func _init() -> void:
	var scene = load("res://src/game/board.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await physics_frame
	var i = scene.pieces[0]
	var a: Dictionary = i.anchors[0]
	var slot: Dictionary = scene.slots[0]
	var t0 := Time.get_ticks_usec()
	scene._attach(i, {"anchor": a, "target": slot["node"], "target_kind": "slot",
		"pos": slot["pos"], "piece_pos": slot["pos"] - a["off"]})
	var ms1 := (Time.get_ticks_usec() - t0) / 1000.0

	var t = scene.pieces[2]
	var t_top: Dictionary = t.anchors[0]
	var i_bottom: Dictionary = i.anchors[1]
	var world: Vector2 = i.anchor_world(i_bottom)
	t0 = Time.get_ticks_usec()
	scene._attach(t, {"anchor": t_top, "target": i, "target_kind": "piece", "target_anchor": i_bottom,
		"pos": world, "piece_pos": world - t_top["off"]})
	var ms2 := (Time.get_ticks_usec() - t0) / 1000.0

	var ok := ms1 < 50.0 and ms2 < 50.0
	print("ATTACH PERF: %s (%.1fms, %.1fms)" % ["PASS" if ok else "FAIL", ms1, ms2])
	quit()
