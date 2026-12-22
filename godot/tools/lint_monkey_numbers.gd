extends SceneTree
## CI entry point for the monkey-number whitelist lint (story-011).
##
## Usage (from the repository root, after Godot has been installed):
##     godot --headless --path godot -s "$PWD/godot/tools/lint_monkey_numbers.gd"
##
## Scans the production tree (`res://scripts`, `res://scenes`, `res://data`,
## `res://tools`, `res://src`) and fails when a monkey-semantic number appears
## outside `res://data/monkeys/*.tres` and
## `res://scripts/core/monkey_constants.gd` (TR-monkey-data-003/020).
## Exit 0 only when no issue is reported; exit 1 otherwise.


func _initialize() -> void:
	var result: Dictionary = preload("res://scripts/core/monkey_numbers_lint.gd").check_tree()
	var issues: Array = result.get("issues", [])
	for issue in issues:
		printerr("FAIL: " + String(issue))
	print("monkey numbers lint: %d file(s), %d failure(s)" % [int(result.get("files", 0)), issues.size()])
	quit(1 if issues.size() > 0 else 0)
