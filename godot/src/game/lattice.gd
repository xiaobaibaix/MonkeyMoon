class_name PieceLattice
extends RefCounted
## 把“方块”拆成二维桁架：每格 2 个三角形，离挂点越近分得越细（2:1 过渡），
## 用线弹性静力解算每根杆的轴力，再把每格的应力比交回给绘制。
## 物理仍是刚性块，这里只负责外观网格与受力读数。

const U := 80.0
const MASS := 1.0


static func build(cells: Array, support_off: Vector2, loads: Array, lod_max: int, falloff: int,
		coarse_at_anchor: bool, ea := 4.0e6, max_iter := 200, limit := 4.0) -> Dictionary:
	if cells.is_empty():
		return {"rods": [], "cell_ratio": {}, "max_ratio": 0.0, "nodes": []}
	var index := {}
	var pos: Array[Vector2] = []
	var support_cell := _nearest_cell(cells, support_off / U)
	var maxd := _depth_of(lod_max)
	var leaf: Array = []
	for c in cells:
		var depth := _depth_of(_level(c, support_cell, lod_max, falloff))
		if coarse_at_anchor:
			depth = maxi(0, maxd - depth)
		for tri in _subdiv(c, depth):
			var ids: Array[int] = []
			for p in tri:
				var k := _key(p)
				if not index.has(k):
					index[k] = pos.size()
					pos.append(p * U)
				ids.append(index[k])
			leaf.append(ids)

	# 杆：三角形三条边去重
	var seen := {}
	var rods: Array = []
	for tri in leaf:
		for k in range(3):
			var a: int = tri[k]
			var b: int = tri[(k + 1) % 3]
			var key: int = mini(a, b) * 100000 + maxi(a, b)
			if seen.has(key):
				continue
			seen[key] = true
			rods.append([a, b])

	# 把落在杆中间的节点拆进去，消除 T 型缝
	rods = _resplit(rods, pos)

	# 节点质量：按三角形面积摊
	var mass: Array[float] = []
	mass.resize(pos.size())
	mass.fill(0.0)
	var area_cell := U * U
	for tri in leaf:
		var a: Vector2 = pos[tri[0]]
		var b: Vector2 = pos[tri[1]]
		var c2: Vector2 = pos[tri[2]]
		var area: float = absf((b - a).cross(c2 - a)) * 0.5
		for id in tri:
			mass[id] += MASS * area / area_cell / 3.0
	for l in loads:
		var tgt: Vector2 = l["off"]
		var best := 0
		var bd := 1e30
		for i in range(pos.size()):
			var dd: float = pos[i].distance_squared_to(tgt)
			if dd < bd:
				bd = dd
				best = i
		mass[best] += float(l["weight"])

	# 固定：离挂点最近的节点 + 一个邻近节点（消转动机构）
	var fa := 0
	var fd := 1e30
	for i in range(pos.size()):
		var dd: float = pos[i].distance_squared_to(support_off)
		if dd < fd:
			fd = dd
			fa = i
	var fb := -1
	var bd2 := 1e30
	for i in range(pos.size()):
		if i == fa:
			continue
		var dd2: float = pos[i].distance_squared_to(pos[fa])
		if dd2 > (U * 0.5) * (U * 0.5) and dd2 < bd2:
			bd2 = dd2
			fb = i

	var free_of: Array[int] = []
	free_of.resize(pos.size())
	free_of.fill(-1)
	var free_nodes: Array[int] = []
	for i in range(pos.size()):
		if i == fa or i == fb:
			continue
		free_of[i] = free_nodes.size()
		free_nodes.append(i)
	var nf := free_nodes.size()
	if nf == 0:
		return {"rods": [], "cell_ratio": {}, "max_ratio": 0.0, "nodes": pos}

	var nd := nf * 2
	var K := PackedFloat64Array()
	K.resize(nd * nd)
	K.fill(0.0)
	var F := PackedFloat64Array()
	F.resize(nd)
	F.fill(0.0)
	# 组装（先收集每个杆的 4x4 块）
	for e in rods:
		var i: int = e[0]
		var j: int = e[1]
		var d: Vector2 = pos[j] - pos[i]
		var L: float = d.length()
		if L < 1e-6:
			continue
		var n: Vector2 = d / L
		var k: float = ea / L
		var blk := [
			[k * n.x * n.x, k * n.x * n.y, -k * n.x * n.x, -k * n.x * n.y],
			[k * n.y * n.x, k * n.y * n.y, -k * n.y * n.x, -k * n.y * n.y],
			[-k * n.x * n.x, -k * n.x * n.y, k * n.x * n.x, k * n.x * n.y],
			[-k * n.y * n.x, -k * n.y * n.y, k * n.y * n.x, k * n.y * n.y],
		]
		var fi: int = free_of[i]
		var fj: int = free_of[j]
		var map := [fi if fi >= 0 else -1, fi if fi >= 0 else -1,
			fj if fj >= 0 else -1, fj if fj >= 0 else -1]
		# 2x2 节点块 → 4x4 自由度下标（-1 表示固定）
		var dofs := [-1, -1, -1, -1]
		if fi >= 0:
			dofs[0] = fi * 2
			dofs[1] = fi * 2 + 1
		if fj >= 0:
			dofs[2] = fj * 2
			dofs[3] = fj * 2 + 1
		for a in range(4):
			for b in range(4):
				if dofs[a] >= 0 and dofs[b] >= 0:
					K[dofs[a] * nd + dofs[b]] += blk[a][b]

	for i in range(nf):
		F[i * 2 + 1] = -mass[free_nodes[i]]

	# 共轭梯度
	var u := _cg(K, F, nd, max_iter)

	var rod_force := []
	var max_ratio := 0.0
	var cell_ratio := {}
	for c in cells:
		cell_ratio[c] = 0.0
	for e in rods:
		var i: int = e[0]
		var j: int = e[1]
		var d: Vector2 = pos[j] - pos[i]
		var L: float = d.length()
		var n: Vector2 = d / L
		var ui := _disp(u, free_of[i])
		var uj := _disp(u, free_of[j])
		var f: float = (ea / L) * (uj - ui).dot(n)
		var ratio := absf(f) / maxf(limit, 1e-6)
		rod_force.append(ratio)
		max_ratio = maxf(max_ratio, ratio)
		# 把杆的应力摊给两端节点所在的格子
		for c in cells:
			var cc := Vector2(c) * U
			if pos[i].distance_to(cc) < U * 0.9 or pos[j].distance_to(cc) < U * 0.9:
				cell_ratio[c] = maxf(cell_ratio[c], ratio)
	return {"rods": rods, "rod_ratio": rod_force, "cell_ratio": cell_ratio,
		"max_ratio": max_ratio, "nodes": pos}


static func _cg(K: PackedFloat64Array, F: PackedFloat64Array, n: int, max_iter := 200) -> PackedFloat64Array:
	var u := PackedFloat64Array()
	u.resize(n)
	var r := F.duplicate()
	var p := F.duplicate()
	var rs := 0.0
	for i in range(n):
		rs += r[i] * r[i]
	var tol := maxf(1e-12, rs * 1e-12)
	for _it in range(max_iter):
		if rs <= tol:
			break
		var Ap := PackedFloat64Array()
		Ap.resize(n)
		for i in range(n):
			var s := 0.0
			var row := i * n
			for j in range(n):
				s += K[row + j] * p[j]
			Ap[i] = s
		var den := 0.0
		for i in range(n):
			den += p[i] * Ap[i]
		if absf(den) < 1e-18:
			break
		var alpha := rs / den
		for i in range(n):
			u[i] += alpha * p[i]
			r[i] -= alpha * Ap[i]
		var rs2 := 0.0
		for i in range(n):
			rs2 += r[i] * r[i]
		var beta := rs2 / rs
		for i in range(n):
			p[i] = r[i] + beta * p[i]
		rs = rs2
	return u


static func _disp(u: PackedFloat64Array, fi: int) -> Vector2:
	if fi < 0 or fi * 2 + 1 >= u.size():
		return Vector2.ZERO
	return Vector2(u[fi * 2], u[fi * 2 + 1])


static func _nearest_cell(cells: Array, p: Vector2) -> Vector2i:
	var best: Vector2i = cells[0]
	var bd := 1e30
	for c in cells:
		var dd: float = Vector2(c).distance_squared_to(p)
		if dd < bd:
			bd = dd
			best = c
	return best


static func _depth_of(n: int) -> int:
	var d := 0
	while (1 << (d + 1)) <= n:
		d += 1
	return d


static func _level(c: Vector2i, sup: Vector2i, lod_max: int, falloff: int) -> int:
	var d := float(maxi(absi(c.x - sup.x), absi(c.y - sup.y)))
	var lvl := lod_max
	var acc := 0.0
	while lvl > 1:
		acc += float(falloff) / float(lvl)
		if d <= acc:
			return lvl
		lvl >>= 1
	return 1


static func _key(p: Vector2) -> Vector2:
	return Vector2(snappedf(p.x, 0.0001), snappedf(p.y, 0.0001))


static func _subdiv(c: Vector2i, depth: int) -> Array:
	var tl := Vector2(c.x - 0.5, c.y - 0.5)
	var tr := Vector2(c.x + 0.5, c.y - 0.5)
	var br := Vector2(c.x + 0.5, c.y + 0.5)
	var bl := Vector2(c.x - 0.5, c.y + 0.5)
	# 最低一级：对角线切 2 个三角形
	var tris: Array = [[tl, tr, br], [tl, br, bl]]
	for _d in range(depth):
		var nxt: Array = []
		for t in tris:
			var a: Vector2 = t[0]
			var b: Vector2 = t[1]
			var c2: Vector2 = t[2]
			var mab := (a + b) * 0.5
			var mbc := (b + c2) * 0.5
			var mca := (c2 + a) * 0.5
			nxt.append([a, mab, mca])
			nxt.append([mab, b, mbc])
			nxt.append([mca, mbc, c2])
			nxt.append([mab, mbc, mca])
		tris = nxt
	return tris


static func _resplit(rods: Array, pos: Array[Vector2]) -> Array:
	var out: Array = []
	for e in rods:
		var a: int = e[0]
		var b: int = e[1]
		var pa: Vector2 = pos[a]
		var pb: Vector2 = pos[b]
		var d := pb - pa
		var pts: Array = []
		for i in range(pos.size()):
			if i == a or i == b:
				continue
			var pp: Vector2 = pos[i]
			var t: float = (pp - pa).dot(d) / maxf(d.length_squared(), 0.001)
			if t <= 0.02 or t >= 0.98:
				continue
			if (pa + d * t).distance_to(pp) < 0.5:
				pts.append({"i": i, "t": t})
		pts.sort_custom(func(x, y): return x["t"] < y["t"])
		var chain: Array = [a]
		for e2 in pts:
			chain.append(int(e2["i"]))
		chain.append(b)
		for k in range(chain.size() - 1):
			out.append([chain[k], chain[k + 1]])
	return out
