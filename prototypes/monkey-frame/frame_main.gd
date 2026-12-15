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
var transition_rods: Array = []  # 过渡补线，用不同颜色画出来
var leaf_tris: Array = []          # 叶子三角形（用于节点质量/受力）
var fem_force: Array = []          # 每根杆的轴力（FEM 静力解）
var fem_geom: Array = []           # 缓存杆几何：a/b/方向/长度/EA-L
var fem_u: Array = []              # 上次位移（暖启动）
var fem_tick := 0
var node_area: Array = []          # 节点分担面积
var E_A := 4.0e6                   # 抗拉刚度 EA（像素单位）
var anchor_i := -1
var bottom_lug := -1
var lug2 := -1

var stiff := 0.30
var delta_ratio := 0.10
var iterations := 6
var gravity := 1800.0
var lod_max := 4          # 挂点处的细分数（只取 2 的幂：1/2/4/8）
var coarse_at_anchor := false   # 反向：挂点附近粗、远处细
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


func _depth_of(n: int) -> int:
	var d := 0
	while (1 << (d + 1)) <= n:
		d += 1
	return d


func _leaf_triangles(c: Vector2i, base: Vector2, depth: int) -> Array:
	var tl := Vector2(c.x - 0.5, c.y - 0.5) + base
	var tr := Vector2(c.x + 0.5, c.y - 0.5) + base
	var br := Vector2(c.x + 0.5, c.y + 0.5) + base
	var bl := Vector2(c.x - 0.5, c.y + 0.5) + base
	# 最粗一级：每个矩形只切 2 个三角形（对角线 tl→br）
	var tris := [[tl, tr, br], [tl, br, bl]]
	for _d in range(depth):
		var nxt := []
		for t in tris:
			var a: Vector2 = t[0]
			var b: Vector2 = t[1]
			var cc: Vector2 = t[2]
			var mab := (a + b) * 0.5
			var mbc := (b + cc) * 0.5
			var mca := (cc + a) * 0.5
			nxt.append([a, mab, mca])
			nxt.append([mab, b, mbc])
			nxt.append([mca, mbc, cc])
			nxt.append([mab, mbc, mca])
		tris = nxt
	return tris


func _add_cells(cells: Array, base: Vector2, tag: int, seen: Dictionary) -> void:
	# 一级：每个方块由格心切成 4 个三角形；每升一级，每个三角形按三边中点再切 4 个
	var maxd := _depth_of(lod_max)
	for c in cells:
		var depth := _depth_of(_level(c))
		if coarse_at_anchor:
			depth = maxi(0, maxd - depth)
		for t in _leaf_triangles(c, base, depth):
			var keys: Array = []
			for p in t:
				var k := _key(p)
				keys.append(k)
				if not index_at.has(k):
					_add_node(p, tag)
			var w := maxf(1.4, 4.5 / float(1 << depth))
			var i0: int = index_at[keys[0]]
			var i1: int = index_at[keys[1]]
			var i2: int = index_at[keys[2]]
			if i0 < pos.size() and i1 < pos.size() and i2 < pos.size():
				leaf_tris.append([i0, i1, i2])
			_add_rod_key(keys[0], keys[1], seen, w)
			_add_rod_key(keys[1], keys[2], seen, w)
			_add_rod_key(keys[2], keys[0], seen, w)


func _rebuild() -> void:
	pos.clear(); prev.clear(); pinned.clear(); piece_of.clear(); leaf_tris.clear(); fem_force.clear(); node_area.clear()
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
	_compute_node_area()
	# 把挂点改到网格顶点上（原来那个独立挂点不一定连着杆）
	var best := -1
	var best_score := INF
	var rset0 := {}
	for r in rods:
		rset0[int(r["a"])] = true
		rset0[int(r["b"])] = true
	for i in rset0.keys():
		var sc: float = pos[i].y + absf(pos[i].x - ORIGIN.x) * 0.01
		if sc < best_score:
			best_score = sc
			best = i
	if best >= 0:
		pinned.fill(false)
		pinned[best] = true
		anchor_i = best
		# 单点铰接在 FEM 里是机构（可绕挂点自由转），再钉一个邻近点当“夹具”
		var second := -1
		var bd := INF
		var rset := {}
		for r in rods:
			rset[int(r["a"])] = true
			rset[int(r["b"])] = true
		for i in rset.keys():
			if i == best:
				continue
			var dd: float = pos[i].distance_to(pos[best])
			if dd > 12.0 and dd < bd:
				bd = dd
				second = i
		if second >= 0:
			pinned[second] = true
	_rebuild_fem_geom()
	_solve_fem()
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
	# 4 分细分的边界节点会自然落在粗格三角形边上，由 resplit 拆杆即可共形。
	pass


func _physics_process(delta: float) -> void:
	# 项目设置是 120Hz，这里强制 60，避免一帧跑两次 PBD
	if Engine.physics_ticks_per_second != 60:
		Engine.physics_ticks_per_second = 60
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
	fem_tick += 1
	if fem_tick % 3 == 0:
		_solve_fem()
	queue_redraw()


func _rebuild_fem_geom() -> void:
	fem_geom.clear()
	for r in rods:
		var ia: int = r["a"]
		var ib: int = r["b"]
		var d: Vector2 = pos[ib] - pos[ia]
		var L: float = maxf(d.length(), 0.001)
		fem_geom.append({"a": ia, "b": ib, "c": d / L, "ke": E_A / L})
	fem_u.clear()


func _compute_node_area() -> void:
	node_area.resize(pos.size())
	node_area.fill(0.0)
	for t in leaf_tris:
		var a: Vector2 = pos[int(t[0])]
		var b: Vector2 = pos[int(t[1])]
		var c: Vector2 = pos[int(t[2])]
		var ar: float = absf((b - a).cross(c - a)) * 0.5
		node_area[int(t[0])] += ar / 3.0
		node_area[int(t[1])] += ar / 3.0
		node_area[int(t[2])] += ar / 3.0


func _solve_fem() -> void:
	fem_force.resize(rods.size())
	fem_force.fill(0.0)
	var n: int = pos.size()
	# 自由度：每个非固定节点 2 个；固定点位移恒 0
	var dof := {}
	var k := 0
	for i in range(n):
		if pinned[i]:
			continue
		dof[i * 2] = k
		dof[i * 2 + 1] = k + 1
		k += 2
	if k == 0:
		return
	var u: Array = []
	u.resize(k)
	u.fill(0.0)
	# 载荷：重力 * 节点面积
	var f: Array = []
	f.resize(k)
	f.fill(0.0)
	for i in range(n):
		if pinned[i]:
			continue
		f[dof[i * 2 + 1]] += -gravity * 0.05 * float(node_area[i])
	# K u 的矩阵-向量乘
	var matvec := func(x: Array) -> Array:
		var out: Array = []
		out.resize(k)
		out.fill(0.0)
		for g in fem_geom:
			var ia: int = g["a"]
			var ib: int = g["b"]
			var c: Vector2 = g["c"]
			var ke: float = g["ke"]
			var ua := Vector2(0, 0)
			var ub := Vector2(0, 0)
			if dof.has(ia * 2):
				ua = Vector2(x[dof[ia * 2]], x[dof[ia * 2 + 1]])
			if dof.has(ib * 2):
				ub = Vector2(x[dof[ib * 2]], x[dof[ib * 2 + 1]])
			var rel: float = (ub - ua).dot(c)
			var fv: Vector2 = c * ke * rel
			if dof.has(ia * 2):
				out[dof[ia * 2]] -= fv.x
				out[dof[ia * 2 + 1]] -= fv.y
			if dof.has(ib * 2):
				out[dof[ib * 2]] += fv.x
				out[dof[ib * 2 + 1]] += fv.y
		return out
	# 共轭梯度
	var r: Array = f.duplicate()
	var p: Array = r.duplicate()
	var rr: float = 0.0
	for i in range(k):
		rr += r[i] * r[i]
	for _it in range(80):
		if rr < 1e-8:
			break
		var kp: Array = matvec.call(p)
		var denom: float = 0.0
		for i in range(k):
			denom += p[i] * kp[i]
		if absf(denom) < 1e-9:
			break
		var alpha: float = rr / denom
		if not is_finite(alpha) or absf(alpha) > 1.0e5:
			break  # 病态/机构，宁可停下也不要打印天文数字
		for i in range(k):
			u[i] += alpha * p[i]
			r[i] -= alpha * kp[i]
		var rr2: float = 0.0
		for i in range(k):
			rr2 += r[i] * r[i]
		var beta: float = rr2 / rr
		rr = rr2
		for i in range(k):
			p[i] = r[i] + beta * p[i]
	# 杆轴力
	fem_u = u.duplicate()
	for ri in range(fem_geom.size()):
		var g2: Dictionary = fem_geom[ri]
		var ia2: int = g2["a"]
		var ib2: int = g2["b"]
		var c2: Vector2 = g2["c"]
		var ua2 := Vector2(0, 0)
		var ub2 := Vector2(0, 0)
		if dof.has(ia2 * 2):
			ua2 = Vector2(u[dof[ia2 * 2]], u[dof[ia2 * 2 + 1]])
		if dof.has(ib2 * 2):
			ub2 = Vector2(u[dof[ib2 * 2]], u[dof[ib2 * 2 + 1]])
		fem_force[ri] = float(g2["ke"]) * ((ub2 - ua2).dot(c2))


func _reaction_y() -> float:
	# 支反力 = 所有固定节点上杆力的和
	var total := 0.0
	for ri in range(rods.size()):
		var r: Dictionary = rods[ri]
		var ia: int = r["a"]
		var ib: int = r["b"]
		var c: Vector2 = (pos[ib] - pos[ia]).normalized()
		var f: float = float(fem_force[ri])
		if pinned[ia]:
			total += f * c.y
		if pinned[ib]:
			total -= f * c.y
	return total


func _total_weight() -> float:
	# 固定点不加载，这里也不能计入，否则粗网格下支反力对不上
	var s := 0.0
	for i in range(node_area.size()):
		if pinned[i]:
			continue
		s += float(node_area[i])
	return s * gravity * 0.05


func _stress(i: int) -> float:
	# FEM 轴力换算成相对应变：σ/E = F/EA，再除以允许伸缩比例
	if i < 0 or i >= fem_force.size():
		return 0.0
	return absf(float(fem_force[i])) / maxf(1.0, E_A * delta_ratio)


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
	for i in range(rods.size()):
		var r: Dictionary = rods[i]
		var s: float = clampf(_stress(i), 0.0, 1.4)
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
	for i in range(rods.size()):
		mx = maxf(mx, _stress(i))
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
