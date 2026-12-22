## VERTICAL SLICE - NOT FOR PRODUCTION
## Validation Question: Can a player learn drag -> snap -> load window -> break ->
## restore -> win -> stars in three small levels with only touch intent?
## Date: 2026-12-21

class_name LevelJson
extends RefCounted
## Thin-slice level loader. It owns D1 strict JSON, D2 required-key checks,
## simple type checks and the geometry constraints needed by the slice.
## It is NOT the complete production validator from GDD #6.
##
## Runtime parse runs D1-D4 plus D10/D11 (ADR-0004): every pool kind is resolved
## through the caller-supplied kind_db; unknown kinds fail with D10 and non-normal
## sick pieces fail with D11. No default kind is ever substituted.
##
## Usage:
##     var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
##     var result: Dictionary = LevelJson.parse(bytes, MonkeyCatalog.kind_db())

const REQUIRED_TOP := ["id", "act", "index", "title", "branches", "pool", "moon_type", "moon_pos", "moon_radius", "water_y", "par", "optimal"]
const REQUIRED_BRANCH := ["id", "pos", "angle", "length", "grip", "anchor"]
const REQUIRED_POOL := ["kind"]


static func _issue(code: String, message: String, level_id: String = "", field: String = "") -> Dictionary:
	return {
		"ok": false,
		"error": code + ": " + message,
		"issues": [{"code": code, "level_id": level_id, "field": field, "message": message}],
		"level": {},
	}


static func _is_number(value: Variant) -> bool:
	return typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT


static func _is_integer(value: Variant) -> bool:
	return _is_number(value) and float(int(value)) == float(value)


static func _circle_hits_rect(center: Vector2, radius: float, rect: Rect2) -> bool:
	var expanded := rect.grow(radius)
	return expanded.has_point(center)


static func parse(bytes: PackedByteArray, kind_db: Dictionary[StringName, MonkeyKind]) -> Dictionary:
	var text := bytes.get_string_from_utf8()
	var strict: Dictionary = StrictJson.new().parse(text)
	if not strict.get("ok", false):
		return _issue("LEVEL_JSON_STRICT", String(strict.get("error", "invalid JSON")))
	var raw: Variant = strict.value
	if not (raw is Dictionary):
		return _issue("LEVEL_NOT_OBJECT", "top-level JSON value must be an object")
	var data: Dictionary = raw

	# D1 owns schema_version. It is deliberately not in D2's required list.
	if not data.has("schema_version") or not _is_integer(data.schema_version) or int(data.schema_version) != 1:
		return _issue("LEVEL_SCHEMA_VERSION", "schema_version must exist and equal 1")
	var level_id := String(data.id) if data.get("id") is String else ""
	# D2 reads the raw dictionary: required keys are reported per key, never defaulted.
	for key in REQUIRED_TOP:
		if not data.has(key):
			return _issue("LVL_MISSING", "missing field " + key, level_id, key)
	if not (data.branches is Array):
		return _issue("LEVEL_FIELD", "branches must be an array", level_id, "branches")
	for branch_index in range(data.branches.size()):
		var branch: Variant = data.branches[branch_index]
		if not (branch is Dictionary):
			return _issue("LEVEL_FIELD", "branches[] must be objects", level_id, "branches[%d]" % branch_index)
		for key in REQUIRED_BRANCH:
			if not branch.has(key):
				var branch_field := "branches[%d].%s" % [branch_index, key]
				return _issue("LVL_MISSING", "missing field " + branch_field, level_id, branch_field)
	if not (data.pool is Array):
		return _issue("LEVEL_FIELD", "pool must be an array", level_id, "pool")
	for pool_index in range(data.pool.size()):
		var item: Variant = data.pool[pool_index]
		if not (item is Dictionary):
			return _issue("LEVEL_FIELD", "pool[%d] must be an object" % pool_index, level_id, "pool[%d]" % pool_index)
		for key in REQUIRED_POOL:
			if not item.has(key):
				var pool_field := "pool[%d].%s" % [pool_index, key]
				return _issue("LVL_MISSING", "missing field " + pool_field, level_id, pool_field)

	if not (data.id is String) or String(data.id) == "":
		return _issue("LEVEL_FIELD", "id must be a non-empty string")
	if not (data.title is String):
		return _issue("LEVEL_FIELD", "title must be a string")
	if not _is_integer(data.act) or int(data.act) < 1 or int(data.act) > 3:
		return _issue("LEVEL_FIELD", "act must be an integer in 1..3")
	if not _is_integer(data.index) or int(data.index) < 1:
		return _issue("LEVEL_FIELD", "index must be a positive integer")
	if not _is_number(data.water_y):
		return _issue("LEVEL_FIELD", "water_y must be numeric")
	var water_y := float(data.water_y)
	if water_y < -30.0 or water_y > 30.0:
		return _issue("LEVEL_FIELD", "water_y outside supported range")
	if not _is_number(data.moon_radius) or not _is_number(data.par) or not _is_number(data.optimal):
		return _issue("LEVEL_FIELD", "moon_radius, par and optimal must be numeric")
	if not _is_integer(data.optimal) or not _is_integer(data.par):
		return _issue("LEVEL_FIELD", "optimal and par must be integers")
	var moon_radius := float(data.moon_radius)
	if moon_radius < 0.3 or moon_radius > 1.7:
		return _issue("LVL_MOON_SIZE", "moon_radius must be in 0.3..1.7")
	if not (data.moon_type is String) or not (String(data.moon_type) in ["reflection", "water", "real"]):
		return _issue("LEVEL_FIELD", "moon_type must be reflection, water or real")
	if not (data.moon_pos is Array) or data.moon_pos.size() != 2 or not _is_number(data.moon_pos[0]) or not _is_number(data.moon_pos[1]):
		return _issue("LEVEL_FIELD", "moon_pos must be [x, y]")
	var moon_pos := Vector2(float(data.moon_pos[0]), float(data.moon_pos[1]))
	if absf(moon_pos.x) + moon_radius > 4.5:
		return _issue("LVL_MOON_X", "moon circle leaves the horizontal precision band")
	if String(data.moon_type) == "reflection":
		if moon_pos.y > water_y:
			return _issue("LVL_MOON_SIDE", "reflection moon must be at or below the water")
	else:
		if moon_pos.y - moon_radius < water_y:
			return _issue("LVL_MOON_SIDE", "non-reflection moon must be fully above the water")
	if moon_pos.y + moon_radius > water_y + 14.1:
		return _issue("LVL_MOON_HUD", "moon overlaps the top HUD band")
	var pile_rect := Rect2(5.4 - 3.2, water_y - 3.6, 2.8, 3.0)
	var shelf_rect := Rect2(-5.4 + 0.4, water_y - 3.6, 2.8, 3.0)
	if _circle_hits_rect(moon_pos, moon_radius, pile_rect) or _circle_hits_rect(moon_pos, moon_radius, shelf_rect):
		return _issue("LVL_MOON_OVERLAP", "moon circle intersects the pile or shelf rect")
	if not data.has("wind"):
		data["wind"] = 0.0
	if not _is_number(data.wind) or float(data.wind) < 0.0:
		return _issue("LEVEL_FIELD", "wind must be a non-negative number")
	if data.has("env") and not (data.env is Dictionary):
		return _issue("LEVEL_FIELD", "env must be an object")
	if not data.has("env"):
		data["env"] = {}
	if not data.has("teaches"):
		data["teaches"] = []
	if not (data.teaches is Array):
		return _issue("LEVEL_FIELD", "teaches must be an array")
	if not data.has("tutorial"):
		data["tutorial"] = null

	# Branches
	if not (data.branches is Array) or data.branches.size() < 1 or data.branches.size() > 3:
		return _issue("LEVEL_BRANCH_COUNT", "branches must contain 1..3 entries")
	var branches_out: Array = []
	var branch_ids: Dictionary = {}
	for branch in data.branches:
		var bid := String(branch.id)
		if bid == "" or branch_ids.has(bid):
			return _issue("LEVEL_BRANCH_ID", "branch id must be non-empty and unique")
		branch_ids[bid] = true
		if not branch.pos is Array or branch.pos.size() != 2 or not _is_number(branch.pos[0]) or not _is_number(branch.pos[1]):
			return _issue("LEVEL_FIELD", "branches[].pos must be [x, y]")
		if not _is_number(branch.angle) or not _is_number(branch.length) or not _is_number(branch.grip):
			return _issue("LEVEL_FIELD", "branch angle, length and grip must be numeric")
		if float(branch.length) < 0.5 or float(branch.length) > 3.0:
			return _issue("LEVEL_BRANCH_LENGTH", "branch length must be 0.5..3.0")
		var pos := Vector2(float(branch.pos[0]), float(branch.pos[1]))
		if absf(pos.x) > 4.5 or pos.y < water_y + 3.0 or pos.y > water_y + 13.0:
			return _issue("LEVEL_BRANCH_POS", "branch pos is outside its legal band")
		if not (String(branch.anchor) in ["hand", "tail"]):
			return _issue("LEVEL_FIELD", "branch anchor must be hand or tail")
		if float(branch.grip) < 0.0:
			return _issue("LEVEL_FIELD", "branch grip must be >= 0")
		var anchor_grid := pos + Vector2(cos(deg_to_rad(float(branch.angle))), sin(deg_to_rad(float(branch.angle)))) * float(branch.length)
		if anchor_grid.y <= water_y:
			return _issue("LEVEL_BRANCH_ANCHOR", "branch anchor must be above water")
		branches_out.append({
			"id": bid,
			"pos": pos,
			"angle": float(branch.angle),
			"length": float(branch.length),
			"grip": float(branch.grip),
			"anchor": String(branch.anchor),
		})

	# Pool
	if not (data.pool is Array) or data.pool.size() < 1 or data.pool.size() > 9:
		return _issue("LEVEL_POOL_SIZE", "pool must contain 1..9 entries")
	var pool_out: Array = []
	var pool_ids: Dictionary = {}
	for pool_index in range(data.pool.size()):
		var i := pool_index + 1
		var item: Dictionary = data.pool[pool_index]
		if not (item.kind is String):
			return _issue("LEVEL_FIELD", "pool[].kind must be a known monkey kind", level_id, "pool[%d].kind" % pool_index)
		var kind_id := String(item.kind)
		var pid := String(item.get("id", "%s#%d" % [kind_id, i]))
		var kind_key := StringName(kind_id)
		if not kind_db.has(kind_key) or kind_db[kind_key] == null:
			# D10 (ADR-0004): parse-time kind lookup failure, abort without a default.
			return _issue(
				"D10",
				"level.index=%d piece.id=%s: unknown kind '%s'" % [int(data.index), pid, kind_id],
				level_id,
				"pool[%d].kind" % (i - 1)
			)
		var resolved_kind: MonkeyKind = kind_db[kind_key]
		if pid == "" or pool_ids.has(pid):
			return _issue("LEVEL_POOL_ID", "pool id must be non-empty and unique")
		pool_ids[pid] = true
		if item.has("sick") and not (item.sick is bool):
			return _issue("LEVEL_FIELD", "pool[].sick must be a boolean")
		if item.has("decoy") and not (item.decoy is bool):
			return _issue("LEVEL_FIELD", "pool[].decoy must be a boolean")
		var sick := bool(item.get("sick", false))
		var decoy := bool(item.get("decoy", false))
		if sick and resolved_kind.id != &"normal":
			# D11 (ADR-0004): first release allows only normal monkeys to be sick.
			# sick AND decoy on a normal piece is legal (GDD Q6) and must pass.
			return _issue(
				"D11",
				"level.index=%d piece.id=%s: 首版只允许 normal 病态" % [int(data.index), pid],
				level_id,
				"pool[%d].sick" % (i - 1)
			)
		pool_out.append({"id": pid, "kind": kind_id, "sick": sick, "decoy": decoy})

	if int(data.optimal) < 1 or int(data.optimal) > pool_out.size():
		return _issue("LEVEL_OPTIMAL", "optimal must be inside 1..pool_size")
	if int(data.par) < 1:
		return _issue("LEVEL_PAR", "par must be positive")
	if not (data.id is String) or String(data.id) == "":
		return _issue("LEVEL_FIELD", "id must be a non-empty string")

	var level := {
		"schema_version": 1,
		"id": String(data.id),
		"act": int(data.act),
		"index": int(data.index),
		"title": String(data.title),
		"teaches": data.teaches.duplicate(true),
		"branches": branches_out,
		"pool": pool_out,
		"moon_type": String(data.moon_type),
		"moon_pos": moon_pos,
		"moon_radius": moon_radius,
		"water_y": water_y,
		"wind": float(data.wind),
		"env": data.env.duplicate(true),
		"tutorial": data.tutorial.duplicate(true) if data.tutorial is Dictionary else data.tutorial,
		"par": int(data.par),
		"optimal": int(data.optimal),
	}
	return {"ok": true, "error": "", "issues": [], "level": level}


static func load_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return _issue("LEVEL_FILE_MISSING", "file does not exist: " + path)
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return _issue("LEVEL_FILE_OPEN", "could not open: " + path)
	var bytes := f.get_buffer(f.get_length())
	f.close()
	return parse(bytes, MonkeyCatalog.kind_db())
