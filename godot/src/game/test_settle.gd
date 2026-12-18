## 铰链静置：挂 I 到树枝，再把 T 挂到 I 下方。重力要能让它摆一段时间，
## 不能半秒就按睡（用户反馈“动了以后就再也不动了”）；但最后要自己静下来。
extends SceneTree
const SCENE := preload("res://src/game/board.tscn")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var b = SCENE.instantiate()
	root.add_child(b)
	await process_frame
	await physics_frame
	var i_piece = b.get_node("Pieces/PieceI")
	var t_piece = b.get_node("Pieces/PieceT")
	var s0 = b.slots[0]
	b._attach(i_piece, {"anchor": i_piece.anchors[0], "target": s0["node"], "target_kind": "slot",
		"pos": s0["pos"], "piece_pos": s0["pos"] - i_piece.anchors[0]["off"]})
	await physics_frame
	await physics_frame
	var a: Dictionary = t_piece.anchors[0]
	var b_anchor: Dictionary = i_piece.anchors[1]
	var world: Vector2 = i_piece.to_global(b_anchor["off"])
	b._attach(t_piece, {"anchor": a, "target": i_piece, "target_kind": "piece",
		"target_anchor": b_anchor, "pos": world, "piece_pos": world - a["off"]})
	var early_peak := 0.0
	var early_slept := false
	var slept_at := -1
	for n in range(1200):
		await physics_frame
		if n < 60:
			early_peak = maxf(early_peak, absf(t_piece.angular_velocity))
			if i_piece.sleeping or t_piece.sleeping:
				early_slept = true
		if i_piece.sleeping and t_piece.sleeping:
			slept_at = n
			break
	var ok: bool = not early_slept and early_peak > 0.3 and slept_at > 120 and slept_at <= 1200
	print("SETTLE early_peak=%.3f early_slept=%s slept_at=%d" % [early_peak, str(early_slept), slept_at])
	print("SETTLE ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
