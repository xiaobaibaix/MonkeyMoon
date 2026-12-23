# Monkey Shapes prototype (throwaway)
# 猴块 = 单位正方形拼成的俄罗斯方块形状；挂点 = 方块边的中点
extends Node2D

const U := 80.0

@export_group("吸附半径")
## 挂点吸附半径（像素）：松手时锚点离树枝挂点这么近就吸上
@export_range(0.0, 200.0, 1.0) var 吸附半径 := 64.0
## 贴到树枝杆身的吸附半径（像素）
@export_range(0.0, 400.0, 2.0) var 树枝吸附半径 := 170.0
## 贴到另一只猴子身上的吸附半径（像素）
@export_range(0.0, 500.0, 2.0) var 猴子吸附半径 := 220.0

@export_group("物理阻尼与铰点")
## 还没进入静置候选时的线性阻尼（速度还快，正在摆）。
@export_range(0.0, 20.0, 0.05) var 摆动线性阻尼 := 0.3
## 还没进入静置候选时的角阻尼。
@export_range(0.0, 30.0, 0.1) var 摆动角阻尼 := 0.8
## 速度已低于静置入口后换成的大线性阻尼，用来尽快收住残余抖动。
@export_range(0.0, 20.0, 0.1) var 静置线性阻尼 := 4.0
## 速度已低于静置入口后换成的大角阻尼。
@export_range(0.0, 30.0, 0.1) var 静置角阻尼 := 8.0
## 相连块铰点的弹簧轴软度（PinJoint2D.softness）。0 = 硬铰，接缝碰撞会把铰点顶死（几乎转不动）；
## 2 = 默认：接缝让开约 19px、自由摆动相对峰值约 0.21 rad（~12°）；越大越软。树枝挂点不受此值影响。
@export_range(0.0, 8.0, 0.05) var 铰点软度 := 2.0:
	set(v):
		铰点软度 = v
		_apply_joint_softness()

@export_group("静置休眠")
## 静置休眠的入口：同时慢于这两个阈值，才认为“可能静下来了”。
## 这只是入口条件，不是结论——还要看下面窗口内的位姿有没有漂移。
@export_range(0.0, 40.0, 0.5) var 静置线速度 := 12.0
@export_range(0.0, 3.0, 0.05) var 静置角速度 := 0.5
## 静置窗口必须持续这么久（按 delta 的秒数累计，和物理帧率无关）。
## 窗口里速度超标、位姿漂移超标任何一项，都会清零重计，不是挂上后固定等这么久。
@export_range(0.05, 3.0, 0.05) var 静置时长 := 1.0
## 窗口内的位姿漂移上限：起点到当前，原点位移超过 1.5px 或转角超过 0.5° 就不算静置。
## 很慢但仍有幅度的长摆会在窗口内漂移超标 → 清零；只有幅度已小到看不见才会睡。
@export_range(0.0, 8.0, 0.1) var 静置位移 := 1.5
## 以“度”对外（滑杆/检查器都是这个单位），比较前再转弧度。
@export_range(0.0, 3.0, 0.05) var 静置转角度 := 0.5

const PieceLatticeLib := preload("res://src/game/lattice.gd")

var pieces: Array = []
var slots: Array = []
var joints: Array = []
var connections_info: Array = []
var connections := 0
var won := false
@export_group("调试")
## 显示所有猴子的内部杆网；在编辑器“远程”检查器里开关（手机上不依赖按键）
@export var 显示受力框架 := false:
	set(v):
		显示受力框架 = v
		if has_node("Pieces"):
			for p in $Pieces.get_children():
				if p is RigidBody2D and p.get("显示杆网") != null:
					p.显示杆网 = v
var dragging: RigidBody2D = null
var drag_offset := Vector2.ZERO


func _ready() -> void:
	slots.clear()
	for node in $Slots.get_children():
		if node is StaticBody2D:
			slots.append({"node": node, "pos": node.position, "used": false})
	pieces = []
	for node in $Pieces.get_children():
		if node is RigidBody2D:
			pieces.append(node)
			node.params_changed.connect(_recompute_stress)
			# 睡着且带 PinJoint 的刚体被撞时，Godot 不会自动唤醒（实测 X 已压到 L 上仍 sleeping）。
			# 醒着的一方进入接触会收到 body_entered；借这个信号把被撞的整条连通链叫醒。
			node.contact_monitor = true
			node.max_contacts_reported = 4
			node.body_entered.connect(_on_piece_body_entered.bind(node))
	_update_status()
	$UI/TuneButton.pressed.connect(toggle_tuning_panel)
	_update_tune_button()
	var args := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	_recompute_stress.call_deferred()
	if "--stress-demo" in args or "--frame-demo" in args:
		显示受力框架 = true
		_demo_attach.call_deferred()
	queue_redraw()


func _update_status() -> void:
	var label: Label = $UI/Status
	if label != null:
		label.text = "连接 %d · 拖动时 Q/E 旋转 · R 重开" % connections


func toggle_tuning_panel() -> void:
	var panel: Control = $UI/TuningPanel
	panel.visible = not panel.visible
	if panel.visible:
		$UI/FluffPanel.visible = false
	_update_tune_button()


func toggle_fluff_panel() -> void:
	var panel: Control = $UI/FluffPanel
	panel.visible = not panel.visible
	if panel.visible:
		$UI/TuningPanel.visible = false
	_update_tune_button()


func _update_tune_button() -> void:
	var button: Button = $UI/TuneButton
	button.text = "收起调参 (F1)" if $UI/TuningPanel.visible else "调参 (F1)"


func _draw() -> void:
	# 关节白点画在已焊到软体节点的挂点上（anchor_world），而不是停在 PinJoint2D 的落点：
	# 铰点会随摇摆和软体形变移动，直接画节点就会留下一串和块脱开的幽灵白点。
	for rec in connections_info:
		var a = rec["a"]
		if a == null or not is_instance_valid(a):
			continue
		var idx: int = rec["a_idx"]
		if idx < 0 or idx >= a.anchors.size():
			continue
		draw_circle(a.anchor_world(a.anchors[idx]), 6.0, Color("#ffffff"))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if won:
				return
			_try_pick(event.position)
		else:
			_try_drop(event.position)
	elif event is InputEventMouseMotion and dragging != null:
		dragging.position = event.position + drag_offset
		queue_redraw()
	elif event is InputEventKey and event.pressed:
		if event.keycode == KEY_F1 and not event.echo:
			toggle_tuning_panel()
		elif event.keycode == KEY_F2 and not event.echo:
			toggle_fluff_panel()
		elif event.keycode == KEY_R:
			get_tree().reload_current_scene()
		elif dragging != null and (event.keycode == KEY_Q or event.keycode == KEY_E):
			dragging.rotation += -PI / 2.0 if event.keycode == KEY_Q else PI / 2.0
			queue_redraw()


func _try_pick(mouse_pos: Vector2) -> void:
	for p in pieces:
		if p.has_meta("joint"):
			continue
		if p.contains_local(p.to_local(mouse_pos)):
			dragging = p
			p.freeze = true
			p.freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
			p.linear_velocity = Vector2.ZERO
			drag_offset = p.position - mouse_pos
			queue_redraw()
			return


func _try_drop(mouse_pos: Vector2) -> void:
	var p: RigidBody2D = dragging
	dragging = null
	if p == null:
		return
	var piece_pos := p.position
	var best := _best_snap(p, piece_pos, 吸附半径)
	if best.is_empty():
		best = _best_snap(p, piece_pos, 树枝吸附半径)
	if best.is_empty():
		best = _best_snap(p, piece_pos, 猴子吸附半径)
	if best.is_empty():
		p.freeze = false
		queue_redraw()
		return
	_attach(p, best)


func _best_snap(p: RigidBody2D, piece_pos: Vector2, radius: float) -> Dictionary:
	var best := {}
	var best_score := radius
	for s in slots:
		if s["used"]:
			continue
		for a in p.free_anchors():
			var cand: Vector2 = s["pos"] - a["off"].rotated(p.rotation)
			var disp: float = cand.distance_to(piece_pos)
			if disp < best_score and not _overlaps(p, cand):
				best_score = disp
				best = {"anchor": a, "target": s["node"], "target_kind": "slot", "pos": s["pos"], "piece_pos": cand}
	for q in pieces:
		if q == p:
			continue
		for a in p.free_anchors():
			for b in q.free_anchors():
				# 两个挂点的朝向必须相对（面对面），否则两块身体会挤在同一侧
				var na: Vector2 = a["normal"].rotated(p.rotation)
				var nb: Vector2 = b["normal"].rotated(q.rotation)
				if na.dot(nb) > -0.2:
					continue
				var wb: Vector2 = q.anchor_world(b)
				var cand2: Vector2 = wb - a["off"].rotated(p.rotation)
				var disp2: float = cand2.distance_to(piece_pos)
				if disp2 < best_score and not _overlaps(p, cand2):
					best_score = disp2
					best = {"anchor": a, "target": q, "target_kind": "piece", "target_anchor": b, "pos": wb, "piece_pos": cand2}
	return best


func _attach(p: RigidBody2D, best: Dictionary) -> void:
	p.position = best["piece_pos"]
	p.linear_velocity = Vector2.ZERO
	p.angular_velocity = 0.02
	p.freeze = false
	p.sleeping = false
	_reset_quiet(p)   # 清掉休眠窗口：否则下一 tick 就可能被旧窗口按回去
	p.can_sleep = false   # 由下面的静置判定统一放行；否则软框架还在抖、刚体静止时引擎 0.5s 就抢先睡了
	if best["target_kind"] == "piece":
		best["target"].sleeping = false
		_reset_quiet(best["target"])
	var anchor: Dictionary = best["anchor"]
	anchor["used"] = true
	p.pin_used_anchors()
	var joint := PinJoint2D.new()
	# 弹簧轴：留一点软度，接缝碰撞时铰点能“让开”几像素再回弹（真软体后实测 2.0：相对摆动峰值 ~0.21 rad、
	# 锚点让开 ~19px、接缝无穿模，整链最后一起入睡）。0 会被碰撞顶死；更大明显松散。
	# 只给块间铰点软度；树枝挂点保持刚性，否则整串猴子会从枝上拉长。
	joint.softness = 铰点软度 if best["target_kind"] == "piece" else 0.0
	# 相连块保留碰撞（disable_collision=false）：关掉会直接穿模（上一版已被用户打回）
	joint.disable_collision = false
	joint.position = best["pos"]
	add_child(joint)
	joint.node_a = joint.get_path_to(p)
	if best["target_kind"] == "slot":
		for s in slots:
			if s["node"] == best["target"]:
				s["used"] = true
				var snode: StaticBody2D = s["node"]
				snode.set("used", true)
				snode.queue_redraw()
				joint.node_b = joint.get_path_to(snode)
				break
	else:
		var b: Dictionary = best["target_anchor"]
		b["used"] = true
		best["target"].pin_used_anchors()
		joint.node_b = joint.get_path_to(best["target"])
	p.set_meta("joint", joint)
	joints.append(joint)
	var rec := {"a": p, "a_idx": p.anchors.find(anchor), "b_kind": best["target_kind"]}
	if best["target_kind"] == "slot":
		rec["b"] = null
		rec["b_idx"] = -1
	else:
		rec["b"] = best["target"]
		rec["b_idx"] = best["target"].anchors.find(best["target_anchor"])
	connections_info.append(rec)
	connections += 1
	# 新块挂上来会改变整条链的受力：整条连通链都要醒。只醒直接目标的话，上游还在睡的块
	# 会被物理引擎当成固定点（sleeping），新加的块看起来就完全带不动老结构。
	_wake_component(p)
	_update_status()
	_mark_stress_ancestors(p)
	queue_redraw()


func _wake_component(p: RigidBody2D) -> void:
	# 从 p 出发，沿已有连接做无向遍历，把整条连通链唤醒并清掉休眠计时。
	var stack: Array = [p]
	var seen := {}
	while not stack.is_empty():
		var q: RigidBody2D = stack.pop_back()
		if seen.has(q) or not is_instance_valid(q):
			continue
		seen[q] = true
		q.sleeping = false
		_reset_quiet(q)
		for r in connections_info:
			if r["b_kind"] != "piece" or r["b"] == null:
				continue
			if r["a"] == q:
				stack.append(r["b"])
			elif r["b"] == q:
				stack.append(r["a"])


func wake_all() -> void:
	# 调参面板改了重力/摩擦/阻尼/软度后调用：睡着的块不会读到新参数，也看不到变化。
	# 逐个从自己出发把所在连通链叫醒（每个块都会清 quiet 窗口，重新开始静置观察）。
	for p in pieces:
		_wake_component(p)


func _apply_joint_softness() -> void:
	# 运行时改铰点软度：已存在的块间铰点立即更新；树枝挂点永远保持刚性（0）。
	if not is_node_ready():
		return
	for i in range(mini(joints.size(), connections_info.size())):
		if connections_info[i]["b_kind"] == "piece" and is_instance_valid(joints[i]):
			joints[i].softness = 铰点软度


func _on_piece_body_entered(other: Node, p: RigidBody2D) -> void:
	# 被撞的一方在睡：它自己的接触信号不会发出来（睡着时没有 event），醒着的一方会发。
	# 只对“进入接触”的瞬间唤醒，不每帧强制；之后安静满 1s 仍会再睡。
	if not (other is RigidBody2D):
		return
	if other.sleeping:
		_wake_component(other)
	elif p.sleeping:
		_wake_component(p)


func _anchor_cell(p: RigidBody2D, off: Vector2) -> Vector2i:
	var best: Vector2i = Vector2i.ZERO
	var bd := 1e9
	for c in p.cells:
		var d: float = Vector2(c.x, c.y).distance_squared_to(off / U)
		if d < bd:
			bd = d
			best = c
	return best


func _piece_weight(p: RigidBody2D, memo: Dictionary) -> float:
	if memo.has(p):
		return memo[p]
	var w := float(p.cells.size())
	for r in connections_info:
		if r["b_kind"] != "piece":
			continue
		var child = null
		if r["a"] == p:
			child = r["b"]
		elif r["b"] == p:
			child = r["a"]
		if child == null:
			continue
		if _parent_of(child) == p:
			w += _piece_weight(child, memo)
	memo[p] = w
	return w


func _parent_of(p: RigidBody2D):
	for r in connections_info:
		if r["b_kind"] != "piece":
			continue
		if r["a"] == p:
			return r["b"]   # 近似：先连上的当父
	return null


func _reset_quiet(p: RigidBody2D) -> void:
	# 新窗口从当前姿态起算；quiet_time 是秒，不是帧数。
	p.set_meta("quiet_time", 0.0)
	p.set_meta("quiet_pos", p.position)
	p.set_meta("quiet_rot", p.rotation)


# 软体各自的静置窗口会错开：只让 q 到点的那一个先睡，另一个还会通过 PinJoint 把它拽醒。
# 因此只有同一条相连链的所有醒着的块都过了窗口，才整链一起睡。
func _component_all_ready(p: RigidBody2D, ready: Dictionary) -> bool:
	var stack: Array = [p]
	var seen := {}
	while not stack.is_empty():
		var q: RigidBody2D = stack.pop_back()
		if seen.has(q) or not is_instance_valid(q):
			continue
		seen[q] = true
		if q.freeze or q == dragging:
			return false
		if not q.sleeping and not ready.has(q):
			return false
		for r in connections_info:
			if r["b_kind"] != "piece" or r["b"] == null:
				continue
			if r["a"] == q:
				stack.append(r["b"])
			elif r["b"] == q:
				stack.append(r["a"])
	return true


func _physics_process(delta: float) -> void:
	_stress_tick()
	# 休眠看状态，不是看时间到没到：入口速度 + 窗口内位姿漂移 + 连续达标 delta 秒。
	# 任何一项不达标都会清零重计；拖动/挂接（_wake_component）也清零。
	for p in pieces:
		if p.freeze or p == dragging:
			p.can_sleep = false
			_reset_quiet(p)
			continue
		if p.sleeping:
			continue
		p.can_sleep = false
		var slow: bool = p.linear_velocity.length() < 静置线速度 and absf(p.angular_velocity) < 静置角速度 \
			and (not p.soft_was_active or p.soft_motion < 静置线速度)
		var q: float = float(p.get_meta("quiet_time", 0.0))
		var drifted := false
		if slow and q > 0.0:
			drifted = p.position.distance_to(p.get_meta("quiet_pos")) > 静置位移 \
				or absf(angle_difference(p.rotation, float(p.get_meta("quiet_rot")))) > deg_to_rad(静置转角度)
		if slow and not drifted:
			if q <= 0.0:
				p.set_meta("quiet_pos", p.position)
				p.set_meta("quiet_rot", p.rotation)
			q = minf(q + delta, 静置时长)
		else:
			q = 0.0
			p.set_meta("quiet_pos", p.position)
			p.set_meta("quiet_rot", p.rotation)
		p.set_meta("quiet_time", q)
		# 摆动时的阻尼也要小：3.0 的角阻尼会让一次摆幅在一两秒内就衰减完，看不出“重力垂摆”
		p.linear_damp = 静置线性阻尼 if slow else 摆动线性阻尼
		p.angular_damp = 静置角阻尼 if slow else 摆动角阻尼
	# 先收齐所有已连续静置满窗口的块，再按连通链成组放行休眠。
	var quiet_ready := {}
	for p in pieces:
		if p.sleeping or p.freeze or p == dragging:
			continue
		if float(p.get_meta("quiet_time", 0.0)) >= 静置时长:
			quiet_ready[p] = true
	if not quiet_ready.is_empty():
		for p in pieces:
			if p.sleeping or not quiet_ready.has(p):
				continue
			if not _component_all_ready(p, quiet_ready):
				continue
			p.linear_velocity = Vector2.ZERO
			p.angular_velocity = 0.0
			p.can_sleep = true   # 静置窗口真正到点才让引擎休眠，且要先放行再置 sleeping
			p.sleeping = true



var _stress_parent := {}
var _stress_queue: Array = []
var _stress_need_parent := true


func _recompute_stress() -> void:
	# 参数改了：所有块标脏，分帧重算，避免一帧里算 5 块造成明显掉帧
	_stress_need_parent = true
	for p in pieces:
		if not _stress_queue.has(p):
			_stress_queue.append(p)


func _mark_stress_ancestors(p) -> void:
	# 新块挂上后，只有它自己和上游祖先的载荷变了；下游块的应力不变
	_stress_need_parent = true
	var cur = p
	var guard := 0
	while cur != null and guard < 64:
		guard += 1
		if not _stress_queue.has(cur):
			_stress_queue.append(cur)
		cur = _parent_of(cur)


func _build_parent_map() -> Dictionary:
	var parent := {}
	var queue: Array = []
	for r in connections_info:
		if r["b_kind"] == "slot":
			parent[r["a"]] = {"p": null, "anchor": r["a_idx"]}
			queue.append(r["a"])
	var guard := 0
	while not queue.is_empty() and guard < 64:
		guard += 1
		var p = queue.pop_front()
		for r in connections_info:
			if r["b_kind"] != "piece":
				continue
			var other = null
			var other_idx := -1
			if r["a"] == p:
				other = r["b"]
				other_idx = r["b_idx"]   # 另一头连到自己的那个锚点
			elif r["b"] == p:
				other = r["a"]
				other_idx = r["a_idx"]
			if other == null or parent.has(other):
				continue
			parent[other] = {"p": p, "anchor": other_idx}
			queue.append(other)
	return parent


func _stress_tick() -> void:
	if _stress_queue.is_empty():
		return
	if _stress_need_parent:
		_stress_parent = _build_parent_map()
		_stress_need_parent = false
	var t0 := Time.get_ticks_usec()
	while not _stress_queue.is_empty():
		# 先看预算再取下一块：以前做完一整块（60–100ms）才检查，8ms 形同虚设
		if Time.get_ticks_usec() - t0 > 3000:
			break
		var p = _stress_queue.pop_front()
		_build_lattice(p)


func _build_lattice(p) -> void:
	var parent := _stress_parent
	var memo: Dictionary = {}
	# 真软体的载荷因子：整棵子树重量 / 自身重量。每个节点仍然受同样的基重力，
	# 乘这个因子把挂在它下面的块的重量平摊到这一块的所有节点上。
	p.soft_load_scale = maxf(0.05, _piece_weight(p, memo) / maxf(1.0, float(p.cells.size())))
	if not parent.has(p):
		var dbg: Dictionary = PieceLattice.build(
			p.cells, p.anchors[0]["off"], [], p.网格细度,
			p.抗拉刚度, p.迭代次数, p.屈服轴力
		)
		p.set_lattice(dbg["nodes"], dbg["rods"], dbg["rod_ratio"], {})
		return
	var sup_off: Vector2 = p.anchors[parent[p]["anchor"]]["off"]
	var loads: Array = []
	for r in connections_info:
		if r["b_kind"] != "piece":
			continue
		var child = null
		var child_idx := -1
		if r["a"] == p:
			child = r["b"]
			child_idx = r["a_idx"]
		elif r["b"] == p:
			child = r["a"]
			child_idx = r["b_idx"]
		if child == null or parent.get(child, {}).get("p") != p:
			continue
		loads.append({"off": p.anchors[child_idx]["off"], "weight": _piece_weight(child, memo)})
	var fem: Dictionary = PieceLattice.build(
		p.cells, sup_off, loads, p.网格细度,
		p.抗拉刚度, p.迭代次数, p.屈服轴力
	)
	p.set_lattice(fem["nodes"], fem["rods"], fem["rod_ratio"], fem["cell_ratio"])


func _overlaps(p: RigidBody2D, cand: Vector2) -> bool:
	# 旋转也算进去：旧的 cell_rects 是不旋转的轴对齐框，转 90° 的块重叠了也判不出来。
	# 也不再排除吸附目标：连目标块都重叠的落点不合法（否则一挂上就被碰撞顶开）。
	var mine: Array = []
	for c in p.cells:
		mine.append(_cell_polygon(cand + (Vector2(c.x, c.y) * U).rotated(p.rotation), p.rotation))
	for q in pieces:
		if q == p:
			continue
		for c in q.cells:
			var their: PackedVector2Array = _cell_polygon(q.position + (Vector2(c.x, c.y) * U).rotated(q.rotation), q.rotation)
			var their_box := _polygon_bounds(their)
			for m in mine:
				if not their_box.intersects(_polygon_bounds(m)):
					continue
				for chunk in Geometry2D.intersect_polygons(m, their):
					if _polygon_area(chunk) > U * U * 0.5:
						return true
	return false


func _cell_polygon(center: Vector2, rot: float) -> PackedVector2Array:
	var hx: Vector2 = Vector2(U * 0.5, 0.0).rotated(rot)
	var hy: Vector2 = Vector2(0.0, U * 0.5).rotated(rot)
	return PackedVector2Array([center - hx - hy, center + hx - hy, center + hx + hy, center - hx + hy])


func _polygon_bounds(poly: PackedVector2Array) -> Rect2:
	var mn: Vector2 = poly[0]
	var mx: Vector2 = poly[0]
	for pt in poly:
		mn = mn.min(pt)
		mx = mx.max(pt)
	return Rect2(mn, mx - mn)


func _polygon_area(poly: PackedVector2Array) -> float:
	var a := 0.0
	for i in range(poly.size()):
		var j := (i + 1) % poly.size()
		a += poly[i].x * poly[j].y - poly[j].x * poly[i].y
	return absf(a) * 0.5


func debug_state() -> Dictionary:
	return {"connections": connections, "won": won, "joints": joints.size(), "pieces": pieces.size()}


func _demo_attach() -> void:
	var t: RigidBody2D = pieces[2]
	var a: Dictionary = t.anchors[0]
	var slot: Dictionary = slots[1]
	var best := {"anchor": a, "target": slot["node"], "target_kind": "slot",
		"pos": slot["pos"], "piece_pos": slot["pos"] - a["off"]}
	await get_tree().physics_frame
	_attach(t, best)
	if "--frame-demo" in OS.get_cmdline_args():
		return
	await get_tree().create_timer(1.5).timeout
	var i: RigidBody2D = pieces[0]
	var foot := {}
	for an in t.anchors:
		if an["normal"].y < -0.5:
			foot = an
	var ia: Dictionary = i.anchors[0]
	var world: Vector2 = t.anchor_world(foot)
	var best2 := {"anchor": ia, "target": t, "target_kind": "piece", "target_anchor": foot,
		"pos": world, "piece_pos": world - ia["off"]}
	_attach(i, best2)
	await get_tree().create_timer(1.0).timeout
	print("DEMO STATE ", debug_state(), " pos=", pieces[0].position, " ", pieces[2].position)
