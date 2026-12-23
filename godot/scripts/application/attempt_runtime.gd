## VERTICAL SLICE - NOT FOR PRODUCTION
## Validation Question: Can a player learn drag -> snap -> load window -> break ->
## restore -> win -> stars in three small levels with only touch intent?
## Date: 2026-12-21

class_name AttemptRuntime
extends RefCounted
## Thin-slice attempt orchestrator. It applies the approved GDD rules for the
## supported subset: pool-top drag, snap attach, load/window, single break,
## overload restore, win settlement and mainline best-score save.
## OUT OF SCOPE in this slice: shelf, reattach/replacing, LIFT/supporters,
## paused time, decoy protection, daily timeout, branch grip, full fail record.

const LOGICAL_TICK := 1.0 / 60.0
const TICK_MAX_STEPS := 4
const SNAP_ENTER := 0.6
const FALL_DELAY := 0.45
const RESTORE_ENDS := [0.4, 0.9, 1.5, 1.8]
const RESTORE_SOURCE_OVERLOAD := "OVERLOAD"

var level: Dictionary
var save_store: SaveStore = null
var load_solver: LoadEvaluator = LoadEvaluator.new()

var pool_order_initial: Array = []
var nodes: Dictionary = {}
var joints: Dictionary = {}
var pile_stack: Array = []
var pile_snapshot: Array = []
var snapshot_frozen: bool = false

var used: int = 0
var decoy_used: int = 0
var chain_version: int = 0
var terminal_won: bool = false
var last_win: Dictionary = {}
var win_settlement: Dictionary = {}
var break_pending: bool = false
var restore_state: String = "IDLE"
var restore_source: String = ""
var restore_elapsed: float = 0.0
var restore_phase: int = 0
var input_locked: bool = false
var timeout_closed: bool = false

var fall_active: bool = false
var fall_elapsed: float = 0.0
var fall_duration: float = FALL_DELAY
var fall_nodes: Array = []
var fall_joint_id: String = ""

var dragging_id: String = ""
var drag_center: Vector2 = Vector2.ZERO
var hover: Dictionary = {}
var drag_origin: String = ""
var drag_origin_joint: String = ""
var drag_origin_center: Vector2 = Vector2.ZERO

var tick_accum: float = 0.0
var monotonic_t: int = 0
var win_serial: int = 0
var restore_done_serial: int = 0
var last_result: Dictionary = {}
var last_reason: String = ""

var _joint_serial: int = 0
var _evals: Dictionary = {}


func _init(p_level: Dictionary, p_save_store: SaveStore = null) -> void:
	level = p_level
	save_store = p_save_store
	pool_order_initial = []
	for item in level.pool:
		pool_order_initial.append(String(item.id))
	_restart_state()


func _restart_state() -> void:
	nodes = {}
	for item in level.pool:
		var id := String(item.id)
		nodes[id] = {
			"id": id,
			"kind_id": String(item.kind),
			"sick": bool(item.sick),
			"decoy": bool(item.decoy),
			"state": "UNPLACED",
			"position_state": "Available",
			"position": Vector2.ZERO,
			"parent_joint": "",
			"child_joints": [],
		}
	joints = {}
	pile_stack = pool_order_initial.duplicate()
	pile_snapshot = pile_stack.duplicate()
	snapshot_frozen = false
	used = 0
	decoy_used = 0
	chain_version += 1
	terminal_won = false
	last_win = {}
	win_settlement = {}
	break_pending = false
	restore_state = "IDLE"
	restore_source = ""
	restore_elapsed = 0.0
	restore_phase = 0
	input_locked = false
	timeout_closed = false
	fall_active = false
	fall_elapsed = 0.0
	fall_duration = FALL_DELAY
	fall_nodes = []
	fall_joint_id = ""
	dragging_id = ""
	drag_center = Vector2.ZERO
	hover = {}
	drag_origin = ""
	drag_origin_joint = ""
	drag_origin_center = Vector2.ZERO
	tick_accum = 0.0
	last_result = {}
	last_reason = ""
	_joint_serial = 0
	_evals = {}
	load_solver.invalidate()


func restart_attempt() -> void:
	# Same as #10 R1b for this subset: rebuild from level JSON, keep best saves.
	_restart_state()


# ---------------------------------------------------------------------------
# Queries / DTO helpers
# ---------------------------------------------------------------------------

func _wind_active() -> bool:
	return float(level.get("wind", 0.0)) > 0.0


func _placement_dict() -> Dictionary:
	var placements: Dictionary = {}
	for nid in nodes:
		var n: Dictionary = nodes[nid]
		if String(n.position_state) == "Mounted" and (String(n.state) in ["PRE_PLACED", "MOUNTED"]):
			placements["mn:" + String(nid)] = n.position
	return placements


func all_ports() -> Array:
	return LevelGeometry.ports_at(level, _placement_dict())


func _occupied_port_ids() -> Dictionary:
	var occupied: Dictionary = {}
	for jid in joints:
		var j: Dictionary = joints[jid]
		if String(j.state) == "BROKEN":
			continue
		occupied[String(j.parent_port_id)] = true
	return occupied


func free_ports() -> Array:
	var occupied := _occupied_port_ids()
	var out: Array = []
	for port in all_ports():
		if not occupied.has(String(port.id)):
			out.append(port)
	return out


func _find_port(port_id: String) -> Dictionary:
	for port in all_ports():
		if String(port.id) == port_id:
			return port
	return {}


func _child_count(node_id: String) -> int:
	if not nodes.has(node_id):
		return 0
	var count := 0
	for jid in nodes[node_id].child_joints:
		if joints.has(jid) and String(joints[jid].state) != "BROKEN":
			count += 1
	return count


func _parent_is_attached(parent_owner: String) -> bool:
	if parent_owner.begins_with("br:"):
		for branch in level.branches:
			if "br:" + String(branch.id) == parent_owner:
				return true
		return false
	if parent_owner.begins_with("mn:"):
		var nid := parent_owner.substr(3)
		if not nodes.has(nid):
			return false
		var n: Dictionary = nodes[nid]
		return String(n.position_state) == "Mounted" and (String(n.state) in ["PRE_PLACED", "MOUNTED"])
	return false


func _is_in_subtree(ancestor_id: String, target_id: String) -> bool:
	var cur := target_id
	while cur != "":
		if cur == ancestor_id:
			return true
		if not nodes.has(cur):
			return false
		var jid := String(nodes[cur].parent_joint)
		if jid == "" or not joints.has(jid):
			return false
		var owner := String(joints[jid].parent_owner)
		if not owner.begins_with("mn:"):
			return false
		cur = owner.substr(3)
	return false


func can_pick(node_id: String) -> bool:
	if terminal_won or break_pending or input_locked or restore_state != "IDLE":
		return false
	if dragging_id != "" or not nodes.has(node_id):
		return false
	var n: Dictionary = nodes[node_id]
	if String(n.position_state) == "Available":
		if String(n.state) != "UNPLACED":
			return false
		return pile_stack.size() > 0 and String(pile_stack[-1]) == node_id
	if String(n.position_state) != "Mounted":
		return false
	# R6/R6b: a mounted chain tip can be picked up again to change port or to be
	# taken back. Anything with a child, a decoy, or a lifted tip is locked.
	if String(n.state) != "PRE_PLACED":
		return false
	if bool(n.get("decoy", false)):
		return false
	if _child_count(node_id) > 0:
		return false
	var jid := String(n.parent_joint)
	if jid == "" or not joints.has(jid):
		return false
	var j: Dictionary = joints[jid]
	if String(j.state) == "BROKEN" or String(j.get("supporter", "")) != "":
		return false
	return true


func snap_center_for(port_id: String, piece_id: String) -> Vector2:
	if not nodes.has(piece_id):
		return Vector2.INF
	var port := _find_port(port_id)
	if port.is_empty():
		return Vector2.INF
	return LevelGeometry.snap_center(port, String(nodes[piece_id].kind_id))


func get_eval(joint_id: String) -> Dictionary:
	_ensure_evals()
	return _evals.get(joint_id, {})


func _ensure_evals() -> void:
	_evals = load_solver.evaluate_all({"nodes": nodes, "joints": joints}, chain_version, _wind_active())


# ---------------------------------------------------------------------------
# Drag / snap / commit
# ---------------------------------------------------------------------------

func begin_drag(node_id: String, start_center: Vector2 = Vector2.ZERO) -> bool:
	if not can_pick(node_id):
		return false
	var n: Dictionary = nodes[node_id]
	if String(n.position_state) == "Mounted":
		drag_origin = "MOUNTED"
		drag_origin_joint = String(n.parent_joint)
		drag_origin_center = n.position
	else:
		drag_origin = "POOL"
		drag_origin_joint = ""
		drag_origin_center = Vector2.ZERO
		pile_stack.pop_back()
	n.position_state = "Dragging"
	n.position = start_center
	dragging_id = node_id
	drag_center = start_center
	hover = {}
	return true


func drag_move(center: Vector2) -> void:
	if dragging_id == "":
		return
	drag_center = center
	hover = _hover_at(center)


func cancel_drag() -> bool:
	if dragging_id == "":
		return false
	var nid := dragging_id
	var n: Dictionary = nodes[nid]
	if drag_origin == "MOUNTED":
		# 回起点：链尖回到原来的关节与位置（结构未动）。
		n.position_state = "Mounted"
		n.position = drag_origin_center
	else:
		n.position_state = "Available"
		n.state = "UNPLACED"
		n.position = Vector2.ZERO
		pile_stack.append(nid)
	dragging_id = ""
	drag_center = Vector2.ZERO
	hover = {}
	drag_origin = ""
	drag_origin_joint = ""
	drag_origin_center = Vector2.ZERO
	return true


func _entry_better(a: Dictionary, b: Dictionary) -> bool:
	if absf(float(a.distance) - float(b.distance)) > 1e-9:
		return float(a.distance) < float(b.distance)
	return String(a.port.id) < String(b.port.id)


func _hover_at(center: Vector2) -> Dictionary:
	if dragging_id == "" or not nodes.has(dragging_id):
		return {}
	var piece: Dictionary = nodes[dragging_id]
	var best_ok: Dictionary = {}
	var best_bad: Dictionary = {}
	var replacing := drag_origin_joint if drag_origin == "MOUNTED" else ""
	for port in all_ports():
		if not LevelGeometry.is_legal(port, String(piece.kind_id)):
			continue
		var target_center := LevelGeometry.snap_center(port, String(piece.kind_id))
		var distance := center.distance_to(target_center)
		if distance > SNAP_ENTER + 1e-9:
			continue
		var check: Dictionary = commit_check(String(port.owner_id), dragging_id, String(port.id), replacing)
		var entry := {
			"port": port,
			"target_center": target_center,
			"distance": distance,
			"allowed": bool(check.ok),
			"reason": String(check.reason),
			"check": check,
		}
		if bool(check.ok):
			if best_ok.is_empty() or _entry_better(entry, best_ok):
				best_ok = entry
		elif best_bad.is_empty() or _entry_better(entry, best_bad):
			best_bad = entry
	if not best_ok.is_empty():
		return best_ok
	return best_bad


func _result(ok: bool, reason: String, allowed_load: int = 0, load_after: int = 0) -> Dictionary:
	return {"ok": ok, "reason": reason, "allowed_load": allowed_load, "load_after": load_after}


func _preview_load(port: Dictionary, piece_id: String, replacing_joint: String = "") -> Dictionary:
	# Snapshot/copy for a read-only structural preview. No live state is touched.
	var temp_nodes: Dictionary = nodes.duplicate(true)
	var temp_joints: Dictionary = joints.duplicate(true)
	if replacing_joint != "" and temp_joints.has(replacing_joint):
		var old: Dictionary = temp_joints[replacing_joint]
		var old_owner := String(old.parent_owner)
		if old_owner.begins_with("mn:") and temp_nodes.has(old_owner.substr(3)):
			temp_nodes[old_owner.substr(3)].child_joints.erase(replacing_joint)
		temp_joints.erase(replacing_joint)
	var p: Dictionary = temp_nodes[piece_id]
	var center := LevelGeometry.snap_center(port, String(p.kind_id))
	p.position = center
	p.state = "PRE_PLACED"
	p.position_state = "Mounted"
	p.parent_joint = "__preview__"
	temp_joints["__preview__"] = {
		"id": "__preview__",
		"state": "PRE",
		"window_left": 0.0,
		"window_total": 0.0,
		"parent_owner": String(port.owner_id),
		"child_node": piece_id,
		"parent_port_id": String(port.id),
		"parent_anchor": port.anchor_grid,
		"child_anchor": port.anchor_grid,
	}
	var preview_solver := LoadEvaluator.new()
	return preview_solver.evaluate_all({"nodes": temp_nodes, "joints": temp_joints}, chain_version + 1, _wind_active())


func commit_check(parent_owner: String, piece_id: String, port_id: String, replacing_joint: String = "") -> Dictionary:
	# Slice subset: named reasons, pool mount + chain-tip reattach (replacing_joint).
	if terminal_won or break_pending or input_locked or restore_state != "IDLE":
		return _result(false, "TERMINAL")
	if not nodes.has(piece_id):
		return _result(false, "NO_PORT")
	var piece: Dictionary = nodes[piece_id]
	if bool(piece.get("decoy", false)):
		return _result(false, "PROTECTED")
	var old_jid := String(piece.parent_joint)
	if replacing_joint != "":
		if replacing_joint != old_jid or old_jid == "" or not joints.has(old_jid):
			return _result(false, "PROTECTED")
		var old_j: Dictionary = joints[old_jid]
		if String(old_j.state) == "BROKEN" or String(old_j.get("supporter", "")) != "":
			return _result(false, "PROTECTED")
		if _child_count(piece_id) > 0 or String(piece.state) != "PRE_PLACED":
			return _result(false, "PROTECTED")
	elif String(piece.state) != "UNPLACED":
		return _result(false, "CYCLE")
	if not _parent_is_attached(parent_owner):
		return _result(false, "NOT_MOUNTED")
	var port := _find_port(port_id)
	if port.is_empty() or String(port.owner_id) != parent_owner:
		return _result(false, "NO_PORT")
	if not LevelGeometry.is_legal(port, String(piece.kind_id)):
		return _result(false, "NO_PORT")
	var occupied := _occupied_port_ids()
	if replacing_joint != "":
		# The old joint is excluded from the occupancy/cycle/capacity checks.
		occupied.erase(String(joints[replacing_joint].parent_port_id))
	if occupied.has(port_id):
		return _result(false, "PORT_TAKEN")
	if parent_owner.begins_with("mn:"):
		var parent_id := parent_owner.substr(3)
		if parent_id == piece_id or _is_in_subtree(piece_id, parent_id):
			return _result(false, "CYCLE")
		var pkind := String(nodes[parent_id].kind_id)
		var child_total := _child_count(parent_id)
		if replacing_joint != "" and String(joints[replacing_joint].parent_owner) == parent_owner:
			child_total -= 1
		if child_total >= MonkeyCatalog.max_children(pkind):
			return _result(false, "PORT_TAKEN")
	var evals := _preview_load(port, piece_id, replacing_joint)
	var new_eval: Dictionary = evals.get("__preview__", {})
	var would_warn := false
	for jid in evals:
		if bool(evals[jid].get("overloaded", false)):
			would_warn = true
	return _result(true, "OVERLOAD_WARN" if would_warn else "NONE", int(new_eval.get("c_tenths", 0)), int(new_eval.get("l_tenths", 0)))


func _in_pile_rect(grid_point: Vector2) -> bool:
	return LevelGeometry.pile_rect(float(level.water_y)).has_point(grid_point)


func _detach_joint(jid: String) -> void:
	# 删除一个关节，并把父节点在失去最后一个下家时回退到 PRE_PLACED。
	if not joints.has(jid):
		return
	var j: Dictionary = joints[jid]
	var parent_owner := String(j.parent_owner)
	joints.erase(jid)
	if parent_owner.begins_with("mn:"):
		var pid := parent_owner.substr(3)
		if nodes.has(pid):
			var parent: Dictionary = nodes[pid]
			parent.child_joints.erase(jid)
			if parent.child_joints.is_empty() and String(parent.parent_joint) != "" and String(parent.state) == "MOUNTED":
				parent.state = "PRE_PLACED"


func detach_tip(node_id: String) -> bool:
	# R6b: the only structural way to take a mounted chain tip back off the tree.
	if terminal_won or break_pending or input_locked or restore_state != "IDLE":
		return false
	if not nodes.has(node_id):
		return false
	var n: Dictionary = nodes[node_id]
	if String(n.state) != "PRE_PLACED" or bool(n.get("decoy", false)):
		return false
	if _child_count(node_id) > 0:
		return false
	var jid := String(n.parent_joint)
	if jid == "" or not joints.has(jid):
		return false
	var j: Dictionary = joints[jid]
	if String(j.state) == "BROKEN" or String(j.get("supporter", "")) != "":
		return false
	_detach_joint(jid)
	n.state = "UNPLACED"
	n.position_state = "Available"
	n.position = Vector2.ZERO
	n.parent_joint = ""
	used -= 1
	chain_version += 1
	_refresh_load_state()
	pile_stack.append(node_id)
	if dragging_id == node_id:
		dragging_id = ""
		drag_center = Vector2.ZERO
		hover = {}
		drag_origin = ""
		drag_origin_joint = ""
		drag_origin_center = Vector2.ZERO
	return true


func drag_release(center: Vector2) -> Dictionary:
	if dragging_id == "":
		return _result(false, "NOT_DRAGGING")
	drag_center = center
	if drag_origin == "MOUNTED" and _in_pile_rect(center):
		if detach_tip(dragging_id):
			return {"ok": true, "reason": "DETACHED", "joint_id": "", "won": false}
		cancel_drag()
		return _result(false, "PROTECTED")
	hover = _hover_at(center)
	if hover.is_empty():
		cancel_drag()
		return _result(false, "NO_PORT")
	if not bool(hover.allowed):
		var why := String(hover.reason)
		cancel_drag()
		return _result(false, why)
	var port: Dictionary = hover.port
	var replacing := drag_origin_joint if drag_origin == "MOUNTED" else ""
	var check := commit_check(String(port.owner_id), dragging_id, String(port.id), replacing)
	if not bool(check.ok):
		cancel_drag()
		return check
	var piece_id := dragging_id
	var result := _commit_mount(piece_id, port, replacing)
	return result


func _commit_mount(piece_id: String, port: Dictionary, replacing_joint: String = "") -> Dictionary:
	var piece: Dictionary = nodes[piece_id]
	if replacing_joint != "":
		# R6 换位重挂：旧关节被替换，used 不增不减。
		_detach_joint(replacing_joint)
	var center := LevelGeometry.snap_center(port, String(piece.kind_id))
	piece.position = center
	var jid := "j%03d_%s" % [_joint_serial, piece_id]
	_joint_serial += 1
	joints[jid] = {
		"id": jid,
		"state": "PRE",
		"window_left": 0.0,
		"window_total": 0.0,
		"parent_owner": String(port.owner_id),
		"child_node": piece_id,
		"parent_port_id": String(port.id),
		"parent_anchor": port.anchor_grid,
		"child_anchor": port.anchor_grid,
		"supporter": "",
	}
	piece.state = "PRE_PLACED"
	piece.position_state = "Mounted"
	piece.parent_joint = jid
	if String(port.owner_id).begins_with("mn:"):
		var parent_id := String(port.owner_id).substr(3)
		var parent: Dictionary = nodes[parent_id]
		parent.child_joints.append(jid)
		parent.state = "MOUNTED"
	if replacing_joint == "":
		used += 1
		if bool(piece.decoy):
			decoy_used += 1
	if dragging_id == piece_id:
		dragging_id = ""
		drag_center = Vector2.ZERO
		hover = {}
		drag_origin = ""
		drag_origin_joint = ""
		drag_origin_center = Vector2.ZERO
	chain_version += 1
	_refresh_load_state()
	var candidate := _find_win_candidate()
	if not candidate.is_empty():
		_accept_win(candidate)
	return {"ok": true, "reason": "COMMITTED", "joint_id": jid, "won": terminal_won}


func _refresh_load_state() -> void:
	_ensure_evals()
	for jid in joints:
		var j: Dictionary = joints[jid]
		if String(j.state) == "BROKEN":
			continue
		var ev: Dictionary = _evals.get(jid, {})
		if ev.is_empty():
			continue
		if bool(ev.overloaded):
			if String(j.state) != "STRAINING":
				j.state = "STRAINING"
				var t := Units.window_of(int(ev.l_tenths), int(ev.c_tenths))
				j.window_left = t
				j.window_total = t
		else:
			j.state = "STABLE"
			j.window_left = 0.0
			j.window_total = 0.0


# ---------------------------------------------------------------------------
# Win, gate, settlement
# ---------------------------------------------------------------------------

func _find_win_candidate() -> Dictionary:
	if terminal_won or break_pending or input_locked or restore_state != "IDLE":
		return {}
	return MoonReach.find_candidate(level, nodes, free_ports())


func _accept_win(candidate: Dictionary) -> void:
	if terminal_won:
		return
	var stars := StarRules.stars_for(used, int(level.optimal), decoy_used)
	monotonic_t += 1
	var event := {
		"level_id": String(level.id),
		"used": used,
		"decoy_used": decoy_used,
		"path_tip_id": String(candidate.port_id),
		"path_tip_node_id": String(candidate.node_id),
		"point": candidate.point,
		"t": monotonic_t,
	}
	var record := {
		"level_id": String(level.id),
		"act": int(level.act),
		"stars": stars,
		"used": used,
		"decoy_used": decoy_used,
		"t_win": monotonic_t,
		"won_at": _utc_now_iso(),
	}
	terminal_won = true
	last_win = event
	win_settlement = {
		"record": record,
		"optimal": int(level.optimal),
		"pool": level.pool.size(),
		"remaining": level.pool.size() - used,
	}
	last_result = win_settlement
	if save_store != null:
		save_store.record_win(record)
	win_serial += 1


static func _utc_now_iso() -> String:
	var now := Time.get_unix_time_from_system()
	var seconds := int(now)
	var millis := int((now - float(seconds)) * 1000.0)
	return Time.get_datetime_string_from_unix_time(seconds, true) + ".%03dZ" % millis


# ---------------------------------------------------------------------------
# Fixed logical tick, window exhaustion, fall, restore
# ---------------------------------------------------------------------------

func advance(dt: float) -> void:
	monotonic_t += 1
	if dt <= 0.0 or terminal_won:
		return
	if restore_state != "IDLE":
		_advance_restore(dt)
		return
	if break_pending:
		if fall_active:
			fall_elapsed += dt
			if fall_elapsed >= fall_duration:
				fall_active = false
				_begin_restore(RESTORE_SOURCE_OVERLOAD)
		return
	if input_locked:
		return
	tick_accum += dt
	var steps := 0
	while tick_accum + 1e-9 >= LOGICAL_TICK and steps < TICK_MAX_STEPS:
		tick_accum -= LOGICAL_TICK
		steps += 1
		_logical_tick()
		if terminal_won or break_pending or restore_state != "IDLE":
			break
	if tick_accum > LOGICAL_TICK:
		tick_accum = fmod(tick_accum, LOGICAL_TICK)


func _logical_tick() -> void:
	if terminal_won or break_pending or input_locked:
		return
	for jid in joints:
		var j: Dictionary = joints[jid]
		if String(j.state) != "STRAINING":
			continue
		if float(j.window_left) > 0.0:
			j.window_left = maxf(0.0, float(j.window_left) - LOGICAL_TICK)
			if float(j.window_left) < 1e-6:
				j.window_left = 0.0
	# Entry B: win check precedes any break selection/write on this tick.
	if not terminal_won:
		var candidate := _find_win_candidate()
		if not candidate.is_empty():
			if dragging_id != "":
				cancel_drag()
			_accept_win(candidate)
			return
	_ensure_evals()
	var exhausted: Array = []
	for jid in joints:
		var j: Dictionary = joints[jid]
		if String(j.state) != "STRAINING" or float(j.window_left) > 0.0:
			continue
		var ev: Dictionary = _evals.get(jid, {})
		if not ev.is_empty() and bool(ev.overloaded):
			exhausted.append(String(jid))
	if exhausted.is_empty():
		return
	exhausted.sort_custom(func(a, b): return _break_before(String(a), String(b)))
	_trigger_break(String(exhausted[0]))


func _break_before(a: String, b: String) -> bool:
	var ja: Dictionary = joints[a]
	var jb: Dictionary = joints[b]
	var wa := float(ja.window_left)
	var wb := float(jb.window_left)
	if absf(wa - wb) > 1e-9:
		return wa < wb
	var da := _joint_depth(a)
	var db := _joint_depth(b)
	if da != db:
		return da < db
	return a < b


func _joint_depth(jid: String) -> int:
	var depth := 0
	if not joints.has(jid):
		return 0
	var node_id := String(joints[jid].child_node)
	var cur_joint := String(nodes[node_id].parent_joint)
	while cur_joint != "" and joints.has(cur_joint):
		depth += 1
		var owner := String(joints[cur_joint].parent_owner)
		if not owner.begins_with("mn:"):
			break
		node_id = owner.substr(3)
		cur_joint = String(nodes[node_id].parent_joint)
	return depth


func _collect_subtree(root_id: String, out: Array, seen: Dictionary) -> void:
	if not nodes.has(root_id) or seen.has(root_id):
		return
	seen[root_id] = true
	out.append(root_id)
	for jid in nodes[root_id].child_joints:
		if not joints.has(jid) or String(joints[jid].state) == "BROKEN":
			continue
		_collect_subtree(String(joints[jid].child_node), out, seen)


func _trigger_break(jid: String) -> void:
	if terminal_won or break_pending:
		return
	if dragging_id != "":
		cancel_drag()
	var root_node := String(joints[jid].child_node)
	var ids: Array = []
	_collect_subtree(root_node, ids, {})
	# The snapshot is taken before any restore-driven pool writes and after the
	# same-frame drag cancellation returns its monkey to the pile.
	pile_snapshot = pile_stack.duplicate()
	snapshot_frozen = true
	var in_subtree: Dictionary = {}
	for nid in ids:
		in_subtree[nid] = true
		var n: Dictionary = nodes[nid]
		n.state = "BROKEN"
		n.position_state = "Restoring"
	for other_jid in joints:
		var j: Dictionary = joints[other_jid]
		if other_jid == jid:
			j.state = "BROKEN"
			j.window_left = 0.0
			continue
		var owner := String(j.parent_owner)
		if owner.begins_with("mn:") and in_subtree.has(owner.substr(3)):
			j.state = "BROKEN"
			j.window_left = 0.0
	# Shallow copy of the list is enough: ids are immutable Strings.
	fall_nodes = ids.duplicate()
	fall_joint_id = jid
	break_pending = true
	fall_active = true
	fall_elapsed = 0.0
	fall_duration = FALL_DELAY
	chain_version += 1
	_evals = {}
	load_solver.invalidate()


func _begin_restore(source: String) -> bool:
	if restore_state != "IDLE" or timeout_closed:
		return false
	if not snapshot_frozen:
		pile_snapshot = pile_stack.duplicate()
		snapshot_frozen = true
	restore_state = "PHASE1"
	restore_phase = 1
	restore_source = source
	restore_elapsed = 0.0
	input_locked = true
	tick_accum = 0.0
	for nid in nodes:
		if String(nodes[nid].position_state) == "Mounted":
			nodes[nid].position_state = "Restoring"
	return true


func _advance_restore(dt: float) -> void:
	restore_elapsed += dt
	while restore_phase >= 1 and restore_phase <= 4:
		if restore_elapsed + 1e-9 < float(RESTORE_ENDS[restore_phase - 1]):
			break
		if restore_phase == 4:
			_finish_restore()
			return
		restore_phase += 1
		restore_state = "PHASE%d" % restore_phase


func _finish_restore() -> void:
	var new_stack: Array = []
	for id in pile_snapshot:
		var sid := String(id)
		if nodes.has(sid) and not new_stack.has(sid):
			new_stack.append(sid)
	var remaining_ids: Array = []
	for nid in nodes:
		if not new_stack.has(String(nid)):
			remaining_ids.append(String(nid))
	remaining_ids.sort_custom(func(a, b): return a < b)
	for id in remaining_ids:
		new_stack.append(id)
	for nid in nodes:
		var n: Dictionary = nodes[nid]
		n.state = "UNPLACED"
		n.position_state = "Available"
		n.position = Vector2.ZERO
		n.parent_joint = ""
		n.child_joints.clear()
	joints.clear()
	pile_stack = new_stack
	pile_snapshot = new_stack.duplicate()
	snapshot_frozen = false
	used = 0
	decoy_used = 0
	terminal_won = false
	last_win = {}
	win_settlement = {}
	break_pending = false
	fall_active = false
	fall_elapsed = 0.0
	fall_duration = FALL_DELAY
	fall_nodes = []
	fall_joint_id = ""
	dragging_id = ""
	drag_center = Vector2.ZERO
	hover = {}
	drag_origin = ""
	drag_origin_joint = ""
	drag_origin_center = Vector2.ZERO
	restore_state = "IDLE"
	restore_source = ""
	restore_phase = 0
	restore_elapsed = 0.0
	input_locked = false
	tick_accum = 0.0
	chain_version += 1
	_evals = {}
	load_solver.invalidate()
	restore_done_serial += 1
