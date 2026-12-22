extends GdUnitTestSuite
## Example gdUnit4 suite for the /test-setup scaffold.
## It exercises production foundation helpers; keep new regressions next to their system.

const UnitsScript := preload("res://scripts/foundation/units.gd")


func test_round1_ties_go_up_at_tenth() -> void:
	# Arrange — a half-tenth and a value below the rounding cutoff (but outside the epsilon).
	var tie := 1.25
	var below := 0.34
	# Act — round to tenths and convert to integer tenths.
	var tie_tenths := UnitsScript.round1(tie)
	var below_tenths := UnitsScript.round1(below)
	var integer_tenths := UnitsScript.tenths(3.0)
	# Assert — ties go up; below-cutoff goes down; integer tenths are exact.
	assert_float(tie_tenths).is_equal_approx(1.3, 0.00000001)
	assert_float(below_tenths).is_equal_approx(0.3, 0.00000001)
	assert_int(integer_tenths).is_equal(30)


func test_window_of_clamps_and_rounds_at_tenths() -> void:
	# Arrange — overloaded, far-overloaded and exactly-at-capacity inputs.
	var overloaded := Vector2i(50, 40)
	var far_overloaded := Vector2i(100, 40)
	var at_capacity := Vector2i(40, 40)
	# Act — compute one window per input pair.
	var overloaded_window := UnitsScript.window_of(overloaded.x, overloaded.y)
	var far_window := UnitsScript.window_of(far_overloaded.x, far_overloaded.y)
	var safe_window := UnitsScript.window_of(at_capacity.x, at_capacity.y)
	# Assert — expected curve, lower clamp and upper clamp.
	assert_float(overloaded_window).is_equal_approx(3.0, 0.00000001)
	assert_float(far_window).is_equal_approx(1.2, 0.00000001)
	assert_float(safe_window).is_equal_approx(3.5, 0.00000001)


func test_band_boundaries_follow_integer_thresholds() -> void:
	# Arrange — ratio tenths at 0.70, 1.00, 1.20 and just above 1.20.
	var cases: Array[Dictionary] = [
		{"tenths": Vector2i(70, 100), "expected": "正常"},
		{"tenths": Vector2i(100, 100), "expected": "吃力"},
		{"tenths": Vector2i(120, 100), "expected": "咬牙"},
		{"tenths": Vector2i(121, 100), "expected": "冷汗"},
	]
	# Act / Assert — each boundary picks exactly its threshold band.
	for item in cases:
		var pair: Vector2i = item["tenths"]
		assert_str(UnitsScript.band_of_ratio(pair.x, pair.y)).is_equal(item["expected"])
