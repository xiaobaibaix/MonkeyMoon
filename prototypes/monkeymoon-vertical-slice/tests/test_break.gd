# VERTICAL SLICE - NOT FOR PRODUCTION
# Validation Question: 一次“拖拽→吸附→承重→0.4s 窗口→断链归位→判胜”闭环能否在 3 分钟内跑通？
# Date: 2026-12-11
extends SceneTree

# 运行：godot --headless --path . --script res://prototypes/monkeymoon-vertical-slice/tests/test_break.gd
# 构造超载链 [普通, 胖, 普通, 普通]（底层 1.33），验证：断链→同速下坠→落水染色下沉→游回托盘→入水后 2.2s 才显示结算层。

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(label: String, cond: bool) -> void:
	if not cond:
		failures.append(label)
		print("  FAIL: ", label)


func _drop(scene, idx: int, target: Vector2) -> void:
	scene._try_pick(scene.pool[idx]["node"].global_position)
	scene._try_drop(target)


func _run() -> void:
	var scene = load("res://prototypes/monkeymoon-vertical-slice/main/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var slots = scene.get_node("Slots")
	var chain = scene.get_node("Chain")
	_drop(scene, 1, slots.get_child(0).global_position)
	await create_timer(0.5).timeout
	_drop(scene, 0, chain.get_child(0).global_position)
	await create_timer(0.5).timeout
	_drop(scene, 2, chain.get_child(1).global_position)
	await create_timer(0.5).timeout
	_drop(scene, 3, chain.get_child(2).global_position)
	_check("挂上第 4 只", scene.state.chain.size() == 4)
	await create_timer(0.5).timeout
	_check("窗口到点断链清空", scene.state.chain.size() == 0)
	_check("断链瞬间还没显示结算层", not scene.overlay.visible)
	await create_timer(3.2).timeout
	_check("下坠后显示结算层", scene.overlay.visible)
	var all_back := true
	for p in scene.pool:
		if p["used"]:
			all_back = false
	_check("四只都回到托盘", all_back)
	if failures.is_empty():
		print("BREAK TEST: PASS")
		quit(0)
	else:
		print("BREAK TEST: FAIL")
		quit(1)
