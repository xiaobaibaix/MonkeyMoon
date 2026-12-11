extends Node

const PORT = 7777
var _server: TCPServer
var _conns: Array = []
var _bufs: Dictionary = {}

# FIX Bug 4: Per-frame sequence queue so simulate_sequence waits don't block
# the main thread.  When a sequence contains "wait" steps we store the
# remaining steps here and drain them in _process(), letting physics and
# rendering continue normally during the wait.
var _seq_steps: Array = []
var _seq_wait_secs: float = 0.0
var _seq_conn = null   # connection to reply on when the sequence finishes
var _seq_id: int = 0

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Headless runs are one-shot editor operations (godot_operations.gd),
	# not a playable game — don't fight the running game for the port.
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_server = TCPServer.new()
	if _server.listen(PORT) != OK:
		push_warning("GodotMCP: failed to bind port " + str(PORT))
	else:
		print("GodotMCP bridge listening on port " + str(PORT))

func _process(delta: float):
	while _server.is_connection_available():
		_conns.append(_server.take_connection())

	# Advance any pending sequence (non-blocking waits)
	_tick_sequence(delta)

	var dead = []
	for conn in _conns:
		var status = conn.get_status()
		if status == StreamPeerTCP.STATUS_NONE or status == StreamPeerTCP.STATUS_ERROR:
			dead.append(conn)
			continue
		if conn.get_available_bytes() > 0:
			var got = conn.get_data(conn.get_available_bytes())
			if got[0] != OK:
				continue
			var buf: PackedByteArray = _bufs.get(conn, PackedByteArray()) + got[1]
			var nl = buf.find(10)
			while nl != -1:
				var line = buf.slice(0, nl).get_string_from_utf8().strip_edges()
				buf = buf.slice(nl + 1)
				nl = buf.find(10)
				if line == "":
					continue
				var req = JSON.parse_string(line)
				if req == null:
					continue
				# Pass the connection so simulate_sequence can hold it open
				# for async reply.  _handle returns null when the response
				# will be sent later (async case).
				var resp = _handle(req, conn)
				if resp != null:
					conn.put_data((JSON.stringify(resp) + "\n").to_utf8_buffer())
			_bufs[conn] = buf
	for c in dead:
		_conns.erase(c)
		_bufs.erase(c)

# Returns a response Dictionary, or null when the response will be sent
# asynchronously (simulate_sequence with wait steps).  Typed as Variant to
# allow the null return.
func _handle(req: Dictionary, conn = null) -> Variant:
	var id = req.get("id", 0)
	var cmd = req.get("command", "")
	var params = req.get("params", {})
	var result = null
	var error = null
	match cmd:
		"ping":
			result = "pong"
		"get_scene_tree":
			result = _tree_to_dict(get_tree().root, params.get("max_depth", 10))
		"get_node_properties":
			result = _get_node_props(params)
			if result is String:
				error = result
				result = null
		"set_node_property":
			error = _set_node_prop(params)
			if error == null:
				result = "ok"
		"batch_get_properties":
			result = _batch_get(params)
		"execute_script":
			printerr("GODOT_MCP_EXEC_BEGIN")
			result = _exec_script(params)
			printerr("GODOT_MCP_EXEC_END")
			if result == null:
				error = "script compile failed"
		"get_screenshot":
			var path = str(params.get("path", "user://mcp_screenshot.png"))
			path = ProjectSettings.globalize_path("res://" + path if path.is_relative_path() else path)
			error = _take_screenshot(path)
			if error == null:
				result = path
		"simulate_action":
			error = _action_error(str(params.get("action", "")))
			if error == null:
				_sim_action(params)
				result = "ok"
		"simulate_key":
			_sim_key(params)
			result = "ok"
		"simulate_mouse_click":
			if params.has("pressed"):
				_sim_mouse(params)
			else:
				params["pressed"] = true
				_sim_mouse(params)
				params["pressed"] = false
				_sim_mouse(params)
			result = "ok"
		"simulate_mouse_move":
			_sim_mouse_move(params)
			result = "ok"
		"simulate_sequence":
			error = _steps_error(params.get("steps", []))
			if error == null:
				if _start_seq_async(params, conn, id):
					return null  # response sent later via _tick_sequence
				result = "done"
		_:
			error = "Unknown command: " + cmd
	return {"id": id, "result": result, "error": error}

func _tree_to_dict(node: Node, max_depth: int, depth: int = 0) -> Dictionary:
	var d = {
		"name": node.name,
		"type": node.get_class(),
		"path": str(node.get_path()) if node.is_inside_tree() else "",
		"children": []
	}
	if depth < max_depth:
		for child in node.get_children():
			d["children"].append(_tree_to_dict(child, max_depth, depth + 1))
	return d

func _node_not_found(path: String) -> String:
	if path.is_absolute_path():
		return "Node not found: " + path
	return "Node not found: %s (node paths must be absolute, e.g. /root/Main/Player)" % path

func _has_prop(node: Node, prop: String) -> bool:
	if prop.contains("/"):
		return prop.begins_with("metadata/") or node.get_property_list().any(func(info): return info.name == prop)
	return prop in node and not node.has_method(prop) and not node.has_signal(prop)

func _get_node_props(params: Dictionary):
	var node = get_node_or_null(params.get("node_path", ""))
	if not node:
		return _node_not_found(str(params.get("node_path", "")))
	var props = {}
	var wanted: Array = params.get("properties", [])
	if wanted.is_empty():
		# Return common useful properties by default
		var defaults = ["position", "global_position", "scale", "rotation", "rotation_degrees",
			"visible", "modulate", "z_index", "z_as_relative"]
		for p in defaults:
			if node.get(p) != null or p in ["position", "visible"]:
				props[p] = _safe_value(node.get(p))
	else:
		var missing = PackedStringArray()
		for p in wanted:
			if _has_prop(node, p):
				props[p] = _safe_value(node.get(p))
			else:
				missing.append(p)
		if not missing.is_empty():
			return "Node %s has no property '%s'" % [node.get_class(), "', '".join(missing)]
	return props

func _safe_value(val):
	if val == null:
		return null
	var t = typeof(val)
	if t in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING]:
		return val
	if t == TYPE_VECTOR2 or t == TYPE_VECTOR2I:
		return {"x": val.x, "y": val.y}
	if t == TYPE_VECTOR3 or t == TYPE_VECTOR3I:
		return {"x": val.x, "y": val.y, "z": val.z}
	if t == TYPE_COLOR:
		return {"r": val.r, "g": val.g, "b": val.b, "a": val.a}
	if t == TYPE_RECT2 or t == TYPE_RECT2I:
		return {"x": val.position.x, "y": val.position.y, "w": val.size.x, "h": val.size.y}
	if t == TYPE_TRANSFORM2D:
		return {"x": _safe_value(val.x), "y": _safe_value(val.y), "origin": _safe_value(val.origin)}
	if t == TYPE_DICTIONARY:
		var d = {}
		for k in val:
			d[str(k)] = _safe_value(val[k])
		return d
	if t == TYPE_ARRAY or t >= TYPE_PACKED_BYTE_ARRAY:
		var a = []
		for e in val:
			a.append(_safe_value(e))
		return a
	return str(val)

func _set_node_prop(params: Dictionary):
	var node = get_node_or_null(params.get("node_path", ""))
	if not node:
		return _node_not_found(str(params.get("node_path", "")))
	var prop = str(params.get("property", ""))
	var value = params.get("value")
	# node.set() on an unknown property is a silent no-op — report it instead
	# (e.g. Godot 3's Camera2D.current, renamed to `enabled` in Godot 4).
	if not _has_prop(node, prop):
		return "Node %s has no property '%s'" % [node.get_class(), prop]
	# Convert JSON values to the Variant type the property actually holds
	var type = typeof(node.get(prop))
	for info in node.get_property_list():
		if info.name == prop and info.type != TYPE_NIL:
			type = info.type
	if type != TYPE_NIL and not (type == TYPE_OBJECT and value == null):
		var converted = _convert(value, type)
		if converted == null:
			return "Cannot convert %s to %s for property '%s'" % [JSON.stringify(value), type_string(type), prop]
		value = converted
	node.set(prop, value)
	return null

const _FIELDS = {
	TYPE_VECTOR2: ["x", "y"], TYPE_VECTOR2I: ["x", "y"],
	TYPE_VECTOR3: ["x", "y", "z"], TYPE_VECTOR3I: ["x", "y", "z"],
	TYPE_COLOR: ["r", "g", "b", "a"],
	TYPE_RECT2: ["x", "y", "w", "h"], TYPE_RECT2I: ["x", "y", "w", "h"],
	TYPE_TRANSFORM2D: ["x", "y", "origin"],
}

const _PACKED = {
	TYPE_PACKED_BYTE_ARRAY: TYPE_INT, TYPE_PACKED_INT32_ARRAY: TYPE_INT, TYPE_PACKED_INT64_ARRAY: TYPE_INT,
	TYPE_PACKED_FLOAT32_ARRAY: TYPE_FLOAT, TYPE_PACKED_FLOAT64_ARRAY: TYPE_FLOAT,
	TYPE_PACKED_STRING_ARRAY: TYPE_STRING, TYPE_PACKED_VECTOR2_ARRAY: TYPE_VECTOR2,
	TYPE_PACKED_VECTOR3_ARRAY: TYPE_VECTOR3, TYPE_PACKED_COLOR_ARRAY: TYPE_COLOR,
}

func _convert(value, t: int):
	if typeof(value) == t:
		return value
	if value is bool or value is int or value is float:
		match t:
			TYPE_INT: return int(value)
			TYPE_FLOAT: return float(value)
			TYPE_BOOL: return bool(value)
			TYPE_STRING: return str(value)
		return null
	if value is String:
		if t == TYPE_STRING_NAME:
			return StringName(value)
		if t == TYPE_NODE_PATH:
			return NodePath(value)
		if t == TYPE_COLOR:
			var c = Color.from_string(value, Color(-1, -1, -1, -1))
			if c.r >= 0:
				return c
		var parsed = str_to_var(type_string(t) + value if value.begins_with("(") else value)
		return null if parsed is String else _convert(parsed, t)
	if value is Dictionary and _FIELDS.has(t):
		var parts = []
		for k in _FIELDS[t]:
			if not value.has(k):
				break
			parts.append(value[k])
		value = parts
	if not value is Array:
		return null
	if t == TYPE_TRANSFORM2D and value.size() == 3:
		var cols = [_convert(value[0], TYPE_VECTOR2), _convert(value[1], TYPE_VECTOR2), _convert(value[2], TYPE_VECTOR2)]
		return null if cols.has(null) else Transform2D(cols[0], cols[1], cols[2])
	if _PACKED.has(t):
		var items = []
		for e in value:
			items.append(_convert(e, _PACKED[t]))
		return null if items.has(null) else items
	for e in value:
		if not (e is int or e is float):
			return null
	match [t, value.size()]:
		[TYPE_VECTOR2, 2]: return Vector2(value[0], value[1])
		[TYPE_VECTOR2I, 2]: return Vector2i(int(value[0]), int(value[1]))
		[TYPE_VECTOR3, 3]: return Vector3(value[0], value[1], value[2])
		[TYPE_VECTOR3I, 3]: return Vector3i(int(value[0]), int(value[1]), int(value[2]))
		[TYPE_COLOR, 3]: return Color(value[0], value[1], value[2])
		[TYPE_COLOR, 4]: return Color(value[0], value[1], value[2], value[3])
		[TYPE_RECT2, 4]: return Rect2(value[0], value[1], value[2], value[3])
		[TYPE_RECT2I, 4]: return Rect2i(int(value[0]), int(value[1]), int(value[2]), int(value[3]))
	return null

func _batch_get(params: Dictionary):
	var results = {}
	for entry in params.get("nodes", []):
		results[entry.get("node_path", "")] = _get_node_props(entry)
	return results

func _exec_script(params: Dictionary):
	var code = params.get("code", "")
	var src = "extends Node\nfunc run(bridge: Node):\n"
	for line in code.split("\n"):
		src += "\t" + line + "\n"
	var script = GDScript.new()
	script.source_code = src
	if script.reload() != OK:
		return null
	var obj = Node.new()
	obj.set_script(script)
	add_child(obj)
	var result = "null"
	if obj.has_method("run"):
		result = str(obj.run(self))
	obj.queue_free()
	return result

func _take_screenshot(path: String):
	var img = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return "viewport image unavailable"
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err = img.save_png(path)
	if err != OK:
		return "could not save PNG to %s (%s)" % [path, error_string(err)]
	return null

func _action_error(action: String):
	if InputMap.has_action(action):
		return null
	var defined = PackedStringArray()
	for a in InputMap.get_actions():
		if not str(a).begins_with("ui_"):
			defined.append(str(a))
	return "Input action '%s' is not defined in the InputMap (project actions: %s)" % [action, ", ".join(defined) if not defined.is_empty() else "none"]

func _steps_error(steps: Array):
	for i in steps.size():
		var type = steps[i].get("type", "") if steps[i] is Dictionary else ""
		if type == "action":
			var err = _action_error(str(steps[i].get("action", "")))
			if err != null:
				return "Step %d: %s" % [i, err]
		elif type == "mouse_move" and not (steps[i].has("x") and steps[i].has("y")):
			return "Step %d: mouse_move needs x and y" % i
		elif type not in ["key", "mouse", "mouse_move", "wait"]:
			return "Step %d: unknown type '%s' (expected action, key, mouse, mouse_move or wait)" % [i, type]
	return null

func _sim_action(params: Dictionary):
	var ev = InputEventAction.new()
	ev.action = params.get("action", "")
	ev.pressed = params.get("pressed", true)
	ev.strength = params.get("strength", 1.0)
	Input.parse_input_event(ev)

func _sim_key(params: Dictionary):
	var ev = InputEventKey.new()
	var code = int(params.get("keycode", 0))
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = params.get("pressed", true)
	if ev.pressed and code >= KEY_SPACE and code <= KEY_ASCIITILDE:
		ev.unicode = code + 32 if code >= KEY_A and code <= KEY_Z else code
	Input.parse_input_event(ev)

func _sim_mouse(params: Dictionary):
	var ev = InputEventMouseButton.new()
	ev.button_index = params.get("button", MOUSE_BUTTON_LEFT)
	ev.pressed = params.get("pressed", true)
	ev.position = Vector2(params.get("x", 0.0), params.get("y", 0.0))
	if params.has("x") or params.has("y"):
		Input.warp_mouse(ev.position)
	Input.parse_input_event(ev)

func _sim_mouse_move(params: Dictionary):
	var pos = Vector2(params.get("x", 0.0), params.get("y", 0.0))
	if Input.get_mouse_button_mask() != 0:
		var ev = InputEventMouseMotion.new()
		ev.position = pos
		ev.global_position = pos
		ev.relative = pos - get_viewport().get_mouse_position()
		ev.button_mask = Input.get_mouse_button_mask()
		Input.parse_input_event(ev)
	Input.warp_mouse(pos)

# ── Non-blocking sequence implementation (Bug 4 fix) ──────────────────────

# Returns true if the sequence has been queued for async execution (caller
# must NOT send a response).  Returns false if the sequence had no wait steps
# and was executed synchronously (caller sends "done" immediately).
func _start_seq_async(params: Dictionary, conn, id: int) -> bool:
	var steps: Array = params.get("steps", [])

	# If there's already a sequence running, reject the new one.
	if not _seq_steps.is_empty() or _seq_wait_secs > 0.0:
		if conn != null and is_instance_valid(conn):
			var err_resp = {"id": id, "result": null,
				"error": "A simulate_sequence is already in progress; try again after it completes."}
			conn.put_data((JSON.stringify(err_resp) + "\n").to_utf8_buffer())
		return true  # true = caller must not send response (we already did)

	# Check whether any step is a wait.  If not, execute synchronously and
	# let the caller send the "done" reply immediately.
	var has_wait := false
	for step in steps:
		if step.get("type", "") == "wait":
			has_wait = true
			break

	if not has_wait:
		for step in steps:
			match step.get("type", ""):
				"action": _sim_action(step)
				"key":    _sim_key(step)
				"mouse":  _sim_mouse(step)
				"mouse_move": _sim_mouse_move(step)
		return false  # synchronous — caller sends "done"

	# Has waits: queue for async frame-by-frame execution.
	_seq_steps = steps.duplicate()
	_seq_wait_secs = 0.0
	_seq_conn = conn
	_seq_id = id
	return true  # async — response sent by _tick_sequence when done

# Called every frame from _process().  Drains the step queue, yielding on
# "wait" steps so physics/rendering run normally during the wait.
func _tick_sequence(delta: float):
	# Nothing pending
	if _seq_steps.is_empty() and _seq_wait_secs <= 0.0:
		return

	# Decrement active wait
	if _seq_wait_secs > 0.0:
		_seq_wait_secs -= delta
		if _seq_wait_secs <= 0.0 and _seq_steps.is_empty():
			_send_seq_done()
		return

	# Execute non-wait steps synchronously until we hit a "wait" or exhaust
	# the queue.  Each "wait" step suspends execution until the next frame.
	while not _seq_steps.is_empty():
		var step = _seq_steps.pop_front()
		match step.get("type", ""):
			"action": _sim_action(step)
			"key":    _sim_key(step)
			"mouse":  _sim_mouse(step)
			"mouse_move": _sim_mouse_move(step)
			"wait":
				_seq_wait_secs = float(step.get("seconds", 0.1))
				if _seq_wait_secs > 0.0 or not _seq_steps.is_empty():
					return  # yield; resume next frame after wait expires

	# All steps consumed without hitting a wait
	_send_seq_done()

func _send_seq_done():
	if _seq_conn != null and is_instance_valid(_seq_conn):
		var resp = {"id": _seq_id, "result": "done", "error": null}
		_seq_conn.put_data((JSON.stringify(resp) + "\n").to_utf8_buffer())
	_seq_conn = null
	_seq_steps.clear()
	_seq_wait_secs = 0.0
