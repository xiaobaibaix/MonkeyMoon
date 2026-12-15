extends SceneTree

func _init() -> void:
	var scene = load("res://prototypes/monkey-frame/frame_main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await create_timer(1.8).timeout
	var st: Dictionary = scene.debug_state()
	var ok := true
	if absf(st["anchor"].y - (240.0 + (-0.5) * 80.0)) > 14.0:
		ok = false
	if st["weld_gap"] > 6.0:
		ok = false
	if st["bottom"] - st["top"] < 320.0:
		ok = false
	if st["max_stress"] < 0.02 or st["max_stress"] > 3.0:
		ok = false
	print("FRAME TEST: %s %s" % ["PASS" if ok else "FAIL", str(st)])
	quit()
