# VERTICAL SLICE - NOT FOR PRODUCTION
# 用代码绘制“树枝/水塘/岸边”的场景模板：同一套画法，挂点、岸线、枝条形状由关卡数据决定。
# 这样每关只是换数据，不是换一张图。
extends Node2D

const SKY_TOP := Color(0.05, 0.10, 0.26)
const SKY_BOT := Color(0.10, 0.22, 0.42)
const WATER := Color(0.13, 0.42, 0.62)
const WATER_DEEP := Color(0.07, 0.22, 0.40)
const SAND := Color(0.93, 0.82, 0.62)
const SAND_DARK := Color(0.78, 0.65, 0.46)
const GRASS := Color(0.22, 0.55, 0.30)
const GRASS_DARK := Color(0.14, 0.38, 0.22)
const BARK := Color(0.42, 0.26, 0.16)
const BARK_LIGHT := Color(0.55, 0.36, 0.22)
const ROPE := Color(0.85, 0.68, 0.40)
const MOON := Color(1.0, 0.85, 0.45)

var level: Dictionary = {}
var art: Dictionary = {}
var _sky: GradientTexture2D

func _ready() -> void:
	var g := Gradient.new()
	g.colors = PackedColorArray([SKY_TOP, SKY_BOT])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 4
	gt.height = 512
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)
	_sky = gt

func setup(p_level: Dictionary) -> void:
	level = p_level
	art = level.get("art", {})
	queue_redraw()

func _draw() -> void:
	if art.is_empty():
		return
	_draw_sky()
	_draw_far_shore()
	_draw_water()
	_draw_water_shine()
	_draw_shore()
	_draw_tree()
	_draw_loops()

func _draw_sky() -> void:
	if _sky != null:
		draw_texture_rect(_sky, Rect2(0, 0, 1080, 1920), false)
	else:
		draw_rect(Rect2(0, 0, 1080, 1920), SKY_TOP)
	for i in range(24):
		var x := float((i * 137) % 1080)
		var y := float((i * 61) % 760) + 40.0
		draw_circle(Vector2(x, y), 2.2, Color(1, 1, 1, 0.55))

func _draw_far_shore() -> void:
	var horizon := float(art.get("horizon", 700.0))
	var pts := PackedVector2Array()
	pts.append(Vector2(-20, horizon + 40))
	for i in range(13):
		var x := -20.0 + float(i) * 92.0
		var h := sin(float(i) * 1.7) * 34.0 + 40.0
		pts.append(Vector2(x, horizon + 40 - h))
	pts.append(Vector2(1100, horizon + 40))
	pts.append(Vector2(1100, horizon + 90))
	pts.append(Vector2(-20, horizon + 90))
	draw_colored_polygon(pts, Color(0.08, 0.18, 0.28))

func _draw_water() -> void:
	var horizon := float(art.get("horizon", 700.0))
	var shore: Array = art.get("shore", [])
	if shore.size() < 2:
		return
	var pts := PackedVector2Array()
	pts.append(Vector2(-20, horizon))
	pts.append(Vector2(1100, horizon))
	for i in range(shore.size() - 1, -1, -1):
		pts.append(Vector2(float(shore[i][0]), float(shore[i][1])))
	draw_colored_polygon(pts, WATER)
	# 近岸更深：从水平线到岸线内缩 60px 的一条带
	var deep := PackedVector2Array()
	deep.append(Vector2(-20, horizon + 160.0))
	deep.append(Vector2(1100, horizon + 160.0))
	for i in range(shore.size() - 1, -1, -1):
		deep.append(Vector2(float(shore[i][0]), float(shore[i][1]) - 60.0))
	draw_colored_polygon(deep, WATER_DEEP)

func _draw_water_shine() -> void:
	var m: Dictionary = art.get("reflection", {})
	if m.is_empty():
		return
	var cx := float(m.get("x", 700.0))
	var cy := float(m.get("y", 1050.0))
	draw_circle(Vector2(cx, cy), 70.0, Color(MOON.r, MOON.g, MOON.b, 0.22))
	draw_circle(Vector2(cx, cy), 44.0, Color(MOON.r, MOON.g, MOON.b, 0.45))
	draw_circle(Vector2(cx, cy), 24.0, Color(1.0, 0.93, 0.70, 0.95))
	for i in range(9):
		var w := 46.0 - float(i) * 3.4
		var yy := cy + 40.0 + float(i) * 34.0
		draw_rect(Rect2(cx - w * 0.5, yy, w, 6.0), Color(MOON.r, MOON.g, MOON.b, 0.30 - 0.02 * float(i)))

func _draw_shore() -> void:
	var shore: Array = art.get("shore", [])
	if shore.size() < 2:
		return
	var sand := PackedVector2Array()
	for p in shore:
		sand.append(Vector2(float(p[0]), float(p[1])))
	sand.append(Vector2(1100, 1940))
	sand.append(Vector2(-20, 1940))
	draw_colored_polygon(sand, SAND)
	# 草坡：岸线往上叠一条带
	var grass := PackedVector2Array()
	for p in shore:
		grass.append(Vector2(float(p[0]), float(p[1])))
	for i in range(shore.size() - 1, -1, -1):
		grass.append(Vector2(float(shore[i][0]), float(shore[i][1]) - 70.0))
	draw_colored_polygon(grass, GRASS)
	# 草沿
	for i in range(shore.size()):
		var a := Vector2(float(shore[i][0]), float(shore[i][1]))
		draw_line(a, a + Vector2(0, 10), GRASS_DARK, 6.0)

func _draw_tree() -> void:
	var branch: Array = art.get("branch", [])
	if branch.size() < 2:
		return
	# 树干：从左下往上收
	draw_colored_polygon(PackedVector2Array([
		Vector2(-40, 1500), Vector2(-40, 300),
		Vector2(70, 300), Vector2(60, 760), Vector2(150, 1650),
	]), BARK)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-40, 300), Vector2(70, 300), Vector2(66, 420), Vector2(-40, 430),
	]), BARK_LIGHT)
	# 枝条：粗线 + 亮边
	for i in range(branch.size() - 1):
		var a := Vector2(float(branch[i][0]), float(branch[i][1]))
		var b := Vector2(float(branch[i + 1][0]), float(branch[i + 1][1]))
		draw_line(a, b, BARK, 46.0)
		draw_line(a, b - Vector2(0, 8), BARK_LIGHT, 12.0)
	# 可选：分叉枝
	var fork: Array = art.get("fork_branch", [])
	for i in range(fork.size() - 1):
		var fa := Vector2(float(fork[i][0]), float(fork[i][1]))
		var fb := Vector2(float(fork[i + 1][0]), float(fork[i + 1][1]))
		draw_line(fa, fb, BARK, 30.0)
		draw_line(fa, fb - Vector2(0, 6), BARK_LIGHT, 8.0)
	# 枝头叶子
	for i in range(branch.size()):
		var p := Vector2(float(branch[i][0]), float(branch[i][1]))
		if i == 0:
			continue
		draw_circle(p + Vector2(10, -26), 30.0, GRASS)
		draw_circle(p + Vector2(-12, -34), 20.0, GRASS)

func _draw_loops() -> void:
	var loops: Array = art.get("loops", [])
	for l in loops:
		var x := float(l[0])
		var y := float(l[1])
		var rope_len := float(l[2]) if l.size() > 2 else 90.0
		draw_line(Vector2(x, y - rope_len), Vector2(x, y), ROPE, 7.0)
		draw_arc(Vector2(x, y), 20.0, 0.0, TAU, 24, ROPE, 7.0)
