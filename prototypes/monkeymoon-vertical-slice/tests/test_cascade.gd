# VERTICAL SLICE - NOT FOR PRODUCTION
# Validation Question: 多个兄弟节点同窗口越界时，断链必须级联（逐次断），不能断一个、留一个复活。
# Date: 2026-12-11
extends SceneTree

var breaks := 0


func _initialize() -> void:
	var st := TreeState.new()
	st.setup({"roots": [{"x": 250.0, "y": 660.0}], "target_length": 9})
	st.break_happened.connect(func(_i, _r): breaks += 1)
	# 直接构造树：树干普通猴，两条支各“普通猴 + 两只胖猴”，两支都 1.33
	st.nodes = [
		{"kind": "normal", "sick": false, "parent": -1, "x": 250.0, "y": 660.0, "side": 0},
		{"kind": "normal", "sick": false, "parent": 0, "x": 310.0, "y": 600.0, "side": 0},
		{"kind": "fat", "sick": false, "parent": 1, "x": 290.0, "y": 540.0, "side": 0},
		{"kind": "fat", "sick": false, "parent": 1, "x": 330.0, "y": 540.0, "side": 1},
		{"kind": "normal", "sick": false, "parent": 0, "x": 450.0, "y": 600.0, "side": 1},
		{"kind": "fat", "sick": false, "parent": 4, "x": 430.0, "y": 540.0, "side": 0},
		{"kind": "fat", "sick": false, "parent": 4, "x": 470.0, "y": 540.0, "side": 1},
	]
	st.window_state = "counting"
	st.window_left = 0.0
	st.tick(0.01)
	for _k in range(6):
		st.tick(0.3)
	var bad := 0
	for r in st.ratios():
		if float(r["ratio"]) > 1.2:
			bad += 1
	print("breaks=", breaks, " remaining=", st.count_placed(), " bad=", bad)
	if breaks >= 2 and bad == 0:
		print("CASCADE TEST: PASS")
		quit(0)
	else:
		print("CASCADE TEST: FAIL")
		quit(1)
