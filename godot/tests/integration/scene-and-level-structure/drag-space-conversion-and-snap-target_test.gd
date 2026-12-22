extends GdUnitTestSuite
## Story 009 — drag-space conversion and snap target.
## GDD: design/gdd/scene-and-level-structure.md (TR-scene-level-006)
## ADR-0007: DragBody.position is px inside DragLayer (after
## CanvasLayer.get_final_transform(), before the viewport canvas/camera
## transform). port.anchor_pos and snap_world_target are world px. The two
## spaces are only compared after composing through the canvas formulas
## below, and a frame uses exactly one of them for its comparison.
##
## Headless note: the window is a dummy, so the root window size and the design
## content scale (1080x1920) are set explicitly, like the viewport-ratio suite.
## Camera2D still drives the root viewport's canvas transform in headless.

const LEVEL_SCENE_PATH := "res://scenes/level.tscn"
const LEVEL_VIEW_SCRIPT := "res://scripts/presentation/level_view.gd"
const DESIGN_VIEW := Vector2i(1080, 1920)
const WATER_Y := -8.8
const EPSILON := 0.000001
const PIXEL_EPSILON := Vector2(0.001, 0.001)
const ROUND_TRIP_TOLERANCE_PX := 0.5
const NORMAL_LENGTH := 2.0

## One hand branch whose grip point is grid (0.5, 1.0): pos (-1.5, 1.0) plus
## length 2.0 at angle 0. LevelGeometry.ports_at projects its anchor_pos to
## world px (50, -100) — a real port record, not a hand-written dictionary.
const BRANCH_LEVEL := {
	"water_y": WATER_Y,
	"branches": [
		{"id": "b1", "anchor": "hand", "pos": Vector2(-1.5, 1.0), "angle": 0.0, "length": 2.0},
	],
	"pool": [],
}

var _original_content_scale_size := Vector2i.ZERO
var _original_window_size := Vector2i.ZERO


func before_test() -> void:
	_original_content_scale_size = _root().content_scale_size
	_original_window_size = _root().size
	_root().content_scale_size = DESIGN_VIEW


func after_test() -> void:
	_root().content_scale_size = _original_content_scale_size
	_root().size = _original_window_size


# ---------------------------------------------------------------------------
# AC1 — layer_target / world_visual round trip with a non-zero Camera2D offset
# ---------------------------------------------------------------------------

func test_ac1_layer_target_round_trips_through_world_visual_with_nonzero_camera_offset() -> void:
	var view := await _bound_view()
	# bind_level applies the fixed pose for water_y=-8.8 and 19.2 view cells:
	# cam_y=-2.8 -> Camera2D.position=(0, 280). This is a non-zero offset.
	var cam := view.get_node("Camera2D") as Camera2D
	assert_vector(cam.position).is_equal_approx(Vector2(0.0, 280.0), PIXEL_EPSILON)
	assert_float(view.camera_pose()["cam_y"]).is_equal_approx(-2.8, EPSILON)
	var canvas := view.get_viewport().get_canvas_transform()
	assert_bool(canvas.is_equal_approx(Transform2D.IDENTITY)).is_false()
	var layer := view.get_node("DragLayer") as CanvasLayer
	var drag_body := view.get_node("DragLayer/DragBody") as Node2D
	assert_object(layer).is_not_null()
	assert_object(drag_body).is_not_null()
	var port := _normal_port()
	var normal := _normal_kind()
	var world_target := view.snap_world_target(port, normal)
	# DragBody.position = DragLayer.get_final_transform().affine_inverse() *
	#                     get_viewport().get_canvas_transform() * world_target_px
	var expected_layer_target: Vector2 = layer.get_final_transform().affine_inverse() * canvas * world_target
	drag_body.position = view.layer_target(world_target)
	assert_vector(drag_body.position).is_equal_approx(expected_layer_target, PIXEL_EPSILON)
	# world_visual = canvas.affine_inverse() * DragLayer.get_final_transform() *
	#                DragBody.position
	var expected_world_visual: Vector2 = canvas.affine_inverse() * layer.get_final_transform() * drag_body.position
	var visual := view.world_visual(drag_body.position)
	assert_vector(visual).is_equal_approx(expected_world_visual, PIXEL_EPSILON)
	assert_float(visual.distance_to(world_target)).is_less_equal(ROUND_TRIP_TOLERANCE_PX)
	assert_vector(visual).is_equal_approx(world_target, Vector2(0.5, 0.5))
	# The DragBody.position really lives in another space: used raw, it would
	# miss the world target by hundreds of px, so the helper is what closes it.
	assert_float(drag_body.position.distance_to(world_target)).is_greater(100.0)
	assert_vector(drag_body.position).is_not_equal(world_target)


func test_ac1_round_trip_also_holds_for_another_camera_offset_and_a_layer_transform() -> void:
	var view := await _bound_view()
	var cam := view.get_node("Camera2D") as Camera2D
	var layer := view.get_node("DragLayer") as CanvasLayer
	var drag_body := view.get_node("DragLayer/DragBody") as Node2D
	var port := _normal_port()
	var normal := _normal_kind()
	var world_target := view.snap_world_target(port, normal)
	# Another non-zero camera offset (not the bind_level pose).
	cam.position = Vector2(137.0, -415.0)
	await _settle(2)
	var canvas := view.get_viewport().get_canvas_transform()
	# A non-identity DragLayer transform proves the composition includes
	# get_final_transform() on both directions, not only the camera transform.
	layer.transform = Transform2D(0.0, Vector2(41.0, -23.0))
	await _settle(2)
	assert_bool(canvas.is_equal_approx(Transform2D.IDENTITY)).is_false()
	assert_bool(layer.get_final_transform().is_equal_approx(Transform2D.IDENTITY)).is_false()
	drag_body.position = view.layer_target(world_target)
	await _settle(1)
	var visual := view.world_visual(drag_body.position)
	assert_float(visual.distance_to(world_target)).is_less_equal(ROUND_TRIP_TOLERANCE_PX)
	# The raw layer px value is not in world px here either.
	assert_float(drag_body.position.distance_to(world_target)).is_greater(100.0)


# ---------------------------------------------------------------------------
# AC2 — snap target = anchor_pos + (0, kind.length * 50) = anchor + (0, 100)
# ---------------------------------------------------------------------------

func test_ac2_snap_world_target_is_anchor_plus_half_length_below_in_world_px() -> void:
	var view := await _bound_view()
	var normal := MonkeyCatalog.get_kind("normal")
	assert_object(normal).is_not_null()
	if normal == null:
		return
	assert_float(normal.length).is_equal_approx(NORMAL_LENGTH, EPSILON)
	var port := _normal_port()
	# The LevelGeometry projection record is in world px: anchor_grid
	# (0.5, 1.0) -> anchor_pos (50, -100).
	assert_vector(port.anchor_pos).is_equal_approx(Vector2(50.0, -100.0), PIXEL_EPSILON)
	var anchor_before: Vector2 = port.anchor_pos
	var target := view.snap_world_target(port, normal)
	# F7: world_target_px = port.anchor_pos + Vector2(0, kind.length * 50).
	assert_vector(target).is_equal_approx(port.anchor_pos + Vector2(0.0, 100.0), PIXEL_EPSILON)
	assert_vector(target).is_equal_approx(port.anchor_pos + Vector2(0.0, normal.length * 50.0), PIXEL_EPSILON)
	# world_target_px - port.anchor_pos == (0, 100).
	assert_vector(target - port.anchor_pos).is_equal_approx(Vector2(0.0, 100.0), PIXEL_EPSILON)
	assert_float(target.x).is_equal_approx(port.anchor_pos.x, EPSILON)
	assert_float(target.y - port.anchor_pos.y).is_equal_approx(100.0, EPSILON)
	# Equivalent to to_world_px(snap_pose) where
	# snap_pose = anchor_grid - (0, child_kind.length / 2).
	var snap_pose: Vector2 = port.anchor_grid - Vector2(0.0, normal.length / 2.0)
	assert_vector(LevelGeometry.to_world_px(snap_pose)).is_equal_approx(target, PIXEL_EPSILON)
	# The snap base is the child's visual centre, not the contact point P.
	assert_bool(target.is_equal_approx(port.anchor_pos)).is_false()
	assert_float(target.y).is_greater(port.anchor_pos.y)
	# Pure read: the port record and the kind are never modified.
	assert_vector(port.anchor_pos).is_equal_approx(anchor_before, PIXEL_EPSILON)
	assert_float(normal.length).is_equal_approx(NORMAL_LENGTH, EPSILON)


# ---------------------------------------------------------------------------
# AC3 — one space per frame; no direct DragBody.position vs anchor comparison
# ---------------------------------------------------------------------------

func test_ac3_one_frame_comparison_uses_only_the_converted_world_space() -> void:
	var view := await _bound_view()
	var port := _normal_port()
	var normal := _normal_kind()
	var world_target := view.snap_world_target(port, normal)
	var drag_body := view.get_node("DragLayer/DragBody") as Node2D
	# Set DragBody.position from the world target, then convert and compare in
	# the same frame (no await between the assignment and the assertions).
	drag_body.position = view.layer_target(world_target)
	var visual := view.world_visual(drag_body.position)
	assert_float(visual.distance_to(world_target)).is_less_equal(ROUND_TRIP_TOLERANCE_PX)
	# Both sides of the comparison are world px: the converted visual position
	# against the port's world-px anchor + half-length offset.
	assert_float(visual.distance_to(port.anchor_pos + Vector2(0.0, normal.length * 50.0))).is_less_equal(ROUND_TRIP_TOLERANCE_PX)
	# The raw DragBody.position (DragLayer px) and port.anchor_pos (world px)
	# are different spaces — comparing them directly would be meaningless.
	assert_float(drag_body.position.distance_to(port.anchor_pos)).is_greater(ROUND_TRIP_TOLERANCE_PX)


func test_ac3_helpers_use_the_canvas_formula_and_never_another_space() -> void:
	var source := FileAccess.get_file_as_string(LEVEL_VIEW_SCRIPT)
	assert_bool(source.is_empty()).is_false()
	var world_body := _function_body(source, "func world_visual(")
	var layer_body := _function_body(source, "func layer_target(")
	var snap_body := _function_body(source, "func snap_world_target(")
	# world_visual = get_viewport().get_canvas_transform().affine_inverse() *
	#                DragLayer.get_final_transform() * drag_body_pos
	assert_bool(world_body.contains("get_canvas_transform().affine_inverse()")).is_true()
	assert_bool(world_body.contains("get_final_transform()")).is_true()
	# layer_target = DragLayer.get_final_transform().affine_inverse() *
	#                get_viewport().get_canvas_transform() * world_target_px
	assert_bool(layer_body.contains("get_final_transform().affine_inverse()")).is_true()
	assert_bool(layer_body.contains("get_canvas_transform()")).is_true()
	# The two conversion helpers never touch port anchors, event positions,
	# DragBody.position directly, or screen/global node transforms.
	for forbidden: String in [
		"get_screen_transform", "global_position", "get_global_transform",
		"event.position", "anchor_pos", "drag_body.position", "get_global_mouse_position",
	]:
		assert_bool(world_body.contains(forbidden)).override_failure_message(
			"world_visual must not reference '%s'" % forbidden).is_false()
		assert_bool(layer_body.contains(forbidden)).override_failure_message(
			"layer_target must not reference '%s'" % forbidden).is_false()
	# snap_world_target is pure world-px arithmetic: anchor_pos + length * 50.
	assert_bool(snap_body.contains("anchor_pos")).is_true()
	assert_bool(snap_body.contains("child_kind.length * 50.0")).is_true()
	for forbidden: String in [
		"get_screen_transform", "global_position", "get_global_transform",
		"event.position", "get_viewport", "get_canvas_transform", "drag_body",
	]:
		assert_bool(snap_body.contains(forbidden)).override_failure_message(
			"snap_world_target must not reference '%s'" % forbidden).is_false()


func test_helpers_are_safe_before_bind_and_outside_the_scene_tree() -> void:
	# Outside the scene tree there is no viewport: the conversions fall back to
	# the identity and the snap helper still works (a null kind returns the
	# anchor), never crashing.
	var packed := load(LEVEL_SCENE_PATH) as PackedScene
	assert_object(packed).is_not_null()
	var detached := packed.instantiate() as LevelView
	assert_object(detached).is_not_null()
	if detached != null:
		var sample := Vector2(123.5, -67.25)
		assert_vector(detached.world_visual(sample)).is_equal_approx(sample, PIXEL_EPSILON)
		assert_vector(detached.layer_target(sample)).is_equal_approx(sample, PIXEL_EPSILON)
		var port := _normal_port()
		assert_vector(detached.snap_world_target(port, null)).is_equal_approx(port.anchor_pos, PIXEL_EPSILON)
		detached.free()

	# In the tree but never bound: the pure canvas math needs no level state,
	# so it still round-trips without crashing.
	var view := _instantiate_level()
	await _settle()
	var sample := Vector2(123.5, -67.25)
	var canvas := view.get_viewport().get_canvas_transform()
	assert_vector(view.world_visual(sample)).is_equal_approx(canvas.affine_inverse() * sample, PIXEL_EPSILON)
	assert_vector(view.world_visual(view.layer_target(sample))).is_equal_approx(sample, PIXEL_EPSILON)
	var normal := _normal_kind()
	assert_vector(view.snap_world_target(_normal_port(), normal)).is_equal_approx(Vector2(50.0, 0.0), PIXEL_EPSILON)


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

func _root() -> Window:
	return get_tree().root


func _set_window(window: Vector2i) -> void:
	_root().content_scale_size = DESIGN_VIEW
	_root().size = window
	await _settle(3)


func _bound_view() -> LevelView:
	await _set_window(DESIGN_VIEW)
	var view := _instantiate_level()
	await _settle()
	view.bind_level(BRANCH_LEVEL)
	await _settle(2)
	return view


func _instantiate_level() -> LevelView:
	var packed := load(LEVEL_SCENE_PATH) as PackedScene
	assert_object(packed).is_not_null()
	var view := packed.instantiate() as LevelView
	assert_object(view).is_not_null()
	auto_free(view)
	add_child(view)
	return view


func _settle(frames: int = 2) -> void:
	for i in frames:
		await get_tree().process_frame


func _normal_kind() -> MonkeyKind:
	var kind := MonkeyCatalog.get_kind("normal")
	assert_object(kind).is_not_null()
	return kind


func _normal_port() -> Dictionary:
	var ports := LevelGeometry.ports_at(BRANCH_LEVEL, {})
	assert_int(ports.size()).is_equal(1)
	if ports.is_empty():
		return {}
	return ports[0]


## Extracts one function body (without its own doc comment and without the
## next member's doc comment) from a GDScript source string.
func _function_body(source: String, signature: String) -> String:
	var start := source.find(signature)
	assert_int(start).is_greater(-1)
	var rest := source.substr(start)
	var end := rest.length()
	for marker: String in ["\nfunc ", "\n## "]:
		var idx := rest.find(marker, 1)
		if idx > 0 and idx < end:
			end = idx
	var body := rest.substr(0, end)
	assert_bool(body.is_empty()).is_false()
	return body
