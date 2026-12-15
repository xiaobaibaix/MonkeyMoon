extends SceneTree

const SCENE := preload("res://prototypes/monkey-shapes/shapes_board.tscn")

var fails: Array = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene = SCENE.instantiate()
	root.add_child(scene)
	await process_frame
	for i in range(15):
		await physics_frame
	_check("托盘里的块开局不掉", scene.pieces.all(func(p): return p.position.y < 1650.0))
	var p = scene.pieces[0]
	scene._try_pick(p.position + Vector2(0, 40))
	_check("能拾取", scene.dragging == p)
	p.position = Vector2(620, 780)
	scene._try_drop(Vector2(620, 780))
	_check("松手挂上", scene.connections >= 1 and scene.joints.size() >= 1)
	p.rotation = 0.45
	var r0: float = p.rotation
	for i in range(40):
		await physics_frame
	_check("挂上后受重力自由摆", abs(p.rotation) < abs(r0) - 0.02 or abs(p.angular_velocity) > 0.0)
	if fails.is_empty():
		print("SHAPES TEST: PASS")
	else:
		for f in fails:
			print("  FAIL: ", f)
		print("SHAPES TEST: FAIL ", fails)
	quit(0 if fails.is_empty() else 1)


func _check(name: String, ok: bool) -> void:
	if not ok:
		fails.append(name)
