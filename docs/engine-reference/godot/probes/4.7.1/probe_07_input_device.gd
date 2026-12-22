extends Node
## Probe 07 — InputEvent.device defaults and the DEVICE_ID_EMULATION constant in 4.7.1.
## Capability check only: no full input pipeline test.

func _ready() -> void:
	get_tree().create_timer(15.0).timeout.connect(func() -> void: print("[07] WATCHDOG"); get_tree().quit(99))
	print("[07] ProjectSettings input_devices/pointing/emulate_touch_from_mouse = ", ProjectSettings.get_setting("input_devices/pointing/emulate_touch_from_mouse"))
	print("[07] InputEvent.DEVICE_ID_EMULATION = ", InputEvent.DEVICE_ID_EMULATION)
	print("[07] InputEvent.DEVICE_ID_EMULATION = ", InputEvent.DEVICE_ID_EMULATION)
	print("[07] InputEvent.DEVICE_ID_KEYBOARD = ", InputEvent.DEVICE_ID_KEYBOARD)
	print("[07] InputEvent.DEVICE_ID_MOUSE = ", InputEvent.DEVICE_ID_MOUSE)

	var consts: Array = []
	for c in ClassDB.class_get_integer_constant_list("InputEvent"):
		consts.append(c)
	print("[07] InputEvent integer constants = ", consts)

	var classes: Array[String] = ["InputEvent", "InputEventScreenTouch", "InputEventScreenDrag", "InputEventMouseButton", "InputEventMouseMotion", "InputEventKey", "InputEventAction", "InputEventJoypadButton"]
	for cls in classes:
		if not ClassDB.class_exists(cls):
			print("[07] ", cls, ": class does not exist")
			continue
		var e: Object = ClassDB.instantiate(cls)
		if e == null:
			print("[07] ", cls, ": cannot instantiate")
			continue
		var dev: Variant = e.get("device")
		print("[07] ", cls, " default device=", dev, " type=", typeof(dev), " has_property=", e.get("device") != null)
		if e is InputEventScreenTouch:
			print("[07]   ScreenTouch: index=", e.index, " position=", e.position, " pressed=", e.pressed, " as_text=", e.as_text())
		if e is InputEventScreenDrag:
			print("[07]   ScreenDrag: index=", e.index, " position=", e.position, " relative=", e.relative, " as_text=", e.as_text())
		if e is InputEventMouseButton:
			print("[07]   MouseButton: button_index=", e.button_index, " pressed=", e.pressed, " position=", e.position, " as_text=", e.as_text())
		if e is InputEventAction:
			print("[07]   Action: action=", e.action, " pressed=", e.pressed, " as_text=", e.as_text())

	# Setting and reading device back, and as_text output.
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = Vector2(10, 20)
	touch.pressed = true
	print("[07] fresh ScreenTouch device=", touch.device, " as_text=", touch.as_text())
	touch.device = 0
	print("[07] after setting device=0 (legal first device) device=", touch.device, " as_text=", touch.as_text())
	touch.device = 7
	print("[07] after setting device=7 device=", touch.device, " as_text=", touch.as_text())
	touch.device = -1
	print("[07] after setting device=-1 device=", touch.device, " as_text=", touch.as_text())
	var drag := InputEventScreenDrag.new()
	drag.position = Vector2(1, 2)
	drag.relative = Vector2(0.5, 0.5)
	drag.device = 0
	print("[07] ScreenDrag device=0 accepted: ", drag.as_text())
	print("[07] InputEvent.DEVICE_ID_EMULATION as int: ", int(InputEvent.DEVICE_ID_EMULATION))
	print("[07] DONE")
	get_tree().quit(0)