extends GdUnitTestSuite
## Story 001 — MonkeyKind resources and the six-kind read-only catalog.
## GDD: design/gdd/monkey-data-model.md (TR-monkey-data-001, TR-monkey-data-002).

const EPSILON := 0.000001

## Authoritative GDD table: id -> every exported field + derived max_children.
const EXPECTED_KINDS := {
	"normal": {
		"display_name": "普通猴", "weight": 1.0, "capacity": 3.0, "length": 2.0,
		"hand_anchors": 1, "tail_anchors": 0, "shear_factor": 1.0, "max_children": 1,
	},
	"longtail": {
		"display_name": "长尾猴", "weight": 0.8, "capacity": 2.0, "length": 3.5,
		"hand_anchors": 1, "tail_anchors": 1, "shear_factor": 1.0, "max_children": 2,
	},
	"fat": {
		"display_name": "胖猴", "weight": 2.0, "capacity": 4.0, "length": 2.2,
		"hand_anchors": 1, "tail_anchors": 0, "shear_factor": 1.0, "max_children": 1,
	},
	"baby": {
		"display_name": "幼崽", "weight": 0.4, "capacity": 1.0, "length": 1.2,
		"hand_anchors": 1, "tail_anchors": 0, "shear_factor": 1.0, "max_children": 1,
	},
	"twintail": {
		"display_name": "双尾猴", "weight": 1.2, "capacity": 3.5, "length": 2.4,
		"hand_anchors": 1, "tail_anchors": 2, "shear_factor": 1.0, "max_children": 3,
	},
	"spring": {
		"display_name": "弹簧猴", "weight": 1.0, "capacity": 2.5, "length": 2.0,
		"hand_anchors": 1, "tail_anchors": 0, "shear_factor": 0.6, "max_children": 1,
	},
}

## GDD allowed stored fields: 8 required + 2 optional presentation fields.
## max_children and name are deliberately absent.
const ALLOWED_FIELDS: Array = [
	"id", "display_name", "weight", "capacity", "length",
	"hand_anchors", "tail_anchors", "shear_factor", "color", "scene",
]

var _captured_unknown_kind: MonkeyKind = null
var _captured_unknown_max_children: int = -1


func _kind(kind_id: String) -> MonkeyKind:
	var kind: MonkeyKind = MonkeyCatalog.get_kind(kind_id)
	assert_object(kind).is_not_null()
	return kind


func _snapshot(kind: MonkeyKind) -> Dictionary:
	return {
		"id": kind.id,
		"display_name": kind.display_name,
		"weight": kind.weight,
		"capacity": kind.capacity,
		"length": kind.length,
		"hand_anchors": kind.hand_anchors,
		"tail_anchors": kind.tail_anchors,
		"shear_factor": kind.shear_factor,
	}


func _stored_field_names(kind: MonkeyKind) -> Array:
	var script: Script = kind.get_script() as Script
	assert_object(script).is_not_null()
	var names: Array = []
	for prop in script.get_script_property_list():
		if int(prop.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			names.append(String(prop.name))
	return names


func test_six_kinds_expose_authoritative_table_values() -> void:
	assert_int(EXPECTED_KINDS.size()).is_equal(6)
	for kind_id in EXPECTED_KINDS:
		var expected: Dictionary = EXPECTED_KINDS[kind_id]
		var kind := _kind(kind_id)
		assert_int(typeof(kind.id)).is_equal(TYPE_STRING_NAME)
		assert_int(typeof(kind.display_name)).is_equal(TYPE_STRING)
		assert_str(String(kind.id)).is_equal(kind_id)
		assert_str(kind.display_name).is_equal(expected.display_name)
		assert_float(kind.weight).is_equal_approx(expected.weight, EPSILON)
		assert_float(kind.capacity).is_equal_approx(expected.capacity, EPSILON)
		assert_float(kind.length).is_equal_approx(expected.length, EPSILON)
		assert_float(kind.shear_factor).is_equal_approx(expected.shear_factor, EPSILON)
		assert_int(kind.hand_anchors).is_equal(expected.hand_anchors)
		assert_int(kind.tail_anchors).is_equal(expected.tail_anchors)


func test_spring_shear_factor_is_0_6_and_others_are_1_0() -> void:
	for kind_id in EXPECTED_KINDS:
		var expected_shear: float = 0.6 if kind_id == "spring" else 1.0
		assert_float(_kind(kind_id).shear_factor).is_equal_approx(expected_shear, EPSILON)


func test_anchor_counts_match_gdd_table() -> void:
	var twintail := _kind("twintail")
	assert_int(twintail.hand_anchors).is_equal(1)
	assert_int(twintail.tail_anchors).is_equal(2)
	var longtail := _kind("longtail")
	assert_int(longtail.hand_anchors).is_equal(1)
	assert_int(longtail.tail_anchors).is_equal(1)
	for kind_id in ["normal", "fat", "baby", "spring"]:
		var kind := _kind(kind_id)
		assert_int(kind.hand_anchors).is_equal(1)
		assert_int(kind.tail_anchors).is_equal(0)


func test_max_children_is_derived_from_anchor_counts() -> void:
	for kind_id in EXPECTED_KINDS:
		var expected: Dictionary = EXPECTED_KINDS[kind_id]
		var kind := _kind(kind_id)
		assert_int(MonkeyCatalog.max_children(kind_id)).is_equal(expected.max_children)
		assert_int(kind.hand_anchors + kind.tail_anchors).is_equal(expected.max_children)
		assert_bool(_stored_field_names(kind).has("max_children")).is_false()


func test_kind_fields_match_the_whitelist_only() -> void:
	var expected: Array = ALLOWED_FIELDS.duplicate()
	expected.sort()
	for kind_id in EXPECTED_KINDS:
		var kind := _kind(kind_id)
		var actual := _stored_field_names(kind)
		actual.sort()
		assert_array(actual).is_equal(expected)
		assert_bool(actual.has("max_children")).is_false()
		assert_bool(actual.has("name")).is_false()
		assert_object(kind.get("max_children")).is_null()
		assert_object(kind.get("name")).is_null()


func test_catalog_lists_exactly_the_six_kind_ids() -> void:
	var ids: Array = MonkeyCatalog.all_ids()
	ids.sort()
	assert_array(ids).is_equal(["baby", "fat", "longtail", "normal", "spring", "twintail"])
	for kind_id in EXPECTED_KINDS:
		assert_bool(MonkeyCatalog.has_kind(kind_id)).is_true()
		var kind := _kind(kind_id)
		assert_bool(kind is MonkeyKind).is_true()
		assert_str(kind.resource_path).is_equal("res://data/monkeys/%s.tres" % kind_id)
	assert_bool(MonkeyCatalog.has_kind("ghost")).is_false()
	assert_bool(MonkeyCatalog.has_kind("")).is_false()


func test_all_ids_returns_a_fresh_array_copy() -> void:
	var first: Array = MonkeyCatalog.all_ids()
	first.clear()
	var second: Array = MonkeyCatalog.all_ids()
	assert_int(second.size()).is_equal(EXPECTED_KINDS.size())


func test_get_kind_rejects_unknown_id_without_fallback() -> void:
	_captured_unknown_kind = _kind("normal")
	await assert_error(func() -> void:
		_captured_unknown_kind = MonkeyCatalog.get_kind("ghost")
	).is_push_error("MonkeyCatalog[UNKNOWN_KIND]: unknown kind id 'ghost'")
	assert_object(_captured_unknown_kind).is_null()


func test_max_children_rejects_unknown_id_without_fallback() -> void:
	_captured_unknown_max_children = 99
	await assert_error(func() -> void:
		_captured_unknown_max_children = MonkeyCatalog.max_children("ghost")
	).is_push_error("MonkeyCatalog[UNKNOWN_KIND]: unknown kind id 'ghost'")
	assert_int(_captured_unknown_max_children).is_equal(0)


func test_catalog_reads_are_repeatable_and_do_not_mutate_resources() -> void:
	var before: Dictionary = {}
	for kind_id in EXPECTED_KINDS:
		before[kind_id] = _snapshot(_kind(kind_id))
	for kind_id in EXPECTED_KINDS:
		assert_bool(MonkeyCatalog.has_kind(kind_id)).is_true()
		var first := MonkeyCatalog.get_kind(kind_id)
		var second := MonkeyCatalog.get_kind(kind_id)
		assert_object(second).is_same(first)
		assert_int(MonkeyCatalog.max_children(kind_id)).is_equal(EXPECTED_KINDS[kind_id].max_children)
		MonkeyCatalog.all_ids()
		assert_dict(_snapshot(first)).is_equal(before[kind_id])
