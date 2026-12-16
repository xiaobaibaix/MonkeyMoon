# 树枝上的挂点：纯静态刚体，供 PinJoint2D 作为 node_b
extends StaticBody2D

@export var used := false: set = set_used


func set_used(value: bool) -> void:
	used = value
	queue_redraw()


func _draw() -> void:
	var c := Color("#6b7280") if used else Color("#d9c27a")
	draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 64, c, 6.0)
	draw_circle(Vector2.ZERO, 6.0, c)
