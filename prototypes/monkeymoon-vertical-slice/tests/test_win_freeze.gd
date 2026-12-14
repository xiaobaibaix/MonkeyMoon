# VERTICAL SLICE - NOT FOR PRODUCTION
# 验证：够月判胜后冻结（拒绝拾取/放下、state.finished=true、记录命中锚点）
# 运行：godot --headless --path . --script res://prototypes/monkeymoon-vertical-slice/tests/test_win_freeze.gd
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
	main_script.pending_level_path = "res://prototypes/monkeymoon-vertical-slice/data/levels/art-03.json"
	var scene = load("res://prototypes/monkeymoon-vertical-slice/main/main_world.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	_check("关卡是 ART-03", str(scene.level.get("id", "")) == "ART-03")
	for i in range(4):
		var m = scene.pool[i]["node"]
		scene._try_pick(m.global_position)
		var slot = scene.state.free_slots()[0]
		scene._try_drop(Vector2(float(slot["x"]), float(slot["y"])))
		scene._process(0.5)
	_check("4 只后判胜", scene.overlay.visible)
	_check("冻结标志", scene._frozen)
	_check("状态机 finished", scene.state.finished)
	_check("命中的锚点非空", scene.last_win_tip_id != "")
	scene._try_pick(scene.pool[4]["node"].global_position)
	_check("冻结后拒绝拾取", scene.dragging_node == null)
	scene._try_drop(Vector2(620, 900))
	_check("冻结后拒绝放下", scene.state.count_placed() == 4)

	if failures.is_empty():
		print("WIN FREEZE TEST: PASS")
	else:
		print("WIN FREEZE TEST: FAIL ", failures)
	quit(0 if failures.is_empty() else 1)
