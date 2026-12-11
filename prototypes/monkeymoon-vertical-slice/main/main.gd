# VERTICAL SLICE - NOT FOR PRODUCTION
# Validation Question: 一次“拖拽→吸附→承重→0.4s 窗口→断链归位→判胜”闭环能否在 3 分钟内跑通？
# Date: 2026-12-11
extends Node2D

const FALL_G := 2600.0  # px/s²，自由落体加速度（整组共用）

const LEVEL_PATH := "res://prototypes/monkeymoon-vertical-slice/data/levels/a1-05.json"
const MONKEY_GAP := 90.0

@onready var slots_root: Node2D = $Slots
@onready var chain_root: Node2D = $Chain
@onready var tray: Node2D = $Tray
@onready var window_bg: ColorRect = $HUD/WindowBg
@onready var window_fill: ColorRect = $HUD/WindowFill
@onready var message_label: Label = $HUD/Message
@onready var overlay: Control = $HUD/Overlay
@onready var result_label: Label = $HUD/Overlay/Center/Result
@onready var restart_button: Button = $HUD/Overlay/Center/RestartButton

var level: Dictionary = {}
var state: ChainState
var pool: Array = []
var branch_y := 780.0
var dragging_node: Node2D = null
var pending_node: Node2D = null
var _sag_cur := {}
var message_timer := 0.0
var lost_delay := -1.0
var _falling: Array = []


func _ready() -> void:
	# 画面按 1080×1920 设计，桌面窗口缩到一半，靠 project.godot 的 canvas_items 拉伸
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_size(Vector2i(540, 960))
		DisplayServer.window_set_position(
			(DisplayServer.screen_get_size() - Vector2i(540, 960)) / 2
		)
	var f := FileAccess.open(LEVEL_PATH, FileAccess.READ)
	if f:
		level = JSON.parse_string(f.get_as_text())
		branch_y = float(level.get("branch_y", 780.0))
	state = ChainState.new()
	state.placed.connect(_on_placed)
	state.break_happened.connect(_on_break)
	state.won.connect(_on_won)
	state.lost.connect(_on_lost)
	restart_button.pressed.connect(_restart)
	_build_pool()
	_restart()


func _build_pool() -> void:
	pool.clear()
	for child in tray.get_children():
		if child is Area2D and child.get("kind_id") != null:
			pool.append({"node": child, "home": child.position, "used": false})


func _slot_positions() -> Array:
	var out: Array = []
	for s in slots_root.get_children():
		if s is Node2D:
			out.append(float(s.position.x))
	return out


func _restart() -> void:
	for child in chain_root.get_children():
		if child is Area2D:
			var m := child as Area2D
			m.reparent(tray)
			pool[_pool_index(m)]["used"] = false
	for p in pool:
		var n: Area2D = p["node"]
		n.reparent(tray)
		n.position = p["home"]
		n.modulate = Color(1, 1, 1, 1)
		n.call("clear_ratio")
	dragging_node = null
	_sag_cur.clear()
	state.setup(_slot_positions(), pool.size())
	overlay.visible = false
	lost_delay = -1.0
	message_timer = 0.0
	message_label.text = ""
	window_bg.visible = false
	window_fill.visible = false


func _pool_index(n: Node2D) -> int:
	for i in range(pool.size()):
		if pool[i]["node"] == n:
			return i
	return -1


func _process(delta: float) -> void:
	state.tick(delta)
	_tick_falling(delta)
	if message_timer > 0.0:
		message_timer -= delta
		message_label.modulate.a = clampf(message_timer, 0.0, 1.0)
	if lost_delay > 0.0:
		lost_delay -= delta
		if lost_delay <= 0.0:
			result_label.text = "链断了，重新来"
			overlay.visible = true
	var preview := {}
	if dragging_node != null:
		dragging_node.global_position = get_global_mouse_position()
		preview = _drag_preview()
	_apply_ratios(preview)
	_apply_sway(preview)
	_apply_window_bar()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_try_pick(event.position)
		else:
			_try_drop(event.position)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_R:
		_restart()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_2:
		get_tree().change_scene_to_file("res://prototypes/monkeymoon-vertical-slice/main/main2.tscn")


func _try_pick(pos: Vector2) -> void:
	if not state.can_place():
		return
	for p in pool:
		if p["used"]:
			continue
		var n: Area2D = p["node"]
		if pos.distance_to(n.global_position) <= 56.0:
			dragging_node = n
			return


func _try_drop(pos: Vector2) -> void:
	if dragging_node == null:
		return
	var n := dragging_node
	dragging_node = null
	var target := _nearest_target(pos)
	if target["type"] == "none":
		n.global_position = _home_of(n)
		_flash("没挂上，松手太远")
		return
	pending_node = n
	var res: String = state.try_place(n.get("kind_id"), n.get("sick"), target["slot"], target["x"])
	if res != "ok":
		pending_node = null
	if res != "ok":
		n.global_position = _home_of(n)
		if res == "rejected":
			_flash("超重，这只猴扛不住")
		else:
			_flash("窗口还没结算完")


func _home_of(n: Node2D) -> Vector2:
	for p in pool:
		if p["node"] == n:
			return p["home"]
	return Vector2.ZERO


func _nearest_target(pos: Vector2) -> Dictionary:
	if state.chain_length() == 0:
		var best := -1
		var best_d := 1e9
		var slot_nodes := slots_root.get_children()
		for i in range(slot_nodes.size()):
			var sn: Node2D = slot_nodes[i]
			var d := pos.distance_to(sn.global_position)
			if d < best_d:
				best_d = d
				best = i
		if best >= 0 and best_d <= 90.0:
			return {"type": "slot", "slot": best, "x": float(slot_nodes[best].global_position.x)}
		return {"type": "none"}
	var tip: Node2D = chain_root.get_child(chain_root.get_child_count() - 1)
	var tip_pos := Vector2(tip.global_position.x, tip.global_position.y)
	if pos.distance_to(tip_pos) <= 110.0:
		return {"type": "tip", "slot": -1, "x": tip_pos.x}
	return {"type": "none"}


func _on_placed(index: int, kind_id: String) -> void:
	var n := pending_node
	pending_node = null
	if n == null:
		return
	n.reparent(chain_root)
	n.global_position = Vector2(float(state.chain[index]["x"]), branch_y + 40.0 + index * MONKEY_GAP)
	state.chain[index]["node"] = n
	n.set_meta("used", true)
	n.set_meta("base_y", n.position.y)
	for p in pool:
		if p["node"] == n:
			p["used"] = true


func _on_break(index: int, restored: Array) -> void:
	_flash("手滑了！%d 只掉进水里" % restored.size())
	var children := chain_root.get_children()
	var group: Array = []
	for i in range(children.size() - 1, index - 1, -1):
		group.append(children[i])
		_sag_cur.erase(i)
	_fall_group(group)


func _fall_group(group: Array) -> void:
	# 自由落体：全组共用同一重力加速度，同一时刻速度相同，队形天然不散；
	# 谁先触水只看高度，靠下的先落，与“谁挂得更高”无关。
	for rank in range(group.size()):
		var m: Node2D = group[rank]
		if m == null or not is_instance_valid(m):
			continue
		m.set_meta("falling", true)
		m.set_meta("fall_vy", 0.0)
		m.set_meta("fall_rank", rank)
		m.set_meta("fall_rot", randf_range(-2.4, 2.4))
		m.set_meta("fall_drift", randf_range(-50.0, 50.0))
		_falling.append(m)


func _tick_falling(delta: float) -> void:
	var water_y := _water_surface_y()
	var i := _falling.size() - 1
	while i >= 0:
		var m: Node2D = _falling[i]
		if not is_instance_valid(m):
			_falling.remove_at(i)
			i -= 1
			continue
		var vy := float(m.get_meta("fall_vy", 0.0)) + FALL_G * delta
		m.set_meta("fall_vy", vy)
		m.position.y += vy * delta
		m.position.x += float(m.get_meta("fall_drift", 0.0)) * delta
		m.rotation += float(m.get_meta("fall_rot", 0.0)) * delta
		if m.position.y >= water_y:
			var rank := int(m.get_meta("fall_rank", 0))
			_falling.remove_at(i)
			_land(m, Vector2(m.position.x, water_y), rank)
		i -= 1


func _water_surface_y() -> float:
	return float(level.get("water_y", 1300.0))


func _splash_at(p: Vector2) -> void:
	var poly := Polygon2D.new()
	var pts := PackedVector2Array()
	for k in range(12):
		var a := TAU * float(k) / 12.0
		pts.append(Vector2(cos(a), sin(a) * 0.35) * 26.0)
	poly.polygon = pts
	poly.color = Color(0.85, 0.95, 1.0, 0.9)
	poly.position = p
	poly.z_index = 6
	add_child(poly)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(poly, "scale", Vector2(1.9, 1.9), 0.5)
	tw.tween_property(poly, "modulate:a", 0.0, 0.5)
	tw.chain().tween_callback(poly.queue_free)


func _land(m: Node2D, target: Vector2, rank: int) -> void:
	# 不淡出、不直接染色：水是半透明遮罩层，猴子沉进水面以下时“透过水看”自然变色
	_splash_at(Vector2(target.x, _water_surface_y()))
	var home_local: Vector2 = _home_of(m)
	var home_global: Vector2 = tray.to_global(home_local)
	var f := create_tween()
	f.tween_property(m, "position", target + Vector2(randf_range(-20.0, 20.0), 110.0), 0.35).set_trans(
		Tween.TRANS_QUAD
	).set_ease(Tween.EASE_IN)
	# 归位一只一只来：按顺序错开，不要一起浮回去
	# 回收也按距离换算成匀速：否则同样 0.55s、距离不同，看起来就是“有的快有的慢”
	var back_dist: float = m.global_position.distance_to(home_global)
	var back_dur: float = maxf(back_dist / 950.0, 0.35)
	f.tween_interval(0.18 * float(rank))
	f.tween_property(m, "global_position", home_global, back_dur).set_trans(Tween.TRANS_LINEAR)
	f.tween_callback(_return_to_tray.bind(m))

func _fall_into_water(m: Node2D) -> void:
	m.set_meta("falling", true)
	var water_y := float(level.get("water_y", 1300.0)) + 160.0
	var target_x: float = m.position.x + randf_range(-90.0, 90.0)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(m, "position", Vector2(target_x, water_y), 0.6).set_trans(
		Tween.TRANS_QUAD
	).set_ease(Tween.EASE_IN)
	tw.tween_property(m, "rotation", randf_range(-1.6, 1.6), 0.6)
	tw.tween_property(m, "modulate:a", 0.0, 0.45).set_delay(0.3)
	tw.chain().tween_callback(_return_to_tray.bind(m))


func _on_won() -> void:
	result_label.text = "通关！"
	overlay.visible = true


func _on_lost() -> void:
	lost_delay = 2.2


func _return_to_tray(m: Node2D) -> void:
	m.remove_meta("falling")
	var pi := _pool_index(m)
	if pi >= 0:
		pool[pi]["used"] = false
	m.reparent(tray)
	m.position = _home_of(m)
	m.rotation = 0.0
	m.modulate = Color(1, 1, 1, 1)
	m.call("clear_ratio")


func _flash(text: String) -> void:
	message_label.text = text
	message_timer = 1.6
	message_label.modulate.a = 1.0


func _drag_preview() -> Dictionary:
	var out := {}
	if dragging_node == null or not state.can_place():
		return out
	var target := _nearest_target(get_global_mouse_position())
	if target.get("type", "none") == "none":
		return out
	var x := float(target["x"])
	var rs: Array = state.preview_ratios(dragging_node.get("kind_id"), dragging_node.get("sick"), x)
	var children := chain_root.get_children()
	for i in range(min(children.size(), rs.size())):
		out[i] = rs[i]
	if rs.size() > children.size():
		out[children.size()] = rs[rs.size() - 1]
		dragging_node.call("set_ratio", float(rs[rs.size() - 1]["ratio"]), rs[rs.size() - 1]["band"])
	return out


func _apply_ratios(preview: Dictionary) -> void:
	var rs := LoadSolver.ratios(state.chain)
	var children := chain_root.get_children()
	for i in range(children.size()):
		if children[i].has_meta("falling"):
			continue
		if preview.has(i):
			children[i].call("set_ratio", float(preview[i]["ratio"]), preview[i]["band"])
		elif i < rs.size():
			children[i].call("set_ratio", float(rs[i]["ratio"]), rs[i]["band"])


func _apply_sway(preview: Dictionary) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var rs := LoadSolver.ratios(state.chain)
	var children := chain_root.get_children()
	var counting := state.window_state == "counting"
	var prog := 0.0
	if counting:
		prog = 1.0 - state.window_left / ChainState.WINDOW_SECONDS
	var own: Array = []
	for i in range(children.size()):
		var ratio0 := float(preview[i]["ratio"]) if preview.has(i) else (float(rs[i]["ratio"]) if i < rs.size() else 0.0)
		var sag0 := 0.0
		if counting and ratio0 > LoadSolver.RATIO_WARN:
			var hard0 := clampf((ratio0 - LoadSolver.RATIO_WARN) / 0.3, 0.0, 1.0)
			sag0 = 90.0 * pow(clampf((prog - 0.15) / 0.85, 0.0, 1.0), 2.0) * hard0
		own.append(sag0)
	var k := clampf(get_process_delta_time() * 14.0, 0.0, 0.35)  # 掉帧时也禁止一步到底
	var cum := 0.0
	for i in range(children.size()):
		var m: Node2D = children[i]
		cum += float(own[i])
		if m.has_meta("falling"):
			continue
		var cur := float(_sag_cur.get(i, 0.0))
		cur = lerpf(cur, cum, k)
		_sag_cur[i] = cur
		var ratio := float(preview[i]["ratio"]) if preview.has(i) else (float(rs[i]["ratio"]) if i < rs.size() else 0.0)
		var stress := clampf(ratio - 0.6, 0.0, 1.0)
		var amp := 0.02 + 0.06 * stress
		m.rotation = sin(t * 1.6 + i * 0.7) * amp
		if m.has_meta("base_y"):
			m.position.y = float(m.get_meta("base_y")) + cur


func _apply_window_bar() -> void:
	var counting := state.window_state == "counting"
	window_bg.visible = counting
	window_fill.visible = counting
	if counting:
		var ratio := 1.0 - state.window_left / ChainState.WINDOW_SECONDS
		window_fill.size.x = 400.0 * clampf(ratio, 0.0, 1.0)
