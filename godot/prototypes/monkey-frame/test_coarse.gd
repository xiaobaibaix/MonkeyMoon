extends SceneTree
func _init():
	for coarse in [false, true]:
		var scene = load("res://prototypes/monkey-frame/frame_main.tscn").instantiate()
		root.add_child(scene)
		await process_frame
		scene.lod_max = 4
		scene.lod_falloff = 2
		scene.coarse_at_anchor = coarse
		scene._rebuild()
		await create_timer(1.2).timeout
		var d = scene.debug_state()
		var r = scene._reaction_y() / maxf(1.0, scene._total_weight())
		print("coarse=%s nodes=%d rods=%d reaction=%.3f lonely=%d interior=%d" % [str(coarse), int(d["nodes"]), int(d["rods"]), r, int(d["lonely_nodes"]), int(d["rods_with_interior_node"])])
		scene.queue_free()
		await process_frame
	quit()
