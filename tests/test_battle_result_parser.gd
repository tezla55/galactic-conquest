extends TestCase


func _request() -> Battle.Request:
	var r := Battle.Request.new()
	r.id = Battle.make_request_id(1, &"kamino", &"fleet_1")
	r.planet_id = &"kamino"
	r.attacker = Faction.REPUBLIC
	r.defender = Faction.SEPARATIST
	r.attacker_fleet_id = &"fleet_1"
	r.attacker_strength = 5
	r.defender_strength = 3
	r.turn = 1
	return r


func _payload(winner_team: int, one_score: int, two_score: int) -> String:
	return JSON.stringify({
		"type": "gc_result", "v": 1,
		"map": "a/kamino", "mode": "CapitalSupremacy",
		"teams": {
			"1": {"score": one_score, "kills": 10, "deaths": 8, "players": 20},
			"2": {"score": two_score, "kills": 8, "deaths": 10, "players": 20},
		},
		"winner_team": winner_team, "reason": "score",
	})


func test_sample_fixture_parses_without_inventing_a_result() -> void:
	var f := FileAccess.open("res://tests/fixtures/gc_result_sample.json", FileAccess.READ)
	not_null(f, "sample fixture exists")
	if f == null:
		return
	var payload := f.get_as_text()
	f.close()

	var report := BattleResultParser.parse(payload, _request(), Faction.REPUBLIC)
	is_null(report.result, "GA gave no end-of-round score, so no result — not a guess")
	check(not report.verified, "not verified")
	check(not report.note.is_empty(), "says what was wrong")


func test_team_one_faction_decides_which_side_a_team_win_belongs_to() -> void:
	var rep := BattleResultParser.parse(_payload(1, 2000, 900), _request(), Faction.REPUBLIC)
	equal(rep.result.victor, Faction.REPUBLIC)
	var sep := BattleResultParser.parse(_payload(1, 2000, 900), _request(), Faction.SEPARATIST)
	equal(sep.result.victor, Faction.SEPARATIST, "same team id, other faction convention")


func test_team_two_win_maps_to_the_other_faction() -> void:
	var report := BattleResultParser.parse(_payload(2, 900, 2000), _request(), Faction.REPUBLIC)
	equal(report.result.victor, Faction.SEPARATIST)


func test_no_score_produces_no_result() -> void:
	var report := BattleResultParser.parse(_payload(0, 1500, 1500), _request(), Faction.REPUBLIC)
	is_null(report.result, "no result from an undetermined score")
	check(not report.verified, "not verified")
	check(not report.note.is_empty(), "says what was wrong")


func test_closer_scores_cost_the_winner_more() -> void:
	var blowout := BattleResultParser.parse(_payload(1, 3000, 100), _request(), Faction.REPUBLIC).result
	var squeaker := BattleResultParser.parse(_payload(1, 1600, 1400), _request(), Faction.REPUBLIC).result
	check(squeaker.attacker_losses >= blowout.attacker_losses, "a narrow win bloodies the winner")


func test_score_now_carries_a_small_kill_tally() -> void:
	var report := BattleResultParser.parse(_payload(1, 40, 12), _request(), Faction.REPUBLIC)
	equal(report.result.victor, Faction.REPUBLIC, "team 1 out-killed team 2")
	check(report.result.defender_losses >= 0 and report.result.defender_losses <= 3,
		"loser losses stay in range with a kill-count deficit")
	var tie := BattleResultParser.parse(_payload(0, 20, 20), _request(), Faction.REPUBLIC)
	is_null(tie.result, "an even tally is still winner_team 0 — no result, not a guess")


func test_winner_with_no_score_uses_the_default_loss_split() -> void:
	var payload := JSON.stringify({
		"type": "gc_result", "winner_team": 1, "teams": {}, "source": "kyber_log",
	})
	var atk := BattleResultParser.parse(payload, _request(), Faction.REPUBLIC)
	equal(atk.result.victor, Faction.REPUBLIC, "team 1 won")
	equal(atk.result.attacker_losses, 1, "the winner is bloodied by one")
	equal(atk.result.defender_losses, 2, "the loser sheds half its strength (3 -> 2)")
	check(not atk.verified, "still an unverified read")

	var payload2 := JSON.stringify({
		"type": "gc_result", "winner_team": 2, "teams": {}, "source": "kyber_log",
	})
	var def := BattleResultParser.parse(payload2, _request(), Faction.REPUBLIC)
	equal(def.result.victor, Faction.SEPARATIST, "team 2 won")
	equal(def.result.defender_losses, 1, "now the defender is the one lightly bloodied")
	equal(def.result.attacker_losses, 3, "and the attacker sheds half its strength (5 -> 3)")


func test_malformed_payloads_do_not_invent_a_result() -> void:
	for bad in ["not json at all", "[1,2,3]", '{"type":"something_else"}', '{"type":"gc_result"}']:
		var report := BattleResultParser.parse(bad, _request(), Faction.REPUBLIC)
		is_null(report.result, "no result from: %s" % bad)
		check(not report.verified, "not verified")
		check(not report.note.is_empty(), "says what was wrong")


func test_plugin_contract_is_still_unverified() -> void:
	check(not BattleResultParser.PLUGIN_CONTRACT_VERIFIED,
		"no real gc_result emission has been captured yet")
	var report := BattleResultParser.parse(_payload(1, 2000, 900), _request(), Faction.REPUBLIC)
	check(not report.verified, "parses, but the report is flagged unverified")


func test_losses_scale_with_the_score_deficit() -> void:
	equal(BattleResultParser.losses_from_ticket_ratio(0, 200, 5), 5, "shut out")
	equal(BattleResultParser.losses_from_ticket_ratio(200, 200, 5), 0, "held everything")
	equal(BattleResultParser.losses_from_ticket_ratio(100, 200, 4), 2, "half share, half losses")


func test_losses_handle_degenerate_input() -> void:
	equal(BattleResultParser.losses_from_ticket_ratio(50, 0, 5), 0, "empty pool")
	equal(BattleResultParser.losses_from_ticket_ratio(500, 200, 5), 0, "over-full is clamped")


func test_a_failed_boarding_keeps_the_winner_and_lets_the_loser_retreat() -> void:
	var report := BattleResultParser.parse(
		'{"type":"gc_result","winner_team":1,"loser_retreats":true}', _request(), Faction.REPUBLIC)
	equal(report.result.victor, Faction.REPUBLIC)
	check(report.result.loser_retreats, "enemy fleet survives")
