# VERTICAL SLICE - NOT FOR PRODUCTION
# Validation Question: 一次“拖拽→吸附→承重→0.4s 窗口→断链归位→判胜”闭环能否在 3 分钟内跑通？
# Date: 2026-12-11
extends SceneTree

# 运行：godot --headless --path . --script res://prototypes/monkeymoon-vertical-slice/tests/test_input.gd
# 用真实输入事件走一遍拾取→放下，验证鼠标没被 Control 节点吞掉。

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(label: String, cond: bool) -> void:
	if not cond:
		failures.append(label)
		print("  FAIL: ", label)


func _mouse(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = pos
	ev.global_position = pos
	root.push_input(ev)


func _run() -> void:
	root.size = Vector2i(1080, 1920)
	var scene = load("res://prototypes/monkeymoon-vertical-slice/main/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var m = scene.pool[0]["node"]
	_mouse(m.global_position, true)
	await process_frame
	_check("按下能拾取（未被 UI 吞掉）", scene.dragging_node == m)
	_mouse(scene.get_node("Slots").get_child(0).global_position, false)
	await process_frame
	_check("松手能落位", scene.state.chain.size() == 1)
	if failures.is_empty():
		print("INPUT TEST: PASS")
		quit(0)
	else:
		print("INPUT TEST: FAIL")
		quit(1)
