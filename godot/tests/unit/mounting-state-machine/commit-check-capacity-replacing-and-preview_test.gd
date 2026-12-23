extends GdUnitTestSuite
## Story 004 — commit_check 的容量、占用、成环、replacing_joint 与预览 load（TR-mounting-fsm-010 / 011）。
## GDD: design/gdd/mounting-state-machine.md R11b；design/gdd/load-solver.md R2/F2（C_eff 属承重方）、
##   R4/F5（preview_ratio 八键）与 F6（supporter 折半）。
## 纯 RefCounted/Dictionary 夹具：无 Node、无时钟、无场景、无外部 IO。

const NODE_STATE_PRE_PLACED := ChainModel.NODE_STATE_PRE_PLACED
const NODE_STATE_MOUNTED := ChainModel.NODE_STATE_MOUNTED

const JOINT_STATE_STABLE := ChainModel.JOINT_STATE_STABLE

const PREVIEW_KEYS := [
	"target_tenths", "target_c_tenths", "target_band",
	"parent_tenths", "parent_c_tenths", "parent_band",
	"worst_band", "worst_joint_id",
]


func _controller() -> MountingController:
	return MountingController.new()


## 运行时 Port 形状（同 LevelGeometry._make_port / ports_at）。
func _port(owner_id: String, port_type: String = "HAND", anchor_grid: Vector2 = Vector2.ZERO) -> Dictionary:
	return {
		"id": LevelGeometry.port_id(owner_id, port_type),
		"type": port_type,
		"owner_id": owner_id,
		"anchor_pos": LevelGeometry.to_world_px(anchor_grid),
		"anchor_grid": anchor_grid,
		"normal": Vector2.UP,
		"accepts": LevelGeometry.accepts_for(port_type),
	}


## 只读指纹：节点/关节全图 + 记账 + 版本。任何「零写入」断言都比较它。
func _snapshot(c: MountingController) -> Dictionary:
	return {
		"nodes": c.chain.nodes.duplicate(true),
		"joints": c.chain.joints.duplicate(true),
		"used": c.used,
		"decoy_used": c.decoy_used,
		"chain_version": c.chain_version,
		"wind_active": c.wind_active,
		"terminal_won": c.terminal_won,
		"break_pending": c.break_pending,
		"timeout_closed": c.timeout_closed,
		"input_locked": c.input_locked,
		"last_win": c.last_win,
	}


## 挂在枝上的父节点（MOUNTED，关节 `j_<id>`：br:root → parent）。
func _mounted_parent(c: MountingController, node_id: String, kind_id: String,
		sick: bool = false, x: float = 0.0) -> Dictionary:
	var p := c.add_node(node_id, kind_id, false, sick, NODE_STATE_MOUNTED)
	p["position"] = Vector2(x, 0.0)
	var j := c.add_joint("j_" + node_id, "br:root", node_id, "", JOINT_STATE_STABLE)
	j["parent_port_id"] = "br:root:HAND"
	j["parent_anchor"] = Vector2(x, -2.0)
	return p


## 把 child 以 MOUNTED 状态挂到 parent 的指定端口下（关节 `joint_id`）。
func _attach_child(c: MountingController, parent_id: String, child_id: String, kind_id: String,
		port_type: String, joint_id: String, anchor_grid: Vector2 = Vector2.ZERO) -> Dictionary:
	var child := c.add_node(child_id, kind_id, false, false, NODE_STATE_MOUNTED)
	child["position"] = Vector2.ZERO
	var j := c.add_joint(joint_id, "mn:" + parent_id, child_id, "", JOINT_STATE_STABLE)
	j["parent_port_id"] = LevelGeometry.port_id("mn:" + parent_id, port_type)
	j["parent_anchor"] = anchor_grid
	return j


## 按 kind 的手/尾锚点数给出端口序列（六 kind 的 max_children = hand_anchors + tail_anchors）。
func _kind_ports(kind_id: String) -> Array:
	match kind_id:
		"longtail":
			return ["HAND", "TAIL_A"]
		"twintail":
			return ["HAND", "TAIL_A", "TAIL_B"]
		_:
			return ["HAND"]


## 独立构造「挂好之后」的整链并调 #3 evaluate_all，取新关节的 JointEval（与 preview_ratio 同核）。
## 用于断言 preview 的 target_tenths/target_c_tenths 等于拿同样数据实挂后 #3 求出的 l_tenths/c_tenths。
func _post_commit_joint_eval(c: MountingController, port: Dictionary, child_kind: String) -> Dictionary:
	var nodes: Dictionary = c.chain.nodes.duplicate(true)
	var joints: Dictionary = c.chain.joints.duplicate(true)
	var parent_owner := String(port["owner_id"])
	var parent_key := parent_owner.substr(3)
	var ghost_pos := LevelGeometry.snap_center(port, child_kind)
	var kind: MonkeyKind = MonkeyCatalog.get_kind(child_kind)
	var anchor := Vector2(ghost_pos.x, ghost_pos.y + kind.length * 0.5)
	var new_joint := {
		"id": "jnew", "state": "STABLE", "window_left": 0, "window_total": 0,
		"parent_owner": parent_owner, "child_node": "NEW", "parent_port_id": String(port["id"]),
		"parent_anchor": anchor, "child_anchor": anchor, "supporter": "",
	}
	joints["jnew"] = new_joint
	nodes["NEW"] = {
		"id": "NEW", "kind_id": child_kind, "sick": false, "decoy": false,
		"state": "MOUNTED", "position": ghost_pos,
		"parent_joint": new_joint, "child_joints": [],
	}
	var parent_copy: Dictionary = (nodes[parent_key] as Dictionary).duplicate()
	var children: Array = (parent_copy.get("child_joints", []) as Array).duplicate()
	children.append(new_joint)
	parent_copy["child_joints"] = children
	nodes[parent_key] = parent_copy
	var evals := LoadEvaluator.new().evaluate_all(
		{"nodes": nodes, "joints": joints}, c.chain_version + 1, c.wind_active)
	return evals.get("jnew", {})


## 独立调 #3.preview_ratio：parent 节点、ghost 位置与 commit_check 相同，第 5 参传整链上下文。
func _preview_for(c: MountingController, parent_id: String, port: Dictionary, child_kind: String) -> Dictionary:
	var ghost_pos := LevelGeometry.snap_center(port, child_kind)
	return LoadEvaluator.new().preview_ratio(
		c.chain.nodes[parent_id], ghost_pos, child_kind, false,
		{"nodes": c.chain.nodes, "joints": c.chain.joints, "wind_active": c.wind_active})


# ---------------------------------------------------------------------------
# AC1 / AC2：tail 接任意 kind；hand 满 / 双尾猴 3 子后第 4 拒；六 kind 容量边界
# ---------------------------------------------------------------------------

func test_tail_anchor_takes_fat_and_hand_anchor_at_max_children_is_rejected() -> void:
	var c := _controller()
	_mounted_parent(c, "T", "twintail")
	c.add_node("F", "fat")
	var before := _snapshot(c)
	# TAIL 锚点 + fat 猴 → 接受（tail 接任意 kind）；预览值来自 #3：T 的 C=3.5，fat 的 w=2.0。
	var r_tail := c.commit_check("mn:T", "F", _port("mn:T", "TAIL_A", Vector2(0.0, -1.2)))
	assert_bool(r_tail.ok).is_true()
	assert_bool(r_tail.reason == CommitResult.NONE).is_true()
	assert_int(r_tail.allowed_load).is_equal(35)
	assert_int(r_tail.load_after).is_equal(20)
	assert_bool(_snapshot(c) == before).is_true()

	# HAND 锚点 + 已达 max_children（normal = 1）的父节点 → 拒绝。
	var n := _mounted_parent(c, "N", "normal", false, 20.0)
	_attach_child(c, "N", "A", "normal", "HAND", "jn", Vector2(20.0, -1.0))
	c.add_node("B", "normal")
	var before_hand := _snapshot(c)
	var r_hand := c.commit_check("mn:N", "B", _port("mn:N", "HAND", Vector2(20.0, -1.0)))
	assert_bool(r_hand.ok).is_false()
	assert_bool(r_hand.reason == CommitResult.PORT_TAKEN).is_true()
	assert_bool(_snapshot(c) == before_hand).is_true()


func test_twintail_three_children_rejects_fourth_connection() -> void:
	var c := _controller()
	_mounted_parent(c, "T", "twintail")
	var j1 := _attach_child(c, "T", "C1", "normal", "HAND", "j1", Vector2(0.0, -1.0))
	var j2 := _attach_child(c, "T", "C2", "normal", "TAIL_A", "j2", Vector2(-1.0, 0.5))
	var j3 := _attach_child(c, "T", "C3", "normal", "TAIL_B", "j3", Vector2(1.0, 0.5))
	c.add_node("C4", "normal")
	assert_int(c.child_count("T")).is_equal(3)
	var before := _snapshot(c)
	# 真实态：三个端口全被占 → 第 4 次吸附被拒（PORT_TAKEN）。
	var r := c.commit_check("mn:T", "C4", _port("mn:T", "HAND", Vector2(0.0, -1.0)))
	assert_bool(r.ok).is_false()
	assert_bool(r.reason == CommitResult.PORT_TAKEN).is_true()
	assert_bool(_snapshot(c) == before).is_true()
	# 单测「父容量」门本身：清空三个子关节的端口引用，端口不再算占用，
	# 此时 count=3 >= max_children(twintail)=3 → 仍 PORT_TAKEN（GDD R11b：容量拒沿用 PORT_TAKEN）。
	j1["parent_port_id"] = ""
	j2["parent_port_id"] = ""
	j3["parent_port_id"] = ""
	var r_cap := c.commit_check("mn:T", "C4", _port("mn:T", "HAND", Vector2(0.0, -1.0)))
	assert_bool(r_cap.ok).is_false()
	assert_bool(r_cap.reason == CommitResult.PORT_TAKEN).is_true()
	# 有一个子关节 BROKEN（不计入 child_count）→ 容量门放行，同一请求合法。
	j3["state"] = ChainModel.JOINT_STATE_BROKEN
	var r_ok := c.commit_check("mn:T", "C4", _port("mn:T", "HAND", Vector2(0.0, -1.0)))
	assert_bool(r_ok.ok).is_true()
	assert_bool(r_ok.reason == CommitResult.NONE).is_true()


func test_all_six_kinds_capacity_boundary_matches_max_children() -> void:
	var expected := {"baby": 1, "fat": 1, "longtail": 2, "normal": 1, "spring": 1, "twintail": 3}
	for kind_id in expected:
		var max_children: int = expected[kind_id]
		assert_int(MonkeyCatalog.max_children(kind_id)).is_equal(max_children)
		var ports := _kind_ports(kind_id)
		assert_int(ports.size()).is_equal(max_children)
		var c := _controller()
		_mounted_parent(c, "P", kind_id)
		# 差一个满：count = max-1，最后一个空端口上的下一子必须通过容量门。
		for i in range(max_children - 1):
			_attach_child(c, "P", "C%d" % i, "normal", String(ports[i]), "jc%d" % i, Vector2.ZERO)
		c.add_node("NEW", "normal")
		var r_ok := c.commit_check("mn:P", "NEW", _port("mn:P", String(ports[max_children - 1]), Vector2(0.0, -1.0)))
		assert_bool(r_ok.ok).is_true()
		# 挂满 max 子（端口引用清空以单独命中容量门，避免占用门抢先）→ 再吸附被拒 PORT_TAKEN。
		_attach_child(c, "P", "LAST", "normal", String(ports[max_children - 1]), "jl", Vector2.ZERO)
		for i in range(max_children - 1):
			c.chain.joints["jc%d" % i]["parent_port_id"] = ""
		c.chain.joints["jl"]["parent_port_id"] = ""
		assert_int(c.child_count("P")).is_equal(max_children)
		var before := _snapshot(c)
		var r_full := c.commit_check("mn:P", "NEW", _port("mn:P", String(ports[max_children - 1]), Vector2(0.0, -1.0)))
		assert_bool(r_full.ok).is_false()
		assert_bool(r_full.reason == CommitResult.PORT_TAKEN).is_true()
		assert_bool(_snapshot(c) == before).is_true()


# ---------------------------------------------------------------------------
# AC3：PORT_TAKEN / CYCLE / NOT_MOUNTED / NO_PORT 各路径，零写入
# ---------------------------------------------------------------------------

func test_occupied_port_returns_port_taken_without_writes() -> void:
	var c := _controller()
	_mounted_parent(c, "P", "twintail")
	_attach_child(c, "P", "A", "normal", "HAND", "ja", Vector2(0.0, -1.0))
	c.add_node("B", "normal")
	var before := _snapshot(c)
	# 端口被 ja 占用（父只挂 1 子，未满 3）→ 因占用而拒。
	var r := c.commit_check("mn:P", "B", _port("mn:P", "HAND", Vector2(0.0, -1.0)))
	assert_bool(r.ok).is_false()
	assert_bool(r.reason == CommitResult.PORT_TAKEN).is_true()
	assert_bool(_snapshot(c) == before).is_true()
	assert_int(c.chain_version).is_equal(0)
	assert_int(c.child_count("P")).is_equal(1)


func test_second_parent_returns_cycle() -> void:
	var c := _controller()
	_mounted_parent(c, "P", "normal")
	_attach_child(c, "P", "A", "normal", "HAND", "ja", Vector2(0.0, -1.0))
	_mounted_parent(c, "Q", "normal", false, 20.0)
	var before := _snapshot(c)
	# A 已有活动父关节 ja（未作为 replacing 传入）→ 挂到空闲的 Q 下即双父 → CYCLE。
	var r := c.commit_check("mn:Q", "A", _port("mn:Q", "HAND", Vector2(20.0, -1.0)))
	assert_bool(r.ok).is_false()
	assert_bool(r.reason == CommitResult.CYCLE).is_true()
	assert_bool(_snapshot(c) == before).is_true()
	assert_bool(c.joint_of("A") == c.chain.joints["ja"]).is_true()


func test_rehub_ancestor_under_descendant_returns_cycle() -> void:
	var c := _controller()
	_mounted_parent(c, "P", "normal")
	var ja := _attach_child(c, "P", "A", "normal", "HAND", "ja", Vector2(0.0, -1.0))
	var jt := _attach_child(c, "A", "T", "twintail", "HAND", "jt", Vector2(0.0, -3.0))
	# P → A → T 已成一链；尝试用 replacing_joint = P 的旧关节 j_P 把 P 挂到后代 T 下：
	# 排除旧关节后 A 不再算「双父」，但沿 parent_joint 上溯 T→A→P 命中 piece → CYCLE。
	var before := _snapshot(c)
	var r := c.commit_check("mn:T", "P", _port("mn:T", "HAND", Vector2(0.0, -5.0)), "j_P")
	assert_bool(r.ok).is_false()
	assert_bool(r.reason == CommitResult.CYCLE).is_true()
	assert_bool(_snapshot(c) == before).is_true()
	# 旧关节与父链原样保留。
	assert_bool(c.joint_of("A") == ja).is_true()
	assert_bool(c.joint_of("T") == jt).is_true()
	assert_bool(c.joint_of("P") == c.chain.joints["j_P"]).is_true()


func test_parent_not_mounted_returns_not_mounted_and_pre_placed_parent_passes() -> void:
	var c := _controller()
	c.add_node("P", "normal")
	c.add_node("X", "normal")
	var port := _port("mn:P", "HAND", Vector2(0.0, -1.0))
	var before := _snapshot(c)
	var r := c.commit_check("mn:P", "X", port)
	assert_bool(r.ok).is_false()
	assert_bool(r.reason == CommitResult.NOT_MOUNTED).is_true()
	assert_bool(_snapshot(c) == before).is_true()
	# PRE_PLACED 的父节点视为已挂载（可试挂）→ 通过所有结构门。
	c.chain.nodes["P"]["state"] = NODE_STATE_PRE_PLACED
	var r_pre := c.commit_check("mn:P", "X", port)
	assert_bool(r_pre.ok).is_true()
	assert_bool(r_pre.reason == CommitResult.NONE).is_true()
	# root 的 br: 父视为已挂载；枝根关节的 C_eff 不限（INF）→ 不超载。
	var r_branch := c.commit_check("br:root", "X", _port("br:root", "HAND", Vector2(4.0, -1.0)))
	assert_bool(r_branch.ok).is_true()
	assert_bool(r_branch.reason == CommitResult.NONE).is_true()
	assert_int(r_branch.load_after).is_equal(10)


func test_bad_port_or_piece_returns_no_port() -> void:
	var c := _controller()
	_mounted_parent(c, "P", "normal")
	c.add_node("X", "normal")
	c.add_node("U", "dragon")
	var before := _snapshot(c)
	# LIFT 端口不接链（只接 lift 请求）。
	var r_lift := c.commit_check("mn:P", "X", _port("mn:P", "LIFT", Vector2.ZERO))
	assert_bool(r_lift.ok).is_false()
	assert_bool(r_lift.reason == CommitResult.NO_PORT).is_true()
	# 端口 owner 与 parent 不一致。
	var r_owner := c.commit_check("mn:P", "X", _port("mn:Q", "HAND", Vector2.ZERO))
	assert_bool(r_owner.ok).is_false()
	assert_bool(r_owner.reason == CommitResult.NO_PORT).is_true()
	# 空端口 / 端口缺 id。
	var r_empty_port := c.commit_check("mn:P", "X", {})
	assert_bool(r_empty_port.ok).is_false()
	assert_bool(r_empty_port.reason == CommitResult.NO_PORT).is_true()
	# 不存在的 piece、未知 kind。
	var r_missing_piece := c.commit_check("mn:P", "NOPE", _port("mn:P", "HAND", Vector2.ZERO))
	assert_bool(r_missing_piece.ok).is_false()
	assert_bool(r_missing_piece.reason == CommitResult.NO_PORT).is_true()
	var r_unknown_kind := c.commit_check("mn:P", "U", _port("mn:P", "HAND", Vector2.ZERO))
	assert_bool(r_unknown_kind.ok).is_false()
	assert_bool(r_unknown_kind.reason == CommitResult.NO_PORT).is_true()
	# 以上全部零写入。
	assert_bool(_snapshot(c) == before).is_true()


# ---------------------------------------------------------------------------
# AC4：replacing_joint 契约、排除旧关节、换端口 used 不变
# ---------------------------------------------------------------------------

func test_replacing_joint_must_equal_joint_of_piece_else_no_port() -> void:
	var c := _controller()
	_mounted_parent(c, "P", "normal")
	_attach_child(c, "P", "A", "normal", "HAND", "ja", Vector2(0.0, -1.0))
	_mounted_parent(c, "Q", "normal", false, 20.0)
	_attach_child(c, "Q", "R", "normal", "HAND", "jr", Vector2(20.0, -1.0))
	var port_q := _port("mn:Q", "HAND", Vector2(20.0, -1.0))
	var before := _snapshot(c)
	# 把 A 挂到 Q 的 HAND，但 replacing 传的是 jr（Q 自己的子关节，不是 A 的旧关节 ja）→ NO_PORT。
	var r_bad := c.commit_check("mn:Q", "A", port_q, "jr")
	assert_bool(r_bad.ok).is_false()
	assert_bool(r_bad.reason == CommitResult.NO_PORT).is_true()
	assert_bool(_snapshot(c) == before).is_true()
	# 传 A 的旧关节 ja（id / Dictionary 均可）→ 契约满足；Q 的 HAND 被 jr 占用 → PORT_TAKEN（不是 NO_PORT）。
	var r_id := c.commit_check("mn:Q", "A", port_q, "ja")
	assert_bool(r_id.reason == CommitResult.PORT_TAKEN).is_true()
	var r_dict := c.commit_check("mn:Q", "A", port_q, c.chain.joints["ja"])
	assert_bool(r_dict.reason == CommitResult.PORT_TAKEN).is_true()
	# 传不存在的关节 id → NO_PORT。
	var r_missing := c.commit_check("mn:Q", "A", port_q, "j_missing")
	assert_bool(r_missing.reason == CommitResult.NO_PORT).is_true()


func test_replacing_excludes_old_joint_from_occupancy_and_capacity() -> void:
	var c := _controller()
	_mounted_parent(c, "N", "normal")
	_attach_child(c, "N", "A", "normal", "HAND", "ja", Vector2(0.0, -1.0))
	c.used = 3
	c.decoy_used = 1
	var port := _port("mn:N", "HAND", Vector2(0.0, -1.0))
	var before := _snapshot(c)
	# 不排除旧关节：N 的 HAND 被 ja 占用且 N 已满 1 子 → PORT_TAKEN。
	var r_plain := c.commit_check("mn:N", "A", port)
	assert_bool(r_plain.ok).is_false()
	assert_bool(r_plain.reason == CommitResult.PORT_TAKEN).is_true()
	# 传 replacing_joint = joint_of(A) = ja → 占用与容量都排除旧关节 → 通过。
	var r_re := c.commit_check("mn:N", "A", port, c.chain.joints["ja"])
	assert_bool(r_re.ok).is_true()
	assert_bool(r_re.reason == CommitResult.NONE).is_true()
	# 换端口不增不减 used、不触发第二次提交、chain_version 不变、旧关节仍 STABLE 且 A 仍挂 N。
	assert_bool(_snapshot(c) == before).is_true()
	assert_int(c.used).is_equal(3)
	assert_int(c.decoy_used).is_equal(1)
	assert_int(c.child_count("N")).is_equal(1)
	assert_bool(c.joint_of("A") == c.chain.joints["ja"]).is_true()
	assert_int(c.chain_version).is_equal(0)
	# 传 joint id 字符串同义。
	var r_id := c.commit_check("mn:N", "A", port, "ja")
	assert_bool(r_id.ok).is_true()
	assert_bool(_snapshot(c) == before).is_true()


func test_twintail_full_still_allows_replacing_its_own_child_port() -> void:
	var c := _controller()
	_mounted_parent(c, "T", "twintail")
	_attach_child(c, "T", "C1", "normal", "HAND", "j1", Vector2(0.0, -1.0))
	_attach_child(c, "T", "C2", "normal", "TAIL_A", "j2", Vector2(-1.0, 0.5))
	_attach_child(c, "T", "C3", "normal", "TAIL_B", "j3", Vector2(1.0, 0.5))
	var port_c2 := _port("mn:T", "TAIL_A", Vector2(-1.0, 0.5))
	var before := _snapshot(c)
	assert_int(c.child_count("T")).is_equal(3)
	# C2 仍挂在自己的 TAIL_A 上（replacing = j2）：占用与容量（3-1=2）都排除旧关节 → ok。
	var r := c.commit_check("mn:T", "C2", port_c2, "j2")
	assert_bool(r.ok).is_true()
	assert_bool(r.reason == CommitResult.NONE).is_true()
	assert_bool(_snapshot(c) == before).is_true()
	assert_int(c.child_count("T")).is_equal(3)
	assert_bool(c.joint_of("C2") == c.chain.joints["j2"]).is_true()
	# 不传 replacing 时同一请求 PORT_TAKEN。
	var r_plain := c.commit_check("mn:T", "C2", port_c2)
	assert_bool(r_plain.ok).is_false()
	assert_bool(r_plain.reason == CommitResult.PORT_TAKEN).is_true()


# ---------------------------------------------------------------------------
# AC4：allowed_load / load_after 直接取 #3 预览的 target_c_tenths / target_tenths
# ---------------------------------------------------------------------------

func test_allowed_and_load_after_equal_preview_ratio_target_fields() -> void:
	# kind（含 sick 承重方）→ 预览值；expected_allowed 用同一 GDD 公式（parent C_eff）手算核对。
	var cases := [
		{"pkind": "normal", "psick": false, "ckind": "normal", "allowed": 30, "load": 10},
		{"pkind": "baby", "psick": false, "ckind": "fat", "allowed": 10, "load": 20},
		{"pkind": "baby", "psick": false, "ckind": "normal", "allowed": 10, "load": 10},  # 相等不超载
		{"pkind": "normal", "psick": true, "ckind": "normal", "allowed": 20, "load": 10},
		{"pkind": "baby", "psick": true, "ckind": "longtail", "allowed": 7, "load": 8},
		{"pkind": "fat", "psick": false, "ckind": "twintail", "allowed": 40, "load": 12},
		{"pkind": "spring", "psick": false, "ckind": "normal", "allowed": 25, "load": 10},
		{"pkind": "longtail", "psick": false, "ckind": "twintail", "allowed": 20, "load": 12},
		{"pkind": "twintail", "psick": true, "ckind": "fat", "allowed": 23, "load": 20},
	]
	for case in cases:
		var c := _controller()
		var p := _mounted_parent(c, "P", String(case["pkind"]), bool(case["psick"]))
		c.add_node("X", String(case["ckind"]))
		var port := _port("mn:P", "HAND", Vector2(0.0, -1.0))
		var before := _snapshot(c)
		var result := c.commit_check("mn:P", "X", port)
		# 独立调 #3.preview_ratio（同一 parent、同一 ghost 位置）。
		var preview := _preview_for(c, "P", port, String(case["ckind"]))
		# 与挂好之后 #3.evaluate_all 的同一关节 JointEval 相等（同一负载核）。
		var direct := _post_commit_joint_eval(c, port, String(case["ckind"]))
		assert_bool(result.ok).is_true()
		assert_int(result.allowed_load).is_equal(int(preview["target_c_tenths"]))
		assert_int(result.load_after).is_equal(int(preview["target_tenths"]))
		assert_int(result.allowed_load).is_equal(int(direct["c_tenths"]))
		assert_int(result.load_after).is_equal(int(direct["l_tenths"]))
		assert_int(result.allowed_load).is_equal(int(case["allowed"]))
		assert_int(result.load_after).is_equal(int(case["load"]))
		# 整数十分位比较：load_after > allowed_load ⇒ OVERLOAD_WARN，否则 NONE；ok 均为 true。
		var overloaded := int(case["load"]) > int(case["allowed"])
		assert_bool(result.reason == (CommitResult.OVERLOAD_WARN if overloaded else CommitResult.NONE)).is_true()
		# 纯检查：不改链、不建真关节、不写缓存版本字段。
		assert_bool(_snapshot(c) == before).is_true()
		assert_int(c.chain_version).is_equal(0)
		assert_bool(p.is_empty()).is_false()
		assert_bool(c.chain.nodes.has("__ghost__")).is_false()
		assert_bool(c.chain.joints.has("__preview__")).is_false()


func test_overload_warn_is_ok_true_and_decided_by_target_only() -> void:
	var c := _controller()
	# branch → A(baby, C=1.0) → P(normal)。P 下再挂 X(normal) 后父关节 jp 的 W_sub=2.0 已超载，
	# 但 commit_check 只看 target（P→X）：1.0 / 3.0 正常 → ok=true、reason=NONE。
	var a := _mounted_parent(c, "A", "baby")
	a["position"] = Vector2.ZERO
	_attach_child(c, "A", "P", "normal", "HAND", "jp", Vector2(0.0, -1.0))
	c.add_node("X", "normal")
	var port := _port("mn:P", "HAND", Vector2(0.0, -3.0))
	var preview := _preview_for(c, "P", port, "normal")
	assert_int(int(preview["target_tenths"])).is_equal(10)
	assert_int(int(preview["target_c_tenths"])).is_equal(30)
	# 父关节已超载（preview 的 parent_j 诊断字段 + worst_band）。
	assert_int(int(preview["parent_tenths"])).is_equal(20)
	assert_int(int(preview["parent_c_tenths"])).is_equal(10)
	assert_bool(int(preview["parent_tenths"]) > int(preview["parent_c_tenths"])).is_true()
	assert_str(String(preview["worst_band"])).is_equal("冷汗")
	assert_str(String(preview["worst_joint_id"])).is_equal("jp")
	var before := _snapshot(c)
	var r := c.commit_check("mn:P", "X", port)
	assert_bool(r.ok).is_true()
	assert_bool(r.reason == CommitResult.NONE).is_true()
	assert_int(r.allowed_load).is_equal(int(preview["target_c_tenths"]))
	assert_int(r.load_after).is_equal(int(preview["target_tenths"]))
	assert_bool(_snapshot(c) == before).is_true()
	# 超载样例：P=baby 下的 fat 子 → target 20/10 → OVERLOAD_WARN 且 ok=true（仍可提交）。
	var c2 := _controller()
	_mounted_parent(c2, "P", "baby")
	c2.add_node("F", "fat")
	var r_over := c2.commit_check("mn:P", "F", _port("mn:P", "HAND", Vector2(0.0, -1.0)))
	assert_bool(r_over.ok).is_true()
	assert_bool(r_over.reason == CommitResult.OVERLOAD_WARN).is_true()
	assert_int(r_over.allowed_load).is_equal(10)
	assert_int(r_over.load_after).is_equal(20)
	assert_int(c2.chain_version).is_equal(0)
	assert_bool(c2.chain.nodes["F"].get("parent_joint", null) == null).is_true()


# ---------------------------------------------------------------------------
# #3 preview_ratio 自身：八键、纯函数、worst 归并、supporter 折半沿用
# ---------------------------------------------------------------------------

func test_preview_ratio_returns_eight_keys_with_root_defaults_and_no_cache_write() -> void:
	var ev := LoadEvaluator.new()
	var parent := {"id": "P", "kind_id": "normal", "sick": false, "parent_joint": null, "child_joints": []}
	var chain := {"nodes": {"P": parent}, "joints": {}, "wind_active": false}
	var before: Dictionary = chain.duplicate(true)
	var preview := ev.preview_ratio("P", Vector2(0.0, -1.0), "normal", false, chain)
	assert_int(preview.size()).is_equal(8)
	for key in PREVIEW_KEYS:
		assert_bool(preview.has(key)).is_true()
	assert_int(int(preview["target_tenths"])).is_equal(10)
	assert_int(int(preview["target_c_tenths"])).is_equal(30)
	assert_str(String(preview["target_band"])).is_equal("正常")
	# 根节点无父关节 → parent_* 缺省 0 / "正常"，worst 落在 target。
	assert_int(int(preview["parent_tenths"])).is_equal(0)
	assert_int(int(preview["parent_c_tenths"])).is_equal(0)
	assert_str(String(preview["parent_band"])).is_equal("正常")
	assert_str(String(preview["worst_band"])).is_equal("正常")
	assert_str(String(preview["worst_joint_id"])).is_equal(LoadEvaluator.PREVIEW_JOINT_ID)
	# 纯函数：不写缓存、不改传入链、不建真关节。
	assert_int(ev._cache_version).is_equal(-1)
	assert_bool(chain["nodes"].has(LoadEvaluator.PREVIEW_NODE_ID)).is_false()
	assert_bool(chain["joints"].has(LoadEvaluator.PREVIEW_JOINT_ID)).is_false()
	assert_bool(chain == before).is_true()
	# 未传 chain（4 参）时：parent_node 传节点字典即可，仅凭 parent 自身求 target（无父关节上下文）。
	var preview4 := ev.preview_ratio(parent, Vector2(0.0, -1.0), "baby", false)
	assert_int(int(preview4["target_tenths"])).is_equal(4)
	assert_int(int(preview4["target_c_tenths"])).is_equal(30)
	assert_str(String(preview4["worst_joint_id"])).is_equal(LoadEvaluator.PREVIEW_JOINT_ID)


## 父节点自身挂在 A 下的链（br:root → A(a_kind) → P(p_kind)），用于 preview 的 parent_j。
func _chain_with_grandparent(a_kind: String, p_kind: String) -> Dictionary:
	var c := _controller()
	_mounted_parent(c, "A", a_kind)
	var p := c.add_node("P", p_kind, false, false, NODE_STATE_MOUNTED)
	p["position"] = Vector2.ZERO
	var jp := c.add_joint("jp", "mn:A", "P", "", JOINT_STATE_STABLE)
	jp["parent_port_id"] = "mn:A:HAND"
	jp["parent_anchor"] = Vector2(0.0, -1.0)
	return {"c": c, "jp": jp, "p": p}


func test_preview_ratio_worst_band_picks_worse_and_ties_to_target() -> void:
	# ① 父关节更差：A=baby 承重 P=fat(+ghost normal) → jp = 3.0/1.0 = 冷汗；
	#    target = 1.0 / P.fat 4.0 = 10/40 正常 → worst 是 parent_j。
	var w := _chain_with_grandparent("baby", "fat")
	var c: MountingController = w.c
	var preview := LoadEvaluator.new().preview_ratio(
		c.chain.nodes["P"], Vector2(0.0, -1.0), "normal", false,
		{"nodes": c.chain.nodes, "joints": c.chain.joints, "wind_active": c.wind_active})
	assert_int(int(preview["target_tenths"])).is_equal(10)
	assert_int(int(preview["target_c_tenths"])).is_equal(40)
	assert_str(String(preview["target_band"])).is_equal("正常")
	assert_int(int(preview["parent_tenths"])).is_equal(30)
	assert_int(int(preview["parent_c_tenths"])).is_equal(10)
	assert_str(String(preview["parent_band"])).is_equal("冷汗")
	assert_str(String(preview["worst_band"])).is_equal("冷汗")
	assert_str(String(preview["worst_joint_id"])).is_equal("jp")
	# 与 evaluate_all 的同一关节字段同核；parent_tenths 比实链多算幽灵子 1.0（30 vs 20）。
	var evals := LoadEvaluator.new().evaluate_all(
		{"nodes": c.chain.nodes, "joints": c.chain.joints}, 7, false)
	assert_int(int(evals["jp"]["l_tenths"])).is_equal(20)
	assert_int(int(preview["parent_tenths"])).is_equal(int(evals["jp"]["l_tenths"]) + 10)
	assert_int(int(preview["parent_c_tenths"])).is_equal(int(evals["jp"]["c_tenths"]))

	# ② 同档（都正常）→ 同档取 target。
	var w2 := _chain_with_grandparent("fat", "normal")
	var c2: MountingController = w2.c
	var p2 := LoadEvaluator.new().preview_ratio(
		c2.chain.nodes["P"], Vector2(0.0, -1.0), "normal", false,
		{"nodes": c2.chain.nodes, "joints": c2.chain.joints, "wind_active": c2.wind_active})
	assert_int(int(p2["parent_tenths"])).is_equal(20)   # P normal 1.0 + ghost 1.0
	assert_int(int(p2["parent_c_tenths"])).is_equal(40) # A fat 4.0 → 20/40 正常
	assert_str(String(p2["parent_band"])).is_equal("正常")
	assert_str(String(p2["worst_band"])).is_equal("正常")
	assert_str(String(p2["worst_joint_id"])).is_equal(LoadEvaluator.PREVIEW_JOINT_ID)

	# ③ target 更差：A=fat, P=baby → 父关节 (0.4+2.0)/4.0=24/40 正常；target fat 2.0/1.0 → 冷汗。
	var w3 := _chain_with_grandparent("fat", "baby")
	var c3: MountingController = w3.c
	var p3 := LoadEvaluator.new().preview_ratio(
		c3.chain.nodes["P"], Vector2(0.0, -1.0), "fat", false,
		{"nodes": c3.chain.nodes, "joints": c3.chain.joints, "wind_active": c3.wind_active})
	assert_int(int(p3["target_tenths"])).is_equal(20)
	assert_int(int(p3["target_c_tenths"])).is_equal(10)
	assert_str(String(p3["parent_band"])).is_equal("正常")
	assert_str(String(p3["worst_band"])).is_equal("冷汗")
	assert_str(String(p3["worst_joint_id"])).is_equal(LoadEvaluator.PREVIEW_JOINT_ID)


func test_preview_ratio_keeps_existing_supporter_halving() -> void:
	# br:root → A(fat) 挂 P(fat, supporter = S)；S 是真实已挂节点（br:root 下的 js）。
	# preview 纳入幽灵后：jp 的 l_in = P 2.0 + ghost normal 1.0 = 3.0 → 有 supporter 折半 1.5 → 15。
	var c := _controller()
	_mounted_parent(c, "A", "fat")
	var s := c.add_node("S", "normal", false, false, NODE_STATE_MOUNTED)
	s["position"] = Vector2(5.0, 0.0)
	var js := c.add_joint("js", "br:root", "S", "", JOINT_STATE_STABLE)
	js["parent_port_id"] = "br:root:TAIL_A"
	js["parent_anchor"] = Vector2(5.0, -2.0)
	var p := c.add_node("P", "fat", false, false, NODE_STATE_MOUNTED)
	p["position"] = Vector2.ZERO
	var jp := c.add_joint("jp", "mn:A", "P", "S", JOINT_STATE_STABLE)
	jp["parent_port_id"] = "mn:A:HAND"
	jp["parent_anchor"] = Vector2(0.0, -1.0)
	# 先把没有 supporter 的基线算出来（jp.supporter 清空），确认折半确实来自 supporter。
	var chain := {"nodes": c.chain.nodes, "joints": c.chain.joints, "wind_active": c.wind_active}
	var preview := LoadEvaluator.new().preview_ratio(c.chain.nodes["P"], Vector2(0.0, -1.0), "normal", false, chain)
	assert_int(int(preview["target_tenths"])).is_equal(10)
	assert_int(int(preview["target_c_tenths"])).is_equal(40)
	assert_int(int(preview["parent_tenths"])).is_equal(15)   # floor? 3.0 × LIFT_SHARE 0.5 = 1.5 → 15 十分位
	assert_int(int(preview["parent_c_tenths"])).is_equal(40)
	# 实链（无幽灵）evaluate_all：jp 的 W_sub = P 2.0 → 折半 1.0 → 10；js 的 l_in = S 1.0 + L_eff(jp) 1.0 = 2.0 → 20。
	var evals := LoadEvaluator.new().evaluate_all({"nodes": c.chain.nodes, "joints": c.chain.joints}, 3, false)
	assert_int(int(evals["jp"]["l_tenths"])).is_equal(10)
	assert_bool(bool(evals["jp"]["supported"])).is_true()
	assert_int(int(evals["js"]["l_tenths"])).is_equal(20)
