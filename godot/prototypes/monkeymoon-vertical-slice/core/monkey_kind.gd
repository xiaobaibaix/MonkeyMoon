# VERTICAL SLICE - NOT FOR PRODUCTION
# Validation Question: 一次“拖拽→吸附→承重→0.4s 窗口→断链归位→判胜”闭环能否在 3 分钟内跑通？
# Date: 2026-12-11
class_name MonkeyKindData
extends RefCounted

# 数值来源：design/gdd/02-游戏机制总览.md §2.1（6 类猴的 w/C/L/首个可用关卡）
const KINDS := {
	"normal": {
		"name": "普通猴", "weight": 1.0, "capacity": 3.0, "reach": 2.0,
		"color": Color(0.62, 0.48, 0.32),
	},
	"longtail": {
		"name": "长尾猴", "weight": 0.8, "capacity": 2.0, "reach": 3.5,
		"color": Color(0.42, 0.60, 0.42),
	},
	"fat": {
		"name": "胖猴", "weight": 2.0, "capacity": 4.0, "reach": 2.2,
		"color": Color(0.78, 0.42, 0.30),
	},
	"baby": {
		"name": "猴崽", "weight": 0.4, "capacity": 1.0, "reach": 1.2,
		"color": Color(0.90, 0.74, 0.40),
	},
	"twintail": {
		"name": "双尾猴", "weight": 1.2, "capacity": 3.5, "reach": 2.4,
		"color": Color(0.52, 0.48, 0.72),
	},
	"spring": {
		"name": "弹跳猴", "weight": 1.0, "capacity": 2.5, "reach": 2.0,
		"color": Color(0.40, 0.62, 0.70),
	},
}

# 锚点偏移（相对身体中心，像素；+y 向下）。双尾猴有两根尾巴。
const TAIL_ANCHORS := {
	"normal": [Vector2(0, 30)],
	"longtail": [Vector2(0, 46)],
	"fat": [Vector2(0, 36)],
	"baby": [Vector2(0, 22)],
	"twintail": [Vector2(-18, 40), Vector2(18, 40)],
	"spring": [Vector2(0, 30)],
}

# 手锚点（握枝点，相对身体中心）；双尾猴只有一只手
const HAND_ANCHORS := {
	"normal": Vector2(0, -30),
	"longtail": Vector2(0, -30),
	"fat": Vector2(0, -34),
	"baby": Vector2(0, -22),
	"twintail": Vector2(0, -30),
	"spring": Vector2(0, -30),
}

const SICK_CAPACITY_MULT := 0.67
const SICK_WEIGHT_MULT := 0.60


static func has_kind(kind_id: String) -> bool:
	return KINDS.has(kind_id)


static func weight_of(kind_id: String, sick: bool = false) -> float:
	var k: Dictionary = KINDS.get(kind_id, KINDS["normal"])
	var w: float = k["weight"]
	return w * SICK_WEIGHT_MULT if sick else w


static func capacity_of(kind_id: String, sick: bool = false) -> float:
	var k: Dictionary = KINDS.get(kind_id, KINDS["normal"])
	var c: float = k["capacity"]
	return c * SICK_CAPACITY_MULT if sick else c


static func hand_anchor(kind_id: String) -> Vector2:
	return HAND_ANCHORS.get(kind_id, Vector2(0, -30))


static func tail_anchors(kind_id: String) -> Array:
	return TAIL_ANCHORS.get(kind_id, TAIL_ANCHORS["normal"])


static func reach_of(kind_id: String) -> float:
	var k: Dictionary = KINDS.get(kind_id, KINDS["normal"])
	return k["reach"]


static func color_of(kind_id: String) -> Color:
	var k: Dictionary = KINDS.get(kind_id, KINDS["normal"])
	return k["color"]


static func display_name(kind_id: String) -> String:
	var k: Dictionary = KINDS.get(kind_id, KINDS["normal"])
	return k["name"]
