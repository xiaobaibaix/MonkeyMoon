## Offline LevelValidator (#6) — minimal story 009 path (decoy / sick rules).
##
## GDD: design/gdd/monkey-data-model.md (TR-monkey-data-005),
##      design/gdd/level-data-and-validation.md (D5/D6/D12b, R1, R5).
## ADR-0004: D5–D14 / R1–R11 run ONLY offline, in an independent headless process.
## Runtime code must never call this class.
##
## Implemented here (story 009 scope only):
##   D5  — global ordinal `act_offset(act) + index <= 10` must have sick_count == 0.
##         Story 009 explicitly overrides the older "1–9" table with 1–10.
##   D6  — per-level sick_count <= 3.
##   D12b — a level must not mix `decoy: true` with non-decoy `sick: true`.
##   R5  — isolated deterministic BFS; `decoy: true` and `sick: true` pieces never
##         enter a solution (R3 / R3b).
##   R1  — no reachable solution => FAIL with a message containing
##         "no reachable solution".
##
## Search isolation (ADR-0004 / GDD R5):
##   per state: LevelGeometry.layout_chain -> LevelGeometry.ports_at ->
##   LevelGeometry.is_legal prefilter -> pure structural check ->
##   fresh local chain (built from the successful layout) -> LoadEvaluator.evaluate_all
##   -> terminal via MoonReach (no WinEvent). No runtime MountingController,
##   commit_check, chain_version, used/window state or shared evaluator cache.
##   No RNG. Dedupe key = (used bitset, canonical edges).
##
## Not in this story (extension points, left for the full #6 validator):
##   the other D1–D4/D7–D14 data rules and R2–R11 search rules, fixture `solution`
##   protocol, `optimal` mismatch reporting, CLI/exit codes, D5 `fixture: true`
##   exemption (LevelJson.parse currently drops the `fixture` key, not wired yet).
##
## Usage (offline only):
##   var parsed := LevelJson.parse(bytes, MonkeyCatalog.kind_db())
##   var report := LevelValidator.validate_level(parsed.level)
##   report.status / report.issues / report.found_min_used

class_name LevelValidator
extends RefCounted

## GDD Tuning: de-duplicated states enqueued per level (initial state included).
const SEARCH_STATE_CAP := 250000
## GDD Tuning: whole validation run budget.
const VALIDATE_TIMEOUT_MS := 120000
## D6_SICK_MAX (GDD tuning default 3).
const SICK_MAX_PER_LEVEL := 3
## Story 009: global ordinals 1..10 (act_offset + index) must be sick-free.
const SICK_FREE_MAX_GLOBAL_ORDINAL := 10
## GDD D5 global ordinals: act 1 starts at 1, act 2 at 25, act 3 at 73.
const ACT_OFFSETS := {1: 0, 2: 24, 3: 72}
## GDD R5 canonical edge ordering tie-break.
const PORT_RANK := {"HAND": 0, "TAIL_A": 1, "TAIL_B": 2}
const PORT_TYPES: Array[String] = ["HAND", "TAIL_A", "TAIL_B"]

const CODE_NO_REACHABLE_SOLUTION := "R1"
const CODE_SICK_TOO_EARLY := "D5"
const CODE_SICK_TOO_MANY := "D6"
const CODE_DECOY_WITH_SICK := "D12b"
const CODE_STATE_CAP := "V8"
const CODE_TIMEOUT := "TIMEOUT"
const CODE_LAYOUT_INTERNAL := "V10"
const CODE_UNKNOWN_PORT := "UNKNOWN_PORT"


## Validate one already-parsed level (the dict returned by `LevelJson.parse`).
## `catalog` is accepted for the ADR-0004 positional signature; the pure
## geometry/catalog helpers read the shared MonkeyCatalog themselves.
## `options` may override `state_cap` and `timeout_ms` (test/CLI tuning only).
## Returns the ADR-0004 Report subset:
##   {id, path, status, segments:{static,data,reach}, issues:[{code,field,message}],
##    declared_optimal, found_min_used, states_explored, elapsed_ms}
@warning_ignore("unused_parameter")
static func validate_level(level: Dictionary, catalog: Variant = null, options: Dictionary = {}) -> Dictionary:
	var started_ms := Time.get_ticks_msec()
	var issues: Array = []
	var segments := {
		"static": {"status": "SKIPPED"},
		"data": {"status": "PASS"},
		"reach": {"status": "SKIPPED"},
	}
	var report := {
		"id": String(level.get("id", "")),
		"path": String(options.get("path", "")),
		"status": "PASS",
		"segments": segments,
		"issues": issues,
		"declared_optimal": int(level.get("optimal", 0)),
		"found_min_used": -1,
		"states_explored": 0,
		"elapsed_ms": 0,
	}

	_check_data_rules(level, issues, segments)

	var search: Dictionary = _search(level, options)
	var min_used := int(search.get("min_used", -1))
	report["found_min_used"] = min_used
	report["states_explored"] = int(search.get("states_explored", 0))
	var search_issue: Dictionary = search.get("issue", {})
	if not search_issue.is_empty():
		issues.append(search_issue)
		segments["reach"]["status"] = "FAIL"
	elif min_used == -1:
		issues.append(_issue(
			CODE_NO_REACHABLE_SOLUTION,
			"optimal",
			"no reachable solution (min_used=-1, states_explored=%d): decoy:true and sick:true pieces never enter a solution" % int(search.get("states_explored", 0))
		))
		segments["reach"]["status"] = "FAIL"
	else:
		segments["reach"]["status"] = "PASS"

	report["elapsed_ms"] = Time.get_ticks_msec() - started_ms
	report["status"] = "PASS" if issues.is_empty() else "FAIL"
	return report


## D5 / D6 / D12b — pool data rules. Each violation appends one issue and marks
## the data segment FAIL.
static func _check_data_rules(level: Dictionary, issues: Array, segments: Dictionary) -> void:
	var pool: Array = level.get("pool", [])
	var sick_count := 0
	var has_decoy := false
	var has_non_decoy_sick := false
	for item in pool:
		if not (item is Dictionary):
			continue
		var sick := bool(item.get("sick", false))
		var decoy := bool(item.get("decoy", false))
		if sick:
			sick_count += 1
		if decoy:
			has_decoy = true
		elif sick:
			has_non_decoy_sick = true

	var act := int(level.get("act", 1))
	var index := int(level.get("index", 0))
	var global_ordinal := int(ACT_OFFSETS.get(act, 0)) + index
	if sick_count > 0 and global_ordinal <= SICK_FREE_MAX_GLOBAL_ORDINAL:
		issues.append(_issue(
			CODE_SICK_TOO_EARLY,
			"pool",
			"sick_count=%d must be 0 for global level ordinal %d (act=%d, index=%d; ordinals 1-%d are sick-free)" % [
				sick_count, global_ordinal, act, index, SICK_FREE_MAX_GLOBAL_ORDINAL
			]
		))
	if sick_count > SICK_MAX_PER_LEVEL:
		issues.append(_issue(
			CODE_SICK_TOO_MANY,
			"pool",
			"sick_count=%d exceeds the per-level maximum of %d" % [sick_count, SICK_MAX_PER_LEVEL]
		))
	if has_decoy and has_non_decoy_sick:
		issues.append(_issue(
			CODE_DECOY_WITH_SICK,
			"pool",
			"a level must not mix decoy:true pieces with non-decoy sick:true pieces (sick AND decoy may only be the level's sole sick piece)"
		))
	if not issues.is_empty():
		segments["data"]["status"] = "FAIL"


## R5 deterministic layered BFS. Returns
##   {min_used (int, -1 when no solution), states_explored, timed_out, issue}
## `issue` is the first fatal search issue (V8 / V10 / UNKNOWN_PORT / TIMEOUT).
static func _search(level: Dictionary, options: Dictionary) -> Dictionary:
	var state_cap := int(options.get("state_cap", SEARCH_STATE_CAP))
	var timeout_ms := int(options.get("timeout_ms", VALIDATE_TIMEOUT_MS))
	var started_ms := Time.get_ticks_msec()
	var wind_active := float(level.get("wind", 0.0)) > 0.0

	var pool: Array = level.get("pool", [])
	var piece_key_by_index: Array = []
	var kind_by_index: Array = []
	var eligible_mask := 0
	for i in pool.size():
		var item: Dictionary = pool[i]
		piece_key_by_index.append("mn:" + String(item.get("id", "")))
		kind_by_index.append(String(item.get("kind", "")))
		# R3 / R3b: sick and decoy pieces never enter a solution.
		if not bool(item.get("sick", false)) and not bool(item.get("decoy", false)):
			eligible_mask |= (1 << i)

	var visited := {_state_key(0, []): true}
	var current: Array = [{"used": 0, "edges": []}]
	var states_explored := 1
	var best := -1
	var depth := 0
	var timed_out := false
	var issue: Dictionary = {}

	while not current.is_empty():
		if Time.get_ticks_msec() - started_ms > timeout_ms:
			timed_out = true
			issue = _issue(CODE_TIMEOUT, "", "validation timed out after %d ms (states_explored=%d)" % [timeout_ms, states_explored])
			break

		# Phase 1 — derive every state's geometry from layout_chain and look for a
		# terminal state at this layer. Stop expanding once a layer has a terminal:
		# min_used is the smallest |used|, not the first path.
		var infos: Array = []
		var layer_has_terminal := false
		for state in current:
			var layout: Dictionary = LevelGeometry.layout_chain(level, state.edges)
			if not bool(layout.get("ok", false)):
				issue = _layout_issue(String(layout.get("error", "")))
				break
			var ports: Array = LevelGeometry.ports_at(level, layout.nodes)
			if ports.is_empty():
				issue = _issue(CODE_UNKNOWN_PORT, "pool", "ports_at returned no ports for a placed state (missing kind or anchor resource)")
				break
			var occupied := _occupied_ports(state.edges)
			var terminal := _can_reach_any(level, layout, ports, occupied)
			if terminal:
				layer_has_terminal = true
			infos.append({"ports": ports, "occupied": occupied})
		if not issue.is_empty():
			break
		if layer_has_terminal:
			best = depth
			break

		# Phase 2 — expand this layer. Candidates are sorted by canonical state key
		# before enqueueing, so the search order never depends on Dictionary order.
		var next_by_key: Dictionary = {}
		for i in current.size():
			if Time.get_ticks_msec() - started_ms > timeout_ms:
				timed_out = true
				issue = _issue(CODE_TIMEOUT, "", "validation timed out after %d ms (states_explored=%d)" % [timeout_ms, states_explored])
				break
			var state: Dictionary = current[i]
			var info: Dictionary = infos[i]
			var used_mask := int(state.get("used", 0))
			var edges: Array = state.edges
			var ports: Array = info.get("ports", [])
			var occupied: Dictionary = info.get("occupied", {})
			for pi in pool.size():
				var bit := 1 << pi
				if (eligible_mask & bit) == 0 or (used_mask & bit) != 0:
					continue
				var piece_key := String(piece_key_by_index[pi])
				var kind_id := String(kind_by_index[pi])
				for port in ports:
					if occupied.has(String(port.id)):
						continue
					if not LevelGeometry.is_legal(port, kind_id):
						continue
					var parent_key := String(port.owner_id)
					var check := _offline_structural_check(level, edges, parent_key, piece_key, kind_id, port)
					if not bool(check.get("ok", false)):
						continue
					var new_edges: Array = edges.duplicate()
					new_edges.append({"child": piece_key, "parent": parent_key, "port": String(port.id)})
					new_edges = _sort_edges(new_edges)
					var new_used := used_mask | bit
					var key := _state_key(new_used, new_edges)
					if visited.has(key) or next_by_key.has(key):
						continue
					var new_layout: Dictionary = LevelGeometry.layout_chain(level, new_edges)
					if not bool(new_layout.get("ok", false)):
						issue = _layout_issue(String(new_layout.get("error", "")))
						break
					var chain := _build_chain(level, new_layout)
					var evaluator := LoadEvaluator.new()
					var evals: Dictionary = evaluator.evaluate_all(chain, new_edges.size(), wind_active)
					if _any_overloaded(evals):
						continue
					next_by_key[key] = {"used": new_used, "edges": new_edges}
				if not issue.is_empty():
					break
			if not issue.is_empty():
				break
		if not issue.is_empty():
			break

		var next_keys: Array = next_by_key.keys()
		next_keys.sort()
		var next_layer: Array = []
		for key in next_keys:
			if visited.has(key):
				continue
			visited[key] = true
			states_explored += 1
			if states_explored > state_cap:
				issue = _issue(CODE_STATE_CAP, "", "states_explored=%d exceeds SEARCH_STATE_CAP=%d" % [states_explored, state_cap])
				break
			next_layer.append(next_by_key[key])
		if not issue.is_empty():
			break
		current = next_layer
		depth += 1

	return {"min_used": best, "states_explored": states_explored, "timed_out": timed_out, "issue": issue}


## R12 pure structural check (mirrors #5 `offline_structural_check`).
## Extension point: delegate to the MountingController static once #5 ships it;
## this local copy never reads runtime state and never calls commit_check.
## Reasons: NONE / NO_PORT / PORT_TAKEN / CYCLE / NOT_MOUNTED.
static func _offline_structural_check(level: Dictionary, edges: Array, parent_key: String, piece_key: String, piece_kind: String, port_spec: Dictionary) -> Dictionary:
	var used := {}
	var parent_of := {}
	for edge in edges:
		used[String(edge.child)] = true
		parent_of[String(edge.child)] = String(edge.parent)
	if used.has(piece_key):
		return {"ok": false, "reason": "CYCLE"}
	var parent_attached := false
	if parent_key.begins_with("br:"):
		for branch in level.get("branches", []):
			if "br:" + String(branch.get("id", "")) == parent_key:
				parent_attached = true
				break
	elif used.has(parent_key):
		parent_attached = true
	if not parent_attached:
		return {"ok": false, "reason": "NOT_MOUNTED"}
	if String(port_spec.get("owner_id", "")) != parent_key \
			or not (String(port_spec.get("type", "")) in PORT_TYPES) \
			or not LevelGeometry.is_legal(port_spec, piece_kind):
		return {"ok": false, "reason": "NO_PORT"}
	for edge in edges:
		if String(edge.parent) == parent_key and String(edge.port) == String(port_spec.get("id", "")):
			return {"ok": false, "reason": "PORT_TAKEN"}
	var cursor := parent_key
	while cursor != "":
		if cursor == piece_key:
			return {"ok": false, "reason": "CYCLE"}
		cursor = String(parent_of.get(cursor, ""))
	return {"ok": true, "reason": "NONE"}


## Offline terminal check — directly reuses #9 F4 `MoonReach.can_reach_any`:
## there is a free HAND/TAIL port on a placed ChainNode whose F1/F2 reach point
## is within the moon circle. Reach geometry and both reach constants are owned
## by `moon_reach.gd`; #6 keeps no local reach formula, never produces a
## WinEvent and never touches terminal_won.
static func _can_reach_any(level: Dictionary, layout: Dictionary, ports: Array, occupied: Dictionary) -> bool:
	var nodes := {}
	for node_key in layout.nodes:
		nodes[String(node_key).substr(3)] = {
			"state": "MOUNTED",
			"position_state": "Mounted",
			"position": layout.nodes[node_key],
		}
	var free_ports: Array = []
	for port in ports:
		if occupied.has(String(port.id)):
			continue
		if not (String(port.type) in PORT_TYPES):
			continue
		free_ports.append(port)
	return MoonReach.can_reach_any(level, nodes, free_ports)


## Builds this candidate's OWN chain from the successful layout (no runtime cache,
## no runtime version). Only LoadEvaluator.evaluate_all consumes it.
static func _build_chain(level: Dictionary, layout: Dictionary) -> Dictionary:
	var pool_by_id := {}
	for item in level.get("pool", []):
		pool_by_id[String(item.get("id", ""))] = item
	var nodes := {}
	var joints := {}
	for node_key in layout.nodes:
		var pool_id := String(node_key).substr(3)
		var item: Dictionary = pool_by_id.get(pool_id, {})
		nodes[pool_id] = {
			"kind_id": String(item.get("kind", "")),
			"position": layout.nodes[node_key],
			"sick": bool(item.get("sick", false)),
			"state": "MOUNTED",
		}
		var layout_joint: Dictionary = layout.joints.get(node_key, {})
		joints[pool_id] = {
			"state": "STABLE",
			"parent_owner": String(layout_joint.get("parent_node", "")),
			"child_node": pool_id,
			"parent_anchor": layout_joint.get("parent_anchor", Vector2.ZERO),
			"child_anchor": layout_joint.get("child_anchor", Vector2.ZERO),
		}
	return {"nodes": nodes, "joints": joints}


static func _any_overloaded(evals: Dictionary) -> bool:
	for jid in evals:
		if bool(evals[jid].get("overloaded", false)):
			return true
	return false


static func _occupied_ports(edges: Array) -> Dictionary:
	var occupied := {}
	for edge in edges:
		occupied[String(edge.port)] = true
	return occupied


## Canonical order: (parent_key, port_rank, port.id, child_key).
static func _sort_edges(edges: Array) -> Array:
	var out: Array = edges.duplicate()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _edge_less(a, b)
	)
	return out


static func _edge_less(a: Dictionary, b: Dictionary) -> bool:
	var ap := String(a.get("parent", ""))
	var bp := String(b.get("parent", ""))
	if ap != bp:
		return ap < bp
	var a_port := String(a.get("port", ""))
	var b_port := String(b.get("port", ""))
	var ar := int(PORT_RANK.get(_port_type_of(a_port), 99))
	var br := int(PORT_RANK.get(_port_type_of(b_port), 99))
	if ar != br:
		return ar < br
	if a_port != b_port:
		return a_port < b_port
	return String(a.get("child", "")) < String(b.get("child", ""))


static func _port_type_of(port_id: String) -> String:
	var idx := port_id.rfind(":")
	if idx < 0:
		return ""
	return port_id.substr(idx + 1)


## Dedupe key: (used bitset, canonical edges).
static func _state_key(used_mask: int, edges: Array) -> String:
	var parts: PackedStringArray = []
	for edge in edges:
		parts.append("%s>%s>%s" % [String(edge.parent), String(edge.port), String(edge.child)])
	return "%d|%s" % [used_mask, ",".join(parts)]


static func _layout_issue(code: String) -> Dictionary:
	if code == "UNKNOWN_PORT":
		return _issue(CODE_UNKNOWN_PORT, "pool", "layout_chain failed with UNKNOWN_PORT (missing kind or anchor resource)")
	return _issue(CODE_LAYOUT_INTERNAL, "pool", "layout_chain failed with %s: candidate invariant violated (internal self-check bug)" % code)


static func _issue(code: String, field: String, message: String) -> Dictionary:
	return {"code": code, "field": field, "message": message}
