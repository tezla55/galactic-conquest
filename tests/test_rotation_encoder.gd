extends TestCase


func _entries() -> Array:
	return [
		{"mode": "CapitalSupremacy", "map": "S5_1/Levels/MP/Kamino_01/Kamino_01"},
		{"mode": "HeroesVersusVillains", "map": "S5_1/Levels/MP/Geonosis_01/Geonosis_01"},
	]


func test_encode_produces_base64_of_mode_semicolon_map_lines() -> void:
	var b64 := RotationEncoder.encode(_entries())
	var text := Marshalls.base64_to_utf8(b64)
	equal(text, "CapitalSupremacy;S5_1/Levels/MP/Kamino_01/Kamino_01\n"
		+ "HeroesVersusVillains;S5_1/Levels/MP/Geonosis_01/Geonosis_01",
		"newline-delimited mode;map, no JSON")


func test_single_entry_has_no_trailing_newline() -> void:
	var text := Marshalls.base64_to_utf8(RotationEncoder.encode([_entries()[0]]))
	equal(text, "CapitalSupremacy;S5_1/Levels/MP/Kamino_01/Kamino_01")


func test_decode_round_trips_encode() -> void:
	var round_tripped := RotationEncoder.decode(RotationEncoder.encode(_entries()))
	equal(round_tripped, _entries())


func test_decode_skips_comments_and_blank_lines() -> void:
	var raw := "# a comment\n\nCapitalSupremacy;a/b\n   \n# another\nGalacticAssault;c/d\n"
	var decoded := RotationEncoder.decode(Marshalls.utf8_to_base64(raw))
	equal(decoded, [
		{"mode": "CapitalSupremacy", "map": "a/b"},
		{"mode": "GalacticAssault", "map": "c/d"},
	], "mirrors KYBER's own parser")


func test_decode_keeps_only_the_first_semicolon_as_separator() -> void:
	var decoded := RotationEncoder.decode(Marshalls.utf8_to_base64("Mode;path/with;semicolon"))
	equal(decoded, [{"mode": "Mode", "map": "path/with;semicolon"}])


func test_from_catalog_reads_frostbite_fields_and_skips_unresolved() -> void:
	var catalog := {
		"maps": [
			{"key": "kamino_cs", "frostbite_mode": "CapitalSupremacy", "level_path": "a/kamino"},
			{"key": "no_strings", "frostbite_mode": "", "level_path": ""},
		],
	}
	var text := Marshalls.base64_to_utf8(
		RotationEncoder.from_catalog(catalog, ["kamino_cs", "no_strings", "missing_key"])
	)
	equal(text, "CapitalSupremacy;a/kamino", "only the fully-specified entry survives")


func test_sample_fixture_is_in_the_documented_format() -> void:
	var f := FileAccess.open("res://tests/fixtures/map_rotation.txt", FileAccess.READ)
	not_null(f, "map_rotation.txt fixture exists")
	if f == null:
		return
	var body := f.get_as_text()
	f.close()
	var decoded := RotationEncoder.decode(Marshalls.utf8_to_base64(body))
	check(decoded.size() == 5, "five sample rotation entries")
	for entry in decoded:
		check(not String(entry["mode"]).is_empty(), "each line has a mode")
		check(String(entry["map"]).contains("/"), "each line has a level path")
