## 静置休眠是状态判据，不是固定倒计时：
## A) 速度达标但窗口内位姿漂移 1° → 清零不睡；B) 速度、位姿都达标，安静时长（按 delta 秒）攒满才睡；
## C) 4 次 delta=0.25s 也能攒满 1s → 证明不是按 120 帧数出来的。
extends SceneTree
const SCENE := preload("res://src/game/board.tscn")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var b = SCENE.instantiate()
	root.add_child(b)
	await process_frame
	await physics_frame
	b.set_physics_process(false)   # 本测试只手动驱动休眠判定，不让物理 tick 插进来
	var p = b.get_node("Pieces/PieceL")
	p.freeze = false
	p.sleeping = false
	p.linear_velocity = Vector2.ZERO
	p.angular_velocity = 0.0
	var fails: Array = []

	# A：窗口已经预置到 0.99s，但记录的起点姿态离现在差 1° → 漂移超标，必须清零
	b._reset_quiet(p)
	p.set_meta("quiet_time", 0.99)
	p.set_meta("quiet_rot", p.rotation - deg_to_rad(1.0))
	b._physics_process(1.0 / 120.0)
	var qa: float = float(p.get_meta("quiet_time", -1.0))
	if qa != 0.0 or p.sleeping:
		fails.append("漂移 1° 应清零且不能睡，实际 quiet_time=%.3f sleeping=%s" % [qa, str(p.sleeping)])

	# B：速度为零、起点姿态就是当前位置 → 0.995s + 1/120s 才越过 1s 入睡
	b._reset_quiet(p)
	p.sleeping = false
	p.linear_velocity = Vector2.ZERO
	p.angular_velocity = 0.0
	p.set_meta("quiet_time", 0.995)
	b._physics_process(1.0 / 120.0)
	if not p.sleeping:
		fails.append("无漂移且安静满 1s 应入睡")

	# C：同样满 1s，但分 4 次 delta=0.25s（不是 120 帧）→ 也能睡
	b._reset_quiet(p)
	p.sleeping = false
	p.linear_velocity = Vector2.ZERO
	p.angular_velocity = 0.0
	for i in range(3):
		b._physics_process(0.25)
		if p.sleeping:
			fails.append("第 %d 次 delta=0.25s 不该这么早睡" % (i + 1))
	b._physics_process(0.25)
	if not p.sleeping:
		fails.append("4×0.25s 累计满 1s 应入睡")

	if fails.is_empty():
		print("SLEEP STATE TEST: PASS")
	else:
		for f in fails:
			print("  FAIL: ", f)
		print("SLEEP STATE TEST: FAIL ", fails)
	quit(0 if fails.is_empty() else 1)
