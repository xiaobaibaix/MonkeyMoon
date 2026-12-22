## VERTICAL SLICE - NOT FOR PRODUCTION
## Validation Question: Can a player learn drag -> snap -> load window -> break ->
## restore -> win -> stars in three small levels with only touch intent?
## Date: 2026-12-21

class_name MoonReach
extends RefCounted
## Pure #9 moon-reach check over free ports of currently mounted nodes.
## The slice does not generate LIFT ports or supporter exclusions.

const REACH_HALF_BODY := 0.5
const REACH_EPS := 0.02


## F1 — reach point of `port`: anchor_grid pushed REACH_HALF_BODY outward along
## the anchor-to-node-centre direction; a degenerate direction falls back to (0, 1).
static func reach_point(port: Dictionary, node: Dictionary) -> Vector2:
	var anchor: Vector2 = port.anchor_grid
	var center: Vector2 = node.position
	var v: Vector2 = anchor - center
	var direction := Vector2(0.0, 1.0)
	if v.length() >= 0.01:
		direction = v.normalized()
	return anchor + direction * REACH_HALF_BODY


## F1/F2/F3 — best free candidate port whose reach point lies inside
## `moon_radius + REACH_EPS`; returns {} when no candidate reaches the moon.
## Deterministic order: -p_reach.y ascending, p_reach.x ascending, port id ascending.
static func find_candidate(level: Dictionary, nodes: Dictionary, free_ports: Array) -> Dictionary:
	var moon_pos: Vector2 = level.moon_pos
	var threshold := float(level.moon_radius) + REACH_EPS
	var best: Dictionary = {}
	for port in free_ports:
		var owner_id := String(port.owner_id)
		if not owner_id.begins_with("mn:"):
			continue
		var node_id := owner_id.substr(3)
		if not nodes.has(node_id):
			continue
		var node: Dictionary = nodes[node_id]
		if not (String(node.get("state", "")) in ["PRE_PLACED", "MOUNTED"]):
			continue
		if String(node.get("position_state", "")) != "Mounted":
			continue
		if not (String(port.type) in ["HAND", "TAIL_A", "TAIL_B"]):
			continue
		var point := reach_point(port, node)
		if point.distance_to(moon_pos) > threshold + 1e-9:
			continue
		var candidate := {
			"node_id": node_id,
			"port_id": String(port.id),
			"point": point,
		}
		if best.is_empty() or _comes_first(candidate, best):
			best = candidate
	return best


## F4 — true when any free candidate reaches the moon, using the same F1/F2
## geometry as `find_candidate`. Pure offline helper for #6: never emits a
## WinEvent and never touches runtime state.
static func can_reach_any(level: Dictionary, nodes: Dictionary, free_ports: Array) -> bool:
	return not find_candidate(level, nodes, free_ports).is_empty()


static func _comes_first(a: Dictionary, b: Dictionary) -> bool:
	# Deterministic #9 order: -p_reach.y ascending, p_reach.x ascending, id ascending.
	var ay := -float(a.point.y)
	var by := -float(b.point.y)
	if absf(ay - by) > 1e-9:
		return ay < by
	if absf(float(a.point.x) - float(b.point.x)) > 1e-9:
		return float(a.point.x) < float(b.point.x)
	return String(a.port_id) < String(b.port_id)
