extends Node
## Probe 01 — headless `_physics_process(delta)` cadence, SceneTree.paused, PROCESS_MODE_ALWAYS.
## Run: Godot --headless --path <probe dir> res://probe_01_clock_pause.tscn

const TARGET_FRAMES: int = 24
const PAUSED_FRAMES: int = 16
const UNPAUSED_FRAMES: int = 8

class Counter extends Node:
	var ticks: int = 0

	func _physics_process(_delta: float) -> void:
		ticks += 1

var _deltas: Array[float] = []
var _times_usec: Array[int] = []
var _frames: int = 0
var _idle_process_calls: int = 0
var _measured: bool = false
var _pausable: Counter
var _always: Counter

func _ready() -> void:
	get_tree().create_timer(20.0).timeout.connect(_on_watchdog)
	print("[01] Engine version: ", Engine.get_version_info()["string"])
	print("[01] DisplayServer: ", DisplayServer.get_name())
	print("[01] ProjectSettings physics/common/physics_ticks_per_second = ", ProjectSettings.get_setting("physics/common/physics_ticks_per_second"))
	print("[01] Engine.physics_ticks_per_second = ", Engine.physics_ticks_per_second)
	print("[01] Engine.max_physics_steps_per_frame = ", Engine.max_physics_steps_per_frame)
	print("[01] Engine.physics_jitter_fix = ", Engine.physics_jitter_fix)
	print("[01] Engine.max_fps = ", Engine.max_fps)
	print("[01] root.process_mode = ", process_mode, " (Node.PROCESS_MODE_INHERIT=", Node.PROCESS_MODE_INHERIT, ", PAUSABLE=", Node.PROCESS_MODE_PAUSABLE, ", ALWAYS=", Node.PROCESS_MODE_ALWAYS, ")")
	_pausable = Counter.new()
	_pausable.name = "PausableCounter"
	_pausable.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_pausable)
	_always = Counter.new()
	_always.name = "AlwaysCounter"
	_always.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_always)

func _on_watchdog() -> void:
	print("[01] WATCHDOG timeout — probe did not finish")
	get_tree().quit(99)

func _process(_delta: float) -> void:
	_idle_process_calls += 1

func _physics_process(delta: float) -> void:
	_frames += 1
	_deltas.append(delta)
	_times_usec.append(Time.get_ticks_usec())
	if _frames == TARGET_FRAMES and not _measured:
		_measured = true
		_measure()

func _measure() -> void:
	var mn: float = _deltas[0]
	var mx: float = _deltas[0]
	var total: float = 0.0
	for d in _deltas:
		mn = minf(mn, d)
		mx = maxf(mx, d)
		total += d
	var elapsed_usec: int = _times_usec[TARGET_FRAMES - 1] - _times_usec[0]
	print("[01] measured_physics_frames = ", TARGET_FRAMES)
	print("[01] delta_min = ", "%.9f" % mn, " delta_max = ", "%.9f" % mx, " delta_avg = ", "%.9f" % (total / float(TARGET_FRAMES)))
	print("[01] delta_expected_1_over_120 = ", "%.9f" % (1.0 / 120.0))
	print("[01] wall_elapsed_usec_first_to_last = ", elapsed_usec)
	print("[01] effective_hz_first_to_last = ", "%.3f" % (float(TARGET_FRAMES - 1) / (float(elapsed_usec) / 1000000.0)))
	print("[01] idle_process_calls_in_window = ", _idle_process_calls, " (", "%.2f" % (float(_idle_process_calls) / (float(elapsed_usec) / 1000000.0)), " per second)")

	var p_before: int = _pausable.ticks
	var a_before: int = _always.ticks
	get_tree().paused = true
	print("[01] set paused=true; before: pausable=", p_before, " always=", a_before)
	var pause_start_usec: int = Time.get_ticks_usec()
	for i in PAUSED_FRAMES:
		await get_tree().physics_frame
	var pause_end_usec: int = Time.get_ticks_usec()
	print("[01] while_paused: awaited_physics_frames=", PAUSED_FRAMES, " wall_usec=", pause_end_usec - pause_start_usec,
		" pausable_delta=", _pausable.ticks - p_before, " always_delta=", _always.ticks - a_before)

	get_tree().paused = false
	var p_after: int = _pausable.ticks
	var a_after: int = _always.ticks
	for i in UNPAUSED_FRAMES:
		await get_tree().physics_frame
	print("[01] after_unpause: awaited_physics_frames=", UNPAUSED_FRAMES,
		" pausable_delta=", _pausable.ticks - p_after, " always_delta=", _always.ticks - a_after)
	print("[01] paused_flag_now = ", get_tree().paused)
	print("[01] RESULT clock: delta_min/max/avg above; expected 1/120 at 120 physics ticks per second")
	print("[01] RESULT pause: pausable freezes while PROCESS_MODE_ALWAYS advances; see deltas above")
	print("[01] DONE")
	get_tree().quit(0)
