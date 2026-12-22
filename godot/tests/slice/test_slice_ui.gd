## VERTICAL SLICE - NOT FOR PRODUCTION
## Validation Question: Can a player learn drag -> snap -> load window -> break ->
## restore -> win -> stars in three small levels with only touch intent?
## Date: 2026-12-21

extends SceneTree
## Scene-level acceptance for the thin first-playable slice.
## Run with an isolated HOME: godot --headless --path godot \
##   --script res://tests/slice/test_slice_ui.gd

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


func _drag_top(main: Variant, port_id: String) -> Dictionary:
	var rt: AttemptRuntime = main._runtime
	var board: SliceBoardView = main.board
	if rt.pile_stack.is_empty():
		return {"ok": false, "reason": "EMPTY_PILE"}
	var top_id := String(rt.pile_stack[-1])
	var start_screen := board.pool_screen_center(rt.pile_stack.size() - 1)
	var target_grid := rt.snap_center_for(port_id, top_id)
	var target_screen := board.grid_to_screen(target_grid)
	_check(rt.dragging_id == "", "drag starts clean for " + top_id)
	_check(board.pointer_press(0, start_screen), "touch press picks top " + top_id)
	_check(rt.dragging_id == top_id, "board press issues begin_drag once")
	_check(board.pointer_drag(0, target_screen), "touch drag follows one pointer")
	_check(bool(rt.hover.get("allowed", false)), "runtime hover allowed at " + port_id)
	_check(String(rt.hover.get("port", {}).get("id", "")) == port_id, "hover resolves intended port " + port_id)
	var result: Dictionary = board.pointer_release(0, target_screen)
	_check(rt.dragging_id == "", "release ends drag for " + top_id)
	return result


func _run() -> void:
	var save_path := "user://slice-test/ui_save.json"
	var abs_path := ProjectSettings.globalize_path(save_path)
	if FileAccess.file_exists(abs_path):
		DirAccess.remove_absolute(abs_path)
	var packed: PackedScene = load("res://scenes/first_playable.tscn")
	_check(packed != null, "first_playable.tscn loads as PackedScene")
	var main: Variant = packed.instantiate()
	main.save_path_override = save_path
	get_root().add_child(main)
	await process_frame
	await process_frame

	var board: SliceBoardView = main.board
	_check(board != null, "root has typed BoardView child")
	_check(board.size == Vector2(1080.0, 1920.0), "BoardView fills the 1080x1920 logical viewport")
	_check(main._levels.size() == 3, "UI loaded all three slice levels")
	_check(main._level_index == 0 and main.title_label.text == "第一握", "initial HUD shows first level")
	_check(String(main._runtime.level.id) == "slice-01-first-grip", "initial runtime is level 1")
	_check(main.result_modal.visible == false, "result modal starts hidden")
	_check(main._runtime.pile_stack == ["n1"], "level 1 top is the single normal monkey")

	# --- Level 1: actual board pointer intent through UI -> result -> next button ---
	var r1 := _drag_top(main, "br:br1:HAND")
	_check(bool(r1.get("ok", false)) and String(r1.get("reason", "")) == "COMMITTED", "level 1 pointer drag commits")
	_check(main._runtime.used == 1 and main._runtime.terminal_won, "level 1 win uses one monkey")
	_check(main.result_modal.visible == false, "result panel waits after win")
	await create_timer(0.75).timeout
	_check(main.result_modal.visible, "result modal appears after reveal delay")
	_check(main.result_stars_label.text == "★★★", "level 1 shows three stars")
	_check(main.used_value_label.text == "1", "level 1 used row shows 1")
	_check(main.saved_value_label.text == "0", "level 1 saved row shows 0")
	_check(main.next_button.text == "下一关", "level 1 primary button says next level")
	_check(main._save.best_for("slice-01-first-grip").get("stars", 0) == 3, "win was written to slice save")
	main.next_button.emit_signal("pressed")
	await process_frame
	_check(main._level_index == 1, "next button advances to level 2")
	_check(main.title_label.text == "一起承重" and not main.result_modal.visible, "level 2 title is shown and modal closes")
	_check(main._runtime.pile_stack == ["n_low", "fat_top"], "level 2 pool has fat on top")

	# --- Level 2: fat first, then normal, through the same board pointer path ---
	var r2a := _drag_top(main, "br:br1:HAND")
	_check(bool(r2a.get("ok", false)) and String(r2a.get("reason", "")) == "COMMITTED", "level 2 fat monkey attaches to branch")
	_check(main._runtime.used == 1 and not main._runtime.terminal_won, "level 2 first mount does not win yet")
	_check(not main.reset_button.disabled, "reset is available while safely mounted")
	await process_frame
	_check(main.stars_preview_label.text == "★★★", "star preview reflects current safe path")
	var r2b := _drag_top(main, "mn:fat_top:HAND")
	_check(bool(r2b.get("ok", false)) and main._runtime.terminal_won, "level 2 normal monkey completes the reach")
	_check(main._runtime.used == 2, "level 2 win uses two monkeys")
	await create_timer(0.75).timeout
	_check(main.result_modal.visible and main.used_value_label.text == "2", "level 2 result shows used 2")
	_check(main.result_stars_label.text == "★★★" and main.next_button.text == "下一关", "level 2 result shows three stars and next")
	main.next_button.emit_signal("pressed")
	await process_frame
	_check(main._level_index == 2 and main.title_label.text == "别贪重", "next button advances to level 3")

	# --- Level 3: heavy path overloads, breaks, falls, restores; then win with normals ---
	_check(main._runtime.pile_stack == ["n1", "n2", "n3", "fat"], "level 3 pool starts with fat on top")
	var r3a := _drag_top(main, "br:br1:HAND")
	_check(bool(r3a.get("ok", false)), "level 3 heavy fat monkey attaches")
	var r3b := _drag_top(main, "mn:fat:HAND")
	_check(bool(r3b.get("ok", false)) and main._runtime.used == 2, "level 3 heavy path takes first normal")
	var r3c := _drag_top(main, "mn:n3:HAND")
	_check(bool(r3c.get("ok", false)) and main._runtime.used == 3, "level 3 heavy path takes second normal")
	var r3d := _drag_top(main, "mn:n2:HAND")
	_check(bool(r3d.get("ok", false)) and main._runtime.used == 4, "level 3 heavy path takes third normal")
	_check(not main._runtime.terminal_won, "heavy branch does not reach the moon")
	var overloaded := false
	for joint in main._runtime.joints.values():
		if String(joint.state) == "STRAINING" and bool(main._runtime.get_eval(String(joint.id)).get("overloaded", false)):
			overloaded = true
	_check(overloaded, "heavy path starts a real STRAINING joint")
	await process_frame
	_check(main.status_label.text == "咬牙坚持", "HUD warns that a joint is straining")

	var guard := 0
	while not main._runtime.break_pending and guard < 400:
		main._runtime.advance(1.0 / 60.0)
		guard += 1
	_check(main._runtime.break_pending, "overload window expires into a break")
	_check(main._runtime.restore_state == "IDLE", "fall begins before restore phases")
	await process_frame
	_check(main.reset_button.disabled, "reset is disabled during break/fall")
	var done_before: int = main._runtime.restore_done_serial
	guard = 0
	while main._runtime.restore_done_serial == done_before and guard < 400:
		main._runtime.advance(1.0 / 60.0)
		guard += 1
	_check(main._runtime.restore_done_serial == done_before + 1, "fall and four restore phases finish")
	_check(main._runtime.restore_state == "IDLE" and not main._runtime.break_pending, "restore returns to IDLE")
	_check(main._runtime.used == 0 and main._runtime.joints.is_empty(), "restore clears attempt mounts")
	_check(main._runtime.pile_stack == ["fat", "n1", "n2", "n3"], "restore sorts absent monkeys to pile tail")
	await process_frame
	_check(main.hint_label.text.contains("回到窝里"), "HUD explains that monkeys returned")
	_check(not main.reset_button.disabled, "reset becomes available again after restore")
	await process_frame
	_check(main._runtime.pile_stack == ["fat", "n1", "n2", "n3"], "restored pile stays stable for next attempt")

	# Correct route after restore: n3, n2, n1 on the branch.
	var r4a := _drag_top(main, "br:br1:HAND")
	_check(bool(r4a.get("ok", false)), "restored top n3 attaches to branch")
	var r4b := _drag_top(main, "mn:n3:HAND")
	_check(bool(r4b.get("ok", false)), "restored n2 attaches under n3")
	var r4c := _drag_top(main, "mn:n2:HAND")
	_check(bool(r4c.get("ok", false)) and main._runtime.terminal_won, "restored light path reaches the moon")
	_check(main._runtime.used == 3, "light path uses three normal monkeys")
	await create_timer(0.75).timeout
	_check(main.result_modal.visible, "level 3 result modal appears")
	_check(main.used_value_label.text == "3" and main.saved_value_label.text == "1", "level 3 result rows show used 3 and saved 1 (pool 4 - used 3)")
	_check(main.result_stars_label.text == "★★★", "level 3 win shows three stars")
	_check(main.next_button.text == "从头再玩", "last level primary button restarts the set")
	_check(main.result_best_label.text.contains("★★★"), "result shows best record for this level")
	var reopened := SaveStore.new(save_path)
	_check(reopened.best_for("slice-03-featherweight").get("stars", 0) == 3, "level 3 best persists on disk")

	# Retry from the result modal resets the attempt only; progress stays.
	main.retry_button.emit_signal("pressed")
	await process_frame
	_check(not main.result_modal.visible and not main._runtime.terminal_won, "retry hides result and restarts attempt")
	_check(main._runtime.used == 0 and main._runtime.pile_stack == ["n1", "n2", "n3", "fat"], "retry restores the fresh attempt")
	_check(main._save.best_for("slice-03-featherweight").get("stars", 0) == 3, "retry keeps saved best")

	main.queue_free()
	await process_frame
	print("RESULT passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
