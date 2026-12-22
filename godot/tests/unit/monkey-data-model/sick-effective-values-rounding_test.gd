extends GdUnitTestSuite
## Story 002 — 病态有效值与取整纪律（Foundation / Logic）。
## GDD: design/gdd/monkey-data-model.md (TR-monkey-data-004, TR-monkey-data-006).

const EPSILON := 0.000001

## F2 golden values for every kind: round1(C × SICK_C).
const SICK_CAPACITY := {
	"normal": 2.0, "longtail": 1.3, "fat": 2.7,
	"baby": 0.7, "twintail": 2.3, "spring": 1.7,
}

## F3 golden values for every kind: w × SICK_W, never rounded.
const SICK_WEIGHT := {
	"normal": 0.6, "longtail": 0.48, "fat": 1.2,
	"baby": 0.24, "twintail": 0.72, "spring": 0.6,
}


func _kind(kind_id: String) -> MonkeyKind:
	var kind: MonkeyKind = MonkeyCatalog.get_kind(kind_id)
	assert_object(kind).is_not_null()
	return kind


func test_constants_match_gdd_constant_table() -> void:
	assert_float(MonkeyConstants.SICK_C).is_equal_approx(0.67, EPSILON)
	assert_float(MonkeyConstants.SICK_W).is_equal_approx(0.6, EPSILON)
	assert_float(MonkeyConstants.BETA).is_equal_approx(0.25, EPSILON)
	assert_float(MonkeyConstants.WIND_MULT).is_equal_approx(1.5, EPSILON)


func test_normal_sick_effective_values_match_f2_f3() -> void:
	# AC1 — normal + sick: 3.0 × 0.67 = 2.01 → 2.0; w_eff = 1.0 × 0.6 = 0.6; L unchanged.
	var kind := _kind("normal")
	assert_float(MonkeyConstants.effective_capacity(kind, true)).is_equal_approx(2.0, EPSILON)
	assert_float(MonkeyConstants.effective_weight(kind, true)).is_equal_approx(0.6, EPSILON)
	assert_float(kind.length).is_equal_approx(2.0, EPSILON)


func test_healthy_kinds_keep_base_values() -> void:
	# sick=false: F2/F3 reduce to the stored w / C, L stays as-is.
	for kind_id in SICK_CAPACITY:
		var kind := _kind(kind_id)
		var length_before := kind.length
		assert_float(MonkeyConstants.effective_capacity(kind, false)).is_equal_approx(kind.capacity, EPSILON)
		assert_float(MonkeyConstants.effective_weight(kind, false)).is_equal_approx(kind.weight, EPSILON)
		assert_float(kind.length).is_equal_approx(length_before, EPSILON)


func test_sick_capacity_rounds_once_per_kind() -> void:
	for kind_id in SICK_CAPACITY:
		var kind := _kind(kind_id)
		assert_float(MonkeyConstants.effective_capacity(kind, true)).is_equal_approx(SICK_CAPACITY[kind_id], EPSILON)


func test_sick_weight_is_not_rounded_per_kind() -> void:
	for kind_id in SICK_WEIGHT:
		var kind := _kind(kind_id)
		assert_float(MonkeyConstants.effective_weight(kind, true)).is_equal_approx(SICK_WEIGHT[kind_id], EPSILON)


func test_round1_tie_2_25_rounds_up_to_2_3() -> void:
	# AC2 — half-up at the tenth, not banker's rounding.
	assert_float(Units.round1(2.25)).is_equal_approx(2.3, EPSILON)
	assert_int(Units.tenths(2.25)).is_equal(23)


func test_round1_tie_1_15_rounds_up_to_1_2() -> void:
	# AC2 — 1.15 × 10 is 11.499… in binary; the F8 +1e-6 epsilon must still give 1.2.
	assert_float(Units.round1(1.15)).is_equal_approx(1.2, EPSILON)
	assert_int(Units.tenths(1.15)).is_equal(12)


func test_round1_other_half_ties_round_up() -> void:
	assert_float(Units.round1(0.25)).is_equal_approx(0.3, EPSILON)
	assert_int(Units.tenths(0.25)).is_equal(3)
	assert_float(Units.round1(3.45)).is_equal_approx(3.5, EPSILON)
	assert_int(Units.tenths(3.45)).is_equal(35)


func test_three_sick_babies_sum_to_0_72_then_round_once_to_0_7() -> void:
	# AC3 — pure-function test: mounting legality is not checked here (D11 only allows
	# normal sick in shipped levels); w_eff stays exact and L_eff rounds exactly once.
	# The Σ w_eff + β_eff·|Δx| sum is assembled locally here; production F1 is wired in
	# Story 004 and its golden tests guard the integration.
	var baby := _kind("baby")
	var w_eff := MonkeyConstants.effective_weight(baby, true)
	assert_float(w_eff).is_equal_approx(0.24, EPSILON)
	# F1 with β_eff·|Δx| = 0: L_in = Σ w_eff = 0.72, then round1 once.
	var sum_w_eff := w_eff + w_eff + w_eff
	var l_eff := Units.round1(sum_w_eff)
	assert_float(sum_w_eff).is_equal_approx(0.72, EPSILON)
	assert_float(l_eff).is_equal_approx(0.7, EPSILON)
	assert_bool(is_equal_approx(l_eff, 0.6)).is_false()
	# The forbidden path (round each w_eff first: 0.24 → 0.2) would yield 0.6.
	var rounded_per_item := Units.round1(Units.round1(w_eff) * 3.0)
	assert_float(rounded_per_item).is_equal_approx(0.6, EPSILON)


func test_sick_helper_does_not_gate_non_normal() -> void:
	# Data layer never rejects non-normal sick; level validator D11 rejects it (Story 008).
	# sick ∧ decoy legality is also Story 008's concern: the helper takes only (kind, sick).
	var baby := _kind("baby")
	assert_float(MonkeyConstants.effective_capacity(baby, true)).is_equal_approx(0.7, EPSILON)
	assert_float(MonkeyConstants.effective_weight(baby, true)).is_equal_approx(0.24, EPSILON)


func test_effective_helpers_do_not_write_back_to_resource() -> void:
	# ADR-0002 — derived values are computed on the fly, never stored on MonkeyKind.
	for kind_id in SICK_CAPACITY:
		var kind := _kind(kind_id)
		var weight_before := kind.weight
		var capacity_before := kind.capacity
		var length_before := kind.length
		MonkeyConstants.effective_capacity(kind, true)
		MonkeyConstants.effective_weight(kind, true)
		assert_float(kind.weight).is_equal_approx(weight_before, EPSILON)
		assert_float(kind.capacity).is_equal_approx(capacity_before, EPSILON)
		assert_float(kind.length).is_equal_approx(length_before, EPSILON)
