extends GdUnitTestSuite
## Story 008 — Level scene composition, z order and Camera2D.
## GDD: design/gdd/scene-and-level-structure.md (TR-scene-level-003, -005, -007)
## ADR-0007: LevelView is composed in the scene; the camera pose comes from
## LevelGeometry (story 001) and follows the visible viewport height.

const LEVEL_SCENE_PATH := "res://scenes/level.tscn"
const LEVEL_VIEW_SCRIPT := "res://scripts/presentation/level_view.gd"

const EPSILON := 0.000001
const PIXEL_EPSILON := Vector2(0.001, 0.001)
const WATER_TOLERANCE := 0.01
const SCREEN_TOLERANCE_PX := 0.5
const GRID_TOLERANCE := SCREEN_TOLERANCE_PX / 100.0

## 9:16 baseline (1080x1920) and a tall 9:19.5 viewport (1080x2340).
const BASELINE_VIEW := Vector2i(1080, 1920)
const TALL_VIEW := Vector2i(1080, 2340)
const WATER_Y := -8.8

## AC1 z table (TR-scene-level-005). Every world layer keeps a fixed z_index.
const WORLD_Z := {
	"Background": -20,
	"Pond": -10,
	"Pond/WaterSurface": -10,
	"Moon": -9,
	"Tree": 0,
	"ChainLayer": 10,
	"MonkeyLayer": 20,
	"Pile": 30,
	"Shelf": 30,
	"FX": 40,
}

## AC1 fixed node tree: path -> expected engine class.
const FIXED_NODES := {
	"Camera2D": "Camera2D",
	"Background": "Node2D",
	"Background/Sky": "Node2D",
	"Background/FarHills": "Node2D",
	"Background/Reeds": "Node2D",
	"Tree": "Node2D",
	"Pond": "Node2D",
	"Pond/WaterSurface": "Node2D",
	"Moon": "Node2D",
	"ChainLayer": "Node2D",
	"MonkeyLayer": "Node2D",
	"Pile": "Node2D",
	"Shelf": "Node2D",
	"FX": "Node2D",
	"UILayer": "CanvasLayer",
	"UILayer/UI": "Control",
	"UILayer/UI/DeviceMask": "ColorRect",
	"DragLayer": "CanvasLayer",
	"DragLayer/DragBody": "Node2D",
}

var _original_view_size := Vector2i.ZERO


func before_test() -> void:
	_original_view_size = _root().content_scale_size


func after_test() -> void:
	_root().content_scale_size = _original_view_size


# ---------------------------------------------------------------------------
# AC1 — fixed node tree, z table, layers, UI root
# ---------------------------------------------------------------------------

func test_ac1_level_scene_is_instantiable_and_exposes_the_fixed_node_tree() -> void:
	var view := _instantiate_level()
	await _settle()
	assert_str(view.name).is_equal("Level")
	assert_bool(view is Node2D).is_true()
	assert_bool(view is LevelView).is_true()
	assert_str((view.get_script() as Script).resource_path).is_equal(LEVEL_VIEW_SCRIPT)
	for path in FIXED_NODES.keys():
		var node := view.get_node_or_null(path)
		assert_object(node).is_not_null()
		if node != null:
			assert_str(node.get_class()).is_equal(FIXED_NODES[path])
	# World layers and both CanvasLayers are direct children of Level.
	for path in ["Background", "Tree", "Pond", "Moon", "ChainLayer", "MonkeyLayer", "Pile", "Shelf", "FX", "Camera2D", "UILayer", "DragLayer"]:
		var node := view.get_node(path)
		assert_object(node.get_parent()).is_same(view)
	# Background carries three static placeholder layers (filled by story 011).
	assert_int(view.get_node("Background").get_child_count()).is_equal(3)
	# UI is the only Control root under UILayer; DeviceMask is hidden at start.
	var ui_layer := view.get_node("UILayer") as CanvasLayer
	assert_int(ui_layer.get_child_count()).is_equal(1)
	var ui := ui_layer.get_node("UI") as Control
	assert_object(ui.get_parent()).is_same(ui_layer)
	assert_bool(view.get_node("UILayer/UI/DeviceMask").visible).is_false()
	assert_int(ui.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	# DragBody is the single child of DragLayer (story 009 draws into it).
	var drag_layer := view.get_node("DragLayer") as CanvasLayer
	assert_int(drag_layer.get_child_count()).is_equal(1)
	assert_object(drag_layer.get_node("DragBody")).is_not_null()


func test_ac1_world_z_order_and_canvas_layers_are_fixed() -> void:
	var view := _instantiate_level()
	await _settle()
	for path in WORLD_Z.keys():
		var item := view.get_node(path) as CanvasItem
		assert_int(item.z_index).is_equal(WORLD_Z[path])
		assert_int(_effective_z(item)).is_equal(WORLD_Z[path])
	# Pond/WaterSurface is a child of Pond but must stay at effective z -10
	# (not -20 from relative stacking).
	var water := view.get_node("Pond/WaterSurface") as CanvasItem
	assert_bool(water.z_as_relative).is_false()
	assert_int(_effective_z(water)).is_equal(-10)
	# The three Background placeholders inherit the -20 band from Background.
	for child in view.get_node("Background").get_children():
		assert_int(_effective_z(child)).is_equal(-20)
	# CanvasLayers are not part of the world z order.
	var ui_layer := view.get_node("UILayer") as CanvasLayer
	var drag_layer := view.get_node("DragLayer") as CanvasLayer
	assert_int(ui_layer.layer).is_equal(1)
	assert_int(drag_layer.layer).is_equal(2)
	assert_int(drag_layer.layer).is_greater(ui_layer.layer)
	# Camera2D is a direct child of Level with the default 1:1 zoom (F2).
	var cam := view.get_node("Camera2D") as Camera2D
	assert_object(cam.get_parent()).is_same(view)
	assert_vector(cam.zoom).is_equal_approx(Vector2.ONE, PIXEL_EPSILON)


func test_ac1_z_order_and_node_tree_do_not_change_after_bind_or_resize() -> void:
	var view := _instantiate_level()
	await _settle()
	var z_before := _z_snapshot(view)
	var node_count_before := _count_nodes(view)
	view.bind_level({"water_y": WATER_Y})
	await _settle()
	assert_dict(_z_snapshot(view)).is_equal(z_before)
	assert_int(_count_nodes(view)).is_equal(node_count_before)
	_root().content_scale_size = TALL_VIEW
	await _settle()
	assert_dict(_z_snapshot(view)).is_equal(z_before)
	assert_int(_count_nodes(view)).is_equal(node_count_before)
	for i in 5:
		await get_tree().process_frame
	assert_dict(_z_snapshot(view)).is_equal(z_before)
	assert_int(_count_nodes(view)).is_equal(node_count_before)


# ---------------------------------------------------------------------------
# AC2 — Camera2D pose, zero motion, viewport resize recompute
# ---------------------------------------------------------------------------

func test_ac2_bind_level_applies_the_fixed_bottom_anchored_camera_pose() -> void:
	var view := _instantiate_level()
	await _settle()
	assert_float(view.view_height_cells()).is_equal_approx(LevelGeometry.VIEWPORT_GRID.y, EPSILON)
	view.bind_level({"water_y": WATER_Y})
	await _settle()
	var cam := view.get_node("Camera2D") as Camera2D
	# F2 baseline: cam_y = -8.8 + 19.2/2 - 3.6 = -2.8 -> position (0, 280), zoom (1, 1).
	var expected := LevelGeometry.camera_pose(WATER_Y, view.view_height_cells())
	assert_float(expected["cam_y"]).is_equal_approx(-2.8, EPSILON)
	assert_vector(expected["position"]).is_equal_approx(Vector2(0.0, 280.0), PIXEL_EPSILON)
	assert_bool(cam.is_current()).is_true()
	assert_vector(cam.position).is_equal_approx(Vector2(0.0, 280.0), PIXEL_EPSILON)
	assert_vector(cam.zoom).is_equal_approx(Vector2.ONE, PIXEL_EPSILON)
	var pose := view.camera_pose()
	assert_float(pose.get("cam_y", 0.0)).is_equal_approx(-2.8, EPSILON)
	assert_vector(pose.get("position", Vector2.ZERO)).is_equal_approx(cam.position, PIXEL_EPSILON)
	assert_vector(pose.get("zoom", Vector2.ZERO)).is_equal_approx(Vector2.ONE, PIXEL_EPSILON)
	assert_vector(pose["position"]).is_equal_approx(expected["position"], PIXEL_EPSILON)
	assert_vector(pose["zoom"]).is_equal_approx(expected["zoom"], PIXEL_EPSILON)
	# The pose dictionary is a copy: mutating it cannot move the camera.
	pose["position"] = Vector2(999.0, 999.0)
	pose["cam_y"] = 42.0
	assert_vector(cam.position).is_equal_approx(Vector2(0.0, 280.0), PIXEL_EPSILON)
	assert_float(view.camera_pose()["cam_y"]).is_equal_approx(-2.8, EPSILON)
	# F3: water line sits 3.6 cells above the bottom of the viewport.
	var water_from_bottom: float = view.view_height_cells() / 2.0 - (view.camera_pose()["cam_y"] - WATER_Y)
	assert_float(water_from_bottom).is_equal_approx(3.6, WATER_TOLERANCE)


func test_ac2_camera_pose_tracks_the_level_water_line() -> void:
	# Acceptance water lines from the GDD (SL6): 9:16, 9:19.5, 9:20 views.
	for water_y: float in [-16.0, WATER_Y, -1.0]:
		var view := _instantiate_level()
		await _settle()
		view.bind_level({"water_y": water_y})
		await _settle()
		var cam := view.get_node("Camera2D") as Camera2D
		var h_v := view.view_height_cells()
		var cam_y: float = water_y + h_v / 2.0 - 3.6
		assert_vector(cam.position).is_equal_approx(Vector2(0.0, -cam_y * 100.0), PIXEL_EPSILON)
		assert_vector(cam.zoom).is_equal_approx(Vector2.ONE, PIXEL_EPSILON)
		assert_float(view.camera_pose()["cam_y"]).is_equal_approx(cam_y, EPSILON)
		view.queue_free()
		await _settle()


func test_ac2_camera_is_static_between_binds_and_frames() -> void:
	var view := _instantiate_level()
	await _settle()
	view.bind_level({"water_y": WATER_Y})
	await _settle()
	var cam := view.get_node("Camera2D") as Camera2D
	var settled_position := cam.position
	var settled_zoom := cam.zoom
	var settled_center := cam.get_screen_center_position()
	for i in 5:
		await get_tree().process_frame
	assert_vector(cam.position).is_equal_approx(settled_position, PIXEL_EPSILON)
	assert_vector(cam.zoom).is_equal_approx(settled_zoom, PIXEL_EPSILON)
	assert_vector(cam.get_screen_center_position()).is_equal_approx(settled_center, PIXEL_EPSILON)
	assert_float(view.camera_pose()["cam_y"]).is_equal_approx(-2.8, EPSILON)


func test_ac2_viewport_size_change_recomputes_camera_pose_and_playable_band() -> void:
	var view := _instantiate_level()
	await _settle()
	view.bind_level({"water_y": WATER_Y})
	await _settle()
	var cam := view.get_node("Camera2D") as Camera2D
	# 1080x2340 visible rect -> h_v = 23.4 cells.
	_root().content_scale_size = TALL_VIEW
	await _settle()
	assert_float(view.view_height_cells()).is_equal_approx(23.4, EPSILON)
	# F2: cam_y = -8.8 + 23.4/2 - 3.6 = -0.7 -> position (0, 70).
	assert_vector(cam.position).is_equal_approx(Vector2(0.0, 70.0), PIXEL_EPSILON)
	assert_vector(cam.zoom).is_equal_approx(Vector2.ONE, PIXEL_EPSILON)
	assert_float(view.camera_pose()["cam_y"]).is_equal_approx(-0.7, EPSILON)
	# F4: usable_bottom = -8.2, usable_top = 9.5, band_height = 17.7.
	var band := view.usable_band()
	assert_float(band["usable_bottom"]).is_equal_approx(-8.2, EPSILON)
	assert_float(band["usable_top"]).is_equal_approx(9.5, EPSILON)
	assert_float(band["band_height"]).is_equal_approx(17.7, EPSILON)
	# F3: the water line is still 3.6 cells above the viewport bottom.
	var water_from_bottom: float = view.view_height_cells() / 2.0 - (view.camera_pose()["cam_y"] - WATER_Y)
	assert_float(water_from_bottom).is_equal_approx(3.6, WATER_TOLERANCE)
	# Back to 9:16: the original pose returns without accumulated drift.
	_root().content_scale_size = BASELINE_VIEW
	await _settle()
	assert_vector(cam.position).is_equal_approx(Vector2(0.0, 280.0), PIXEL_EPSILON)
	assert_float(view.camera_pose()["cam_y"]).is_equal_approx(-2.8, EPSILON)
	assert_float(view.usable_band()["band_height"]).is_equal_approx(13.5, EPSILON)


# ---------------------------------------------------------------------------
# AC3 — water_y is read once and never moves at runtime
# ---------------------------------------------------------------------------

func test_ac3_water_line_is_read_once_and_cannot_change_at_runtime() -> void:
	var view := _instantiate_level()
	await _settle()
	var level := {"water_y": WATER_Y}
	view.bind_level(level)
	await _settle()
	assert_float(view.water_y).is_equal_approx(WATER_Y, EPSILON)
	var cam := view.get_node("Camera2D") as Camera2D
	var pose_after_bind := cam.position
	# The view holds its own copy: mutating the source dictionary is ignored.
	level["water_y"] = 4.0
	await _settle()
	assert_float(view.water_y).is_equal_approx(WATER_Y, EPSILON)
	# Rebinding another level is ignored: the water line never rises or animates.
	view.bind_level({"water_y": 4.0})
	await _settle()
	assert_float(view.water_y).is_equal_approx(WATER_Y, EPSILON)
	assert_vector(cam.position).is_equal_approx(pose_after_bind, PIXEL_EPSILON)
	assert_float(view.camera_pose()["cam_y"]).is_equal_approx(-2.8, EPSILON)
	# Direct assignment is ignored as well.
	view.water_y = -1.0
	await _settle()
	assert_float(view.water_y).is_equal_approx(WATER_Y, EPSILON)
	assert_vector(cam.position).is_equal_approx(pose_after_bind, PIXEL_EPSILON)
	# A viewport resize re-derives the pose from the same locked water line.
	_root().content_scale_size = TALL_VIEW
	await _settle()
	assert_float(view.water_y).is_equal_approx(WATER_Y, EPSILON)
	assert_vector(cam.position).is_equal_approx(Vector2(0.0, 70.0), PIXEL_EPSILON)


# ---------------------------------------------------------------------------
# AC4 — Camera2D + viewport canvas transform roundtrip (<= 0.5 px)
# ---------------------------------------------------------------------------

func test_ac4_camera_pose_roundtrips_through_the_viewport_canvas_transform() -> void:
	var view := _instantiate_level()
	await _settle()
	view.bind_level({"water_y": WATER_Y})
	await _settle()
	var cam := view.get_node("Camera2D") as Camera2D
	var cam_y := LevelGeometry.camera_center_y(WATER_Y, view.view_height_cells())
	# AC4 acceptance value: water_y = -8.8 -> cam_y = -2.8 (non-zero).
	assert_float(cam_y).is_equal_approx(-2.8, EPSILON)
	assert_vector(cam.position).is_equal_approx(Vector2(0.0, -cam_y * 100.0), PIXEL_EPSILON)
	var canvas := view.get_viewport().get_canvas_transform()
	var screen_size := view.get_viewport().get_visible_rect().size
	# Forward: data-grid -> world px -> screen px through the real viewport.
	var water_screen: Vector2 = canvas * LevelGeometry.to_world_px(Vector2(0.0, WATER_Y))
	assert_float(water_screen.x).is_equal_approx(screen_size.x / 2.0, SCREEN_TOLERANCE_PX)
	assert_float(water_screen.y).is_equal_approx(screen_size.y - LevelGeometry.WATER_FROM_BOTTOM * 100.0, SCREEN_TOLERANCE_PX)
	# Reverse: screen px -> world px -> data grid reproduces the water line.
	var water_grid: Vector2 = LevelGeometry.to_grid(canvas.affine_inverse() * water_screen)
	assert_vector(water_grid).is_equal_approx(Vector2(0.0, WATER_Y), Vector2(GRID_TOLERANCE, GRID_TOLERANCE))
	# Roundtrip two arbitrary points (world -> screen -> grid) within 0.5 px.
	for grid in [Vector2(2.5, -5.0), Vector2(-4.25, 1.5), Vector2(0.0, 0.0)]:
		var roundtrip: Vector2 = LevelGeometry.to_grid(canvas.affine_inverse() * (canvas * LevelGeometry.to_world_px(grid)))
		assert_vector(roundtrip).is_equal_approx(grid, Vector2(GRID_TOLERANCE, GRID_TOLERANCE))


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

func _root() -> Window:
	return get_tree().root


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


func _effective_z(item: CanvasItem) -> int:
	var z := item.z_index
	if item.z_as_relative and item.get_parent() is CanvasItem:
		z += (item.get_parent() as CanvasItem).z_index
	return z


func _z_snapshot(view: LevelView) -> Dictionary:
	var snapshot := {}
	for path in WORLD_Z.keys():
		snapshot[path] = _effective_z(view.get_node(path) as CanvasItem)
	snapshot["UILayer.layer"] = (view.get_node("UILayer") as CanvasLayer).layer
	snapshot["DragLayer.layer"] = (view.get_node("DragLayer") as CanvasLayer).layer
	return snapshot


func _count_nodes(node: Node) -> int:
	var total := 1
	for child in node.get_children():
		total += _count_nodes(child)
	return total
