## VERTICAL SLICE - NOT FOR PRODUCTION
## Validation Question: Can a player learn drag -> snap -> load window -> break ->
## restore -> win -> stars in three small levels with only touch intent?
## Date: 2026-12-21

class_name LevelGeometry
extends RefCounted
## Pure level/port geometry for the thin slice. Data grid has +y up and
## one cell is 100 px. PortType names the four port kinds; the offline slice
## projection only generates the chain ports HAND / TAIL_A / TAIL_B.

const HALF_W := 5.4
## Fixed design baseline in grid cells (10.8 x 19.2 = 9:16). The usable-band
## formulas take the real view height as a parameter and never change this.
const VIEWPORT_GRID := Vector2(10.8, 19.2)
## TR-scene-level-016: the port kinds. HAND / TAIL_A / TAIL_B are chain ports;
## LIFT is a lift-only request target that never enters the hand/tail set.
enum PortType { HAND, TAIL_A, TAIL_B, LIFT }
## The hand/tail chain-port names (LIFT is deliberately absent).
const PORT_TYPES := ["HAND", "TAIL_A", "TAIL_B"]
## TR-scene-level-016: `kind` sentinel a LIFT port accepts to represent a lift
## request. It is not a MonkeyKind id and never becomes a chain edge.
const LIFT_REQUEST := "LIFT"
## F2/F3: the water line stays 3.6 cells above the bottom of the viewport.
const WATER_FROM_BOTTOM := 3.6
## F4: top HUD band height in cells.
const HUD_TOP_CELLS := 1.5
## F4: the playable band starts 0.6 cells above the water line.
const PLAY_BAND_BOTTOM_OFFSET := 0.6
## F4: bottom UI band (monkey mountain, perches, essential buttons), 0-3.0 cells.
const BAND_BOTTOM_UI := 3.0
## TR-scene-level-014: geometry comparisons round to one decimal first, then
## accept a difference up to EPS.
const EPS := 1e-4


## F1: converts a data-grid point (cells, +y up) to Godot world pixels (+y
## down). One cell is 100 px: world = Vector2(grid.x, -grid.y) * 100.
static func to_world_px(grid: Vector2) -> Vector2:
	return Vector2(grid.x, -grid.y) * 100.0


## F1 inverse of [method to_world_px]: Godot world pixels (+y down) back to a
## data-grid point (cells, +y up): grid = Vector2(world.x, -world.y) / 100.
static func to_grid(world_px: Vector2) -> Vector2:
	return Vector2(world_px.x, -world_px.y) / 100.0


## Legacy alias of [method to_world_px], kept so existing call sites load.
static func grid_to_world_px(point: Vector2) -> Vector2:
	return to_world_px(point)


## Legacy alias of [method to_grid], kept so existing call sites load.
static func world_px_to_grid(point_px: Vector2) -> Vector2:
	return to_grid(point_px)


## F2: grid y of the camera centre for a water line and a real view height (in
## cells): cam_y = water_y + view_height / 2.0 - WATER_FROM_BOTTOM. The water
## line then sits exactly WATER_FROM_BOTTOM cells above the viewport bottom,
## independent of the device.
static func camera_center_y(water_y: float, view_height: float) -> float:
	return water_y + view_height / 2.0 - WATER_FROM_BOTTOM


## F3: fixed camera pose for a level. Returns {cam_y, position, zoom} where
## position = to_world_px(Vector2(0, cam_y)) and zoom = Vector2.ONE. The pose
## depends only on the water line and the view height, never on time or input.
static func camera_pose(water_y: float, view_height: float) -> Dictionary:
	var cam_y := camera_center_y(water_y, view_height)
	return {
		"cam_y": cam_y,
		"position": to_world_px(Vector2(0.0, cam_y)),
		"zoom": Vector2.ONE,
	}


## F4: playable vertical band in grid cells for a water line and a real view
## height: usable_bottom = water_y + 0.6, usable_top = water_y + view_height
## - 1.5 - 3.6, band_height = view_height - 5.7. Returns
## {usable_bottom, usable_top, band_height}; VIEWPORT_GRID is not modified.
static func usable_band(water_y: float, view_height: float) -> Dictionary:
	var usable_bottom := water_y + PLAY_BAND_BOTTOM_OFFSET
	var usable_top := water_y + view_height - HUD_TOP_CELLS - WATER_FROM_BOTTOM
	var band_height := view_height - HUD_TOP_CELLS - WATER_FROM_BOTTOM - PLAY_BAND_BOTTOM_OFFSET
	return {
		"usable_bottom": usable_bottom,
		"usable_top": usable_top,
		"band_height": band_height,
	}


## F5: branch grip point in grid cells:
## anchor_pos = pos + Vector2(cos(deg_to_rad(angle)), sin(deg_to_rad(angle)))
## * length. Negative angles (branches pointing left/down) use the same formula.
static func branch_anchor_grid(branch: Dictionary) -> Vector2:
	var pos: Vector2 = _as_vec2(branch.get("pos", Vector2.ZERO))
	var radians := deg_to_rad(float(branch.get("angle", 0.0)))
	return pos + Vector2(cos(radians), sin(radians)) * float(branch.get("length", 0.0))


## TR-scene-level-008: axis-aligned bounding box of a branch in grid cells.
## lo/hi take the per-component min/max of pos and the F5 grip point and pad
## both by 0.1. Geometry QA only: this never emits a validation code.
static func branch_bbox(branch: Dictionary) -> Rect2:
	var pos: Vector2 = _as_vec2(branch.get("pos"))
	var anchor := branch_anchor_grid(branch)
	var lo := Vector2(minf(pos.x, anchor.x), minf(pos.y, anchor.y)) - Vector2(0.1, 0.1)
	var hi := Vector2(maxf(pos.x, anchor.x), maxf(pos.y, anchor.y)) + Vector2(0.1, 0.1)
	return Rect2(lo, hi - lo)


## TR-scene-level-009: bottom-right monkey mountain rect in grid cells, tied to
## HALF_W and the water line. x spans [HALF_W - 3.2, HALF_W - 0.4], height 3.0.
static func pile_rect(water_y: float) -> Rect2:
	return Rect2(HALF_W - 3.2, water_y - 3.6, 2.8, 3.0)


## TR-scene-level-009: bottom-left perch (shelf) rect in grid cells, the
## horizontal mirror of [method pile_rect]. x spans [-HALF_W + 0.4, -HALF_W + 3.2].
static func shelf_rect(water_y: float) -> Rect2:
	return Rect2(-HALF_W + 0.4, water_y - 3.6, 2.8, 3.0)


## TR-scene-level-014: geometry equality. Both sides are rounded to one decimal
## with [method Units.round1] first, then compared with EPS.
static func approx_eq(a: float, b: float) -> bool:
	return absf(Units.round1(a) - Units.round1(b)) <= EPS


## TR-scene-level-014: true when the circle (center, radius) overlaps the rect.
## Uses the closest point on the rect and a strict `< radius` test, so a
## tangent circle does not count and the bounding square is never used.
static func rect_hits_circle(rect: Rect2, center: Vector2, radius: float) -> bool:
	var nearest := center.clamp(rect.position, rect.end)
	return nearest.distance_to(center) < radius


static func _as_vec2(value: Variant) -> Vector2:
	if value is Vector2:
		return value
	if value is Array and value.size() >= 2:
		return Vector2(float(value[0]), float(value[1]))
	return Vector2.ZERO


static func _normal_for_port(port_type: String, owner_id: String) -> Vector2:
	if port_type == "HAND":
		return Vector2(0.0, -1.0)
	if port_type == "TAIL_A":
		if owner_id.begins_with("br:"):
			return Vector2(0.0, -1.0)
		return Vector2(1.0, 0.0)
	if port_type == "TAIL_B":
		return Vector2(-1.0, 0.0)
	return Vector2.ZERO


## TR-scene-level-016: deterministic, globally unique port id:
## `owner_id + ":" + type` (e.g. "br:b1:HAND", "mn:p1:TAIL_A"). `type` is a
## PortType name, or a PortType enum value.
static func port_id(owner_id: String, type: Variant) -> String:
	return owner_id + ":" + _port_type_name(type)


static func _port_type_name(type: Variant) -> String:
	if type is int:
		var name: Variant = PortType.find_key(type)
		return String(name) if name != null else ""
	return String(type)


static func _kind_id(kind: Variant) -> String:
	if kind is MonkeyKind:
		return String(kind.id)
	if kind is String or kind is StringName:
		return String(kind)
	return str(kind)


## TR-scene-level-016: structural accept predicate for a port type. HAND,
## TAIL_A and TAIL_B accept any kind; LIFT accepts only a lift request
## ([constant LIFT_REQUEST]) and never a chain kind. Unknown types accept none.
static func port_accepts(port_type: String, kind: Variant) -> bool:
	if port_type == "LIFT":
		return _kind_id(kind) == LIFT_REQUEST
	return port_type in PORT_TYPES


## Shared predicate behind every port record's `accepts` Callable. `bind()`
## appends its argument after the call-time ones, so the call-time `kind` comes
## first and the bound `port_type` second.
static var _ACCEPTS_PREDICATE: Callable = func(kind: Variant, port_type: String) -> bool:
	return port_accepts(port_type, kind)


## TR-scene-level-016: the `accepts` Callable stored on a port record for
## `port_type`; call it with a kind id, a [MonkeyKind], or [constant LIFT_REQUEST].
## The same port type always yields an equal Callable, so port records compare
## by value.
static func accepts_for(port_type: String) -> Callable:
	return _ACCEPTS_PREDICATE.bind(port_type)


## TR-scene-level-016: reads a port record's `accepts` predicate.
static func accepts(port: Dictionary, kind: Variant) -> bool:
	var predicate: Variant = port.get("accepts", null)
	if predicate is Callable and predicate.is_valid():
		return bool(predicate.call(kind))
	return port_accepts(String(port.get("type", "")), kind)


static func _make_port(owner_id: String, port_type: String, anchor_grid: Vector2) -> Dictionary:
	return {
		"id": port_id(owner_id, port_type),
		"type": port_type,
		"owner_id": owner_id,
		"anchor_pos": to_world_px(anchor_grid),
		"anchor_grid": anchor_grid,
		"normal": _normal_for_port(port_type, owner_id),
		"accepts": accepts_for(port_type),
	}


static func _pool_kind(level: Dictionary, pool_id: String) -> String:
	for item in level.get("pool", []):
		if String(item.get("id", "")) == pool_id:
			return String(item.get("kind", ""))
	return ""


## TR-scene-level-018: offline, pure port projection. Returns every chain port
## ([constant PORT_TYPES]: HAND / TAIL_A / TAIL_B, never LIFT) of the level's
## branches and of the placed monkeys in `placements` (keys "mn:"+pool_id,
## values = monkey centre in data grid). Each record is
## {id, type, owner_id, anchor_pos, anchor_grid, normal, accepts}: `owner_id`
## is the offline string "br:<branch_id>" / "mn:<pool_id>" (never an Object),
## `anchor_pos` is world px, `normal` is a data-grid unit direction and
## `accepts` is the port's `accepts(kind)` Callable. Results are sorted by id,
## independent of placements insertion order. A missing kind/anchor resource
## returns [] (the caller reports UNKNOWN_PORT) instead of estimating
## coordinates. Reads no Node / get_tree(), calls no #5 check, writes no state.
static func ports_at(level: Dictionary, placements: Dictionary) -> Array:
	# Same port generation/IDs as runtime. placements keys are "mn:"+pool_id.
	var ports: Array = []
	for branch in level.get("branches", []):
		var owner_id := "br:" + String(branch.get("id", ""))
		var port_type := "TAIL_A" if String(branch.get("anchor", "hand")) == "tail" else "HAND"
		ports.append(_make_port(owner_id, port_type, branch_anchor_grid(branch)))
	for key in placements.keys():
		var owner_id := String(key)
		if not owner_id.begins_with("mn:"):
			continue
		var pool_id := owner_id.substr(3)
		var kind_id := _pool_kind(level, pool_id)
		if kind_id == "" or not MonkeyCatalog.has_kind(kind_id):
			# F9 / #6: a missing kind or anchor resource yields no ports at all
			# (the caller reports UNKNOWN_PORT) instead of estimated coordinates.
			return []
		var kind: MonkeyKind = MonkeyCatalog.get_kind(kind_id)
		if kind == null:
			return []
		var center: Vector2 = _as_vec2(placements[key])
		var half_length := kind.length * 0.5
		# HAND is the monkey's own outgoing socket: it hangs below the centre.
		ports.append(_make_port(owner_id, "HAND", center + Vector2(0.0, -half_length)))
		if kind.tail_anchors >= 1:
			ports.append(_make_port(owner_id, "TAIL_A", center + Vector2(half_length, 0.0)))
		if kind.tail_anchors >= 2:
			ports.append(_make_port(owner_id, "TAIL_B", center + Vector2(-half_length, 0.0)))
	# Deterministic order (AC-3.4): independent of the placements insertion order.
	ports.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a.id) < String(b.id))
	return ports


static func snap_center(port: Dictionary, child_kind_id: String) -> Vector2:
	var kind: MonkeyKind = MonkeyCatalog.get_kind(child_kind_id)
	if kind == null:
		return Vector2.INF
	return port.get("anchor_grid", Vector2.ZERO) - Vector2(0.0, kind.length * 0.5)


## TR-scene-level-016: chain-legality prefilter, delegated to the port record's
## `accepts`. Only hand/tail ports ([constant PORT_TYPES]) are chain ports, so a
## LIFT port is never legal for a chain attach even with a lift request.
static func is_legal(port: Dictionary, child_kind_id: String) -> bool:
	if not (String(port.get("type", "")) in PORT_TYPES):
		return false
	return accepts(port, child_kind_id)


static func port_by_id(level: Dictionary, placements: Dictionary, port_id: String) -> Dictionary:
	for port in ports_at(level, placements):
		if String(port.get("id", "")) == port_id:
			return port
	return {}


static func _layout_fail(code: String) -> Dictionary:
	return {"ok": false, "error": code, "nodes": {}, "joints": {}}


static func layout_chain(level: Dictionary, edges: Array) -> Dictionary:
	# Pure offline layout (#4 R16 / #6 R5): branch roots + MountEdge
	# {child: "mn:"+pool_id, parent: "mn:"+pool_id | "br:"+branch_id, port: Port.id}.
	# nodes are keyed by "mn:"+pool_id (child centre, data grid); joints are keyed
	# by the same child node id. Edge order never changes the result.
	var known_pool: Dictionary = {}
	for item in level.get("pool", []):
		var pool_id := String(item.get("id", ""))
		if pool_id != "":
			known_pool[pool_id] = true
	var branch_ids: Dictionary = {}
	for branch in level.get("branches", []):
		branch_ids["br:" + String(branch.get("id", ""))] = true
	var seen_children: Dictionary = {}
	var seen_slots: Dictionary = {}
	for edge in edges:
		if not (edge is Dictionary) or not edge.has("child") or not edge.has("parent") or not edge.has("port"):
			return _layout_fail("BAD_EDGE")
		var child := String(edge.child)
		var parent := String(edge.parent)
		var port_id := String(edge.port)
		if not child.begins_with("mn:") or not known_pool.has(child.substr(3)):
			return _layout_fail("BAD_EDGE")
		if seen_children.has(child):
			# Single-parent forest (TR-monkey-data-007): a second parent for the
			# same child would be a DAG and is rejected as a bad edge.
			return _layout_fail("BAD_EDGE")
		seen_children[child] = true
		if parent.begins_with("mn:"):
			if not known_pool.has(parent.substr(3)):
				return _layout_fail("UNKNOWN_PARENT")
		elif not branch_ids.has(parent):
			return _layout_fail("UNKNOWN_PARENT")
		var slot_key := parent + "|" + port_id
		if seen_slots.has(slot_key):
			return _layout_fail("BAD_EDGE")
		seen_slots[slot_key] = true

	var placements: Dictionary = {}
	var nodes: Dictionary = {}
	var joints: Dictionary = {}
	var pending: Array = edges.duplicate()
	while not pending.is_empty():
		# Each round walks the still-pending edges in child-id order and places
		# every child whose parent already existed at the start of the round.
		pending.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return String(a.child) < String(b.child))
		var ready: Array = []
		var waiting: Array = []
		for edge in pending:
			var parent := String(edge.parent)
			if branch_ids.has(parent) or placements.has(parent):
				ready.append(edge)
			else:
				waiting.append(edge)
		if ready.is_empty():
			# No child can be placed any more: the remaining parents form a cycle.
			return _layout_fail("CYCLE")
		var by_id: Dictionary = {}
		for port in ports_at(level, placements):
			by_id[String(port.id)] = port
		for edge in ready:
			var child := String(edge.child)
			var parent := String(edge.parent)
			var port_id := String(edge.port)
			if not by_id.has(port_id) or String(by_id[port_id].owner_id) != parent:
				return _layout_fail("UNKNOWN_PORT")
			var port: Dictionary = by_id[port_id]
			var kind_id := _pool_kind(level, child.substr(3))
			if kind_id == "" or not MonkeyCatalog.has_kind(kind_id):
				return _layout_fail("UNKNOWN_PORT")
			var center := snap_center(port, kind_id)
			placements[child] = center
			nodes[child] = center
			joints[child] = {
				"parent_node": parent,
				"port": port_id,
				"parent_anchor": port.anchor_grid,
				"child_anchor": port.anchor_grid,
			}
		pending = waiting

	var sorted_nodes: Dictionary = {}
	var sorted_joints: Dictionary = {}
	var node_ids: Array = nodes.keys()
	node_ids.sort()
	for node_id in node_ids:
		sorted_nodes[node_id] = nodes[node_id]
		sorted_joints[node_id] = joints[node_id]
	return {"ok": true, "error": "OK", "nodes": sorted_nodes, "joints": sorted_joints}


## TR-scene-level-012: segment-1 branch assertion limits (all inclusive).
const BRANCH_COUNT_MIN := 1
const BRANCH_COUNT_MAX := 3
const BRANCH_X_LIMIT := 4.5
const BRANCH_Y_MIN_OFFSET := 3.0
const BRANCH_Y_MAX_OFFSET := 13.0
const BRANCH_LEN_MIN := 0.5
const BRANCH_LEN_MAX := 3.0
const BRANCH_ANCHORS := ["hand", "tail"]

## TR-scene-level-013: segment-1 moon assertion limits (all inclusive).
const MOON_RADIUS_MIN := 0.3
const MOON_RADIUS_MAX := 1.7
const MOON_X_LIMIT := 4.5
## TR-scene-level-013: GDD moon_type enum. "reflection" sits at or below the
## water line; "real" and "water" share the fully-above-water rule.
const MOON_TYPES := ["reflection", "real", "water"]


## TR-scene-level-011 / -012 / -013 / -015: the single segment-1 geometry
## validation entry. Pure function: reads `level` only, never throws and never
## mutates it. Returns every applicable issue (no first-error short circuit) as
## Dictionaries shaped {code: StringName, level_id: StringName, field: StringName,
## message: String, severity: String} where `code` is a GDD LVL_* code. Branch
## and moon assertion issues use `severity = "error"`; `LVL_CHAIN_BAND` uses
## `severity = "warning"` and never blocks loading. Missing required fields are
## NOT reported here (D1/D2 own LVL_MISSING); a rule whose input is absent is
## simply skipped. Unknown fields are ignored. `viewport_grid` is accepted for
## the #6 caller but every segment-1 assertion uses the fixed VIEWPORT_GRID
## design baseline. Comparisons round both sides with Units.round1 first, then
## allow EPS.
@warning_ignore("unused_parameter")
static func validate_geometry(level: Dictionary, viewport_grid: Vector2 = VIEWPORT_GRID) -> Array:
	var issues: Array = []
	var level_id := StringName(str(level.get("id", "")))
	var has_water := _is_number(level.get("water_y", null))
	var water_y := 0.0
	if has_water:
		water_y = Units.round1(float(level.get("water_y")))

	# --- segment-1 branch assertions (TR-scene-level-011 / -012) -------------
	if level.get("branches") is Array:
		var branches: Array = level.get("branches")
		var count := branches.size()
		if count < BRANCH_COUNT_MIN or count > BRANCH_COUNT_MAX:
			issues.append(_validation_issue(
				&"LVL_BRANCH_COUNT", level_id, &"branches",
				"branches must contain %d..%d entries (got %d)" % [
					BRANCH_COUNT_MIN, BRANCH_COUNT_MAX, count]))
		var seen_ids: Dictionary = {}
		for index in count:
			var raw_branch: Variant = branches[index]
			if not (raw_branch is Dictionary):
				continue
			var branch: Dictionary = raw_branch
			var field_prefix := "branches[%d]" % index
			if branch.has("pos") and _is_vec2_like(branch.get("pos")):
				var pos := _as_vec2(branch.get("pos"))
				var rounded_x := Units.round1(pos.x)
				if absf(rounded_x) > BRANCH_X_LIMIT + EPS:
					issues.append(_validation_issue(
						&"LVL_BRANCH_X", level_id, StringName(field_prefix + ".pos.x"),
						"branch pos.x %.1f exceeds |x| <= %.1f" % [
							rounded_x, BRANCH_X_LIMIT]))
				if has_water:
					var rounded_y := Units.round1(pos.y)
					if rounded_y < water_y + BRANCH_Y_MIN_OFFSET - EPS \
							or rounded_y > water_y + BRANCH_Y_MAX_OFFSET + EPS:
						issues.append(_validation_issue(
							&"LVL_BRANCH_Y", level_id, StringName(field_prefix + ".pos.y"),
							"branch pos.y %.1f must be within [water_y+%.1f, water_y+%.1f] (water_y %.1f)" % [
								rounded_y, BRANCH_Y_MIN_OFFSET, BRANCH_Y_MAX_OFFSET, water_y]))
					if rounded_y <= water_y + EPS:
						issues.append(_validation_issue(
							&"LVL_BRANCH_UNDER_WATER", level_id, StringName(field_prefix + ".pos.y"),
							"branch pos.y %.1f must be above water_y %.1f" % [rounded_y, water_y]))
			if branch.has("length") and _is_number(branch.get("length")):
				var rounded_len := Units.round1(float(branch.get("length")))
				if rounded_len < BRANCH_LEN_MIN - EPS or rounded_len > BRANCH_LEN_MAX + EPS:
					issues.append(_validation_issue(
						&"LVL_BRANCH_LEN", level_id, StringName(field_prefix + ".length"),
						"branch length %.1f must be within [%.1f, %.1f]" % [
							rounded_len, BRANCH_LEN_MIN, BRANCH_LEN_MAX]))
			if branch.has("id"):
				var id_text := str(branch.get("id"))
				if seen_ids.has(id_text):
					issues.append(_validation_issue(
						&"LVL_BRANCH_DUP", level_id, StringName(field_prefix + ".id"),
						"branch id '%s' is duplicated (first at %s)" % [id_text, seen_ids[id_text]]))
				else:
					seen_ids[id_text] = field_prefix + ".id"
			if branch.has("anchor"):
				var anchor_text := str(branch.get("anchor"))
				if not (anchor_text in BRANCH_ANCHORS):
					issues.append(_validation_issue(
						&"LVL_ANCHOR_ENUM", level_id, StringName(field_prefix + ".anchor"),
						"branch anchor '%s' must be one of %s" % [anchor_text, str(BRANCH_ANCHORS)]))

	# --- segment-1 moon assertions (TR-scene-level-013) -----------------------
	# A rule whose input is absent (or the wrong shape) is skipped; missing keys
	# belong to #6 D2, never to this function.
	var has_moon_pos := level.has("moon_pos") and _is_vec2_like(level.get("moon_pos"))
	var moon_pos := Vector2.ZERO
	if has_moon_pos:
		var raw_moon_pos := _as_vec2(level.get("moon_pos"))
		moon_pos = Vector2(Units.round1(raw_moon_pos.x), Units.round1(raw_moon_pos.y))
	var has_moon_radius := _is_number(level.get("moon_radius", null))
	var moon_radius := 0.0
	if has_moon_radius:
		moon_radius = Units.round1(float(level.get("moon_radius")))
	var moon_type := ""
	if level.get("moon_type") is String:
		moon_type = String(level.get("moon_type"))
	if has_moon_radius \
			and (moon_radius < MOON_RADIUS_MIN - EPS or moon_radius > MOON_RADIUS_MAX + EPS):
		issues.append(_validation_issue(
			&"LVL_MOON_RADIUS", level_id, &"moon_radius",
			"moon_radius %.1f must be within [%.1f, %.1f]" % [
				moon_radius, MOON_RADIUS_MIN, MOON_RADIUS_MAX]))
	if has_moon_pos and has_moon_radius:
		var moon_x := absf(moon_pos.x) + moon_radius
		if moon_x > MOON_X_LIMIT + EPS:
			issues.append(_validation_issue(
				&"LVL_MOON_X", level_id, &"moon_pos.x",
				"|moon_pos.x| + moon_radius = %.1f exceeds %.1f" % [moon_x, MOON_X_LIMIT]))
	if has_moon_pos and has_water and moon_type != "":
		if moon_type == "reflection":
			if moon_pos.y > water_y + EPS:
				issues.append(_validation_issue(
					&"LVL_MOON_SIDE", level_id, &"moon_pos.y",
					"reflection moon_pos.y %.1f must be <= water_y %.1f" % [moon_pos.y, water_y]))
		elif moon_type == "real" or moon_type == "water":
			if has_moon_radius and moon_pos.y - moon_radius < water_y - EPS:
				issues.append(_validation_issue(
					&"LVL_MOON_SIDE", level_id, &"moon_pos.y",
					"%s moon must be fully above water: moon_pos.y - moon_radius = %.1f < water_y %.1f" % [
						moon_type, moon_pos.y - moon_radius, water_y]))
		# Any other moon_type is not a GDD enum member and has no LVL_* code in
		# the assertion table (#6 owns the enum failure), so SIDE is skipped.
	if has_moon_pos and has_moon_radius and has_water:
		var top_hud := Rect2(
			-HALF_W, water_y + VIEWPORT_GRID.y - HUD_TOP_CELLS, VIEWPORT_GRID.x, HUD_TOP_CELLS)
		var ui_rects: Array[Rect2] = [pile_rect(water_y), shelf_rect(water_y), top_hud]
		for rect in ui_rects:
			# Closest-point distance, strict `< radius` (never the bounding
			# square, never the whole 3.0-cell bottom band). EPS keeps a tangent
			# circle (distance == radius) legal under the round1 + EPS rule.
			if rect_hits_circle(rect, moon_pos, moon_radius - EPS):
				issues.append(_validation_issue(
					&"LVL_MOON_UI", level_id, &"moon_pos",
					"moon circle (r %.1f) overlaps UI rect %s" % [moon_radius, str(rect)]))
				break

	# --- chain band warning (TR-scene-level-015) ------------------------------
	# Theoretical longest chain = sum of every pool piece's kind length. Pure
	# O(n) sum over the fixed 9:16 baseline band (13.5 cells); reachability
	# search is #6's job and is never run here.
	if level.get("pool") is Array:
		var total_length := 0.0
		for raw_item in level.get("pool"):
			if not (raw_item is Dictionary):
				continue
			var item: Dictionary = raw_item
			var kind: Variant = item.get("kind", null)
			if kind is MonkeyKind:
				total_length += (kind as MonkeyKind).length
			else:
				var kind_id := _kind_id(kind)
				# An unknown/missing kind is #6 D10, not a geometry issue: skip it.
				if MonkeyCatalog.has_kind(kind_id):
					var catalog_kind: MonkeyKind = MonkeyCatalog.get_kind(kind_id)
					if catalog_kind != null:
						total_length += catalog_kind.length
		var band_height: float = usable_band(0.0, VIEWPORT_GRID.y).band_height
		var rounded_total := Units.round1(total_length)
		if rounded_total > band_height + EPS:
			issues.append(_validation_issue(
				&"LVL_CHAIN_BAND", level_id, &"pool",
				"pool theoretical longest chain %.1f exceeds band_height %.1f" % [
					rounded_total, band_height],
				"warning"))
	return issues


static func _validation_issue(
		code: StringName, level_id: StringName, field: StringName, message: String,
		severity: String = "error") -> Dictionary:
	return {
		"code": code,
		"level_id": level_id,
		"field": field,
		"message": message,
		"severity": severity,
	}


static func _is_number(value: Variant) -> bool:
	return value is int or value is float


static func _is_vec2_like(value: Variant) -> bool:
	if value is Vector2:
		return true
	return value is Array and value.size() >= 2 \
		and _is_number(value[0]) and _is_number(value[1])
