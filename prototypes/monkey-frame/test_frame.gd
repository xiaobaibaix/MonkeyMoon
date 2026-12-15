extends SceneTree

func _init() -> void:
	var scene = load("res://prototypes/monkey-frame/frame_main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await create_timer(1.6).timeout
	var st: Dictionary = scene.debug_state()
	var ok := true
	# 吊耳被轴承固定：应接近树枝高度
	if absf(st["anchor"].y - (240.0 + (-0.5) * 80.0)) > 14.0:
		ok = false
	# 框架应有下垂（底部比顶部低超过 T 形本身高度)
	if st["bottom"] - st["top"] < 150.0 or st["bottom"] - st["top"] > 420.0:
		ok = false
	# 必须有杆受力
	if st["max_stress"] < 0.02 or st["max_stress"] > 3.0:
		ok = false
	if absf(st["bottom"]) > 2000.0:
		ok = false
	print("FRAME TEST: %s %s" % ["PASS" if ok else "FAIL", str(st)])
	quit()
