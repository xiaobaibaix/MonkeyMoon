## VERTICAL SLICE - NOT FOR PRODUCTION
## Chain-tip reattach: pick a mounted tip again, change port, cancel back to the
## origin, or drag it to the pile to take it back (R6 / R6b).
## Run: godot --headless --path godot --script res://tests/slice/test_reattach.gd

extends SceneTree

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


func _load_level(path: String) -> Dictionary:
	var result := LevelJson.load_file(path)
	_check(bool(result.ok), "load %s: %s" % [path, String(result.get("error", ""))])
	return result.get("level", {})


func _attach(rt: AttemptRuntime, port_id: String) -> Dictionary:
	if rt.pile_stack.is_empty():
		return {"ok": false, "reason": "EMPTY_PILE"}
	var node_id := String(rt.pile_stack[-1])
	if not rt.begin_drag(node_id):
		return {"ok": false, "reason": "BEGIN_DRAG_FAILED"}
	var target := rt.snap_center_for(port_id, node_id)
	rt.drag_move(target)
	return rt.drag_release(target)


func _pick_mounted(rt: AttemptRuntime, node_id: String) -> bool:
	return rt.begin_drag(node_id, rt.nodes[node_id].position)


func _run() -> void:
	var l3 := _load_level("res://data/levels/slice/03-featherweight.json")

	# --- a mounted tip can be picked again; a node with a child cannot ---
	var rt := AttemptRuntime.new(l3)
	_check(bool(_attach(rt, "br:br1:HAND").get("ok", false)), "mount n1 on br1")
	_check(bool(_attach(rt, "mn:n1:HAND").get("ok", false)), "mount n2 on n1")
	_check(rt.used == 2, "used is 2 after two mounts")
	_check(rt.can_pick("n2"), "chain tip n2 can be picked again")
	_check(not rt.can_pick("n1"), "n1 has a child and is locked")
	_check(rt.can_pick("n3") == false, "n3 is not the pile top")

	# --- cancel returns the tip to its original slot (no writes) ---
	var n2_pos: Vector2 = rt.nodes["n2"].position
	var joints_before := rt.joints.size()
	var version_before := rt.chain_version
	_check(_pick_mounted(rt, "n2"), "pick mounted tip n2")
	_check(rt.drag_origin == "MOUNTED", "drag_origin records Mounted")
	rt.drag_move(Vector2(-4.0, 8.0))
	var cancelled := rt.drag_release(Vector2(-4.0, 8.0))
	_check(not bool(cancelled.get("ok", false)), "empty release is rejected")
	_check(String(rt.nodes["n2"].position_state) == "Mounted", "cancel restores position_state Mounted")
	_check(String(rt.nodes["n2"].state) == "PRE_PLACED", "cancel keeps state PRE_PLACED")
	_check(rt.nodes["n2"].position == n2_pos, "cancel returns to the original center")
	_check(rt.used == 2, "cancel does not change used")
	_check(rt.joints.size() == joints_before, "cancel does not change joints")
	_check(rt.chain_version == version_before, "cancel does not bump chain_version")
	_check(rt.dragging_id == "" and rt.drag_origin == "", "cancel clears drag state")
	_check(rt.can_pick("n2"), "n2 is pickable again after cancel")

	# --- drag the tip to the pile: detach, refund, push to pile top ---
	_check(_pick_mounted(rt, "n2"), "pick n2 again")
	rt.drag_move(Vector2(4.0, 0.0))
	_check(rt.hover.is_empty(), "pile drop does not need a port")
	var detached := rt.drag_release(Vector2(4.0, 0.0))
	_check(bool(detached.get("ok", false)), "detach to pile succeeds")
	_check(String(detached.get("reason", "")) == "DETACHED", "detach reason is DETACHED")
	_check(rt.used == 1, "detach refunds used")
	_check(rt.pile_stack == ["n2"], "detached monkey is pushed to pile top")
	_check(String(rt.nodes["n2"].state) == "UNPLACED" and String(rt.nodes["n2"].position_state) == "Available", "detached node is back to Available/UNPLACED")
	_check(String(rt.nodes["n2"].parent_joint) == "", "detached node has no parent joint")
	_check(String(rt.nodes["n1"].state) == "PRE_PLACED", "parent falls back to PRE_PLACED")
	_check(rt.joints.size() == 1, "only the br1 joint remains")
	_check(rt.chain_version > version_before, "detach bumps chain_version")
	_check(rt.can_pick("n2"), "detached n2 is pickable from the pile")

	# --- refund then re-submit the same monkey counts +1 again ---
	_check(bool(_attach(rt, "mn:n1:HAND").get("ok", false)), "re-mount n2 on n1")
	_check(rt.used == 2, "re-submitting the refunded monkey counts again")
	_check(rt.pile_stack.is_empty(), "pile is empty after re-mount")

	# --- change port on a twintail (three child ports) ---
	var twin_level: Dictionary = l3.duplicate(true)
	twin_level.pool = [
		{"id": "tt", "kind": "twintail", "sick": false, "decoy": false},
		{"id": "a", "kind": "normal", "sick": false, "decoy": false},
		{"id": "b", "kind": "normal", "sick": false, "decoy": false},
	]
	var rt2 := AttemptRuntime.new(twin_level)
	_check(bool(_attach(rt2, "br:br1:HAND").get("ok", false)), "mount twintail on br1")
	_check(bool(_attach(rt2, "mn:tt:HAND").get("ok", false)), "mount a on twintail HAND")
	_check(rt2.used == 2 and rt2.joints.size() == 2, "two joints after twintail chain")
	_check(rt2.can_pick("a"), "a is a pickable tip")
	_check(not rt2.can_pick("tt"), "twintail has a child and is locked")
	var old_joint := String(rt2.nodes["a"].parent_joint)
	_check(_pick_mounted(rt2, "a"), "pick a from twintail HAND")
	var tail_target := rt2.snap_center_for("mn:tt:TAIL_A", "a")
	rt2.drag_move(tail_target)
	_check(not rt2.hover.is_empty() and bool(rt2.hover.get("allowed", false)), "TAIL_A is an allowed hover target")
	var moved := rt2.drag_release(tail_target)
	_check(bool(moved.get("ok", false)) and String(moved.get("reason", "")) == "COMMITTED", "reattach to TAIL_A commits")
	_check(rt2.used == 2, "reattach does not change used")
	_check(rt2.joints.size() == 2, "reattach replaces the old joint, count unchanged")
	_check(not rt2.joints.has(old_joint), "old joint is gone")
	_check(String(rt2.nodes["a"].parent_joint) != old_joint, "a has a new parent joint")
	_check(String(rt2.joints[String(rt2.nodes["a"].parent_joint)].parent_port_id) == "mn:tt:TAIL_A", "new joint is on TAIL_A")
	_check(rt2.nodes["tt"].child_joints.size() == 1, "twintail still has one child")
	_check(String(rt2.nodes["tt"].state) == "MOUNTED", "twintail stays MOUNTED")
	_check(String(rt2.nodes["a"].position_state) == "Mounted" and rt2.dragging_id == "", "drag state cleared after reattach")
	_check(not bool(rt2.commit_check("mn:tt", "a", "mn:tt:TAIL_B", old_joint).get("ok", false)), "stale replacing_joint is rejected")
	_check(String(rt2.commit_check("mn:tt", "a", "mn:tt:TAIL_B", old_joint).get("reason", "")) == "PROTECTED", "stale replacing_joint returns PROTECTED")

	# --- a mounted decoy can never be picked ---
	var decoy_level: Dictionary = l3.duplicate(true)
	decoy_level.pool = [
		{"id": "tt", "kind": "twintail", "sick": false, "decoy": false},
		{"id": "d", "kind": "normal", "sick": false, "decoy": true},
	]
	var rt3 := AttemptRuntime.new(decoy_level)
	_check(bool(_attach(rt3, "br:br1:HAND").get("ok", false)), "decoy level: mount twintail")
	_check(bool(_attach(rt3, "mn:tt:HAND").get("ok", false)), "decoy level: mount decoy")
	_check(not rt3.can_pick("d"), "mounted decoy tip cannot be picked")
	_check(not bool(rt3.commit_check("mn:tt", "d", "mn:tt:TAIL_A", String(rt3.nodes["d"].parent_joint)).get("ok", false)), "decoy reattach is rejected")
	_check(String(rt3.commit_check("mn:tt", "d", "mn:tt:TAIL_A", String(rt3.nodes["d"].parent_joint)).get("reason", "")) == "PROTECTED", "decoy reattach returns PROTECTED")

	# --- detaching the tip of an overloaded chain lets the rest recover ---
	var rt4 := AttemptRuntime.new(l3)
	_check(bool(_attach(rt4, "br:br1:HAND").get("ok", false)), "overload: fat on br1")
	_check(bool(_attach(rt4, "mn:fat:HAND").get("ok", false)), "overload: n3 on fat")
	_check(bool(_attach(rt4, "mn:n3:HAND").get("ok", false)), "overload: n2 on n3")
	_check(bool(_attach(rt4, "mn:n2:HAND").get("ok", false)), "overload: n1 on n2")
	_check(rt4.used == 4, "overload: used is 4")
	_check(String(rt4.joints[String(rt4.nodes["n1"].parent_joint)].state) == "STRAINING", "overload: n1 joint is STRAINING")
	_check(_pick_mounted(rt4, "n1"), "overload: n1 tip is pickable")
	rt4.drag_move(Vector2(4.0, 0.0))
	var recovered := rt4.drag_release(Vector2(4.0, 0.0))
	_check(bool(recovered.get("ok", false)) and String(recovered.get("reason", "")) == "DETACHED", "overload: n1 detaches to pile")
	_check(rt4.used == 3, "overload: used drops to 3 after detach")
	var any_straining := false
	for joint in rt4.joints.values():
		if String(joint.state) == "STRAINING":
			any_straining = true
	_check(not any_straining, "overload: remaining chain is no longer STRAINING")
	_check(not rt4.terminal_won, "overload: detach does not win")
	_check(rt4.pile_stack == ["n1"], "overload: n1 is on pile top")

	# --- after a win everything is frozen ---
	var l1 := _load_level("res://data/levels/slice/01-first-grip.json")
	var rt5 := AttemptRuntime.new(l1)
	_check(bool(_attach(rt5, "br:br1:HAND").get("ok", false)), "win: mount n1")
	_check(rt5.terminal_won, "win: level 1 wins")
	_check(not rt5.can_pick("n1"), "win: mounted tip is frozen")
	_check(not bool(_pick_mounted(rt5, "n1")), "win: begin_drag is rejected")

	print("RESULT passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
