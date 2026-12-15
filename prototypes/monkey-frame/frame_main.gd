# Monkey Frame prototype (throwaway): PBD 杆框架 + LOD 密度
extends Node2D

const U := 80.0
const ORIGIN := Vector2(270.0, 300.0)
const TCELLS := [Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]
const LCELLS := [Vector2i(0, -1), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]
const L_BASE := Vector2(0.0, 3.0)
const LOAD_CELLS := [Vector2i(0, 0), Vector2i(0, 1)]

var pos: Array = []
var prev: Array = []
var pinned: Array = []
var piece_of: Array = []
var index_at: Dictionary = {}
var rods: Array = []
var anchor_i := -1
var bottom_lug := -1
var lug2 := -1

var stiff := 0.30
var delta_ratio := 0.10
var iterations := 8
var gravity := 1800.0
var lod_max := 4          # 挂点处的细分数（只取 2 的幂：1/2/4/8）
var lod_falloff := 2      # 衰减半径：以“当地密度格”为单位的整数圈数

var info: Label


func _ready() -> void:
	for a in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if a.begins_with("--stiff="):
			stiff = float(a.split("=")[1])
		elif a.begins_with("--lod="):
			lod_max = int(a.split("=")[1])
		elif a.begins_with("--falloff="):
			lod_falloff = float(a.split("=")[1])
	_rebuild()
	_build_ui()


func _key(p: Vector2) -> Vector2:
	return Vector2(snappedf(p.x, 0.001), snappedf(p.y, 0.001))


func _add_node(p: Vector2, tag: int) -> int:
	index_at[_key(p)] = pos.size()
	pos.append(ORIGIN + p * U)
	prev.append(ORIGIN + p * U)
	pinned.append(false)
	piece_of.append(tag)
	return pos.size() - 1


func _level(c: Vector2i) -> int:
	# 衰减半径以“该级的格”为单位：4x4 格的 2 圈 = 0.5 格，2x2 格的 2 圈 = 1 格
	var d: float = float(maxi(absi(c.x), absi(c.y)))
	var lvl := lod_max
	var acc := 0.0
	while lvl > 1:
		acc += float(lod_falloff) / float(lvl)
		if d <= acc:
			return lvl
		lvl >>= 1
	return 1


func _add_rod_key(ka: Vector2, kb: Vector2, seen: Dictionary, w: float) -> void:
	var pa := ORIGIN + ka * U
	var pb := ORIGIN + kb * U
	var pts: Array = []
	for k in index_at.keys():
		var kk: Vector2 = k
		if kk == ka or kk == kb:
			continue
		var pp := ORIGIN + kk * U
		var d := pb - pa
		var t := (pp - pa).dot(d) / maxf(d.length_squared(), 0.001)
		if t <= 0.01 or t >= 0.99:
			continue
		if (pa + d * t).distance_to(pp) < 0.5:
			pts.append({"k": kk, "t": t})
	pts.sort_custom(func(a, b): return a["t"] < b["t"])
	var chain: Array = [ka]
	for e in pts:
		chain.append(e["k"])
	chain.append(kb)
	for i in range(chain.size() - 1):
		var a: Vector2 = chain[i]
		var b: Vector2 = chain[i + 1]
		var sk: String = str(a) + "|" + str(b) if str(a) < str(b) else str(b) + "|" + str(a)
		if seen.has(sk):
			continue
		seen[sk] = true
		rods.append({"a": index_at[a], "b": index_at[b],
			"rest": (pos[index_at[a]] - pos[index_at[b]]).length(), "w": w})


func _add_cells(cells: Array, base: Vector2, tag: int, seen: Dictionary) -> void:
	for c in cells:
		var n := _level(c)
		var step := 1.0 / float(n)
		for ix in range(n):
			for iy in range(n):
				var ctr := Vector2(c.x - 0.5 + step * (float(ix) + 0.5), c.y - 0.5 + step * (float(iy) + 0.5))
				var cs: Array = []
				for dx in [-step * 0.5, step * 0.5]:
					for dy in [-step * 0.5, step * 0.5]:
						var k := _key(Vector2(ctr.x + dx + base.x, ctr.y + dy + base.y))
						cs.append(k)
						if not index_at.has(k):
							_add_node(Vector2(ctr.x + dx + base.x, ctr.y + dy + base.y), tag)
				for pr in [[0, 1], [1, 3], [3, 2], [2, 0], [0, 3]]:
					_add_rod_key(cs[pr[0]], cs[pr[1]], seen, maxf(1.6, 4.5 * step))


func _rebuild() -> void:
	pos.clear(); prev.clear(); pinned.clear(); piece_of.clear()
	index_at.clear(); rods.clear()
	anchor_i = _add_node(Vector2(0.0, -0.5), 0)
	bottom_lug = _add_node(Vector2(0.0, 1.5), 0)
	lug2 = bottom_lug
	pinned[anchor_i] = true
	var seen := {}
	_add_cells(TCELLS, Vector2.ZERO, 0, seen)
	_add_cells(LCELLS, L_BASE, 1, seen)
	_resplit_rods()
	_add_transition_rods()
	_resplit_rods()
	queue_redraw()
	_update_info()


func _resplit_rods() -> void:
	# 后建的节点可能落在更早建好的杆内部，这里统一再拆一遍，保证没有 T 型缝
	var out: Array = []
	for r in rods:
		var pa: Vector2 = pos[r["a"]]
		var pb: Vector2 = pos[r["b"]]
		var d := pb - pa
		var pts: Array = []
		for i in range(pos.size()):
			if i == int(r["a"]) or i == int(r["b"]):
				continue
			var pp: Vector2 = pos[i]
			var t: float = (pp - pa).dot(d) / maxf(d.length_squared(), 0.001)
			if t <= 0.02 or t >= 0.98:
				continue
			if (pa + d * t).distance_to(pp) < 0.5:
				pts.append({"i": i, "t": t})
		pts.sort_custom(func(a, b): return a["t"] < b["t"])
		var chain: Array = [int(r["a"])]
		for e in pts:
			chain.append(int(e["i"]))
		chain.append(int(r["b"]))
		for i in range(chain.size() - 1):
			out.append({"a": chain[i], "b": chain[i + 1],
				"rest": (pos[chain[i]] - pos[chain[i + 1]]).length(), "w": r["w"]})
	rods = out


func _add_transition_rods() -> void:
	# 粗格挨着细格时，用“格子中心”把它切成 4 个小三角形；
	# 共边上的每个细节点连到它所属那个最小三角形的顶点（也就是中心），
	# 而不是一律连到某个固定的角。
	var have := {}
	for r in rods:
		var a0: int = r["a"]
		var b0: int = r["b"]
		have["%d|%d" % [mini(a0, b0), maxi(a0, b0)]] = true
	var pieces := [[TCELLS, Vector2.ZERO, 0], [LCELLS, L_BASE, 1]]
	var occ := {}
	for pc in pieces:
		for c in pc[0]:
			occ["%d,%d,%d" % [pc[2], c.x, c.y]] = _level(c)
	for pc in pieces:
		for c0 in pc[0]:
			var c: Vector2i = c0
			var n: int = _level(c)
			var neighbours_finer := false
			for d in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
				var nb: Vector2i = c + d
				var key := "%d,%d,%d" % [pc[2], nb.x, nb.y]
				if occ.has(key) and int(occ[key]) > n:
					neighbours_finer = true
			if not neighbours_finer:
				continue
			var ck := _key(Vector2(c) + pc[1])
			if not index_at.has(ck):
				_add_node(Vector2(c) + pc[1], pc[2])
			var ci: int = index_at[ck]
			# 中心到四角
			var corners := []
			for sx in [-0.5, 0.5]:
				for sy in [-0.5, 0.5]:
					corners.append(_key(Vector2(c.x + sx, c.y + sy) + pc[1]))
			for corner in corners:
				if not index_at.has(corner):
					continue
				var pair := "%d|%d" % [mini(ci, index_at[corner]), maxi(ci, index_at[corner])]
				if have.has(pair):
					continue
				have[pair] = true
				rods.append({"a": ci, "b": index_at[corner],
					"rest": (pos[ci] - pos[index_at[corner]]).length(), "w": 2.4})
			# 共边细节点连到中心（它所属最小三角形的顶点）
			for d2 in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
				var nb2: Vector2i = c + d2
				var key2 := "%d,%d,%d" % [pc[2], nb2.x, nb2.y]
				if not occ.has(key2) or int(occ[key2]) <= n:
					continue
				var mid: Vector2 = Vector2(c) + Vector2(d2) * 0.5 + Vector2(pc[1])
				var perp := Vector2(-d2.y, d2.x) * 0.5
				var e1: Vector2 = mid + perp
				var e2: Vector2 = mid - perp
				var pa := ORIGIN + _key(e1) * U
				var pb := ORIGIN + _key(e2) * U
				var dd := pb - pa
				for i in range(pos.size()):
					var pp: Vector2 = pos[i]
					var t: float = (pp - pa).dot(dd) / maxf(dd.length_squared(), 0.001)
					if t <= 0.02 or t >= 0.98:
						continue
					if (pa + dd * t).distance_to(pp) >= 0.5:
						continue
					var pair2 := "%d|%d" % [mini(i, ci), maxi(i, ci)]
					if have.has(pair2):
						continue
					have[pair2] = true
					rods.append({"a": i, "b": ci, "rest": (pos[i] - pos[ci]).length(), "w": 2.4})


func _physics_process(delta: float) -> void:
	var g := gravity * delta * delta
	for i in range(pos.size()):
		if pinned[i]:
			prev[i] = pos[i]
			continue
		var v: Vector2 = pos[i] - prev[i]
		v *= 0.995
		prev[i] = pos[i]
		pos[i] += v + Vector2(0.0, g)
	for _it in range(iterations):
		for r in rods:
			var ia: int = r["a"]
			var ib: int = r["b"]
			var d: Vector2 = pos[ib] - pos[ia]
			var dist: float = maxf(d.length(), 0.001)
			var corr := d * ((dist - float(r["rest"])) / dist * 0.5 * stiff)
			if not pinned[ia]:
				pos[ia] += corr
			if not pinned[ib]:
				pos[ib] -= corr
	queue_redraw()


func _stress(r: Dictionary) -> float:
	var d: float = (pos[r["a"]] - pos[r["b"]]).length()
	return absf(d - float(r["rest"])) / maxf(1.0, float(r["rest"]) * delta_ratio)


func _cell_poly(c: Vector2i, base: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for pr in [Vector2(-0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5), Vector2(0.5, -0.5)]:
		out.append(pos[index_at[_key(Vector2(c.x + pr.x + base.x, c.y + pr.y + base.y))]])
	return out


func _draw() -> void:
	for c in TCELLS:
		draw_colored_polygon(_cell_poly(c, Vector2.ZERO), Color(0.95, 0.75, 0.45, 0.10))
	for c in LCELLS:
		draw_colored_polygon(_cell_poly(c, L_BASE), Color(0.55, 0.75, 0.95, 0.10))
	for r in rods:
		var s: float = clampf(_stress(r), 0.0, 1.4)
		draw_line(pos[r["a"]], pos[r["b"]], Color("#7dff9a").lerp(Color("#ff3b2f"), clampf(s, 0.0, 1.0)), float(r["w"]))
	draw_circle(pos[anchor_i], 7.0, Color("#ffd166"))
	for i in range(pos.size()):
		draw_circle(pos[i], 3.0, Color(0.08, 0.08, 0.1, 0.9))


func _build_ui() -> void:
	var box := VBoxContainer.new()
	box.position = Vector2(16, 12)
	box.add_theme_constant_override("separation", 1)
	add_child(box)
	var l1 := Label.new(); l1.add_theme_font_size_override("font_size", 14); l1.text = "刚度 %.2f" % stiff
	box.add_child(l1)
	var s1 := HSlider.new(); s1.min_value = 0.1; s1.max_value = 1.0; s1.value = stiff
	s1.custom_minimum_size = Vector2(220, 16)
	s1.value_changed.connect(func(v): stiff = v; l1.text = "刚度 %.2f" % stiff)
	box.add_child(s1)
	var l2 := Label.new(); l2.add_theme_font_size_override("font_size", 14); l2.text = "伸缩范围 %.0f%%" % (delta_ratio * 100.0)
	box.add_child(l2)
	var s2 := HSlider.new(); s2.min_value = 2; s2.max_value = 40; s2.value = delta_ratio * 100.0
	s2.custom_minimum_size = Vector2(220, 16)
	s2.value_changed.connect(func(v): delta_ratio = v / 100.0; l2.text = "伸缩范围 %.0f%%" % (delta_ratio * 100.0))
	box.add_child(s2)
	var l3 := Label.new(); l3.add_theme_font_size_override("font_size", 14); l3.text = "迭代 %d" % iterations
	box.add_child(l3)
	var s3 := HSlider.new(); s3.min_value = 2; s3.max_value = 24; s3.value = iterations
	s3.custom_minimum_size = Vector2(220, 16)
	s3.value_changed.connect(func(v): iterations = int(v); l3.text = "迭代 %d" % iterations)
	box.add_child(s3)
	var l4 := Label.new(); l4.add_theme_font_size_override("font_size", 14); l4.text = "挂点密度 1/%d 格" % lod_max
	box.add_child(l4)
	var s4 := HSlider.new(); s4.min_value = 0; s4.max_value = 3; s4.step = 1
	s4.value = [1, 2, 4, 8].find(lod_max) if lod_max in [1, 2, 4, 8] else 2
	s4.custom_minimum_size = Vector2(220, 16)
	s4.value_changed.connect(func(v):
		lod_max = [1, 2, 4, 8][int(v)]
		l4.text = "挂点密度 1/%d 格" % lod_max
		_rebuild())
	box.add_child(s4)
	var l5 := Label.new(); l5.add_theme_font_size_override("font_size", 14); l5.text = "衰减半径 %d 圈" % lod_falloff
	box.add_child(l5)
	var s5 := HSlider.new(); s5.min_value = 1; s5.max_value = 4; s5.step = 1; s5.value = lod_falloff
	s5.custom_minimum_size = Vector2(220, 16)
	s5.value_changed.connect(func(v):
		lod_falloff = int(v)
		l5.text = "衰减半径 %d 圈" % lod_falloff
		_rebuild())
	box.add_child(s5)
	info = Label.new(); info.add_theme_font_size_override("font_size", 13); info.modulate = Color(1, 1, 1, 0.7)
	box.add_child(info)
	_update_info()


func _update_info() -> void:
	if info != null:
		info.text = "节点 %d · 杆 %d" % [pos.size(), rods.size()]


func debug_state() -> Dictionary:
	var mx := 0.0
	for r in rods:
		mx = maxf(mx, _stress(r))
	var miny := 1e9
	var maxy := -1e9
	for p in pos:
		miny = minf(miny, p.y)
		maxy = maxf(maxy, p.y)
	var deg := {}
	for r in rods:
		deg[r["a"]] = int(deg.get(r["a"], 0)) + 1
		deg[r["b"]] = int(deg.get(r["b"], 0)) + 1
	var lonely := 0
	for i in range(pos.size()):
		if int(deg.get(i, 0)) < 2:
			lonely += 1
	var interior := 0
	for r in rods:
		var pa: Vector2 = pos[r["a"]]
		var pb: Vector2 = pos[r["b"]]
		var dd := pb - pa
		for i in range(pos.size()):
			if i == int(r["a"]) or i == int(r["b"]):
				continue
			var pp: Vector2 = pos[i]
			var t: float = (pp - pa).dot(dd) / maxf(dd.length_squared(), 0.001)
			if t > 0.02 and t < 0.98 and (pa + dd * t).distance_to(pp) < 0.5:
				interior += 1
				break
	return {"nodes": pos.size(), "rods": rods.size(), "max_stress": mx,
		"lonely_nodes": lonely, "rods_with_interior_node": interior,
		"top": miny, "bottom": maxy, "anchor": pos[anchor_i],
		"weld_gap": (pos[bottom_lug] - pos[lug2]).length(), "lod": lod_max, "falloff": lod_falloff}
