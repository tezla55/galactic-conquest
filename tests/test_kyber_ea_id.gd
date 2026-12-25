extends TestCase


func test_parses_a_real_captured_authentication_line() -> void:
	var line := "[2026-09-11 07:36:17.002] [KYBER] [info] [Server] DrTezla (2755533100) successfully authenticated"
	var d := KyberEaId._parse_line(line)
	check(bool(d.get("ok", false)), "parses")
	equal(String(d["name"]), "DrTezla")
	equal(int(d["player_id"]), 2755533100)


func test_ignores_the_different_client_side_line() -> void:
	var line := "[2026-09-11 07:36:16.715] [KYBER] [info] [Client] Joining server authenticated as 827489137 DrTezla 0"
	check(not bool(KyberEaId._parse_line(line).get("ok", false)), "not this line shape")


func test_rejects_unrelated_lines() -> void:
	check(not bool(KyberEaId._parse_line("").get("ok", false)), "empty")
	check(not bool(KyberEaId._parse_line("[info] [Server] something else entirely").get("ok", false)), "wrong suffix")
	check(not bool(KyberEaId._parse_line("[info] [Server] NoParens successfully authenticated").get("ok", false)), "no id at all")
	check(not bool(KyberEaId._parse_line("[info] [Server] Name (notanumber) successfully authenticated").get("ok", false)), "non-numeric id")


func test_find_own_identity_handles_a_missing_log_gracefully() -> void:
	var d := KyberEaId.find_own_identity("res://this/path/does/not/exist.log")
	check(not bool(d.get("ok", false)), "no crash, just not found")


func test_find_own_identity_reads_the_last_occurrence_from_a_real_looking_file() -> void:
	var tmp := "user://_test_kyber_ea_id.log"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	f.store_line("[2026-09-11 07:00:00.000] [KYBER] [info] [Server] FirstPlayer (111) successfully authenticated")
	f.store_line("some unrelated line")
	f.store_line("[2026-09-11 08:00:00.000] [KYBER] [info] [Server] SecondPlayer (222) successfully authenticated")
	f.close()
	var d := KyberEaId.find_own_identity(ProjectSettings.globalize_path(tmp))
	check(bool(d.get("ok", false)), "found one")
	equal(String(d.get("name", "")), "SecondPlayer", "the LAST occurrence wins, same convention as discover_port()")
	equal(int(d.get("player_id", -1)), 222)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))


func test_find_identities_since_returns_distinct_ids_in_first_seen_order() -> void:
	var tmp := "user://_test_kyber_ea_id_2.log"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	f.store_line("[t] [KYBER] [info] [Server] Stale (999) successfully authenticated")
	var offset_marker := f.get_position()
	f.store_line("[t] [KYBER] [info] [Server] Host (111) successfully authenticated")
	f.store_line("some unrelated line")
	f.store_line("[t] [KYBER] [info] [Server] Host (111) successfully authenticated")
	f.store_line("[t] [KYBER] [info] [Server] Friend (222) successfully authenticated")
	f.close()
	var path := ProjectSettings.globalize_path(tmp)
	var found := KyberEaId.find_identities_since(path, offset_marker)
	equal(found.size(), 2, "the stale pre-offset entry is excluded, the duplicate reconnect is deduped")
	equal(String(found[0]["name"]), "Host", "first-seen-since-offset order — host hosts before a friend can join")
	equal(String(found[1]["name"]), "Friend")
	DirAccess.remove_absolute(path)


func test_find_identities_since_empty_when_nothing_new() -> void:
	var tmp := "user://_test_kyber_ea_id_3.log"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	f.store_line("[t] [KYBER] [info] [Server] Host (111) successfully authenticated")
	f.close()
	var path := ProjectSettings.globalize_path(tmp)
	var end_offset := KyberEaId.current_log_length(path)
	f = FileAccess.open(tmp, FileAccess.READ_WRITE)
	f.seek_end()
	f.store_line("more stuff after the recorded offset, but no new authentication")
	f.close()
	check(KyberEaId.find_identities_since(path, end_offset).is_empty(), "nothing new since the recorded offset")
	DirAccess.remove_absolute(path)


func test_current_log_length_of_a_missing_file_is_zero() -> void:
	equal(KyberEaId.current_log_length("res://this/path/does/not/exist.log"), 0)
