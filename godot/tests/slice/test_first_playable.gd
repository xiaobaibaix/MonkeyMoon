## VERTICAL SLICE - NOT FOR PRODUCTION
## Validation Question: Can a player learn drag -> snap -> load window -> break ->
## restore -> win -> stars in three small levels with only touch intent?
## Date: 2026-12-21

extends SceneTree
## Headless acceptance tests for the thin first-playable slice.
## Run: godot --headless --path godot --script res://tests/slice/test_first_playable.gd

var _passed := 0
var _failed := 0
var _save_path := ""


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if condition:
		_passed += 1
		print("PASS  " + message)
	else:
		_failed += 1
		print("FAIL  " + message)


func _load_levels() -> Array:
	var paths := [
		"res://data/levels/slice/01-first-grip.json",
		"res://data/levels/slice/02-whole-team.json",
		"res://data/levels/slice/03-featherweight.json",
	]
	var out: Array = []
	for path in paths:
		var result := LevelJson.load_file(path)
		_check(bool(result.ok), "load %s: %s" % [path, String(result.get("error", ""))])
		if bool(result.ok):
			out.append(result.level)
	return out


func _attach(rt: AttemptRuntime, port_id: String) -> Dictionary:
	if rt.pile_stack.is_empty():
		return {"ok": false, "reason": "EMPTY_PILE"}
	var node_id := String(rt.pile_stack[-1])
	if not rt.begin_drag(node_id):
		return {"ok": false, "reason": "BEGIN_DRAG_FAILED"}
	var target := rt.snap_center_for(port_id, node_id)
	rt.drag_move(target)
	var result := rt.drag_release(target)
	if bool(result.get("ok", false)) and String(result.get("reason", "")) == "COMMITTED":
		_check(rt.dragging_id == "", "commit clears drag for " + node_id)
	return result


func _run() -> void:
	_save_path = "user://slice-test/save.json"
	var pre := SaveStore.new(_save_path)
	if FileAccess.file_exists(_save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_save_path))

	# --- pure parser / units ---
	var strict := StrictJson.new().parse("{\"a\": 1,}")
	_check(not bool(strict.ok), "StrictJson rejects trailing comma")
	strict = StrictJson.new().parse("{\"a\": 01}")
	_check(not bool(strict.ok), "StrictJson rejects leading zero")
	strict = StrictJson.new().parse("{\"a\": 1, \"a\": 2}")
	_check(not bool(strict.ok), "StrictJson rejects duplicate keys")
	strict = StrictJson.new().parse("{\"a\": [true, null, \"x\"]}")
	_check(bool(strict.ok), "StrictJson accepts ordinary JSON")
	_check(Units.tenths(Units.round1(1.45)) == 15, "Units half-up keeps 1.45 -> 1.5")
	_check(Units.window_of(50, 40) == 3.0, "overload ratio 1.25 gives 3.0 s window")
	_check(MonkeyCatalog.max_children("twintail") == 3, "twintail has hand+tails 3 children")

	var levels := _load_levels()
	if levels.size() != 3:
		print("FATAL: could not load three slice levels")
		quit(1)
		return

	# --- empty-subtree drop cancels, then level 1 wins and saves ---
	var save := SaveStore.new(_save_path)
	var rt := AttemptRuntime.new(levels[0], save)
	_check(rt.pile_stack == ["n1"], "L1 starts with n1 at the pool top")
	_check(rt.begin_drag("n1", Vector2(1.0, 4.0)), "L1 begins pool-top drag")
	rt.drag_move(Vector2(-10.0, 10.0))
	_check(rt.hover.is_empty(), "far drag has no snap candidate")
	var miss := rt.drag_release(Vector2(-10.0, 10.0))
	_check(not bool(miss.ok) and String(miss.reason) == "NO_PORT", "empty drop returns NO_PORT")
	_check(rt.pile_stack == ["n1"] and rt.used == 0 and rt.dragging_id == "", "empty drop returns top and writes no load")
	var first := _attach(rt, "br:br1:HAND")
	var second: Dictionary = {}
	_check(bool(first.ok) and bool(first.won), "L1 first normal reaches the moon")
	_check(rt.used == 1 and rt.terminal_won, "L1 win uses 1 monkey and latches terminal")
	_check(not rt.begin_drag("n1"), "terminal win blocks further picks")
	_check(bool(rt.win_settlement.get("record", {}).get("stars", 0) == 3), "L1 uses optimal -> 3 stars")
	_check(int(rt.win_settlement.get("remaining", -1)) == 0, "L1 remaining shows 0 saved monkeys")
	_check(int(save.best_for("slice-01-first-grip").get("stars", 0)) == 3, "L1 best result is written to save")

	# --- two monkeys: fat then normal, HAND chain, capacity ---
	rt = AttemptRuntime.new(levels[1], save)
	_check(rt.pile_stack == ["n_low", "fat_top"], "L2 pool order is bottom..top")
	_check(not rt.begin_drag("n_low"), "L2 cannot pick a covered pool monkey")
	first = _attach(rt, "br:br1:HAND")
	_check(bool(first.ok) and not rt.terminal_won, "L2 attaches the top fat first without a win")
	_check(rt.used == 1 and rt.joints.size() == 1, "L2 first mount counted")
	var fat_joint: Dictionary = rt.joints.values()[0]
	var fat_eval: Dictionary = rt.get_eval(String(fat_joint.id))
	_check(int(fat_eval.get("l_tenths", 0)) == 20 and int(fat_eval.get("c_tenths", 0)) == 40, "L2 fat joint load 20 <= capacity 40")
	second = _attach(rt, "mn:fat_top:HAND")
	_check(bool(second.ok) and rt.terminal_won, "L2 attaches normal under fat and reaches the moon")
	_check(rt.used == 2 and int(rt.win_settlement.get("record", {}).get("stars", 0)) == 3, "L2 uses 2 monkeys -> 3 stars")
	fat_eval = rt.get_eval(String(fat_joint.id))
	_check(int(fat_eval.get("l_tenths", 0)) == 30 and int(fat_eval.get("c_tenths", 0)) == 40, "L2 fat joint now carries 30/40 safely")

	# --- three monkeys: overload with fat, restore sorted, then win with normals ---
	rt = AttemptRuntime.new(levels[2], save)
	_check(rt.pile_stack == ["n1", "n2", "n3", "fat"], "L3 starts with fat on top of three normals")
	first = _attach(rt, "br:br1:HAND")
	_check(bool(first.ok) and not rt.terminal_won, "L3 fat attaches first, no win")
	second = _attach(rt, "mn:fat:HAND")
	_check(bool(second.ok) and not rt.terminal_won, "L3 n3 hangs below fat, no win yet")
	second = _attach(rt, "mn:n3:HAND")
	_check(bool(second.ok) and not rt.terminal_won, "L3 n2 hangs below n3, still no win")
	_check(rt.used == 3 and rt.joints.size() == 3, "L3 three monkeys mounted safely")
	var root_joint_id := String(rt.nodes["fat"].parent_joint)
	_check(String(rt.joints[root_joint_id].state) == "STABLE", "L3 root joint is STABLE at total weight 4/4")
	second = _attach(rt, "mn:n2:HAND")
	_check(bool(second.ok) and not bool(second.get("won", true)) and rt.used == 4, "L3 n1 hangs below n2 without winning")
	_check(String(rt.joints[root_joint_id].state) == "STRAINING", "L3 root enters STRAINING at 5/4")
	_check(is_equal_approx(float(rt.joints[root_joint_id].window_left), 3.0), "L3 window is 3.0 s")
	rt.advance(1.0 / 60.0)
	_check(float(rt.joints[root_joint_id].window_left) < 3.0 and float(rt.joints[root_joint_id].window_left) > 2.9, "logical tick decrements window by 1/60")
	var ticks := 0
	while not rt.break_pending and ticks < 300:
		rt.advance(1.0 / 60.0)
		ticks += 1
	_check(rt.break_pending, "window exhaustion breaks the root joint")
	_check(rt.fall_active and rt.restore_state == "IDLE", "break starts fall before restore is accepted")
	_check(rt.used == 4 and int(rt.joints[root_joint_id].state == "BROKEN"), "break keeps used until restore finish; joint BROKEN")
	_check(rt.nodes["fat"].state == "BROKEN" and rt.nodes["n3"].state == "BROKEN" and rt.nodes["n2"].state == "BROKEN" and rt.nodes["n1"].state == "BROKEN", "entire broken subtree is BROKEN")
	_check(not rt.begin_drag("n3"), "break_pending blocks drags")
	var fall_ticks := 0
	while rt.restore_state == "IDLE" and fall_ticks < 100:
		rt.advance(1.0 / 60.0)
		fall_ticks += 1
	_check(rt.restore_state == "PHASE1" and rt.input_locked, "fall hands off to PHASE1 and input lock")
	var phases: Dictionary = {}
	var restore_ticks := 0
	while rt.restore_state != "IDLE" and restore_ticks < 200:
		phases[rt.restore_state] = true
		rt.advance(1.0 / 60.0)
		restore_ticks += 1
	_check(rt.restore_state == "IDLE" and not rt.input_locked and not rt.break_pending, "restore returns to IDLE and unlocks input")
	_check(phases.has("PHASE1") and phases.has("PHASE2") and phases.has("PHASE3") and phases.has("PHASE4"), "all four restore phases were observed")
	_check(rt.pile_stack == ["fat", "n1", "n2", "n3"], "restore appends absent ids sorted -> fat,n1,n2,n3")
	_check(rt.used == 0 and rt.joints.is_empty() and rt.pile_stack[-1] == "n3", "restore clears chain/used and puts n3 on top")
	_check(rt.restore_done_serial == 1, "one restore completion is recorded")
	first = _attach(rt, "br:br1:HAND")
	_check(bool(first.ok) and not rt.terminal_won, "after restore n3 attaches to branch")
	second = _attach(rt, "mn:n3:HAND")
	_check(bool(second.ok) and not rt.terminal_won, "after restore n2 attaches to n3")
	second = _attach(rt, "mn:n2:HAND")
	_check(bool(second.ok) and rt.terminal_won and rt.used == 3, "three normals reach the moon after restore")
	_check(int(rt.win_settlement.get("record", {}).get("stars", 0)) == 3, "restored attempt with 3 used is optimal -> 3 stars")
	_check(int(save.best_for("slice-03-featherweight").get("used", 0)) == 3, "L3 best used=3 is saved")

	# --- fresh SaveStore/process-like reload ---
	var reopened := SaveStore.new(_save_path)
	_check(int(reopened.best_for("slice-01-first-grip").get("stars", 0)) == 3, "fresh SaveStore reloads L1 record")
	_check(int(reopened.best_for("slice-02-whole-team").get("used", 0)) == 2, "fresh SaveStore reloads L2 record")
	_check(int(reopened.best_for("slice-03-featherweight").get("stars", 0)) == 3, "fresh SaveStore reloads L3 record")
	var rt_again := AttemptRuntime.new(levels[0], reopened)
	_check(rt_again.terminal_won == false and rt_again.pile_stack == ["n1"], "new attempt starts fresh while best save remains")
	rt_again.restart_attempt()
	_check(rt_again.used == 0 and rt_again.pile_stack == ["n1"], "restart_attempt restores initial pool order")

	print("RESULT passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
