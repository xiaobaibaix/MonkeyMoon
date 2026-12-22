class_name LevelView
extends Node2D
## Production composition root for one level.
##
## The node tree (Camera2D, world layers, UILayer and DragLayer) lives in
## [code]res://scenes/level.tscn[/code] so the editor is the single source of
## truth for structure, z order and CanvasLayer numbers. This script only owns
## the read-only level binding, the runtime port projection
## (TR-scene-level-017) and the fixed bottom-anchored camera pose
## (ADR-0007, TR-scene-level-003/005/007). It never builds the level scene
## tree, never changes z order and never owns gameplay state; the only node it
## creates is a data-driven branch-root owner placeholder for [method all_ports]
## (branch ids come from level JSON and #8 has not landed the scene roots yet).
## It also mirrors the
## supported-portrait check onto [code]UI/DeviceMask[/code]
## (TR-scene-level-002/004, ADR-0007): the mask is shown only while the
## viewport aspect is outside 9:16 ... 9:20; blocking input is the future
## controller gate's job, this script only exposes [method is_device_blocked].

## Widest supported portrait ratio: 9:16, the design baseline 10.8 x 19.2 cells
## (w_v / h_v = 0.5625). A wider viewport (4:3, 3:2, landscape) is masked.
const MAX_ASPECT_RATIO := 10.8 / 19.2
## Narrowest supported portrait ratio: 9:20 (10.8 x 24.0 cells). A viewport
## narrower than this is unsupported by SL5 and is masked as well.
const MIN_ASPECT_RATIO := 10.8 / 24.0
## Tolerance for the inclusive aspect-ratio bounds.
const ASPECT_EPSILON := 0.000001
## #4 R13 / #5 R7: the LIFT anchor offset in data-grid cells (+y up) and the
## "higher" criterion step. The formula is owned by #4 R13; this mirror is the
## only value the runtime LIFT port projection uses.
const SUPPORT_MIN_DY := 0.5

## TR-scene-level-010 load-time state machine: [code]PENDING[/code] while the
## level is being parsed / validated, [code]LOADED[/code] once the level is
## bound and the presentation wiring ran, [code]REJECTED[/code] when
## [method LevelGeometry.validate_geometry] reported at least one
## [code]severity == "error"[/code] issue. [code]LOADED[/code] never regresses;
## [code]REJECTED[/code] can only be restarted by [method reload] (an explicit
## manual retry) or a new [LevelView] instance.
enum LoadState { PENDING, LOADED, REJECTED }

## Current load state. Read-only: every transition is owned by
## [method begin_load], [method load_level] and [method reload] in this script.
var load_state: LoadState:
	get:
		return _load_state

var _load_state: LoadState = LoadState.PENDING
## Codes (LVL_*) of the blocking issues that rejected the last load attempt.
## Empty unless [member load_state] is [code]REJECTED[/code].
var _load_error_codes: Array[String] = []

## The level's water line in data-grid cells (+y up). Written at most once
## (by the first [method bind_level] or an explicit first assignment); every
## later write is ignored, so the water line cannot move within a level.
var water_y: float:
	get:
		return _water_y
	set(value):
		if _water_y_locked:
			return
		_water_y = value
		_water_y_locked = true

var _water_y: float = 0.0
var _water_y_locked := false
var _bound := false
var _level: Dictionary = {}
var _layout: Dictionary = {}
var _pose: Dictionary = {}
## Pick registry: MonkeyPickArea RID -> pickable node. Values are plain
## [Node]s (the Foundation template is [MonkeyView]; the future #5 ChainNode
## takes that role without changing this API). Only this script writes it.
var _pick_registry: Dictionary = {}
## Runtime port projection inputs (TR-scene-level-017). They are registered
## read-only view data; [method all_ports] derives fresh port records on every
## call and never writes gameplay state.
var _runtime_monkeys: Array = []
var _runtime_joints: Array = []
## owner_id ("br:<branch_id>") -> lazily created branch-root owner Node2D.
var _branch_roots: Dictionary = {}

## #5.can_support(T) injection point for the LIFT projection. The predicate is
## called with one injected joint Dictionary and returns [code]true[/code] when
## that target joint may currently receive a LIFT port. An absent/invalid
## callable means "no LIFT ports" (the default); the full #5 rule is not
## implemented here.
var can_support: Callable = Callable()

@onready var camera: Camera2D = $Camera2D
@onready var background: Node2D = $Background
@onready var tree: Node2D = $Tree
@onready var pond: Node2D = $Pond
@onready var water_surface: Node2D = $Pond/WaterSurface
@onready var moon: Node2D = $Moon
@onready var chain_layer: Node2D = $ChainLayer
@onready var monkey_layer: Node2D = $MonkeyLayer
@onready var pile: Node2D = $Pile
@onready var shelf: Node2D = $Shelf
@onready var fx: Node2D = $FX
@onready var ui_layer: CanvasLayer = $UILayer
@onready var ui: Control = $UILayer/UI
@onready var device_mask: ColorRect = $UILayer/UI/DeviceMask
@onready var drag_layer: CanvasLayer = $DragLayer
@onready var drag_body: Node2D = $DragLayer/DragBody


func _ready() -> void:
	var viewport := get_viewport()
	if viewport != null and not viewport.size_changed.is_connected(_on_viewport_size_changed):
		viewport.size_changed.connect(_on_viewport_size_changed)
	_apply_device_mask()
	if _bound:
		# The pose may have been requested before the node entered the tree
		# (no viewport yet); apply it now that the real viewport is available.
		_apply_camera()


## Binds the read-only level data to this view.
##
## [param level] is the parsed level dictionary; only [code]water_y[/code] is
## read here, once. [param layout] is the pure [code]layout_chain[/code] result
## kept for the view layer. Re-binding never changes the already recorded
## [member water_y]. Applies the fixed camera pose for the current viewport.
## It also forwards the level-driven presentation binding
## ([method WaterSurfaceView.bind_water] and, when [code]moon_type[/code] /
## [code]moon_pos[/code] / [code]moon_radius[/code] are all present,
## [method MoonView.bind_moon]); missing moon fields keep the scene default.
## This is the low-level binding entry point and never changes
## [member load_state] — the three-state machine is driven only by
## [method begin_load] / [method load_level] / [method reload].
func bind_level(level: Dictionary, layout: Dictionary = {}) -> void:
	_level = level
	_layout = layout
	_prune_branch_roots()
	water_y = float(level.get("water_y", 0.0))
	_bound = true
	_apply_device_mask()
	_apply_camera()
	_apply_level_presentation(level)


## TR-scene-level-010: enters [code]PENDING[/code] as a load attempt starts.
## Idempotent while already [code]PENDING[/code]; ignored once the view is
## [code]LOADED[/code] or [code]REJECTED[/code] (no state regression — a
## rejected level needs [method reload] or a new instance).
func begin_load() -> void:
	if _load_state != LoadState.PENDING:
		return
	_load_error_codes.clear()


## TR-scene-level-010: loads one level through the three-state machine.
##
## Runs [method begin_load], then [method LevelGeometry.validate_geometry].
## Any issue with [code]severity == "error"[/code] moves the state to
## [code]REJECTED[/code]: the level is not bound, no node tree is built and
## [member _level] is left untouched. A warning-only issue set (e.g.
## [code]LVL_CHAIN_BAND[/code]) does not block the load. On success the level
## is bound with [method bind_level] (water line, camera, device mask,
## presentation), the state becomes [code]LOADED[/code] and
## [code]LOADED[/code] is returned.
##
## Terminal-state calls return the current state without side effects:
## [code]LOADED[/code] never regresses or re-validates, and a
## [code]REJECTED[/code] view only restarts through [method reload] or a new
## instance.
func load_level(level: Dictionary, layout: Dictionary = {}) -> LoadState:
	if _load_state == LoadState.LOADED:
		return LoadState.LOADED
	if _load_state == LoadState.REJECTED:
		return LoadState.REJECTED
	begin_load()
	var issues: Array = LevelGeometry.validate_geometry(level)
	var error_codes: Array[String] = []
	for issue in issues:
		if issue is Dictionary and String(issue.get("severity", "")) == "error":
			error_codes.append(String(issue.get("code", "")))
	if not error_codes.is_empty():
		_load_error_codes = error_codes
		_load_state = LoadState.REJECTED
		return _load_state
	bind_level(level, layout)
	_load_state = LoadState.LOADED
	return _load_state


## TR-scene-level-010: the only in-instance restart path. Allowed only from
## [code]REJECTED[/code]: clears the rejected state and its error codes and
## returns to [code]PENDING[/code] so the caller can parse/validate again.
## Ignored for [code]PENDING[/code] and [code]LOADED[/code] (a loaded level
## never rolls back).
func reload() -> void:
	if _load_state != LoadState.REJECTED:
		return
	_load_error_codes.clear()
	_load_state = LoadState.PENDING


## Read-only copy of the blocking issue codes of the last rejected load (empty
## unless [member load_state] is [code]REJECTED[/code]).
func load_error_codes() -> Array[String]:
	var codes: Array[String] = []
	codes.assign(_load_error_codes)
	return codes


## Returns the fixed camera pose for this level and viewport:
## [code]{cam_y: float, position: Vector2, zoom: Vector2}[/code], identical in
## shape to [method LevelGeometry.camera_pose]. The returned dictionary is a
## fresh copy and cannot alter the view.
func camera_pose() -> Dictionary:
	if _pose.is_empty():
		return LevelGeometry.camera_pose(water_y, _view_height_cells())
	return _pose.duplicate(true)


## F4 playable band in data-grid cells for the current water line and viewport
## height: [code]{usable_bottom, usable_top, band_height}[/code]. Recomputed
## from the live viewport, so a viewport size change is reflected immediately.
func usable_band() -> Dictionary:
	return LevelGeometry.usable_band(water_y, _view_height_cells())


## Visible viewport height in grid cells (100 px per cell, F1). Falls back to
## the design baseline 19.2 cells while the node is outside the scene tree.
func view_height_cells() -> float:
	return _view_height_cells()


## Width/height ratio of the live visible viewport ([code]w_v / h_v[/code]).
## Falls back to the 9:16 design baseline while the node is outside the scene
## tree or the viewport has no height yet.
func viewport_aspect_ratio() -> float:
	return _viewport_aspect_ratio()


## Read-only query for the future controller gate: [code]true[/code] while the
## live viewport aspect is outside the supported 9:16 ... 9:20 portrait range
## (wider than 9:16, or narrower than 9:20) and [code]UI/DeviceMask[/code] is
## shown. It never blocks input itself (ADR-0007: modal blocking belongs to the
## controller, the mask is only the presentation layer). An unbound view is
## inert and always reports [code]false[/code] (the mask stays at its scene
## default hidden); [method bind_level] evaluates the live aspect immediately.
func is_device_blocked() -> bool:
	return _bound and not _is_aspect_ratio_supported(_viewport_aspect_ratio())


## TR-scene-level-006: converts a [code]DragBody.position[/code] (px inside
## [code]DragLayer[/code], already through [method CanvasLayer.get_final_transform]
## but before the viewport's canvas/camera transform) to world visual px:
## [code]get_viewport().get_canvas_transform().affine_inverse() *
## DragLayer.get_final_transform() * drag_body_pos[/code].
## Pure read-only O(1) canvas multiplication: never goes through a node's
## screen/global transform and never writes any state. The result
## is in the same world-px space as [method snap_world_target] and
## [code]port.anchor_pos[/code], so a comparison must go through this helper.
## Outside the scene tree (no viewport) or without a DragLayer the conversion
## is the identity, so the helper is safe on an unbound view.
func world_visual(drag_body_pos: Vector2) -> Vector2:
	var viewport := _canvas_viewport()
	if viewport == null:
		return drag_body_pos
	var layer := _drag_layer_node()
	if layer == null:
		return drag_body_pos
	return viewport.get_canvas_transform().affine_inverse() * layer.get_final_transform() * drag_body_pos


## TR-scene-level-006: inverse of [method world_visual] — converts a world-px
## target (e.g. the result of [method snap_world_target]) into the
## [code]DragBody.position[/code] px space of [code]DragLayer[/code]:
## [code]DragLayer.get_final_transform().affine_inverse() *
## get_viewport().get_canvas_transform() * world_target_px[/code].
## Pure read-only O(1); falls back to the identity outside the scene tree or
## without a DragLayer (safe on an unbound view).
func layer_target(world_target_px: Vector2) -> Vector2:
	var viewport := _canvas_viewport()
	if viewport == null:
		return world_target_px
	var layer := _drag_layer_node()
	if layer == null:
		return world_target_px
	return layer.get_final_transform().affine_inverse() * viewport.get_canvas_transform() * world_target_px


## TR-scene-level-006 / GDD #4 F7: the snap target is the child monkey's
## visual centre, [code]snap_pose(port, child_kind)[/code] (the contact point
## P below the centre by L/2), converted to world px:
## [code]port.anchor_pos + Vector2(0, child_kind.length * 50.0)[/code]
## (equivalent to [code]LevelGeometry.to_world_px(snap_pose)[/code]; one data
## cell is 100 px with +y up, so the child centre hangs L/2 cells = L*50 px
## below the anchor in world px). Pure read-only; [param child_kind] is read,
## never modified. A null kind has no length, so the anchor itself is returned.
func snap_world_target(port: Dictionary, child_kind: MonkeyKind) -> Vector2:
	var anchor: Vector2 = port.get("anchor_pos", Vector2.ZERO)
	if child_kind == null:
		return anchor
	return anchor + Vector2(0.0, child_kind.length * 50.0)


## TR-scene-level-019: returns the pickable node registered for [param rid]
## (the RID of a [code]MonkeyPickArea[/code] Area2D), or [code]null[/code]
## when the RID is unknown, came from a previous rebuild/clear, or its node
## was freed. Read-only O(1) lookup: the returned node is the live scene node
## itself, never a copy, and the caller must not free or reparent it through
## this lookup. #4 calls this only after its single [code]intersect_shape[/code]
## hit; this script never queries the physics space.
func chain_node_for_rid(rid: RID) -> Node:
	# Read as Variant first: a freed entry cannot be assigned to a typed Node
	# variable, it has to be rejected through is_instance_valid().
	var value: Variant = _pick_registry.get(rid)
	if value == null or not is_instance_valid(value):
		if _pick_registry.has(rid):
			# The node was freed without unregistering; drop the stale entry
			# so a recycled physics RID can never resolve to it.
			_pick_registry.erase(rid)
		return null
	return value as Node


## Registers one pickable monkey: the RID of [param area] (its scene-placed
## [code]MonkeyPickArea[/code] Area2D) becomes the lookup key for [param node].
## Returns [code]true[/code] when the pair is stored, or [code]false[/code]
## (registry unchanged) when either argument is null or the RID already maps
## to a different live node. Re-registering the same node/area is allowed.
## A new Area2D needs one physics step in the tree before an
## [code]intersect_shape[/code] query can hit it (#4's concern).
func register_pickable(node: Node, area: Area2D) -> bool:
	if node == null or area == null:
		return false
	if not is_instance_valid(node) or not is_instance_valid(area):
		return false
	var rid := area.get_rid()
	var existing: Variant = _pick_registry.get(rid)
	if existing != null and is_instance_valid(existing) and existing != node:
		return false
	_pick_registry[rid] = node
	return true


## Removes the registration of [param area] (no-op for a null or unknown
## area). The node itself is never touched. A freed area cannot be resolved to
## its RID any more; use [method clear_pick_registry] or
## [method rebuild_pick_registry] in that case.
func unregister_pickable(area: Area2D) -> void:
	if area == null or not is_instance_valid(area):
		return
	_pick_registry.erase(area.get_rid())


## Removes every RID registration. Every [method chain_node_for_rid] lookup
## returns [code]null[/code] afterwards until a new registration or rebuild.
func clear_pick_registry() -> void:
	_pick_registry.clear()


## Replaces the whole pick registry for a (re)built set of monkeys. The
## registry is cleared first, so RIDs from a previous build or a level reload
## can never resolve. Each [param monkeys] entry is either a [Node] with a
## direct child named [code]MonkeyPickArea[/code] (an [Area2D], e.g.
## [MonkeyView]) or a [Dictionary] [code]{node: Node, area: Area2D}[/code].
## Entries that do not resolve are skipped; valid entries are registered in
## order. Call this after every add/remove/reload of pickable monkeys
## (TR-scene-level-019: the map must be refreshed when nodes are rebuilt).
func rebuild_pick_registry(monkeys: Array) -> void:
	clear_pick_registry()
	for entry in monkeys:
		var node: Node = null
		var area: Area2D = null
		if entry is Dictionary:
			node = entry.get("node") as Node
			area = entry.get("area") as Area2D
		elif entry is Node:
			node = entry as Node
			area = node.get_node_or_null("MonkeyPickArea") as Area2D
		if node != null and area != null:
			register_pickable(node, area)


## Registers the current runtime monkeys used by [method all_ports]. Each entry
## is a Dictionary [code]{node: Node, pool_id: String, kind_id: String,
## center_grid: Vector2}[/code] where [code]node[/code] is the live owner Node
## (the [MonkeyView] template today, the future #5 ChainNode later),
## [code]center_grid[/code] is the monkey centre in data-grid cells (+y up) and
## [code]kind_id[/code] may be omitted when the level's [code]pool[/code] has
## that [code]pool_id[/code]. Entries are stored as copies; nothing is cached
## or written to the nodes. Call again after a rebuild.
func set_runtime_monkeys(monkeys: Array) -> void:
	_runtime_monkeys.clear()
	for entry in monkeys:
		if entry is Dictionary:
			_runtime_monkeys.append((entry as Dictionary).duplicate())


## Registers the runtime joints whose [code]can_support[/code] result decides
## whether a LIFT port exists. Each entry is a Dictionary
## [code]{child_node: Node, pool_id: String, center_grid: Vector2,
## parent_anchor: Vector2}[/code]: [code]child_node[/code] is the target monkey
## T's owner Node (it becomes the LIFT port [code]owner[/code]),
## [code]center_grid[/code] is T's centre in data-grid cells (+y up; falls back
## to the registered runtime monkey centre, then to [code]child_node.position[/code])
## and [code]parent_anchor[/code] is T's parent anchor in data-grid cells.
## Entries are stored as copies; call again after a rebuild.
func set_runtime_joints(joints: Array) -> void:
	_runtime_joints.clear()
	for entry in joints:
		if entry is Dictionary:
			_runtime_joints.append((entry as Dictionary).duplicate())


## Installs the injectable #5.can_support(T) predicate used for LIFT ports.
## Pass an invalid [Callable] to remove the injection (no LIFT ports).
func set_can_support(predicate: Callable) -> void:
	can_support = predicate


## Explicit "ports changed" entry point for the callers that rebuild after a
## successful lift (new supporter S added). [method all_ports] already derives
## every record from the current runtime monkeys/joints on each call, so this
## simply returns [method all_ports] and never mutates state.
func refresh_ports() -> Array:
	return all_ports()


## TR-scene-level-017: every port of the current scene, including occupied or
## temporarily illegal ones (availability is #5.commit_check's job and is never
## evaluated here). One port per branch (anchor "tail" -> TAIL_A, else HAND),
## plus one HAND per mountable runtime monkey and TAIL_A / TAIL_B according to
## its kind's [code]tail_anchors[/code] (a kind without a tail anchor gets no
## such port). When [member can_support] is injected and true for a joint, one
## [code]PortType.LIFT[/code] record is added for that target joint; LIFT is
## never part of the hand/tail set ([constant LevelGeometry.PORT_TYPES]).
## Each record is [code]{id, type, owner (Node), owner_id, anchor_pos,
## anchor_grid, normal, accepts}[/code] and mirrors [method
## LevelGeometry.ports_at] field for field on the same placement (plus the
## runtime [code]owner[/code] Node). Records are fresh dictionaries sorted by
## id; reads no physics, writes no state.
func all_ports() -> Array:
	var ports: Array = []
	var seen: Dictionary = {}
	for raw_branch in _level.get("branches", []):
		if not (raw_branch is Dictionary):
			continue
		var branch: Dictionary = raw_branch
		var branch_id := String(branch.get("id", ""))
		if branch_id == "":
			continue
		var owner_id := "br:" + branch_id
		var port_type := "TAIL_A" if String(branch.get("anchor", "hand")) == "tail" else "HAND"
		var anchor_grid := LevelGeometry.branch_anchor_grid(branch)
		var branch_root := _ensure_branch_root(branch_id, anchor_grid)
		_append_port(ports, seen, _runtime_port(branch_root, owner_id, port_type, anchor_grid))
	for raw_entry in _runtime_monkeys:
		if not (raw_entry is Dictionary):
			continue
		var entry: Dictionary = raw_entry
		var owner := _entry_node(entry)
		var pool_id := String(entry.get("pool_id", ""))
		if owner == null or pool_id == "":
			continue
		var kind_id := _entry_kind_id(entry, pool_id)
		if kind_id == "" or not MonkeyCatalog.has_kind(kind_id):
			continue
		var kind: MonkeyKind = MonkeyCatalog.get_kind(kind_id)
		if kind == null:
			continue
		var owner_id := "mn:" + pool_id
		var center := _entry_center_grid(entry)
		var half_length := kind.length * 0.5
		_append_port(ports, seen, _runtime_port(
			owner, owner_id, "HAND", center + Vector2(0.0, -half_length)))
		if kind.tail_anchors >= 1:
			_append_port(ports, seen, _runtime_port(
				owner, owner_id, "TAIL_A", center + Vector2(half_length, 0.0)))
		if kind.tail_anchors >= 2:
			_append_port(ports, seen, _runtime_port(
				owner, owner_id, "TAIL_B", center + Vector2(-half_length, 0.0)))
	if can_support.is_valid():
		for raw_joint in _runtime_joints:
			if not (raw_joint is Dictionary):
				continue
			var joint: Dictionary = raw_joint
			if not bool(can_support.call(joint)):
				continue
			var lift_port := _lift_port_for_joint(joint)
			if not lift_port.is_empty():
				_append_port(ports, seen, lift_port)
	ports.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a.get("id", "")) < String(b.get("id", "")))
	return ports


## TR-scene-level-017: structural prefilter only — [code]true[/code] exactly
## when the port's own [code]accepts[/code] predicate accepts the piece's kind
## ([code]piece.kind[/code] for a Dictionary piece, or the kind itself).
## [param parent] is accepted for the GDD signature but never inspected: owner,
## occupancy, capacity and locks belong to #5.commit_check, not here. Pure
## read-only, O(1).
@warning_ignore("unused_parameter")
func can_attach(parent: Node, piece: Variant, port: Dictionary) -> bool:
	return LevelGeometry.accepts(port, _piece_kind(piece))


## Called when [signal Viewport.size_changed] fires: recomputes the camera pose
## (F2/F3), the playable band (F4) and [code]UI/DeviceMask[/code] for the new
## visible viewport. Nothing is polled per frame.
func _on_viewport_size_changed() -> void:
	_apply_device_mask()
	_apply_camera()


func _view_height_cells() -> float:
	if is_inside_tree():
		var viewport := get_viewport()
		if viewport != null:
			return viewport.get_visible_rect().size.y / 100.0
	return LevelGeometry.VIEWPORT_GRID.y


func _viewport_aspect_ratio() -> float:
	if is_inside_tree():
		var viewport := get_viewport()
		if viewport != null:
			var size := viewport.get_visible_rect().size
			if size.y > 0.0:
				return size.x / size.y
	return LevelGeometry.VIEWPORT_GRID.x / LevelGeometry.VIEWPORT_GRID.y


func _is_aspect_ratio_supported(ratio: float) -> bool:
	return ratio >= MIN_ASPECT_RATIO - ASPECT_EPSILON and ratio <= MAX_ASPECT_RATIO + ASPECT_EPSILON


## Shows or hides [code]UI/DeviceMask[/code] for the current aspect ratio. The
## ColorRect stays full-screen with MOUSE_FILTER_STOP (set in the scene); the
## node is never created, reordered or reparented here.
func _apply_device_mask() -> void:
	if not _bound:
		# An unbound view owns no level yet and stays inert at the scene default
		# (hidden); bind_level applies the live aspect once a level exists.
		return
	var mask := _device_mask_node()
	if mask == null:
		return
	mask.visible = not _is_aspect_ratio_supported(_viewport_aspect_ratio())
	mask.mouse_filter = Control.MOUSE_FILTER_STOP


func _device_mask_node() -> ColorRect:
	if device_mask != null:
		return device_mask
	# _apply_device_mask may run before _ready has assigned the @onready
	# reference; the child already exists in the scene.
	return get_node_or_null("UILayer/UI/DeviceMask") as ColorRect


func _apply_camera() -> void:
	if not _bound or not is_inside_tree():
		return
	var cam := _camera_node()
	if cam == null:
		return
	var h_v := _view_height_cells()
	var pose := LevelGeometry.camera_pose(water_y, h_v)
	cam.position = pose["position"]
	cam.zoom = pose["zoom"]
	_pose = pose.duplicate(true)


func _camera_node() -> Camera2D:
	if camera != null:
		return camera
	# bind_level may be called right after instantiate(), before _ready has
	# assigned the @onready reference; the child already exists in the scene.
	return get_node_or_null("Camera2D") as Camera2D


## TR-scene-level-010 AC4: forwards the level-driven presentation binding.
## Water always follows the view's (locked) water line; the moon is bound only
## when all three moon fields exist, otherwise the scene default is kept and
## no error is raised. Scene nodes are never created here.
func _apply_level_presentation(level: Dictionary) -> void:
	var water_view := _water_surface_view()
	if water_view != null:
		water_view.bind_water(water_y)
	if not (level.has("moon_type") and level.has("moon_pos") and level.has("moon_radius")):
		return
	var moon_view := _moon_view()
	if moon_view == null:
		return
	var moon_pos_value: Variant = level.get("moon_pos", null)
	var moon_pos := Vector2.ZERO
	if moon_pos_value is Vector2:
		moon_pos = moon_pos_value
	elif moon_pos_value is Array and (moon_pos_value as Array).size() >= 2:
		moon_pos = Vector2(float(moon_pos_value[0]), float(moon_pos_value[1]))
	else:
		return
	moon_view.bind_moon(
		String(level.get("moon_type", "")), moon_pos, float(level.get("moon_radius", 0.0)))


## Scene-placed WaterSurfaceView; falls back to the node path before _ready has
## assigned the @onready reference (the node already exists in the scene).
func _water_surface_view() -> WaterSurfaceView:
	if water_surface is WaterSurfaceView:
		return water_surface as WaterSurfaceView
	return get_node_or_null("Pond/WaterSurface") as WaterSurfaceView


## Scene-placed MoonView; falls back to the node path before _ready has
## assigned the @onready reference (the node already exists in the scene).
func _moon_view() -> MoonView:
	if moon is MoonView:
		return moon as MoonView
	return get_node_or_null("Moon") as MoonView


## Viewport used by the drag-space helpers; null while outside the scene tree
## (an unbound/freed view) so the helpers fall back to the identity.
func _canvas_viewport() -> Viewport:
	if not is_inside_tree():
		return null
	return get_viewport()


## The scene-placed DragLayer (never created here). Falls back to the node path
## before _ready has assigned the @onready reference; null outside the tree.
func _drag_layer_node() -> CanvasLayer:
	if drag_layer != null:
		return drag_layer
	return get_node_or_null("DragLayer") as CanvasLayer


# ---------------------------------------------------------------------------
# Runtime port projection helpers (TR-scene-level-017)
# ---------------------------------------------------------------------------

## Builds a runtime port record from the shared offline constructor so `id`,
## `type`, `owner_id`, `anchor_pos`, `anchor_grid`, `normal` and `accepts`
## stay byte-for-byte equal to [method LevelGeometry.ports_at]; only the
## runtime `owner` Node is added. LIFT overrides the data-grid `normal` with
## `dir_to_parent` (its owner_id is not a branch, so the offline default would
## be ZERO).
func _runtime_port(
		owner: Node, owner_id: String, port_type: String, anchor_grid: Vector2,
		normal_override: Variant = null) -> Dictionary:
	var port: Dictionary = LevelGeometry._make_port(owner_id, port_type, anchor_grid)
	port["owner"] = owner
	if normal_override != null:
		port["normal"] = normal_override
	return port


func _append_port(ports: Array, seen: Dictionary, port: Dictionary) -> void:
	var port_key := String(port.get("id", ""))
	if port_key == "" or seen.has(port_key):
		return
	seen[port_key] = true
	ports.append(port)


func _entry_node(entry: Dictionary) -> Node:
	var value: Variant = entry.get("node", null)
	if value is Node and is_instance_valid(value):
		return value as Node
	return null


func _entry_center_grid(entry: Dictionary) -> Vector2:
	var value: Variant = entry.get("center_grid", entry.get("center", Vector2.ZERO))
	return _as_grid_vec2(value)


func _entry_kind_id(entry: Dictionary, pool_id: String) -> String:
	var value: Variant = entry.get("kind_id", entry.get("kind", null))
	if value is MonkeyKind:
		return String((value as MonkeyKind).id)
	if value is String or value is StringName:
		var text := String(value)
		if text != "":
			return text
	for item in _level.get("pool", []):
		if item is Dictionary and String((item as Dictionary).get("id", "")) == pool_id:
			var pool_kind: Variant = (item as Dictionary).get("kind", "")
			if pool_kind is MonkeyKind:
				return String((pool_kind as MonkeyKind).id)
			return String(pool_kind)
	return ""


func _runtime_entry_for_pool(pool_id: String) -> Dictionary:
	for raw_entry in _runtime_monkeys:
		if raw_entry is Dictionary and String((raw_entry as Dictionary).get("pool_id", "")) == pool_id:
			return raw_entry
	return {}


## #4 R13: LIFT for one target joint T. Returns {} when the joint has no live
## child owner Node or no pool id. lift_anchor = T.center + (0, SUPPORT_MIN_DY)
## + dir_to_parent * SUPPORT_MIN_DY; anchor_pos = to_world_px(lift_anchor);
## normal = dir_to_parent (data-grid unit vector, ZERO for a zero vector).
func _lift_port_for_joint(joint: Dictionary) -> Dictionary:
	var pool_id := String(joint.get("pool_id", ""))
	var child_value: Variant = joint.get("child_node", null)
	var child_node: Node = null
	if child_value is Node and is_instance_valid(child_value):
		child_node = child_value as Node
	var entry: Dictionary = _runtime_entry_for_pool(pool_id)
	if pool_id == "" and not entry.is_empty():
		pool_id = String(entry.get("pool_id", ""))
	if child_node == null and not entry.is_empty():
		child_node = _entry_node(entry)
	if child_node == null or pool_id == "":
		return {}
	var center := _joint_center_grid(joint, entry, child_node)
	var parent_anchor := _as_grid_vec2(joint.get("parent_anchor", Vector2.ZERO))
	var to_parent := parent_anchor - center
	var dir_to_parent := Vector2.ZERO
	if to_parent.length_squared() > 0.0:
		dir_to_parent = to_parent.normalized()
	var lift_anchor := center + Vector2(0.0, SUPPORT_MIN_DY) + dir_to_parent * SUPPORT_MIN_DY
	return _runtime_port(child_node, "mn:" + pool_id, "LIFT", lift_anchor, dir_to_parent)


func _joint_center_grid(joint: Dictionary, entry: Dictionary, child_node: Node) -> Vector2:
	for key in ["center_grid", "child_node_position"]:
		var value: Variant = joint.get(key, null)
		if value is Vector2 or value is Array:
			return _as_grid_vec2(value)
	if not entry.is_empty():
		var entry_value: Variant = entry.get("center_grid", entry.get("center", null))
		if entry_value is Vector2 or entry_value is Array:
			return _as_grid_vec2(entry_value)
	# Minimal runtime owner nodes carry the data-grid centre in position until
	# the full #5 ChainNode exists.
	return child_node.position


func _as_grid_vec2(value: Variant) -> Vector2:
	if value is Vector2:
		return value
	if value is Array and value.size() >= 2:
		return Vector2(float(value[0]), float(value[1]))
	return Vector2.ZERO


func _piece_kind(piece: Variant) -> Variant:
	if piece is Dictionary:
		return (piece as Dictionary).get("kind", null)
	return piece


## Lazily provides the owner Node for one branch root. The branch root scene
## nodes land in #8/level.tscn later; until then the branch ids (and therefore
## the owner set) come from level JSON, so this minimal Node2D is the one
## data-driven runtime exception. It lives under the scene's Tree layer at the
## branch grip point in world px.
func _ensure_branch_root(branch_id: String, anchor_grid: Vector2) -> Node2D:
	var owner_id := "br:" + branch_id
	var existing: Variant = _branch_roots.get(owner_id)
	if existing is Node and is_instance_valid(existing):
		return existing as Node2D
	var root := Node2D.new()
	root.name = "BranchRoot_" + branch_id
	root.position = LevelGeometry.to_world_px(anchor_grid)
	root.set_meta("owner_id", owner_id)
	var parent: Node = _tree_node()
	if parent != null:
		parent.add_child(root)
	else:
		add_child(root)
	_branch_roots[owner_id] = root
	return root


func _tree_node() -> Node:
	if tree != null:
		return tree
	return get_node_or_null("Tree")


## Drops cached branch-root placeholders that do not belong to the newly bound
## level's branches (a rebind must not keep owners from a previous level).
func _prune_branch_roots() -> void:
	var branch_ids: Dictionary = {}
	for raw_branch in _level.get("branches", []):
		if raw_branch is Dictionary:
			branch_ids["br:" + String((raw_branch as Dictionary).get("id", ""))] = true
	for owner_id in _branch_roots.keys():
		if branch_ids.has(owner_id):
			continue
		var root: Variant = _branch_roots[owner_id]
		_branch_roots.erase(owner_id)
		if root is Node and is_instance_valid(root):
			(root as Node).queue_free()
