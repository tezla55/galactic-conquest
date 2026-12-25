extends TestCase


func test_status_has_every_key_and_never_throws() -> void:
	var s := KyberModCheck.status()
	for key in ["on_windows", "mods_dir", "ioi_fbmod", "ioi_present",
			"hosting_readable", "hosting_collection", "hosting_has_mods", "hosting_has_ioi", "nexus_url"]:
		check(s.has(key), "status() reports '%s'" % key)
	check(s["ioi_fbmod"] is Array, "ioi_fbmod is a list")
	check(bool(s["ioi_present"]) == not (s["ioi_fbmod"] as Array).is_empty(),
		"ioi_present tracks the match list")
	check(String(s["nexus_url"]).begins_with("https://"), "carries the Nexus link")


func test_uuid_detector() -> void:
	check(KyberModCheck._looks_like_uuid("a99017cf-223b-424e-8d47-27e5f9a09fa7"), "a bare uuid")
	check(KyberModCheck._looks_like_uuid("$a99017cf-223b-424e-8d47-27e5f9a09fa7>"), "framed by hive bytes")
	check(not KyberModCheck._looks_like_uuid("Galactic Conquest"), "a collection title")
	check(not KyberModCheck._looks_like_uuid("IOI - Instant Online Improvements V7.02"), "a mod name")


func test_printable_runs_splits_on_non_ascii() -> void:
	var bytes := PackedByteArray()
	bytes.append_array("Galactic Conquest".to_ascii_buffer())
	bytes.append(0x00)
	bytes.append(0x03)
	bytes.append_array("IOI - Instant Online Improvements V702.fbmod".to_ascii_buffer())
	var runs := KyberModCheck._printable_runs(bytes)
	check(runs.has("Galactic Conquest"), "first run")
	check(runs.size() == 2, "two runs")


func test_fbmod_name_matching() -> void:
	check(KyberModCheck._name_is_ioi("IOI-V5.9.7.fbmod"), "the shipped IOI filename")
	check(KyberModCheck._name_is_ioi("Instant Online Improvements.fbmod"), "the long name")
	check(not KyberModCheck._name_is_ioi("HvV 1v1 Mode v1.0-beta2a.fbmod"), "an unrelated mod")
	check(not KyberModCheck._name_is_ioi("BF+ AI Enhanced.fbmod"), "a different AI mod")


func test_printable_run_reads_a_string_after_an_offset() -> void:
	var bytes := PackedByteArray()
	bytes.append_array("hostingCollection".to_ascii_buffer())
	bytes.append(0x00)
	bytes.append(0x11)
	bytes.append_array("Galactic Conquest".to_ascii_buffer())
	bytes.append(0x00)
	var run := KyberModCheck._printable_run(bytes, "hostingCollection".length())
	equal(run, "Galactic Conquest", "skips the framing bytes, stops at the next null")


func test_fbmod_matches_returns_a_typed_string_array() -> void:
	var hits := KyberModCheck.fbmod_matches()
	check(hits is Array, "always a list, even with no Mods folder")


func test_hosting_collection_degrades_cleanly() -> void:
	var h := KyberModCheck.hosting_collection()
	check(h.has("readable") and h.has("name") and h.has("has_ioi"), "shape is stable")
	check(h["name"] is String, "name is always a string")
	check(h["has_ioi"] is bool, "has_ioi is always a bool")
