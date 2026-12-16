# VERTICAL SLICE - NOT FOR PRODUCTION
# 用生成的场景图做背景，只把“挂点 + 猴子”叠上去，验证图片能否直接当关卡背景用
extends Node2D

# 三个绳环在 1088x1920 原图上的大致位置（按画面比例，后续可标定）
const GRIPS := [Vector2(410.0, 1128.0), Vector2(600.0, 1140.0), Vector2(780.0, 1160.0)]

var _monkey_tex: Texture2D
var _monkeys: Array = []
var _t := 0.0

func _ready() -> void:
	scale = Vector2.ONE * (get_viewport_rect().size.x / 1088.0)
	var bg := TextureRect.new()
	bg.texture = load("res://prototypes/monkeymoon-vertical-slice/assets/scene_night.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.size = Vector2(1088.0, 1920.0)
	add_child(bg)
	_monkey_tex = load("res://prototypes/monkeymoon-vertical-slice/assets/monkey.svg")
	for i in range(GRIPS.size()):
		var s := Sprite2D.new()
		s.texture = _monkey_tex
		s.position = GRIPS[i] + Vector2(0, 34.0)
		s.scale = Vector2.ONE * (1.15 - 0.10 * float(i))
		s.z_index = 10
		add_child(s)
		_monkeys.append(s)

func _process(delta: float) -> void:
	_t += delta
	for i in range(_monkeys.size()):
		_monkeys[i].rotation = sin(_t * 1.5 + float(i) * 0.9) * 0.05
