extends TestCase


const TARGET := "S7/Levels/Kashyyyk_02/Kashyyyk_02"

const LOAD_LINE := "[2026-09-09 12:19:44.315] [KYBER] [info] [Server] Loading level 'S7/Levels/Kashyyyk_02/Kashyyyk_02' with mode 'Mode1'"
const OUTRO_INFO := "[2026-09-09 12:46:34.236] [KYBER] [info] [ModLoader] Loading bundle S7/Levels/Kashyyyk_02/Outro_Team2 (2083053480) into compartment 12"
const OUTRO_DEBUG := "[2026-09-09 12:46:34.207] [KYBER] [debug] Loading bundle S7/Levels/Kashyyyk_02/Outro_Team2"
const VICTORY_DEBUG := "[2026-09-09 12:46:34.285] [KYBER] [debug] [PrintDebugText] In_VictoryDeclarationTeam2Won has been initiated!"
const START_OUTRO := "[2026-09-09 12:46:39.294] [KYBER] [debug] [PrintDebugText] In_StartOutroTeam2 has been initiated!"
const GAME_ENDED := "[2026-09-09 12:47:04.658] [KYBER] [info] [Server] Game ended, moving to next level"
const ROTATION_ADVANCE := "[2026-09-09 12:47:04.658] [KYBER] [info] [Server] Loading level 'S6_2/Geonosis_02/Levels/Geonosis_02/Geonosis_02' with mode 'Mode1'"

const VENATOR_INFO := "[2026-09-09 12:33:37.373] [KYBER] [info] [ModLoader] Loading bundle S7/Levels/Kashyyyk_02/Venator (3954109950) into compartment 12"
const VENATOR_ROOM_DEBUG := "[2026-09-09 12:33:39.598] [KYBER] [debug] Loading bundle S7/Levels/Kashyyyk_02/Venator_ReactorCore"


func _fed(w: KyberMatchWatch, lines: Array) -> int:
	var last := 0
	for line in lines:
		var r := w.feed(line)
		if r != 0:
			last = r
	return last


func test_reads_the_winner_from_the_outro_bundle_at_default_log_level() -> void:
	var w := KyberMatchWatch.new()
	w.arm(TARGET)
	equal(_fed(w, [LOAD_LINE, OUTRO_INFO]), 2, "Outro_Team2 -> team 2 won")


func test_the_winner_is_reported_without_waiting_for_game_ended() -> void:
	var w := KyberMatchWatch.new()
	w.arm(TARGET)
	w.feed(LOAD_LINE)
	equal(w.feed(OUTRO_INFO), 2, "reported the instant the outro loads")
	equal(w.state, KyberMatchWatch.State.DONE)


func test_load_confirmed_fires_once_on_a_real_server_level_load() -> void:
	var w := KyberMatchWatch.new()
	w.arm(TARGET)
	equal(w.feed(LOAD_LINE), 0)
	equal(w.take_load_confirmed(), false, "the LoadLevel echo alone doesn't confirm")
	w.feed("[2026-09-09 16:39:46.475] [KYBER] [info] [Server] Level loaded, executing startup commands")
	equal(w.take_load_confirmed(), true, "a real server level load confirms")
	equal(w.take_load_confirmed(), false, "consumed — fires once")
	w.feed("[..] [info] [Server] Server level loaded")
	equal(w.take_load_confirmed(), false, "already confirmed this match")


func test_load_confirmed_needs_our_level_first() -> void:
	var w := KyberMatchWatch.new()
	w.arm(TARGET)
	w.feed("[..] [info] [Server] Server level loaded")
	equal(w.take_load_confirmed(), false)


func test_debug_victory_line_also_names_the_winner() -> void:
	var w := KyberMatchWatch.new()
	w.arm(TARGET)
	equal(w.feed(LOAD_LINE), 0)
	equal(w.feed(VICTORY_DEBUG), 2, "In_VictoryDeclarationTeam2Won -> team 2")


func test_reports_exactly_once() -> void:
	var w := KyberMatchWatch.new()
	w.arm(TARGET)
	equal(_fed(w, [LOAD_LINE, OUTRO_INFO]), 2, "first report")
	equal(w.feed(GAME_ENDED), 0, "no second report on Game ended")
	equal(w.feed(ROTATION_ADVANCE), 0, "and not on the next level either")


func test_ignores_a_winner_line_before_our_match_loads() -> void:
	var w := KyberMatchWatch.new()
	w.arm(TARGET)
	var stale_outro := "[2026-09-09 11:52:24.645] [KYBER] [info] [ModLoader] Loading bundle S7/Levels/Kashyyyk_02/Outro_Team1 (1) into compartment 12"
	equal(_fed(w, [stale_outro, LOAD_LINE, OUTRO_INFO]), 2, "only the winner seen after our load counts")


func test_level_switch_with_no_winner_line_reports_zero() -> void:
	var w := KyberMatchWatch.new()
	w.arm(TARGET)
	equal(_fed(w, [LOAD_LINE, ROTATION_ADVANCE]), 0)
	equal(w.state, KyberMatchWatch.State.DONE, "still transitions to DONE")
	var w2 := KyberMatchWatch.new()
	w2.arm(TARGET)
	equal(_fed(w2, [LOAD_LINE, GAME_ENDED]), 0, "Game ended alone -> 0")


func test_disarm_resets_for_the_next_battle() -> void:
	var w := KyberMatchWatch.new()
	w.arm(TARGET)
	_fed(w, [LOAD_LINE, OUTRO_INFO])
	w.disarm()
	equal(w.state, KyberMatchWatch.State.IDLE)
	equal(w.feed(OUTRO_INFO), 0, "a disarmed watch ignores everything")


func test_start_outro_lines_are_not_winner_lines() -> void:
	equal(KyberMatchWatch.winner_in_line(START_OUTRO), 0)
	equal(KyberMatchWatch.winner_in_line("[WSPrintDebugText] Out_StartOutroTeam1"), 0)


func test_winner_in_line_pulls_the_team_number() -> void:
	equal(KyberMatchWatch.winner_in_line(OUTRO_INFO), 2)
	equal(KyberMatchWatch.winner_in_line("bundle a/b/Outro_Team1 into compartment 4"), 1)
	equal(KyberMatchWatch.winner_in_line(VICTORY_DEBUG), 2)
	equal(KyberMatchWatch.winner_in_line("nothing to see here"), 0)


func test_capital_ship_faction_reads_the_ship_owner() -> void:
	equal(KyberMatchWatch.capital_ship_faction(VENATOR_INFO), Faction.REPUBLIC, "Venator = Republic ship")
	equal(KyberMatchWatch.capital_ship_faction(VENATOR_ROOM_DEBUG), Faction.REPUBLIC, "…_ReactorCore too")
	equal(KyberMatchWatch.capital_ship_faction(
		"[info] [ModLoader] Loading bundle S6_2/Geonosis_02/Levels/Geonosis_02/Dreadnought (1) into compartment 12"),
		Faction.SEPARATIST, "Dreadnought = Separatist ship")
	equal(KyberMatchWatch.capital_ship_faction(LOAD_LINE), &"", "the ground level load is not a ship")
	equal(KyberMatchWatch.capital_ship_faction(OUTRO_INFO), &"", "the outro bundle is not a ship")
	equal(KyberMatchWatch.capital_ship_faction(
		"Loading bundle a/b/VenatorProps_01 into compartment 9"), &"", "a prop bundle isn't the ship sub-level")
	equal(KyberMatchWatch.capital_ship_faction(
		"[2026-10-08 10:41:23.960] [KYBER] [info] [ModLoader] Loading bundle S9/Jakku_02/MC85 (2254098513) into compartment 14"),
		Faction.RESISTANCE, "MC85 = Resistance ship (Sequel era)")


func test_capital_ship_stream_in_reports_the_boarded_faction_once() -> void:
	var w := KyberMatchWatch.new()
	w.arm(TARGET)
	equal(w.feed(LOAD_LINE), 0)
	equal(w.take_capital_ship_boarded(), &"", "nothing before the ship loads")
	equal(w.feed(VENATOR_INFO), 0, "the ship line is not a winner report")
	equal(w.take_capital_ship_boarded(), Faction.REPUBLIC, "Republic ship boarded → Republic lost the ground phase")
	equal(w.take_capital_ship_boarded(), &"", "reported once only")
	equal(w.feed(VENATOR_ROOM_DEBUG), 0)
	equal(w.take_capital_ship_boarded(), &"", "later ship-room bundles don't re-fire")
	equal(w.feed(OUTRO_INFO), 2)


func test_defenders_holding_the_ship_is_reported_once() -> void:
	var line := FileAccess.get_file_as_string("res://tests/fixtures/kyber_boarding_failed.txt").strip_edges()
	var w := KyberMatchWatch.new()
	w.arm(TARGET)
	equal(w.feed(LOAD_LINE), 0)
	equal(w.feed(line), 0)
	equal(w.take_boarding_failed(), &"", "nothing before a ship has streamed in")
	w.feed(VENATOR_INFO)
	equal(w.feed(line), 0, "not a winner line")
	equal(w.take_boarding_failed(), Faction.REPUBLIC, "the Republic ship was being boarded")
	equal(w.take_boarding_failed(), &"", "reported once only")


func test_lane_battle_ignores_the_capital_ship_stream_in() -> void:
	var w := KyberMatchWatch.new()
	w.arm(TARGET, false)
	equal(w.feed(LOAD_LINE), 0)
	equal(w.feed(VENATOR_INFO), 0, "the ship bundle is just the map loading")
	equal(w.take_capital_ship_boarded(), &"", "no groundwin signal for a lane battle")
	equal(w.feed(OUTRO_INFO), 2, "the winner still comes through normally")


func test_capital_ship_line_before_our_match_loads_is_ignored() -> void:
	var w := KyberMatchWatch.new()
	w.arm(TARGET)
	equal(w.feed(VENATOR_INFO), 0, "still WAIT_LOAD — a stale ship bundle from a prior match")
	equal(w.take_capital_ship_boarded(), &"", "not counted")


func test_disarm_clears_the_ship_signal() -> void:
	var w := KyberMatchWatch.new()
	w.arm(TARGET)
	_fed(w, [LOAD_LINE, VENATOR_INFO])
	w.disarm()
	equal(w.take_capital_ship_boarded(), &"", "disarm drops a pending ship signal")


func test_a_debug_session_is_recognised_as_declaring_its_winners() -> void:
	var w := KyberMatchWatch.new()
	w.arm(TARGET)
	w.feed(LOAD_LINE)
	check(not w.declares_winners(), "info-level log: nothing promises a declaration")
	w.feed("[2026-11-27 11:16:39.181] [KYBER] [debug] [PrintDebugText] In_StartGameMode has been initiated!")
	check(w.declares_winners(), "a debug match-start line means the victory line will be logged too")
	equal(w.feed(VICTORY_DEBUG), 2, "and the declaration is the winner")
	w.arm(TARGET)
	check(not w.declares_winners(), "re-arming starts over")


func test_only_a_blast_kill_tally_waits_for_the_declaration() -> void:
	var tally := {"winner_team": 1, "reason": "blast kills 100-92"}
	check(KyberMatchWatch.should_hold_for_declaration(tally, true), "debug session: wait for the game")
	check(not KyberMatchWatch.should_hold_for_declaration(tally, false), "no debug lines: use the tally")
	check(not KyberMatchWatch.should_hold_for_declaration({"winner_team": 2, "reason": "forced"}, true), "only the tally waits")
	check(not KyberMatchWatch.should_hold_for_declaration({"winner_team": 0}, true), "an undetermined result is not held")


func test_log_reader_keeps_the_failure_cutscene_line() -> void:
	var line := FileAccess.get_file_as_string("res://tests/fixtures/kyber_boarding_failed.txt").strip_edges()
	check(KyberLogReader.keeps(line), "the reader must not drop the cutscene line the watcher needs")


func test_log_reader_starts_near_the_end_of_a_huge_log() -> void:
	equal(KyberLogReader.first_offset(100), 0, "a short log is read whole")
	equal(KyberLogReader.first_offset(87_000_000), 87_000_000 - KyberLogReader.FIRST_READ_TAIL, "only the tail of a huge log")


func test_a_level_the_server_was_already_on_is_followed_once_the_plugin_confirms_it() -> void:
	var line := FileAccess.get_file_as_string("res://tests/fixtures/kyber_boarding_failed.txt").strip_edges()
	var w := KyberMatchWatch.new()
	w.arm(TARGET)
	w.feed(VENATOR_INFO)
	equal(w.take_capital_ship_boarded(), &"", "not following yet: the ship line is ignored")
	w.confirm_live("some/other/level")
	w.feed(VENATOR_INFO)
	equal(w.take_capital_ship_boarded(), &"", "a different level's confirmation changes nothing")
	w.confirm_live(TARGET)
	w.feed(VENATOR_INFO)
	equal(w.take_capital_ship_boarded(), Faction.REPUBLIC, "now the ship is seen")
	w.feed(line)
	equal(w.take_boarding_failed(), Faction.REPUBLIC, "and the failed-boarding line is read")
	equal(w.feed(OUTRO_INFO), 2, "and the winner")


func test_the_games_core_stage_line_is_reported_once_after_the_ship_streams_in() -> void:
	var line := FileAccess.get_file_as_string("res://tests/fixtures/kyber_core_stage.txt").strip_edges()
	check(KyberLogReader.keeps(line), "the reader must keep the core-stage line")
	var w := KyberMatchWatch.new()
	w.arm(TARGET)
	w.feed(LOAD_LINE)
	w.feed(line)
	check(not w.take_core_stage(), "no ship yet: the line means nothing")
	w.feed(VENATOR_INFO)
	w.feed(line)
	check(w.take_core_stage(), "the core stage is reported")
	check(not w.take_core_stage(), "once only")


func test_the_first_order_star_destroyer_streaming_in_is_a_boarded_ship() -> void:
	var ship := "[2026-12-24 13:42:27.247] [KYBER] [info] [ModLoader] Loading bundle S9/Jakku_02/FOSD (2253646604) into compartment 14"
	var room := "[2026-12-24 13:42:28.100] [KYBER] [debug] Loading bundle S9/Jakku_02/FOSD_ControlRoom"
	equal(KyberMatchWatch.capital_ship_faction(ship), Faction.FIRST_ORDER)
	equal(KyberMatchWatch.capital_ship_faction(room), Faction.FIRST_ORDER)
	check(KyberLogReader.keeps(ship), "the reader must keep the FOSD line")
	equal(KyberMatchWatch.capital_ship_faction("Loading bundle S9_3/COOP_NT_FOSD/COOP_NT_FOSD"), &"", "the lane co-op's own level is not a ship phase")
	var w := KyberMatchWatch.new()
	w.arm("S9/Jakku_02/Jakku_02")
	w.feed("[2026-12-24 13:26:00.126] [KYBER] [info] [Server] Loading level 'S9/Jakku_02/Jakku_02' with mode 'Mode1'")
	w.feed(ship)
	equal(w.take_capital_ship_boarded(), Faction.FIRST_ORDER)
	w.feed("[2026-12-24 13:52:12.630] [KYBER] [debug] [Source/Entity/Overrides/PrintDebugTextEntity.cpp:34] [PrintDebugText] BXL Ground Phase Restart Triggered")
	equal(w.take_boarding_failed(), Faction.FIRST_ORDER, "the failed-boarding line is read at the cutscene start")
