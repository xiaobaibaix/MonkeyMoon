extends Node
## Probe 06b — follow-up edge measurements: permissive JSON grammar, control-char escaping, float round-trip.

func _ready() -> void:
	get_tree().create_timer(20.0).timeout.connect(func() -> void: print("[06b] WATCHDOG"); get_tree().quit(99))

	# Does JSON.stringify escape every character RFC 8259 requires to be escaped (U+0000..U+001F)?
	var ctrl: Array[String] = ["\u0001", "\u0008", "\u000c", "\u000a", "\u000d", "\u0009", "\u001f", "\u007f"]
	for c in ctrl:
		var s: String = JSON.stringify(c)
		print("[06b] stringify control U+%04X chars=%d utf8_hex=%s repr=%s" % [c.unicode_at(0), s.length(), s.to_utf8_buffer().hex_encode(), JSON.stringify(s)])

	var obj_ctrl: String = JSON.stringify({"c": "\u0001"})
	print("[06b] stringify object with U+0001 utf8_hex=", obj_ctrl.to_utf8_buffer().hex_encode())
	var parsed_back: Variant = JSON.parse_string(obj_ctrl)
	print("[06b] reparse control output: type=", typeof(parsed_back), " value=", parsed_back)

	# More permissive-grammar probes (strict RFC 8259 would reject all but the valid ones).
	for t in ["[\"\u0001\"]", "{\"a\":\"\t\"}", "{\"a\":\"\r\"}", "00", "-01", "00.5", "1.", "-", "1e", "1e+", "tru", "\"unterminated"]:
		var j := JSON.new()
		var e: int = j.parse(t)
		print("[06b] grammar sample=", JSON.stringify(t), " err=", e, " data=", j.data)

	# JSON.parse_string failure vs valid null: both return null (cannot distinguish without JSON.parse error).
	print("[06b] JSON.parse_string(\"null\")=", JSON.parse_string("null"), " JSON.parse_string(\"{\")=", JSON.parse_string("{"))

	# Float round-trip at large magnitudes with default and full precision.
	for v in [9007199254740992.0, 9007199254740993.0, 1e20, 1e21, 1e-7]:
		var a: String = JSON.stringify(v)
		var b: String = JSON.stringify(v, "", true, true)
		print("[06b] float v=", v, " stringify=", a, " full=", b, " parse(stringify)=", JSON.parse_string(a))
	for s in ["9007199254740992", "9007199254740993", "3", "3.0"]:
		var pv: Variant = JSON.parse_string(s)
		print("[06b] parse ", s, " -> ", pv, " type=", typeof(pv), " stringify=", JSON.stringify(pv))

	# JSON.stringify trailing newline / indentation exact bytes for a minimal object.
	var pretty: String = JSON.stringify({"a": 1, "b": [1, 2]}, "  ")
	print("[06b] pretty hex=", pretty.to_utf8_buffer().hex_encode())
	print("[06b] pretty ends_with_newline=", pretty.ends_with("\n"), " starts_with_brace=", pretty.begins_with("{"))

	# Top-level fixed-key-order conflict: R11 top-level order is a fixed list, not alphabetical.
	var ordered_input: Dictionary = {}
	ordered_input["schema_version"] = 1
	ordered_input["id"] = "x"
	ordered_input["act"] = 1
	ordered_input["title"] = "t"
	print("[06b] R11 top order sample roundtrip=", JSON.stringify(ordered_input))
	print("[06b] default sort_keys sorts top level: schema_version should be first but alphabetical would put act before id")
	print("[06b] DONE")
	get_tree().quit(0)
