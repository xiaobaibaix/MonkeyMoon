extends Node
## 静默截图 harness：不抢焦点、几乎不占屏幕，也能把 3D 场景渲染成 PNG。
##
## 原理：Godot 只在进程里有「可见窗口」时才绘制（`can_any_window_draw()`）。
## 所以这里把主窗口缩成 1×1 并置顶（屏幕右下角一个像素点），真正的画面放在
## 540×960 的 SubViewport 里离屏渲染，再从 `SubViewport.get_texture()` 取图。
## 窗口被别的窗口盖住 / 最小化时引擎会暂停绘制，这个 1×1 置顶窗保证它一直可见。
##
## 用法（仓库根目录）：
##   MONKEY_SILENT=1 /Applications/Godot.app/Contents/MacOS/Godot --path godot \
##       res://tools/silent_shot.tscn -- --frames 120 --out /tmp/shot.png
##
## 参数（`--` 之后）：
##   --scene res://src/game3d/monkey_gallery.tscn  要渲染的场景（默认 gallery）
##   --size 540x960                                SubViewport 尺寸
##   --frames 120,240                              截图帧（逗号分隔，可多张）
##   --out /tmp/shot.png                           输出路径；多帧时写成 shot_120.png 这种
##   --eval "scene._pick(...)"                     场景 ready 后执行一段表达式（变量 scene）
##   --eval-frame 30                               --eval 改到第 N 帧执行（默认 ready 时）

const DEFAULT_SCENE := "res://src/game3d/monkey_gallery.tscn"
const DEFAULT_OUT := "/tmp/silent_shot.png"

var vp: SubViewport
var scene: Node
var _frames: Array[int] = [120]
var _out := DEFAULT_OUT
var _eval_src := ""
var _eval_frame := 0
var _frame := 0
var _last := 0
var _quit_at := -1


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var scene_path := DEFAULT_SCENE
	var size := Vector2i(540, 960)
	var i := 0
	while i < args.size():
		var a := args[i]
		var v := args[i + 1] if i + 1 < args.size() else ""
		match a:
			"--scene": scene_path = v; i += 1
			"--size":
				var parts := v.split("x")
				if parts.size() == 2:
					size = Vector2i(int(parts[0]), int(parts[1]))
				i += 1
			"--frames":
				_frames.clear()
				for s in v.split(","):
					if s.strip_edges() != "":
						_frames.append(int(s))
				i += 1
			"--out": _out = v; i += 1
			"--eval": _eval_src = v; i += 1
			"--eval-frame": _eval_frame = int(v); i += 1
		i += 1
	if _frames.is_empty():
		_frames = [120]
	_last = _frames.max()

	vp = SubViewport.new()
	vp.size = size
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	scene = load(scene_path).instantiate()
	vp.add_child(scene)

	# 主窗口 = 1×1 置顶小窗：维持渲染循环，但不占屏幕、不抢键盘焦点
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	DisplayServer.window_set_size(Vector2i(1, 1))
	DisplayServer.window_set_position(DisplayServer.screen_get_size() - Vector2i(2, 2))

	if _eval_src != "" and _eval_frame <= 0:
		_run_eval()
	print("SILENT_SHOT ready scene=", scene_path, " size=", size, " frames=", _frames)


func _process(_d: float) -> void:
	_frame += 1
	if _eval_src != "" and _frame == _eval_frame:
		_run_eval()
	if _frame in _frames:
		_shot(_frame)
	if _frame >= _last:
		get_tree().quit()


func _run_eval() -> void:
	var expr := Expression.new()
	var err := expr.parse(_eval_src, ["scene"])
	if err != OK:
		push_error("--eval 解析失败: " + expr.get_error_text())
		return
	var r = expr.execute([scene])
	if expr.has_execute_failed():
		push_error("--eval 执行失败: " + expr.get_error_text())


func _shot(n: int) -> void:
	var img := vp.get_texture().get_image()
	if img == null:
		push_error("SubViewport 取图失败（帧 %d）" % n)
		return
	var path := _out
	if _frames.size() > 1:
		path = _out.get_basename() + "_%d.png" % n
	img.save_png(path)
	print("SILENT_SHOT saved ", path, " img=", img.get_size(), " frames_drawn=", Engine.get_frames_drawn())
