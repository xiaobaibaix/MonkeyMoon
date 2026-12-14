# VERTICAL SLICE - NOT FOR PRODUCTION
# 验证：双尾猴分叉挂两只后，末端判定点 = 2（左右两支各一个）；线性链仍为 1
# 运行：godot --headless --path . --script res://prototypes/monkeymoon-vertical-slice/tests/test_fork_flow.gd
extends SceneTree

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(label: String, cond: bool) -> void:
	if not cond:
		failures.append(label)
		print("  FAIL: ", label)


func _run() -> void:
	var main_script = load("res://prototypes/monkeymoon-vertical-slice/main/main2.gd")
	main_script.pending_level_path = "res://prototypes/monkeymoon-vertical-slice/data/levels/art-02.json"
	var scene = load("res://prototypes/monkeymoon-vertical-slice/main/main_world.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	_check("关卡是 ART-02", str(scene.level.get("id", "")) == "ART-02")

	var tw = null
	for p in scene.pool:
		if str(p["node"].get("kind_id")) == "twintail":
			tw = p["node"]
	for i in range(2):  # 双尾猴 + 两只普通猴
		var m = scene.pool[i]["node"]
		scene._try_pick(m.global_position)
		var slot = scene.state.free_slots()[0]
		scene._try_drop(Vector2(float(slot["x"]), float(slot["y"])))
		scene._process(0.5)
	_check("挂上 2 只", scene.state.count_placed() == 2)
	_check("分叉：末端判定点 = 2", scene._terminal_anchor_points().size() == 2)

	scene._restart()
	await process_frame
	var m2 = scene.pool[0]["node"]
	scene._try_pick(m2.global_position)
	var s0 = scene.state.free_slots()[0]
	scene._try_drop(Vector2(float(s0["x"]), float(s0["y"])))
	scene._process(0.5)
	_check("线性链：末端判定点 = 1", scene._terminal_anchor_points().size() == 1)

	if failures.is_empty():
		print("FORK FLOW TEST: PASS")
	else:
		print("FORK FLOW TEST: FAIL ", failures)
	quit(0 if failures.is_empty() else 1)
