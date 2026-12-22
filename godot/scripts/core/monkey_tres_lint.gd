class_name MonkeyTresLint
extends RefCounted
## CI-only text lint for `res://data/monkeys/*.tres` required keys
## (GDD `monkey-data-model`, TR-monkey-data-018, ADR-0004 D2).
##
## Godot fills missing `@export` properties with their script defaults when it
## loads a `.tres`, so a missing key cannot be told apart from an explicit
## default at runtime. This lint therefore reads the resource text itself and
## reports every required key absent from the `[resource]` section.
##
## Usage:
##     var issues: Array[String] = MonkeyTresLint.check_text("res://data/monkeys/fat.tres", text)
##     if not issues.is_empty():
##         for issue in issues:
##             printerr("FAIL: " + issue)

## Keys every `MonkeyKind.tres` must set explicitly. `color` and `scene` are
## optional presentation fields and are intentionally not required.
const REQUIRED_KEYS: Array[String] = [
	"id",
	"display_name",
	"weight",
	"capacity",
	"length",
	"hand_anchors",
	"tail_anchors",
	"shear_factor",
]


## Returns one human-readable issue per missing required key, each naming the
## file (`path`) and the key. An empty array means the text passes.
static func check_text(path: String, text: String) -> Array[String]:
	var issues: Array[String] = []
	var present: Dictionary = {}
	var in_resource := false
	var saw_resource := false
	for raw_line in text.split("\n"):
		var line := raw_line.strip_edges()
		if line == "" or line.begins_with(";") or line.begins_with("#"):
			continue
		if line.begins_with("[") and line.ends_with("]"):
			in_resource = line == "[resource]"
			if in_resource:
				saw_resource = true
			continue
		if not in_resource:
			continue
		var equals_at := line.find("=")
		if equals_at < 0:
			continue
		present[line.substr(0, equals_at).strip_edges()] = true
	if not saw_resource:
		issues.append("%s: missing [resource] section" % path)
		return issues
	for key in REQUIRED_KEYS:
		if not present.has(key):
			issues.append("%s: missing key %s" % [path, key])
	return issues
