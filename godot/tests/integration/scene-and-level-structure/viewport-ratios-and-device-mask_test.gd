extends GdUnitTestSuite
## Story 010 — viewport ratios, playable band and DeviceMask.
## GDD: design/gdd/scene-and-level-structure.md (TR-scene-level-002, -004)
## ADR-0007: canvas_items + expand; 9:16 ... 9:20 portrait is playable, wider
## or narrower viewports show UI/DeviceMask. The mask is presentation only;
## input blocking belongs to the controller gate, and is_device_blocked() is
## the read-only query for that future gate.
##
## Headless note: the window is a dummy with no OS layout. Setting the root
## window size with the design content scale (1080x1920) and stretch
## canvas_items + expand gives the same visible rect the real window would:
## 9:16 / 9:19.5 / 9:20 -> 1080x1920 / 1080x2340 / 1080x2400.

const LEVEL_SCENE_PATH := "res://scenes/level.tscn"
const DESIGN_VIEW := Vector2i(1080, 1920)
const WATER_Y := -8.8
const HALF_W := 5.4
const EPSILON := 0.000001
const PIXEL_EPSILON := Vector2(0.001, 0.001)
const SCREEN_TOLERANCE_PX := 0.5
## GDD F3 accepts 3.6 cells +/- 0.01 cells = 1 px.
const WATER_TOLERANCE_PX := 1.0
## The expand stretch floors the visible rect to whole pixels, so a window
## ratio can differ from x/y slightly (16:9 -> 3413x1920 = 1.777604).
const ASPECT_RATIO_TOLERANCE := 0.001

## Real portrait windows for the three supported ratios. h_v = height / 100,
## band_height = h_v - 5.7 and usable_top = water_y + h_v - 5.1 (GDD F4).
const PORTRAIT_VIEWS := [
	{"label": "9:16", "window": Vector2i(1080, 1920), "h_v": 19.2, "band_height": 13.5, "usable_top": 5.3},
	{"label": "9:19.5", "window": Vector2i(1080, 2340), "h_v": 23.4, "band_height": 17.7, "usable_top": 9.5},
	{"label": "9:20", "window": Vector2i(1080, 2400), "h_v": 24.0, "band_height": 18.3, "usable_top": 10.1},
]

## Aspect ratios outside 9:16 ... 9:20 (w_v / h_v in [0.45, 0.5625]).
const WIDE_WINDOWS := {
	"4:3": Vector2i(800, 600),
	"3:2": Vector2i(1200, 800),
	"landscape 16:9": Vector2i(1920, 1080),
	"just wider than 9:16": Vector2i(1081, 1920),
}

const NARROW_WINDOWS := {
	"just narrower than 9:20": Vector2i(1080, 2401),
	"9:21": Vector2i(1080, 2520),
}

## 9:16 ... 9:20 is inclusive; the two one-pixel-inside windows pin the EPS.
const SUPPORTED_WINDOWS := {
	"9:16 exact": Vector2i(1080, 1920),
	"9:19.5": Vector2i(1080, 2340),
	"9:20 exact": Vector2i(1080, 2400),
	"just inside 9:16": Vector2i(1080, 1921),
	"just inside 9:20": Vector2i(1080, 2399),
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
# AC1 — three portrait ratios: band, water line, pile hugging the right edge
# ---------------------------------------------------------------------------

func test_ac1_three_portrait_ratios_keep_content_unclipped_with_expected_band_height() -> void:
	for item: Dictionary in PORTRAIT_VIEWS:
		var view := await _bound_view(item["window"])
		var visible: Vector2 = view.get_viewport().get_visible_rect().size
		assert_vector(visible).is_equal_approx(Vector2(item["window"]), Vector2(0.5, 0.5))
		var h_v: float = item["h_v"]
		assert_float(view.view_height_cells()).is_equal_approx(h_v, EPSILON)
		# Width stays the fixed design width of 10.8 cells.
		assert_float(visible.x / 100.0).is_equal_approx(10.8, EPSILON)
		# GDD F4 band: bottom = water_y + 0.6, top = water_y + h_v - 5.1,
		# height = h_v - 5.7.
		var band := view.usable_band()
		assert_float(float(band["band_height"])).is_equal_approx(float(item["band_height"]), EPSILON)
		assert_float(float(band["band_height"])).is_equal_approx(h_v - 5.7, EPSILON)
		assert_float(float(band["usable_bottom"])).is_equal_approx(WATER_Y + 0.6, EPSILON)
		assert_float(float(band["usable_top"])).is_equal_approx(float(item["usable_top"]), EPSILON)
		assert_float(float(band["usable_top"]) - float(band["usable_bottom"])).is_equal_approx(float(band["band_height"]), EPSILON)
		# F3: the water line stays 3.6 cells (360 px) above the viewport bottom.
		var water_screen := _screen_point(view, Vector2(0.0, WATER_Y))
		assert_float(water_screen.y).is_equal_approx(visible.y - 360.0, WATER_TOLERANCE_PX)
		assert_float(visible.y - water_screen.y).is_equal_approx(360.0, WATER_TOLERANCE_PX)
		# No clipping: every corner of the playable band maps inside the viewport.
		for corner: Vector2 in _rect_corners(Rect2(-HALF_W, float(band["usable_bottom"]), 10.8, float(band["band_height"]))):
			var screen := _screen_point(view, corner)
			assert_float(screen.x).is_between(-SCREEN_TOLERANCE_PX, visible.x + SCREEN_TOLERANCE_PX)
			assert_float(screen.y).is_between(-SCREEN_TOLERANCE_PX, visible.y + SCREEN_TOLERANCE_PX)
		# Monkey mountain (pile) hugs the right edge of the fixed width; the
		# shelf is its left mirror (GDD bottom UI band, TR-scene-level-004).
		var pile := LevelGeometry.pile_rect(WATER_Y)
		var shelf := LevelGeometry.shelf_rect(WATER_Y)
		assert_float(HALF_W - pile.end.x).is_equal_approx(0.4, EPSILON)
		assert_float(pile.end.x).is_less_equal(HALF_W)
		assert_float(shelf.position.x - (-HALF_W)).is_equal_approx(0.4, EPSILON)
		assert_float(shelf.position.x).is_greater_equal(-HALF_W)
		assert_float(_screen_point(view, Vector2(pile.end.x, WATER_Y)).x).is_equal_approx(visible.x - 40.0, SCREEN_TOLERANCE_PX)
		assert_float(_screen_point(view, Vector2(shelf.position.x, WATER_Y)).x).is_equal_approx(40.0, SCREEN_TOLERANCE_PX)
		# Both boxes are fully on screen and sit on the viewport bottom edge.
		for rect: Rect2 in [pile, shelf]:
			for corner: Vector2 in _rect_corners(rect):
				var screen := _screen_point(view, corner)
				assert_float(screen.x).is_between(-SCREEN_TOLERANCE_PX, visible.x + SCREEN_TOLERANCE_PX)
				assert_float(screen.y).is_between(-SCREEN_TOLERANCE_PX, visible.y + SCREEN_TOLERANCE_PX)
			assert_float(_screen_point(view, Vector2(rect.position.x, rect.position.y)).y).is_equal_approx(visible.y, SCREEN_TOLERANCE_PX)
			assert_float(_screen_point(view, Vector2(rect.position.x, rect.end.y)).y).is_equal_approx(visible.y - 300.0, SCREEN_TOLERANCE_PX)
		view.queue_free()
		await _settle()


# ---------------------------------------------------------------------------
# AC2 — DeviceMask: wider than 9:16 or narrower than 9:20 is masked/blocked
# ---------------------------------------------------------------------------

func test_ac2_windows_wider_than_9_16_show_the_fullscreen_mask_and_report_blocked() -> void:
	for label: String in WIDE_WINDOWS.keys():
		var window: Vector2i = WIDE_WINDOWS[label]
		var view := await _bound_view(window)
		assert_bool(view.is_device_blocked()).is_true()
		var mask := view.get_node("UILayer/UI/DeviceMask") as ColorRect
		assert_bool(mask.visible).is_true()
		assert_int(mask.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
		assert_float(view.viewport_aspect_ratio()).is_equal_approx(float(window.x) / float(window.y), ASPECT_RATIO_TOLERANCE)
		# The mask covers the whole visible viewport, not just a corner.
		var visible: Vector2 = view.get_viewport().get_visible_rect().size
		assert_vector(mask.size).is_equal_approx(visible, Vector2(0.5, 0.5))
		assert_vector(mask.position).is_equal_approx(Vector2.ZERO, Vector2(0.5, 0.5))
		view.queue_free()
		await _settle()


func test_ac2_supported_portrait_windows_keep_the_mask_hidden_and_not_blocked() -> void:
	for label: String in SUPPORTED_WINDOWS.keys():
		var window: Vector2i = SUPPORTED_WINDOWS[label]
		var view := await _bound_view(window)
		assert_bool(view.is_device_blocked()).is_false()
		var mask := view.get_node("UILayer/UI/DeviceMask") as ColorRect
		assert_bool(mask.visible).is_false()
		assert_int(mask.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
		assert_float(view.viewport_aspect_ratio()).is_equal_approx(float(window.x) / float(window.y), ASPECT_RATIO_TOLERANCE)
		view.queue_free()
		await _settle()


func test_ac2_windows_narrower_than_9_20_are_unsupported_and_masked() -> void:
	for label: String in NARROW_WINDOWS.keys():
		var window: Vector2i = NARROW_WINDOWS[label]
		var view := await _bound_view(window)
		assert_bool(view.is_device_blocked()).is_true()
		var mask := view.get_node("UILayer/UI/DeviceMask") as ColorRect
		assert_bool(mask.visible).is_true()
		assert_int(mask.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
		view.queue_free()
		await _settle()


func test_device_mask_is_fullscreen_topmost_stop_and_tracks_resize_roundtrip() -> void:
	var view := await _bound_view(Vector2i(1080, 1920))
	var ui := view.get_node("UILayer/UI") as Control
	var mask := view.get_node("UILayer/UI/DeviceMask") as ColorRect
	# Static scene contract: topmost child of the single UI root, full rect,
	# STOP; the UI root itself stays IGNORE.
	assert_object(mask.get_parent()).is_same(ui)
	assert_int(mask.get_index()).is_equal(ui.get_child_count() - 1)
	assert_int(mask.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	assert_int(ui.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	assert_float(mask.anchor_left).is_equal_approx(0.0, EPSILON)
	assert_float(mask.anchor_top).is_equal_approx(0.0, EPSILON)
	assert_float(mask.anchor_right).is_equal_approx(1.0, EPSILON)
	assert_float(mask.anchor_bottom).is_equal_approx(1.0, EPSILON)
	assert_bool(mask.visible).is_false()
	var node_count := _count_nodes(view)
	# 4:3 -> the mask covers the full visible viewport and the read-only query
	# reports blocked.
	_root().size = Vector2i(800, 600)
	await _settle(3)
	var visible: Vector2 = view.get_viewport().get_visible_rect().size
	assert_bool(mask.visible).is_true()
	assert_bool(view.is_device_blocked()).is_true()
	assert_vector(mask.size).is_equal_approx(visible, Vector2(0.5, 0.5))
	# Back to a supported portrait window -> mask hides again.
	_root().size = Vector2i(1080, 2340)
	await _settle(3)
	assert_bool(mask.visible).is_false()
	assert_bool(view.is_device_blocked()).is_false()
	assert_float(view.view_height_cells()).is_equal_approx(23.4, EPSILON)
	# A resize never builds or reorders nodes; the mask stays topmost.
	assert_int(_count_nodes(view)).is_equal(node_count)
	assert_int(mask.get_index()).is_equal(ui.get_child_count() - 1)
	# is_device_blocked() is a pure read: calling it never flips the mask.
	for i in 3:
		assert_bool(view.is_device_blocked()).is_false()
	assert_bool(mask.visible).is_false()


func test_unbound_view_keeps_the_scene_default_mask_until_bound() -> void:
	_root().size = Vector2i(800, 600)
	await _settle(3)
	var view := _instantiate_level()
	await _settle()
	var mask := view.get_node("UILayer/UI/DeviceMask") as ColorRect
	# Before a level exists the view is inert: scene default hidden, not blocked.
	assert_bool(mask.visible).is_false()
	assert_bool(view.is_device_blocked()).is_false()
	# Binding applies the live 4:3 aspect immediately.
	view.bind_level({"water_y": WATER_Y})
	await _settle()
	assert_bool(mask.visible).is_true()
	assert_bool(view.is_device_blocked()).is_true()


# ---------------------------------------------------------------------------
# AC3 — tall ratios: fixed 10.8 width, only the band top grows with h_v
# ---------------------------------------------------------------------------

func test_ac3_tall_ratios_keep_width_fixed_and_raise_only_the_band_top() -> void:
	var bands: Array[Dictionary] = []
	var heights: Array[float] = []
	for item: Dictionary in PORTRAIT_VIEWS:
		var view := await _bound_view(item["window"])
		var visible: Vector2 = view.get_viewport().get_visible_rect().size
		assert_float(visible.x / 100.0).is_equal_approx(10.8, EPSILON)
		assert_float(visible.y / 100.0).is_equal_approx(float(item["h_v"]), EPSILON)
		# The camera never zooms; only its bottom-anchored centre follows h_v.
		var cam := view.get_node("Camera2D") as Camera2D
		assert_vector(cam.zoom).is_equal_approx(Vector2.ONE, PIXEL_EPSILON)
		assert_float(float(view.camera_pose()["cam_y"])).is_equal_approx(WATER_Y + float(item["h_v"]) / 2.0 - 3.6, EPSILON)
		bands.append(view.usable_band())
		heights.append(view.view_height_cells())
		view.queue_free()
		await _settle()
	# usable_bottom is fixed across ratios; top and height grow with h_v.
	assert_float(float(bands[0]["usable_bottom"])).is_equal_approx(WATER_Y + 0.6, EPSILON)
	assert_float(float(bands[1]["usable_bottom"])).is_equal_approx(float(bands[0]["usable_bottom"]), EPSILON)
	assert_float(float(bands[2]["usable_bottom"])).is_equal_approx(float(bands[0]["usable_bottom"]), EPSILON)
	assert_float(float(bands[0]["usable_top"])).is_less(float(bands[1]["usable_top"]))
	assert_float(float(bands[1]["usable_top"])).is_less(float(bands[2]["usable_top"]))
	assert_float(float(bands[0]["band_height"])).is_less(float(bands[1]["band_height"]))
	assert_float(float(bands[1]["band_height"])).is_less(float(bands[2]["band_height"]))
	for i in 3:
		assert_float(float(bands[i]["usable_top"])).is_equal_approx(WATER_Y + heights[i] - 5.1, EPSILON)
		assert_float(float(bands[i]["band_height"])).is_equal_approx(heights[i] - 5.7, EPSILON)


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

func _root() -> Window:
	return get_tree().root


func _set_window(window: Vector2i) -> void:
	_root().content_scale_size = DESIGN_VIEW
	_root().size = window
	await _settle(3)


func _bound_view(window: Vector2i) -> LevelView:
	await _set_window(window)
	var view := _instantiate_level()
	await _settle()
	view.bind_level({"water_y": WATER_Y})
	await _settle()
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


func _screen_point(view: LevelView, grid: Vector2) -> Vector2:
	var canvas := view.get_viewport().get_canvas_transform()
	return canvas * LevelGeometry.to_world_px(grid)


func _rect_corners(rect: Rect2) -> Array[Vector2]:
	return [
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
	]


func _count_nodes(node: Node) -> int:
	var total := 1
	for child in node.get_children():
		total += _count_nodes(child)
	return total
