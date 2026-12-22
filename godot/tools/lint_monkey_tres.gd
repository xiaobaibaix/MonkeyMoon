extends SceneTree
## CI entry point for the MonkeyKind `.tres` required-key text lint.
##
## Usage (from the repository root, after Godot has been installed):
##     godot --headless --path godot -s "$PWD/godot/tools/lint_monkey_tres.gd"
##
## Scans `res://data/monkeys/*.tres`, prints PASS/FAIL per file, and exits 0
## only when every file passes. Exit 1 on any missing key or unreadable file.
## This deliberately does not load the resources: `@export` defaults would hide
## a missing key at runtime (TR-monkey-data-018).

const MONKEY_DIR := "res://data/monkeys"


func _initialize() -> void:
	var dir := DirAccess.open(MONKEY_DIR)
	if dir == null:
		printerr("FAIL: cannot open " + MONKEY_DIR)
		quit(1)
		return
	var paths: Array[String] = []
	for file_name in dir.get_files():
		if file_name.ends_with(".tres"):
			paths.append(MONKEY_DIR + "/" + file_name)
	paths.sort()
	if paths.is_empty():
		printerr("FAIL: no .tres files found under " + MONKEY_DIR)
		quit(1)
		return
	var failures := 0
	for path in paths:
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			printerr("FAIL: %s: cannot read file" % path)
			failures += 1
			continue
		var text := file.get_as_text()
		file.close()
		var issues: Array[String] = preload("res://scripts/core/monkey_tres_lint.gd").check_text(path, text)
		if issues.is_empty():
			print("PASS: " + path)
		else:
			for issue in issues:
				printerr("FAIL: " + issue)
				failures += 1
	print("monkey tres lint: %d file(s), %d failure(s)" % [paths.size(), failures])
	quit(1 if failures > 0 else 0)
