class_name CommitResult
extends RefCounted
## `#5.commit_check(...)` 的返回值（TR-mounting-fsm-009；architecture.md §4.5）。
##
## 一旦交给调用方即视为只读快照：`#4`/`#6`/`#9` 只读，不得改写其字段。
## `ok == false` 时 `reason` 才是失败原因；`OVERLOAD_WARN` 时 `ok == true`（允许提交但会超载）。
## `allowed_load`/`load_after` 来自 `#3` 的 `JointEval.c_tenths`/`l_tenths`（单位：十分之一）。

const NONE: StringName = &"NONE"
const NO_PORT: StringName = &"NO_PORT"
const PORT_TAKEN: StringName = &"PORT_TAKEN"
const OVERLOAD_WARN: StringName = &"OVERLOAD_WARN"
const CYCLE: StringName = &"CYCLE"
const NOT_MOUNTED: StringName = &"NOT_MOUNTED"
const PROTECTED: StringName = &"PROTECTED"
const TERMINAL: StringName = &"TERMINAL"

var ok: bool
var reason: StringName
var allowed_load: int
var load_after: int


func _init(
	p_ok: bool = false,
	p_reason: StringName = NONE,
	p_allowed_load: int = 0,
	p_load_after: int = 0
) -> void:
	ok = p_ok
	reason = p_reason
	allowed_load = p_allowed_load
	load_after = p_load_after
