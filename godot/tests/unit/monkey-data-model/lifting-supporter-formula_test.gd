extends GdUnitTestSuite
## Story 006 — F6 托举分担（Foundation / Logic，TR-monkey-data-008/014）。
## GDD: design/gdd/monkey-data-model.md F6（225–246）、Edge Cases（300–316）。
## 纯字典夹具直接驱动 `LoadEvaluator.evaluate_all`；无随机、时钟或外部 IO。
##
## 夹具几何（数据格，全部 x 偏移为 0，故 Δx=0）：
##   T 关节 jT：parent_owner=mn:r，child=t(longtail 0.8)，下方 n1(1.0) → n2(1.0) → l2(0.8)
##              → L_base(T)=3.6；C_eff 归承重方 r(normal, 生病)=round1(3.0×0.67)=2.0。
##   T.supporter=s：s(fat 2.0) 是 S 关节 jS 的下家；jS 下方还有 ls(longtail 0.8)
##              → L_base(S)=2.8；C_eff 归承重方 r2(fat)=4.0。
##   第三只猴 u(normal 1.0) 有自己的上方关节 jU（parent_owner=mn:r3）；jS.supporter=u
##              时构成链式救援。

const EPSILON := 0.000001


func _node(kind_id: String, x: float, sick: bool = false) -> Dictionary:
	return {
		"kind_id": kind_id,
		"position": Vector2(x, 0.0),
		"sick": sick,
		"state": "MOUNTED",
	}


func _joint(parent_owner: String, child_id: String, anchor_x: float, supporter: String = "", state: String = "STABLE") -> Dictionary:
	return {
		"state": state,
		"parent_owner": parent_owner,
		"child_node": child_id,
		"parent_anchor": Vector2(anchor_x, 0.0),
		"supporter": supporter,
	}


func _chain(nodes: Dictionary, joints: Dictionary) -> Dictionary:
	return {"nodes": nodes, "joints": joints}


func _eval(chain: Dictionary, wind_active: bool = false, chain_version: int = 1) -> Dictionary:
	return LoadEvaluator.new().evaluate_all(chain, chain_version, wind_active)


## F6 AC 夹具：jT 的 supporter 恒为 s；s_supporter 为空或 "u"（第三只猴托举 S）。
func _ac_chain(s_supporter: String = "") -> Dictionary:
	var nodes := {
		"r": _node("normal", 0.0, true),
		"r2": _node("fat", 0.0),
		"r3": _node("normal", 0.0),
		"t": _node("longtail", 0.0),
		"n1": _node("normal", 0.0),
		"n2": _node("normal", 0.0),
		"l2": _node("longtail", 0.0),
		"s": _node("fat", 0.0),
		"ls": _node("longtail", 0.0),
		"u": _node("normal", 0.0),
	}
	var joints := {
		"jT": _joint("mn:r", "t", 0.0, "s"),
		"j_t_n1": _joint("mn:t", "n1", 0.0),
		"j_n1_n2": _joint("mn:n1", "n2", 0.0),
		"j_n2_l2": _joint("mn:n2", "l2", 0.0),
		"jS": _joint("mn:r2", "s", 0.0, s_supporter),
		"j_s_ls": _joint("mn:s", "ls", 0.0),
		"jU": _joint("mn:r3", "u", 0.0),
	}
	return _chain(nodes, joints)


# ---------------------------------------------------------------------------
# AC1 — T：L_base=3.6、C_eff=2.0（承重方 r=normal 生病）、有 supporter → L_eff=1.8 且 ≤2.0（不超载）
# ---------------------------------------------------------------------------

func test_f6_target_t_is_halved_to_1_8_and_stays_within_capacity() -> void:
	# Arrange
	var chain := _ac_chain()
	# Act
	var evals := _eval(chain)
	# Assert — L_in(T)=L_base(T)=3.6（未取整）；有 supporter → round1(3.6×0.5)=1.8 ≤ 2.0。
	assert_bool(evals.has("jT")).is_true()
	var t: Dictionary = evals["jT"]
	assert_float(float(t["w_sub"])).is_equal_approx(3.6, EPSILON)
	assert_float(float(t["l_in"])).is_equal_approx(3.6, EPSILON)
	assert_float(float(t["l_eff"])).is_equal_approx(1.8, EPSILON)
	assert_float(float(t["c_eff"])).is_equal_approx(2.0, EPSILON)
	assert_int(int(t["l_tenths"])).is_equal(18)
	assert_int(int(t["c_tenths"])).is_equal(20)
	assert_bool(bool(t["overloaded"])).is_false()
	assert_bool(bool(t["supported"])).is_true()
	assert_float(float(t["window_s"])).is_equal_approx(0.0, EPSILON)


# ---------------------------------------------------------------------------
# AC2 — S：L_base=2.8 + A=1.8 → L_in=4.6；C_eff=4.0（承重方 r2=fat）→ 超载进窗口
# ---------------------------------------------------------------------------

func test_f6_supporter_carrier_s_gets_a_1_8_so_l_in_is_4_6_and_overloads() -> void:
	# Arrange
	var chain := _ac_chain()
	# Act
	var evals := _eval(chain)
	# Assert — S 的 child 是 T 的 supporter s，A(S)=L_eff(T)=1.8，只加标量。
	assert_bool(evals.has("jS")).is_true()
	var s: Dictionary = evals["jS"]
	assert_float(float(s["w_sub"])).is_equal_approx(2.8, EPSILON)
	assert_float(float(s["l_in"])).is_equal_approx(4.6, EPSILON)
	# S 自己无 supporter → L_eff=round1(L_in)=4.6，不进折半。
	assert_float(float(s["l_eff"])).is_equal_approx(4.6, EPSILON)
	assert_bool(bool(s["supported"])).is_false()
	assert_float(float(s["c_eff"])).is_equal_approx(4.0, EPSILON)
	assert_int(int(s["l_tenths"])).is_equal(46)
	assert_int(int(s["c_tenths"])).is_equal(40)
	assert_bool(bool(s["overloaded"])).is_true()
	# F5 窗口：46/40=1.15 → 3.5 − 2.0×0.15 = 3.2 s。
	assert_float(float(s["window_s"])).is_equal_approx(3.2, EPSILON)
	# 未被托举的第三只猴关节不受影响。
	var u: Dictionary = evals["jU"]
	assert_float(float(u["l_in"])).is_equal_approx(1.0, EPSILON)
	assert_float(float(u["l_eff"])).is_equal_approx(1.0, EPSILON)
	assert_bool(bool(u["supported"])).is_false()


# ---------------------------------------------------------------------------
# AC3 — 第三只猴托举 S → L_eff(S)=2.3 且 T 仍为 1.8
# ---------------------------------------------------------------------------

func test_f6_third_monkey_supports_s_halves_s_to_2_3_and_t_stays_1_8() -> void:
	# Arrange — jS.supporter="u"（u 有自己真实的上方关节 jU）。
	var chain := _ac_chain("u")
	var before := chain.duplicate(true)
	# Act
	var evals := _eval(chain)
	# Assert — 含 A 的 L_in(S)=4.6 整体折半一次：round1(4.6×0.5)=2.3。
	var s: Dictionary = evals["jS"]
	assert_float(float(s["l_in"])).is_equal_approx(4.6, EPSILON)
	assert_float(float(s["l_eff"])).is_equal_approx(2.3, EPSILON)
	assert_int(int(s["l_tenths"])).is_equal(23)
	assert_bool(bool(s["supported"])).is_true()
	assert_bool(bool(s["overloaded"])).is_false()
	assert_float(float(s["window_s"])).is_equal_approx(0.0, EPSILON)
	# 被托关节 T 的 L_eff 不被再次折半，仍为 1.8。
	var t: Dictionary = evals["jT"]
	assert_float(float(t["l_in"])).is_equal_approx(3.6, EPSILON)
	assert_float(float(t["l_eff"])).is_equal_approx(1.8, EPSILON)
	assert_bool(bool(t["supported"])).is_true()
	# 第三只猴 u 的上方关节 jU 承接 A(U)=L_eff(S)=2.3：L_in=1.0+2.3=3.3 > C_eff 3.0 → 超载。
	var u: Dictionary = evals["jU"]
	assert_float(float(u["l_in"])).is_equal_approx(3.3, EPSILON)
	assert_float(float(u["l_eff"])).is_equal_approx(3.3, EPSILON)
	assert_bool(bool(u["supported"])).is_false()
	assert_bool(bool(u["overloaded"])).is_true()
	# F5 窗口：33/30=1.1 → 3.5 − 2.0×0.1 = 3.3 s。
	assert_float(float(u["window_s"])).is_equal_approx(3.3, EPSILON)
	# ADR-0002 — #3 只读 chain：不写 A/L_in/L_eff/supporter/state/chain_version。
	assert_dict(chain).is_equal(before)


# ---------------------------------------------------------------------------
# AC4 — 同一关节请求第二个 supporter → 拒绝（#3 侧纯规则；真正拒绝归 #5）
# ---------------------------------------------------------------------------

func test_f6_second_supporter_request_for_same_joint_is_rejected() -> void:
	# Arrange — 空槽位（"supporter": "" 或缺省键）可挂；已有 supporter 的关节不可再挂。
	var free_joint := _joint("mn:r", "t", 0.0, "")
	var occupied_joint := _joint("mn:r", "t", 0.0, "s")
	# Act / Assert
	assert_bool(LoadEvaluator.can_attach_supporter(free_joint)).is_true()
	assert_bool(LoadEvaluator.can_attach_supporter({"child_node": "t"})).is_true()
	assert_bool(LoadEvaluator.can_attach_supporter(occupied_joint)).is_false()
	assert_bool(LoadEvaluator.can_attach_supporter({"supporter": null})).is_true()
	# 真实夹具：jT 已有 supporter s → 第二个请求被拒；空槽位的 jS 可挂。
	var chain := _ac_chain()
	assert_bool(LoadEvaluator.can_attach_supporter(chain["joints"]["jT"])).is_false()
	assert_bool(LoadEvaluator.can_attach_supporter(chain["joints"]["jS"])).is_true()
	# 被拒后不叠乘：T 只折半一次，仍为 1.8。
	var evals := _eval(chain)
	assert_float(float(evals["jT"]["l_eff"])).is_equal_approx(1.8, EPSILON)


# ---------------------------------------------------------------------------
# 无 supporter → L_eff=round1(L_in)；常量 0.5
# ---------------------------------------------------------------------------

func test_f6_without_supporter_l_eff_is_round1_of_l_in() -> void:
	# Arrange — 去掉 jT 的 supporter：T 的 L_base=3.6 → L_eff=3.6（> C_eff 2.0）。
	var chain := _ac_chain()
	chain["joints"]["jT"]["supporter"] = ""
	# Act
	var evals := _eval(chain)
	# Assert
	var t: Dictionary = evals["jT"]
	assert_float(float(t["l_in"])).is_equal_approx(3.6, EPSILON)
	assert_float(float(t["l_eff"])).is_equal_approx(3.6, EPSILON)
	assert_bool(bool(t["supported"])).is_false()
	assert_bool(bool(t["overloaded"])).is_true()
	# S 没有 A：L_in=L_base=2.8 → L_eff=2.8，未超载。
	var s: Dictionary = evals["jS"]
	assert_float(float(s["l_in"])).is_equal_approx(2.8, EPSILON)
	assert_float(float(s["l_eff"])).is_equal_approx(2.8, EPSILON)
	assert_bool(bool(s["overloaded"])).is_false()


func test_f6_lift_share_constant_is_0_5() -> void:
	assert_float(MonkeyConstants.LIFT_SHARE).is_equal_approx(0.5, EPSILON)


# ---------------------------------------------------------------------------
# A 只加标量：不重算 Δx / β_eff，质心仍只由原下方子树决定
# ---------------------------------------------------------------------------

func test_f6_a_adds_scalar_without_recomputing_dx_or_beta_eff() -> void:
	# Arrange — S 下方子树有水平偏移：s(fat 2.0) 在 x=0，b(baby 0.4) 在 x=4.0。
	# w_sub=2.4，CoM=1.6/2.4=0.6666667，Δx=0.6666667，β_eff=0.25，
	# L_base(S)=2.4+0.25×0.6666667=2.5666667。jT 仍由 s 托举（L_eff(T)=1.8）。
	var nodes := {
		"r": _node("normal", 0.0),
		"r2": _node("normal", 0.0),
		"r3": _node("normal", 0.0),
		"t": _node("longtail", 0.0),
		"n1": _node("normal", 0.0),
		"n2": _node("normal", 0.0),
		"l2": _node("longtail", 0.0),
		"s": _node("fat", 0.0),
		"b": _node("baby", 4.0),
		"u": _node("normal", 0.0),
	}
	var joints := {
		"jT": _joint("mn:r", "t", 0.0, "s"),
		"j_t_n1": _joint("mn:t", "n1", 0.0),
		"j_n1_n2": _joint("mn:n1", "n2", 0.0),
		"j_n2_l2": _joint("mn:n2", "l2", 0.0),
		"jS": _joint("mn:r2", "s", 0.0, ""),
		"j_s_b": _joint("mn:s", "b", 0.0),
		"jU": _joint("mn:r3", "u", 0.0),
	}
	# Act — 先无 supporter 求 S 的基准值。
	var plain: Dictionary = _eval(_chain(nodes, joints))["jS"]
	# 再让第三只猴 u 托举 S。
	joints["jS"]["supporter"] = "u"
	var lifted: Dictionary = _eval(_chain(nodes, joints))["jS"]
	# Assert — 几何与剪切项完全不变，只把 A=1.8 加到 L_in 上。
	assert_float(float(plain["w_sub"])).is_equal_approx(2.4, EPSILON)
	assert_float(float(plain["dx"])).is_equal_approx(0.6666667, EPSILON)
	assert_float(float(plain["beta_eff"])).is_equal_approx(0.25, EPSILON)
	assert_float(float(lifted["w_sub"])).is_equal_approx(2.4, EPSILON)
	assert_float(float(lifted["dx"])).is_equal_approx(float(plain["dx"]), EPSILON)
	assert_float(float(lifted["beta_eff"])).is_equal_approx(0.25, EPSILON)
	# L_base(S)=2.5666667 + A=1.8 → L_in=4.3666667；S 自己无 supporter → L_eff=4.4。
	assert_float(float(plain["l_in"])).is_equal_approx(4.3666667, EPSILON)
	assert_float(float(plain["l_eff"])).is_equal_approx(4.4, EPSILON)
	# 第三只猴托举 S → 含 A 的 L_in 整体折半 round1(4.3666667×0.5)=2.2。
	assert_float(float(lifted["l_in"])).is_equal_approx(4.3666667, EPSILON)
	assert_float(float(lifted["l_eff"])).is_equal_approx(2.2, EPSILON)


# ---------------------------------------------------------------------------
# 托举者必须真实已挂（有自己的上方关节 S）；幽灵 supporter 不生效
# ---------------------------------------------------------------------------

func test_f6_supporter_must_be_really_mounted() -> void:
	# Arrange — jT.supporter 指向不存在的节点 "ghost"。
	var ghost := _ac_chain()
	ghost["joints"]["jT"]["supporter"] = "ghost"
	# Act
	var ghost_evals := _eval(ghost)
	# Assert — 不折半、不产生 A。
	assert_bool(bool(ghost_evals["jT"]["supported"])).is_false()
	assert_float(float(ghost_evals["jT"]["l_eff"])).is_equal_approx(3.6, EPSILON)
	assert_float(float(ghost_evals["jS"]["l_in"])).is_equal_approx(2.8, EPSILON)

	# Arrange — supporter 节点 s 存在，但它自己的上方关节 jS 不存在（未真实挂载）。
	var unmounted := _ac_chain()
	unmounted["joints"].erase("jS")
	# Act
	var unmounted_evals := _eval(unmounted)
	# Assert — 同样不生效：T 回到未托举的 3.6。
	assert_bool(bool(unmounted_evals["jT"]["supported"])).is_false()
	assert_float(float(unmounted_evals["jT"]["l_eff"])).is_equal_approx(3.6, EPSILON)


# ---------------------------------------------------------------------------
# 缓存键不变：(chain_version, wind_active)；#5 改 supporter 后递增版本才重算
# ---------------------------------------------------------------------------

func test_f6_supporter_change_requires_new_chain_version_to_recompute() -> void:
	# Arrange
	var chain := _ac_chain()
	var solver := LoadEvaluator.new()
	# Act / Assert — 版本 5：jT 有 supporter → 1.8。
	var first := solver.evaluate_all(chain, 5, false)
	assert_float(float(first["jT"]["l_eff"])).is_equal_approx(1.8, EPSILON)
	# 同一版本命中缓存（调用方改了 supporter 也不重算）。
	chain["joints"]["jT"]["supporter"] = ""
	var cached := solver.evaluate_all(chain, 5, false)
	assert_float(float(cached["jT"]["l_eff"])).is_equal_approx(1.8, EPSILON)
	# #5 写 supporter 后递增 chain_version → 重算：T 回到 3.6，S 的 A 归 0。
	var next := solver.evaluate_all(chain, 6, false)
	assert_float(float(next["jT"]["l_eff"])).is_equal_approx(3.6, EPSILON)
	assert_float(float(next["jS"]["l_in"])).is_equal_approx(2.8, EPSILON)
