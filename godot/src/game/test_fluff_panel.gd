## 毛绒外观调参面板回归：13 个滑杆初值 = 各块 FLUFF_DEFAULTS，拖动写进 5 只块的材质，
## 改 bevel 重建内收轮廓且不丢其它调过的值；F2 开关并与物理面板互斥。
extends SceneTree
const SCENE := preload("res://src/game/board.tscn")

var fails: Array = []


func _initialize() -> void:
	call_deferred("_run")


func _check(name: String, ok: bool) -> void:
	if not ok:
		fails.append(name)


func _by_field(rows: Array) -> Dictionary:
	var d := {}
	for row in rows:
		d[row.字段] = row
	return d


func _run() -> void:
	var b = SCENE.instantiate()
	root.add_child(b)
	await process_frame
	var panel = b.get_node("UI/FluffPanel")
	var rows: Array = panel._rows
	var by := _by_field(rows)
	_check("启动时毛绒面板收起", not panel.visible)
	_check("共 13 个毛绒参数行且唯一", rows.size() == 13 and by.size() == 13)
	for field in by:
		var row = by[field]
		var slider: HSlider = row.get_node("Slider")
		_check(field + " 滑杆范围有效", slider.min_value < slider.max_value and slider.step > 0.0)
		_check(field + " 初值 = 默认值", is_equal_approx(slider.value, float(b.pieces[0].FLUFF_DEFAULTS[field])))
		_check(field + " 有标题", row.get_node("Param").text != "")
	_check("初值 fuzz=9", is_equal_approx(by["fuzz"].get_node("Slider").value, 9.0))
	_check("初值 shell_count=2", is_equal_approx(by["shell_count"].get_node("Slider").value, 2.0))

	by["strand_freq"].get_node("Slider").value = 2.0
	var all_set := true
	for p in b.pieces:
		if not is_equal_approx(float(p._fluff_mat.get_shader_parameter("strand_freq")), 2.0):
			all_set = false
	_check("strand_freq 滑杆写进 5 只块的材质", all_set)
	by["shell_count"].get_node("Slider").value = 1
	var int_ok := true
	for p in b.pieces:
		var v = p._fluff_mat.get_shader_parameter("shell_count")
		if typeof(v) != TYPE_INT or v != 1:
			int_ok = false
	_check("shell_count 以 int 写入 shader", int_ok)

	by["bevel"].get_node("Slider").value = 26.0
	var rebuild_ok := true
	for p in b.pieces:
		if not p._fluff_ready or not is_equal_approx(float(p._fluff_mat.get_shader_parameter("bevel")), 26.0):
			rebuild_ok = false
		if not is_equal_approx(float(p._fluff_mat.get_shader_parameter("strand_freq")), 2.0):
			rebuild_ok = false
	_check("改 bevel 重建轮廓且不丢其它调过的值", rebuild_ok)

	var ev := InputEventKey.new()
	ev.keycode = KEY_F2
	ev.pressed = true
	b._unhandled_input(ev)
	_check("F2 展开毛绒面板并收起物理面板", panel.visible and not b.get_node("UI/TuningPanel").visible)
	ev = ev.duplicate()
	ev.echo = true
	b._unhandled_input(ev)
	_check("按住 F2 的 repeat 不反复切换", panel.visible)
	b._unhandled_input(InputEventKey.new())
	ev = InputEventKey.new()
	ev.keycode = KEY_F1
	ev.pressed = true
	b._unhandled_input(ev)
	_check("F1 展开物理面板并收起毛绒面板", b.get_node("UI/TuningPanel").visible and not panel.visible)

	if fails.is_empty():
		print("FLUFF PANEL TEST: PASS", {"rows": rows.size()})
	else:
		for f in fails:
			print("  FAIL: ", f)
		print("FLUFF PANEL TEST: FAIL ", fails)
	quit(0 if fails.is_empty() else 1)
