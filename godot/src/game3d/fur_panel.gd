extends PanelContainer
## 3D 实时调参面板：两个页签。
## 「绒毛」滑杆写进每只猴子的 sofluffy Fur 节点；「软体」滑杆写进每只猴子的软体参数（硬度等）。
## 全部 UI 在 fur_panel.tscn 里摆好（tuning_row 实例 + 卷毛开关 + 毛色 + 页签），这里只做数值绑定。

## 软体重置默认值（与 monkey3d.gd 的 @export 默认值一致）
const SOFT_DEFAULTS := {
	"姿势刚度": 0.02,
	"骨长刚度": 0.9,
	"软体阻尼": 0.9,
	"重力": 24.5,
}

var _gallery: Node
var _rows: Array = []
var _soft_rows: Array = []
var _soft_tab := false
var _blocked := false


func _ready() -> void:
	_gallery = get_node("../..")  # MonkeyGallery/UI/FurPanel -> MonkeyGallery
	for n in $Body/Rows.find_children("Row*", "", true, false):
		if n.has_signal("value_changed"):
			_rows.append(n)
			n.value_changed.connect(_on_row_value_changed)
	for n in $Body/SoftRows.find_children("Row*", "", true, false):
		if n.has_signal("value_changed"):
			_soft_rows.append(n)
			n.value_changed.connect(_on_soft_row_value_changed)
	$Body/Extras/Curls.toggled.connect(_on_curls_toggled)
	$Body/Extras/ColorPicker.color_changed.connect(_on_color_changed)
	$Body/Header/Reset.pressed.connect(_on_reset_pressed)
	$Body/Header/TabFur.pressed.connect(_on_tab_fur_pressed)
	$Body/Header/TabSoft.pressed.connect(_on_tab_soft_pressed)
	_show_tab(false)
	refresh()


func _furs() -> Array:
	var out: Array = []
	if _gallery == null:
		return out
	for m in _gallery.monkeys:
		# 真猴子模型每只 3 个 Fur 节点（尾巴 / 身体 / 头），参数要一起写
		for fur in m.furs:
			out.append(fur)
	return out


## 从第一只猴子读回当前值（滑杆位置 + 卷毛开关 + 毛色）
func refresh() -> void:
	if _gallery == null or _gallery.monkeys.is_empty():
		return
	var m = _gallery.monkeys[0]
	var fur = m.fur
	if fur == null:
		return
	_blocked = true
	for row in _rows:
		row.set_number(float(fur.get(row.字段)))
	for row in _soft_rows:
		row.set_number(float(m.get(row.字段)))
	$Body/Extras/Curls.set_pressed_no_signal(bool(fur.curls_enabled))
	$Body/Extras/ColorPicker.color = m.tint
	_blocked = false


func _on_row_value_changed(field_name: String, value: float) -> void:
	if _blocked:
		return
	for fur in _furs():
		if field_name == "number_of_shells":
			fur.number_of_shells = int(round(value))
		else:
			fur.set(field_name, value)


## 软体页签的滑杆：写进所有猴子的同名 @export（姿势刚度 / 骨长刚度 / 软体阻尼 / 重力）
func _on_soft_row_value_changed(field_name: String, value: float) -> void:
	if _blocked:
		return
	for m in _gallery.monkeys:
		m.set(field_name, value)


func _on_tab_fur_pressed() -> void:
	_show_tab(false)


func _on_tab_soft_pressed() -> void:
	_show_tab(true)


func _show_tab(soft: bool) -> void:
	_soft_tab = soft
	$Body/Rows.visible = not soft
	$Body/Extras.visible = not soft
	$Body/SoftRows.visible = soft


func _on_curls_toggled(pressed: bool) -> void:
	if _blocked:
		return
	for fur in _furs():
		fur.curls_enabled = pressed


func _on_color_changed(c: Color) -> void:
	if _blocked:
		return
	for m in _gallery.monkeys:
		m.tint = c


func _on_reset_pressed() -> void:
	if _soft_tab:
		for m in _gallery.monkeys:
			for k in SOFT_DEFAULTS.keys():
				m.set(k, float(SOFT_DEFAULTS[k]))
	elif _gallery != null:
		_gallery.reset_fur()
	refresh()
