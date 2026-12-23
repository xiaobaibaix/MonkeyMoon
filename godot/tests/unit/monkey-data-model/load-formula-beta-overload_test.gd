extends GdUnitTestSuite
## Story 004 — F1 有效负载、β_eff 与 F4 超载判定（Foundation / Logic）。
## GDD: design/gdd/monkey-data-model.md (TR-monkey-data-010/011/012).
## 纯字典夹具直接驱动 `LoadEvaluator.evaluate_all`；无随机、时钟或外部 IO。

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
# AC1 — F1a: 关节下方链式 3 只普通猴，水平偏移 0 → L_eff=3.0，相等不超载
# ---------------------------------------------------------------------------

func test_f1a_three_normal_chain_has_l_eff_3_0_and_is_not_overloaded() -> void:
	# Arrange — 承重方 p 与链 a→b→c 全在 x=0；每层只有一个下家。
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

	# Act
	var evals := _eval(chain)

	# Assert — j1 的下方整段 = a+b+c = 3.0，Δx=0，L_eff=3.0，C_eff=3.0 → 30 > 30 为假。
	assert_int(evals.size()).is_equal(3)
	assert_bool(evals.has("j1")).is_true()
	var j1: Dictionary = evals["j1"]
	assert_float(float(j1["w_sub"])).is_equal_approx(3.0, EPSILON)
	assert_float(float(j1["beta_eff"])).is_equal_approx(0.25, EPSILON)
	assert_float(float(j1["dx"])).is_equal_approx(0.0, EPSILON)
	assert_float(float(j1["l_eff"])).is_equal_approx(3.0, EPSILON)
	assert_int(int(j1["l_tenths"])).is_equal(30)
	assert_int(int(j1["c_tenths"])).is_equal(30)
	assert_bool(bool(j1["overloaded"])).is_false()
	# 下层关节按各自子树求和（不是把整条链的 3.0 抄给每一层）。
	var j2: Dictionary = evals["j2"]
	assert_float(float(j2["w_sub"])).is_equal_approx(2.0, EPSILON)
	assert_float(float(j2["l_eff"])).is_equal_approx(2.0, EPSILON)
	assert_bool(bool(j2["overloaded"])).is_false()
	var j3: Dictionary = evals["j3"]
	assert_float(float(j3["w_sub"])).is_equal_approx(1.0, EPSILON)
	assert_float(float(j3["l_eff"])).is_equal_approx(1.0, EPSILON)
	assert_bool(bool(j3["overloaded"])).is_false()


# ---------------------------------------------------------------------------
# AC2 — F1b: 两只幼崽整段质心；±1.0 → Δx=0、L_eff=0.8；1.0/2.0 → Δx=1.5、L_eff=1.2
# ---------------------------------------------------------------------------

func test_f1b_two_babies_at_minus_1_and_plus_1_have_dx_0_and_l_eff_0_8() -> void:
	# Arrange — 普通猴 p 的关节下方是两只幼崽（a 在 x=-1.0，其下家 b 在 x=+1.0）。
	var chain := _chain(
		{
			"p": _node("normal", 0.0),
			"a": _node("baby", -1.0),
			"b": _node("baby", 1.0),
		},
		{
			"j1": _joint("mn:p", "a", 0.0),
			"j2": _joint("mn:a", "b", -1.0),
		},
	)

	# Act
	var evals := _eval(chain)

	# Assert — 整段 CoM = (-1.0×0.4 + 1.0×0.4)/0.8 = 0 → Δx=0，无剪切项。
	assert_bool(evals.has("j1")).is_true()
	var j1: Dictionary = evals["j1"]
	assert_float(float(j1["w_sub"])).is_equal_approx(0.8, EPSILON)
	assert_float(float(j1["beta_eff"])).is_equal_approx(0.25, EPSILON)
	assert_float(float(j1["dx"])).is_equal_approx(0.0, EPSILON)
	assert_float(float(j1["l_eff"])).is_equal_approx(0.8, EPSILON)
	assert_int(int(j1["l_tenths"])).is_equal(8)
	assert_bool(bool(j1["overloaded"])).is_false()


func test_f1b_two_babies_at_1_and_2_have_dx_1_5_and_l_eff_1_2() -> void:
	# Arrange — 同一关节下方整段：a 在 x=1.0，b 在 x=2.0；承重方挂点在 x=0。
	var chain := _chain(
		{
			"p": _node("normal", 0.0),
			"a": _node("baby", 1.0),
			"b": _node("baby", 2.0),
		},
		{
			"j1": _joint("mn:p", "a", 0.0),
			"j2": _joint("mn:a", "b", 1.0),
		},
	)

	# Act
	var evals := _eval(chain)

	# Assert — CoM = (1.0×0.4 + 2.0×0.4)/0.8 = 1.5 → Δx=1.5；
	# L_in = 0.8 + 0.25×1.5 = 1.175 → round1 一次 = 1.2（不是按子关节各加一次剪切）。
	assert_bool(evals.has("j1")).is_true()
	var j1: Dictionary = evals["j1"]
	assert_float(float(j1["w_sub"])).is_equal_approx(0.8, EPSILON)
	assert_float(float(j1["beta_eff"])).is_equal_approx(0.25, EPSILON)
	assert_float(float(j1["dx"])).is_equal_approx(1.5, EPSILON)
	assert_float(float(j1["l_eff"])).is_equal_approx(1.2, EPSILON)
	assert_int(int(j1["l_tenths"])).is_equal(12)
	# 下层 j2 只按自己的下方（b）算：Δx=|2.0−1.0|=1.0，L_eff=0.4+0.25=0.65→0.7。
	var j2: Dictionary = evals["j2"]
	assert_float(float(j2["dx"])).is_equal_approx(1.0, EPSILON)
	assert_float(float(j2["l_eff"])).is_equal_approx(0.7, EPSILON)


func test_f1_fork_centroid_uses_whole_subtree_once() -> void:
	# Arrange — 分叉：普通猴 p → 双尾猴 t（x=0）→ 两只幼崽在 x=-1.0 / +1.0。
	# 下方整段含 t 自身：w_sub = 1.2 + 0.4 + 0.4 = 2.0，CoM = 0。
	var symmetric := _chain(
		{
			"p": _node("normal", 0.0),
			"t": _node("twintail", 0.0),
			"b1": _node("baby", -1.0),
			"b2": _node("baby", 1.0),
		},
		{
			"j1": _joint("mn:p", "t", 0.0),
			"j2": _joint("mn:t", "b1", 0.0),
			"j3": _joint("mn:t", "b2", 0.0),
		},
	)
	# Act / Assert — 对称分叉不产生剪切项。
	var e1: Dictionary = _eval(symmetric)["j1"]
	assert_float(float(e1["w_sub"])).is_equal_approx(2.0, EPSILON)
	assert_float(float(e1["dx"])).is_equal_approx(0.0, EPSILON)
	assert_float(float(e1["l_eff"])).is_equal_approx(2.0, EPSILON)

	# Arrange — 两只幼崽改到 x=1.0 / 2.0：CoM = (1.2×0 + 0.4×1 + 0.4×2)/2.0 = 0.6。
	var offset := _chain(
		{
			"p": _node("normal", 0.0),
			"t": _node("twintail", 0.0),
			"b1": _node("baby", 1.0),
			"b2": _node("baby", 2.0),
		},
		{
			"j1": _joint("mn:p", "t", 0.0),
			"j2": _joint("mn:t", "b1", 0.0),
			"j3": _joint("mn:t", "b2", 0.0),
		},
	)
	# Act / Assert — Δx=0.6，L_in = 2.0 + 0.25×0.6 = 2.15 → round1 = 2.2。
	var e2: Dictionary = _eval(offset)["j1"]
	assert_float(float(e2["w_sub"])).is_equal_approx(2.0, EPSILON)
	assert_float(float(e2["dx"])).is_equal_approx(0.6, EPSILON)
	assert_float(float(e2["l_eff"])).is_equal_approx(2.2, EPSILON)
	assert_int(int(e2["l_tenths"])).is_equal(22)


# ---------------------------------------------------------------------------
# AC3 — F11: 风关 + spring 作为下家（child）→ β_eff = 0.225（系数不取整）
# ---------------------------------------------------------------------------

func test_f11_wind_on_spring_child_has_beta_eff_0_225() -> void:
	# Arrange — 普通猴 p 挂一只弹簧猴 s 在 x=1.0，风关开启。
	var chain := _chain(
		{
			"p": _node("normal", 0.0),
			"s": _node("spring", 1.0),
		},
		{"j1": _joint("mn:p", "s", 0.0)},
	)

	# Act
	var evals := _eval(chain, true)

	# Assert — β_eff = 0.25 × 1.5 × 0.6 = 0.225，不按一位小数取整。
	assert_bool(evals.has("j1")).is_true()
	var j1: Dictionary = evals["j1"]
	assert_float(float(j1["beta_eff"])).is_equal_approx(0.225, EPSILON)
	assert_float(float(j1["w_sub"])).is_equal_approx(1.0, EPSILON)
	assert_float(float(j1["dx"])).is_equal_approx(1.0, EPSILON)
	# L_in = 1.0 + 0.225×1.0 = 1.225 → round1 = 1.2。
	assert_float(float(j1["l_eff"])).is_equal_approx(1.2, EPSILON)
	assert_int(int(j1["l_tenths"])).is_equal(12)


func test_f11_beta_matrix_matches_wind_and_child_shear() -> void:
	# Arrange — 同一几何，仅切换下家种类与风关；期望 β_eff ∈ {0.15, 0.225, 0.25, 0.375}。
	var cases := [
		{"kind_id": "normal", "wind": false, "expected": 0.25},
		{"kind_id": "normal", "wind": true, "expected": 0.375},
		{"kind_id": "spring", "wind": false, "expected": 0.15},
		{"kind_id": "spring", "wind": true, "expected": 0.225},
	]
	for c in cases:
		var chain := _chain(
			{"p": _node("normal", 0.0), "child": _node(String(c["kind_id"]), 1.0)},
			{"j1": _joint("mn:p", "child", 0.0)},
		)
		# Act
		var e: Dictionary = _eval(chain, bool(c["wind"]))["j1"]
		# Assert
		assert_float(float(e["beta_eff"])).is_equal_approx(float(c["expected"]), EPSILON)


func test_f11_wind_multiplies_once_and_shear_is_not_inherited() -> void:
	# Arrange — 风关下的链 p → a(normal) → b(spring)，全部在 x=0。
	var chain := _chain(
		{
			"p": _node("normal", 0.0),
			"a": _node("normal", 0.0),
			"b": _node("spring", 0.0),
		},
		{
			"j1": _joint("mn:p", "a", 0.0),
			"j2": _joint("mn:a", "b", 0.0),
		},
	)

	# Act
	var evals := _eval(chain, true)

	# Assert — j1 的 child 是 normal → 0.25×1.5×1.0 = 0.375；
	# 弹簧猴在更下层，不能把 shear_factor 继承给上层关节。
	var j1: Dictionary = evals["j1"]
	assert_float(float(j1["beta_eff"])).is_equal_approx(0.375, EPSILON)
	assert_float(float(j1["w_sub"])).is_equal_approx(2.0, EPSILON)
	# j2 的 child 是 spring → 0.25×1.5×0.6 = 0.225；风只乘一次，不随链长再乘。
	var j2: Dictionary = evals["j2"]
	assert_float(float(j2["beta_eff"])).is_equal_approx(0.225, EPSILON)
	assert_float(float(j2["w_sub"])).is_equal_approx(1.0, EPSILON)


# ---------------------------------------------------------------------------
# F4 — overloaded 严格大于，用十分位整数比较
# ---------------------------------------------------------------------------

func test_f4_overloaded_is_strictly_greater_and_equality_is_safe() -> void:
	# Arrange — 普通猴 p 下方链式 4 只普通猴：L_eff=4.0 > C_eff=3.0 → 超载；
	# 下层 j2 的下方 3 只普通猴：L_eff=3.0 == C_eff=3.0 → 不超载（相等安全）。
	var chain := _chain(
		{
			"p": _node("normal", 0.0),
			"a": _node("normal", 0.0),
			"b": _node("normal", 0.0),
			"c": _node("normal", 0.0),
			"d": _node("normal", 0.0),
		},
		{
			"j1": _joint("mn:p", "a", 0.0),
			"j2": _joint("mn:a", "b", 0.0),
			"j3": _joint("mn:b", "c", 0.0),
			"j4": _joint("mn:c", "d", 0.0),
		},
	)

	# Act
	var evals := _eval(chain)

	# Assert — 30 > 30 为假；40 > 30 为真。
	var j2: Dictionary = evals["j2"]
	assert_int(int(j2["l_tenths"])).is_equal(30)
	assert_int(int(j2["c_tenths"])).is_equal(30)
	assert_bool(bool(j2["overloaded"])).is_false()
	var j1: Dictionary = evals["j1"]
	assert_int(int(j1["l_tenths"])).is_equal(40)
	assert_int(int(j1["c_tenths"])).is_equal(30)
	assert_bool(bool(j1["overloaded"])).is_true()
	# 超载与判档只读整数 tenths；ratio 仅是调试值（13/30 这类浮点不参与判定）。
	assert_float(float(j1["ratio"])).is_equal_approx(40.0 / 30.0, EPSILON)


# ---------------------------------------------------------------------------
# F3 迁移：sick 的 w_eff（不取整）与 C_eff（round1）经 MonkeyConstants helper
# ---------------------------------------------------------------------------

func test_f1_sick_child_uses_effective_weight_and_capacity() -> void:
	# Arrange — 病普通猴 a（w_eff=0.6，C_eff=2.0）下方再挂一只健康普通猴 b（1.0）。
	# GDD load-solver R2/F2（TR-load-solver-003/004）：C_eff 属于承重方 parent_node——
	# j1(p→a) 取健康 p 的 3.0；j2(a→b) 才取病 a 的 round1(3.0×0.67)=2.0。
	var chain := _chain(
		{
			"p": _node("normal", 0.0),
			"a": _node("normal", 0.0, true),
			"b": _node("normal", 0.0),
		},
		{
			"j1": _joint("mn:p", "a", 0.0),
			"j2": _joint("mn:a", "b", 0.0),
		},
	)

	# Act
	var evals := _eval(chain)

	# Assert — w_sub = 0.6 + 1.0 = 1.6（不逐项取整）；j1 承重方 p 健康 → C_eff = 3.0。
	var j1: Dictionary = evals["j1"]
	assert_float(float(j1["w_sub"])).is_equal_approx(1.6, EPSILON)
	assert_float(float(j1["l_eff"])).is_equal_approx(1.6, EPSILON)
	assert_float(float(j1["c_eff"])).is_equal_approx(3.0, EPSILON)
	assert_int(int(j1["c_tenths"])).is_equal(30)
	assert_bool(bool(j1["overloaded"])).is_false()
	# j2 的承重方 a 病 → C_eff = round1(3.0×0.67) = 2.0。
	var j2: Dictionary = evals["j2"]
	assert_float(float(j2["w_sub"])).is_equal_approx(1.0, EPSILON)
	assert_float(float(j2["c_eff"])).is_equal_approx(2.0, EPSILON)
	assert_int(int(j2["c_tenths"])).is_equal(20)


# ---------------------------------------------------------------------------
# 结构 / 缓存 / 兼容字段
# ---------------------------------------------------------------------------

func test_f1_no_child_joint_or_broken_joint_produces_no_l_eff() -> void:
	# 没有关节（没有下家）→ 结果为空。
	var no_joint := _chain({"p": _node("normal", 0.0)}, {})
	assert_dict(_eval(no_joint)).is_empty()
	# BROKEN 关节不产生求值。
	var broken := _chain(
		{"p": _node("normal", 0.0), "a": _node("normal", 0.0)},
		{"j1": _joint("mn:p", "a", 0.0, "BROKEN")},
	)
	assert_dict(_eval(broken)).is_empty()
	# child 节点不存在 → 不产生求值。
	var missing_child := _chain(
		{"p": _node("normal", 0.0)},
		{"j1": _joint("mn:p", "ghost", 0.0)},
	)
	assert_dict(_eval(missing_child)).is_empty()


func test_result_keeps_joint_eval_fields_for_callers() -> void:
	# Arrange — 普通猴 p 挂普通猴 a 在 x=1.0（L_in=1.0+0.25×1.0=1.25 → round1=1.3）。
	var chain := _chain(
		{"p": _node("normal", 0.0), "a": _node("normal", 1.0)},
		{"j1": _joint("mn:p", "a", 0.0)},
	)
	# Act
	var evals := _eval(chain)
	# Assert — attempt_runtime / slice 读取的字典字段全部保留。
	assert_bool(evals.has("j1")).is_true()
	var e: Dictionary = evals["j1"]
	for key in ["joint_id", "w_sub", "beta_eff", "dx", "l_eff", "c_eff", "ratio", "band",
			"l_tenths", "c_tenths", "overloaded", "supported"]:
		assert_bool(e.has(key)).is_true()
	assert_str(String(e["joint_id"])).is_equal("j1")
	assert_bool(bool(e["supported"])).is_false()
	assert_float(float(e["l_eff"])).is_equal_approx(1.3, EPSILON)
	assert_int(int(e["l_tenths"])).is_equal(13)
	assert_int(int(e["c_tenths"])).is_equal(30)
	assert_float(float(e["ratio"])).is_equal_approx(13.0 / 30.0, EPSILON)
	assert_bool(bool(e["overloaded"])).is_false()


func test_cache_key_is_chain_version_and_wind_active() -> void:
	# Arrange
	var nodes := {"p": _node("normal", 0.0), "s": _node("spring", 1.0)}
	var joints := {"j1": _joint("mn:p", "s", 0.0)}
	var chain := _chain(nodes, joints)
	var solver := LoadEvaluator.new()
	# Act / Assert — 首次求值（风关关）：β_eff=0.15，Δx=1.0。
	var first := solver.evaluate_all(chain, 7, false)
	assert_float(float(first["j1"]["beta_eff"])).is_equal_approx(0.15, EPSILON)
	assert_float(float(first["j1"]["dx"])).is_equal_approx(1.0, EPSILON)
	# 同一 (chain_version, wind_active) → 命中缓存（调用方改了 dict 也不重算）。
	nodes["s"]["position"] = Vector2(2.0, 0.0)
	var cached := solver.evaluate_all(chain, 7, false)
	assert_float(float(cached["j1"]["dx"])).is_equal_approx(1.0, EPSILON)
	# wind_active 是键的一部分 → 同版本开风即重算：β_eff=0.225，Δx=2.0。
	var windy := solver.evaluate_all(chain, 7, true)
	assert_float(float(windy["j1"]["beta_eff"])).is_equal_approx(0.225, EPSILON)
	assert_float(float(windy["j1"]["dx"])).is_equal_approx(2.0, EPSILON)
	assert_float(float(windy["j1"]["l_eff"])).is_equal_approx(1.5, EPSILON)
	# chain_version 变化 → 重算（结果仍按新链，不残留旧缓存）。
	var next_version := solver.evaluate_all(chain, 8, true)
	assert_float(float(next_version["j1"]["dx"])).is_equal_approx(2.0, EPSILON)
	# invalidate() 清空缓存：版本回到 -1 后同版本号也会重算。
	solver.invalidate()
	nodes["s"]["position"] = Vector2(3.0, 0.0)
	var after_invalidate := solver.evaluate_all(chain, 8, true)
	assert_float(float(after_invalidate["j1"]["dx"])).is_equal_approx(3.0, EPSILON)


func test_evaluate_all_does_not_write_back_to_chain() -> void:
	# ADR-0002 — #3 只读 chain，不给 #5 的节点/关节字段赋值。
	# Arrange
	var chain := _chain(
		{
			"p": _node("normal", 0.0),
			"a": _node("normal", 1.0),
			"b": _node("baby", 2.0),
		},
		{
			"j1": _joint("mn:p", "a", 0.0),
			"j2": _joint("mn:a", "b", 1.0),
		},
	)
	var before := chain.duplicate(true)
	# Act
	LoadEvaluator.new().evaluate_all(chain, 1, false)
	# Assert
	assert_dict(chain).is_equal(before)
