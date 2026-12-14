# Monkey Shapes prototype 自动验证：脚勾枝 + 手抓手，连接计数与判胜
extends SceneTree

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(label: String, cond: bool) -> void:
	if not cond:
		failures.append(label)
		print("  FAIL: ", label)


func _run() -> void:
	var scene = load("res://prototypes/monkey-shapes/shapes_board.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	_check("5 块猴", scene.pieces.size() == 5)
	var i_piece = scene.pieces[0]
	scene._try_pick(i_piece.position)
	var slot = scene.slots[2]["pos"]
	scene._try_drop(slot - i_piece.anchors[1]["off"])
	_check("脚勾枝", i_piece.anchors[1]["used"] and scene.slots[2]["used"])

	var t_piece = scene.pieces[2]
	var hand_target: Vector2 = i_piece.position + i_piece.anchors[0]["off"]
	scene._try_pick(t_piece.position)
	scene._try_drop(hand_target - t_piece.anchors[0]["off"])
	_check("手抓手", t_piece.anchors[0]["used"])
	_check("连接数 2", scene.connections == 2)
	_check("未判胜", not scene.won)
	# 重叠判定：把 L 块直接叠到 I 上应判定重叠
	var l_piece = scene.pieces[1]
	_check("重叠判定", scene._overlaps(l_piece, i_piece.position))
	# 承重掰弯：伪造“枝→I→d1→d2→d3”链，I 应被掰弯
	var d1 = scene.pieces[1]
	var d2 = scene.pieces[3]
	var d3 = scene.pieces[4]
	var slot_pos: Vector2 = scene.slots[2]["pos"]
	scene.links = [
		{"a": i_piece, "ao": Vector2(0, 135), "b": slot_pos, "target_piece": null},
		{"a": i_piece, "ao": Vector2(0, 135), "b": d1.position, "target_piece": d1},
		{"a": d1, "ao": Vector2(0, 135), "b": d2.position, "target_piece": d2},
		{"a": d2, "ao": Vector2(0, 135), "b": d3.position, "target_piece": d3},
	]
	scene._recompute_loads()
	_check("过载被掰弯", absf(i_piece.rotation) > 0.0)

	if failures.is_empty():
		print("SHAPES TEST: PASS")
	else:
		print("SHAPES TEST: FAIL ", failures)
	quit(0 if failures.is_empty() else 1)
