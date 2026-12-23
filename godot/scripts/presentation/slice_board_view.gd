class_name SliceBoardView
extends Control
## Thin-slice world presentation. It draws runtime snapshots and forwards pointer
## intent; all gameplay writes stay inside AttemptRuntime.
##
## VERTICAL SLICE - NOT FOR PRODUCTION
## Validation Question: Can a player learn drag -> snap -> load window -> break ->
## restore -> win -> stars in three small levels with only touch intent?
## Date: 2026-12-21

signal drop_resolved(result: Dictionary)

const DESIGN_SIZE := Vector2(1080.0, 1920.0)
const CELL_PX := 100.0
const PILE_LEFT := 760.0
const PILE_TOP := 1620.0
const PILE_WIDTH := 280.0
const PILE_HEIGHT := 300.0
const PILE_COLS := 3
const PILE_ROWS := 3

var runtime: AttemptRuntime = null
var _time: float = 0.0
var _stars: Array = []
var _pile_style: StyleBoxFlat
var _active_pointer: int = -1
var _grab_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(true)
	# A fixed constellation is decoration only. Runtime geometry is never derived from it.
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261221
	for i in range(54):
		_stars.append({
			"x": rng.randf_range(0.0, DESIGN_SIZE.x),
			"y": rng.randf_range(0.0, 1400.0),
			"r": rng.randf_range(1.4, 3.4),
			"phase": rng.randf_range(0.0, TAU),
		})
	_pile_style = StyleBoxFlat.new()
	_pile_style.bg_color = Color(0.025, 0.08, 0.14, 0.42)
	_pile_style.border_color = Color(0.46, 0.76, 0.86, 0.18)
	_pile_style.border_width_left = 2
	_pile_style.border_width_top = 2
	_pile_style.border_width_right = 2
	_pile_style.border_width_bottom = 2
	_pile_style.corner_radius_top_left = 30
	_pile_style.corner_radius_top_right = 30
	_pile_style.corner_radius_bottom_left = 30
	_pile_style.corner_radius_bottom_right = 30


func set_runtime(value: AttemptRuntime) -> void:
	runtime = value
	_active_pointer = -1
	_grab_offset = Vector2.ZERO
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	# A break or reload may cancel a drag from inside the runtime. Do not keep a
	# stale finger captured while no monkey is held.
	if _active_pointer != -1 and (runtime == null or runtime.dragging_id == ""):
		_active_pointer = -1
		_grab_offset = Vector2.ZERO
	queue_redraw()


func cancel_pointer() -> void:
	_active_pointer = -1
	_grab_offset = Vector2.ZERO


# ---------------------------------------------------------------------------
# Coordinate mapping (data grid, +y up, one cell = 100 px)
# ---------------------------------------------------------------------------

func _camera_y() -> float:
	if runtime == null:
		return 7.2
	return float(runtime.level.water_y) + 6.0


func grid_to_screen(point: Vector2) -> Vector2:
	return Vector2(540.0 + point.x * CELL_PX, 960.0 + (_camera_y() - point.y) * CELL_PX)


func screen_to_grid(point: Vector2) -> Vector2:
	return Vector2((point.x - 540.0) / CELL_PX, _camera_y() - (point.y - 960.0) / CELL_PX)


func pool_screen_center(index: int) -> Vector2:
	# Pile slot row 0 is the bottom row; the end of pile_stack is the top monkey.
	var col := index % PILE_COLS
	var row := index / PILE_COLS
	var cell_w := PILE_WIDTH / float(PILE_COLS)
	var cell_h := PILE_HEIGHT / float(PILE_ROWS)
	return Vector2(
		PILE_LEFT + (float(col) + 0.5) * cell_w,
		PILE_TOP + PILE_HEIGHT - (float(row) + 0.5) * cell_h
	)


func pool_grid_center(index: int) -> Vector2:
	return screen_to_grid(pool_screen_center(index))


# ---------------------------------------------------------------------------
# Pointer intent. Only SCREEN_TOUCH / SCREEN_DRAG are handled in this slice.
# The controller decides can_pick / hover / commit; the view just reports intent.
# ---------------------------------------------------------------------------

func pointer_press(pointer_index: int, screen_pos: Vector2) -> bool:
	if runtime == null or _active_pointer != -1:
		return false
	if runtime.dragging_id != "":
		return false
	# 1) 已挂的链尖可以再拿起来：换端口或拖回猴山取下（R6 / R6b）。
	for nid in runtime.nodes:
		var mounted_id := String(nid)
		if not runtime.can_pick(mounted_id):
			continue
		var mounted: Dictionary = runtime.nodes[mounted_id]
		if String(mounted.position_state) != "Mounted":
			continue
		var mounted_center := grid_to_screen(mounted.position)
		if screen_pos.distance_to(mounted_center) > _body_radius(String(mounted.kind_id)) + 18.0:
			continue
		_grab_offset = mounted.position - screen_to_grid(screen_pos)
		if not runtime.begin_drag(mounted_id, mounted.position):
			_grab_offset = Vector2.ZERO
			return false
		_active_pointer = pointer_index
		return true
	# 2) 猴山堆顶。
	if runtime.pile_stack.is_empty():
		return false
	var top_index := runtime.pile_stack.size() - 1
	var top_id := String(runtime.pile_stack[top_index])
	if not runtime.can_pick(top_id):
		return false
	var center := pool_screen_center(top_index)
	var kind_id := String(runtime.nodes[top_id].kind_id)
	if screen_pos.distance_to(center) > _body_radius(kind_id) + 18.0:
		return false
	_grab_offset = pool_grid_center(top_index) - screen_to_grid(screen_pos)
	if not runtime.begin_drag(top_id, pool_grid_center(top_index)):
		_grab_offset = Vector2.ZERO
		return false
	_active_pointer = pointer_index
	return true


func pointer_drag(pointer_index: int, screen_pos: Vector2) -> bool:
	if runtime == null or _active_pointer != pointer_index:
		return false
	if runtime.dragging_id == "":
		_active_pointer = -1
		_grab_offset = Vector2.ZERO
		return false
	runtime.drag_move(screen_to_grid(screen_pos) + _grab_offset)
	return true


func pointer_release(pointer_index: int, screen_pos: Vector2) -> Dictionary:
	if runtime == null or _active_pointer != pointer_index:
		return {}
	_active_pointer = -1
	var center := screen_to_grid(screen_pos) + _grab_offset
	_grab_offset = Vector2.ZERO
	if runtime.dragging_id == "":
		return {}
	var result := runtime.drag_release(center)
	drop_resolved.emit(result)
	return result


func _gui_input(event: InputEvent) -> void:
	if runtime == null:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if pointer_press(touch.index, touch.position):
				accept_event()
		elif _active_pointer == touch.index:
			pointer_release(touch.index, touch.position)
			accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if pointer_drag(drag.index, drag.position):
			accept_event()


# ---------------------------------------------------------------------------
# Painting
# ---------------------------------------------------------------------------

func _draw() -> void:
	if runtime == null:
		return
	_draw_sky_and_moon()
	_draw_water()
	_draw_branches()
	_draw_pile_backdrop()
	_draw_joint_links()
	_draw_mounted_nodes()
	_draw_pile_nodes()
	_draw_dynamic_effects()
	_draw_drag_state()


func _water_screen_y() -> float:
	return grid_to_screen(Vector2(0.0, float(runtime.level.water_y))).y


func _draw_sky_and_moon() -> void:
	var horizon := _water_screen_y()
	var top_color := Color(0.035, 0.075, 0.17)
	var bottom_color := Color(0.16, 0.29, 0.41)
	var bands := 28
	var band_h := horizon / float(bands)
	for i in range(bands):
		var t := float(i) / float(bands - 1)
		draw_rect(Rect2(0.0, float(i) * band_h, DESIGN_SIZE.x, band_h + 1.0), top_color.lerp(bottom_color, t))
	for star in _stars:
		var sy := float(star.y)
		if sy > horizon - 110.0:
			continue
		var twinkle := 0.55 + 0.30 * sin(_time * 1.7 + float(star.phase))
		draw_circle(Vector2(float(star.x), sy), float(star.r), Color(0.82, 0.9, 1.0, twinkle))
	var moon_pos: Vector2 = runtime.level.moon_pos
	var moon_screen := grid_to_screen(moon_pos)
	var radius := float(runtime.level.moon_radius) * CELL_PX
	for i in range(5):
		draw_circle(moon_screen, radius + 18.0 + float(i) * 16.0, Color(1.0, 0.93, 0.66, 0.028))
	draw_circle(moon_screen, radius, Color(1.0, 0.95, 0.75, 1.0))
	draw_circle(moon_screen + Vector2(-0.28, -0.2) * radius, radius * 0.74, Color(1.0, 0.985, 0.86, 0.38))
	draw_circle(moon_screen + Vector2(0.27, 0.24) * radius, radius * 0.15, Color(0.83, 0.73, 0.52, 0.65))
	draw_circle(moon_screen + Vector2(-0.28, 0.23) * radius, radius * 0.11, Color(0.83, 0.73, 0.52, 0.55))
	draw_circle(moon_screen + Vector2(0.13, -0.34) * radius, radius * 0.085, Color(0.83, 0.73, 0.52, 0.5))
	draw_rect(Rect2(0.0, horizon - 1.0, DESIGN_SIZE.x, 3.0), Color(0.5, 0.76, 0.89, 0.2))


func _draw_water() -> void:
	var top := _water_screen_y()
	var deep := Color(0.012, 0.06, 0.12)
	var shallow := Color(0.055, 0.225, 0.33)
	var bands := 12
	var band_h := (DESIGN_SIZE.y - top) / float(bands)
	for i in range(bands):
		var t := float(i) / float(bands - 1)
		draw_rect(Rect2(0.0, top + float(i) * band_h, DESIGN_SIZE.x, band_h + 1.0), shallow.lerp(deep, t))
	for line_index in range(5):
		var y := top + 20.0 + float(line_index) * 27.0
		var points := PackedVector2Array()
		var x := 0.0
		while x <= DESIGN_SIZE.x + 12.0:
			points.append(Vector2(x, y + sin(x * 0.022 + _time * 1.2 + float(line_index)) * (3.0 + float(line_index))))
			x += 18.0
		draw_polyline(points, Color(0.5, 0.8, 0.93, 0.11), 2.0, true)


func _draw_branches() -> void:
	var branches: Array = runtime.level.get("branches", [])
	for branch in branches:
		var base_screen := grid_to_screen(branch.pos)
		var end_grid := LevelGeometry.branch_anchor_grid(branch)
		var end_screen := grid_to_screen(end_grid)
		draw_line(base_screen, end_screen, Color(0.04, 0.025, 0.02, 0.55), 38.0, true)
		draw_line(base_screen, end_screen, Color(0.48, 0.30, 0.18), 28.0, true)
		draw_line(base_screen + Vector2(-6.0, 0.0), end_screen + Vector2(-6.0, 0.0), Color(0.68, 0.49, 0.3, 0.55), 5.0, true)
		draw_circle(base_screen, 18.0, Color(0.4, 0.25, 0.15))
		draw_circle(end_screen, 14.0, Color(0.42, 0.27, 0.16))
		draw_circle(base_screen.lerp(end_screen, 0.42) + Vector2(7.0, 0.0), 5.0, Color(0.27, 0.15, 0.08))
		# A small leafy cap gives the branch a readable top end.
		draw_circle(base_screen + Vector2(-26.0, -8.0), 26.0, Color(0.12, 0.32, 0.29, 0.95))
		draw_circle(base_screen + Vector2(28.0, -18.0), 30.0, Color(0.14, 0.38, 0.32, 0.95))
		draw_circle(base_screen + Vector2(0.0, -34.0), 30.0, Color(0.18, 0.43, 0.34, 0.95))
		draw_circle(base_screen + Vector2(-8.0, -30.0), 12.0, Color(0.32, 0.58, 0.39, 0.55))


func _draw_pile_backdrop() -> void:
	var rect := Rect2(PILE_LEFT - 18.0, PILE_TOP - 14.0, PILE_WIDTH + 36.0, PILE_HEIGHT + 30.0)
	draw_style_box(_pile_style, rect)


func _joint_color(state: String) -> Color:
	match state:
		"STRAINING":
			return Color(1.0, 0.70, 0.29, 0.98)
		"BROKEN":
			return Color(0.55, 0.25, 0.25, 0.7)
		"PRE":
			return Color(0.68, 0.88, 0.92, 0.9)
		_:
			return Color(0.47, 0.92, 0.68, 0.96)


func _draw_joint_links() -> void:
	var joint_ids: Array = runtime.joints.keys()
	for jid in joint_ids:
		var joint: Dictionary = runtime.joints[jid]
		if String(joint.state) == "BROKEN":
			continue
		var anchor: Vector2 = joint.parent_anchor
		var anchor_screen := grid_to_screen(anchor)
		var child: Dictionary = runtime.nodes.get(String(joint.child_node), {})
		if child.is_empty() or String(child.position_state) != "Mounted":
			continue
		var child_screen := grid_to_screen(child.position)
		var child_radius := _body_radius(String(child.kind_id))
		draw_line(anchor_screen, child_screen - Vector2(0.0, child_radius - 5.0), Color(0.08, 0.05, 0.035, 0.7), 6.0, true)
		var state := String(joint.state)
		var color := _joint_color(state)
		draw_circle(anchor_screen, 18.0, Color(0.03, 0.065, 0.105, 0.94))
		draw_arc(anchor_screen, 17.0, 0.0, TAU, 32, color, 5.0, true)
		if state == "STRAINING":
			var frac := clampf(float(joint.window_left) / maxf(float(joint.window_total), 0.001), 0.0, 1.0)
			draw_arc(anchor_screen, 26.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 40, Color(1.0, 0.88, 0.5, 0.98), 6.0, true)
			draw_circle(anchor_screen, 6.0, color)
		else:
			draw_circle(anchor_screen, 6.0, color)


func _body_radius(kind_id: String) -> float:
	match kind_id:
		"fat":
			return 54.0
		"baby":
			return 34.0
		"longtail":
			return 49.0
		"twintail":
			return 49.0
		"spring":
			return 46.0
		_:
			return 46.0


func _body_color(kind_id: String) -> Color:
	match kind_id:
		"fat":
			return Color(0.82, 0.55, 0.30)
		"baby":
			return Color(0.76, 0.58, 0.45)
		"longtail":
			return Color(0.57, 0.43, 0.34)
		"twintail":
			return Color(0.62, 0.42, 0.5)
		"spring":
			return Color(0.47, 0.63, 0.55)
		_:
			return Color(0.66, 0.46, 0.32)


func _draw_monkey(center: Vector2, kind_id: String, alpha: float = 1.0) -> void:
	var r := _body_radius(kind_id)
	var body := _body_color(kind_id)
	body.a = alpha
	var dark := body.darkened(0.38)
	dark.a = alpha
	var ear := body.darkened(0.2)
	ear.a = alpha
	draw_circle(center + Vector2(-0.72 * r, -0.52 * r), 0.34 * r, ear)
	draw_circle(center + Vector2(0.72 * r, -0.52 * r), 0.34 * r, ear)
	draw_circle(center, r, body)
	draw_arc(center, r - 1.5, 0.0, TAU, 40, Color(0.12, 0.075, 0.05, alpha), 4.0, true)
	draw_circle(center + Vector2(0.0, 0.17 * r), 0.57 * r, Color(0.93, 0.79, 0.63, alpha))
	draw_circle(center + Vector2(-0.22 * r, -0.06 * r), 0.072 * r, Color(0.08, 0.055, 0.04, alpha))
	draw_circle(center + Vector2(0.22 * r, -0.06 * r), 0.072 * r, Color(0.08, 0.055, 0.04, alpha))
	draw_circle(center + Vector2(-0.20 * r, -0.08 * r), 0.022 * r, Color(1.0, 1.0, 1.0, alpha))
	draw_circle(center + Vector2(0.24 * r, -0.08 * r), 0.022 * r, Color(1.0, 1.0, 1.0, alpha))
	draw_circle(center + Vector2(0.0, 0.17 * r), 0.085 * r, Color(0.29, 0.17, 0.10, alpha))
	draw_arc(center + Vector2(0.0, 0.21 * r), 0.23 * r, 0.16 * PI, 0.84 * PI, 16, Color(0.28, 0.15, 0.09, alpha), 3.5, true)
	if kind_id == "fat":
		draw_arc(center, r * 0.8, 0.76 * PI, 0.93 * PI, 12, Color(1.0, 0.9, 0.7, 0.28 * alpha), 5.0, true)
	if kind_id == "baby":
		draw_circle(center + Vector2(-0.27 * r, -0.10 * r), 0.20 * r, Color(1.0, 0.68, 0.55, 0.28 * alpha))
		draw_circle(center + Vector2(0.27 * r, -0.10 * r), 0.20 * r, Color(1.0, 0.68, 0.55, 0.28 * alpha))


func _draw_mounted_nodes() -> void:
	var node_ids: Array = runtime.nodes.keys()
	for nid in node_ids:
		var n: Dictionary = runtime.nodes[nid]
		if String(n.position_state) != "Mounted" or String(n.state) == "BROKEN":
			continue
		var center := grid_to_screen(n.position)
		var kind_id := String(n.kind_id)
		var r := _body_radius(kind_id)
		var parent_joint: Dictionary = runtime.joints.get(String(n.parent_joint), {})
		if String(parent_joint.get("state", "")) == "STRAINING":
			var pulse := 0.5 + 0.5 * sin(_time * 12.0)
			draw_circle(center, r + 8.0, Color(1.0, 0.58, 0.22, 0.09 + 0.07 * pulse))
			draw_arc(center, r + 7.0, 0.0, TAU, 40, Color(1.0, 0.65, 0.3, 0.4 + 0.3 * pulse), 4.0, true)
		_draw_monkey(center, kind_id)


func _draw_pile_nodes() -> void:
	var count := runtime.pile_stack.size()
	for i in range(count):
		var nid := String(runtime.pile_stack[i])
		if not runtime.nodes.has(nid):
			continue
		var n: Dictionary = runtime.nodes[nid]
		if String(n.position_state) != "Available":
			continue
		var center := pool_screen_center(i)
		var kind_id := String(n.kind_id)
		var r := _body_radius(kind_id)
		var is_top := i == count - 1 and runtime.can_pick(nid)
		if is_top:
			var pulse := 0.5 + 0.5 * sin(_time * 4.2)
			draw_circle(center, r + 10.0, Color(1.0, 0.82, 0.4, 0.055 + 0.045 * pulse))
			draw_arc(center, r + 10.0, 0.0, TAU, 44, Color(1.0, 0.84, 0.48, 0.72 + 0.24 * pulse), 4.5, true)
			var tip := center + Vector2(0.0, -r - 34.0)
			draw_colored_polygon(PackedVector2Array([
				tip + Vector2(-12.0, -13.0), tip + Vector2(12.0, -13.0), tip + Vector2(0.0, 2.0)
			]), Color(1.0, 0.84, 0.48, 0.94))
		_draw_monkey(center, kind_id)
		if bool(n.get("decoy", false)):
			draw_arc(center, r + 4.0, 0.2, 2.9, 20, Color(0.55, 0.8, 1.0, 0.75), 3.0, true)


func _draw_dynamic_effects() -> void:
	if runtime.terminal_won:
		var moon_center := grid_to_screen(runtime.level.moon_pos)
		var moon_radius := float(runtime.level.moon_radius) * CELL_PX
		for i in range(3):
			var phase := fmod(_time * 0.65 + float(i) / 3.0, 1.0)
			draw_arc(moon_center, moon_radius + 12.0 + phase * 64.0, 0.0, TAU, 44, Color(1.0, 0.9, 0.56, (1.0 - phase) * 0.42), 3.0, true)
	if runtime.break_pending and runtime.fall_active:
		var t := clampf(runtime.fall_elapsed / maxf(runtime.fall_duration, 0.001), 0.0, 1.0)
		var i := 0
		for nid in runtime.fall_nodes:
			if not runtime.nodes.has(String(nid)):
				i += 1
				continue
			var n: Dictionary = runtime.nodes[nid]
			var base := grid_to_screen(n.position)
			var drop := t * 110.0 + t * t * 470.0
			var sway := sin(t * 9.0 + float(i)) * 12.0 * t
			_draw_monkey(base + Vector2(sway, drop), String(n.kind_id), 1.0 - 0.12 * t)
			i += 1
	elif runtime.restore_state != "IDLE":
		_draw_splash_and_ripples()


func _draw_splash_and_ripples() -> void:
	var water_y := float(runtime.level.water_y)
	var water_screen_y := grid_to_screen(Vector2(0.0, water_y)).y
	var center_x := 540.0
	if runtime.joints.has(runtime.fall_joint_id):
		center_x = grid_to_screen(runtime.joints[runtime.fall_joint_id].parent_anchor).x
	elif not runtime.level.branches.is_empty():
		center_x = grid_to_screen(LevelGeometry.branch_anchor_grid(runtime.level.branches[0])).x
	for i in range(3):
		var phase := fmod(runtime.restore_elapsed * 0.85 + float(i) * 0.33, 1.0)
		var rx := 24.0 + phase * 210.0
		_draw_ellipse_outline(Vector2(center_x, water_screen_y), rx, rx * 0.25, Color(0.69, 0.95, 1.0, (1.0 - phase) * 0.55), 3.0)
	if runtime.restore_elapsed < 0.95:
		var tt := runtime.restore_elapsed
		for i in range(11):
			var angle := -PI * 0.5 + (float(i) - 5.0) * 0.14
			var speed := 310.0 + float((i * 37) % 100)
			var p := Vector2(center_x + cos(angle) * speed * tt, water_screen_y + sin(angle) * speed * tt + 470.0 * tt * tt)
			if p.y < water_screen_y - 2.0:
				draw_circle(p, 4.0 + float((i * 7) % 4), Color(0.69, 0.95, 1.0, (1.0 - tt / 0.95) * 0.75))


func _draw_ellipse_outline(center: Vector2, rx: float, ry: float, color: Color, width: float) -> void:
	var points := PackedVector2Array()
	for i in range(49):
		var angle := TAU * float(i) / 48.0
		points.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	draw_polyline(points, color, width, true)


func _draw_drag_state() -> void:
	if runtime.dragging_id == "" or not runtime.nodes.has(runtime.dragging_id):
		return
	var piece: Dictionary = runtime.nodes[runtime.dragging_id]
	var kind_id := String(piece.kind_id)
	var pointer_center := grid_to_screen(runtime.drag_center)
	var hover: Dictionary = runtime.hover
	if not hover.is_empty():
		var port: Dictionary = hover.port
		var port_screen := grid_to_screen(port.anchor_grid)
		var target_screen := grid_to_screen(hover.target_center)
		var allowed := bool(hover.allowed)
		var warn := String(hover.reason) == "OVERLOAD_WARN"
		if allowed:
			var color := Color(1.0, 0.78, 0.33, 0.96) if warn else Color(0.46, 1.0, 0.84, 0.96)
			draw_circle(port_screen, 24.0, Color(color.r, color.g, color.b, 0.09))
			draw_arc(port_screen, 24.0, 0.0, TAU, 40, color, 5.0, true)
			draw_circle(target_screen, _body_radius(kind_id) + 6.0, Color(color.r, color.g, color.b, 0.08))
			draw_arc(target_screen, _body_radius(kind_id) + 6.0, 0.0, TAU, 44, Color(color.r, color.g, color.b, 0.6), 3.0, true)
			_draw_monkey(target_screen, kind_id, 0.34)
		else:
			var bad := Color(1.0, 0.38, 0.38, 0.95)
			draw_circle(port_screen, 24.0, Color(bad.r, bad.g, bad.b, 0.08))
			draw_arc(port_screen, 24.0, 0.0, TAU, 40, bad, 5.0, true)
			draw_line(port_screen + Vector2(-9.0, -9.0), port_screen + Vector2(9.0, 9.0), bad, 4.0, true)
			draw_line(port_screen + Vector2(9.0, -9.0), port_screen + Vector2(-9.0, 9.0), bad, 4.0, true)
	_draw_monkey(pointer_center, kind_id)
	var r := _body_radius(kind_id)
	draw_arc(pointer_center, r + 7.0, 0.0, TAU, 44, Color(1.0, 0.95, 0.8, 0.4), 3.0, true)
