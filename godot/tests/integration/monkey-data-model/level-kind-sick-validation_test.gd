extends GdUnitTestSuite
## Story 008 — level kind and sick whitelist validation (D10/D11, Integration).
## GDD: design/gdd/monkey-data-model.md (TR-monkey-data-004, TR-monkey-data-019).
## ADR-0004: D10/D11 are parse-time errors; a failed ParseResult carries no level.

const LEVEL_ID := "level-d10-d11-fixture"


func _base_level(index: int, pool: Array) -> Dictionary:
	# Minimal valid water level (same geometry band as slice level 01).
	return {
		"schema_version": 1,
		"id": LEVEL_ID,
		"act": 1,
		"index": index,
		"title": "D10/D11 fixture",
		"teaches": [],
		"branches": [
			{"id": "br1", "pos": [1, 7], "angle": -90, "length": 2, "grip": 0, "anchor": "hand"},
		],
		"pool": pool,
		"moon_type": "water",
		"moon_pos": [1, 2.5],
		"moon_radius": 0.45,
		"water_y": 1.2,
		"wind": 0,
		"env": {},
		"tutorial": null,
		"par": 1,
		"optimal": 1,
	}


func _bytes(index: int, pool: Array) -> PackedByteArray:
	return JSON.stringify(_base_level(index, pool)).to_utf8_buffer()


func _parse(index: int, pool: Array) -> Dictionary:
	return LevelJson.parse(_bytes(index, pool), MonkeyCatalog.kind_db())


func test_sick_non_normal_kind_fails_with_d11_and_context() -> void:
	# AC1 — sick:true on kind != normal -> FAIL naming level.index, piece.id and the reason.
	var result := _parse(4, [
		{"id": "fat-sick", "kind": "fat", "sick": true, "decoy": false},
	])
	assert_bool(result.ok).is_false()
	var issues: Array = result.issues
	assert_array(issues).has_size(1)
	var issue: Dictionary = issues[0]
	assert_str(String(issue.code)).is_equal("D11")
	assert_str(String(issue.level_id)).is_equal(LEVEL_ID)
	assert_str(String(issue.field)).is_equal("pool[0].sick")
	var message := String(issue.message)
	assert_str(message).contains("level.index=4")
	assert_str(message).contains("piece.id=fat-sick")
	assert_str(message).contains("首版只允许 normal 病态")
	# No half-built level is handed back.
	assert_dict(result.level).is_empty()


func test_sick_non_normal_kind_fails_for_every_non_normal_kind() -> void:
	# AC1 — the whitelist is only normal; all five other kinds are rejected with D11.
	for kind_id in ["longtail", "fat", "baby", "twintail", "spring"]:
		var result := _parse(2, [
			{"id": "piece-" + kind_id, "kind": kind_id, "sick": true, "decoy": false},
		])
		assert_bool(result.ok).is_false()
		var issue: Dictionary = result.issues[0]
		assert_str(String(issue.code)).is_equal("D11")
		assert_str(String(issue.message)).contains("piece.id=piece-" + kind_id)


func test_unknown_kind_fails_with_d10_and_aborts_load() -> void:
	# AC2 — unknown kind -> FAIL naming piece.id; load aborts and no default kind is used.
	var result := _parse(7, [
		{"id": "ghost-piece", "kind": "howler", "sick": false, "decoy": false},
	])
	assert_bool(result.ok).is_false()
	var issues: Array = result.issues
	assert_array(issues).has_size(1)
	var issue: Dictionary = issues[0]
	assert_str(String(issue.code)).is_equal("D10")
	assert_str(String(issue.level_id)).is_equal(LEVEL_ID)
	assert_str(String(issue.field)).is_equal("pool[0].kind")
	var message := String(issue.message)
	assert_str(message).contains("piece.id=ghost-piece")
	assert_str(message).contains("level.index=7")
	assert_str(message).contains("howler")
	# Aborted load: empty level, no pool entry with a substituted default kind.
	assert_dict(result.level).is_empty()
	assert_bool(result.level.has("pool")).is_false()


func test_unknown_kind_without_id_reports_generated_piece_id() -> void:
	# AC2 — even when pool[].id is omitted, D10 still points at the generated piece id.
	var result := _parse(1, [
		{"kind": "howler", "sick": false, "decoy": false},
	])
	assert_bool(result.ok).is_false()
	var issue: Dictionary = result.issues[0]
	assert_str(String(issue.code)).is_equal("D10")
	assert_str(String(issue.message)).contains("piece.id=howler#1")
	assert_dict(result.level).is_empty()


func test_kind_lookup_uses_supplied_kind_db() -> void:
	# AC2 — kind_db is the authority: a kind absent from the supplied table is D10,
	# even when the catalog has it; the same bytes pass with the full catalog table.
	var bytes := _bytes(1, [
		{"id": "fat-ok", "kind": "fat", "sick": false, "decoy": false},
	])
	var partial: Dictionary[StringName, MonkeyKind] = {}
	var normal: MonkeyKind = MonkeyCatalog.get_kind("normal")
	assert_object(normal).is_not_null()
	partial[&"normal"] = normal
	var rejected := LevelJson.parse(bytes, partial)
	assert_bool(rejected.ok).is_false()
	assert_str(String(rejected.issues[0].code)).is_equal("D10")
	assert_str(String(rejected.issues[0].message)).contains("piece.id=fat-ok")
	var accepted := LevelJson.parse(bytes, MonkeyCatalog.kind_db())
	assert_bool(accepted.ok).is_true()


func test_sick_and_decoy_on_normal_is_valid() -> void:
	# AC3 — sick AND decoy on kind normal is legal (GDD Q6); D11 must not reject it.
	var result := _parse(9, [
		{"id": "sick-decoy", "kind": "normal", "sick": true, "decoy": true},
	])
	assert_bool(result.ok).is_true()
	assert_array(result.issues).is_empty()
	var piece: Dictionary = result.level.pool[0]
	assert_str(String(piece.kind)).is_equal("normal")
	assert_bool(piece.sick).is_true()
	assert_bool(piece.decoy).is_true()


func test_sick_only_on_normal_is_valid() -> void:
	# AC3 — sick:true without decoy on normal also passes.
	var result := _parse(9, [
		{"id": "sick-only", "kind": "normal", "sick": true, "decoy": false},
	])
	assert_bool(result.ok).is_true()
	assert_array(result.issues).is_empty()
	var piece: Dictionary = result.level.pool[0]
	assert_bool(piece.sick).is_true()
	assert_bool(piece.decoy).is_false()


func test_healthy_non_normal_kind_is_valid() -> void:
	# Guard: D11 is about sick pieces only; healthy non-normal pieces still parse.
	var result := _parse(1, [
		{"id": "fat-healthy", "kind": "fat", "sick": false, "decoy": false},
	])
	assert_bool(result.ok).is_true()
	assert_array(result.issues).is_empty()
	assert_str(String(result.level.pool[0].kind)).is_equal("fat")
