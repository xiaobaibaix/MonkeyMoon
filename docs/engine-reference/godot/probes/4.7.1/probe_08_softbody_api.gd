extends Node
## Probe 08 — Is there a built-in 2D soft-body API in Godot 4.7.1?
## This is a class/API inventory only. No PBD implementation or performance test.

func _ready() -> void:
	get_tree().create_timer(15.0).timeout.connect(func() -> void: print("[08] WATCHDOG"); get_tree().quit(99))
	print("[08] Engine.version = ", Engine.get_version_info().get("string", ""))
	var classes: PackedStringArray = ClassDB.get_class_list()
	print("[08] ClassDB class count = ", classes.size())
	var soft: Array = []
	var pbd: Array = []
	var spring: Array = []
	for c in classes:
		var lc := String(c).to_lower()
		if lc.contains("soft"):
			soft.append(String(c))
		if lc.contains("pbd"):
			pbd.append(String(c))
		if lc.contains("spring"):
			spring.append(String(c))
	print("[08] classes containing soft = ", soft)
	print("[08] classes containing pbd = ", pbd)
	print("[08] classes containing spring = ", spring)
	print("[08] ClassDB.class_exists(SoftBody2D) = ", ClassDB.class_exists("SoftBody2D"))
	print("[08] ClassDB.class_exists(SoftBody3D) = ", ClassDB.class_exists("SoftBody3D"))
	print("[08] ClassDB.class_exists(SpringBoneSimulator2D) = ", ClassDB.class_exists("SpringBoneSimulator2D"))
	print("[08] ClassDB.class_exists(SpringBoneSimulator3D) = ", ClassDB.class_exists("SpringBoneSimulator3D"))
	var soft2d_methods: Array = []
	var soft3d_methods: Array = []
	# Method-list scan includes inherited methods.
	for m in ClassDB.class_get_method_list("PhysicsServer2D", true):
		if String(m.get("name", "")).to_lower().contains("soft"):
			soft2d_methods.append(String(m.get("name", "")))
	for m in ClassDB.class_get_method_list("PhysicsServer3D", true):
		if String(m.get("name", "")).to_lower().contains("soft"):
			soft3d_methods.append(String(m.get("name", "")))
	print("[08] PhysicsServer2D methods containing soft = ", soft2d_methods)
	print("[08] PhysicsServer3D methods containing soft = ", soft3d_methods)
	print("[08] PhysicsServer2D.class_exists(method) = ", ClassDB.class_has_method("PhysicsServer2D", "soft_body_create"))
	print("[08] PhysicsServer3D.class_exists(method) = ", ClassDB.class_has_method("PhysicsServer3D", "soft_body_create"))
	var ps2_methods: Array = ClassDB.class_get_method_list("PhysicsServer2D", false)
	print("[08] PhysicsServer2D own method count = ", ps2_methods.size())
	# Record only that these APIs exist for 3D; they do not establish 2D soft body support.
	print("[08] NOTE: class list is from the running engine build; a custom pure-GDScript PBD layer is user code (NOT implemented or benchmarked here).")
	print("[08] DONE")
	get_tree().quit(0)
