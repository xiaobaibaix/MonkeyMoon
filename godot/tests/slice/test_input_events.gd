## VERTICAL SLICE - NOT FOR PRODUCTION
## Validation Question: Can a player learn drag -> snap -> load window -> break ->
## restore -> win -> stars in three small levels with only touch intent?
## Date: 2026-12-21

extends SceneTree
## Proves the real Control _gui_input path receives touch events and reaches the
## same runtime as the direct pointer helper assertions in test_slice_ui.gd.
## Run with an isolated HOME: godot --headless --path godot \
##   --script res://tests/slice/test_input_events.gd

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if condition:
		_passed += 1
		print("PASS  " + message)
	else:
		_failed += 1
		print("FAIL  " + message)


func _touch(index: int, position: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = position
	event.pressed = pressed
	get_root().push_input(event, true)


func _drag(index: int, position: Vector2, relative: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = position
	event.relative = relative
	get_root().push_input(event, true)


func _run() -> void:
	var save_path := "user://slice-test/input_events_save.json"
	var abs_path := ProjectSettings.globalize_path(save_path)
	if FileAccess.file_exists(abs_path):
		DirAccess.remove_absolute(abs_path)
	var main: Variant = (load("res://scenes/first_playable.tscn") as PackedScene).instantiate()
	main.save_path_override = save_path
	get_root().add_child(main)
	await process_frame
	await process_frame

	var board: SliceBoardView = main.board
	var rt: AttemptRuntime = main._runtime
	var start: Vector2 = board.pool_screen_center(0)
	var target: Vector2 = board.grid_to_screen(rt.snap_center_for("br:br1:HAND", "n1"))
	_check(rt.dragging_id == "", "no drag before real input")

	_touch(0, start, true)
	await process_frame
	_check(rt.dragging_id == "n1", "Viewport ScreenTouch press enters BoardView._gui_input")
	_check(board._active_pointer == 0, "board captures the touch pointer index")
	_check(rt.used == 0, "press alone does not mount or spend a monkey")

	_drag(0, target, target - start)
	await process_frame
	_check(rt.hover.get("allowed", false), "Viewport ScreenDrag reaches the snap target")
	_check(String(rt.hover.get("port", {}).get("id", "")) == "br:br1:HAND", "Viewport drag hovers branch port")
	_check(rt.dragging_id == "n1" and rt.used == 0, "drag does not commit before release")

	# A second finger while dragging must not steal or duplicate the active drag.
	_touch(1, start, true)
	await process_frame
	_check(board._active_pointer == 0 and rt.dragging_id == "n1", "second touch while dragging is ignored")
	_touch(1, start, false)
	await process_frame
	_check(board._active_pointer == 0 and rt.dragging_id == "n1", "second finger release does not cancel drag")

	_touch(0, target, false)
	await process_frame
	_check(rt.dragging_id == "", "Viewport ScreenTouch release ends pointer drag")
	_check(rt.terminal_won and rt.used == 1, "real touch release commits and wins level 1")
	_check(rt.win_settlement.get("record", {}).get("stars", 0) == 3, "real input win settles three stars")
	_check(not main.result_modal.visible, "real input win starts result delay")
	await create_timer(0.75).timeout
	_check(main.result_modal.visible, "real input path reaches the result modal")

	# After the modal is open, touches are eaten by the modal's controls, not the board.
	var points_before: Array = rt.pile_stack.duplicate()
	_touch(0, start, true)
	await process_frame
	_check(rt.dragging_id == "" and rt.pile_stack == points_before, "modal blocks further board touches")
	_touch(0, start, false)
	await process_frame

	main.queue_free()
	await process_frame
	print("RESULT passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
