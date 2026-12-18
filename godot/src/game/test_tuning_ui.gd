## 运行时调参面板回归：19 个控件全部挂到 Board/Piece，选目标只改选中的块，
## HSlider.value 的真实改动能即时写回参数（不是直接调用 handler）、格点字段取整，
## 改参数会唤醒睡着的块；F1/按钮能收起、展开面板。
extends SceneTree
const SCENE := preload("res://src/game/board.tscn")

const EXPECTED := [
	"重力倍数", "摩擦", "摆动线性阻尼", "摆动角阻尼", "静置线性阻尼", "静置角阻尼", "铰点软度",
	"吸附半径", "树枝吸附半径", "猴子吸附半径",
	"静置线速度", "静置角速度", "静置时长", "静置位移", "静置转角度",
	"网格细度", "抗拉刚度", "迭代次数", "屈服轴力",
]
const PIECE_FIELDS := ["重力倍数", "摩擦", "网格细度", "抗拉刚度", "迭代次数", "屈服轴力"]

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


func _slide(row, v: float) -> void:
	row.get_node("Slider").value = v


func _all_pieces_have(b, field: String, want: float) -> bool:
	for p in b.pieces:
		if not is_equal_approx(float(p.get(field)), want):
			return false
	return true


func _run() -> void:
	var b = SCENE.instantiate()
	root.add_child(b)
	await process_frame
	var panel = b.get_node("UI/TuningPanel")
	var button: Button = b.get_node("UI/TuneButton")
	var target: OptionButton = panel.find_child("Target", true, false)
	var rows: Array = panel._rows
	var by := _by_field(rows)

	_check("启动时面板展开", panel.visible)
	_check("启动时按钮写“收起调参 (F1)”", button.text == "收起调参 (F1)")
	_check("共 19 个参数行且唯一", rows.size() == 19 and by.size() == 19)
	for field in EXPECTED:
		_check("缺参数行: " + field, by.has(field))
	for field in by:
		_check("多余参数行: " + field, EXPECTED.has(field))
	for field in by:
		var slider: HSlider = by[field].get_node("Slider")
		_check(field + " 的滑杆范围有效", slider.min_value < slider.max_value and slider.step > 0.0)
		_check(field + " 当前值在滑杆范围内", slider.value >= slider.min_value - 0.0001 and slider.value <= slider.max_value + 0.0001)
		_check(field + " 有标题", by[field].get_node("Param").text != "")
		_check(field + " 有数值标签", by[field].get_node("Value").text != "")

	_check("目标下拉 = 全部 + 5 只", target.item_count == 6)
	_check("目标下拉第一个是“全部 5 只”", target.get_item_text(0) == "全部 5 只")
	_check("目标下拉列 I · 长条", target.get_item_text(1) == "I · 长条")
	_check("默认目标是全部", target.selected == 0 and panel._selected_pieces().size() == 5)
	_check("默认重力读数=第一只 I 的 6.26", is_equal_approx(by["重力倍数"].get_node("Slider").value, 6.26))

	# 选 L：读数应切到 L 自己的值；改它只影响 L。
	target.select(2)
	target.item_selected.emit(2)
	_check("切到 L 后重力读数=2.4", is_equal_approx(by["重力倍数"].get_node("Slider").value, 2.4))
	_slide(by["重力倍数"], 1.3)
	var pl = b.get_node("Pieces/PieceL")
	var pi = b.get_node("Pieces/PieceI")
	_check("L 的重力倍数写回 1.3", is_equal_approx(pl.重力倍数, 1.3))
	_check("L 的 gravity_scale 也同步 1.3", is_equal_approx(pl.gravity_scale, 1.3))
	_check("选 L 改重力不改 I", is_equal_approx(pi.重力倍数, 6.26))
	_check("重力数值标签随滑杆更新（期望 " + String.num(1.3, 2) + "，实际 " + by["重力倍数"].get_node("Value").text + "）", by["重力倍数"].get_node("Value").text == String.num(1.3, 2))

	# 切回全部：写一块 = 写五块。
	target.select(0)
	target.item_selected.emit(0)
	_slide(by["重力倍数"], 3.75)
	_check("全部目标改重力→五块重力倍数都是 3.75", _all_pieces_have(b, "重力倍数", 3.75))
	_check("全部目标改重力→五块 gravity_scale 都是 3.75", _all_pieces_have(b, "gravity_scale", 3.75))
	_slide(by["摩擦"], 0.42)
	var friction_ok := true
	for p in b.pieces:
		if p.physics_material_override == null or not is_equal_approx(p.physics_material_override.friction, 0.42):
			friction_ok = false
	_check("摩擦写回全部五块的 PhysicsMaterial", friction_ok)
	_slide(by["网格细度"], 3)
	_check("网格细度滑杆写回 int 3", typeof(pi.网格细度) == TYPE_INT and _all_pieces_have(b, "网格细度", 3.0))
	_slide(by["迭代次数"], 60)
	_check("迭代次数写回 int 60", typeof(pi.迭代次数) == TYPE_INT and _all_pieces_have(b, "迭代次数", 60.0))
	_slide(by["抗拉刚度"], 6500000)
	_check("抗拉刚度写回 6.5e6", _all_pieces_have(b, "抗拉刚度", 6500000.0))
	_check("抗拉刚度显示随滑杆更新（实际 " + by["抗拉刚度"].get_node("Value").text + "）", by["抗拉刚度"].get_node("Value").text == String.num(6.5, 2) + " 百万")
	_slide(by["屈服轴力"], 6.5)
	_check("屈服轴力写回 6.5", _all_pieces_have(b, "屈服轴力", 6.5))

	# 模型级参数：改 Board；并把睡着的块唤醒重新观察。
	for p in b.pieces:
		p.sleeping = true
	_slide(by["静置时长"], 0.35)
	_check("静置时长写回 Board 0.35s", is_equal_approx(b.静置时长, 0.35))
	var woke_ok := true
	for p in b.pieces:
		if p.sleeping or float(p.get_meta("quiet_time", -1.0)) != 0.0:
			woke_ok = false
	_check("改参数后睡着的块全部被唤醒且 quiet 清零", woke_ok)
	_slide(by["静置线速度"], 18.0)
	_check("静置线速度写回 Board 18", is_equal_approx(b.静置线速度, 18.0))
	_slide(by["吸附半径"], 120.0)
	_check("吸附半径写回 Board 120", is_equal_approx(b.吸附半径, 120.0))

	# 铰点软度：只改已有的块间铰点，树枝挂点保持 0。
	var hinge := PinJoint2D.new()
	var branch_hinge := PinJoint2D.new()
	b.add_child(hinge)
	b.add_child(branch_hinge)
	branch_hinge.softness = 0.0
	b.joints.append(branch_hinge)
	b.joints.append(hinge)
	b.connections_info.append({"a": null, "a_idx": -1, "b": null, "b_idx": -1, "b_kind": "slot"})
	b.connections_info.append({"a": null, "a_idx": -1, "b": null, "b_idx": -1, "b_kind": "piece"})
	_slide(by["铰点软度"], 2.5)
	_check("已有的块间铰点即时变软（2.5）", is_equal_approx(hinge.softness, 2.5))
	_check("树枝挂点不被调软（保持 0）", is_equal_approx(branch_hinge.softness, 0.0))

	# 按钮和 F1 都能收起/展开，并把按钮文字换对。
	button.pressed.emit()
	_check("按钮可收面板", not panel.visible and button.text == "调参 (F1)")
	button.pressed.emit()
	_check("按钮可展开面板", panel.visible and button.text == "收起调参 (F1)")
	var ev := InputEventKey.new()
	ev.keycode = KEY_F1
	ev.pressed = true
	ev.echo = false
	b._unhandled_input(ev)
	_check("F1 可收起面板", not panel.visible and button.text == "调参 (F1)")
	ev = ev.duplicate()
	ev.echo = true
	b._unhandled_input(ev)
	_check("按住 F1 的 repeat 不反复切换", not panel.visible)
	ev = InputEventKey.new()
	ev.keycode = KEY_F1
	ev.pressed = true
	b._unhandled_input(ev)
	_check("F1 再按可展开", panel.visible and button.text == "收起调参 (F1)")

	if fails.is_empty():
		print("TUNING UI TEST: PASS", {"rows": rows.size(), "targets": target.item_count})
	else:
		for f in fails:
			print("  FAIL: ", f)
		print("TUNING UI TEST: FAIL ", fails)
	quit(0 if fails.is_empty() else 1)
