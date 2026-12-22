extends GdUnitTestSuite
## Story 007 — 负载档位阈值与位置态值域（Foundation / Logic，TR-monkey-data-016/017）。
## GDD: design/gdd/monkey-data-model.md 负载状态表（110–121）、States and Transitions（98–108）、
## 常量表（286–299）。纯常量/纯函数；无随机、时钟或外部 IO。

const EPSILON := 0.000001
const EXPECTED_POSITION_STATES := ["Available", "Staged", "Dragging", "Mounted", "Restoring"]


# ---------------------------------------------------------------------------
# AC1 — 负载档位：R ≤ 0.7 正常；0.7 < R ≤ 1.0 吃力；1.0 < R ≤ 1.2 咬牙；R > 1.2 冷汗
# ---------------------------------------------------------------------------

func test_ac_band_boundaries_are_inclusive_at_0_7_1_0_and_1_2() -> void:
	# 十分位整数比较：7/10=0.7 正常；8/10=0.8 吃力；10/10=1.0 吃力；11/10=1.1 咬牙；
	# 12/10=1.2 咬牙；13/10=1.3 冷汗。恰好等于边界归入较低一档。
	var cases: Array[Dictionary] = [
		{"tenths": Vector2i(7, 10), "expected": "正常"},
		{"tenths": Vector2i(8, 10), "expected": "吃力"},
		{"tenths": Vector2i(10, 10), "expected": "吃力"},
		{"tenths": Vector2i(11, 10), "expected": "咬牙"},
		{"tenths": Vector2i(12, 10), "expected": "咬牙"},
		{"tenths": Vector2i(13, 10), "expected": "冷汗"},
	]
	for item in cases:
		var pair: Vector2i = item["tenths"]
		var expected: String = item["expected"]
		# core 入口委托 foundation 的整数比较，两者结果一致。
		assert_str(MonkeyConstants.band_of(pair.x, pair.y)).is_equal(expected)
		assert_str(Units.band_of_ratio(pair.x, pair.y)).is_equal(expected)


func test_band_boundaries_just_below_and_far_above() -> void:
	# 刚过界/刚未到界，以及其它分母（百分位）下的同一组边界。
	assert_str(MonkeyConstants.band_of(69, 100)).is_equal("正常")
	assert_str(MonkeyConstants.band_of(70, 100)).is_equal("正常")
	assert_str(MonkeyConstants.band_of(71, 100)).is_equal("吃力")
	assert_str(MonkeyConstants.band_of(100, 100)).is_equal("吃力")
	assert_str(MonkeyConstants.band_of(101, 100)).is_equal("咬牙")
	assert_str(MonkeyConstants.band_of(120, 100)).is_equal("咬牙")
	assert_str(MonkeyConstants.band_of(121, 100)).is_equal("冷汗")
	# 远超 1.2 仍是冷汗（不是夹取后的另一档）。
	assert_str(MonkeyConstants.band_of(436, 70)).is_equal("冷汗")


# ---------------------------------------------------------------------------
# AC1 — 阈值 0.7/1.0/1.2 与惊恐 0.8 s 属 #2 常量表
# ---------------------------------------------------------------------------

func test_ac_band_threshold_and_fear_constants_match_gdd() -> void:
	assert_float(MonkeyConstants.BAND_NORMAL_MAX).is_equal_approx(0.7, EPSILON)
	assert_float(MonkeyConstants.BAND_STRAINED_MAX).is_equal_approx(1.0, EPSILON)
	assert_float(MonkeyConstants.BAND_GRIT_MAX).is_equal_approx(1.2, EPSILON)
	assert_float(MonkeyConstants.FEAR_DURATION_S).is_equal_approx(0.8, EPSILON)
	# 单一真相：core 的 float 常量转发自 foundation 的十分位整数阈值，
	# band_of_ratio 直接用同一组整数常量比较。
	assert_int(Units.BAND_NORMAL_MAX_TENTHS).is_equal(7)
	assert_int(Units.BAND_STRAINED_MAX_TENTHS).is_equal(10)
	assert_int(Units.BAND_GRIT_MAX_TENTHS).is_equal(12)
	assert_float(Units.BAND_NORMAL_MAX).is_equal_approx(0.7, EPSILON)
	assert_float(Units.BAND_STRAINED_MAX).is_equal_approx(1.0, EPSILON)
	assert_float(Units.BAND_GRIT_MAX).is_equal_approx(1.2, EPSILON)
	assert_float(MonkeyConstants.BAND_NORMAL_MAX).is_equal_approx(Units.BAND_NORMAL_MAX, EPSILON)
	assert_float(MonkeyConstants.BAND_STRAINED_MAX).is_equal_approx(Units.BAND_STRAINED_MAX, EPSILON)
	assert_float(MonkeyConstants.BAND_GRIT_MAX).is_equal_approx(Units.BAND_GRIT_MAX, EPSILON)


# ---------------------------------------------------------------------------
# AC2 — 位置态合法值域：Available / Staged / Dragging / Mounted / Restoring
# ---------------------------------------------------------------------------

func test_ac_position_states_are_exactly_the_five_gdd_values() -> void:
	assert_int(MonkeyConstants.POSITION_STATES.size()).is_equal(5)
	assert_array(MonkeyConstants.POSITION_STATES).is_equal(EXPECTED_POSITION_STATES)
	for state in EXPECTED_POSITION_STATES:
		assert_bool(MonkeyConstants.is_valid_position_state(state)).is_true()
	# 数量正好 5 且无重复值（没有额外值混入）。
	var seen := {}
	for state in MonkeyConstants.POSITION_STATES:
		assert_bool(seen.has(state)).is_false()
		seen[state] = true
	assert_int(seen.size()).is_equal(5)


func test_position_state_validator_rejects_non_position_states() -> void:
	# #5 ChainNode.state 的取值是另一套字段，不得被位置态值域接受。
	for state in ["UNPLACED", "PRE_PLACED", "MOUNTED", "BROKEN"]:
		assert_bool(MonkeyConstants.is_valid_position_state(state)).is_false()
	# 大小写敏感，未知/空值同样拒绝。
	for state in ["available", "Mounted ", "", "Idle"]:
		assert_bool(MonkeyConstants.is_valid_position_state(state)).is_false()
