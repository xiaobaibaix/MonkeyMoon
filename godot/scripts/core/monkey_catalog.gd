class_name MonkeyCatalog
extends RefCounted
## Read-only catalog of the six monkey kinds (GDD `monkey-data-model`, TR-monkey-data-001/002).
## The six MonkeyKind resources under res://data/monkeys/ are loaded once on first use and
## cached. Callers receive the cached read-only resource and must never assign to its fields;
## derived values (max_children, w_eff, C_eff) are computed by callers, never written back.
##
## Usage:
##     var kind: MonkeyKind = MonkeyCatalog.get_kind("normal")  # null when unknown
##     var cap: int = MonkeyCatalog.max_children("twintail")    # 3

const KIND_DIR := "res://data/monkeys"
## The only six ids the catalog accepts, in GDD table order (all_ids() preserves it).
const KIND_IDS: Array[StringName] = [&"normal", &"longtail", &"fat", &"baby", &"twintail", &"spring"]
## Structured error tags pushed through push_error() on lookup/load failures.
const ERROR_UNKNOWN_KIND := "UNKNOWN_KIND"
const ERROR_KIND_LOAD_FAILED := "KIND_LOAD_FAILED"

static var _kinds: Dictionary = {}
static var _loaded := false


static func _ensure_loaded() -> void:
	if _loaded:
		return
	for kind_id in KIND_IDS:
		var path := "%s/%s.tres" % [KIND_DIR, String(kind_id)]
		if not ResourceLoader.exists(path):
			push_error("MonkeyCatalog[%s]: missing kind resource '%s'" % [ERROR_KIND_LOAD_FAILED, path])
			continue
		var resource: Resource = ResourceLoader.load(path)
		if resource == null or not (resource is MonkeyKind):
			push_error("MonkeyCatalog[%s]: '%s' is not a MonkeyKind resource" % [ERROR_KIND_LOAD_FAILED, path])
			continue
		var kind := resource as MonkeyKind
		if kind.id != kind_id:
			push_error("MonkeyCatalog[%s]: '%s' declares id '%s', expected '%s'" % [ERROR_KIND_LOAD_FAILED, path, String(kind.id), String(kind_id)])
			continue
		_kinds[kind_id] = kind
	# Only cache success: a missing/invalid resource is retried on the next call
	# instead of being hidden behind a permanently "loaded" catalog.
	if _kinds.size() == KIND_IDS.size():
		_loaded = true


## True when `kind_id` is one of the six loaded kinds. Unknown ids return false.
static func has_kind(kind_id: String) -> bool:
	_ensure_loaded()
	return _kinds.has(StringName(kind_id))


## Returns the cached read-only MonkeyKind for `kind_id`.
## Unknown ids return null and push a structured UNKNOWN_KIND error; there is no default
## or half-configured fallback object (GDD Edge Cases, architecture 6.2 API boundary).
static func get_kind(kind_id: String) -> MonkeyKind:
	_ensure_loaded()
	var key := StringName(kind_id)
	if _kinds.has(key):
		return _kinds[key]
	push_error("MonkeyCatalog[%s]: unknown kind id '%s'" % [ERROR_UNKNOWN_KIND, kind_id])
	return null


## Fresh Array of the six id strings in GDD table order; mutating it never touches the catalog.
static func all_ids() -> Array:
	_ensure_loaded()
	var ids: Array = []
	for kind_id in _kinds.keys():
		ids.append(String(kind_id))
	return ids


## Fresh typed lookup table for level_json.parse(bytes, kind_db) (ADR-0004).
## Missing kinds are simply absent from the table: parse() reports D10 and
## aborts instead of substituting a default kind.
##
## Usage:
##     var result: Dictionary = LevelJson.parse(bytes, MonkeyCatalog.kind_db())
static func kind_db() -> Dictionary[StringName, MonkeyKind]:
	_ensure_loaded()
	var db: Dictionary[StringName, MonkeyKind] = {}
	for kind_id in KIND_IDS:
		if _kinds.has(kind_id):
			db[kind_id] = _kinds[kind_id]
	return db


## Derived (never stored): hand_anchors + tail_anchors (GDD F7). 0 when the id is unknown.
static func max_children(kind_id: String) -> int:
	var kind := get_kind(kind_id)
	if kind == null:
		return 0
	return kind.hand_anchors + kind.tail_anchors
