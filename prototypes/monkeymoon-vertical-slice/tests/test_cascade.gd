# VERTICAL SLICE - NOT FOR PRODUCTION
# Validation Question: 同帧多个关节超限时，只从根向下取第一个断点断一次，
# 下方整棵子树一并坠落，不再对更深的关节二次判断。
# Date: 2026-12-11
extends SceneTree


func _initialize() -> void:
	var st := TreeState.new()
	st.setup({"roots": [{"x": 250.0, "y": 660.0}], "target_length": 9})
	var breaks: Array = []
	st.break_happened.connect(func(i, _r): breaks.append(i))
	# 根 1.73、更深关节也各有过载：只断最靠近根的那一刀，下方整条一起落。
	st.nodes = [
		{"kind": "normal", "sick": false, "parent": -1, "x": 250.0, "y": 660.0, "side": 0},
		{"kind": "twintail", "sick": false, "parent": 0, "x": 250.0, "y": 600.0, "side": 0},
		{"kind": "fat", "sick": false, "parent": 1, "x": 250.0, "y": 540.0, "side": 0},
		{"kind": "fat", "sick": false, "parent": 2, "x": 250.0, "y": 480.0, "side": 0},
	]
	st.window_state = "counting"
	st.window_left = 0.0
	st.tick(0.01)
	for _k in range(6):
		st.tick(0.3)
	print("breaks=", breaks, " remaining=", st.count_placed())
	# 只断一次，而且断点是最靠近根的那只
	if breaks.size() == 1 and int(breaks[0]) == 0 and st.count_placed() == 0:
		print("CASCADE TEST: PASS")
		quit(0)
	else:
		print("CASCADE TEST: FAIL")
		quit(1)
