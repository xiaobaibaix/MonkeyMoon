extends GdUnitTestSuite
## Story 005 — F5 临界窗口（Foundation / Logic，TR-monkey-data-013）。
## GDD: design/gdd/monkey-data-model.md F5（212–223）与 Edge Cases（300–316）。
## 纯算术 + 纯字典夹具；无随机、时钟或外部 IO。

const EPSILON := 0.000001


func _node(kind_id: String, x: float, sick: bool = false) -> Dictionary:
	return {
		"kind_id": kind_id,
		"position": Vector2(x, 0.0),
		"sick": sick,
		"state": "MOUNTED",
	}


func _joint(parent_owner: String, child_id: String, anchor_x: float, state: String = "STABLE") -> Dictionary:
	return {
		"state": state,
		"parent_owner": parent_owner,
		"child_node": child_id,
		"parent_anchor": Vector2(anchor_x, 0.0),
	}


func _chain(nodes: Dictionary, joints: Dictionary) -> Dictionary:
	return {"nodes": nodes, "joints": joints}


func _eval(chain: Dictionary, wind_active: bool = false, chain_version: int = 1) -> Dictionary:
	return LoadEvaluator.new().evaluate_all(chain, chain_version, wind_active)


# ---------------------------------------------------------------------------
# AC — L_eff=3.6、C_eff=3.0 → T=3.1 s；比值 ≥2.15 → T 夹到 1.2 s
# ---------------------------------------------------------------------------

func test_ac_f5_ratio_1_2_gives_3_1_seconds() -> void:
	# L_eff = 3.6 → 36 tenths，C_eff = 3.0 → 30 tenths，比值 1.2。
	# T = round1(3.5 − 2.0 × 0.2) = 3.1 s（不扣表现层提前 0.3–0.5 s 的演出）。
	assert_float(MonkeyConstants.window_of(36, 30)).is_equal_approx(3.1, EPSILON)
	# 既有入口签名/行为不变（attempt_runtime / slice 依赖）。
	assert_float(Units.window_of(36, 30)).is_equal_approx(3.1, EPSILON)


func test_ac_f5_ratio_at_or_above_2_15_clamps_to_1_2_seconds() -> void:
	# 43 / 20 = 2.15（正好到达夹取下界）→ 1.2 s。
	assert_float(MonkeyConstants.window_of(43, 20)).is_equal_approx(1.2, EPSILON)
	# 65 / 30 ≈ 2.167 > 2.15 → 仍夹到 1.2 s。
	assert_float(MonkeyConstants.window_of(65, 30)).is_equal_approx(1.2, EPSILON)
	# GDD 输出范围上限 43.6 / 0.7 ≈ 62.3 → 仍夹到 1.2 s，不出现负值。
	assert_float(MonkeyConstants.window_of(436, 7)).is_equal_approx(1.2, EPSILON)
	# 既有 Units 入口同样夹取。
	assert_float(Units.window_of(65, 30)).is_equal_approx(1.2, EPSILON)


func test_f5_formula_boundaries_ratio_1_0_and_1_2() -> void:
	# 比值 1.0 → 公式上界 3.5 s（Units.window_of 保持原公式语义）。
	assert_float(Units.window_of(30, 30)).is_equal_approx(3.5, EPSILON)
	# 比值 1.2 → 3.1 s。
	assert_float(Units.window_of(36, 30)).is_equal_approx(3.1, EPSILON)
	assert_float(MonkeyConstants.window_of(36, 30)).is_equal_approx(3.1, EPSILON)
	# 刚过 1.0 的轻微超载：31/30 ≈ 1.0333 → 3.5 − 0.0667 = 3.4333 → round1 = 3.4。
	assert_float(MonkeyConstants.window_of(31, 30)).is_equal_approx(3.4, EPSILON)


func test_f5_window_constants_match_gdd() -> void:
	assert_float(MonkeyConstants.WINDOW_BASE).is_equal_approx(3.5, EPSILON)
	assert_float(MonkeyConstants.WINDOW_MIN).is_equal_approx(1.2, EPSILON)
	assert_float(MonkeyConstants.WINDOW_SLOPE).is_equal_approx(2.0, EPSILON)
	# core 常量转发自 foundation，同一来源。
	assert_float(Units.WINDOW_BASE).is_equal_approx(MonkeyConstants.WINDOW_BASE, EPSILON)
	assert_float(Units.WINDOW_MIN).is_equal_approx(MonkeyConstants.WINDOW_MIN, EPSILON)
	assert_float(Units.WINDOW_SLOPE).is_equal_approx(MonkeyConstants.WINDOW_SLOPE, EPSILON)


# ---------------------------------------------------------------------------
# 「仅超载时求值」— 相等/未超载不进窗口
# ---------------------------------------------------------------------------

func test_f5_equal_and_below_load_does_not_enter_window() -> void:
	# L_eff == C_eff：F4 严格大于才超载 → 不进窗口，helper 返回 0.0。
	assert_float(MonkeyConstants.window_of(30, 30)).is_equal_approx(0.0, EPSILON)
	# 未超载（比值 < 1.0）同样不进窗口。
	assert_float(MonkeyConstants.window_of(20, 30)).is_equal_approx(0.0, EPSILON)
	# 既有 Units.window_of 的公式边界不变（比值 1.0 → 3.5 s），
	# 但「仅超载求值」的调用约束由 MonkeyConstants.window_of / evaluate_all 承担。
	assert_float(Units.window_of(30, 30)).is_equal_approx(3.5, EPSILON)


# ---------------------------------------------------------------------------
# #3 evaluate_all 集成：window_s 字段（仅超载时 >0）
# ---------------------------------------------------------------------------

func test_evaluate_all_attaches_window_s_3_1_for_overload_3_6_over_3_0() -> void:
	# p → a → b → c 三只普通猴全部在 x=2.4，j1 锚点在 x=0：
	# w_sub = 3.0，Δx = 2.4，L_in = 3.0 + 0.25 × 2.4 = 3.6 → round1 = 3.6 > C_eff 3.0。
	var chain := _chain(
		{
			"p": _node("normal", 0.0),
			"a": _node("normal", 2.4),
			"b": _node("normal", 2.4),
			"c": _node("normal", 2.4),
		},
		{
			"j1": _joint("mn:p", "a", 0.0),
			"j2": _joint("mn:a", "b", 2.4),
			"j3": _joint("mn:b", "c", 2.4),
		},
	)
	var evals := _eval(chain)
	var j1: Dictionary = evals["j1"]
	assert_float(float(j1["l_eff"])).is_equal_approx(3.6, EPSILON)
	assert_float(float(j1["c_eff"])).is_equal_approx(3.0, EPSILON)
	assert_int(int(j1["l_tenths"])).is_equal(36)
	assert_int(int(j1["c_tenths"])).is_equal(30)
	assert_bool(bool(j1["overloaded"])).is_true()
	assert_float(float(j1["window_s"])).is_equal_approx(3.1, EPSILON)
	# 下层关节 Δx = 0，未超载 → window_s == 0.0（不进窗口）。
	for jid in ["j2", "j3"]:
		var ev: Dictionary = evals[jid]
		assert_bool(bool(ev["overloaded"])).is_false()
		assert_float(float(ev["window_s"])).is_equal_approx(0.0, EPSILON)


func test_evaluate_all_clamps_window_s_to_1_2_when_ratio_exceeds_2_15() -> void:
	# p 下方 7 只普通猴链式悬挂在 x=0：j1 的 w_sub = 7.0，C_eff = 3.0 → 比值 2.333 ≥ 2.15。
	var nodes := {"p": _node("normal", 0.0)}
	var joints := {}
	var ids := ["a", "b", "c", "d", "e", "f", "g"]
	var prev := "mn:p"
	for i in ids.size():
		var id: String = ids[i]
		nodes[id] = _node("normal", 0.0)
		joints["j%d" % (i + 1)] = _joint(prev, id, 0.0)
		prev = "mn:" + id
	var evals := _eval(_chain(nodes, joints))
	# j1：70/30 = 2.333 → 夹到 1.2 s。
	var j1: Dictionary = evals["j1"]
	assert_int(int(j1["l_tenths"])).is_equal(70)
	assert_int(int(j1["c_tenths"])).is_equal(30)
	assert_bool(bool(j1["overloaded"])).is_true()
	assert_float(float(j1["window_s"])).is_equal_approx(1.2, EPSILON)
	# j2：60/30 = 2.0 → 3.5 − 2.0 × 1.0 = 1.5 s（未夹取）。
	var j2: Dictionary = evals["j2"]
	assert_float(float(j2["window_s"])).is_equal_approx(1.5, EPSILON)
	# j3：50/30 = 1.667 → 3.5 − 1.333 = 2.167 → round1 = 2.2 s。
	var j3: Dictionary = evals["j3"]
	assert_float(float(j3["window_s"])).is_equal_approx(2.2, EPSILON)
	# j5：30/30 相等 → 不超载、不进窗口。
	var j5: Dictionary = evals["j5"]
	assert_bool(bool(j5["overloaded"])).is_false()
	assert_float(float(j5["window_s"])).is_equal_approx(0.0, EPSILON)
	# 全量不变量：每个关节 overloaded ⇔ window_s > 0；未超载一律 0.0。
	for jid in evals:
		var ev: Dictionary = evals[jid]
		assert_bool(ev.has("window_s")).is_true()
		if bool(ev["overloaded"]):
			assert_bool(float(ev["window_s"]) > 0.0).is_true()
		else:
			assert_float(float(ev["window_s"])).is_equal_approx(0.0, EPSILON)


func test_evaluate_all_returns_window_s_zero_when_l_eff_equals_c_eff() -> void:
	# 3 只普通猴链式在 x=0：j1 的 L_eff = 3.0 == C_eff 3.0 → 不超载、window_s 为 0.0（字段存在）。
	var chain := _chain(
		{
			"p": _node("normal", 0.0),
			"a": _node("normal", 0.0),
			"b": _node("normal", 0.0),
			"c": _node("normal", 0.0),
		},
		{
			"j1": _joint("mn:p", "a", 0.0),
			"j2": _joint("mn:a", "b", 0.0),
			"j3": _joint("mn:b", "c", 0.0),
		},
	)
	var evals := _eval(chain)
	var j1: Dictionary = evals["j1"]
	assert_int(int(j1["l_tenths"])).is_equal(30)
	assert_int(int(j1["c_tenths"])).is_equal(30)
	assert_bool(bool(j1["overloaded"])).is_false()
	assert_bool(j1.has("window_s")).is_true()
	assert_float(float(j1["window_s"])).is_equal_approx(0.0, EPSILON)
