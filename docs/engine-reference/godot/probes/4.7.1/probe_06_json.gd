extends Node
## Probe 06 — Godot 4.7.1 JSON.parse_string / JSON.stringify behavior vs the project canonical JSON rules.

var _j: JSON = JSON.new()

func _parse(tag: String, text: String) -> void:
	var err: int = _j.parse(text)
	var msg: String = _j.get_error_message()
	print("[06] PARSE ", tag, " err=", err, " (", error_string(err), ") msg=", msg.c_escape(), " data_type=", typeof(_j.data), " data=", _j.data)
	if err == OK and typeof(_j.data) == TYPE_DICTIONARY:
		for k in _j.data:
			print("[06]   key=", k, " value=", _j.data[k], " value_type=", typeof(_j.data[k]))
	if err == OK and typeof(_j.data) == TYPE_ARRAY:
		for i in _j.data.size():
			print("[06]   [", i, "] value=", _j.data[i], " type=", typeof(_j.data[i]), " type_name=", type_string(typeof(_j.data[i])))

func _stringify(tag: String, v: Variant, indent: String = "", sort_keys: bool = true, full_precision: bool = false) -> void:
	var s: String = JSON.stringify(v, indent, sort_keys, full_precision)
	print("[06] STRINGIFY ", tag, " bytes=", s.to_utf8_buffer().size(), " chars=", s.length(), " repr=", JSON.stringify(s), " raw=<", s, ">")

func _ready() -> void:
	get_tree().create_timer(20.0).timeout.connect(func() -> void: print("[06] WATCHDOG"); get_tree().quit(99))

	# --- method signatures (indent / sort_keys / full_precision defaults) ---
	for m in ClassDB.class_get_method_list("JSON"):
		if m.get("name") == "stringify" or m.get("name") == "parse_string":
			print("[06] method ", m.get("name"), " args=", m.get("args"), " default_args=", m.get("default_args"))

	# --- duplicate keys: who wins? ---
	_parse("duplicate_top", "{\"a\":1,\"a\":2}")
	_parse("duplicate_top_three", "{\"a\":1,\"a\":2,\"a\":3}")
	_parse("duplicate_nested", "{\"o\":{\"x\":1,\"x\":2},\"b\":1}")

	# --- numbers: type, exponent, precision, overflow ---
	_parse("numbers_types", "[3, 3.0, 1e3, 1E-2, -0, 1.5e2, 9007199254740993]")
	_parse("overflow_1e400", "1e400")
	_parse("overflow_neg_1e400", "-1e400")
	_parse("tiny_1e-400", "1e-400")
	_parse("leading_zero", "01")
	_parse("plus_prefix", "+1")
	_parse("leading_dot", ".5")
	_parse("nan_literal", "NaN")
	_parse("infinity_literal", "Infinity")
	_parse("negative_infinity_literal", "-Infinity")

	# --- null and top-level primitives ---
	_parse("null", "null")
	_parse("true", "true")
	_parse("string_top", "\"hello\"")
	_parse("number_top", "123")
	_parse("array_top", "[1,2]")

	# --- things strict RFC 8259 rejects ---
	_parse("line_comment", "{\"a\":1 // comment\n}")
	_parse("block_comment", "/* c */ {\"a\":1}")
	_parse("trailing_comma_object", "{\"a\":1,}")
	_parse("trailing_comma_array", "[1,2,]")
	_parse("single_quotes", "{'a':1}")
	_parse("unquoted_key", "{a:1}")
	_parse("trailing_garbage", "{\"a\":1} x")
	_parse("two_values", "1 2")
	_parse("raw_newline_in_string", "{\"a\":\"line\nbreak\"}")
	_parse("missing_colon", "{\"a\" 1}")
	_parse("bom_then_object", "\ufeff{\"a\":1}")
	_parse("empty_string_input", "")

	# --- unicode escapes and normal strings ---
	_parse("unicode_escape", "{\"s\":\"\u4e2d\"}")
	_parse("surrogate_pair", "{\"s\":\"\ud83d\ude00\"}")
	_parse("unescaped_slash", "{\"p\":\"a/b\"}")

	# --- JSON.stringify: key ordering, arrays, nested sorting ---
	_stringify("sorted_top", {"b": 2, "a": 1})
	_stringify("unsorted_flag", {"b": 2, "a": 1}, "", false)
	_stringify("nested_sort", {"b": {"z": 1, "a": 2}, "a": [3, {"y": 0, "x": 1}]})
	_stringify("array_order", [3, 1, 2])
	_stringify("unicode_key_sort", {"b": 1, "a": 2, "Z": 3, "é": 4, "中": 5, "😀": 6, "aa": 7, "A": 8})

	# --- JSON.stringify: numbers and precision ---
	_stringify("float_3", 3.0)
	_stringify("float_3_5", 3.5)
	_stringify("float_1e3", 1000.0)
	_stringify("float_1e-5", 0.00001)
	_stringify("point_1_plus_2", 0.1 + 0.2)
	_stringify("point_1_plus_2_full", 0.1 + 0.2, "", true, true)
	_stringify("third", 1.0 / 3.0)
	_stringify("third_full", 1.0 / 3.0, "", true, true)
	_stringify("negative_zero", -0.0)
	_stringify("big_float", 9007199254740993.0)
	_stringify("int_typed_3", 3)
	_stringify("bool_null", {"t": true, "f": false, "n": null})
	_stringify("nan_infinity", [INF, NAN, -INF])
	_stringify("nan_infinity_full", [INF, NAN, -INF], "", true, true)

	# --- JSON.stringify: escaping and indentation ---
	_stringify("escaping", {"quote": "a\"b", "backslash": "a\\b", "newline": "a\nb", "tab": "a\tb", "unicode": "中文", "emoji": "😀", "control": "\u0001", "slash": "a/b"})
	_stringify("indent_2", {"a": 1, "b": [1, 2]}, "  ")
	_stringify("indent_tab", {"a": 1}, "\t")
	_stringify("empty_object", {})
	_stringify("empty_array", [])

	# --- round trip: parse -> stringify -> compare; does 3 -> 3.0 -> ? ---
	var rt: Variant = JSON.parse_string("{\"n\":3,\"z\":0,\"neg\":-0,\"f\":1.50}")
	_stringify("roundtrip_numbers", rt)
	var p1: Variant = JSON.parse_string("{\"b\":2,\"a\":1}")
	var p2: Variant = JSON.parse_string("{\n  \"b\": 2,\n  \"a\": 1\n}")
	print("[06] whitespace-insensitive parse equality=", p1 == p2, " stringify_equal=", JSON.stringify(p1) == JSON.stringify(p2))
	print("[06] stringify_stable_twice=", JSON.stringify(p1) == JSON.stringify(p1))
	var canon: String = JSON.stringify(p1)
	print("[06] default_sorted_stringify=", JSON.stringify(canon), " ends_with_newline=", canon.ends_with("\n"), " has_bom=", canon.begins_with("\ufeff"), " first_bytes=", canon.to_utf8_buffer().slice(0, 8))

	# --- duplicate keys after stringify: construct dict cannot hold duplicates ---
	var dup: Variant = JSON.parse_string("{\"a\":1,\"a\":2}")
	_stringify("after_duplicate_parse", dup)

	print("[06] DONE")
	get_tree().quit(0)
