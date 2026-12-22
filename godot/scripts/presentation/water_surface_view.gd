class_name WaterSurfaceView
extends Node2D
## Presentation-only water surface (TR-scene-level-020, ADR-0007).
##
## The scene owns the sprite: [code]Water[/code] is a non-centred Sprite2D that
## starts at x = -5.4 cells and spans the fixed design width 10.8 cells
## (-5.4 ... +5.4), extending downward below the water line. [method bind_water]
## only moves this node to the level water line (world y = -water_y * 100) and
## never writes level data. No per-frame work: the water line is static within
## a level (GDD SL11).

## Design width in cells: the fixed visible width of 9:16 ... 9:20 viewports.
const WIDTH_CELLS := 10.8
## GDD SL3: 1 cell = 100 px.
const PIXELS_PER_CELL := 100.0

@onready var water: Sprite2D = $Water


## Moves the water surface to the level water line. [param water_y] is read
## only; the value itself is never stored or written back.
func bind_water(water_y: float) -> void:
	position = Vector2(0.0, -water_y * PIXELS_PER_CELL)


## World-space rect of the water sprite: full design width, top edge on the
## water line, extending downward (Godot +y) below it.
func water_world_rect() -> Rect2:
	var sprite := _water_sprite()
	if sprite == null:
		return Rect2()
	var local_rect := sprite.get_rect()
	if not is_inside_tree():
		return Rect2(position + sprite.position + local_rect.position, local_rect.size * sprite.scale)
	var xform := sprite.get_global_transform()
	var top_left := xform * local_rect.position
	var bottom_right := xform * local_rect.end
	return Rect2(top_left, bottom_right - top_left)


## Width of the water sprite in data-grid cells (must cover 10.8 cells).
func water_width_cells() -> float:
	return water_world_rect().size.x / PIXELS_PER_CELL


## Height of the water sprite in data-grid cells below the water line.
func water_depth_cells() -> float:
	return water_world_rect().size.y / PIXELS_PER_CELL


func _water_sprite() -> Sprite2D:
	if water != null:
		return water
	return get_node_or_null("Water") as Sprite2D
