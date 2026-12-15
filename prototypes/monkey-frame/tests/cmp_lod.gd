extends SceneTree
func _init():
	for l in [1, 2, 4]:
		var scene = load("res://prototypes/monkey-frame/frame_main.tscn").instantiate()
		root.add_child(scene)
		await process_frame
		scene.lod_max = l
		scene.lod_falloff = 2
		scene._rebuild()
		scene._solve_fem()
		var d = scene.debug_state()
		print("lod=%d nodes=%d rods=%d reaction=%.1f weight=%.1f ratio=%.3f maxF=%.1f" % [l, int(d["nodes"]), int(d["rods"]), scene._reaction_y(), scene._total_weight(), scene._reaction_y() / maxf(1.0, scene._total_weight()), float(d["max_stress"])])
		scene.queue_free()
		await process_frame
	quit()
