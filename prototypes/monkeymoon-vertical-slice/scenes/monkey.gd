# VERTICAL SLICE - NOT FOR PRODUCTION
# Validation Question: 一次“拖拽→吸附→承重→0.4s 窗口→断链归位→判胜”闭环能否在 3 分钟内跑通？
# Date: 2026-12-11
extends Area2D

@export var kind_id: String = "normal"
@export var sick: bool = false

@onready var body: Sprite2D = $Body
@onready var ratio_label: Label = $Ratio
@onready var name_label: Label = $Name
@onready var sick_mark: ColorRect = $SickMark

var _base_color := Color.WHITE
var _band := "safe"


func _ready() -> void:
	_base_color = MonkeyKindData.color_of(kind_id)
	refresh()


func _process(_delta: float) -> void:
	if _band == "warn":
		body.scale = Vector2(0.55, 0.55) * (1.0 + 0.04 * sin(Time.get_ticks_msec() / 90.0))
	else:
		body.scale = Vector2(0.55, 0.55)


func refresh() -> void:
	body.modulate = MonkeyKindData.color_of(kind_id)
	name_label.text = MonkeyKindData.display_name(kind_id).substr(0, 1)
	sick_mark.visible = sick


func set_ratio(ratio: float, band: String) -> void:
	_band = band
	ratio_label.text = "%.2f" % ratio
	ratio_label.add_theme_color_override("font_color", LoadSolver.band_color(band))
	var t := clampf((ratio - 0.7) / 0.8, 0.0, 1.0)
	body.modulate = _base_color.lerp(Color(0.85, 0.24, 0.2), t * 0.85)


func clear_ratio() -> void:
	_band = "safe"
	ratio_label.text = ""
	body.modulate = _base_color
	body.scale = Vector2(0.55, 0.55)
