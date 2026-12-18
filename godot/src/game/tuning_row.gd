extends HBoxContainer
## 调参面板的一行：参数名 + 滑杆 + 当前数值。
## 场景根是静态节点，数值只经脚本写回 Board/Piece；不在这里生成任何 UI。

signal value_changed(field_name: String, value: float)

@export var 字段: String = ""
@export var 标题: String = ""
@export var 最小值: float = 0.0
@export var 最大值: float = 1.0
@export var 步长: float = 0.01
@export var 小数位: int = 2
@export var 后缀: String = ""
## 只影响标签显示，不影响写回值（抗拉刚度用：4e6 显示成 4.00 百万）。
@export var 显示倍数: float = 1.0

var _blocked := false
@onready var _slider: HSlider = $Slider


func _ready() -> void:
	$Param.text = 标题
	_slider.min_value = 最小值
	_slider.max_value = 最大值
	_slider.step = 步长
	_slider.value_changed.connect(_on_slider_value_changed)
	_update_value_label()


func set_number(v: float) -> void:
	_blocked = true
	_slider.value = clampf(v, 最小值, 最大值)
	_blocked = false
	_update_value_label()


func _on_slider_value_changed(v: float) -> void:
	_update_value_label()
	if _blocked:
		return
	value_changed.emit(字段, v)


func _update_value_label() -> void:
	var shown: float = _slider.value * 显示倍数
	$Value.text = String.num(shown, 小数位) + 后缀
