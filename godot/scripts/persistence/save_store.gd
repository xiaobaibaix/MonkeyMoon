## VERTICAL SLICE - NOT FOR PRODUCTION
## Validation Question: Can a player learn drag -> snap -> load window -> break ->
## restore -> win -> stars in three small levels with only touch intent?
## Date: 2026-12-21

class_name SaveStore
extends RefCounted
## Thin-slice mainline best-results persistence. Only this object writes its file.
## Deliberately smaller than the production #12 save schema: no checksum,
## pending/finalize journal, settings, backups or migrations yet.

const SCHEMA_VERSION := 1

var path: String = "user://monkeymoon_first_playable_save.json"
var data: Dictionary = {"version": SCHEMA_VERSION, "levels": {}}
var last_error: String = ""


func _init(save_path: String = "") -> void:
	if save_path != "":
		path = save_path
	data = _read_document()


func _read_document() -> Dictionary:
	var fresh := {"version": SCHEMA_VERSION, "levels": {}}
	if not FileAccess.file_exists(path):
		return fresh
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return fresh
	var text := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary) or int(parsed.get("version", 0)) != SCHEMA_VERSION:
		return fresh
	if not (parsed.get("levels", null) is Dictionary):
		return fresh
	return {"version": SCHEMA_VERSION, "levels": parsed.levels}


func best_for(level_id: String) -> Dictionary:
	var levels: Dictionary = data.get("levels", {})
	if not levels.has(level_id) or not (levels[level_id] is Dictionary):
		return {}
	return levels[level_id].duplicate(true)


func record_win(record: Dictionary) -> Dictionary:
	var level_id := String(record.get("level_id", ""))
	if level_id == "":
		return {}
	var levels: Dictionary = data["levels"]
	if not levels.has(level_id) or _is_better(record, levels[level_id]):
		levels[level_id] = record.duplicate(true)
		if not _persist():
			return {}
	return levels[level_id].duplicate(true)


func _is_better(candidate: Dictionary, old: Variant) -> bool:
	if not (old is Dictionary) or old.is_empty():
		return true
	var c_stars := int(candidate.get("stars", 0))
	var o_stars := int(old.get("stars", 0))
	if c_stars != o_stars:
		return c_stars > o_stars
	var c_used := int(candidate.get("used", 999))
	var o_used := int(old.get("used", 999))
	if c_used != o_used:
		return c_used < o_used
	var c_time := String(candidate.get("won_at", ""))
	var o_time := String(old.get("won_at", ""))
	if c_time != o_time:
		return c_time < o_time
	return false


func _persist() -> bool:
	last_error = ""
	var abs_path := ProjectSettings.globalize_path(path)
	var dir_path := abs_path.get_base_dir()
	if not DirAccess.dir_exists_absolute(dir_path):
		var mk := DirAccess.make_dir_recursive_absolute(dir_path)
		if mk != OK:
			last_error = "could not create save directory: " + dir_path
			return false
	var tmp_path := abs_path + ".tmp"
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		last_error = "could not open temp save: " + tmp_path
		return false
	f.store_string(JSON.stringify(data, "\t") + "\n")
	f.close()
	var error := DirAccess.rename_absolute(tmp_path, abs_path)
	if error != OK:
		last_error = "could not replace save; error %d" % error
		return false
	return true
