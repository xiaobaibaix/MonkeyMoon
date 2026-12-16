## 铰链静置：挂 I 到树枝，再挂 T 到 I，等 3 秒后看角速度是否收敛
extends SceneTree
const SCENE := preload("res://src/game/board.tscn")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var b = SCENE.instantiate()
	root.add_child(b)
	await process_frame
	var i_piece = b.get_node("Pieces/PieceI")
	var t_piece = b.get_node("Pieces/PieceT")
	var s0 = b.slots[0]
	b._attach(i_piece, {"anchor": i_piece.anchors[0], "target": s0["node"], "target_kind": "slot",
		"pos": s0["pos"], "piece_pos": s0["pos"] - i_piece.anchors[0]["off"]})
	await physics_frame
	await physics_frame
	var a: Dictionary = t_piece.anchors[0]
	var b_anchor: Dictionary = i_piece.anchors[0]
	var world: Vector2 = i_piece.to_global(b_anchor["off"])
	b._attach(t_piece, {"anchor": a, "target": i_piece, "target_kind": "piece",
		"target_anchor": b_anchor, "pos": world, "piece_pos": world - a["off"]})
	for n in range(600):
		await physics_frame
	var mx := 0.0
	for n in range(60):
		await physics_frame
		if not i_piece.sleeping:
			mx = maxf(mx, absf(i_piece.angular_velocity))
		if not t_piece.sleeping:
			mx = maxf(mx, absf(t_piece.angular_velocity))
	print("SETTLE max_angvel=%.4f" % mx)
	print("SETTLE ", "PASS" if mx < 0.05 else "FAIL")
	quit()
