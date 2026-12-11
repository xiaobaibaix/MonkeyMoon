# VERTICAL SLICE - NOT FOR PRODUCTION
# Validation Question: 带“树的两口机位 + 双尾分叉”的承重树，能否在 3 分钟内验证分叉规则？
# Date: 2026-12-11
extends SceneTree

# 运行：godot --headless --path . --script res://prototypes/monkeymoon-vertical-slice/tests/test_fork_flow.gd
# 验证场景层：双尾落位后长出左右两条尾巴、猴子按槽位摆放、断链下坠路径不报错。

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(label: String, cond: bool) -> void:
	if not cond:
		failures.append(label)
		print("  FAIL: ", label)


func _run() -> void:
	var scene = load("res://prototypes/monkeymoon-vertical-slice/main/main2.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var twintail = null
	for p in scene.pool:
		if p["node"].get("kind_id") == "twintail":
			twintail = p["node"]
	_check("托盘里有双尾", twintail != null)
	scene._try_pick(twintail.global_position)
	scene._try_drop(Vector2(250, 660))
	await create_timer(0.5).timeout
	_check("双尾挂上", scene.state.count_placed() == 1)
	_check("场景里出现两个尾巴槽", scene.slots_root.get_child_count() == 2)
	var left_slot: Vector2 = scene.slots_root.get_child(0).global_position
	var fat = null
	for p in scene.pool:
		if p["node"].get("kind_id") == "fat" and not p["used"]:
			fat = p["node"]
	_check("托盘里有胖猴", fat != null)
	scene._try_pick(fat.global_position)
	scene._try_drop(left_slot)
	await create_timer(0.5).timeout
	_check("胖猴挂到左尾", scene.state.count_placed() == 2)
	_check("右尾仍开放", scene.slots_root.get_child_count() == 2)
	await create_timer(0.8).timeout
	if failures.is_empty():
		print("FORK FLOW TEST: PASS")
		quit(0)
	else:
		print("FORK FLOW TEST: FAIL")
		quit(1)
