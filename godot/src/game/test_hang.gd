## 垂落回归：把 L 挂在最左的树枝挂点（Slot5）的顶部锚点。
## 修复前：Godot 的 AUTO 质心对 CollisionPolygon2D 算出 (0,0)，重力无力矩，L 一直竖直挂着。
## 修复后：按格心平均设自定义质心 (20,20)，L 应摆到质心正下方的平衡角 ≈ atan(20/140) ≈ 8.1°。
extends SceneTree
const SCENE := preload("res://src/game/board.tscn")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var b = SCENE.instantiate()
	root.add_child(b)
	await process_frame
	await physics_frame
	var l = b.get_node("Pieces/PieceL")
	var s5 = null
	for s in b.slots:
		if s["pos"].x < 300.0:
			s5 = s
	var fails: Array = []
	if s5 == null:
		fails.append("找不到最左挂点")
	else:
		var com_ok: bool = l.center_of_mass.distance_to(Vector2(20, 20)) < 0.01
		if not com_ok:
			fails.append("L 质心应为 (20,20)，实际 %s" % str(l.center_of_mass))
		l.rotation = 0.0
		l.position = s5["pos"] - l.anchors[0]["off"]
		var best: Dictionary = b._best_snap(l, l.position, b.吸附半径)
		if best.is_empty() or best["target_kind"] != "slot":
			fails.append("L 顶锚点对 Slot5 的吸附位应合法")
		else:
			b._attach(l, best)
			var peak := 0.0
			var slept_at := -1
			for f in range(1200):
				await physics_frame
				peak = maxf(peak, absf(l.rotation))
				if l.sleeping:
					slept_at = f
					break
			var final_deg := rad_to_deg(l.rotation)
			print("HANG com=%s peak_deg=%.2f final_deg=%.2f slept_at=%d" % [str(l.center_of_mass), rad_to_deg(peak), final_deg, slept_at])
			if peak < deg_to_rad(10.0):
				fails.append("L 应自己垂摆（峰值应 >10°，实际 %.2f°）" % rad_to_deg(peak))
			if absf(final_deg - 8.1) > 1.5:
				fails.append("L 平衡角应 ≈8.1°，实际 %.2f°" % final_deg)
	if fails.is_empty():
		print("HANG TEST: PASS")
	else:
		for f in fails:
			print("  FAIL: ", f)
		print("HANG TEST: FAIL ", fails)
	quit(0 if fails.is_empty() else 1)
