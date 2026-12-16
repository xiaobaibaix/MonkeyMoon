# VERTICAL SLICE - NOT FOR PRODUCTION
# Validation Question: 一次“拖拽→吸附→承重→0.4s 窗口→断链归位→判胜”闭环能否在 3 分钟内跑通？
# Date: 2026-12-11
extends SceneTree

# 运行：godot --headless --path . --script res://prototypes/monkeymoon-vertical-slice/tests/test_solver.gd

var _failures: Array[String] = []


func _initialize() -> void:
	_test_effective_load_basic()
	_test_ratio_bands()
	_test_reject_heavy_chain()
	_test_break_and_restore()
	_test_window_locks()
	if _failures.is_empty():
		print("SLICE TEST: PASS")
		quit(0)
	else:
		print("SLICE TEST: FAIL")
		for f in _failures:
			print("  - ", f)
		quit(1)


func _check(label: String, cond: bool) -> void:
	if not cond:
		_failures.append(label)


func _chain(kinds: Array, xs: Array) -> Array:
	var c: Array = []
	for i in range(kinds.size()):
		c.append({"kind": kinds[i], "x": float(xs[i]), "sick": false})
	return c


func _test_effective_load_basic() -> void:
	var c := _chain(["normal", "normal"], [250.0, 250.0])
	var loads := LoadSolver.effective_loads(c)
	_check("单只普通猴肩线负载=0", is_equal_approx(loads[0], 1.0))
	_check("链尖无下方猴负载=0", is_equal_approx(loads[1], 0.0))


func _test_ratio_bands() -> void:
	_check("ratio 1.0 安全", LoadSolver.band_of(1.0) == "safe")
	_check("ratio 1.1 警告", LoadSolver.band_of(1.1) == "warn")
	_check("ratio 1.5 断链", LoadSolver.band_of(1.5) == "break")


func _test_reject_heavy_chain() -> void:
	var ok := _chain(["normal"], [250.0])
	_check("单只普通猴可提交", not LoadSolver.would_violate(ok))
	var heavy := _chain(["normal", "normal", "fat", "fat"], [250.0, 370.0, 490.0, 610.0])
	_check("三只猴压普通猴会被拒", LoadSolver.would_violate(heavy))


func _test_break_and_restore() -> void:
	var state := ChainState.new()
	state.setup([250.0, 370.0, 490.0, 610.0, 730.0, 850.0])
	# normal C=3.0：一只挂上去安全
	_check("第一只提交 ok", state.try_place("normal", false, 0, 250.0) == "ok")
	state.tick(0.5)
	# 强制构造超载：底层普通猴 5.39 > 1.2×3.0，窗口到点必须断
	state.chain = _chain(["normal", "normal", "fat", "fat"], [250.0, 370.0, 490.0, 610.0])
	state.committed = 4
	state.window_state = "counting"
	state.window_left = 0.01
	state.tick(0.02)
	_check("超载链窗口到点断链", state.chain.size() < 4)


func _test_window_locks() -> void:
	var state := ChainState.new()
	state.setup([250.0, 370.0])
	state.try_place("normal", false, 0, 250.0)
	_check("提交后进入计数", state.window_state == "counting")
	state.tick(0.5)
	_check("窗口到点后锁定", state.window_state == "locked" or state.window_state == "idle")
