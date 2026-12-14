# VERTICAL SLICE - NOT FOR PRODUCTION
# Validation Question: 带“树的两口机位 + 双尾分叉”的承重树，能否在 3 分钟内验证分叉规则？
# Date: 2026-12-11
extends Node2D

const FALL_G := 2600.0  # px/s²，自由落体加速度（整组共用）

static var pending_level_path := ""

@export var level_path := "res://prototypes/monkeymoon-vertical-slice/data/levels/art-01.json"
@export var bg_path := ""

@onready var slots_root: Node2D = $Slots
@onready var chain_root: Node2D = $Chain
@onready var tray: Node2D = $Tray
@onready var window_bg: ColorRect = $HUD/WindowBg
@onready var window_fill: ColorRect = $HUD/WindowFill
@onready var message_label: Label = $HUD/Message
@onready var overlay: Control = $HUD/Overlay
@onready var result_label: Label = $HUD/Overlay/Center/Result
@onready var restart_button: Button = $HUD/Overlay/Center/RestartButton
@onready var branch_rect: ColorRect = $Branch

var level: Dictionary = {}
var state: TreeState
var pool: Array = []
var dragging_node: Node2D = null
var node_monkeys: Dictionary = {}
var message_timer := 0.0
var lost_delay := -1.0
var _falling: Array = []


func _ready() -> void:
	_build_bg()
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_size(Vector2i(540, 960))
		DisplayServer.window_set_position(
			(DisplayServer.screen_get_size() - Vector2i(540, 960)) / 2
		)
	if pending_level_path != "":
		level_path = pending_level_path
		pending_level_path = ""
	var f := FileAccess.open(level_path, FileAccess.READ)
	if f:
		level = JSON.parse_string(f.get_as_text())
	state = TreeState.new()
	state.placed.connect(_on_placed)
	state.break_happened.connect(_on_break)
	state.slots_changed.connect(_rebuild_slots)
	state.won.connect(_on_won)
	state.lost.connect(_on_lost)
	restart_button.pressed.connect(_restart)
	if has_node("WorldArt"):
		$WorldArt.setup(level)
	if has_node("Moon") and level.has("moon"):
		$Moon.position = Vector2(float(level["moon"]["x"]), float(level["moon"]["y"]))
		$Moon.visible = true
	_build_pool()
	_restart()


func _build_bg() -> void:
	if bg_path == "":
		return
	var tr := TextureRect.new()
	tr.texture = load(bg_path)
	tr.position = Vector2.ZERO
	tr.size = Vector2(1080.0, 1920.0)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.z_index = -10
	add_child(tr)
	move_child(tr, 0)

func _build_pool() -> void:
	pool.clear()
	for child in tray.get_children():
		if child is Area2D and child.get("kind_id") != null:
			pool.append({"node": child, "home": child.position, "used": false})


func _apply_level_traits() -> void:
	var decoy_name := str(level.get("decoy_name", ""))
	var sick_names: Array = level.get("sick_names", [])
	for p in pool:
		var n: Area2D = p["node"]
		n.set("sick", sick_names.has(str(n.name)))
		if decoy_name != "" and str(n.name) == decoy_name:
			n.set_meta("decoy", true)
		else:
			n.remove_meta("decoy")
		n.call("refresh")

func _stars_pop(count: int) -> void:
	# 三星逐个弹出：先 0.2 倍缩放再回弹
	for i in range(3):
		var lab := Label.new()
		lab.text = "★"
		lab.add_theme_font_size_override("font_size", 96)
		lab.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3) if i < count else Color(0.35, 0.4, 0.46))
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lab.size = Vector2(160, 110)
		lab.position = Vector2(300 + i * 180, 540)
		lab.pivot_offset = Vector2(80, 55)
		lab.scale = Vector2(0.2, 0.2)
		overlay.get_node("Center").add_child(lab)
		var tw := create_tween()
		tw.tween_interval(0.12 * i + 0.05)
		tw.tween_property(lab, "scale", Vector2(1.15, 1.15), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(lab, "scale", Vector2(1.0, 1.0), 0.08)


func _restart() -> void:
	_apply_level_traits()
	for p in pool:
		var n: Area2D = p["node"]
		n.reparent(tray)
		n.position = p["home"]
		n.modulate = Color(1, 1, 1, 1)
		n.rotation = 0.0
		n.call("clear_ratio")
		p["used"] = false
	dragging_node = null
	node_monkeys.clear()
	_falling.clear()
	_sag_cur.clear()
	state.setup(level)
	overlay.visible = false
	result_label.text = ""
	lost_delay = -1.0
	message_timer = 0.0
	message_label.text = ""
	window_bg.visible = false
	window_fill.visible = false
	branch_rect.offset_top = float(level.get("branch_y", 620.0))
	branch_rect.offset_bottom = branch_rect.offset_top + 26.0


func _rebuild_slots() -> void:
	for c in slots_root.get_children():
		c.queue_free()
	for s in state.free_slots():
		var marker := preload("res://prototypes/monkeymoon-vertical-slice/scenes/slot.tscn").instantiate()
		slots_root.add_child(marker)
		marker.position = Vector2(float(s["x"]), float(s["y"]))


func _process(delta: float) -> void:
	state.tick(delta)
	queue_redraw()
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
	elif event is InputEventKey and event.pressed and event.keycode == KEY_1:
		get_tree().change_scene_to_file("res://prototypes/monkeymoon-vertical-slice/main/main.tscn")


func _try_pick(pos: Vector2) -> void:
	if _frozen:
		return
	if not state.can_place():
		return
	for p in pool:
		if p["used"]:
			continue
		var n: Area2D = p["node"]
		if pos.distance_to(n.global_position) <= 56.0:
			dragging_node = n
			var decoy_name: String = str(level.get("decoy_name", ""))
			if decoy_name != "" and str(n.name) == decoy_name:
				n.set_meta("decoy", true)
				_flash("诱饵！它扛不住任何猴")
				var tw := create_tween()
				tw.tween_property(n, "rotation", 0.12, 0.05)
				tw.tween_property(n, "rotation", -0.12, 0.05)
				tw.tween_property(n, "rotation", 0.0, 0.05)
			elif bool(n.get("sick")):
				_flash("病猴：承重只有 2/3")
			return


func _try_drop(pos: Vector2) -> void:
	if _frozen:
		return
	if dragging_node == null:
		return
	var n := dragging_node
	dragging_node = null
	var idx := state.nearest_slot(pos)
	if idx < 0:
		n.global_position = _home_of(n)
		_flash("没挂上，松手太远")
		return
	var slots := state.free_slots()
	var slot: Dictionary = slots[idx]
	_pending_node = n
	_last_slot = slot
	var res: String = state.try_place(n.get("kind_id"), n.get("sick"), idx, bool(n.get_meta("decoy", false)))
	if res != "ok":
		_pending_node = null
		n.global_position = _home_of(n)
		_flash("超重，这只猴扛不住" if res == "rejected" else "窗口还没结算完")
		return
	if bool(n.get_meta("decoy", false)):
		# 诱饵：挂上即断，整条链跟着掉
		var idx_placed: int = state.nodes.size() - 1
		_flash("诱饵露馅！整条链断了")
		state.force_break(idx_placed)
	elif str(level.get("win_by", "count")) == "reach":
		_check_reach()


var _last_slot: Dictionary = {}


func _home_of(n: Node2D) -> Vector2:
	for p in pool:
		if p["node"] == n:
			return p["home"]
	return Vector2.ZERO


func _on_placed(node_index: int, kind_id: String) -> void:
	var n := _pending_node
	if n == null:
		return
	_pending_node = null
	n.reparent(chain_root)
	n.position = Vector2(float(_last_slot["x"]), float(_last_slot["y"]))
	n.set_meta("base_y", n.position.y)
	n.rotation = 0.0
	node_monkeys[node_index] = n
	for p in pool:
		if p["node"] == n:
			p["used"] = true


var _pending_node: Node2D = null
var _sag_cur := {}


func _on_break(break_index: int, restored: Array) -> void:
	_flash("手滑了！%d 只掉进水里" % restored.size())
	var dead: Array = []
	for idx in node_monkeys.keys():
		if not state.alive(int(idx)):
			dead.append(idx)
	var group: Array = []
	for idx in dead:
		var m: Node2D = node_monkeys[idx]
		node_monkeys.erase(idx)
		_sag_cur.erase(idx)
		group.append(m)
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


func _draw() -> void:
	# 分叉/链条关系可视化：从父猴到子猴画一根细尾巴线，双尾自然呈 Y 形
	for idx in node_monkeys.keys():
		var i := int(idx)
		if i < 0 or i >= state.nodes.size():
			continue
		var pi := int(state.nodes[i]["parent"])
		if pi < 0 or not node_monkeys.has(pi):
			continue
		var a: Node2D = node_monkeys[pi]
		var b: Node2D = node_monkeys[i]
		draw_line(a.position + Vector2(0, 18), b.position + Vector2(0, -18), Color(0.85, 0.68, 0.40, 0.55), 3.0)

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


func _return_to_tray(m: Node2D) -> void:
	m.remove_meta("falling")
	for p in pool:
		if p["node"] == m:
			p["used"] = false
	m.reparent(tray)
	m.position = _home_of(m)
	m.rotation = 0.0
	m.modulate = Color(1, 1, 1, 1)
	m.call("clear_ratio")


var _next_button: Button = null
var _frozen := false
var last_win_tip_id := ""
var last_win_point := Vector2.ZERO

const PX_PER_CELL := 124.0
const REACH_EPS_CELLS := 0.02
const REACH_HALF_BODY := 0.5


func _is_leaf(c: Node2D, all_kids: Array) -> bool:
	for o in all_kids:
		if o == c:
			continue
		if o.position.y > c.position.y + 20.0 and absf(o.position.x - c.position.x) < 80.0:
			return false
	return true


func _terminal_anchor_points() -> Array:
	var kids: Array = []
	for c in get_node("Chain").get_children():
		if c is Node2D:
			kids.append(c)
	var out: Array = []
	for c in kids:
		if not _is_leaf(c, kids):
			continue
		for raw in MonkeyKindData.tail_anchors(str(c.get("kind_id"))):
			var off: Vector2 = raw
			var anchor: Vector2 = c.global_position + off
			var point: Vector2 = anchor + off.normalized() * REACH_HALF_BODY * PX_PER_CELL
			out.append({"point": point, "node": c})
	# GDD F3 的确定性顺序：先按 -y（越高越先），再按 x，再按名字
	out.sort_custom(func(a, b):
		var ca: Node2D = a["node"]
		var cb: Node2D = b["node"]
		if absf(ca.position.y - cb.position.y) > 0.01:
			return ca.position.y < cb.position.y
		if absf(ca.position.x - cb.position.x) > 0.01:
			return ca.position.x < cb.position.x
		return str(ca.name) < str(cb.name)
	)
	return out


func _check_reach() -> bool:
	# 够月判胜（GDD #moon-reach F1/F2）：遍历所有叶子节点的尾巴锚点
	if _frozen:
		return false
	var moon: Sprite2D = get_node_or_null("Moon") as Sprite2D
	if moon == null:
		return false
	var moon_r: float = float(level.get("moon", {}).get("radius", 0.6)) * PX_PER_CELL
	for item in _terminal_anchor_points():
		var point: Vector2 = item["point"]
		if point.distance_to(moon.global_position) <= moon_r + REACH_EPS_CELLS * PX_PER_CELL:
			last_win_tip_id = str(item["node"].name)
			last_win_point = point
			_on_won()
			return true
	return false


func _on_won() -> void:
	if _frozen:
		return
	_frozen = true
	state.finished = true
	if dragging_node != null:
		_return_to_tray(dragging_node)
		dragging_node = null
	var used := state.count_placed()
	var star := state.stars()
	if str(level.get("win_by", "count")) == "reach":
		result_label.text = "够到月亮了！"
	else:
		result_label.text = "用猴 %d / 目标 %d" % [used, state.target_length]
	_stars_pop(star)
	var next_path := str(level.get("next", ""))
	if _next_button == null:
		_next_button = Button.new()
		_next_button.text = "下一关"
		_next_button.custom_minimum_size = Vector2(360, 84)
		_next_button.add_theme_font_size_override("font_size", 40)
		_next_button.pressed.connect(_go_next)
		$HUD/Overlay/Center.add_child(_next_button)
		_next_button.position = Vector2(360, 1270)
		_next_button.size = Vector2(360, 84)
	_next_button.visible = next_path != ""
	restart_button.position = Vector2(360, 1176)
	restart_button.size = Vector2(360, 84)
	restart_button.add_theme_font_size_override("font_size", 40)
	var dim: ColorRect = overlay.get_node("Dim")
	dim.position = Vector2.ZERO
	dim.size = Vector2(1080, 1920)
	overlay.visible = true

func _go_next() -> void:
	var next_path := str(level.get("next", ""))
	if next_path == "":
		return
	pending_level_path = next_path
	get_tree().reload_current_scene()


func _on_lost() -> void:
	lost_delay = 2.2


func _flash(text: String) -> void:
	message_label.text = text
	message_timer = 1.6
	message_label.modulate.a = 1.0


func _drag_preview() -> Dictionary:
	var out := {}
	if dragging_node == null or not state.can_place():
		return out
	var idx := state.nearest_slot(get_global_mouse_position())
	if idx < 0:
		return out
	var rs: Array = state.preview_ratios(dragging_node.get("kind_id"), dragging_node.get("sick"), idx, bool(dragging_node.get_meta("decoy", false)))
	for r in rs:
		var i := int(r["index"])
		if i < state.nodes.size():
			out[i] = r
		else:
			out[i] = r
			dragging_node.call("set_ratio", float(r["ratio"]), LoadSolver.band_of(float(r["ratio"])))
	return out


func _apply_ratios(preview: Dictionary) -> void:
	var rs := state.ratios()
	for r in rs:
		var idx := int(r["index"])
		if not node_monkeys.has(idx):
			continue
		var m: Node2D = node_monkeys[idx]
		if m.has_meta("falling"):
			continue
		if preview.has(idx):
			r = preview[idx]
		m.call("set_ratio", float(r["ratio"]), LoadSolver.band_of(float(r["ratio"])))


func _apply_sway(preview: Dictionary) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var rs := state.ratios()
	var counting := state.window_state == "counting"
	var prog := 0.0
	if counting:
		prog = 1.0 - state.window_left / TreeState.WINDOW_SECONDS
	# 每个节点自己的滑移量
	var own := {}
	for r in rs:
		var idx0 := int(r["index"])
		var ratio0 := float(preview[idx0]["ratio"]) if preview.has(idx0) else float(r["ratio"])
		var sag0 := 0.0
		if counting and ratio0 > LoadSolver.RATIO_WARN:
			var hard0 := clampf((ratio0 - LoadSolver.RATIO_WARN) / 0.3, 0.0, 1.0)
			sag0 = 90.0 * pow(clampf((prog - 0.15) / 0.85, 0.0, 1.0), 2.0) * hard0
		own[idx0] = sag0
	# 关节 i 的滑移会带着它下方整棵子树一起下坠：对每个节点沿父链累加
	var target := {}
	for r in rs:
		var idx := int(r["index"])
		var cum := 0.0
		var walk := idx
		while walk >= 0:
			cum += float(own.get(walk, 0.0))
			walk = int(state.nodes[walk]["parent"])
		target[idx] = cum
	# 平滑收敛：窗口结束时不要“啪”地瞬移回原位，而是用几帧弹回去
	var k := clampf(get_process_delta_time() * 14.0, 0.0, 0.35)  # 掉帧时也禁止一步到底
	for r in rs:
		var idx := int(r["index"])
		if not node_monkeys.has(idx):
			continue
		var m: Node2D = node_monkeys[idx]
		if m.has_meta("falling"):
			continue
		var cur := float(_sag_cur.get(idx, 0.0))
		cur = lerpf(cur, float(target[idx]), k)
		_sag_cur[idx] = cur
		var ratio := float(preview[idx]["ratio"]) if preview.has(idx) else float(r["ratio"])
		var stress := clampf(ratio - 0.6, 0.0, 1.0)
		var amp := 0.02 + 0.06 * stress
		m.rotation = sin(t * 1.6 + idx * 0.7) * amp
		if m.has_meta("base_y"):
			m.position.y = float(m.get_meta("base_y")) + cur


func _apply_window_bar() -> void:
	var counting := state.window_state == "counting"
	window_bg.visible = counting
	window_fill.visible = counting
	if counting:
		var ratio := 1.0 - state.window_left / TreeState.WINDOW_SECONDS
		window_fill.size.x = 400.0 * clampf(ratio, 0.0, 1.0)
