extends GdUnitTestSuite
## Story 003 — commit_check 判序门控与拒绝原因（TR-mounting-fsm-009 / TR-mounting-fsm-012）。
## GDD: design/gdd/mounting-state-machine.md R11b（236–271）：
##   ① frozen → TERMINAL；② protected(piece) → PROTECTED；③ is_supporter(parent) → PROTECTED；
##   OVERLOAD_WARN.ok == true、TERMINAL.ok == false；allowed_load/load_after 取 #3 JointEval 的
##   c_tenths/l_tenths（不在 #5 重算公式）。
## 纯 RefCounted/Dictionary 夹具：无 Node、无时钟、无场景、无外部 IO。

const NODE_STATE_PRE_PLACED := ChainModel.NODE_STATE_PRE_PLACED
const NODE_STATE_MOUNTED := ChainModel.NODE_STATE_MOUNTED
const JOINT_STATE_STABLE := ChainModel.JOINT_STATE_STABLE

const REJECT_REASON_NAMES := [
	"NONE", "NO_PORT", "PORT_TAKEN", "OVERLOAD_WARN",
	"CYCLE", "NOT_MOUNTED", "PROTECTED", "TERMINAL",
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


## 只读指纹：节点/关节全图 + 记账 + 冻结标志。任何「零写入」断言都比较它。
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


## 基础夹具：branch root → P（normal，MOUNTED，关节 jp）；X（normal，UNPLACED）待挂。
func _world() -> Dictionary:
	var c := _controller()
	var p := c.add_node("P", "normal", false, false, NODE_STATE_MOUNTED)
	c.add_node("X", "normal")
	var jp := c.add_joint("jp", "br:root", "P", "", JOINT_STATE_STABLE)
	jp["parent_port_id"] = "br:root:HAND"
	jp["parent_anchor"] = Vector2(0.0, -2.0)
	jp["child_anchor"] = Vector2(0.0, 0.0)
	p["position"] = Vector2(0.0, 0.0)
	return {
		"c": c,
		"p": p,
		"x": c.chain.nodes["X"],
		"jp": jp,
		"port_p": _port("mn:P", "HAND", Vector2(0.0, -1.0)),
	}


## 托举夹具（GDD R7/R11a）：S 是有效托举者（jT.supporter == "S"，自身未挂），T 是正被 S 托举的
## 链尖（挂在 P 的 HAND 下）；Q 下挂 W，用于带 replacing_joint 的换端口尝试。
func _supporter_world() -> Dictionary:
	var w := _world()
	var c: MountingController = w.c
	var q := c.add_node("Q", "normal", false, false, NODE_STATE_MOUNTED)
	q["position"] = Vector2(6.0, 0.0)
	var jq := c.add_joint("jq", "br:root", "Q", "", JOINT_STATE_STABLE)
	jq["parent_port_id"] = "br:root:TAIL_A"
	jq["parent_anchor"] = Vector2(6.0, -2.0)
	var w_node := c.add_node("W", "normal", false, false, NODE_STATE_MOUNTED)
	w_node["position"] = Vector2(6.0, -2.0)
	var jw := c.add_joint("jw", "mn:Q", "W", "", JOINT_STATE_STABLE)
	jw["parent_port_id"] = "mn:Q:HAND"
	jw["parent_anchor"] = Vector2(6.0, -1.0)
	var s := c.add_node("S", "normal", false, false, NODE_STATE_PRE_PLACED)
	s["position"] = Vector2(-4.0, 0.0)
	var t := c.add_node("T", "normal", false, false, NODE_STATE_PRE_PLACED)
	t["position"] = Vector2(0.0, -2.0)
	var jt := c.add_joint("jt", "mn:P", "T", "S", JOINT_STATE_STABLE)
	jt["parent_port_id"] = "mn:P:HAND"
	jt["parent_anchor"] = Vector2(0.0, -1.0)
	return {
		"c": c,
		"s": s,
		"t": t,
		"w": w_node,
		"jt": jt,
		"jw": jw,
		"port_p": w.port_p,
		"port_s_hand": _port("mn:S", "HAND", Vector2(-4.0, -1.0)),
		"port_s_tail": _port("mn:S", "TAIL_A", Vector2(-3.0, 0.0)),
	}


## 诱饵夹具：D 是已挂载诱饵（decoy == true，MOUNTED，挂在 branch 下）。
func _decoy_world() -> Dictionary:
	var w := _world()
	var c: MountingController = w.c
	var d := c.add_node("D", "normal", true, false, NODE_STATE_MOUNTED)
	d["position"] = Vector2(4.0, -2.0)
	var jd := c.add_joint("jd", "br:root", "D", "", JOINT_STATE_STABLE)
	jd["parent_port_id"] = "br:root:TAIL_A"
	jd["parent_anchor"] = Vector2(4.0, -1.0)
	return {"c": c, "d": d, "jd": jd, "port_p": w.port_p}


## 超载夹具（story-004 口径修正）：branch → A(fat) 下挂 X(fat, MOUNTED, 链尖无子)；branch → B(baby)。
## X 换挂到 B 的 HAND（replacing_joint = jx）。#3.preview_ratio 只算新挂的子 X 自身
## （GDD load-solver R4：ghost 没有子树），承重方 B 的 C_eff = 1.0（baby，10 十分位），
## X 的 w_eff = 2.0（20 十分位）→ 20 > 10 → OVERLOAD_WARN。
func _reattach_world() -> Dictionary:
	var c := _controller()
	var a := c.add_node("A", "fat", false, false, NODE_STATE_MOUNTED)
	var b := c.add_node("B", "baby", false, false, NODE_STATE_MOUNTED)
	var x := c.add_node("X", "fat", false, false, NODE_STATE_MOUNTED)
	a["position"] = Vector2(0.0, -5.1)
	b["position"] = Vector2(0.0, -5.1)
	x["position"] = Vector2(0.0, -1.6)
	var ja := c.add_joint("ja", "br:root", "A", "", JOINT_STATE_STABLE)
	ja["parent_port_id"] = "br:root:HAND"
	ja["parent_anchor"] = Vector2(0.0, -4.0)
	var jb := c.add_joint("jb", "br:root", "B", "", JOINT_STATE_STABLE)
	jb["parent_port_id"] = "br:root:TAIL_A"
	jb["parent_anchor"] = Vector2(0.0, -4.0)
	var jx := c.add_joint("jx", "mn:A", "X", "", JOINT_STATE_STABLE)
	jx["parent_port_id"] = "mn:A:HAND"
	jx["parent_anchor"] = Vector2(0.0, -1.0)
	return {
		"c": c,
		"jx": jx,
		"port_b": _port("mn:B", "HAND", Vector2(0.0, -1.0)),
	}


## 独立预览链（只用 #3 LoadEvaluator，不经 MountingController）：branch→P→X 普通挂载。
func _direct_eval_plain(port: Dictionary) -> Dictionary:
	var nodes := {
		"P": {"kind_id": "normal", "position": Vector2(0.0, 0.0), "sick": false, "state": "MOUNTED"},
		"X": {
			"kind_id": "normal",
			"position": LevelGeometry.snap_center(port, "normal"),
			"sick": false,
			"state": "PRE_PLACED",
		},
	}
	var joints := {
		"jp": {
			"state": "STABLE", "parent_owner": "br:root", "child_node": "P",
			"parent_anchor": Vector2(0.0, -2.0), "supporter": "",
		},
		"__preview__": {
			"state": "PRE", "parent_owner": "mn:P", "child_node": "X",
			"parent_anchor": port.anchor_grid, "supporter": "",
		},
	}
	var evals := LoadEvaluator.new().evaluate_all({"nodes": nodes, "joints": joints}, 2, false)
	return evals["__preview__"]


## 独立预览链（#3）：换端口后 B(baby)→X(fat, ghost 无子树)，旧关节 jx 已摘除。
func _direct_eval_overload(port_b: Dictionary) -> Dictionary:
	var nodes := {
		"B": {"kind_id": "baby", "position": Vector2(0.0, -5.1), "sick": false, "state": "MOUNTED"},
		"X": {
			"kind_id": "fat",
			"position": LevelGeometry.snap_center(port_b, "fat"),
			"sick": false,
			"state": "PRE_PLACED",
		},
	}
	var joints := {
		"jb": {
			"state": "STABLE", "parent_owner": "br:root", "child_node": "B",
			"parent_anchor": Vector2(0.0, -4.0), "supporter": "",
		},
		"__preview__": {
			"state": "PRE", "parent_owner": "mn:B", "child_node": "X",
			"parent_anchor": port_b.anchor_grid, "supporter": "",
		},
	}
	var evals := LoadEvaluator.new().evaluate_all({"nodes": nodes, "joints": joints}, 2, false)
	return evals["__preview__"]


# ---------------------------------------------------------------------------
# AC3 / TR-mounting-fsm-009：CommitResult 字段与 RejectReason 全集
# ---------------------------------------------------------------------------

func test_commit_result_exposes_exactly_the_gdd_reject_reasons() -> void:
	var constants := {
		"NONE": CommitResult.NONE,
		"NO_PORT": CommitResult.NO_PORT,
		"PORT_TAKEN": CommitResult.PORT_TAKEN,
		"OVERLOAD_WARN": CommitResult.OVERLOAD_WARN,
		"CYCLE": CommitResult.CYCLE,
		"NOT_MOUNTED": CommitResult.NOT_MOUNTED,
		"PROTECTED": CommitResult.PROTECTED,
		"TERMINAL": CommitResult.TERMINAL,
	}
	assert_array(constants.keys()).is_equal(REJECT_REASON_NAMES)
	var seen: Dictionary = {}
	for name in REJECT_REASON_NAMES:
		var value: Variant = constants[name]
		assert_bool(value is StringName).override_failure_message(name).is_true()
		assert_str(String(value)).override_failure_message(name).is_equal(name)
		assert_bool(seen.has(String(value))).is_false()
		seen[String(value)] = true
	assert_int(seen.size()).is_equal(8)

	var ok_result := CommitResult.new(true, CommitResult.NONE, 30, 10)
	assert_bool(ok_result is CommitResult).is_true()
	assert_bool(ok_result.ok).is_true()
	assert_bool(ok_result.reason == CommitResult.NONE).is_true()
	assert_int(ok_result.allowed_load).is_equal(30)
	assert_int(ok_result.load_after).is_equal(10)
	var fail_result := CommitResult.new(false, CommitResult.TERMINAL)
	assert_bool(fail_result.ok).is_false()
	assert_bool(fail_result.reason == CommitResult.TERMINAL).is_true()


# ---------------------------------------------------------------------------
# AC1 / AC4：is_supporter(parent) → PROTECTED（不论 port.type / 是否换端口）
# ---------------------------------------------------------------------------

func test_supporter_parent_returns_protected_for_hand_and_tail_ports() -> void:
	var w := _supporter_world()
	var c: MountingController = w.c
	var before := _snapshot(c)
	# is_legal 只是 accepts 预筛：托举者的端口在结构上仍然接 normal。
	assert_bool(c.is_legal(w.port_s_hand, "normal")).is_true()
	assert_bool(c.is_legal(w.port_s_tail, "normal")).is_true()
	assert_bool(c.is_supporter("S")).is_true()

	for port in [w.port_s_hand, w.port_s_tail]:
		var result := c.commit_check("mn:S", "X", port)
		assert_bool(result is CommitResult).is_true()
		assert_bool(result.ok).is_false()
		assert_bool(result.reason == CommitResult.PROTECTED).is_true()
	# 非托举者父节点不受影响：is_supporter(Q) 为假。
	assert_bool(c.is_supporter("Q")).is_false()
	# 门控拒绝零写入：is_supporter(S) 仍真，T.supporter、记账与标志位全部不变。
	assert_bool(c.is_supporter("S")).is_true()
	assert_bool(_snapshot(c) == before).is_true()


func test_supporter_parent_returns_protected_with_replacing_joint() -> void:
	var w := _supporter_world()
	var c: MountingController = w.c
	# W 是未受保护的已挂普通猴；换端口到托举者 S 的 HAND 仍被 ③ 拦下。
	assert_bool(c.protected("W")).is_false()
	assert_bool(c.is_supporter("S")).is_true()
	var before := _snapshot(c)
	var result := c.commit_check("mn:S", "W", w.port_s_hand, w.jw)
	assert_bool(result.ok).is_false()
	assert_bool(result.reason == CommitResult.PROTECTED).is_true()
	assert_bool(_snapshot(c) == before).is_true()


func test_port_owner_supporter_returns_protected_even_if_parent_is_not_supporter() -> void:
	var w := _supporter_world()
	var c: MountingController = w.c
	# parent 传非托举者 Q，但 port.owner 是有效托举者 S：③ 仍判 PROTECTED。
	assert_bool(c.is_supporter("Q")).is_false()
	assert_bool(c.is_supporter("S")).is_true()
	var before := _snapshot(c)
	var result := c.commit_check("mn:Q", "X", w.port_s_hand)
	assert_bool(result.ok).is_false()
	assert_bool(result.reason == CommitResult.PROTECTED).is_true()
	assert_bool(_snapshot(c) == before).is_true()


# ---------------------------------------------------------------------------
# AC2：正被托举的链尖 T 与托举者 S 都不可拾取；换端口返回 PROTECTED；保护可解除
# ---------------------------------------------------------------------------

func test_held_tip_and_supporter_are_not_pickable_and_reattach_returns_protected() -> void:
	var w := _supporter_world()
	var c: MountingController = w.c
	assert_bool(c.protected("T")).is_true()
	assert_bool(c.protected("S")).is_true()
	assert_bool(c.can_pick("T")).is_false()
	assert_bool(c.can_pick("S")).is_false()

	var before := _snapshot(c)
	var result := c.commit_check("mn:P", "T", w.port_p, w.jt)
	assert_bool(result.ok).is_false()
	assert_bool(result.reason == CommitResult.PROTECTED).is_true()
	# T.supporter、S、记账、chain_version 全部不变。
	assert_str(String(w.jt.get("supporter", ""))).is_equal("S")
	assert_bool(_snapshot(c) == before).is_true()


func test_protection_lifts_when_supporter_is_cleared() -> void:
	var w := _supporter_world()
	var c: MountingController = w.c
	w.jt["supporter"] = ""
	# 关系清除后下一次查询自动解除保护（无第二套布尔缓存）。
	assert_bool(c.protected("T")).is_false()
	assert_bool(c.protected("S")).is_false()
	assert_bool(c.can_pick("T")).is_true()
	# 保护解除后，T 换挂到 P 的 HAND（replacing_joint = joint_of(T)）按正常规则通过。
	var before := _snapshot(c)
	var result := c.commit_check("mn:P", "T", w.port_p, w.jt)
	assert_bool(result.ok).is_true()
	assert_bool(result.reason == CommitResult.NONE).is_true()
	assert_int(result.allowed_load).is_equal(30)
	assert_int(result.load_after).is_equal(10)
	assert_bool(_snapshot(c) == before).is_true()


# ---------------------------------------------------------------------------
# AC4：被挂/被换端口的 piece 受保护（已挂诱饵 / 有效托举者 / 正被托举链尖）
# ---------------------------------------------------------------------------

func test_mounted_decoy_piece_returns_protected_for_mount_and_reattach() -> void:
	var w := _decoy_world()
	var c: MountingController = w.c
	assert_bool(c.protected("D")).is_true()
	assert_bool(c.can_pick("D")).is_false()
	var before := _snapshot(c)
	var plain := c.commit_check("mn:P", "D", w.port_p)
	assert_bool(plain.ok).is_false()
	assert_bool(plain.reason == CommitResult.PROTECTED).is_true()
	var reattach := c.commit_check("mn:P", "D", w.port_p, w.jd)
	assert_bool(reattach.ok).is_false()
	assert_bool(reattach.reason == CommitResult.PROTECTED).is_true()
	assert_bool(_snapshot(c) == before).is_true()


func test_protected_piece_returns_protected_for_normal_mount_and_dict_piece() -> void:
	var w := _supporter_world()
	var c: MountingController = w.c
	var before := _snapshot(c)
	# S 是有效托举者（protected(S) == true），自身未挂。
	var by_id := c.commit_check("mn:Q", "S", w.port_s_hand)
	assert_bool(by_id.ok).is_false()
	assert_bool(by_id.reason == CommitResult.PROTECTED).is_true()
	# 节点 Dictionary 入参与 id 入参同义。
	var by_dict := c.commit_check(c.chain.nodes["Q"], c.chain.nodes["S"], w.port_s_hand)
	assert_bool(by_dict.ok).is_false()
	assert_bool(by_dict.reason == CommitResult.PROTECTED).is_true()
	assert_bool(_snapshot(c) == before).is_true()


# ---------------------------------------------------------------------------
# AC3 / TR-mounting-fsm-012：frozen → TERMINAL，先于其它一切判定
# ---------------------------------------------------------------------------

func test_each_frozen_flag_returns_terminal_with_zero_writes() -> void:
	var flags := ["terminal_won", "break_pending", "timeout_closed", "input_locked"]
	for flag in flags:
		var w := _world()
		var c: MountingController = w.c
		if flag == "input_locked":
			c.set_input_locked(true)
		else:
			c.set(flag, true)
		assert_bool(c.is_frozen()).override_failure_message(flag).is_true()
		var before := _snapshot(c)
		var result := c.commit_check("mn:P", "X", w.port_p)
		assert_bool(result.ok).override_failure_message(flag).is_false()
		assert_bool(result.reason == CommitResult.TERMINAL).override_failure_message(flag).is_true()
		assert_bool(_snapshot(c) == before).override_failure_message(flag).is_true()


func test_terminal_outranks_protected_supporter_and_invalid_port() -> void:
	# 冻结 + 受保护 piece（S 是有效托举者）→ TERMINAL
	var w := _supporter_world()
	var c: MountingController = w.c
	c.terminal_won = true
	var before := _snapshot(c)
	var r_piece := c.commit_check("mn:P", "S", w.port_p)
	assert_bool(r_piece.ok).is_false()
	assert_bool(r_piece.reason == CommitResult.TERMINAL).is_true()
	# 冻结 + 托举者父 → TERMINAL（不是 PROTECTED）
	var r_parent := c.commit_check("mn:S", "X", w.port_s_hand)
	assert_bool(r_parent.ok).is_false()
	assert_bool(r_parent.reason == CommitResult.TERMINAL).is_true()
	# 冻结 + 非法端口（空字典）→ TERMINAL（不是 NO_PORT）
	var r_port := c.commit_check("mn:P", "X", {})
	assert_bool(r_port.ok).is_false()
	assert_bool(r_port.reason == CommitResult.TERMINAL).is_true()
	assert_bool(_snapshot(c) == before).is_true()
	# 冻结 + 已挂诱饵 → TERMINAL
	var d := _decoy_world()
	var dc: MountingController = d.c
	dc.terminal_won = true
	var r_decoy := dc.commit_check("mn:P", "D", d.port_p)
	assert_bool(r_decoy.ok).is_false()
	assert_bool(r_decoy.reason == CommitResult.TERMINAL).is_true()


# ---------------------------------------------------------------------------
# AC3：成功路径 allowed_load/load_after 来自 #3 求值；OVERLOAD_WARN.ok == true
# ---------------------------------------------------------------------------

func test_plain_mount_success_reads_evaluator_tenths_and_writes_nothing() -> void:
	var w := _world()
	var c: MountingController = w.c
	var before := _snapshot(c)
	var result := c.commit_check("mn:P", "X", w.port_p)
	assert_bool(result.ok).is_true()
	assert_bool(result.reason == CommitResult.NONE).is_true()
	assert_int(result.allowed_load).is_equal(30)
	assert_int(result.load_after).is_equal(10)
	# 与独立构造的预览链直接调 #3 的结果一致（#5 不重算承重公式）。
	var expected := _direct_eval_plain(w.port_p)
	assert_int(result.allowed_load).is_equal(int(expected["c_tenths"]))
	assert_int(result.load_after).is_equal(int(expected["l_tenths"]))
	# 纯检查：不写 chain_version / 节点 / 关节 / 记账；X 仍是 UNPLACED 且未挂上。
	assert_bool(_snapshot(c) == before).is_true()
	assert_str(String(c.chain.nodes["X"].get("state", ""))).is_equal(ChainModel.NODE_STATE_UNPLACED)
	assert_bool(c.chain.nodes["X"].get("parent_joint", null) == null).is_true()
	assert_int(c.child_count("P")).is_equal(0)
	assert_int(c.chain_version).is_equal(0)
	# 节点 Dictionary 入参与 id 入参同义，仍零写入。
	var by_dict := c.commit_check(c.chain.nodes["P"], c.chain.nodes["X"], w.port_p)
	assert_bool(by_dict.ok).is_true()
	assert_int(by_dict.allowed_load).is_equal(30)
	assert_int(by_dict.load_after).is_equal(10)
	assert_bool(_snapshot(c) == before).is_true()


func test_overload_warn_is_ok_true_with_evaluator_values_and_no_writes() -> void:
	var w := _reattach_world()
	var c: MountingController = w.c
	var before := _snapshot(c)
	var result := c.commit_check("mn:B", "X", w.port_b, w.jx)
	assert_bool(result.ok).is_true()
	assert_bool(result.reason == CommitResult.OVERLOAD_WARN).is_true()
	# 承重方 B(baby) 的 C_eff = 1.0（10 十分位）；ghost X(fat) 自身 w_eff = 2.0（20 十分位）→ 超载。
	assert_int(result.allowed_load).is_equal(10)
	assert_int(result.load_after).is_equal(20)
	var expected := _direct_eval_overload(w.port_b)
	assert_int(result.allowed_load).is_equal(int(expected["c_tenths"]))
	assert_int(result.load_after).is_equal(int(expected["l_tenths"]))
	assert_bool(bool(expected["overloaded"])).is_true()
	# 预览不改真实图：X 仍挂 A、旧关节 jx 仍 STABLE、chain_version 不变。
	assert_bool(_snapshot(c) == before).is_true()
	assert_bool(c.joint_of("X") == w.jx).is_true()
	assert_int(c.child_count("B")).is_equal(0)
	assert_int(c.chain_version).is_equal(0)
