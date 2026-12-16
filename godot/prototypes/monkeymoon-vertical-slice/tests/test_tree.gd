# VERTICAL SLICE - NOT FOR PRODUCTION
# Validation Question: 带“树的两口机位 + 双尾分叉”的承重树，能否在 3 分钟内验证分叉规则？
# Date: 2026-12-11
extends SceneTree

# 运行：godot --headless --path . --script res://prototypes/monkeymoon-vertical-slice/tests/test_tree.gd

var failures: Array[String] = []


func _initialize() -> void:
	_run()


func _check(label: String, cond: bool) -> void:
	if not cond:
		failures.append(label)
		print("  FAIL: ", label)


func _run() -> void:
	var level := {
		"roots": [{"x": 250.0, "y": 660.0}, {"x": 470.0, "y": 660.0}],
		"target_length": 5,
	}
	var st := TreeState.new()
	st.setup(level)
	_check("开局两个机位", st.free_slots().size() == 2)
	_check("根上直接挂双尾", st.try_place("twintail", false, 0) == "ok")
	st.tick(0.5)
	var fork: Array = []
	for s in st.free_slots():
		if int(s["parent"]) == 0:
			fork.append(s)
	_check("双尾分出左右两个槽", fork.size() == 2)
	for s in fork:
		_check("两根尾巴各偏 56px", absf(absf(float(s["x"]) - 250.0) - 56.0) < 0.5)
	_check("左尾放胖猴", st.try_place("fat", false, 0) == "ok")
	st.tick(0.5)
	var fork2: Array = []
	var kid2: Array = []
	for s in st.free_slots():
		if int(s["parent"]) == 0:
			fork2.append(s)
		elif int(s["parent"]) == 1:
			kid2.append(s)
	_check("左尾长出子槽、右尾仍开放", fork2.size() == 1 and kid2.size() == 1)
	_check("右尾放胖猴", st.try_place("fat", false, 0) == "ok")
	st.tick(0.5)
	_check("双尾被两只胖猴压断", st.count_placed() == 0)
	var pv2: Array = st.preview_ratios("normal", false, 0)
	_check("空树预览返回 1 个节点", pv2.size() == 1)
	var st2 := TreeState.new()
	st2.setup(level)
	st2.try_place("twintail", false, 0)
	st2.tick(0.5)
	var pv3: Array = st2.preview_ratios("fat", false, 0)
	_check("双尾预览多出一个节点", pv3.size() == 2)
	if failures.is_empty():
		print("TREE TEST: PASS")
		quit(0)
	else:
		print("TREE TEST: FAIL")
		quit(1)
