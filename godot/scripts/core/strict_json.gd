## VERTICAL SLICE - NOT FOR PRODUCTION
## Validation Question: Can a player learn drag -> snap -> load window -> break ->
## restore -> win -> stars in three small levels with only touch intent?
## Date: 2026-12-21

class_name StrictJson
extends RefCounted
## ADR-0008: Godot's JSON.parse_string is too permissive for level D1.
## This RFC 8259-style reader rejects trailing commas, leading zeroes,
## raw control chars in strings, duplicate object keys, and non-finite numbers.
## It intentionally accepts JSON numbers as GDScript floats (level fields are small).

var _text: String = ""
var _at: int = 0
var _length: int = 0
var _error: String = ""


func parse(text: String) -> Dictionary:
	_text = text
	_at = 0
	_length = text.length()
	_error = ""
	if _length == 0:
		_fail("empty document")
		return {"ok": false, "error": _error, "value": null}
	_skip_ws()
	var value: Variant = _parse_value(0)
	if _error != "":
		return {"ok": false, "error": _error, "value": null}
	_skip_ws()
	if _at != _length:
		_fail("trailing characters")
		return {"ok": false, "error": _error, "value": null}
	return {"ok": true, "error": "", "value": value}


func _fail(message: String) -> void:
	if _error != "":
		return
	var line := 1
	var col := 1
	var upto := mini(_at, _length)
	for i in range(upto):
		if _text[i] == "\n":
			line += 1
			col = 1
		else:
			col += 1
	_error = "%s at line %d, column %d" % [message, line, col]


func _skip_ws() -> void:
	while _at < _length and (_text[_at] == " " or _text[_at] == "\t" or _text[_at] == "\n" or _text[_at] == "\r"):
		_at += 1


func _peek() -> String:
	if _at >= _length:
		return ""
	return _text[_at]


func _parse_value(depth: int) -> Variant:
	if depth > 64:
		_fail("nesting too deep")
		return null
	if _at >= _length:
		_fail("unexpected end of document")
		return null
	var ch := _text[_at]
	if ch == "{":
		return _parse_object(depth)
	if ch == "[":
		return _parse_array(depth)
	if ch == "\"":
		return _parse_string()
	if ch == "t":
		return _literal("true", true)
	if ch == "f":
		return _literal("false", false)
	if ch == "n":
		return _literal("null", null)
	if ch == "-" or (ch.unicode_at(0) >= 48 and ch.unicode_at(0) <= 57):
		return _parse_number()
	_fail("unexpected character")
	return null


func _literal(word: String, value: Variant) -> Variant:
	if _text.substr(_at, word.length()) != word:
		_fail("bad literal")
		return null
	_at += word.length()
	return value


func _parse_object(depth: int) -> Variant:
	_at += 1
	_skip_ws()
	var result: Dictionary = {}
	if _peek() == "}":
		_at += 1
		return result
	while true:
		_skip_ws()
		if _peek() != "\"":
			_fail("object key must be a string")
			return null
		var key: String = _parse_string()
		if _error != "":
			return null
		_skip_ws()
		if _peek() != ":":
			_fail("expected ':' after object key")
			return null
		_at += 1
		_skip_ws()
		var value: Variant = _parse_value(depth + 1)
		if _error != "":
			return null
		if result.has(key):
			_fail("duplicate object key")
			return null
		result[key] = value
		_skip_ws()
		var ch := _peek()
		if ch == ",":
			_at += 1
			continue
		if ch == "}":
			_at += 1
			return result
		_fail("expected ',' or '}' in object")
		return null
	return result


func _parse_array(depth: int) -> Variant:
	_at += 1
	_skip_ws()
	var result: Array = []
	if _peek() == "]":
		_at += 1
		return result
	while true:
		_skip_ws()
		var value: Variant = _parse_value(depth + 1)
		if _error != "":
			return null
		result.append(value)
		_skip_ws()
		var ch := _peek()
		if ch == ",":
			_at += 1
			continue
		if ch == "]":
			_at += 1
			return result
		_fail("expected ',' or ']' in array")
		return null
	return result


func _parse_string() -> String:
	_at += 1
	var out := ""
	while _at < _length:
		var c := _text[_at]
		_at += 1
		if c == "\"":
			return out
		if c == "\\":
			if _at >= _length:
				_fail("unterminated escape")
				return ""
			var esc := _text[_at]
			_at += 1
			match esc:
				"\"": out += "\""
				"\\": out += "\\"
				"/": out += "/"
				"b": out += char(8)
				"f": out += char(12)
				"n": out += "\n"
				"r": out += "\r"
				"t": out += "\t"
				"u":
					var cp := _read_hex4()
					if _error != "":
						return ""
					if cp >= 0xD800 and cp <= 0xDBFF:
						if _at + 2 > _length or _text.substr(_at, 2) != "\\u":
							_fail("unpaired high surrogate")
							return ""
						_at += 2
						var low := _read_hex4()
						if _error != "":
							return ""
						if low < 0xDC00 or low > 0xDFFF:
							_fail("bad surrogate pair")
							return ""
						cp = 0x10000 + ((cp - 0xD800) << 10) + (low - 0xDC00)
					elif cp >= 0xDC00 and cp <= 0xDFFF:
						_fail("unpaired low surrogate")
						return ""
					out += String.chr(cp)
				_:
					_fail("invalid escape")
					return ""
			continue
		if c.unicode_at(0) < 0x20:
			_fail("raw control character in string")
			return ""
		out += c
	_fail("unterminated string")
	return ""


func _read_hex4() -> int:
	if _at + 4 > _length:
		_fail("short unicode escape")
		return 0
	var digits := _text.substr(_at, 4)
	_at += 4
	var value := 0
	for i in range(4):
		var pos := "0123456789abcdef".find(digits[i].to_lower())
		if pos < 0:
			_fail("bad unicode escape")
			return 0
		value = value * 16 + pos
	return value


func _parse_number() -> Variant:
	var start := _at
	if _peek() == "-":
		_at += 1
		if _at >= _length:
			_fail("bare minus")
			return null
	var ch := _peek()
	if ch == "0":
		_at += 1
		if _at < _length and _text[_at].unicode_at(0) >= 48 and _text[_at].unicode_at(0) <= 57:
			_fail("leading zero in number")
			return null
	elif ch.unicode_at(0) >= 49 and ch.unicode_at(0) <= 57:
		while _at < _length and _text[_at].unicode_at(0) >= 48 and _text[_at].unicode_at(0) <= 57:
			_at += 1
	else:
		_fail("bad number")
		return null
	if _peek() == ".":
		_at += 1
		if _at >= _length or _text[_at].unicode_at(0) < 48 or _text[_at].unicode_at(0) > 57:
			_fail("missing fraction digits")
			return null
		while _at < _length and _text[_at].unicode_at(0) >= 48 and _text[_at].unicode_at(0) <= 57:
			_at += 1
	if _peek() == "e" or _peek() == "E":
		_at += 1
		if _peek() == "+" or _peek() == "-":
			_at += 1
		if _at >= _length or _text[_at].unicode_at(0) < 48 or _text[_at].unicode_at(0) > 57:
			_fail("missing exponent digits")
			return null
		while _at < _length and _text[_at].unicode_at(0) >= 48 and _text[_at].unicode_at(0) <= 57:
			_at += 1
	var lexeme := _text.substr(start, _at - start)
	var value := lexeme.to_float()
	if not is_finite(value):
		_fail("number is not finite")
		return null
	return value
