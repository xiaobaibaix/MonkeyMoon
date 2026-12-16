# VERTICAL SLICE - NOT FOR PRODUCTION
# 构图预览：左侧大树 + 横向大枝 + 低头看湖（只画水面倒影，不画高空真月）
# 只验证构图与倒影可读性，不含玩法逻辑
extends Node2D

const W := 540.0
const H := 960.0
const HORIZON := 296.0
const REFLECT_POS := Vector2(432.0, 556.0)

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
		s.position = _grips[i] + Vector2(0, 54.0)
		s.scale = Vector2.ONE * (1.0 - 0.10 * float(i))
		s.z_index = 10
		add_child(s)
		_monkeys.append(s)

func _build_branch() -> void:
	# 大枝从左侧树干横着搭向右侧，略向下垂
	var p0 := Vector2(96.0, 322.0)
	var p1 := Vector2(300.0, 372.0)
	var p2 := Vector2(548.0, 452.0)
	for i in range(25):
		var t := float(i) / 24.0
		var a := p0.lerp(p1, t)
		var b := p1.lerp(p2, t)
		_branch_pts.append(a.lerp(b, t))
	for t in [0.24, 0.42, 0.58]:
		var idx := int(round(t * 24.0))
		_grips.append(_branch_pts[idx] + Vector2(0, 4.0))

func _process(delta: float) -> void:
	_t += delta
	for i in range(_monkeys.size()):
		_monkeys[i].rotation = sin(_t * 1.5 + float(i) * 0.9) * 0.05
		_monkeys[i].position.x = _grips[i].x + sin(_t * 1.2 + float(i)) * 2.5

func _draw() -> void:
	var sky_top := Color(0.07, 0.10, 0.22)
	var sky_bottom := Color(0.40, 0.50, 0.62)
	for i in range(60):
		var t := float(i) / 59.0
		draw_rect(Rect2(0, t * HORIZON, W, HORIZON / 59.0 + 1.0), sky_top.lerp(sky_bottom, t))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in range(60):
		var p := Vector2(rng.randf_range(0.0, W), rng.randf_range(0.0, HORIZON - 30.0))
		draw_circle(p, rng.randf_range(0.6, 1.4), Color(0.9, 0.94, 1.0, rng.randf_range(0.15, 0.75)))
	# 远岸树影
	var pts := PackedVector2Array([Vector2(0, HORIZON + 2.0)])
	var x := 0.0
	while x < W:
		pts.append(Vector2(x, HORIZON - rng.randf_range(4.0, 40.0)))
		x += rng.randf_range(18.0, 36.0)
	pts.append(Vector2(W, HORIZON + 2.0))
	draw_colored_polygon(pts, Color(0.06, 0.09, 0.11))
	# 湖面
	draw_rect(Rect2(0, HORIZON, W, H - HORIZON), Color(0.15, 0.26, 0.33))
	for i in range(26):
		var t := float(i) / 25.0
		var y := HORIZON + pow(t, 1.7) * (H - HORIZON)
		draw_rect(Rect2(0, y, W, 2.0), Color(0.30, 0.46, 0.52, 0.05 + 0.10 * t))
	# 月亮倒影：只存在于水面，天空不画真月
	for i in range(5):
		draw_circle(REFLECT_POS, 54.0 + float(i) * 14.0, Color(0.95, 0.93, 0.80, 0.035))
	draw_set_transform(REFLECT_POS, 0.0, Vector2(1.10, -0.50))
	draw_texture(_moon_tex, -_moon_tex.get_size() * 0.5, Color(1, 1, 1, 0.85))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 光柱与涟漪
	for i in range(12):
		var yy := REFLECT_POS.y + 24.0 + float(i) * 15.0
		var half := 50.0 - float(i) * 2.8
		draw_line(Vector2(REFLECT_POS.x - half, yy), Vector2(REFLECT_POS.x + half, yy), Color(0.95, 0.93, 0.80, 0.16))
	# 近岸沙滩
	var shore := PackedVector2Array()
	for i in range(14):
		var sx := float(i) / 13.0 * W
		shore.append(Vector2(sx, 828.0 + sin(sx * 0.02) * 10.0))
	shore.append(Vector2(W, H))
	shore.append(Vector2(0, H))
	draw_colored_polygon(shore, Color(0.15, 0.12, 0.09))
	draw_colored_polygon(PackedVector2Array([Vector2(0, 828.0), Vector2(W, 838.0), Vector2(W, 862.0), Vector2(0, 852.0)]), Color(0.24, 0.19, 0.13, 0.5))
	# 大树：只在左边露出一半，树干从岸边长出
	draw_colored_polygon(PackedVector2Array([
		Vector2(-30.0, H), Vector2(150.0, H), Vector2(132.0, 300.0), Vector2(34.0, 300.0)
	]), Color(0.10, 0.08, 0.06))
	# 左侧树冠剪影
	for i in range(7):
		var cx := -20.0 + float(i) * 34.0
		var cy := 210.0 + sin(float(i) * 1.3) * 26.0
		draw_circle(Vector2(cx, cy), 56.0 + float(i % 3) * 14.0, Color(0.05, 0.08, 0.08))
	# 大横枝
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in range(_branch_pts.size()):
		var p := _branch_pts[i]
		var nxt := _branch_pts[mini(i + 1, _branch_pts.size() - 1)]
		var dir := (nxt - p).normalized()
		var nrm := Vector2(-dir.y, dir.x)
		var w := lerpf(24.0, 6.0, float(i) / 24.0)
		left.append(p + nrm * w)
		right.append(p - nrm * w)
	var poly := PackedVector2Array()
	for p in left:
		poly.append(p)
	for i in range(right.size() - 1, -1, -1):
		poly.append(right[i])
	draw_colored_polygon(poly, Color(0.11, 0.08, 0.06))
	draw_polyline(left, Color(0.21, 0.16, 0.11), 2.0)
	# 两根小分叉，示意挂点在枝上分叉
	var g2: Vector2 = _grips[1]
	draw_line(g2, g2 + Vector2(46.0, -34.0), Color(0.11, 0.08, 0.06), 6.0)
	if _grips.size() > 2:
		var g4: Vector2 = _grips[2]
		draw_line(g4, g4 + Vector2(-30.0, -40.0), Color(0.11, 0.08, 0.06), 4.0)
	# 挂环
	for g in _grips:
		draw_circle(g, 6.0, Color(0.09, 0.07, 0.05))
		draw_arc(g, 6.0, 0.0, TAU, 16, Color(0.45, 0.36, 0.24), 2.0)
	# 前景草叶
	for i in range(10):
		var bx := 168.0 + float(i) * 16.0
		var tip := Vector2(bx + sin(float(i) * 1.7) * 14.0, 902.0 - 30.0 - float(i % 3) * 18.0)
		draw_line(Vector2(bx, H), tip, Color(0.07, 0.10, 0.08, 0.9), 3.0)
