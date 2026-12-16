extends SceneTree
## 回归：手滑下坠的回收必须平滑，不能一帧瞬移回原位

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
	# 放一只普通猴，拿到 base_y
	for p in main.pool:
		if not p["used"]:
			main._pending_node = p["node"]
			var slots = st.free_slots()
			main._last_slot = slots[0]
			st.try_place(p["node"].get("kind_id"), false, 0)
			break
	if not main.node_monkeys.has(0):
		_fail("没放上树")
		return
	var m: Node2D = main.node_monkeys[0]
	var base_y: float = float(m.get_meta("base_y"))
	# 人为给一个下坠量，然后让它在 idle 状态下收敛回 0
	main._sag_cur[0] = 60.0
	st.window_state = "idle"
	st.window_left = 0.0
	var ys: Array = []
	var prev: float = m.position.y
	var max_step := 0.0
	var settle_frames := -1
	for f in range(60):
		# 手动步进 _process，避免依赖主循环是否在 --script 下跑帧
		main._process(1.0 / 60.0)
		if not main.node_monkeys.has(0):
			break
		var y: float = m.position.y
		ys.append(y)
		max_step = maxf(max_step, absf(y - prev))
		prev = y
		if settle_frames < 0 and absf(y - base_y) < 1.0:
			settle_frames = f + 1
	if ys.is_empty():
		_fail("没采到帧")
		return
	var final_y: float = float(ys[ys.size() - 1])
	if max_step <= 0.0:
		_fail("下坠量根本没有回收，测试无效")
		return
	# 关键：回收必须是多帧渐进的，老代码一帧归零（settle_frames=1）
	if settle_frames < 3:
		_fail("只用 %d 帧就归位，仍然是一步瞬移" % settle_frames)
		return
	if absf(final_y - base_y) > 2.0:
		_fail("没有回到原位 base=%.1f final=%.1f" % [base_y, final_y])
		return
	print("SAG TEST: PASS settle=%d max_step=%.1f final=%.1f base=%.1f" % [settle_frames, max_step, final_y, base_y])
	quit(0)
