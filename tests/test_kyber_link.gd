extends TestCase


func test_compose_load_is_a_plain_command_line() -> void:
	equal(
		KyberLink.compose_load("S7_1/Levels/Kamino_03/Kamino_03", "Mode1"),
		"load S7_1/Levels/Kamino_03/Kamino_03 Mode1"
	)
	equal(
		KyberLink.compose_load("a/b", "Mode1", 22, 30, 2.5, 2.0),
		"load a/b Mode1 22 30 2.5 2.0",
		"per-team bots and per-team aim appended when given"
	)
	equal(
		KyberLink.compose_load("a/b", "Mode1", 22, 30, 2.5, 2.0, 300, 150),
		"load a/b Mode1 22 30 2.5 2.0 300 150 0 0",
		"BP grants appended, plus 0 0 = no time cap once BP is present"
	)
	equal(
		KyberLink.compose_load("a/b", "Mode1", 22, 30, 2.5, 2.0, 300, 150, 360, 40),
		"load a/b Mode1 22 30 2.5 2.0 300 150 360 40",
		"Supremacy time cap + kill margin"
	)
	equal(KyberLink.compose_load("a/b", "Mode1", 0, 0, 2.5, 2.0), "load a/b Mode1",
		"no bots -> nothing appended")


func test_compose_end() -> void:
	equal(KyberLink.compose_end(), "end")
	equal(KyberLink.compose_end(2), "end 2")
	check(not KyberLink.new().end_match(), "refused while offline")


func test_compose_stop_eor_is_an_explicit_per_battle_flag() -> void:
	equal(KyberLink.compose_stop_eor(true), "stopeor 1",
		"capital-ship Supremacy suppresses the natural EOR")
	equal(KyberLink.compose_stop_eor(false), "stopeor 0",
		"everything else (GCW Supremacy included) runs it")


func test_a_duplicate_result_seq_is_dropped() -> void:
	var link := KyberLink.new()
	link._ingest('{"type":"gc_result","seq":1,"winner_team":1}\n')
	link._ingest('{"type":"gc_result","seq":1,"winner_team":2}\n')
	equal(int(link.take_result().get("winner_team", -1)), 1, "first wins")
	equal(link.take_result(), {}, "the duplicate never queued")
	link._ingest('{"type":"gc_result","seq":2,"winner_team":2}\n')
	equal(int(link.take_result().get("winner_team", -1)), 2, "a newer seq still comes through")


func test_hello_resets_the_seq_so_a_new_kyber_session_is_not_dropped() -> void:
	var link := KyberLink.new()
	link._ingest('{"type":"gc_result","seq":3,"winner_team":1}\n')
	link.take_result()
	link._ingest('{"type":"hello"}\n{"type":"gc_result","seq":1,"winner_team":2}\n')
	equal(int(link.take_result().get("winner_team", -1)), 2, "the new session's first result comes through")


func test_ingest_splits_lines_and_queues_results_fifo() -> void:
	var link := KyberLink.new()
	link._ingest('{"type":"hello"}\n{"type":"gc_result","winner_team":1}\n{"type":"gc_result","winner_team":2}\n')
	equal(int(link.take_result().get("winner_team", -1)), 1, "first result out first")
	equal(int(link.take_result().get("winner_team", -1)), 2)
	equal(link.take_result(), {}, "empty once drained")


func test_ingest_buffers_a_partial_line() -> void:
	var link := KyberLink.new()
	link._ingest('{"type":"gc_res')
	equal(link.take_result(), {}, "nothing while the line is incomplete")
	link._ingest('ult","winner_team":1}\n')
	equal(int(link.take_result().get("winner_team", -1)), 1)


func test_a_bad_line_is_dropped_not_fatal() -> void:
	var link := KyberLink.new()
	link._ingest("garbage not json\n")
	link._ingest('{"type":"level","map":"S7_1/x","mode":"Mode1"}\n')
	equal(String(link.last_level.get("map", "")), "S7_1/x", "kept processing after the bad line")


func test_level_message_updates_last_level() -> void:
	var link := KyberLink.new()
	link._ingest('{"type":"level","map":"a/b","mode":"Mode1"}\n')
	equal(String(link.last_level.get("mode", "")), "Mode1")


func test_send_is_refused_while_offline() -> void:
	var link := KyberLink.new()
	check(not link.send_line("load a b"), "no send until ONLINE")
	check(not link.load_level("a/b", "Mode1"), "load_level also refused")


func test_load_ack_and_load_failed_go_to_the_event_queue_not_results() -> void:
	var link := KyberLink.new()
	link._ingest('{"type":"load_ack","running":false,"level":"a/b","mode":"Mode9"}\n')
	link._ingest('{"type":"load_failed","code":"instant_action","reason":"no match"}\n')
	equal(link.take_result(), {}, "control messages are not results")
	var e1 := link.take_event()
	equal(String(e1.get("type", "")), "load_ack")
	equal(bool(e1.get("running", true)), false, "running flag preserved")
	var e2 := link.take_event()
	equal(String(e2.get("type", "")), "load_failed")
	equal(String(e2.get("code", "")), "instant_action", "code preserved for the IA branch")
	equal(link.take_event(), {}, "event queue drains")


func test_clear_level_forgets_the_last_level() -> void:
	var link := KyberLink.new()
	link._ingest('{"type":"level","map":"a/b","mode":"Mode1"}\n')
	link.clear_level()
	equal(link.last_level, {}, "so a stale map can't look like the new battle loading")
	link._ingest('{"type":"level","map":"c/d","mode":"Mode9"}\n')
	equal(String(link.last_level.get("map", "")), "c/d", "still tracks the next one")


func test_a_failed_boarding_is_read_once() -> void:
	var link := KyberLink.new()
	link._ingest('{"type":"ship_failed","attacker_team":2}\n')
	equal(link.take_ship_failed(), 2, "the team that was thrown back")
	equal(link.take_ship_failed(), 0, "cleared")
	equal(link.take_result(), {}, "not a match result by itself")


func test_compose_herogate() -> void:
	equal(KyberLink.compose_herogate({}), "herogate off", "nothing restricted -> off")
	equal(KyberLink.compose_herogate({1: [] as Array[String], 2: [] as Array[String]}), "herogate none none")
	equal(KyberLink.compose_herogate({1: ["kit_hero_luke", "Kit_Hero_Yoda", "kit_hero_luke"]}),
		"herogate kit_hero_luke,kit_hero_yoda all", "lower-cased, de-duplicated, other team unrestricted")
	equal(KyberLink.compose_herogate({2: ["kit_hero_a,b c"]}), "herogate all kit_hero_abc",
		"separators stripped from a fragment")
	check(not KyberLink.new().send_herogate({1: []}), "refused while offline")


func test_herogate_price_gate_line() -> void:
	var allow := {1: ["kit_hero_yoda"], 2: [] as Array[String]}
	equal(KyberLink.compose_herogate_line(allow, true), "herogate kit_hero_yoda none")
	equal(KyberLink.compose_herogate_line(allow, false), "herogate kit_hero_yoda none noprice")
	equal(KyberLink.compose_herogate_line({}, false), "herogate off", "off carries no flag")
	check(not KyberLink.new().send_herogate(allow, true), "refused while offline")


func test_herogate_prices_status_is_kept_and_never_a_result() -> void:
	var link := KyberLink.new()
	link._ingest('{"type":"herogate_prices","status":"locked 15, restored 2"}\n')
	equal(link.hero_price_status, "locked 15, restored 2")
	equal(link.take_result(), {}, "a price status is not a battle result")


func test_herogate_violation_event_is_queued_and_never_a_result() -> void:
	var link := KyberLink.new()
	link._ingest('{"type":"herogate_violation","team":2,"kit":"kit_hero_darthvader","player":"Bot1","is_bot":true,"count":1}\n')
	var v := link.take_hero_violation()
	equal(int(v.get("team", 0)), 2)
	equal(String(v.get("kit", "")), "kit_hero_darthvader")
	equal(link.take_hero_violation(), {}, "drained")
	equal(link.take_result(), {}, "a violation is not a battle result")
