extends GdUnitTestSuite
## Story 001 — 状态模型、单父树与核心谓词（Core / Logic，TR-mounting-fsm-001..007）。
## GDD: design/gdd/mounting-state-machine.md R2/R5/R6/R11a/R13；ADR-0002（单一写者、只读快照）。
## 纯字典/RefCounted 夹具；无 Node、无时钟、无外部 IO（写权扫描只读 res:// 源码文本）。

const NODE_UNPLACED := "UNPLACED"
const NODE_PRE_PLACED := "PRE_PLACED"
const NODE_MOUNTED := "MOUNTED"
const NODE_BROKEN := "BROKEN"
const JOINT_PRE := "PRE"
const JOINT_STABLE := "STABLE"
const JOINT_STRAINING := "STRAINING"
const JOINT_BROKEN := "BROKEN"

const CONTROLLER_PATH := "res://scripts/application/mounting_controller.gd"
## 旧薄切片 `attempt_runtime.gd` 头两行自标 VERTICAL SLICE - NOT FOR PRODUCTION，
## 用旧的 float 窗口并直接写 state；它不属于 #5，等集成 story 删除。写权扫描只跳过它。
const LEGACY_SLICE_FILE := "attempt_runtime.gd"


class StubPoolState:
	var blocked: Dictionary = {}

	func blocked_by(node_id: String) -> Array:
		return blocked.get(node_id, [])


func _controller() -> MountingController:
	return MountingController.new()


# ---------------------------------------------------------------------------
# AC: 两套状态枚举互不混用；初始值与字段形状
# ---------------------------------------------------------------------------

func test_state_enums_are_two_separate_sets() -> void:
	assert_array(ChainModel.NODE_STATES).is_equal([
		"UNPLACED", "PRE_PLACED", "MOUNTED", "BROKEN",
	])
	assert_array(ChainModel.JOINT_STATES).is_equal([
		"PRE", "STABLE", "STRAINING", "BROKEN",
	])
	# 节点态不出现关节专属值；关节态不出现节点专属值。
	for value in ["PRE", "STABLE", "STRAINING"]:
		assert_bool(ChainModel.NODE_STATES.has(value)).is_false()
	for value in ["UNPLACED", "PRE_PLACED", "MOUNTED"]:
		assert_bool(ChainModel.JOINT_STATES.has(value)).is_false()
	# 控制器转发同一套常量，不另起一份。
	assert_str(MountingController.NODE_STATE_UNPLACED).is_equal(ChainModel.NODE_STATE_UNPLACED)
	assert_str(MountingController.JOINT_STATE_BROKEN).is_equal(ChainModel.JOINT_STATE_BROKEN)


func test_new_node_and_joint_get_default_mechanism_states() -> void:
	var c := _controller()
	var node := c.add_node("N", "monkey")
	assert_str(node["state"]).is_equal(NODE_UNPLACED)
	assert_bool(node["decoy"]).is_false()
	assert_bool(node["sick"]).is_false()
	assert_bool(node["parent_joint"] == null).is_true()
	assert_array(node["child_joints"]).is_empty()

	c.add_node("P", "monkey", false, false, NODE_MOUNTED)
	var joint := c.add_joint("j", "P", "N")
	assert_str(joint["state"]).is_equal(JOINT_PRE)
	assert_int(joint["window_left"]).is_equal(0)
	assert_int(joint["window_total"]).is_equal(0)
	assert_str(joint["supporter"]).is_equal("")
	# 建图种子接好双向引用（Story 005 约定：关节字典引用）。
	assert_bool(is_same(node["parent_joint"], joint)).is_true()
	assert_bool(is_same(c.chain.nodes["P"]["child_joints"][0], joint)).is_true()


func test_chain_version_and_wind_proxy_through_controller() -> void:
	var c := _controller()
	assert_int(c.chain_version).is_equal(0)
	assert_bool(c.wind_active).is_false()
	c.chain_version = 3
	c.wind_active = true
	assert_int(c.chain.chain_version).is_equal(3)
	assert_bool(c.chain.wind_active).is_true()


# ---------------------------------------------------------------------------
# AC: 种子 helper 入参校验 — 非法 state 不建记录；第二父关节被拒且零写入
# ---------------------------------------------------------------------------

func test_add_node_rejects_unknown_state_without_creating_record() -> void:
	var c := _controller()
	# 节点枚举之外的 state（包括关节态、小写近似值、空串）一律拒绝。
	for bad in ["PRE", "pre_placed", "", "UNKNOWN"]:
		assert_bool(c.add_node("BAD", "monkey", false, false, bad).is_empty()).is_true()
		assert_bool(c.chain.nodes.has("BAD")).is_false()
	assert_int(c.chain.nodes.size()).is_equal(0)
	assert_array(c.chain.joints.keys()).is_empty()

	# 合法 state 照常创建，记录形状不变。
	var ok := c.add_node("OK", "monkey", false, false, NODE_MOUNTED)
	assert_int(c.chain.nodes.size()).is_equal(1)
	assert_str(ok["state"]).is_equal(NODE_MOUNTED)
	assert_bool(ok["decoy"]).is_false()
	assert_array(ok["child_joints"]).is_empty()


func test_add_joint_rejects_unknown_state_without_creating_record() -> void:
	var c := _controller()
	var p := c.add_node("P", "monkey", false, false, NODE_MOUNTED)
	var ch := c.add_node("C", "monkey", false, false, NODE_PRE_PLACED)
	for bad in ["UNPLACED", "MOUNTED", "pre", "", "UNKNOWN"]:
		assert_bool(c.add_joint("bad", "P", "C", "", bad).is_empty()).is_true()
		assert_bool(c.chain.joints.has("bad")).is_false()
	# 零写入：父的 child_joints、子的 parent_joint 都没动。
	assert_array(c.chain.joints.keys()).is_empty()
	assert_bool(ch["parent_joint"] == null).is_true()
	assert_array(p["child_joints"]).is_empty()
	assert_int(c.child_count("P")).is_equal(0)
	# 合法 state 照常创建。
	var ok := c.add_joint("ok", "P", "C")
	assert_bool(c.chain.joints.has("ok")).is_true()
	assert_str(ok["state"]).is_equal(JOINT_PRE)
	assert_bool(is_same(ch["parent_joint"], ok)).is_true()
	assert_int(c.child_count("P")).is_equal(1)


func test_add_joint_rejects_second_parent_and_keeps_old_parent_link() -> void:
	var c := _controller()
	var p1 := c.add_node("P1", "monkey", false, false, NODE_MOUNTED)
	var p2 := c.add_node("P2", "monkey", false, false, NODE_MOUNTED)
	var ch := c.add_node("C", "monkey", false, false, NODE_PRE_PLACED)
	var first := c.add_joint("j1", "P1", "C")

	# 第二父被拒：返回空字典，新关节不登记、第二父 child_joints 不变、子仍指旧父关节。
	assert_bool(c.add_joint("j2", "P2", "C").is_empty()).is_true()
	assert_bool(c.chain.joints.has("j2")).is_false()
	assert_array(c.chain.joints.keys()).is_equal(["j1"])
	assert_array(p2["child_joints"]).is_empty()
	assert_int(p1["child_joints"].size()).is_equal(1)
	assert_bool(is_same(p1["child_joints"][0], first)).is_true()
	assert_bool(is_same(ch["parent_joint"], first)).is_true()
	assert_int(c.child_count("P1")).is_equal(1)
	assert_int(c.child_count("P2")).is_equal(0)

	# 同一父重复挂也拒绝（child_node 已有 parent_joint）。
	assert_bool(c.add_joint("j3", "P1", "C").is_empty()).is_true()
	assert_bool(c.chain.joints.has("j3")).is_false()
	assert_int(p1["child_joints"].size()).is_equal(1)

	# 旧父关节标 BROKEN 也不自动清 parent_joint（清理是 Story 005/010 的写入口职责）：
	# 单父树仍成立，第二父继续被拒。
	first["state"] = JOINT_BROKEN
	assert_bool(c.add_joint("j4", "P2", "C").is_empty()).is_true()
	assert_bool(c.chain.joints.has("j4")).is_false()
	assert_array(p2["child_joints"]).is_empty()
	assert_bool(is_same(ch["parent_joint"], first)).is_true()
	assert_int(c.child_count("P1")).is_equal(0)


# ---------------------------------------------------------------------------
# AC 1 + locked/detachable 边界
# ---------------------------------------------------------------------------

func test_locked_parent_is_not_pickable_but_tip_child_is() -> void:
	# GIVEN J 已挂 1 个下家 T，且 T 是链尖。
	var c := _controller()
	c.add_node("J", "monkey", false, false, NODE_MOUNTED)
	c.add_node("T", "monkey", false, false, NODE_PRE_PLACED)
	c.add_joint("j1", "J", "T")
	# THEN J 锁死，不可拖动；J 仍锁死（取下 T 不改变 J 的 child_count，直到关节删除）。
	assert_int(c.child_count("J")).is_equal(1)
	assert_bool(c.locked("J")).is_true()
	assert_bool(c.detachable("J")).is_false()
	assert_bool(c.can_pick("J")).is_false()
	# AND T 是链尖，可被取下（can_pick 通过；实际取下走 detach_tip）。
	assert_int(c.child_count("T")).is_equal(0)
	assert_bool(c.locked("T")).is_false()
	assert_bool(c.detachable("T")).is_true()
	assert_bool(c.can_pick("T")).is_true()


func test_locked_and_detachable_boundaries_at_child_count_0_1_2() -> void:
	var c := _controller()
	c.add_node("N", "monkey", false, false, NODE_PRE_PLACED)
	assert_int(c.child_count("N")).is_equal(0)
	assert_bool(c.locked("N")).is_false()
	assert_bool(c.detachable("N")).is_true()

	c.add_node("A", "monkey", false, false, NODE_PRE_PLACED)
	c.add_joint("ja", "N", "A")
	assert_int(c.child_count("N")).is_equal(1)
	assert_bool(c.locked("N")).is_true()
	assert_bool(c.detachable("N")).is_false()

	c.add_node("B", "monkey", false, false, NODE_PRE_PLACED)
	c.add_joint("jb", "N", "B")
	assert_int(c.child_count("N")).is_equal(2)
	assert_bool(c.locked("N")).is_true()
	assert_bool(c.detachable("N")).is_false()
	# 子节点自身仍是链尖。
	assert_bool(c.locked("A")).is_false()
	assert_bool(c.detachable("A")).is_true()


func test_broken_joint_is_not_counted_as_active_child() -> void:
	var c := _controller()
	c.add_node("P", "monkey", false, false, NODE_MOUNTED)
	c.add_node("A", "monkey", false, false, NODE_PRE_PLACED)
	c.add_node("B", "monkey", false, false, NODE_BROKEN)
	var ja := c.add_joint("ja", "P", "A")
	c.add_joint("jb", "P", "B", "", JOINT_BROKEN)
	assert_int(c.child_count("P")).is_equal(1)
	# BROKEN 关节已从承载树摘除：A 的父关节一旦标 BROKEN，P 的 child_count 归零。
	ja["state"] = JOINT_BROKEN
	assert_int(c.child_count("P")).is_equal(0)
	assert_bool(c.locked("P")).is_false()
	assert_bool(c.detachable("P")).is_true()


func test_child_count_tolerates_joint_id_strings_in_child_joints() -> void:
	# 薄切片形状：child_joints 存 joint id 字符串；本谓词对两种形状都只读解析。
	var c := _controller()
	c.add_node("P", "monkey", false, false, NODE_MOUNTED)
	c.add_node("A", "monkey", false, false, NODE_PRE_PLACED)
	c.add_joint("ja", "P", "A")
	c.chain.nodes["P"]["child_joints"] = ["ja"]
	assert_int(c.child_count("P")).is_equal(1)
	c.chain.joints["ja"]["state"] = JOINT_BROKEN
	assert_int(c.child_count("P")).is_equal(0)


func test_child_count_and_joint_of_accept_node_dictionary_or_id() -> void:
	var c := _controller()
	var p := c.add_node("P", "monkey", false, false, NODE_MOUNTED)
	var child := c.add_node("C", "monkey", false, false, NODE_PRE_PLACED)
	var joint := c.add_joint("j", "P", "C")
	assert_int(c.child_count(p)).is_equal(1)
	assert_int(c.child_count("P")).is_equal(1)
	assert_int(c.child_count("missing")).is_equal(0)
	assert_object(c.joint_of(child)).is_same(joint)
	assert_object(c.joint_of("C")).is_same(joint)
	assert_object(c.joint_of(p)).is_null()
	assert_object(c.joint_of("missing")).is_null()


# ---------------------------------------------------------------------------
# AC: protected 三来源与关系清除后自动解除
# ---------------------------------------------------------------------------

func test_unmounted_decoy_is_not_protected_and_mounted_decoy_is() -> void:
	var c := _controller()
	# 池中的诱饵（UNPLACED）可被拾取；挂上即 PROTECTED。
	c.add_node("D0", "decoy", true, false, NODE_UNPLACED)
	assert_bool(c.protected("D0")).is_false()
	assert_bool(c.can_pick("D0")).is_true()

	c.add_node("P", "monkey", false, false, NODE_MOUNTED)
	c.add_node("D1", "decoy", true, false, NODE_PRE_PLACED)
	c.add_joint("jd1", "P", "D1")
	assert_bool(c.protected("D1")).is_true()
	assert_bool(c.can_pick("D1")).is_false()

	# MOUNTED 状态的诱饵（有/无下家）同样受保护。
	c.add_node("D2", "decoy", true, false, NODE_MOUNTED)
	c.add_joint("jd2", "P", "D2")
	assert_bool(c.protected("D2")).is_true()
	assert_bool(c.can_pick("D2")).is_false()

	# 非诱饵、无托举关系的普通链尖不受诱饵规则影响。
	c.add_node("T", "monkey", false, false, NODE_PRE_PLACED)
	c.add_joint("jt", "P", "T")
	assert_bool(c.protected("T")).is_false()
	assert_bool(c.can_pick("T")).is_true()


func test_supporter_and_supported_tip_are_protected_until_relation_clears() -> void:
	var c := _controller()
	c.add_node("P", "monkey", false, false, NODE_MOUNTED)
	c.add_node("T", "monkey", false, false, NODE_PRE_PLACED)
	c.add_node("S", "monkey", false, false, NODE_PRE_PLACED)
	var jt := c.add_joint("jt", "P", "T")
	c.add_joint("js", "P", "S")
	# T 正被 S 托举：T.supporter = S。
	jt["supporter"] = "S"

	# 有效托举者 S：is_supporter + protected；被托举链尖 T：protected。
	assert_bool(c.is_supporter("S")).is_true()
	assert_bool(c.is_supporter("T")).is_false()
	assert_bool(c.protected("S")).is_true()
	assert_bool(c.protected("T")).is_true()
	assert_bool(c.can_pick("S")).is_false()
	assert_bool(c.can_pick("T")).is_false()
	# 托举者 / 被托举者本身仍可被 child_count/joint_of 查询（只读关系未变）。
	assert_int(c.child_count("S")).is_equal(0)
	assert_int(c.child_count("T")).is_equal(0)
	assert_object(c.joint_of("T")).is_same(jt)

	# 关系清除后下一次查询自动解除，无需写回节点字段。
	jt["supporter"] = ""
	assert_bool(c.is_supporter("S")).is_false()
	assert_bool(c.protected("S")).is_false()
	assert_bool(c.protected("T")).is_false()
	assert_bool(c.can_pick("S")).is_true()
	assert_bool(c.can_pick("T")).is_true()


func test_is_supporter_only_counts_active_joints_and_non_empty_supporter() -> void:
	var c := _controller()
	c.add_node("P", "monkey", false, false, NODE_MOUNTED)
	c.add_node("T", "monkey", false, false, NODE_PRE_PLACED)
	c.add_node("S", "monkey", false, false, NODE_PRE_PLACED)
	var jt := c.add_joint("jt", "P", "T")
	jt["supporter"] = "S"
	for state in [JOINT_PRE, JOINT_STABLE, JOINT_STRAINING]:
		jt["state"] = state
		assert_bool(c.is_supporter("S")).is_true()
	# BROKEN 关节不是活动 Joint：不再构成托举者。
	jt["state"] = JOINT_BROKEN
	assert_bool(c.is_supporter("S")).is_false()
	# 空串 / null supporter 视为无托举。
	jt["state"] = JOINT_STABLE
	jt["supporter"] = ""
	assert_bool(c.is_supporter("S")).is_false()
	assert_bool(c.protected("T")).is_false()
	jt["supporter"] = null
	assert_bool(c.is_supporter("S")).is_false()
	assert_bool(c.protected("T")).is_false()
	# 未知节点不构成托举者。
	assert_bool(c.is_supporter("nobody")).is_false()
	assert_bool(c.is_supporter("")).is_false()


func test_supported_tip_is_protected_even_when_supporter_node_is_gone() -> void:
	# joint_of(node).supporter != null 是字面条件：托举者节点记录不在时，链尖仍受保护。
	var c := _controller()
	c.add_node("P", "monkey", false, false, NODE_MOUNTED)
	c.add_node("T", "monkey", false, false, NODE_PRE_PLACED)
	var jt := c.add_joint("jt", "P", "T")
	jt["supporter"] = "ghost"
	assert_bool(c.protected("T")).is_true()
	assert_bool(c.can_pick("T")).is_false()
	jt["supporter"] = ""
	assert_bool(c.protected("T")).is_false()
	assert_bool(c.can_pick("T")).is_true()


# ---------------------------------------------------------------------------
# AC: frozen 四 flag 的 16 组合真值表；can_pick 冻结时为 false
# ---------------------------------------------------------------------------

func test_frozen_is_the_or_of_four_flags_over_all_16_combinations() -> void:
	var c := _controller()
	for mask in range(16):
		var terminal := (mask & 1) != 0
		var breaking := (mask & 2) != 0
		var timeout := (mask & 4) != 0
		var locked_input := (mask & 8) != 0
		var expected := terminal or breaking or timeout or locked_input
		c.terminal_won = terminal
		c.break_pending = breaking
		c.timeout_closed = timeout
		c.set_input_locked(locked_input)

		assert_bool(c.frozen).is_equal(expected)
		assert_bool(c.is_frozen()).is_equal(expected)
		var node_id := "N%d" % mask
		c.add_node(node_id, "monkey")
		# 未受保护、未锁定的 UNPLACED 节点：只有 frozen 决定可拾取性。
		assert_bool(c.can_pick(node_id)).is_equal(not expected)

	# 复位全部 flag 后恢复可拾取。
	c.terminal_won = false
	c.break_pending = false
	c.timeout_closed = false
	c.set_input_locked(false)
	assert_bool(c.frozen).is_false()
	assert_bool(c.can_pick("N0")).is_true()


func test_set_input_locked_is_the_input_lock_channel() -> void:
	var c := _controller()
	assert_bool(c.input_locked).is_false()
	assert_bool(c.frozen).is_false()
	c.set_input_locked(true)
	assert_bool(c.input_locked).is_true()
	assert_bool(c.frozen).is_true()
	# 输入锁不碰其它三个 flag，也不写节点状态。
	assert_bool(c.terminal_won).is_false()
	assert_bool(c.break_pending).is_false()
	assert_bool(c.timeout_closed).is_false()
	c.add_node("U", "monkey")
	assert_bool(c.can_pick("U")).is_false()
	c.set_input_locked(false)
	assert_bool(c.input_locked).is_false()
	assert_bool(c.frozen).is_false()
	assert_bool(c.can_pick("U")).is_true()


# ---------------------------------------------------------------------------
# AC: can_pick 矩阵
# ---------------------------------------------------------------------------

func test_can_pick_matrix_covers_states_roles_and_children() -> void:
	var c := _controller()
	c.add_node("ROOT", "monkey", false, false, NODE_MOUNTED)

	# UNPLACED（池中）可拾取。
	c.add_node("U", "monkey", false, false, NODE_UNPLACED)
	assert_bool(c.can_pick("U")).is_true()

	# PRE_PLACED 链尖（已挂、无下家）可拾取。
	c.add_node("TIP", "monkey", false, false, NODE_PRE_PLACED)
	c.add_joint("jtip", "ROOT", "TIP")
	assert_bool(c.can_pick("TIP")).is_true()

	# 已挂有子的节点（即使机制态写成 PRE_PLACED）锁死。
	c.add_node("MID", "monkey", false, false, NODE_PRE_PLACED)
	c.add_node("LEAF", "monkey", false, false, NODE_PRE_PLACED)
	c.add_joint("jmid", "ROOT", "MID")
	c.add_joint("jleaf", "MID", "LEAF")
	assert_bool(c.can_pick("MID")).is_false()
	assert_bool(c.can_pick("LEAF")).is_true()

	# MOUNTED 链尖不在 {UNPLACED, PRE_PLACED}：不可拾取。
	c.add_node("MT", "monkey", false, false, NODE_MOUNTED)
	c.add_joint("jmt", "ROOT", "MT")
	assert_bool(c.can_pick("MT")).is_false()

	# BROKEN 不可拾取。
	c.add_node("BR", "monkey", false, false, NODE_BROKEN)
	assert_bool(c.can_pick("BR")).is_false()

	# 已挂载诱饵、有效托举者、被托举链尖（见各自的专项测试）都不可拾取。
	c.add_node("D", "decoy", true, false, NODE_PRE_PLACED)
	c.add_joint("jd", "ROOT", "D")
	assert_bool(c.can_pick("D")).is_false()

	c.add_node("SUP", "monkey", false, false, NODE_PRE_PLACED)
	c.add_node("HELD", "monkey", false, false, NODE_PRE_PLACED)
	var jheld := c.add_joint("jheld", "ROOT", "HELD")
	c.add_joint("jsup", "ROOT", "SUP")
	jheld["supporter"] = "SUP"
	assert_bool(c.can_pick("SUP")).is_false()
	assert_bool(c.can_pick("HELD")).is_false()
	# 清除托举关系后，两个链尖都恢复可拾取。
	jheld["supporter"] = ""
	assert_bool(c.can_pick("SUP")).is_true()
	assert_bool(c.can_pick("HELD")).is_true()

	# 冻结（任一 flag）时全部不可拾取；解除后恢复。
	c.terminal_won = true
	assert_bool(c.can_pick("U")).is_false()
	assert_bool(c.can_pick("TIP")).is_false()
	c.terminal_won = false
	assert_bool(c.can_pick("U")).is_true()
	assert_bool(c.can_pick("TIP")).is_true()

	# 节点字典与 id 入参结果一致。
	assert_bool(c.can_pick(c.chain.nodes["TIP"])).is_true()
	assert_bool(c.can_pick(c.chain.nodes["MID"])).is_false()
	# 未知节点不可拾取。
	assert_bool(c.can_pick("missing")).is_false()


func test_can_pick_requires_empty_blocked_by_from_pool() -> void:
	var c := _controller()
	c.add_node("A", "monkey")
	c.add_node("B", "monkey")
	assert_bool(c.can_pick("A")).is_true()

	var pool := StubPoolState.new()
	pool.blocked = {"A": ["B"]}
	c.pool_state = pool
	assert_array(c.blocked_by("A")).is_equal(["B"])
	assert_bool(c.can_pick("A")).is_false()
	# 没被压住的节点照常可拾取；blocked_by 只影响有返回值的节点。
	assert_bool(c.can_pick("B")).is_true()
	assert_array(c.blocked_by("B")).is_empty()

	# 压住关系清除（#7 快照变化）后下一次查询自动恢复。
	pool.blocked = {}
	assert_bool(c.can_pick("A")).is_true()

	# 未注入 / 不提供 blocked_by 的对象：视为空，不报错。
	c.pool_state = RefCounted.new()
	assert_bool(c.can_pick("A")).is_true()
	assert_array(c.blocked_by("A")).is_empty()
	c.pool_state = null
	assert_bool(c.can_pick("A")).is_true()


# ---------------------------------------------------------------------------
# AC: 写权扫描 — state / window_left 赋值只允许在 mounting_controller.gd
# ---------------------------------------------------------------------------

func _gd_files_under(root: String) -> Array[String]:
	var files: Array[String] = []
	var dir := DirAccess.open(root)
	if dir == null:
		return files
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if dir.current_is_dir():
			files.append_array(_gd_files_under(root.path_join(entry)))
		elif entry.ends_with(".gd"):
			files.append(root.path_join(entry))
		entry = dir.get_next()
	dir.list_dir_end()
	return files


func test_mechanism_state_assignments_only_live_in_mounting_controller() -> void:
	# 匹配 `x.state =` / `x.window_left =` / `x["state"] =` / `x["window_left"] =`
	# 以及复合赋值（+= 等）；排除比较（== / !=）。
	var regex := RegEx.new()
	var err := regex.compile(
		r"(?:\.\s*(?:state|window_left)|\[\s*\"(?:state|window_left)\"\s*\])\s*(?:\+=|-=|\*=|/=|=(?!=))"
	)
	assert_int(err).is_equal(OK)

	var files := _gd_files_under("res://scripts")
	assert_bool(files.has(CONTROLLER_PATH)).is_true()

	var controller_matches := 0
	var violations: Array[String] = []
	for path in files:
		var text := FileAccess.get_file_as_string(path)
		# 旧薄切片不是 #5，等集成 story 删除；豁免前先确认它确实自标 NOT FOR PRODUCTION，
		# 避免豁免被别的文件冒用。
		if path.ends_with("/" + LEGACY_SLICE_FILE):
			var header_lines := text.split("\n").slice(0, 5)
			assert_bool(
				"\n".join(header_lines).contains("NOT FOR PRODUCTION")
			).override_failure_message(
				"豁免文件 %s 的文件头必须含 NOT FOR PRODUCTION" % path
			).is_true()
			continue
		var lines := text.split("\n")
		for i in range(lines.size()):
			if regex.search(lines[i]) != null:
				if path == CONTROLLER_PATH:
					controller_matches += 1
				else:
					violations.append("%s:%d: %s" % [path, i + 1, lines[i].strip_edges()])
	# 正向断言：唯一允许写入的文件必须真的匹配到 state/window_left 赋值，
	# 否则正则写坏了测试也会静默通过。
	assert_bool(controller_matches > 0).override_failure_message(
		"写权扫描正向断言失败：%s 未匹配到任何 state/window_left 赋值，检查扫描正则" % CONTROLLER_PATH
	).is_true()
	assert_array(violations).is_empty()
