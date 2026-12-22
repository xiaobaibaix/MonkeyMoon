class_name MoonView
extends Node2D
## Presentation-only moon: places the moon disc on the data-driven judgement
## circle and, for a reflection-type moon, shows a shader-displaced reflection
## at the same screen position (TR-scene-level-020, ADR-0007).
##
## [method bind_moon] copies [code]moon_type[/code] / [code]moon_pos[/code] /
## [code]moon_radius[/code] read-only. It never writes the level dictionary and
## never changes the judgement circle: the Moon node's origin is the circle
## centre and the disc visual is scaled to [code]moon_radius[/code]. The
## reflection ripple (and its 0.05-cell sink below the water line) is produced
## by res://shaders/canvas_moon_reflection.gdshader in the vertex stage, so
## the reflection node itself stays exactly on the judgement circle.

## GDD SL6: reflection-type moon sits 0.05 cells under the water line.
const REFLECTION_SINK_CELLS := 0.05
## GDD SL6: 1 cell = 100 px.
const PIXELS_PER_CELL := 100.0
## moon_type value that switches the moon to its reflection presentation.
const MOON_TYPE_REFLECTION := "reflection"

@onready var body: Sprite2D = $Body
@onready var reflection: Sprite2D = $Reflection

var _bound := false
var _moon_type := ""
var _moon_pos := Vector2.ZERO
var _moon_radius := 0.0


## Binds the read-only moon data. The Moon node moves to the judgement circle
## centre (data grid -> world px via [method LevelGeometry.to_world_px]); the
## disc and reflection visuals are scaled to [code]moon_radius[/code]. For
## [code]moon_type == "reflection"[/code] the solid body is hidden and the
## shader-driven reflection is shown at the same position; for "real"/"water"
## the body is shown and the reflection is hidden.
func bind_moon(moon_type: String, moon_pos: Vector2, moon_radius: float) -> void:
	_moon_type = moon_type
	_moon_pos = moon_pos
	_moon_radius = moon_radius
	_bound = true
	position = LevelGeometry.to_world_px(moon_pos)
	var radius_px := moon_radius * PIXELS_PER_CELL
	var body_sprite := _body_sprite()
	var reflection_sprite := _reflection_sprite()
	_fit_disc(body_sprite, radius_px)
	_fit_disc(reflection_sprite, radius_px)
	var is_reflection := moon_type == MOON_TYPE_REFLECTION
	if body_sprite != null:
		body_sprite.visible = not is_reflection
	if reflection_sprite != null:
		reflection_sprite.visible = is_reflection
		if is_reflection:
			_apply_reflection_shader(reflection_sprite)


## World-space centre of the judgement circle: exactly the Moon node origin,
## which equals [code]to_world_px(moon_pos)[/code].
func judgement_circle_center_world() -> Vector2:
	return LevelGeometry.to_world_px(_moon_pos)


## Radius of the judgement circle in world/screen pixels (zoom is 1:1).
func judgement_circle_radius_px() -> float:
	return _moon_radius * PIXELS_PER_CELL


## The bound moon_type string ("real", "water" or "reflection").
func moon_type() -> String:
	return _moon_type


## The bound moon_pos in data-grid cells (+y up).
func moon_pos_grid() -> Vector2:
	return _moon_pos


## The bound moon_radius in data-grid cells.
func moon_radius_cells() -> float:
	return _moon_radius


## True once [method bind_moon] has been called at least once.
func is_bound() -> bool:
	return _bound


func _fit_disc(sprite: Sprite2D, radius_px: float) -> void:
	if sprite == null:
		return
	var texture := sprite.texture
	if texture == null or texture.get_width() <= 0:
		return
	# The placeholder moon disc fills its square texture (radius = half width).
	var factor := radius_px / (texture.get_width() * 0.5)
	sprite.scale = Vector2(factor, factor)


## Writes only the visual shader uniform that documents the 0.05-cell sink.
## The ripple itself is evaluated by the shader from TIME; no per-frame
## GDScript runs here.
func _apply_reflection_shader(sprite: Sprite2D) -> void:
	var material := sprite.material as ShaderMaterial
	if material == null:
		return
	material.set_shader_parameter(&"sink_px", REFLECTION_SINK_CELLS * PIXELS_PER_CELL)


func _body_sprite() -> Sprite2D:
	if body != null:
		return body
	return get_node_or_null("Body") as Sprite2D


func _reflection_sprite() -> Sprite2D:
	if reflection != null:
		return reflection
	return get_node_or_null("Reflection") as Sprite2D
