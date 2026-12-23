extends GdUnitTestSuite
## Story 006 — 窗口迁移、固定 tick 递减与补帧上限（Core / Logic，TR-mounting-fsm-015）。
## GDD: design/gdd/mounting-state-machine.md R10 / F6 / R2 关节状态表；ADR-0001（固定 60Hz 整数 tick）、
## ADR-0006、ADR-0002（单一写者）。纯 RefCounted/Dictionary 夹具：无 Node、无墙钟、无真实 delta。
##
## 超载夹具为何是这个形状（Story 004 起 C_eff 属承重方 parent_node，不是 child）：
##   br:root → P(fat, C=4.0) → T(twintail, w=1.2) → n 只 fat 子猴（每只 w=2.0）
##   - j_P：承重方是枝根（C=INF，本切片无 grip）→ 永不超载；
##   - j_T：承重方 P（C=40 十分位），L = T 整段（12 + 20×n）→ n≥2 时超载；
##   - j_F*：承重方 T（C=35 十分位），L = 单只 fat（20）→ 不超载。
##   n=2 → L=52,C=40 → window_s 2.9；n=3 → L=72,C=40 → window_s 1.9（→ 11 ticks）。
## dx=0：全部节点 position.x=0、锚点 anchor_grid.x=0，故 L 就是子树重量和，无剪切项。

const EPSILON := 0.000001

const NODE_STATE_PRE_PLACED := ChainModel.NODE_STATE_PRE_PLACED
const NODE_STATE_MOUNTED := ChainModel.NODE_STATE_MOUNTED
const JOINT_STATE_PRE := ChainModel.JOINT_STATE_PRE
const JOINT_STATE_STABLE := ChainModel.JOINT_STATE_STABLE
const JOINT_STATE_STRAINING := ChainModel.JOINT_STATE_STRAINING
const JOINT_STATE_BROKEN := ChainModel.JOINT_STATE_BROKEN

const CONTROLLER_PATH := "res://scripts/application/mounting_controller.gd"
## 旧薄切片头几行自标 VERTICAL SLICE - NOT FOR PRODUCTION，用旧的 float 窗口直接写 state；
## 它不属于 #5，等集成 story 删除。写权扫描只跳过它（与 Story 001 的写权扫描同口径）。
const LEGACY_SLICE_FILE := "attempt_runtime.gd"


## #3 求值器 spy：只记录每次 `evaluate_all` 的实参/返回值，再转发真实求值（不改变缓存语义）。
class CountingEvaluator extends LoadEvaluator:
	var calls: Array = []
	var returned: Array = []

	func evaluate_all(chain: Dictionary, chain_version: int, wind_active: bool) -> Dictionary:
		calls.append({"version": chain_version, "wind_active": wind_active})
		var results := super.evaluate_all(chain, chain_version, wind_active)
		returned.append(results)
		return results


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


## 只读指纹：节点/关节全图 + 记账 + 版本 + 全部冻结旗标。用于「零写入」断言。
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


## 挂在枝上的承重方 P（MOUNTED，关节 j_P：br:root → P，C=INF 永不超载）。
func _mounted_parent(c: MountingController, node_id: String, kind_id: String,
		sick: bool = false, x: float = 0.0) -> Dictionary:
	var p := c.add_node(node_id, kind_id, false, sick, NODE_STATE_MOUNTED)
	p["position"] = Vector2(x, 0.0)
	var j := c.add_joint("j_" + node_id, "br:root", node_id, "", JOINT_STATE_STABLE)
	j["parent_port_id"] = "br:root:HAND"
	j["parent_anchor"] = Vector2(x, -2.0)
	return p


## br:root → P(fat) → T(twintail)，尚不挂 fat 子猴；j_T 初始 PRE、window 0。
func _build_chain(c: MountingController) -> void:
	_mounted_parent(c, "P", "fat")
	c.add_node("T", "twintail")
	var r := c.commit("P", "T", _port("mn:P", "HAND", Vector2(0.0, -4.0)))
	assert_bool(r.ok).override_failure_message("夹具：P → T 应可提交").is_true()


## 往 T 挂第 `index`（1..3）只 fat 子猴：端口 HAND / TAIL_A / TAIL_B（twintail 的 3 个锚点）。
func _attach_fat(c: MountingController, index: int) -> void:
	var fid := "F%d" % index
	c.add_node(fid, "fat")
	var port_type: String = ["HAND", "TAIL_A", "TAIL_B"][index - 1]
	var r := c.commit("T", fid, _port("mn:T", port_type, Vector2(0.0, -6.0 - float(index))))
	assert_bool(r.ok).override_failure_message("夹具：T → %s 应可提交" % fid).is_true()


## T 的上方关节（承重方 P → child T）。三者随 commit 生成，用对象引用断言同一性。
func _j_t(c: MountingController) -> Dictionary:
	return c.chain.nodes["T"]["parent_joint"]


## 用真实求解器读当前版本下 j_T 的 JointEval（只读；测试自建 evaluator，不碰控制器的缓存）。
func _eval_j_t(c: MountingController) -> Dictionary:
	var evals := LoadEvaluator.new().evaluate_all(
		{"nodes": c.chain.nodes, "joints": c.chain.joints}, c.chain_version, c.wind_active
	)
	return evals.get(String(_j_t(c).get("id", "")), {})


# ---------------------------------------------------------------------------
# window_of 的三个算例与 tick 换算（3.5s / 3.1s / 1.2s）
# ---------------------------------------------------------------------------

func test_window_ticks_conversion_for_three_examples() -> void:
	# GDD F6：window_of(joint) = round1(clamp(3.5 − 2.0×(L_eff/C_eff−1), 1.2, 3.5)) 秒。
	assert_float(MonkeyConstants.window_of(36, 30)).is_equal_approx(3.1, EPSILON)    # ratio 1.2 → 3.1
	assert_float(MonkeyConstants.window_of(65, 30)).is_equal_approx(1.2, EPSILON)    # 夹到下限 1.2
	assert_float(MonkeyConstants.window_of(100, 30)).is_equal_approx(1.2, EPSILON)   # 仍夹在下限 1.2
	assert_float(Units.window_of(30, 30)).is_equal_approx(3.5, EPSILON)              # 公式上限 3.5（未超载）
	assert_float(MonkeyConstants.window_of(30, 30)).is_equal_approx(0.0, EPSILON)    # 未超载 → 0.0（不进窗口）
	# tick 数 = roundi(round1(seconds) × 6)，用整数十分位 (tenths×6+5)/10 四舍五入：
	#   3.5 s → 21；3.1 s → 18.6 进 → 19；1.2 s → 7.2 舍 → 7；2.1 s → 12.6 进 → 13；1.9 s → 11.4 舍 → 11。
	assert_int(MountingController.window_ticks_from_seconds(3.5)).is_equal(21)
	assert_int(MountingController.window_ticks_from_seconds(3.1)).is_equal(19)
	assert_int(MountingController.window_ticks_from_seconds(1.2)).is_equal(7)
	assert_int(MountingController.window_ticks_from_seconds(2.1)).is_equal(13)
	assert_int(MountingController.window_ticks_from_seconds(1.9)).is_equal(11)
	# 口径必须是四舍五入而不是截断：int(3.1×6)=18 会静默少 1 tick；下限 1 tick（绝不 0 初值）。
	assert_bool(MountingController.window_ticks_from_seconds(3.1) != 18).is_true()
	assert_int(MountingController.window_ticks_from_seconds(0.0)).is_equal(1)


# ---------------------------------------------------------------------------
# AC3：STABLE + overloaded → STRAINING 且 window_left = window_of(joint)（完整初值）
# ---------------------------------------------------------------------------

func test_stable_joint_becomes_straining_with_full_window_on_first_overload() -> void:
	var c := _controller()
	_build_chain(c)
	# 第一个 tick：T 下还没有下家 → j_T 不超载：PRE → STABLE（GDD R2「PRE → STABLE 初挂且未超载」）。
	c.tick_windows(1)
	var jt := _j_t(c)
	assert_str(String(jt.get("state", ""))).is_equal(JOINT_STATE_STABLE)
	assert_int(int(jt.get("window_left", -1))).is_equal(0)
	assert_int(int(jt.get("window_total", -1))).is_equal(0)

	# 挂 3 只 fat：L(j_T)=72 > C(P)=40。结构变更（commit）本身不改 j_T 的 state/window，迁移只在 tick。
	for i in range(1, 4):
		_attach_fat(c, i)
	assert_int(c.child_count("T")).is_equal(3)
	assert_str(String(jt.get("state", ""))).is_equal(JOINT_STATE_STABLE)
	assert_int(int(jt.get("window_left", -1))).is_equal(0)

	# 先确认 #3 的读数与公式：l=72,c=40（承重方 P 的容量，不是 child T）→ ratio 1.8 → window_s=1.9。
	var ev := _eval_j_t(c)
	assert_bool(bool(ev.get("overloaded", false))).is_true()
	assert_int(int(ev.get("l_tenths", 0))).is_equal(72)
	assert_int(int(ev.get("c_tenths", 0))).is_equal(40)
	assert_float(float(ev.get("window_s", 0.0))).is_equal_approx(1.9, EPSILON)

	# tick：STABLE + 超载 → STRAINING，完整初值 1.9 s → 11 ticks；进入的这一 tick 不递减。
	c.tick_windows(2)
	assert_str(String(jt.get("state", ""))).is_equal(JOINT_STATE_STRAINING)
	assert_int(int(jt.get("window_left", -1))).is_equal(11)
	assert_int(int(jt.get("window_total", -1))).is_equal(11)
	# 其余关节不受迁连：j_P（C=INF）与 j_F*（L=20 < C(T)=35）都不超载。
	assert_str(String(c.chain.joints["j_P"].get("state", ""))).is_equal(JOINT_STATE_STABLE)
	var jf1: Dictionary = c.chain.nodes["F1"]["parent_joint"]
	assert_str(String(jf1.get("state", ""))).is_equal(JOINT_STATE_STABLE)
	assert_int(int(jf1.get("window_left", -1))).is_equal(0)


func test_pre_joint_first_evaluation_on_overload_enters_straining_not_zero_window() -> void:
	# Story 005 的 commit 新关节留在 PRE（window 0）。第一个 tick 读回超载时必须直接进 STRAINING
	# 并给完整初值——不能留在 PRE、也不能出现 PRE/PRE+overloaded 被误当 STABLE 而吞掉窗口。
	var c := _controller()
	_build_chain(c)
	for i in range(1, 4):
		_attach_fat(c, i)
	var jt := _j_t(c)
	assert_str(String(jt.get("state", ""))).is_equal(JOINT_STATE_PRE)
	assert_int(int(jt.get("window_left", -1))).is_equal(0)

	c.tick_windows(1)
	assert_str(String(jt.get("state", ""))).is_equal(JOINT_STATE_STRAINING)
	assert_int(int(jt.get("window_left", -1))).is_equal(11)
	assert_int(int(jt.get("window_total", -1))).is_equal(11)
	# 同一 tick 里不超载的 PRE 关节（三只 fat 自己）→ STABLE 并清窗。
	var jf1: Dictionary = c.chain.nodes["F1"]["parent_joint"]
	assert_str(String(jf1.get("state", ""))).is_equal(JOINT_STATE_STABLE)
	assert_int(int(jf1.get("window_left", -1))).is_equal(0)


func test_two_children_window_is_17_ticks_before_third_child_pushes_to_11() -> void:
	# 首次进入的窗口只看“首次超载时”的读数：n=2 → window_s 2.9 → 17 ticks。
	var c := _controller()
	_build_chain(c)
	_attach_fat(c, 1)
	_attach_fat(c, 2)
	var ev := _eval_j_t(c)
	assert_int(int(ev.get("l_tenths", 0))).is_equal(52)
	assert_int(int(ev.get("c_tenths", 0))).is_equal(40)
	assert_float(float(ev.get("window_s", 0.0))).is_equal_approx(2.9, EPSILON)
	c.tick_windows(1)
	var jt := _j_t(c)
	assert_str(String(jt.get("state", ""))).is_equal(JOINT_STATE_STRAINING)
	assert_int(int(jt.get("window_left", -1))).is_equal(17)
	assert_int(int(jt.get("window_total", -1))).is_equal(17)


# ---------------------------------------------------------------------------
# AC4：每逻辑 tick 减 1；同 tick 重复调用不重复递减；4 tick 后仍有余量
# ---------------------------------------------------------------------------

func test_straining_decrements_one_per_tick_and_survives_four_ticks() -> void:
	var c := _controller()
	_build_chain(c)
	for i in range(1, 4):
		_attach_fat(c, i)
	var jt := _j_t(c)
	var version_before := c.chain_version
	c.tick_windows(1)
	assert_str(String(jt.get("state", ""))).is_equal(JOINT_STATE_STRAINING)
	assert_int(int(jt.get("window_left", -1))).is_equal(11)

	# 连续 4 个逻辑 tick（等价于一帧 delta=300ms 被 #1 切成 4 个 tick 后传入的 4 个序号）：
	c.tick_windows(2)
	assert_int(int(jt.get("window_left", -1))).is_equal(10)
	c.tick_windows(3)
	assert_int(int(jt.get("window_left", -1))).is_equal(9)
	c.tick_windows(4)
	assert_int(int(jt.get("window_left", -1))).is_equal(8)
	c.tick_windows(5)
	assert_int(int(jt.get("window_left", -1))).is_equal(7)
	# 每次只减 1（不是减 4）；4 tick 后 window_left=7 > 0，窗口没有被瞬间清零。
	assert_bool(int(jt.get("window_left", 0)) > 0).is_true()
	assert_str(String(jt.get("state", ""))).is_equal(JOINT_STATE_STRAINING)
	# tick 不是结构变更：不改 chain_version，也不改关节/节点的所有权与计数。
	assert_int(c.chain_version).is_equal(version_before)
	assert_bool(is_same(c.chain.nodes["T"]["parent_joint"], jt)).is_true()

	# 同一 tick 重复调用不重复递减；更小的过期 tick 也不回退/重复递减。
	var before_dup := _snapshot(c)
	c.tick_windows(5)
	assert_bool(_snapshot(c) == before_dup).override_failure_message("同一 tick 重复调用必须零写入").is_true()
	c.tick_windows(4)
	assert_bool(_snapshot(c) == before_dup).override_failure_message("过期 tick 必须零写入").is_true()
	assert_int(int(jt.get("window_left", -1))).is_equal(7)
	assert_str(String(jt.get("state", ""))).is_equal(JOINT_STATE_STRAINING)


func test_straining_recovers_to_stable_and_clears_window_when_no_longer_overloaded() -> void:
	var c := _controller()
	_build_chain(c)
	for i in range(1, 4):
		_attach_fat(c, i)
	var jt := _j_t(c)
	c.tick_windows(1)
	assert_str(String(jt.get("state", ""))).is_equal(JOINT_STATE_STRAINING)
	assert_int(int(jt.get("window_left", -1))).is_equal(11)
	c.tick_windows(2)
	assert_int(int(jt.get("window_left", -1))).is_equal(10)

	# 把 F3、F2 换挂到枝根（replacing_joint = joint_of(piece)，走 #5 的 commit）：
	# T 只剩 F1 → L = 1.2 + 2.0 = 3.2 ≤ C(P)=4.0，不再超载。
	for i in [3, 2]:
		var fid := "F%d" % i
		var old_joint: Dictionary = c.chain.nodes[fid]["parent_joint"]
		var port_type: String = "TAIL_B" if i == 3 else "TAIL_A"
		var port := _port("br:root", port_type, Vector2(3.0 + float(i), 0.0))
		var rr := c.commit("br:root", fid, port, old_joint)
		assert_bool(rr.ok).override_failure_message("夹具：%s 应可换挂到枝根" % fid).is_true()
	assert_int(c.child_count("T")).is_equal(1)
	# 结构变更 commit 本身不改 j_T 的 STRAINING/window（迁移只在 tick）。
	assert_str(String(jt.get("state", ""))).is_equal(JOINT_STATE_STRAINING)
	assert_int(int(jt.get("window_left", -1))).is_equal(10)

	var ev := _eval_j_t(c)
	assert_int(int(ev.get("l_tenths", 0))).is_equal(32)
	assert_int(int(ev.get("c_tenths", 0))).is_equal(40)
	assert_bool(bool(ev.get("overloaded", true))).is_false()

	# STRAINING + 未超载 → STABLE、window_left=0、window_total 清 0。
	c.tick_windows(3)
	assert_str(String(jt.get("state", ""))).is_equal(JOINT_STATE_STABLE)
	assert_int(int(jt.get("window_left", -1))).is_equal(0)
	assert_int(int(jt.get("window_total", -1))).is_equal(0)
	# 恢复后继续 tick 也不再递减，保持 STABLE/0。
	c.tick_windows(4)
	assert_str(String(jt.get("state", ""))).is_equal(JOINT_STATE_STABLE)
	assert_int(int(jt.get("window_left", -1))).is_equal(0)


# ---------------------------------------------------------------------------
# AC3：STRAINING 递减到 0 且仍超载 → BROKEN；任何路径不得出现 STRAINING+0
# ---------------------------------------------------------------------------

func test_straining_reaching_zero_while_overloaded_becomes_broken_and_never_straining_zero() -> void:
	var c := _controller()
	_build_chain(c)
	for i in range(1, 4):
		_attach_fat(c, i)
	var jt := _j_t(c)
	var version_before := c.chain_version
	c.tick_windows(1)
	assert_str(String(jt.get("state", ""))).is_equal(JOINT_STATE_STRAINING)
	assert_int(int(jt.get("window_left", -1))).is_equal(11)

	# t=2..11：window_left 10..1，仍是 STRAINING；每一步都断言 STRAINING 时 window_left > 0。
	for t in range(2, 12):
		c.tick_windows(t)
		assert_str(String(jt.get("state", ""))).is_equal(JOINT_STATE_STRAINING)
		assert_int(int(jt.get("window_left", -1))).is_equal(12 - t)
		assert_bool(
			String(jt.get("state", "")) != JOINT_STATE_STRAINING or int(jt.get("window_left", 0)) > 0
		).is_true()

	# t=12：递减到 0 且仍超载 → 同一 tick 直接 BROKEN、window_left=0；不存在 STRAINING+0 的可观察状态。
	c.tick_windows(12)
	assert_str(String(jt.get("state", ""))).is_equal(JOINT_STATE_BROKEN)
	assert_int(int(jt.get("window_left", -1))).is_equal(0)
	# Story 006 不做断链事件/入口 B：break_pending 保持 false；tick 不改 chain_version。
	assert_bool(c.break_pending).is_false()
	assert_int(c.chain_version).is_equal(version_before)
	assert_bool(c.chain.nodes["T"].get("parent_joint", null) != null).is_true()

	# BROKEN 关节被后续 tick 跳过：不再递减、不再改 state；其子猴/自身关节的窗口也不受牵连。
	var after_broken := _snapshot(c)
	c.tick_windows(13)
	assert_bool(_snapshot(c) == after_broken).override_failure_message("BROKEN 后 tick 必须零写入").is_true()


# ---------------------------------------------------------------------------
# AC4 / R11a：frozen 四个旗标任一为真 → 不递减、不迁移、零写入
# ---------------------------------------------------------------------------

func test_frozen_blocks_decrement_migration_and_writes() -> void:
	# ① STRAINING 中途冻结 → tick 不改任何字段；解冻后下一个新 tick 才继续减 1（不补扣冻结期间）。
	for flag in ["terminal_won", "break_pending", "timeout_closed", "input_locked"]:
		var c := _controller()
		_build_chain(c)
		for i in range(1, 4):
			_attach_fat(c, i)
		c.tick_windows(1)
		var jt := _j_t(c)
		assert_str(String(jt.get("state", ""))).is_equal(JOINT_STATE_STRAINING)
		assert_int(int(jt.get("window_left", -1))).is_equal(11)
		c.set(flag, true)
		assert_bool(c.is_frozen()).is_true()
		var before := _snapshot(c)
		c.tick_windows(2)
		assert_bool(_snapshot(c) == before).override_failure_message(
			"frozen=%s 时 tick_windows 必须零写入" % flag
		).is_true()
		# 解冻：t=2 之前从未被处理（frozen 分支提前返回，不更新 _last_window_tick）→ 现在减到 10。
		c.set(flag, false)
		c.tick_windows(2)
		assert_str(String(jt.get("state", ""))).is_equal(JOINT_STATE_STRAINING)
		assert_int(int(jt.get("window_left", -1))).is_equal(10)

	# ② 还没跑过任何 tick（超载的 j_T 仍 PRE/0）时冻结 → 不迁移，保持 PRE/0、零写入。
	var c2 := _controller()
	_build_chain(c2)
	for i in range(1, 4):
		_attach_fat(c2, i)
	var jt2 := _j_t(c2)
	assert_str(String(jt2.get("state", ""))).is_equal(JOINT_STATE_PRE)
	c2.input_locked = true
	var before2 := _snapshot(c2)
	c2.tick_windows(1)
	assert_bool(_snapshot(c2) == before2).override_failure_message("冻结时不得把 PRE 迁到 STRAINING").is_true()
	assert_str(String(jt2.get("state", ""))).is_equal(JOINT_STATE_PRE)
	assert_int(int(jt2.get("window_left", -1))).is_equal(0)


# ---------------------------------------------------------------------------
# R10 / TR-014：tick 只读 #3 现版本求值（同版本命中缓存），不改版本、不写 #3 缓存
# ---------------------------------------------------------------------------

func test_tick_reads_current_version_evaluation_from_cache_without_bumping_version() -> void:
	var c := _controller()
	_build_chain(c)
	for i in range(1, 4):
		_attach_fat(c, i)
	var spy := CountingEvaluator.new()
	c.load_evaluator = spy
	var version_before := c.chain_version
	var wind_before := c.wind_active
	var jt := _j_t(c)

	c.tick_windows(1)
	assert_int(spy.calls.size()).is_equal(1)
	assert_int(int(spy.calls[0]["version"])).is_equal(version_before)
	assert_bool(bool(spy.calls[0]["wind_active"]) == wind_before).is_true()
	# 窗口/状态迁移不是结构变更：#5 不写 chain_version（TR-014）。
	assert_int(c.chain_version).is_equal(version_before)
	assert_str(String(jt.get("state", ""))).is_equal(JOINT_STATE_STRAINING)
	assert_int(int(jt.get("window_left", -1))).is_equal(11)

	# 下一个 tick：同版本/同风 → #3 命中自己的缓存，返回同一份结果对象（不重算 L_eff/C_eff）。
	c.tick_windows(2)
	assert_int(spy.calls.size()).is_equal(2)
	assert_int(int(spy.calls[1]["version"])).is_equal(version_before)
	assert_bool(is_same(spy.returned[0], spy.returned[1])).override_failure_message(
		"同版本/同风的第二次 tick 必须命中 #3 已有缓存（同一结果对象）"
	).is_true()
	assert_int(int(jt.get("window_left", -1))).is_equal(10)
	# #5 没有自己的第二份求值缓存：结果只来自 #3（load_evaluator 的私有缓存）；tick 不改版本。
	assert_int(c.chain_version).is_equal(version_before)


# ---------------------------------------------------------------------------
# AC2：R10 写权扫描 —— 除 #5 外无第二处写 window_left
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


func test_window_left_assignments_only_live_in_mounting_controller() -> void:
	# 匹配 `x.window_left =` / `x["window_left"] =` 以及复合赋值（+= -= *= /=）；排除比较（== / !=）。
	var regex := RegEx.new()
	var err := regex.compile(
		r"(?:\.\s*window_left|\[\s*\"window_left\"\s*\])\s*(?:\+=|-=|\*=|/=|=(?!=))"
	)
	assert_int(err).is_equal(OK)

	var files := _gd_files_under("res://scripts")
	assert_bool(files.has(CONTROLLER_PATH)).is_true()
	# 新写的 tick 实现必须在扫描范围内（防止测试跑了却被别的路径绕过）。
	var controller_text := FileAccess.get_file_as_string(CONTROLLER_PATH)
	assert_bool(controller_text.contains("func tick_windows(t: int) -> void")).is_true()
	assert_bool(controller_text.contains("func _write_window_left(")).is_true()

	var controller_matches := 0
	var violations: Array[String] = []
	for path in files:
		var text := FileAccess.get_file_as_string(path)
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
	# 正向断言：唯一允许写入的文件必须真的匹配到 window_left 赋值，否则正则写坏了也会静默通过。
	assert_bool(controller_matches > 0).override_failure_message(
		"写权扫描正向断言失败：%s 未匹配到任何 window_left 赋值，检查扫描正则" % CONTROLLER_PATH
	).is_true()
	assert_array(violations).override_failure_message(
		"除 #5 外存在 window_left 写入：\n" + "\n".join(violations)
	).is_empty()
