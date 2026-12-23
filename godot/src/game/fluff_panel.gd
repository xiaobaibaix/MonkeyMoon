extends PanelContainer
## 毛绒外观实时调参：滑杆直接写进每只块的毛绒 shader 材质（uniform）。
## 全部 UI 都在 fluff_panel.tscn 里摆好（tuning_row 实例），这里只做数值绑定。

var _board: Node
var _rows: Array = []


func _ready() -> void:
	_board = get_node("../..")  # Board/UI/FluffPanel -> Board
	for n in find_children("Row*", "HBoxContainer", true, false):
		_rows.append(n)
		n.value_changed.connect(_on_row_value_changed)
	_refresh_values()


## 子节点先于 Board 就绪（Board.pieces 那时还是空的），所以直接看 Pieces 节点。
func _pieces() -> Array:
	var out: Array = []
	for n in _board.get_node("Pieces").get_children():
		if n is RigidBody2D:
			out.append(n)
	return out


func _refresh_values() -> void:
	var pieces := _pieces()
	if pieces.is_empty():
		return
	for row in _rows:
		row.set_number(pieces[0].fluff_value(row.字段))


func _on_row_value_changed(field_name: String, value: float) -> void:
	for p in _pieces():
		p.set_fluff_param(field_name, value)
