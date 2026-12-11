# VERTICAL SLICE - NOT FOR PRODUCTION
# Validation Question: 一次“拖拽→吸附→承重→0.4s 窗口→断链归位→判胜”闭环能否在 3 分钟内跑通？
# Date: 2026-12-11
extends SceneTree

# 运行：godot --headless --path . --script res://prototypes/monkeymoon-vertical-slice/tests/test_flow.gd

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(label: String, cond: bool) -> void:
	if not cond:
		failures.append(label)
		print("  FAIL: ", label)


func _run() -> void:
	var packed: PackedScene = load("res://prototypes/monkeymoon-vertical-slice/main/main.tscn")
	var scene = packed.instantiate()
	root.add_child(scene)
	await process_frame
	_check("场景加载", scene != null)
	_check("池内 4 只猴", scene.pool.size() == 4)
	for i in range(4):
		var m = scene.pool[i]["node"]
		var slot = scene.get_node("Slots").get_child(i)
		var target: Vector2
		if i == 0:
			target = slot.global_position
		else:
			var tip = scene.get_node("Chain").get_child(scene.get_node("Chain").get_child_count() - 1)
			target = tip.global_position
		scene._try_pick(m.global_position)
		_check("拾取第 %d 只" % (i + 1), scene.dragging_node == m)
		scene._try_drop(target)
		_check("提交第 %d 只" % (i + 1), scene.state.chain.size() == i + 1)
		await create_timer(0.55).timeout
	await create_timer(0.3).timeout
	_check("链上 4 只", scene.state.chain.size() == 4)
	_check("判胜", scene.state.is_finished())
	_check("结算层可见", scene.overlay.visible)
	# 重开
	scene._restart()
	await process_frame
	_check("重开清空链", scene.state.chain.size() == 0)
	if failures.is_empty():
		print("FLOW TEST: PASS")
		quit(0)
	else:
		print("FLOW TEST: FAIL")
		quit(1)
