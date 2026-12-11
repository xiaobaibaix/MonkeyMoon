extends SceneTree
## 回归：整串一起坠时保持匀速队形，不相邻两只的间距不能被拉开

func _initialize() -> void:
	_run()


func _fail(msg: String) -> void:
	push_error("FALL TEST: FAIL — " + msg)
	print("FALL TEST: FAIL")
	quit(1)


func _run() -> void:
	var packed: PackedScene = load("res://prototypes/monkeymoon-vertical-slice/main/main2.tscn")
	var main: Node2D = packed.instantiate()
	root.add_child(main)
	await process_frame
	main._restart()
	for want in ["normal", "twintail", "fat"]:
		var n = null
		for p in main.pool:
			if not p["used"] and str(p["node"].get("kind_id")) == want:
				n = p["node"]
				break
		if n == null:
			continue
		main._pending_node = n
		for attempt in range(4):
			var slots = main.state.free_slots()
			if slots.is_empty():
				break
			main._last_slot = slots[0]
			var res = main.state.try_place(n.get("kind_id"), false, 0)
			if res == "ok":
				break
			main.state.tick(0.5)
	var a: Node2D = main.node_monkeys.get(0)
	var b: Node2D = main.node_monkeys.get(1)
	if a == null or b == null:
		_fail("没放上两只")
		return
	var gap0: float = b.position.y - a.position.y
	main.state._break_at(0)
	var worst := 0.0
	var prev_a: float = a.position.y
	var _last_step := 0.0
	var accel_ok := false
	for f in range(30):
		await process_frame
		if not is_instance_valid(a) or not is_instance_valid(b):
			break
		if a.get_parent() == null or b.get_parent() == null:
			break
		if a.get_parent().name != b.get_parent().name:
			# 一只已经被收回托盘，队形校验结束
			break
		var gap: float = b.position.y - a.position.y
		worst = maxf(worst, absf(gap - gap0))
		# 自由落体：每帧位移应递增（前面的帧 < 后面的帧）
		var step := a.position.y - prev_a
		prev_a = a.position.y
		if f >= 2 and step > 0.0:
			if step > _last_step + 0.01:
				accel_ok = true
			_last_step = step
	if not accel_ok:
		_fail("下落没有加速，不是自由落体")
		return
	if worst > 10.0:
		_fail("两根之间的间距变化了 %.1fpx，仍在各自加速" % worst)
		return
	print("FALL TEST: PASS gap0=%.1f 最大偏移=%.1f" % [gap0, worst])
	quit(0)
