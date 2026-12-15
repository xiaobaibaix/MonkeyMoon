# Monkey Shapes prototype (throwaway)
# 每个“猴块” = 一个刚体 + 若干锚点（手/脚/尾）
extends RigidBody2D

const TYPE_COLORS := [
	Color("#e8b04b"),  # hand
	Color("#7fd1ff"),  # foot
	Color("#ff8bd1"),  # tail
]

var shape_id := ""
var shape_name := ""
var color := Color.WHITE
var polygon := PackedVector2Array()
var anchors: Array = []  # [{off: Vector2, type: int, used: bool}]


func setup(def: Dictionary) -> void:
	shape_id = def["id"]
	shape_name = def["name"]
	color = def["color"]
	polygon = def["polygon"]
	anchors = []
	for a in def["anchors"]:
		anchors.append({"off": a["off"], "type": a["type"], "used": false})
	mass = 1.0
	collision_layer = 1
	collision_mask = 1
	gravity_scale = 1.0
	freeze = true
	freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
	linear_damp = 0.0
	angular_damp = 0.0
	var col := CollisionPolygon2D.new()
	col.polygon = polygon
	add_child(col)
	queue_redraw()


func free_anchors() -> Array:
	var out := []
	for a in anchors:
		if not a["used"]:
			out.append(a)
	return out


func anchor_world(a: Dictionary) -> Vector2:
	return position + a["off"].rotated(rotation)


func _draw() -> void:
	draw_colored_polygon(polygon, color)
	var outline := polygon.duplicate()
	outline.append(polygon[0])
	draw_polyline(outline, color.darkened(0.45), 3.0)
	for a in anchors:
		var c: Color = TYPE_COLORS[a["type"]]
		if a["used"]:
			c = Color("#6b7280")
		draw_circle(a["off"], 10.0, c)
		draw_arc(a["off"], 10.0, 0.0, TAU, 18, Color(0, 0, 0, 0.7), 2.0)
