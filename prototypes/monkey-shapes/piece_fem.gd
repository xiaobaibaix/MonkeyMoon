class_name PieceFEM
extends RefCounted
## 单块的桁架静力解：把块的格子拆成三角形，固定挂点，施加自身重量和下方子块的重量，
## 返回每一格的最大杆应力比（0..1 方便直接当颜色用）。

const U := 80.0
const EA := 4.0e6     # 杆轴向刚度（像素单位下的“截面”）
const LIMIT := 4.0    # 一根杆的承重上限，约等于 4 个格子的重量


## cells: Array[Vector2i]（格坐标）
## support_off: Vector2，挂点在块本地坐标（像素）
## loads: Array[{off: Vector2, weight: float}]，子块挂点位置与重量（格子数）
## 返回 {"cell_ratio": Dictionary[Vector2i, float], "max_ratio": float}
static func solve(cells: Array, support_off: Vector2, loads: Array) -> Dictionary:
	if cells.is_empty():
		return {"cell_ratio": {}, "max_ratio": 0.0}

	var index := {}          # Vector2i -> 节点序号
	var pos: Array[Vector2] = []
	for c in cells:
		for corner in [
			Vector2i(c.x, c.y), Vector2i(c.x + 1, c.y),
			Vector2i(c.x + 1, c.y + 1), Vector2i(c.x, c.y + 1),
		]:
			if not index.has(corner):
				index[corner] = pos.size()
				pos.append(Vector2(corner) * U)

	var edge_seen := {}
	var edges: Array = []   # [i, j]
	for c in cells:
		var a: Vector2i = Vector2i(c.x, c.y)
		var b: Vector2i = Vector2i(c.x + 1, c.y)
		var d: Vector2i = Vector2i(c.x + 1, c.y + 1)
		var e: Vector2i = Vector2i(c.x, c.y + 1)
		for tri in [[a, b, d], [a, d, e]]:
			for k in range(3):
				var i: int = index[tri[k]]
				var j: int = index[tri[(k + 1) % 3]]
				var key: int = mini(i, j) * 100000 + maxi(i, j)
				if edge_seen.has(key):
					continue
				edge_seen[key] = true
				edges.append([i, j])

	# 重量：每格按 1/4 分到四角，子块重量落在离挂点最近的节点
	var nodal_load: Array[float] = []
	nodal_load.resize(pos.size())
	nodal_load.fill(0.0)
	var cell_mass := 1.0
	for c in cells:
		for corner in [
			Vector2i(c.x, c.y), Vector2i(c.x + 1, c.y),
			Vector2i(c.x + 1, c.y + 1), Vector2i(c.x, c.y + 1),
		]:
			nodal_load[index[corner]] += cell_mass * 0.25
	for l in loads:
		var tgt: Vector2 = l["off"]
		var best := 0
		var bd := 1e30
		for i in range(pos.size()):
			var dd: float = pos[i].distance_squared_to(tgt)
			if dd < bd:
				bd = dd
				best = i
		nodal_load[best] += float(l["weight"])

	# 固定点：离挂点最近的节点，再加一个邻近节点消除“绕挂点转动”的机构
	var fixed_a := 0
	var fd := 1e30
	for i in range(pos.size()):
		var dd: float = pos[i].distance_squared_to(support_off)
		if dd < fd:
			fd = dd
			fixed_a = i
	var fixed_b := -1
	var bd2 := 1e30
	for i in range(pos.size()):
		if i == fixed_a:
			continue
		var dd2: float = pos[i].distance_squared_to(pos[fixed_a])
		if dd2 > (U * 0.5) * (U * 0.5) and dd2 < bd2:
			bd2 = dd2
			fixed_b = i

	var free_of: Array[int] = []
	free_of.resize(pos.size())
	free_of.fill(-1)
	var free_nodes: Array[int] = []
	for i in range(pos.size()):
		if i == fixed_a or i == fixed_b:
			continue
		free_of[i] = free_nodes.size()
		free_nodes.append(i)
	var nf := free_nodes.size()
	if nf == 0:
		return {"cell_ratio": {}, "max_ratio": 0.0}
	var nd := nf * 2

	# 稠密刚度矩阵（单块最多几十个节点）
	var K: Array[PackedFloat64Array] = []
	K.resize(nd)
	for i in range(nd):
		K[i] = PackedFloat64Array()
		K[i].resize(nd)
		K[i].fill(0.0)
	var F := PackedFloat64Array()
	F.resize(nd)
	F.fill(0.0)

	# 杆的 4x4 刚度块：k * [nn^T, -nn^T; -nn^T, nn^T]
	for e in edges:
		var i: int = e[0]
		var j: int = e[1]
		var d: Vector2 = pos[j] - pos[i]
		var L: float = d.length()
		if L < 1e-6:
			continue
		var n: Vector2 = d / L
		var k: float = EA / L
		var blk := [
			[k * n.x * n.x, k * n.x * n.y],
			[k * n.y * n.x, k * n.y * n.y],
		]
		var fi: int = free_of[i]
		var fj: int = free_of[j]
		var pairs := []
		if fi >= 0:
			pairs.append([fi, fi, 1.0])
		if fj >= 0:
			pairs.append([fj, fj, 1.0])
		if fi >= 0 and fj >= 0:
			pairs.append([fi, fj, -1.0])
			pairs.append([fj, fi, -1.0])
		for pr in pairs:
			var di: int = pr[0] * 2
			var dj: int = pr[1] * 2
			var sgn: float = pr[2]
			for a in range(2):
				for b in range(2):
					K[di + a][dj + b] += sgn * blk[a][b]

	# 载荷：只有 y 向，向下为负
	for i in range(nf):
		F[i * 2 + 1] = -nodal_load[free_nodes[i]]

	# 共轭梯度
	var u := PackedFloat64Array()
	u.resize(nd)
	u.fill(0.0)
	var r := F.duplicate()
	var p := r.duplicate()
	var rs := _dot(r, r)
	var tol := maxf(1e-10, rs * 1e-12)
	for it in range(200):
		if rs <= tol:
			break
		var Ap := _matvec(K, p)
		var denom := _dot(p, Ap)
		if absf(denom) < 1e-18:
			break
		var alpha := rs / denom
		for i in range(nd):
			u[i] += alpha * p[i]
			r[i] -= alpha * Ap[i]
		var rs_new := _dot(r, r)
		var beta := rs_new / rs
		for i in range(nd):
			p[i] = r[i] + beta * p[i]
		rs = rs_new

	# 每根杆的轴向力（伸长受拉为正；这里取绝对值比上限）
	var rod_force := {}
	for e in edges:
		var i: int = e[0]
		var j: int = e[1]
		var d: Vector2 = pos[j] - pos[i]
		var L: float = d.length()
		if L < 1e-6:
			continue
		var n: Vector2 = d / L
		var ui := _node_disp(u, free_of[i])
		var uj := _node_disp(u, free_of[j])
		var du := uj - ui
		rod_force[e] = (EA / L) * du.dot(n)

	var cell_ratio := {}
	var max_ratio := 0.0
	for c in cells:
		var mx := 0.0
		var corners: Array = [
			index[Vector2i(c.x, c.y)], index[Vector2i(c.x + 1, c.y)],
			index[Vector2i(c.x + 1, c.y + 1)], index[Vector2i(c.x, c.y + 1)],
		]
		for e in edges:
			if not (corners.has(e[0]) or corners.has(e[1])):
				continue
			var f: float = absf(rod_force.get(e, 0.0))
			mx = maxf(mx, f / LIMIT)
		cell_ratio[c] = clampf(mx, 0.0, 1.0)
		max_ratio = maxf(max_ratio, mx)
	return {"cell_ratio": cell_ratio, "max_ratio": max_ratio}


static func _node_disp(u: PackedFloat64Array, fi: int) -> Vector2:
	if fi < 0:
		return Vector2.ZERO
	return Vector2(u[fi * 2], u[fi * 2 + 1])


static func _dot(a: PackedFloat64Array, b: PackedFloat64Array) -> float:
	var s := 0.0
	for i in range(a.size()):
		s += a[i] * b[i]
	return s


static func _matvec(K: Array[PackedFloat64Array], x: PackedFloat64Array) -> PackedFloat64Array:
	var n := x.size()
	var y := PackedFloat64Array()
	y.resize(n)
	for i in range(n):
		var row: PackedFloat64Array = K[i]
		var s := 0.0
		for j in range(n):
			s += row[j] * x[j]
		y[i] = s
	return y
