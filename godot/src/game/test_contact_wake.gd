## 碰撞唤醒回归：睡着的 L 被掉落的 X 撞到，必须醒过来并受到碰撞冲量；否则 X 会直接穿过 L。
## 修复前：Godot 不会自动唤醒带 PinJoint 的 sleeping 刚体，board 的静置计时也一直停在 q=120。
## 修复后：醒着的一方 body_entered → _wake_component(被撞的睡块)，整条链醒来且 quiet=0。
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
	var x = b.get_node("Pieces/PieceX")
	var s5 = null
	for s in b.slots:
		if s["pos"].x < 300.0:
			s5 = s
	var fails: Array = []
	if s5 == null:
		fails.append("找不到最左挂点")
	else:
		l.rotation = 0.0
		l.position = s5["pos"] - l.anchors[0]["off"]
		var best: Dictionary = b._best_snap(l, l.position, b.吸附半径)
		b._attach(l, best)
		var slept := false
		for f in range(1200):
			await physics_frame
			if l.sleeping:
				slept = true
				break
		var rot_before := rad_to_deg(l.rotation)
		# X 从 L 正上方自由落到 L 的顶边上（同 diag_collide_signalwake 的落点）。
		x.freeze = false
		x.rotation = 0.0
		x.position = l.to_global(Vector2(20, -260))
		x.linear_velocity = Vector2(0, 250)
		var woke_at := -1
		var peak_after := rot_before
		var peak_av := 0.0
		for f in range(300):
			await physics_frame
			if woke_at < 0 and not l.sleeping:
				woke_at = f
			peak_after = maxf(peak_after, rad_to_deg(l.rotation))
			peak_av = maxf(peak_av, absf(l.angular_velocity))
		print("CONTACT slept=%s rot_before=%.2f woke_at=%d peak_after=%.2f peak_av=%.2f" % [str(slept), rot_before, woke_at, peak_after, peak_av])
		if not slept:
			fails.append("落 X 之前 L 应先睡着")
		if woke_at < 0:
			fails.append("X 撞上睡着的 L 后 L 应被唤醒（实际一直 sleeping）")
		if peak_after - rot_before < 2.0:
			fails.append("碰撞应让 L 摆起来（转角变化应 >2°，实际 %.2f°）" % (peak_after - rot_before))
		if peak_av < 0.3:
			fails.append("碰撞应给 L 角速度（峰值 >0.3 rad/s，实际 %.2f）" % peak_av)
		# 被撞醒后能量耗尽，应该还能再次自然睡着。
		var slept_again := false
		for f in range(2400):
			await physics_frame
			if l.sleeping:
				slept_again = true
				break
		print("CONTACT slept_again=%s rot_end=%.2f" % [str(slept_again), rad_to_deg(l.rotation)])
		if not slept_again:
			fails.append("撞醒后静下来应能再次入睡")
	if fails.is_empty():
		print("CONTACT TEST: PASS")
	else:
		for f in fails:
			print("  FAIL: ", f)
		print("CONTACT TEST: FAIL ", fails)
	quit(0 if fails.is_empty() else 1)
