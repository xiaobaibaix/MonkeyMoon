extends GdUnitTestSuite
## Story 011 — three static background layers, water surface, reflection moon
## and reskin.
## GDD: design/gdd/scene-and-level-structure.md (TR-scene-level-020, SL6/SL10)
## ADR-0007: presentation-only. The scene owns every node and texture; the
## presentation scripts only swap textures and place the water line / moon on
## the data-driven geometry. LevelView is owned by other stories, so these
## tests call the presentation components' bind APIs directly.

const LEVEL_SCENE_PATH := "res://scenes/level.tscn"
const DESIGN_VIEW := Vector2i(1080, 1920)
const TALL_VIEW := Vector2i(1080, 2340)
const WATER_Y := -8.8
const HALF_W := 5.4
const PIXELS_PER_CELL := 100.0
const EPSILON := 0.0001
const PIXEL_TOLERANCE := 0.01
const VECTOR_TOLERANCE := Vector2(0.01, 0.01)
## SL10: one full-screen layer <= 900 KB, three layers <= 2.5 MB.
const MAX_LAYER_BYTES := 900 * 1024
const MAX_TOTAL_BYTES := int(2.5 * 1024 * 1024)
## Union of the supported 9:16 ... 9:20 viewports at the baseline water line
## (water_y = -8.8): x [-540, 540], y [-1160, 1240]. The three background
## textures are authored to cover exactly this static area.
const COVERED_WORLD_RECT := Rect2(-540.0, -1160.0, 1080.0, 2400.0)

## The three static background layers, back to front (SL6/SL10).
const BACKGROUND_LAYERS := [
	{
		"key": &"sky",
		"parent": "Background/Sky",
		"node": "Background/Sky/Sprite",
		"file": "res://assets/backgrounds/sky.png",
		"alt_file": "res://assets/backgrounds/sky_alt.png",
	},
	{
		"key": &"far_hills",
		"parent": "Background/FarHills",
		"node": "Background/FarHills/Sprite",
		"file": "res://assets/backgrounds/far_hills.png",
		"alt_file": "res://assets/backgrounds/far_hills_alt.png",
	},
	{
		"key": &"reeds",
		"parent": "Background/Reeds",
		"node": "Background/Reeds/Sprite",
		"file": "res://assets/backgrounds/reeds.png",
		"alt_file": "res://assets/backgrounds/reeds_alt.png",
	},
]

const TREE_FILE := "res://assets/backgrounds/tree.png"
const TREE_ALT_FILE := "res://assets/backgrounds/tree_alt.png"
const WATER_FILE := "res://assets/backgrounds/water.png"
const WATER_ALT_FILE := "res://assets/backgrounds/water_alt.png"
const MOON_SHADER_PATH := "res://shaders/canvas_moon_reflection.gdshader"

var _original_content_scale_size := Vector2i.ZERO
var _original_window_size := Vector2i.ZERO


func before_test() -> void:
	_original_content_scale_size = _root().content_scale_size
	_original_window_size = _root().size
	_root().content_scale_size = DESIGN_VIEW
	_root().size = DESIGN_VIEW


func after_test() -> void:
	_root().content_scale_size = _original_content_scale_size
	_root().size = _original_window_size


# ---------------------------------------------------------------------------
# AC1 — three static layers (sky / far hills / reeds), no parallax, size budget
# ---------------------------------------------------------------------------

func test_ac1_background_has_three_static_layer_sprites_under_background_node() -> void:
	var view := await _instantiate_bound_view()
	var background := view.get_node("Background")
	assert_object(background).is_not_null()
	assert_bool(background is BackgroundReskin).is_true()
	# The three containers stay Node2D (story 008 class contract); each holds
	# one scene-authored Sprite2D placed by the editor, not built at runtime.
	assert_int(background.get_child_count()).is_equal(3)
	assert_int(background.z_index).is_equal(-20)
	# No per-frame work on the reskin node: layers never move (no parallax).
	assert_bool(background.has_method("_process")).is_false()
	assert_bool(background.has_method("_physics_process")).is_false()
	var seen_textures: Array[Texture2D] = []
	for layer: Dictionary in BACKGROUND_LAYERS:
		var parent := view.get_node(layer["parent"]) as Node2D
		assert_object(parent).is_not_null()
		assert_int(parent.get_child_count()).is_equal(1)
		var sprite := view.get_node(layer["node"]) as Sprite2D
		assert_object(sprite).is_not_null()
		assert_object(sprite.get_parent()).is_same(parent)
		assert_bool(sprite.visible).is_true()
		assert_bool(sprite.centered).is_false()
		# Background is -20; the layer containers and sprites are relative 0,
		# so every layer paints at effective z -20 (below Pond -10).
		assert_int(parent.z_index).is_equal(0)
		assert_int(sprite.z_index).is_equal(0)
		assert_bool(sprite.z_as_relative).is_true()
		assert_object(sprite.texture).is_not_null()
		assert_str(sprite.texture.resource_path).is_equal(String(layer["file"]))
		assert_int(sprite.texture.get_width()).is_equal(1080)
		assert_int(sprite.texture.get_height()).is_equal(2400)
		# Three distinct full-screen layers, not one texture repeated.
		assert_bool(seen_textures.has(sprite.texture)).is_false()
		seen_textures.append(sprite.texture)
		# Full-screen coverage of the supported portrait union, bottom anchored
		# on the baseline water line (world y 1240 = 880 + 360).
		assert_bool(_world_rect(sprite).encloses(COVERED_WORLD_RECT)).is_true()
	assert_int(seen_textures.size()).is_equal(3)


func test_ac1_background_layers_do_not_move_across_frames_or_viewport_changes() -> void:
	var view := await _instantiate_bound_view()
	var before := _layer_transforms(view)
	var camera_before := view.camera_pose()
	await _settle(30)
	_assert_layer_transforms_equal(before, _layer_transforms(view), "after 30 frames")
	# The camera pose changes with the viewport height; the layers never follow
	# it (no parallax, SL10).
	_root().size = TALL_VIEW
	await _settle(3)
	var camera_tall := view.camera_pose()
	assert_float(float(camera_tall["cam_y"])).is_not_equal(float(camera_before["cam_y"]))
	_assert_layer_transforms_equal(before, _layer_transforms(view), "after 9:20 viewport")
	await _settle(30)
	_assert_layer_transforms_equal(before, _layer_transforms(view), "after 9:20 viewport + 30 frames")
	# Back to the baseline viewport: still the same static transforms.
	_root().size = DESIGN_VIEW
	await _settle(3)
	_assert_layer_transforms_equal(before, _layer_transforms(view), "after returning to 9:16")


func test_ac1_background_layer_files_stay_within_the_size_budget() -> void:
	var total_bytes := 0
	var files: Array[String] = []
	for layer: Dictionary in BACKGROUND_LAYERS:
		var path: String = layer["file"]
		files.append(path)
		assert_bool(FileAccess.file_exists(path)).override_failure_message("missing layer file %s" % path).is_true()
		var file := FileAccess.open(path, FileAccess.READ)
		assert_object(file).override_failure_message("cannot open layer file %s" % path).is_not_null()
		var bytes := file.get_length()
		file.close()
		assert_int(bytes).override_failure_message("layer %s is empty" % path).is_greater(0)
		assert_int(bytes).override_failure_message(
			"layer %s is %d bytes (> 900 KB)" % [path, bytes]
		).is_less_equal(MAX_LAYER_BYTES)
		var texture := load(path) as Texture2D
		assert_object(texture).override_failure_message("layer %s did not import as Texture2D" % path).is_not_null()
		assert_int(texture.get_width()).is_equal(1080)
		assert_int(texture.get_height()).is_equal(2400)
		total_bytes += bytes
	assert_int(files.size()).is_equal(3)
	assert_int(total_bytes).override_failure_message(
		"three background layers total %d bytes (> 2.5 MB)" % total_bytes
	).is_less_equal(MAX_TOTAL_BYTES)


# ---------------------------------------------------------------------------
# AC2 — water surface full width; reflection moon on the judgement circle
# ---------------------------------------------------------------------------

func test_ac2_water_surface_spans_full_width_and_sits_on_the_water_line() -> void:
	var view := await _instantiate_bound_view()
	var water := view.get_node("Pond/WaterSurface") as WaterSurfaceView
	assert_object(water).is_not_null()
	water.bind_water(WATER_Y)
	await _settle(2)
	var rect := water.water_world_rect()
	# Top edge = water line (world y = -water_y * 100 = 880), full design width.
	assert_float(rect.position.y).is_equal_approx(-WATER_Y * PIXELS_PER_CELL, PIXEL_TOLERANCE)
	assert_float(rect.size.x).is_greater_equal(1080.0 - PIXEL_TOLERANCE)
	assert_float(rect.position.x).is_less_equal(-HALF_W * PIXELS_PER_CELL + PIXEL_TOLERANCE)
	assert_float(rect.end.x).is_greater_equal(HALF_W * PIXELS_PER_CELL - PIXEL_TOLERANCE)
	assert_float(rect.size.y).is_greater(0.0)
	assert_float(water.water_width_cells()).is_greater_equal(10.8 - 0.001)
	assert_float(water.water_depth_cells()).is_greater(0.0)
	# The water sprite is a scene child, visible, textured, top-left anchored so
	# it grows right/down from the water line.
	var sprite := water.get_node("Water") as Sprite2D
	assert_object(sprite).is_not_null()
	assert_bool(sprite.visible).is_true()
	assert_object(sprite.texture).is_not_null()
	assert_bool(sprite.centered).is_false()
	assert_bool(water.has_method("_process")).is_false()
	# Screen coverage: left edge at screen x 0, right edge at screen x 1080.
	var canvas := view.get_viewport().get_canvas_transform()
	var screen_left := canvas * Vector2(rect.position.x, rect.position.y)
	var screen_right := canvas * Vector2(rect.end.x, rect.position.y)
	assert_float(screen_left.x).is_equal_approx(0.0, PIXEL_TOLERANCE)
	assert_float(screen_right.x).is_equal_approx(1080.0, PIXEL_TOLERANCE)
	# Tallest supported viewport (9:20) keeps the same full width and water line.
	_root().size = TALL_VIEW
	await _settle(3)
	var tall_rect := water.water_world_rect()
	assert_float(tall_rect.position.y).is_equal_approx(rect.position.y, PIXEL_TOLERANCE)
	assert_float(tall_rect.size.x).is_equal_approx(rect.size.x, PIXEL_TOLERANCE)
	# The water line follows read-only level data: another water_y moves the
	# surface, the width never changes.
	water.bind_water(-6.0)
	await _settle()
	var moved := water.water_world_rect()
	assert_float(moved.position.y).is_equal_approx(600.0, PIXEL_TOLERANCE)
	assert_float(moved.size.x).is_equal_approx(rect.size.x, PIXEL_TOLERANCE)


func test_ac2_reflection_moon_stays_on_judgement_circle_with_shader_offset_only() -> void:
	var view := await _instantiate_bound_view()
	var level := _reflection_level()
	var data_before := level.duplicate(true)
	await _bind_presentation(view, level)
	var moon := view.get_node("Moon") as MoonView
	assert_object(moon).is_not_null()
	var body := moon.get_node("Body") as Sprite2D
	var reflection := moon.get_node("Reflection") as Sprite2D
	assert_object(body).is_not_null()
	assert_object(reflection).is_not_null()
	# Judgement circle = data moon_pos / moon_radius, untouched by binding.
	assert_vector(moon.judgement_circle_center_world()).is_equal_approx(
		LevelGeometry.to_world_px(level["moon_pos"]), VECTOR_TOLERANCE
	)
	assert_vector(moon.position).is_equal_approx(Vector2(0.0, 900.0), VECTOR_TOLERANCE)
	assert_float(moon.judgement_circle_radius_px()).is_equal_approx(0.6 * 100.0, PIXEL_TOLERANCE)
	# Presentation: reflection visible, solid body hidden. The reflection node
	# stays exactly on the circle centre (local 0) and is only scaled to the
	# circle radius; nothing on the node produces the offset.
	assert_bool(reflection.visible).is_true()
	assert_bool(body.visible).is_false()
	assert_vector(reflection.position).is_equal_approx(Vector2.ZERO, Vector2(0.001, 0.001))
	assert_float(reflection.scale.x * reflection.texture.get_width() * 0.5).is_equal_approx(60.0, PIXEL_TOLERANCE)
	assert_float(reflection.scale.y * reflection.texture.get_height() * 0.5).is_equal_approx(60.0, PIXEL_TOLERANCE)
	assert_vector(reflection.global_position).is_equal_approx(
		moon.judgement_circle_center_world(), VECTOR_TOLERANCE
	)
	# Same screen position as the judgement circle.
	var canvas := view.get_viewport().get_canvas_transform()
	var screen_circle := canvas * moon.judgement_circle_center_world()
	var screen_reflection := canvas * reflection.global_position
	assert_vector(screen_reflection).is_equal_approx(screen_circle, VECTOR_TOLERANCE)
	# The 0.05-cell sink + ripple are produced by the shader material (vertex
	# stage), not by the node or by the level data.
	var material := reflection.material as ShaderMaterial
	assert_object(material).is_not_null()
	assert_object(material.shader).is_not_null()
	assert_str(material.shader.resource_path).is_equal(MOON_SHADER_PATH)
	assert_float(MoonView.REFLECTION_SINK_CELLS).is_equal_approx(0.05, EPSILON)
	assert_float(float(material.get_shader_parameter("sink_px"))).is_equal_approx(
		MoonView.REFLECTION_SINK_CELLS * PIXELS_PER_CELL, PIXEL_TOLERANCE
	)
	assert_float(float(material.get_shader_parameter("wave_amplitude_px"))).is_greater(0.0)
	assert_str(material.shader.code).contains("VERTEX.y")
	assert_str(material.shader.code).contains("sink_px")
	# The data dictionary is read-only: binding never writes it back.
	_assert_unchanged(data_before, level, "level data")
	assert_float(float(level["water_y"])).is_equal_approx(WATER_Y, EPSILON)
	# The water line stays where the level data put it.
	var water := view.get_node("Pond/WaterSurface") as WaterSurfaceView
	assert_float(water.water_world_rect().position.y).is_equal_approx(
		-WATER_Y * PIXELS_PER_CELL, PIXEL_TOLERANCE
	)


func test_ac2_non_reflection_moon_shows_body_at_judgement_circle() -> void:
	var cases := [
		{"type": "water", "pos": Vector2(1.0, 2.5), "radius": 0.45},
		{"type": "real", "pos": Vector2(-2.0, 3.0), "radius": 0.8},
	]
	for item: Dictionary in cases:
		var view := await _instantiate_bound_view()
		var level := {
			"water_y": WATER_Y,
			"moon_type": item["type"],
			"moon_pos": item["pos"],
			"moon_radius": item["radius"],
		}
		await _bind_presentation(view, level)
		var moon := view.get_node("Moon") as MoonView
		var body := moon.get_node("Body") as Sprite2D
		var reflection := moon.get_node("Reflection") as Sprite2D
		assert_bool(body.visible).is_true()
		assert_bool(reflection.visible).is_false()
		assert_vector(moon.position).is_equal_approx(
			LevelGeometry.to_world_px(item["pos"]), VECTOR_TOLERANCE
		)
		assert_float(moon.judgement_circle_radius_px()).is_equal_approx(
			float(item["radius"]) * 100.0, PIXEL_TOLERANCE
		)
		assert_float(body.scale.x * body.texture.get_width() * 0.5).is_equal_approx(
			float(item["radius"]) * 100.0, PIXEL_TOLERANCE
		)
		view.queue_free()
		await _settle()


# ---------------------------------------------------------------------------
# AC3 — reskin swaps background / tree / water textures; geometry unchanged
# ---------------------------------------------------------------------------

func test_ac3_reskin_swaps_background_tree_and_water_textures_and_keeps_geometry() -> void:
	var view := await _instantiate_bound_view()
	var level := _reflection_level()
	await _bind_presentation(view, level)
	var background := view.get_node("Background") as BackgroundReskin
	var water := view.get_node("Pond/WaterSurface") as WaterSurfaceView
	assert_object(background).is_not_null()
	assert_object(water).is_not_null()
	var geometry_before := _geometry_snapshot(view)
	var data_before := level.duplicate(true)
	var default_skin := background.default_skin()
	assert_int(default_skin.size()).is_equal(5)
	# Default textures come from the scene files.
	for layer: Dictionary in BACKGROUND_LAYERS:
		assert_object(default_skin[layer["key"]]).is_same(load(layer["file"]))
	assert_object(default_skin[&"tree"]).is_same(load(TREE_FILE))
	assert_object(default_skin[&"water"]).is_same(load(WATER_FILE))
	# Apply the alternate set exported on Background (换皮* exports).
	assert_bool(background.use_alternate_skin()).is_true()
	for layer: Dictionary in BACKGROUND_LAYERS:
		var sprite := view.get_node(layer["node"]) as Sprite2D
		assert_object(sprite.texture).is_same(load(layer["alt_file"]))
		assert_bool(sprite.texture != default_skin[layer["key"]]).is_true()
	var trunk := view.get_node("Tree/TrunkSprite") as Sprite2D
	assert_object(trunk.texture).is_same(load(TREE_ALT_FILE))
	var water_sprite := water.get_node("Water") as Sprite2D
	assert_object(water_sprite.texture).is_same(load(WATER_ALT_FILE))
	var current := background.current_skin()
	for layer: Dictionary in BACKGROUND_LAYERS:
		assert_object(current[layer["key"]]).is_same(load(layer["alt_file"]))
	assert_object(current[&"tree"]).is_same(trunk.texture)
	assert_object(current[&"water"]).is_same(water_sprite.texture)
	# AC3: coordinates, camera, judgement circle and pile rect are unchanged.
	_assert_unchanged(geometry_before, _geometry_snapshot(view), "after reskin")
	_assert_unchanged(data_before, level, "level data after reskin")
	# AC1 re-run: three static layers, z -20, still covering the whole view.
	assert_int((view.get_node("Background") as Node).get_child_count()).is_equal(3)
	for layer: Dictionary in BACKGROUND_LAYERS:
		var sprite := view.get_node(layer["node"]) as Sprite2D
		assert_bool(sprite.visible).is_true()
		assert_bool(_world_rect(sprite).encloses(COVERED_WORLD_RECT)).is_true()
		assert_int(sprite.z_index).is_equal(0)
	await _settle(20)
	_assert_unchanged(geometry_before, _geometry_snapshot(view), "after reskin + 20 frames")
	# restore_default_skin() puts the scene textures back, geometry still fixed.
	background.restore_default_skin()
	for layer: Dictionary in BACKGROUND_LAYERS:
		assert_object((view.get_node(layer["node"]) as Sprite2D).texture).is_same(default_skin[layer["key"]])
	assert_object(trunk.texture).is_same(load(TREE_FILE))
	assert_object(water_sprite.texture).is_same(load(WATER_FILE))
	_assert_unchanged(geometry_before, _geometry_snapshot(view), "after restore")
	# reskin() is atomic: an incomplete or non-texture request changes nothing.
	var partial := {&"sky": load("res://assets/backgrounds/sky_alt.png")}
	assert_bool(background.reskin(partial)).is_false()
	assert_object((view.get_node("Background/Sky/Sprite") as Sprite2D).texture).is_same(default_skin[&"sky"])
	var null_set := background.default_skin()
	null_set[&"water"] = null
	assert_bool(background.reskin(null_set)).is_false()
	assert_object(water_sprite.texture).is_same(default_skin[&"water"])
	# reskin() accepts a complete custom set and keeps geometry fixed.
	var custom := background.default_skin()
	custom[&"sky"] = load("res://assets/backgrounds/sky_alt.png")
	custom[&"far_hills"] = load("res://assets/backgrounds/far_hills_alt.png")
	custom[&"reeds"] = load("res://assets/backgrounds/reeds_alt.png")
	custom[&"tree"] = load(TREE_ALT_FILE)
	custom[&"water"] = load(WATER_ALT_FILE)
	assert_bool(background.reskin(custom)).is_true()
	assert_object((view.get_node("Background/Sky/Sprite") as Sprite2D).texture).is_same(custom[&"sky"])
	assert_object(trunk.texture).is_same(custom[&"tree"])
	assert_object(water_sprite.texture).is_same(custom[&"water"])
	_assert_unchanged(geometry_before, _geometry_snapshot(view), "after custom reskin")


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

func _root() -> Window:
	return get_tree().root


func _settle(frames: int = 2) -> void:
	for i in frames:
		await get_tree().process_frame


func _reflection_level() -> Dictionary:
	return {
		"water_y": WATER_Y,
		"moon_type": "reflection",
		"moon_pos": Vector2(0.0, -9.0),
		"moon_radius": 0.6,
	}


func _instantiate_bound_view() -> LevelView:
	_root().content_scale_size = DESIGN_VIEW
	_root().size = DESIGN_VIEW
	await _settle(3)
	var packed := load(LEVEL_SCENE_PATH) as PackedScene
	assert_object(packed).is_not_null()
	var view := packed.instantiate() as LevelView
	assert_object(view).is_not_null()
	auto_free(view)
	add_child(view)
	await _settle(2)
	view.bind_level({"water_y": WATER_Y})
	await _settle(2)
	return view


## Applies the story-011 presentation bindings directly. LevelView.bind_level()
## (owned by story 008) does not call them yet; wiring them into level loading
## is left to the level-view / level-load stories.
func _bind_presentation(view: LevelView, level: Dictionary) -> void:
	view.bind_level(level)
	var water := view.get_node("Pond/WaterSurface") as WaterSurfaceView
	assert_object(water).is_not_null()
	water.bind_water(float(level["water_y"]))
	var moon := view.get_node("Moon") as MoonView
	assert_object(moon).is_not_null()
	moon.bind_moon(String(level["moon_type"]), level["moon_pos"] as Vector2, float(level["moon_radius"]))
	await _settle(2)


func _world_rect(sprite: Sprite2D) -> Rect2:
	var xform := sprite.get_global_transform()
	var local := sprite.get_rect()
	var corners: Array[Vector2] = [
		xform * local.position,
		xform * Vector2(local.end.x, local.position.y),
		xform * local.end,
		xform * Vector2(local.position.x, local.end.y),
	]
	var min_p := corners[0]
	var max_p := corners[0]
	for corner: Vector2 in corners:
		min_p = Vector2(minf(min_p.x, corner.x), minf(min_p.y, corner.y))
		max_p = Vector2(maxf(max_p.x, corner.x), maxf(max_p.y, corner.y))
	return Rect2(min_p, max_p - min_p)


func _layer_transforms(view: LevelView) -> Array:
	var result: Array = []
	for layer: Dictionary in BACKGROUND_LAYERS:
		var sprite := view.get_node(layer["node"]) as Sprite2D
		result.append({
			"position": sprite.global_position,
			"scale": sprite.global_scale,
			"rotation": sprite.global_rotation,
			"rect": _world_rect(sprite),
		})
	return result


func _assert_layer_transforms_equal(before: Array, after: Array, label: String) -> void:
	assert_int(after.size()).is_equal(before.size())
	for i in before.size():
		_assert_unchanged(before[i], after[i], "%s layer %d" % [label, i])


## Everything the reskin must leave untouched (AC3): world positions, layer
## rects, water rect, camera pose, moon / judgement circle and pile/shelf rect.
func _geometry_snapshot(view: LevelView) -> Dictionary:
	var background := view.get_node("Background") as Node2D
	var water := view.get_node("Pond/WaterSurface") as WaterSurfaceView
	var moon := view.get_node("Moon") as MoonView
	var body := moon.get_node("Body") as Sprite2D
	var reflection := moon.get_node("Reflection") as Sprite2D
	return {
		"background_position": background.global_position,
		"layers": _layer_transforms(view),
		"water_position": water.global_position,
		"water_rect": water.water_world_rect(),
		"moon_position": moon.position,
		"moon_global": moon.global_position,
		"moon_scale": moon.scale,
		"body_scale": body.scale,
		"reflection_scale": reflection.scale,
		"body_visible": body.visible,
		"reflection_visible": reflection.visible,
		"camera_pose": view.camera_pose(),
		"circle_center": moon.judgement_circle_center_world(),
		"circle_radius": moon.judgement_circle_radius_px(),
		"pile_rect": LevelGeometry.pile_rect(view.water_y),
		"shelf_rect": LevelGeometry.shelf_rect(view.water_y),
	}


## Recursive value comparison with float / vector tolerance.
func _assert_unchanged(before: Variant, after: Variant, label: String) -> void:
	if before is Dictionary:
		var before_dict := before as Dictionary
		var after_dict := after as Dictionary
		assert_int(after_dict.size()).override_failure_message(label).is_equal(before_dict.size())
		for key: Variant in before_dict:
			assert_bool(after_dict.has(key)).override_failure_message(
				"%s missing key %s" % [label, str(key)]
			).is_true()
			_assert_unchanged(before_dict[key], after_dict[key], "%s.%s" % [label, str(key)])
	elif before is Vector2:
		assert_vector(after).override_failure_message(label).is_equal_approx(before, VECTOR_TOLERANCE)
	elif before is Rect2:
		_assert_unchanged((before as Rect2).position, (after as Rect2).position, label + ".position")
		_assert_unchanged((before as Rect2).size, (after as Rect2).size, label + ".size")
	elif before is float:
		assert_float(after).override_failure_message(label).is_equal_approx(before, 0.001)
	else:
		assert_that(after).override_failure_message(label).is_equal(before)
