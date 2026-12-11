# VERTICAL SLICE - NOT FOR PRODUCTION
# 构图预览：低头看湖的伪俯视（2D 伪透视），只验证构图与倒影可读性，不含玩法逻辑
extends Node2D

const W := 540.0
const H := 960.0
const HORIZON := 300.0
const MOON_POS := Vector2(268.0, 132.0)

var _moon_tex: Texture2D
var _monkey_tex: Texture2D
var _branch_pts: PackedVector2Array = []
var _grips: Array = []
var _monkeys: Array = []
var _t := 0.0

func _ready() -> void:
	scale = Vector2.ONE * (get_viewport_rect().size.x / W)
	_moon_tex = load("res://prototypes/monkeymoon-vertical-slice/assets/moon.svg")
	_monkey_tex = load("res://prototypes/monkeymoon-vertical-slice/assets/monkey.svg")
	_build_branch()
	for i in range(_grips.size()):
		var s := Sprite2D.new()
		s.texture = _monkey_tex
		s.position = _grips[i] + Vector2(0, 58.0 - float(i) * 3.0)
		s.scale = Vector2(1.0 - 0.12 * float(i), 1.0 - 0.12 * float(i))
		s.z_index = 10
		add_child(s)
		_monkeys.append(s)
	queue_redraw()

func _build_branch() -> void:
	# 树枝从岸边（下方）伸向湖心，二次贝塞尔
	var p0 := Vector2(96.0, 902.0)
	var p1 := Vector2(250.0, 606.0)
	var p2 := Vector2(452.0, 432.0)
	for i in range(25):
		var t := float(i) / 24.0
		var a := p0.lerp(p1, t)
		var b := p1.lerp(p2, t)
		_branch_pts.append(a.lerp(b, t))
	for t in [0.42, 0.62, 0.80]:
		var idx := int(round(t * 24.0))
		_grips.append(_branch_pts[idx] + Vector2(0, 6.0))

func _process(delta: float) -> void:
	_t += delta
	for i in range(_monkeys.size()):
		# 挂着的猴子轻微摆，属于构图预览，不是玩法
		_monkeys[i].rotation = sin(_t * 1.5 + float(i) * 0.9) * 0.05
		_monkeys[i].position.x = _grips[i].x + sin(_t * 1.2 + float(i)) * 2.5

func _draw() -> void:
	var sky_top := Color(0.09, 0.12, 0.24)
	var sky_bottom := Color(0.45, 0.55, 0.66)
	for i in range(60):
		var t := float(i) / 59.0
		draw_rect(Rect2(0, t * HORIZON, W, HORIZON / 59.0 + 1.0), sky_top.lerp(sky_bottom, t))
	# 星
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in range(46):
		var p := Vector2(rng.randf_range(0.0, W), rng.randf_range(0.0, HORIZON - 40.0))
		var a := rng.randf_range(0.15, 0.7)
		draw_circle(p, rng.randf_range(0.6, 1.4), Color(0.9, 0.94, 1.0, a))
	# 月亮与月晕
	for i in range(4):
		draw_circle(MOON_POS, 62.0 + float(i) * 16.0, Color(0.95, 0.92, 0.78, 0.045))
	draw_set_transform(MOON_POS, 0.0, Vector2(1.15, 1.15))
	draw_texture(_moon_tex, -_moon_tex.get_size() * 0.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 远岸树影
	var pts := PackedVector2Array([Vector2(0, HORIZON + 2.0)])
	var x := 0.0
	while x < W:
		pts.append(Vector2(x, HORIZON - rng.randf_range(6.0, 46.0)))
		x += rng.randf_range(16.0, 34.0)
	pts.append(Vector2(W, HORIZON + 2.0))
	draw_colored_polygon(pts, Color(0.07, 0.10, 0.12))
	# 湖面
	draw_rect(Rect2(0, HORIZON, W, H - HORIZON), Color(0.16, 0.27, 0.34))
	for i in range(24):
		var t := float(i) / 23.0
		var y := HORIZON + pow(t, 1.7) * (H - HORIZON)
		draw_rect(Rect2(0, y, W, 2.0), Color(0.30, 0.46, 0.52, 0.05 + 0.10 * t))
	# 月光在水面的倒影：垂直翻转 + 压扁，天然只出现在俯视构图里
	var refl_y := HORIZON + 96.0
	draw_set_transform(Vector2(MOON_POS.x, refl_y), 0.0, Vector2(1.0, -0.46))
	draw_texture(_moon_tex, -_moon_tex.get_size() * 0.5, Color(1.0, 1.0, 1.0, 0.62))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in range(10):
		var yy := refl_y + 14.0 + float(i) * 13.0
		var half := 34.0 - float(i) * 2.2
		draw_line(Vector2(MOON_POS.x - half, yy), Vector2(MOON_POS.x + half, yy), Color(0.95, 0.93, 0.80, 0.20))
	# 近岸沙滩
	var shore := PackedVector2Array()
	for i in range(14):
		var sx := float(i) / 13.0 * W
		shore.append(Vector2(sx, 862.0 + sin(sx * 0.02) * 12.0))
	shore.append(Vector2(W, H))
	shore.append(Vector2(0, H))
	draw_colored_polygon(shore, Color(0.16, 0.13, 0.10))
	draw_colored_polygon(PackedVector2Array([Vector2(0, 862.0), Vector2(W, 874.0), Vector2(W, 900.0), Vector2(0, 888.0)]), Color(0.24, 0.19, 0.13, 0.55))
	# 岸树树干
	draw_colored_polygon(PackedVector2Array([
		Vector2(70.0, H), Vector2(152.0, H), Vector2(140.0, 806.0), Vector2(100.0, 800.0)
	]), Color(0.10, 0.08, 0.06))
	# 近景草叶剪影，压住前景
	for i in range(9):
		var bx := 18.0 + float(i) * 13.0
		var tip := Vector2(bx + sin(float(i) * 1.7) * 12.0, 900.0 - 34.0 - float(i % 3) * 20.0)
		draw_line(Vector2(bx, H), tip, Color(0.07, 0.10, 0.08, 0.9), 3.0)
	# 树枝（锥形）
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in range(_branch_pts.size()):
		var p := _branch_pts[i]
		var nxt := _branch_pts[mini(i + 1, _branch_pts.size() - 1)]
		var dir := (nxt - p).normalized()
		var nrm := Vector2(-dir.y, dir.x)
		var w := lerpf(26.0, 5.0, float(i) / 24.0)
		left.append(p + nrm * w)
		right.append(p - nrm * w)
	var branch_poly := PackedVector2Array()
	for p in left:
		branch_poly.append(p)
	for i in range(right.size() - 1, -1, -1):
		branch_poly.append(right[i])
	draw_colored_polygon(branch_poly, Color(0.12, 0.09, 0.07))
	draw_polyline(left, Color(0.22, 0.17, 0.12), 2.0)
	# 挂点小环
	for g in _grips:
		draw_circle(g, 7.0, Color(0.09, 0.07, 0.05))
		draw_arc(g, 7.0, 0.0, TAU, 16, Color(0.45, 0.36, 0.24), 2.0)
