extends Node
## Probe 05 — Canvas transform arithmetic for drag-picking in a real node structure.
## Structure: root Node → World(Node2D)→Camera2D, CanvasLayer("DragLayer", layer 20, offset 50,30) → DragBody(Node2D at 130,100).
## Formula under test: world = inv(viewport.get_canvas_transform()) * DragLayer.get_final_transform() * DragBody.position

var _world: Node2D
var _camera: Camera2D
var _layer: CanvasLayer
var _drag_body: Node2D
var _marker: Node2D

func _ready() -> void:
	get_tree().create_timer(20.0).timeout.connect(func() -> void: print("[05] WATCHDOG"); get_tree().quit(99))
	var win := get_window()
	print("[05] DisplayServer=", DisplayServer.get_name(), " window.size=", win.size, " window.content_scale_size=", win.content_scale_size, " content_scale_mode=", win.content_scale_mode, " content_scale_factor=", win.content_scale_factor)
	print("[05] viewport.get_visible_rect()=", get_viewport().get_visible_rect(), " get_visible_rect().size=", get_viewport().get_visible_rect().size)
	print("[05] project settings: viewport=", ProjectSettings.get_setting("display/window/size/viewport_width"), "x", ProjectSettings.get_setting("display/window/size/viewport_height"), " override=", ProjectSettings.get_setting("display/window/size/window_width_override"), "x", ProjectSettings.get_setting("display/window/size/window_height_override"), " stretch/mode=", ProjectSettings.get_setting("display/window/stretch/mode"))

	_world = Node2D.new()
	_world.name = "World"
	add_child(_world)
	_camera = Camera2D.new()
	_camera.name = "Camera2D"
	_camera.position = Vector2(200, -100)
	_camera.zoom = Vector2(1, 1)
	_world.add_child(_camera)
	_camera.make_current()

	_layer = CanvasLayer.new()
	_layer.name = "DragLayer"
	_layer.layer = 20
	_layer.offset = Vector2(50, 30)
	add_child(_layer)
	_drag_body = Node2D.new()
	_drag_body.name = "DragBody"
	_drag_body.position = Vector2(130, 100)
	_layer.add_child(_drag_body)

	await get_tree().process_frame
	await get_tree().process_frame

	var vp := get_viewport()
	var ct: Transform2D = vp.get_canvas_transform()
	var layer_ft: Transform2D = _layer.get_final_transform()
	var visual: Vector2 = layer_ft * _drag_body.position
	var world_calc: Vector2 = ct.affine_inverse() * visual
	var screen_pos: Vector2 = _drag_body.get_screen_transform().origin
	var gtwc: Vector2 = _drag_body.get_global_transform_with_canvas().origin
	print("[05] camera current=", _camera.is_current(), " pos=", _camera.global_position, " zoom=", _camera.zoom, " screen_center=", _camera.get_screen_center_position())
	print("[05] canvas_transform=", ct)
	print("[05] canvas_transform.inverse()=", ct.affine_inverse())
	print("[05] CanvasLayer: offset=", _layer.offset, " transform=", _layer.transform, " layer=", _layer.layer, " follow_viewport_enabled=", _layer.follow_viewport_enabled)
	print("[05] layer.get_final_transform()=", layer_ft)
	print("[05] DragBody.position=", _drag_body.position)
	print("[05] layer_ft * DragBody.position (visual) = ", visual)
	print("[05] DragBody.get_global_transform_with_canvas().origin = ", gtwc)
	print("[05] DragBody.get_screen_transform().origin = ", screen_pos)
	print("[05] viewport.get_final_transform()=", vp.get_final_transform())
	print("[05] viewport.get_screen_transform()=", vp.get_screen_transform() if vp.has_method("get_screen_transform") else "<no method>")
	print("[05] world from formula = ", world_calc)
	var center: Vector2 = vp.get_visible_rect().size * 0.5
	var analytic: Vector2 = _camera.global_position + (visual - center) / _camera.zoom
	print("[05] center=", center, " analytic camera-inverse world=", analytic, " matches_formula=", analytic.is_equal_approx(world_calc))

	# Cross-check: put the marker at computed world position; its canvas visual should be the same.
	_marker = Node2D.new()
	_marker.name = "WorldMarker"
	_world.add_child(_marker)
	_marker.position = world_calc
	await get_tree().process_frame
	var marker_visual: Vector2 = _marker.get_global_transform_with_canvas().origin
	print("[05] WorldMarker at computed world: with_canvas.origin=", marker_visual, " equals_visual=", marker_visual.is_equal_approx(visual), " canvas_transform*pos=", ct * _marker.position)
	print("[05] DragBody.global_position (drag space)=", _drag_body.global_position, " DragBody.global_transform=", _drag_body.global_transform)
	print("[05] viewport size from window: ", win.size, " content_scale_size=", win.content_scale_size)
	# If content scaling is active, the screen-space origin should be half the canvas visual point.
	print("[05] screen_pos vs visual*0.5: ", screen_pos, " == ", visual * 0.5, " ? ", screen_pos.is_equal_approx(visual * 0.5))
	# Headless window.size is 64x64 (DisplayServerHeadless), so the content scale above is not the 540x960 override.
	# Try to set the window size programmatically to the intended override and observe the scale.
	print("[05] --- set win.size = (540, 960) at runtime (headless) ---")
	win.size = Vector2i(540, 960)
	await get_tree().process_frame
	await get_tree().process_frame
	print("[05] after set: window.size=", win.size, " viewport visible=", vp.get_visible_rect().size, " final_transform=", vp.get_final_transform())
	print("[05] after set: canvas_transform=", vp.get_canvas_transform(), " layer_final=", _layer.get_final_transform(), " world_from_formula=", vp.get_canvas_transform().affine_inverse() * _layer.get_final_transform() * _drag_body.position)
	print("[05] after set: DragBody.get_screen_transform().origin=", _drag_body.get_screen_transform().origin, " screen_scale=", vp.get_final_transform().get_scale())
	print("[05] after set: DragBody.get_global_transform_with_canvas().origin=", _drag_body.get_global_transform_with_canvas().origin)
	print("[05] after set: screen == visual*0.5 ? ", _drag_body.get_screen_transform().origin.is_equal_approx(visual * 0.5))

	print("[05] RESULT world_from_formula=", world_calc, " anchor!=0=", not world_calc.is_zero_approx())
	print("[05] DONE")
	get_tree().quit(0)