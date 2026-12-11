extends SceneTree
## 回归：手滑下坠是平滑的，窗口结束时不能“瞬移”回原位（m05419 类问题）

func _initialize() -> void:
	_run()


func _fail(msg: String) -> void:
	push_error("SAG TEST: FAIL — " + msg)
	print("SAG TEST: FAIL")
	quit(1)


func _run() -> void:
	var packed: PackedScene = load("res://prototypes/monkeymoon-vertical-slice/main/main2.tscn")
	var main: Node2D = packed.instantiate()
	root.add_child(main)
	await process_frame
	var st = main.state
	main._restart()
	for want in ["normal", "normal", "twintail", "longtail", "fat"]:
		var n = null
		for p in main.pool:
			if not p["used"] and str(p["node"].get("kind_id")) == want:
				n = p["node"]
				break
		if n == null:
			continue
		var slots = st.free_slots()
		if slots.is_empty():
			break
		main._pending_node = n
		main._last_slot = slots[0]
		if st.try_place(n.get("kind_id"), false, 0) != "ok":
			st.tick(0.5)
			st.try_place(n.get("kind_id"), false, 0)
	if not main.node_monkeys.has(0):
		_fail("没放上树")
		return
	var base_y: float = float(main.node_monkeys[0].get_meta("base_y"))
	if st.ratios()[0]["ratio"] <= LoadSolver.RATIO_WARN:
		_fail("负载不够，测不到滑移")
		return
	st.window_left = 0.30
	var ys: Array = []
	var prev: float = main.node_monkeys[0].position.y
	var max_step := 0.0
	for f in range(90):
		await process_frame
		if not main.node_monkeys.has(0):
			break
		var y: float = main.node_monkeys[0].position.y
		ys.append(y)
		max_step = maxf(max_step, absf(y - prev))
		prev = y
	if ys.is_empty():
		_fail("没采到帧")
		return
	var final_y: float = float(ys[ys.size() - 1])
	if max_step > 40.0:
		_fail("单帧跳变 %.1fpx，仍有瞬移" % max_step)
		return
	if absf(final_y - base_y) > 2.0:
		_fail("没有回到原位 base=%.1f final=%.1f" % [base_y, final_y])
		return
	print("SAG TEST: PASS max_step=%.1f final=%.1f base=%.1f" % [max_step, final_y, base_y])
	quit(0)
