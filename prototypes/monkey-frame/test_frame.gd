extends SceneTree

func _init() -> void:
	for cfg in [[2, 2], [4, 2]]:
		var scene = load("res://prototypes/monkey-frame/frame_main.tscn").instantiate()
		root.add_child(scene)
		await process_frame
		scene.lod_max = cfg[0]
		scene.lod_falloff = cfg[1]
		scene._rebuild()
		await create_timer(1.6).timeout
		var st: Dictionary = scene.debug_state()
		var ok := true
		if absf(st["anchor"].y - (300.0 + (-0.5) * 80.0)) > 14.0:
			ok = false
		if st["weld_gap"] > 6.0:
			ok = false
		if st["bottom"] - st["top"] < 300.0:
			ok = false
		if st["max_stress"] < 0.02 or st["max_stress"] > 8.0:
			ok = false
		if st["lonely_nodes"] > 0:
			ok = false
		if st["rods_with_interior_node"] > 0:
			ok = false
		print("FRAME TEST: %s %s" % ["PASS" if ok else "FAIL", str(st)])
		scene.queue_free()
	await process_frame
	quit()
