extends GdUnitTestSuite
## Story 005 — `MountingController.commit`：chain_version 唯一写者与成功回调接缝
## （TR-mounting-fsm-014 / 029；GDD `mounting-state-machine` R11a/R13、ADR-0002/0015）。
## 集成口径：真实 `MountingController` + 真实 `LoadEvaluator`；`#7` 猴池与 `#9` 追月用可空、
## 鸭子类型的 spy 对象注入（两者到 Feature 层 epic 才实现，本 story 只定接缝、只调不实现）。
## 纯 RefCounted/Dictionary 夹具：无 Node、无场景、无时钟。

const NODE_STATE_UNPLACED := ChainModel.NODE_STATE_UNPLACED
const NODE_STATE_PRE_PLACED := ChainModel.NODE_STATE_PRE_PLACED
const NODE_STATE_MOUNTED := ChainModel.NODE_STATE_MOUNTED

const JOINT_STATE_PRE := ChainModel.JOINT_STATE_PRE
const JOINT_STATE_STABLE := ChainModel.JOINT_STATE_STABLE


## #3 求值器 spy：记录每次 `evaluate_all` 的实参（含调用时刻的链上状态）并转发真实求值。
class SpyEvaluator extends LoadEvaluator:
	var calls: Array = []
	var results: Array = []
	var piece_id: String = ""
	var parent_id: String = ""

	func evaluate_all(chain: Dictionary, chain_version: int, wind_active: bool) -> Dictionary:
		var nodes: Dictionary = chain.get("nodes", {})
		var joints: Dictionary = chain.get("joints", {})
		var piece: Dictionary = nodes.get(piece_id, {})
		var parent_node: Dictionary = nodes.get(parent_id, {})
		var piece_joint: Variant = piece.get("parent_joint", null)
		calls.append({
			"version": chain_version,
			"wind_active": wind_active,
			"piece_state": String(piece.get("state", "")),
			"parent_state": String(parent_node.get("state", "")),
			"joint_count": joints.size(),
			"piece_joint_id": String(piece_joint.get("id", "")) if piece_joint is Dictionary else "",
		})
		var evals := super.evaluate_all(chain, chain_version, wind_active)
		results.append(evals)
		return evals


## #5 的 spy 子类：数 commit_check 被调了几次（验证 checked 非空时只免第二次检查）。
class SpyController extends MountingController:
	var commit_check_calls: int = 0

	func commit_check(
		parent: Variant, piece: Variant, port: Variant, replacing_joint: Variant = null
	) -> CommitResult:
		commit_check_calls += 1
		return super.commit_check(parent, piece, port, replacing_joint)


## #7 猴池状态接缝 spy：`record_mount_success(node_id)`；记录调用时刻的机制态快照。
class SpyPoolState:
	var calls: Array = []
	var controller: MountingController = null
	var events: Array = []

	func record_mount_success(node_id: String) -> void:
		var piece: Dictionary = controller.chain.nodes.get(node_id, {})
		calls.append({
			"node_id": node_id,
			"piece_state": String(piece.get("state", "")),
			"has_joint": piece.get("parent_joint", null) != null,
			"chain_version": controller.chain_version,
			"parent_state": String(controller.chain.nodes.get("P", {}).get("state", "")),
		})
		events.append("record:" + node_id)


## #9 追月判定接缝 spy：`check(now_frame)`（真实 MoonReach 在本 story 还没有 check）。
class SpyMoonReach:
	var calls: Array = []
	var controller: MountingController = null
	var events: Array = []

	func check(now_frame: int) -> Variant:
		calls.append({
			"now_frame": now_frame,
			"chain_version": controller.chain_version,
		})
		events.append("check:%d" % now_frame)
		return null


func _controller() -> MountingController:
	return MountingController.new()


## 运行时 Port 形状（同 LevelGeometry.ports_at）。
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


## 只读指纹：节点/关节全图 + 记账 + 版本 + 冻结旗标。任何「零写入」断言都比较它。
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


## 挂在枝上的父节点（MOUNTED，关节 j_<id>：br:root → parent）。
func _mounted_parent(c: MountingController, node_id: String, kind_id: String,
		sick: bool = false, x: float = 0.0) -> Dictionary:
	var p := c.add_node(node_id, kind_id, false, sick, NODE_STATE_MOUNTED)
	p["position"] = Vector2(x, 0.0)
	var j := c.add_joint("j_" + node_id, "br:root", node_id, "", JOINT_STATE_STABLE)
	j["parent_port_id"] = "br:root:HAND"
	j["parent_anchor"] = Vector2(x, -2.0)
	return p


## 仍挂在枝根上、但没有下家的 PRE_PLACED 父节点（可被挂上第一个下家 → MOUNTED）。
func _pre_placed_tip(c: MountingController, node_id: String, kind_id: String,
		sick: bool = false, x: float = 0.0) -> Dictionary:
	var p := c.add_node(node_id, kind_id, false, sick, NODE_STATE_PRE_PLACED)
	p["position"] = Vector2(x, 0.0)
	var j := c.add_joint("j_" + node_id, "br:root", node_id, "", JOINT_STATE_STABLE)
	j["parent_port_id"] = "br:root:HAND"
	j["parent_anchor"] = Vector2(x, -2.0)
	return p


## 已挂在 parent 下的链尖（PRE_PLACED 且 child_count==0）：拖拽换端口的源。
func _attached_tip(c: MountingController, parent_id: String, piece_id: String, kind_id: String,
		joint_id: String, port_type: String = "HAND", anchor_grid: Vector2 = Vector2.ZERO) -> Dictionary:
	var piece := c.add_node(piece_id, kind_id, false, false, NODE_STATE_PRE_PLACED)
	piece["position"] = anchor_grid
	var j := c.add_joint(joint_id, "mn:" + parent_id, piece_id, "", JOINT_STATE_STABLE)
	j["parent_port_id"] = LevelGeometry.port_id("mn:" + parent_id, port_type)
	j["parent_anchor"] = anchor_grid
	j["child_anchor"] = anchor_grid
	return piece


## 注入三个接缝 spy；清掉默认惰性求值器，确保成功提交只走 spy。
func _install_spies(c: MountingController, piece_id: String = "F", parent_id: String = "P") -> Dictionary:
	var eval_spy := SpyEvaluator.new()
	eval_spy.piece_id = piece_id
	eval_spy.parent_id = parent_id
	c.load_evaluator = eval_spy
	var pool_spy := SpyPoolState.new()
	pool_spy.controller = c
	c.pool_state = pool_spy
	var moon_spy := SpyMoonReach.new()
	moon_spy.controller = c
	pool_spy.events = moon_spy.events
	c.moon_reach = moon_spy
	return {"eval": eval_spy, "pool": pool_spy, "moon": moon_spy}


# ---------------------------------------------------------------------------
# AC1：普通挂接建关节、写状态、入口 A 版本递增 + 同栈求值
# ---------------------------------------------------------------------------

func test_mount_writes_joint_and_states_once_with_version_bump_and_single_evaluation() -> void:
	var c := _controller()
	_pre_placed_tip(c, "P", "normal")
	c.add_node("F", "normal")
	var port := _port("mn:P", "HAND", Vector2(0.0, -3.0))
	var before := _snapshot(c)
	var checked := c.commit_check("mn:P", "F", port)
	assert_bool(checked.ok).is_true()
	assert_bool(checked.reason == CommitResult.NONE).is_true()
	assert_bool(_snapshot(c) == before).is_true()

	var spies := _install_spies(c)
	var result := c.commit("mn:P", "F", port)

	# 返回值：ok、reason 与 commit_check 一致（allowed/load 来自 #3 预览的同一组数字）。
	assert_bool(result.ok).is_true()
	assert_bool(result.reason == CommitResult.NONE).is_true()
	assert_int(result.allowed_load).is_equal(checked.allowed_load)
	assert_int(result.load_after).is_equal(checked.load_after)

	# 关节：state PRE、window_left 0、owner/child/端口/锚点沿用薄切片字典形状。
	var joint: Variant = c.chain.nodes["F"].get("parent_joint", null)
	assert_bool(joint is Dictionary).is_true()
	assert_str(String(joint.get("state", ""))).is_equal(JOINT_STATE_PRE)
	assert_int(int(joint.get("window_left", -1))).is_equal(0)
	assert_str(String(joint.get("parent_owner", ""))).is_equal("mn:P")
	assert_str(String(joint.get("child_node", ""))).is_equal("F")
	assert_str(String(joint.get("parent_port_id", ""))).is_equal("mn:P:HAND")
	assert_bool(joint.get("parent_anchor", null) == Vector2(0.0, -3.0)).is_true()
	assert_bool(joint.get("child_anchor", null) == Vector2(0.0, -3.0)).is_true()
	assert_str(String(joint.get("supporter", "x"))).is_equal("")
	var jid := String(joint.get("id", ""))
	assert_str(jid).is_not_equal("")
	assert_bool(c.chain.joints.has(jid)).is_true()
	assert_bool(is_same(c.chain.joints[jid], joint)).is_true()

	# 节点：piece → PRE_PLACED（可再次拖动），父挂上下家 → MOUNTED（GDD R2 状态图）。
	assert_str(String(c.chain.nodes["F"].get("state", ""))).is_equal(NODE_STATE_PRE_PLACED)
	assert_int(c.child_count("F")).is_equal(0)
	assert_bool(c.can_pick("F")).is_true()
	assert_str(String(c.chain.nodes["P"].get("state", ""))).is_equal(NODE_STATE_MOUNTED)
	assert_int(c.child_count("P")).is_equal(1)
	assert_bool(is_same(c.chain.nodes["P"]["child_joints"][0], joint)).is_true()

	# TR-014：chain_version 唯一写者 #5；成功后恰 +1；#3 只被调用一次且用递增后的版本。
	assert_int(c.chain_version).is_equal(1)
	assert_int(spies["eval"].calls.size()).is_equal(1)
	assert_int(int(spies["eval"].calls[0]["version"])).is_equal(1)
	assert_str(String(spies["eval"].calls[0]["piece_state"])).is_equal(NODE_STATE_PRE_PLACED)
	assert_bool(spies["eval"].calls[0]["piece_joint_id"] == jid).is_true()
	assert_bool(spies["eval"].results[0].has(jid)).is_true()

	# TR-029：全部状态写入完成后回调 #7 恰一次；入口 A #9.check(now_frame) 同帧恰一次且在 #7 之后。
	assert_int(spies["pool"].calls.size()).is_equal(1)
	assert_str(String(spies["pool"].calls[0]["node_id"])).is_equal("F")
	assert_bool(spies["pool"].calls[0]["has_joint"]).is_true()
	assert_int(int(spies["pool"].calls[0]["chain_version"])).is_equal(1)
	assert_str(String(spies["pool"].calls[0]["piece_state"])).is_equal(NODE_STATE_PRE_PLACED)
	assert_int(spies["moon"].calls.size()).is_equal(1)
	assert_bool(spies["pool"].events == ["record:F", "check:0"]).is_true()

	# 本 story 不动 used/decoy_used 记账（Story 011）与冻结旗标。
	assert_int(c.used).is_equal(0)
	assert_int(c.decoy_used).is_equal(0)
	assert_bool(c.is_frozen()).is_false()


func test_default_evaluator_is_kept_and_uses_incremented_version_not_a_stale_cache() -> void:
	var c := _controller()
	_mounted_parent(c, "P", "normal")
	c.add_node("F", "normal")
	var port := _port("mn:P", "HAND", Vector2(0.0, -2.0))
	# 真实 #3，先用挂载前的 v0 预热缓存：提交后的 v1 求值绝不能命中这份旧缓存。
	var evaluator := LoadEvaluator.new()
	var prewarm := evaluator.evaluate_all(
		{"nodes": c.chain.nodes.duplicate(true), "joints": c.chain.joints.duplicate(true)},
		0, false
	)
	assert_bool(prewarm.has("j_P")).is_true()
	c.load_evaluator = evaluator

	var result := c.commit("mn:P", "F", port)
	assert_bool(result.ok).is_true()
	assert_int(c.chain_version).is_equal(1)
	assert_bool(is_same(c.load_evaluator, evaluator)).is_true()
	# 之后用当前版本再取：结果里应含新关节，而不是旧缓存的 j_P-only 快照。
	var after := c.load_evaluator.evaluate_all(
		{"nodes": c.chain.nodes, "joints": c.chain.joints}, c.chain_version, c.wind_active
	)
	var new_jid := String(c.chain.nodes["F"]["parent_joint"]["id"])
	assert_bool(after.has(new_jid)).is_true()
	assert_bool(prewarm.has(new_jid)).is_false()
	assert_int(after.size()).is_equal(2)


# ---------------------------------------------------------------------------
# checked 非空：只免第二次 commit_check，其余强制工作一个都不省
# ---------------------------------------------------------------------------

func test_checked_skips_only_the_second_commit_check() -> void:
	var c := SpyController.new()
	_mounted_parent(c, "P", "normal")
	c.add_node("F", "normal")
	var port := _port("mn:P", "HAND", Vector2(0.0, -2.0))
	var spies := _install_spies(c)

	var checked := c.commit_check("mn:P", "F", port)
	assert_int(c.commit_check_calls).is_equal(1)
	assert_bool(checked.ok).is_true()
	assert_bool(checked.reason == CommitResult.NONE).is_true()

	var result := c.commit("mn:P", "F", port, null, checked)
	# 与 ADR-0015 一致：checked 非空 → 不再 commit_check/提交判定，同一个结果对象交回。
	assert_int(c.commit_check_calls).is_equal(1)
	assert_bool(is_same(result, checked)).is_true()
	# 但成功提交的强制工作全部照做，各恰一次。
	assert_int(c.chain_version).is_equal(1)
	assert_int(spies["eval"].calls.size()).is_equal(1)
	assert_int(int(spies["eval"].calls[0]["version"])).is_equal(1)
	assert_int(spies["pool"].calls.size()).is_equal(1)
	assert_int(spies["moon"].calls.size()).is_equal(1)


func test_checked_result_is_returned_unchanged_even_when_reason_is_overload_warn() -> void:
	var c := _controller()
	_mounted_parent(c, "P", "normal")
	c.add_node("F", "normal")
	var port := _port("mn:P", "HAND", Vector2(0.0, -2.0))
	var spies := _install_spies(c)
	# 真实预览会给出 NONE；用 overridden checked 证明 commit 不改它、也不重新判定。
	var checked := CommitResult.new(true, CommitResult.OVERLOAD_WARN, 30, 31)
	var result := c.commit("mn:P", "F", port, null, checked)
	assert_bool(is_same(result, checked)).is_true()
	assert_bool(result.ok).is_true()
	assert_bool(result.reason == CommitResult.OVERLOAD_WARN).is_true()
	assert_int(result.allowed_load).is_equal(30)
	assert_int(result.load_after).is_equal(31)
	assert_int(c.chain_version).is_equal(1)
	assert_int(spies["eval"].calls.size()).is_equal(1)
	assert_int(spies["pool"].calls.size()).is_equal(1)
	assert_int(spies["moon"].calls.size()).is_equal(1)


func test_without_checked_commit_runs_commit_check_itself_once() -> void:
	var c := SpyController.new()
	_mounted_parent(c, "P", "normal")
	c.add_node("F", "normal")
	var port := _port("mn:P", "HAND", Vector2(0.0, -2.0))
	var spies := _install_spies(c)
	var result := c.commit("mn:P", "F", port)
	assert_bool(result.ok).is_true()
	assert_int(c.commit_check_calls).is_equal(1)
	assert_int(c.chain_version).is_equal(1)
	assert_int(spies["eval"].calls.size()).is_equal(1)
	assert_int(spies["pool"].calls.size()).is_equal(1)
	assert_int(spies["moon"].calls.size()).is_equal(1)


func test_checked_rejected_result_returns_same_object_with_zero_writes_and_no_callbacks() -> void:
	var c := _controller()
	_mounted_parent(c, "P", "normal")
	c.add_node("F", "normal")
	var port := _port("mn:P", "HAND", Vector2(0.0, -2.0))
	var spies := _install_spies(c)
	var before := _snapshot(c)
	var rejected := CommitResult.new(false, CommitResult.PORT_TAKEN, 0, 0)
	var result := c.commit("mn:P", "F", port, null, rejected)
	assert_bool(is_same(result, rejected)).is_true()
	assert_bool(result.ok).is_false()
	assert_bool(result.reason == CommitResult.PORT_TAKEN).is_true()
	assert_bool(_snapshot(c) == before).is_true()
	assert_int(spies["eval"].calls.size()).is_equal(0)
	assert_int(spies["pool"].calls.size()).is_equal(0)
	assert_int(spies["moon"].calls.size()).is_equal(0)


# ---------------------------------------------------------------------------
# 被拒提交：零写入、零回调、版本不变
# ---------------------------------------------------------------------------

func test_rejected_commit_writes_nothing_bumps_nothing_and_fires_no_callbacks() -> void:
	# (a) frozen（terminal_won）→ TERMINAL
	var c := _controller()
	_mounted_parent(c, "P", "normal")
	c.add_node("F", "normal")
	var port := _port("mn:P", "HAND", Vector2(0.0, -2.0))
	var spies := _install_spies(c)
	c.terminal_won = true
	var before := _snapshot(c)
	var r_frozen := c.commit("mn:P", "F", port)
	assert_bool(r_frozen.ok).is_false()
	assert_bool(r_frozen.reason == CommitResult.TERMINAL).is_true()
	assert_bool(_snapshot(c) == before).is_true()
	assert_int(spies["eval"].calls.size()).is_equal(0)
	assert_int(spies["pool"].calls.size()).is_equal(0)
	assert_int(spies["moon"].calls.size()).is_equal(0)
	assert_int(c.chain_version).is_equal(0)

	# (b) 端口已占用 → PORT_TAKEN
	var c2 := _controller()
	_mounted_parent(c2, "P", "normal")
	_attached_tip(c2, "P", "X", "normal", "jx", "HAND", Vector2(0.0, -2.0))
	c2.add_node("F", "normal")
	var spies2 := _install_spies(c2)
	var before2 := _snapshot(c2)
	var r_taken := c2.commit("mn:P", "F", _port("mn:P", "HAND", Vector2(0.0, -2.0)))
	assert_bool(r_taken.ok).is_false()
	assert_bool(r_taken.reason == CommitResult.PORT_TAKEN).is_true()
	assert_bool(_snapshot(c2) == before2).is_true()
	assert_int(spies2["eval"].calls.size()).is_equal(0)
	assert_int(spies2["pool"].calls.size()).is_equal(0)
	assert_int(spies2["moon"].calls.size()).is_equal(0)

	# (c) protected(piece)：诱饵已挂（PRE_PLACED/MOUNTED）→ PROTECTED
	var c3 := _controller()
	_mounted_parent(c3, "P", "normal")
	_attached_tip(c3, "P", "D", "normal", "jd", "HAND", Vector2(0.0, -2.0))
	c3.chain.nodes["D"]["decoy"] = true
	var spies3 := _install_spies(c3)
	var before3 := _snapshot(c3)
	var r_prot := c3.commit("mn:P", "D", _port("mn:P", "HAND", Vector2(0.0, -2.0)))
	assert_bool(r_prot.ok).is_false()
	assert_bool(r_prot.reason == CommitResult.PROTECTED).is_true()
	assert_bool(_snapshot(c3) == before3).is_true()
	assert_int(spies3["eval"].calls.size()).is_equal(0)

	# (d) 成环：piece 挂在父下、且父是 piece 的后代 → CYCLE
	var c4 := _controller()
	_mounted_parent(c4, "P", "normal")
	_attached_tip(c4, "P", "X", "normal", "jx", "HAND", Vector2(0.0, -2.0))
	var spies4 := _install_spies(c4, "P", "X")
	var before4 := _snapshot(c4)
	# 把 P（链根下的已挂节点）挂到自己的下家 X 下 → 成环。
	var r_cycle := c4.commit("mn:X", "P", _port("mn:X", "HAND", Vector2(0.0, -4.0)))
	assert_bool(r_cycle.ok).is_false()
	assert_bool(r_cycle.reason == CommitResult.CYCLE).is_true()
	assert_bool(_snapshot(c4) == before4).is_true()
	assert_int(spies4["eval"].calls.size()).is_equal(0)

	# (e) 父未挂载 → NOT_MOUNTED
	var c5 := _controller()
	c5.add_node("U", "normal")
	c5.add_node("F", "normal")
	var spies5 := _install_spies(c5)
	var before5 := _snapshot(c5)
	var r_unmounted := c5.commit("mn:U", "F", _port("mn:U", "HAND", Vector2(0.0, -2.0)))
	assert_bool(r_unmounted.ok).is_false()
	assert_bool(r_unmounted.reason == CommitResult.NOT_MOUNTED).is_true()
	assert_bool(_snapshot(c5) == before5).is_true()
	assert_int(spies5["eval"].calls.size()).is_equal(0)

	# (f) 端口 owner 与 parent 不一致 → NO_PORT
	var c6 := _controller()
	_mounted_parent(c6, "P", "normal")
	_mounted_parent(c6, "Q", "normal", false, 20.0)
	c6.add_node("F", "normal")
	var spies6 := _install_spies(c6)
	var before6 := _snapshot(c6)
	var r_no_port := c6.commit("mn:P", "F", _port("mn:Q", "HAND", Vector2(20.0, -2.0)))
	assert_bool(r_no_port.ok).is_false()
	assert_bool(r_no_port.reason == CommitResult.NO_PORT).is_true()
	assert_bool(_snapshot(c6) == before6).is_true()
	assert_int(spies6["eval"].calls.size()).is_equal(0)


func test_commit_check_never_versions_evaluates_or_fires_callbacks() -> void:
	var c := SpyController.new()
	_mounted_parent(c, "P", "normal")
	c.add_node("F", "normal")
	var port := _port("mn:P", "HAND", Vector2(0.0, -2.0))
	var spies := _install_spies(c)
	var before := _snapshot(c)

	var ok := c.commit_check("mn:P", "F", port)
	assert_bool(ok.ok).is_true()
	# 再对一个非法用例：端口 owner 不匹配（NO_PORT）。
	var bad := c.commit_check("mn:P", "F", _port("mn:Q", "HAND"))
	assert_bool(bad.ok).is_false()

	assert_int(spies["eval"].calls.size()).is_equal(0)
	assert_int(spies["pool"].calls.size()).is_equal(0)
	assert_int(spies["moon"].calls.size()).is_equal(0)
	assert_bool(_snapshot(c) == before).is_true()
	assert_int(c.chain_version).is_equal(0)
	assert_bool(c.chain.nodes["F"].get("parent_joint", null) == null).is_true()


# ---------------------------------------------------------------------------
# AC2/AC4：replacing_joint 换端口——旧关节销毁、新关节建立、used 不变、只提交一次
# ---------------------------------------------------------------------------

func test_replacing_joint_destroys_old_joint_and_creates_new_one_on_another_port() -> void:
	var c := SpyController.new()
	_mounted_parent(c, "P", "longtail")
	_attached_tip(c, "P", "X", "normal", "jx_old", "HAND", Vector2(0.0, -2.0))
	var old_joint: Variant = c.chain.nodes["X"]["parent_joint"]
	var port := _port("mn:P", "TAIL_A", Vector2(0.0, -4.0))
	var spies := _install_spies(c, "X", "P")

	# 旧关节作为 replacing_joint 传入：占用/成环/容量检查排除旧关节。
	var checked := c.commit_check("mn:P", "X", port, "jx_old")
	assert_bool(checked.ok).is_true()
	assert_bool(checked.reason == CommitResult.NONE).is_true()
	assert_int(c.commit_check_calls).is_equal(1)

	var used_before := c.used
	var decoy_before := c.decoy_used
	var joints_before := c.chain.joints.size()
	var result := c.commit("mn:P", "X", port, "jx_old", checked)
	assert_bool(result.ok).is_true()
	assert_bool(is_same(result, checked)).is_true()

	# 旧关节真正销毁（joints 表 + parent.child_joints），不是标 BROKEN。
	assert_bool(c.chain.joints.has("jx_old")).is_false()
	assert_bool(is_same(old_joint, c.chain.nodes["X"]["parent_joint"])).is_false()
	assert_int(c.chain.joints.size()).is_equal(joints_before)

	# 新关节：state PRE、window_left 0、新端口、同 parent_owner/child。
	var new_joint: Dictionary = c.chain.nodes["X"]["parent_joint"]
	var new_jid := String(new_joint.get("id", ""))
	assert_str(new_jid).is_not_equal("jx_old")
	assert_str(new_jid).is_not_equal("")
	assert_str(String(new_joint.get("state", ""))).is_equal(JOINT_STATE_PRE)
	assert_int(int(new_joint.get("window_left", -1))).is_equal(0)
	assert_str(String(new_joint.get("parent_owner", ""))).is_equal("mn:P")
	assert_str(String(new_joint.get("child_node", ""))).is_equal("X")
	assert_str(String(new_joint.get("parent_port_id", ""))).is_equal("mn:P:TAIL_A")
	assert_bool(new_joint.get("parent_anchor", null) == Vector2(0.0, -4.0)).is_true()
	assert_bool(is_same(c.chain.joints[new_jid], new_joint)).is_true()

	# 父的 child_joints 只留新关节（旧引用摘掉，不重复计子）。
	assert_int((c.chain.nodes["P"]["child_joints"] as Array).size()).is_equal(1)
	assert_bool(is_same(c.chain.nodes["P"]["child_joints"][0], new_joint)).is_true()
	assert_int(c.child_count("P")).is_equal(1)

	# 状态不变（仍 PRE_PLACED、可再拖）；版本恰 +1；used/decoy 不动（Story 011）。
	assert_str(String(c.chain.nodes["X"].get("state", ""))).is_equal(NODE_STATE_PRE_PLACED)
	assert_bool(c.can_pick("X")).is_true()
	assert_str(String(c.chain.nodes["P"].get("state", ""))).is_equal(NODE_STATE_MOUNTED)
	assert_int(c.chain_version).is_equal(1)
	assert_int(c.used).is_equal(used_before)
	assert_int(c.decoy_used).is_equal(decoy_before)

	# 换端口只触发一次提交工作：commit_check 只有那一次、evaluate_all 一次、#7/#9 各一次。
	assert_int(c.commit_check_calls).is_equal(1)
	assert_int(spies["eval"].calls.size()).is_equal(1)
	assert_int(int(spies["eval"].calls[0]["version"])).is_equal(1)
	assert_bool(spies["eval"].calls[0]["piece_joint_id"] == new_jid).is_true()
	assert_int(spies["pool"].calls.size()).is_equal(1)
	assert_str(String(spies["pool"].calls[0]["node_id"])).is_equal("X")
	assert_int(spies["moon"].calls.size()).is_equal(1)
	assert_bool(spies["pool"].events == ["record:X", "check:0"]).is_true()


func test_replacing_joint_across_parents_rolls_back_old_parent_when_it_loses_its_last_child() -> void:
	var c := _controller()
	_mounted_parent(c, "P", "longtail")
	_pre_placed_tip(c, "Q", "normal", false, 30.0)
	_attached_tip(c, "P", "X", "normal", "jx_old", "HAND", Vector2(0.0, -2.0))
	assert_str(String(c.chain.nodes["P"].get("state", ""))).is_equal(NODE_STATE_MOUNTED)
	var port := _port("mn:Q", "HAND", Vector2(30.0, -3.0))

	var result := c.commit("mn:Q", "X", port, c.chain.nodes["X"]["parent_joint"])
	assert_bool(result.ok).is_true()
	assert_bool(result.reason == CommitResult.NONE).is_true()

	# 旧父 P：旧关节摘除后没有下家 → 退回 PRE_PLACED（否则 MOUNTED 会锁死它，can_pick 永远 false）；
	# 它自己挂到枝根的那个关节不受影响（P 仍在链上）。
	assert_bool(c.chain.joints.has("jx_old")).is_false()
	assert_int((c.chain.nodes["P"]["child_joints"] as Array).size()).is_equal(0)
	assert_str(String(c.chain.nodes["P"].get("state", ""))).is_equal(NODE_STATE_PRE_PLACED)
	assert_bool(c.can_pick("P")).is_true()
	assert_bool(c.chain.joints.has("j_P")).is_true()
	assert_int(c.child_count("P")).is_equal(0)

	# 新父 Q：PRE_PLACED 挂上第一个下家 → MOUNTED；X 仍为 PRE_PLACED 链尖。
	assert_str(String(c.chain.nodes["Q"].get("state", ""))).is_equal(NODE_STATE_MOUNTED)
	assert_int(c.child_count("Q")).is_equal(1)
	assert_str(String(c.chain.nodes["X"].get("state", ""))).is_equal(NODE_STATE_PRE_PLACED)
	assert_str(String(c.chain.nodes["X"]["parent_joint"].get("parent_owner", ""))).is_equal("mn:Q")
	assert_str(String(c.chain.nodes["X"]["parent_joint"].get("parent_port_id", ""))).is_equal("mn:Q:HAND")
	assert_int(c.chain_version).is_equal(1)


func test_replacing_joint_must_equal_joint_of_piece_else_rejected_with_zero_writes() -> void:
	var c := _controller()
	_mounted_parent(c, "P", "longtail")
	_attached_tip(c, "P", "X", "normal", "jx", "HAND", Vector2(0.0, -2.0))
	_mounted_parent(c, "Q", "normal", false, 30.0)
	_attached_tip(c, "Q", "Y", "normal", "jy", "HAND", Vector2(30.0, -3.0))
	var spies := _install_spies(c, "X", "Q")
	var before := _snapshot(c)

	# replacing 传了别人的关节（jy）≠ joint_of(X)（jx）→ 拒绝，不能借此偷偷重挂 X。
	var r := c.commit("mn:Q", "X", _port("mn:Q", "HAND"), "jy")
	assert_bool(r.ok).is_false()
	assert_bool(r.reason == CommitResult.NO_PORT).is_true()
	assert_bool(_snapshot(c) == before).is_true()
	assert_int(spies["eval"].calls.size()).is_equal(0)
	assert_int(spies["pool"].calls.size()).is_equal(0)
	assert_int(spies["moon"].calls.size()).is_equal(0)
	assert_int(c.chain_version).is_equal(0)


# ---------------------------------------------------------------------------
# 入口 A 的 #9.check 接缝与超重仍提交
# ---------------------------------------------------------------------------

func test_moon_reach_check_receives_now_frame_and_runs_only_when_not_frozen() -> void:
	var c := _controller()
	_mounted_parent(c, "P", "normal")
	c.add_node("F", "normal")
	c.now_frame = 42
	var spies := _install_spies(c)
	assert_bool(c.commit("mn:P", "F", _port("mn:P", "HAND", Vector2(0.0, -2.0))).ok).is_true()
	assert_int(spies["moon"].calls.size()).is_equal(1)
	assert_int(int(spies["moon"].calls[0]["now_frame"])).is_equal(42)
	assert_int(int(spies["moon"].calls[0]["chain_version"])).is_equal(1)
	assert_bool(spies["pool"].events == ["record:F", "check:42"]).is_true()

	# 冻结（terminal_won）时 commit 直接被 commit_check 拒 → 不调 #9.check、也不调 #7。
	var c2 := _controller()
	_mounted_parent(c2, "P", "normal")
	c2.add_node("F", "normal")
	var spies2 := _install_spies(c2)
	c2.terminal_won = true
	var r_frozen := c2.commit("mn:P", "F", _port("mn:P", "HAND", Vector2(0.0, -2.0)))
	assert_bool(r_frozen.ok).is_false()
	assert_bool(r_frozen.reason == CommitResult.TERMINAL).is_true()
	assert_int(spies2["moon"].calls.size()).is_equal(0)
	assert_int(spies2["pool"].calls.size()).is_equal(0)

	# 未注入 #9 或注入的对象没有 check() 方法（Feature 层才实现）时照常提交、不报错。
	var c3 := _controller()
	_mounted_parent(c3, "P", "normal")
	c3.add_node("F", "normal")
	c3.moon_reach = RefCounted.new()
	assert_bool(c3.commit("mn:P", "F", _port("mn:P", "HAND", Vector2(0.0, -2.0))).ok).is_true()
	assert_int(c3.chain_version).is_equal(1)

	# 未注入 #7 猴池时同样跳过记录回调。
	var c4 := _controller()
	_mounted_parent(c4, "P", "normal")
	c4.add_node("F", "normal")
	assert_bool(c4.pool_state == null).is_true()
	assert_bool(c4.commit("mn:P", "F", _port("mn:P", "HAND", Vector2(0.0, -2.0))).ok).is_true()
	assert_int(c4.chain_version).is_equal(1)


func test_overload_warn_is_still_committed_and_joint_starts_pre_with_zero_window() -> void:
	var c := SpyController.new()
	_pre_placed_tip(c, "P", "baby")
	c.add_node("F", "fat")
	var port := _port("mn:P", "HAND", Vector2(0.0, -1.5))
	var spies := _install_spies(c)

	# 预览：P=baby（C=10），F=fat（w=20）→ 20/10，超重仅 OVERLOAD_WARN，ok 仍为 true。
	var checked := c.commit_check("mn:P", "F", port)
	assert_bool(checked.ok).is_true()
	assert_bool(checked.reason == CommitResult.OVERLOAD_WARN).is_true()
	assert_int(checked.allowed_load).is_equal(10)
	assert_int(checked.load_after).is_equal(20)
	assert_int(c.chain_version).is_equal(0)

	var result := c.commit("mn:P", "F", port)
	# 提交不重新判定：同一松手结果的 reason/allowed/load 原样带出；超重不是拒绝。
	assert_bool(result.ok).is_true()
	assert_bool(result.reason == CommitResult.OVERLOAD_WARN).is_true()
	assert_int(result.allowed_load).is_equal(10)
	assert_int(result.load_after).is_equal(20)

	# 超重也照常写状态、递增版本、同栈求值一次、回调各一次；新关节仍是 PRE/window_left 0
	# （STABLE/STRAINING 判定与窗口迁移归 Story 006）。
	var joint: Dictionary = c.chain.nodes["F"]["parent_joint"]
	assert_str(String(joint.get("state", ""))).is_equal(JOINT_STATE_PRE)
	assert_int(int(joint.get("window_left", -1))).is_equal(0)
	assert_int(int(joint.get("window_total", -1))).is_equal(0)
	assert_str(String(c.chain.nodes["P"].get("state", ""))).is_equal(NODE_STATE_MOUNTED)
	assert_str(String(c.chain.nodes["F"].get("state", ""))).is_equal(NODE_STATE_PRE_PLACED)
	assert_int(c.chain_version).is_equal(1)
	assert_int(c.commit_check_calls).is_equal(2)
	assert_int(spies["eval"].calls.size()).is_equal(1)
	assert_int(int(spies["eval"].calls[0]["version"])).is_equal(1)
	assert_int(spies["pool"].calls.size()).is_equal(1)
	assert_int(spies["moon"].calls.size()).is_equal(1)
