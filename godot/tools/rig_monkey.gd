extends SceneTree
## 给 tomk 的 CC0 卡通猴加手指骨（一次性工具，产物是 monkey_rigged.scn）。
##
## 模型的手本来就有三根分开的手指，但全绑在 b_*_Hand2 一根骨上（只能整只手一起动）。
## 这里在 Hand2 下面加 3 指 × 2 节 = 6 根骨（每只手），并按顶点位置把手指那部分
## 顶点从 Hand2 重新分配到手指骨（指根 / 指节处平滑过渡）。
##
## 跑法：
##   Godot --headless --path godot --script res://tools/rig_monkey.gd
## 产物：godot/assets/models/monkey_tomk/monkey_rigged.scn（不改原 FBX）

const SRC := "res://assets/models/monkey_tomk/monkey.FBX"
const DST := "res://assets/models/monkey_tomk/monkey_rigged.scn"
## 身体 surface（手指顶点都在这张网格上）
const BODY_SURFACE := 2
## 手指在 Hand2 局部坐标里的分布：x = 从掌根指向指尖，z = 三指张开的横向，y = 掌心法向
## （数值来自 rig 探测：三根手指在 z 上分成三段）
const FINGER_Z_SPLIT: Array = [-0.15, 0.15]
## 指根过渡：x < X_START 还归 Hand2；x > X_END 完全归手指骨
const X_START := 0.08
const X_END := 0.16
## 指节（A→B）过渡半宽
const JOINT_BLEND := 0.03


func _init() -> void:
	var ps: PackedScene = load(SRC)
	if ps == null:
		push_error("加载失败: " + SRC)
		quit(1)
		return
	var inst: Node3D = ps.instantiate()
	var sk: Skeleton3D = inst.find_child("Skeleton3D", true, false) as Skeleton3D
	var mi: MeshInstance3D = sk.find_child("monkey", true, false) as MeshInstance3D
	if sk == null or mi == null:
		push_error("找不到 Skeleton3D / monkey 网格")
		quit(1)
		return
	var skin: Skin = mi.skin
	var mesh: ArrayMesh = mi.mesh as ArrayMesh
	if skin == null or mesh == null:
		push_error("模型没有 skin / ArrayMesh")
		quit(1)
		return
	print("[rig] 原骨骼数=", sk.get_bone_count(), " skin binds=", skin.get_bind_count())

	# 数组只改一次：把 body surface 的 bones/weights 拿出来改
	var arr: Array = mesh.surface_get_arrays(BODY_SURFACE)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var per: int = bones.size() / verts.size()
	print("[rig] body verts=", verts.size(), " 每顶点骨数=", per)

	for side in ["Left", "Right"]:
		var hand2_bone: int = sk.find_bone("b_%s_Hand2" % side)
		if hand2_bone < 0:
			push_error("找不到 b_%s_Hand2" % side)
			quit(1)
			return
		var hand2_bind: int = _bind_of(skin, "b_%s_Hand2" % side)
		var bp: Transform3D = skin.get_bind_pose(hand2_bind)
		var hand2_rest: Transform3D = sk.get_bone_global_rest(hand2_bone)
		# FBX 导入的 bind 约定：g_rest * bind = 固定的“模型→骨架”旋转 R（不是单位阵）。
		# 新骨的 bind 必须沿用同一约定：bind = g_rest^-1 * R，否则静止姿势就会变形。
		var rest_to_skin: Transform3D = hand2_rest * bp
		# 找 dominant = Hand2 的顶点
		var idxs: Array[int] = []
		for vi in range(verts.size()):
			var best := 0.0
			var bi := -1
			for k in range(per):
				var w: float = weights[vi * per + k]
				if w > best:
					best = w
					bi = bones[vi * per + k]
			if bi == hand2_bind:
				idxs.append(vi)
		# 按 z 分三根手指
		var fingers: Array = [[], [], []]
		for vi in idxs:
			var p: Vector3 = bp * verts[vi]
			var fi: int = 0 if p.z < FINGER_Z_SPLIT[0] else (1 if p.z < FINGER_Z_SPLIT[1] else 2)
			fingers[fi].append(vi)
		print("[rig] %s Hand2 顶点=%d 三指=%d/%d/%d" % [side, idxs.size(), fingers[0].size(), fingers[1].size(), fingers[2].size()])

		for fi in range(3):
			var vs: Array = fingers[fi]
			if vs.is_empty():
				continue
			# 指尖 = 该指 x 最大的顶点；指根 = x 最小处
			var x_max := -INF
			for vi in vs:
				x_max = maxf(x_max, (bp * verts[vi]).x)
			var x_root: float = X_START + 0.02
			var x_mid: float = (x_root + x_max) * 0.5
			var root_pts: Array = []
			var mid_pts: Array = []
			var tip_pts: Array = []
			for vi in vs:
				var p: Vector3 = bp * verts[vi]
				if absf(p.x - x_root) < 0.035:
					root_pts.append(p)
				if absf(p.x - x_mid) < 0.035:
					mid_pts.append(p)
				if p.x > x_max - 0.04:
					tip_pts.append(p)
			var root_local: Vector3 = _mean(root_pts) if not root_pts.is_empty() else Vector3(x_root, 0.0, 0.0)
			var mid_local: Vector3 = _mean(mid_pts) if not mid_pts.is_empty() else Vector3(x_mid, root_local.y, root_local.z)
			var tip_local: Vector3 = _mean(tip_pts) if not tip_pts.is_empty() else Vector3(x_max, mid_local.y, mid_local.z)
			root_local.x = x_root
			mid_local.x = x_mid
			tip_local.x = x_max

			var name_a := "b_%s_Finger%dA" % [side, fi + 1]
			var name_b := "b_%s_Finger%dB" % [side, fi + 1]
			var rest_a_global := Transform3D(hand2_rest.basis, hand2_rest * root_local)
			var rest_b_global := Transform3D(hand2_rest.basis, hand2_rest * mid_local)
			var ia: int = _add_bone(sk, name_a, hand2_bone, rest_a_global)
			var ib: int = _add_bone(sk, name_b, ia, rest_b_global)
			var bind_a: int = _add_bind(skin, ia, rest_a_global, rest_to_skin)
			var bind_b: int = _add_bind(skin, ib, rest_b_global, rest_to_skin)
			print("[rig]  %s: 根=%s 中=%s 尖=%s  → 骨 %d/%d" % [name_a, root_local, mid_local, tip_local, ia, ib])

			# 重新分配这根手指的顶点权重
			for vi in vs:
				var p: Vector3 = bp * verts[vi]
				var w_f: float = smoothstep(X_START, X_END, p.x)
				if w_f <= 0.0:
					continue
				# A/B 两节：x 过了 x_mid 交给 B
				var w_b: float = smoothstep(x_mid - JOINT_BLEND, x_mid + JOINT_BLEND, p.x)
				var w_a: float = w_f * (1.0 - w_b)
				var w_b2: float = w_f * w_b
				# 写 3 个槽：A 节 / B 节 / Hand2（指根过渡）
				bones[vi * per + 0] = bind_a
				weights[vi * per + 0] = w_a
				bones[vi * per + 1] = bind_b
				weights[vi * per + 1] = w_b2
				bones[vi * per + 2] = hand2_bind
				weights[vi * per + 2] = 1.0 - w_f
				for k in range(3, per):
					weights[vi * per + k] = 0.0

	arr[Mesh.ARRAY_BONES] = bones
	arr[Mesh.ARRAY_WEIGHTS] = weights
	# 重建网格（其余 surface 原样）
	var new_mesh := ArrayMesh.new()
	for s in range(mesh.get_surface_count()):
		if s == BODY_SURFACE:
			new_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		else:
			new_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(s))
		new_mesh.surface_set_material(s, mesh.surface_get_material(s))
		new_mesh.surface_set_name(s, mesh.surface_get_name(s))
	mi.mesh = new_mesh
	print("[rig] 新骨骼数=", sk.get_bone_count(), " skin binds=", skin.get_bind_count())

	var packed := PackedScene.new()
	var err: int = packed.pack(inst)
	if err != OK:
		push_error("pack 失败: %d" % err)
		quit(1)
		return
	err = ResourceSaver.save(packed, DST)
	print("[rig] 保存 ", DST, " → err=", err)
	quit(0 if err == OK else 1)


func _bind_of(skin: Skin, bone_name: String) -> int:
	for i in range(skin.get_bind_count()):
		if skin.get_bind_name(i) == bone_name:
			return i
	return -1


func _add_bone(sk: Skeleton3D, name: String, parent_idx: int, rest_global: Transform3D) -> int:
	var idx: int = sk.add_bone(name)
	sk.set_bone_parent(idx, parent_idx)
	# rest 是「相对父骨的局部静止变换」
	var parent_rest: Transform3D = sk.get_bone_global_rest(parent_idx) if parent_idx >= 0 else Transform3D.IDENTITY
	sk.set_bone_rest(idx, parent_rest.affine_inverse() * rest_global)
	return idx


func _add_bind(skin: Skin, bone_idx: int, rest_global: Transform3D, rest_to_skin: Transform3D) -> int:
	skin.add_bind(bone_idx, rest_global.affine_inverse() * rest_to_skin)
	return skin.get_bind_count() - 1


func _mean(pts: Array) -> Vector3:
	var s := Vector3.ZERO
	for p in pts:
		s += p
	return s / float(pts.size())
