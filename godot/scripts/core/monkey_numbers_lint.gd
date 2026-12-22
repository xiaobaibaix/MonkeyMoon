class_name MonkeyNumbersLint
extends RefCounted
## CI-only whitelist lint for hardcoded monkey numbers
## (GDD `monkey-data-model`, TR-monkey-data-003/020, ADR-0002, story-011).
##
## Monkey balance values have exactly two homes:
##   * `res://data/monkeys/*.tres` — the six `MonkeyKind` resources;
##   * `res://scripts/core/monkey_constants.gd` — the shared constant table.
## Every other production file in `res://` must read them from there. A file
## outside the whitelist that assigns a monkey-semantic field/constant
## (`capacity`, `weight`, `shear_factor`, `SICK_C`, `SICK_W`, `BETA`, ...) a
## numeric literal, or does arithmetic between one and a numeric literal, FAILs
## with `file:line: token`.
##
## The lint is deliberately context-aware. A bare token scan for `0.6`, `0.25`,
## `0.4`, ... would flag `Color(0.67, 0.6, 0.25)`, `Vector2`/`Rect2` geometry,
## animation constants (`SNAP_ENTER := 0.6`), window constants (`WINDOW_MIN :=
## 1.2`) and many other unrelated same-valued numbers. Only monkey-data contexts
## are inspected; comments and non-key string literals are ignored. `@export`
## defaults in the `MonkeyKind` type definition are schema defaults, never data
## (GDD: "@export 默认值不可用作判据").
##
## Usage:
##     var issues: Array[String] = MonkeyNumbersLint.check_text("res://scripts/x.gd", text)
##     var result: Dictionary = MonkeyNumbersLint.check_tree()  # {"files": N, "issues": [...]}

const WHITELIST_DIR := "res://data/monkeys"
const WHITELIST_CONSTANTS_SCRIPT := "res://scripts/core/monkey_constants.gd"
## Production runtime tree scanned by the CLI. `res://tests`, `res://addons`,
## `res://prototypes` and `res://reports` are not shipped game code.
const SCAN_ROOTS: Array[String] = ["res://scripts", "res://scenes", "res://data", "res://tools", "res://src"]
const SCAN_EXTENSIONS: Array[String] = [".gd", ".tres", ".tscn", ".json"]
## The type definition owns the schema's `@export` defaults (0.0 / 1.0); those
## are not balance data. Every other file must not declare them.
const SCHEMA_DEFAULTS_FILE := "res://scripts/core/monkey_kind.gd"
## Field / constant names that unambiguously identify monkey balance data.
const SEMANTIC_NAMES: Array[String] = [
	"capacity",
	"weight",
	"shear_factor",
	"beta",
	"sick_c",
	"sick_w",
	"wind_mult",
	"lift_share",
	"fear_duration_s",
]
## A declaration such as `FAT_CAPACITY`, `SICK_C` or `LIFT_SHARE` is
## monkey-semantic even when it is not an exact `SEMANTIC_NAMES` entry. These
## fragments are specific enough to skip unrelated game rules whose names
## merely start with `sick` (e.g. level-validation `SICK_MAX_PER_LEVEL := 3`,
## `sick_count := 0` — not monkey balance numbers).
const SEMANTIC_KEYWORDS: Array[String] = [
	"sick_c",
	"sick_w",
	"beta",
	"wind_mult",
	"lift_share",
	"capacity",
	"weight",
	"shear",
	"fear_duration",
]

static var _assign_re: RegEx
static var _decl_re: RegEx
static var _adj_after_re: RegEx
static var _adj_before_re: RegEx
static var _semantic_name_re: RegEx


## True when `path` is one of the two places allowed to carry monkey numbers.
static func is_whitelisted(path: String) -> bool:
	if path == WHITELIST_CONSTANTS_SCRIPT:
		return true
	return path.begins_with(WHITELIST_DIR + "/") and path.ends_with(".tres")


## Returns one human-readable issue per offending literal, each naming the file,
## the 1-based line and the numeric token. Empty means the text passes.
static func check_text(path: String, text: String) -> Array[String]:
	var issues: Array[String] = []
	if is_whitelisted(path):
		return issues
	_ensure_regex()
	var lines := text.split("\n")
	for idx in lines.size():
		var line_no := idx + 1
		var raw := lines[idx]
		var code := _strip_comment(raw)
		if code.strip_edges() == "":
			continue
		if path == SCHEMA_DEFAULTS_FILE and code.strip_edges().begins_with("@export"):
			continue
		var masked := _mask_non_key_strings(code)
		var seen: Dictionary = {}
		_scan_assignments(path, line_no, masked, raw, issues, seen)
		_scan_declarations(path, line_no, masked, raw, issues, seen)
		_scan_adjacency(path, line_no, masked, raw, issues, seen)
	return issues


## Walks the production tree and lints every `.gd`/`.tres`/`.tscn`/`.json` file
## outside the whitelist. Returns `{"files": int, "issues": Array[String]}`.
static func check_tree() -> Dictionary:
	var files: Array[String] = []
	for scan_root in SCAN_ROOTS:
		_collect_files(scan_root, files)
	files.sort()
	var issues: Array[String] = []
	for path in files:
		if is_whitelisted(path):
			continue
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			issues.append("%s: cannot read file" % path)
			continue
		var text := file.get_as_text()
		file.close()
		issues.append_array(check_text(path, text))
	return {"files": files.size(), "issues": issues}


static func _collect_files(dir_path: String, out: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if entry.begins_with("."):
			entry = dir.get_next()
			continue
		var full := dir_path.path_join(entry)
		if dir.current_is_dir():
			_collect_files(full, out)
		else:
			for ext in SCAN_EXTENSIONS:
				if entry.ends_with(ext):
					out.append(full)
					break
		entry = dir.get_next()
	dir.list_dir_end()


static func _ensure_regex() -> void:
	if _assign_re != null:
		return
	var names := "|".join(SEMANTIC_NAMES)
	# `capacity = 4.0`, `"capacity": 4.0`, `kind.capacity = 5.0`,
	# `capacity: float = 4.0`, `const SICK_C := 0.67`, `beta = 0.25`.
	_assign_re = RegEx.new()
	_assign_re.compile(
		"(?i)(?:^|[^\\w])(" + names + ")['\"]?\\s*(?::\\s*[A-Za-z_][\\w\\[\\]]*\\s*)?(?::=|=|:)\\s*([+-]?\\d+(?:\\.\\d+)?)\\b"
	)
	# `const FAT_CAPACITY := 4.0` / `var sick_scale := 0.67`: the name carries
	# monkey semantics, so a numeric literal initializer is hardcoding.
	_decl_re = RegEx.new()
	_decl_re.compile(
		"^\\s*(?:const|static\\s+var|var)\\s+([A-Za-z_]\\w*)\\s*(?::[^=]*)?(?::=|=)\\s*([+-]?\\d+(?:\\.\\d+)?)\\b"
	)
	# `kind.capacity * 0.67`, `0.6 * kind.weight`, `child.shear_factor / 0.25`.
	_adj_after_re = RegEx.new()
	_adj_after_re.compile(
		"(?i)\\b(" + names + ")\\s*[\\*\\/+\\-]\\s*([+-]?\\d+(?:\\.\\d+)?)\\b"
	)
	_adj_before_re = RegEx.new()
	_adj_before_re.compile(
		"(?i)([+-]?\\d+(?:\\.\\d+)?)\\s*[\\*\\/+\\-]\\s*(?:" + names + ")\\b"
	)
	# Whole snake_case segments only: `SICK_C` / `FAT_CAPACITY` match, while
	# `sick_count` (a counter) and `SICK_MAX_PER_LEVEL` (a level rule) do not.
	_semantic_name_re = RegEx.new()
	_semantic_name_re.compile(
		"(?:^|_)(?:" + "|".join(SEMANTIC_KEYWORDS) + ")(?=_|$)"
	)


static func _scan_assignments(path: String, line_no: int, masked: String, raw: String, issues: Array[String], seen: Dictionary) -> void:
	for m in _assign_re.search_all(masked):
		_report(path, line_no, m.get_string(2), m.get_start(2), raw, issues, seen)


static func _scan_declarations(path: String, line_no: int, masked: String, raw: String, issues: Array[String], seen: Dictionary) -> void:
	for m in _decl_re.search_all(masked):
		var lower := m.get_string(1).to_lower()
		if _semantic_name_re.search(lower) == null:
			continue
		_report(path, line_no, m.get_string(2), m.get_start(2), raw, issues, seen)


static func _scan_adjacency(path: String, line_no: int, masked: String, raw: String, issues: Array[String], seen: Dictionary) -> void:
	for m in _adj_after_re.search_all(masked):
		_report(path, line_no, m.get_string(2), m.get_start(2), raw, issues, seen)
	for m in _adj_before_re.search_all(masked):
		_report(path, line_no, m.get_string(1), m.get_start(1), raw, issues, seen)


static func _report(path: String, line_no: int, token: String, token_start: int, raw: String, issues: Array[String], seen: Dictionary) -> void:
	if seen.has(token_start):
		return
	seen[token_start] = true
	var snippet := raw.strip_edges()
	if snippet.length() > 120:
		snippet = snippet.substr(0, 120)
	issues.append("%s:%d: monkey number '%s' outside whitelist: %s" % [path, line_no, token, snippet])


## Drops a trailing `# ...` comment that is outside a string literal.
static func _strip_comment(line: String) -> String:
	var out := ""
	var quote := ""
	var i := 0
	while i < line.length():
		var ch := line[i]
		if quote != "":
			out += ch
			if ch == "\\" and i + 1 < line.length():
				out += line[i + 1]
				i += 1
			elif ch == quote:
				quote = ""
		else:
			if ch == "#":
				break
			if ch == "\"" or ch == "'":
				quote = ch
			out += ch
		i += 1
	return out


## Blanks string contents so `print("capacity = 4.0")` is not mistaken for an
## assignment, while keeping dict keys such as `"capacity": 4.0` visible.
static func _mask_non_key_strings(line: String) -> String:
	var out := ""
	var i := 0
	while i < line.length():
		var ch := line[i]
		if ch == "\"" or ch == "'":
			var j := i + 1
			while j < line.length():
				if line[j] == "\\":
					j += 2
					continue
				if line[j] == ch:
					break
				j += 1
			var content := line.substr(i + 1, j - i - 1)
			var rest := ""
			if j + 1 <= line.length():
				rest = line.substr(mini(j + 1, line.length())).strip_edges()
			var is_key := SEMANTIC_NAMES.has(content.to_lower()) and rest.begins_with(":")
			if is_key:
				out += line.substr(i, j - i + 1)
			else:
				out += ch
				for k in range(i + 1, j):
					out += " "
				if j < line.length():
					out += ch
			i = j + 1
		else:
			out += ch
			i += 1
	return out
