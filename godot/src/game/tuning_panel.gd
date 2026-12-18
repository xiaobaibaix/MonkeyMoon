extends PanelContainer
## 运行时物理调参面板：滑杆即时写回 Board/Piece。
## 全部 UI 都在 tuning_row.tscn / tuning_panel.tscn 里摆好，这里只做数值绑定。

## 只作用到当前“对象”的块专属字段；其余字段在 Board 上。
const PIECE_FIELDS := ["重力倍数", "摩擦", "网格细度", "抗拉刚度", "迭代次数", "屈服轴力"]
const INT_FIELDS := ["网格细度", "迭代次数"]

var _board: Node
var _rows: Array = []
var _targets: Array = []


func _ready() -> void:
	_board = get_node("../..")  # Board/UI/TuningPanel -> Board
	for n in _board.get_node("Pieces").get_children():
		if n is RigidBody2D:
			_targets.append(n)
	for n in find_children("Row*", "HBoxContainer", true, false):
		_rows.append(n)
		n.value_changed.connect(_on_row_value_changed)
	var target: OptionButton = %Target
	target.clear()
	target.add_item("全部 %d 只" % _targets.size())
	for p in _targets:
		target.add_item("%s · %s" % [p.shape_id, p.shape_name])
	target.item_selected.connect(_on_target_selected)
	_refresh_values()


func _on_target_selected(_idx: int) -> void:
	_refresh_values()


func _refresh_values() -> void:
	for row in _rows:
		row.set_number(_read_value(row.字段))


func _selected_pieces() -> Array:
	var idx: int = (%Target as OptionButton).selected
	if idx <= 0:
		return _targets
	return [_targets[idx - 1]]


func _read_value(field_name: String) -> float:
	if field_name in PIECE_FIELDS:
		return float(_selected_pieces()[0].get(field_name))
	return float(_board.get(field_name))


func _on_row_value_changed(field_name: String, value: float) -> void:
	if field_name in PIECE_FIELDS:
		for p in _selected_pieces():
			if field_name in INT_FIELDS:
				p.set(field_name, int(round(value)))
			else:
				p.set(field_name, value)
	else:
		_board.set(field_name, value)
	# 睡着的块不会读到新参数，也不会因阈值变宽自己醒来；改完就唤醒整条链重新观察。
	_board.wake_all()
