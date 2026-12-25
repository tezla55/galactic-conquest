extends TestCase


func _fixture() -> GalaxyState:
	var s := GalaxyState.new()

	var a := Planet.new()
	a.id = &"alpha"
	a.display_name = "Alpha"
	a.owner = Faction.REPUBLIC
	a.income = 100
	a.garrison = 3
	a.connections.append(&"beta")
	a.connections.append(&"gamma")
	s.add_planet(a)

	var b := Planet.new()
	b.id = &"beta"
	b.display_name = "Beta"
	b.owner = Faction.SEPARATIST
	b.income = 80
	b.garrison = 2
	b.connections.append(&"alpha")
	s.add_planet(b)

	var g := Planet.new()
	g.id = &"gamma"
	g.display_name = "Gamma"
	g.owner = Faction.REPUBLIC
	g.income = 60
	g.garrison = 1
	g.connections.append(&"alpha")
	s.add_planet(g)

	s.spawn_fleet(Faction.REPUBLIC, &"alpha", 5)
	return s


func _first_republic_fleet(s: GalaxyState) -> Fleet:
	return s.fleets_owned_by(Faction.REPUBLIC)[0]


func test_friendly_move_relocates_without_a_battle() -> void:
	var s := _fixture()
	var f := _first_republic_fleet(s)
	var out := TurnResolver.move_fleet(s, f.id, &"gamma")
	equal(out.status, TurnResolver.MoveStatus.OK)
	equal(f.location, &"gamma", "fleet moved")
	check(f.has_moved, "movement is spent")
	check(not s.has_pending_battle(), "no battle queued")


func test_hostile_move_queues_a_battle_without_moving() -> void:
	var s := _fixture()
	var f := _first_republic_fleet(s)
	var out := TurnResolver.move_fleet(s, f.id, &"beta")
	equal(out.status, TurnResolver.MoveStatus.BATTLE_REQUIRED)
	equal(f.location, &"alpha", "fleet holds position until the battle resolves")
	check(s.has_pending_battle(), "battle queued")
	not_null(out.request)
	equal(out.request.attacker, Faction.REPUBLIC)
	equal(out.request.defender, Faction.SEPARATIST)


func test_build_battle_request_previews_without_mutating_state() -> void:
	var s := _fixture()
	var f := _first_republic_fleet(s)
	var req := TurnResolver.build_battle_request(s, f, &"beta", Faction.SEPARATIST)
	equal(req.attacker, Faction.REPUBLIC)
	equal(req.defender, Faction.SEPARATIST)
	equal(req.planet_id, &"beta")
	equal(req.attacker_strength, f.strength)
	equal(req.defender_strength, TurnResolver.defender_strength(s, &"beta"))
	check(not s.has_pending_battle(), "a preview does not queue a real battle")
	equal(f.location, &"alpha", "a preview does not move the fleet")


func test_build_battle_request_matches_what_moving_actually_queues() -> void:
	var s := _fixture()
	var f := _first_republic_fleet(s)
	var preview := TurnResolver.build_battle_request(s, f, &"beta", Faction.SEPARATIST)
	var out := TurnResolver.move_fleet(s, f.id, &"beta")
	equal(preview.id, out.request.id)
	equal(preview.attacker_strength, out.request.attacker_strength)
	equal(preview.defender_strength, out.request.defender_strength)
	equal(preview.attacker_reinforcement, out.request.attacker_reinforcement)
	equal(out.request.attacker_strength, 5)
	equal(out.request.defender_strength, 2, "garrison only, no defending fleets")


func test_move_rejects_non_adjacent_destination() -> void:
	var s := _fixture()
	var f := _first_republic_fleet(s)
	var out := TurnResolver.move_fleet(s, f.id, &"nowhere")
	equal(out.status, TurnResolver.MoveStatus.INVALID)
	check(out.reason != "", "rejection explains itself")


func test_move_rejects_a_fleet_that_already_moved() -> void:
	var s := _fixture()
	var f := _first_republic_fleet(s)
	TurnResolver.move_fleet(s, f.id, &"gamma")
	var out := TurnResolver.move_fleet(s, f.id, &"alpha")
	equal(out.status, TurnResolver.MoveStatus.INVALID)


func test_defender_strength_includes_stationed_fleets() -> void:
	var s := _fixture()
	s.spawn_fleet(Faction.SEPARATIST, &"beta", 4)
	var f := _first_republic_fleet(s)
	var out := TurnResolver.move_fleet(s, f.id, &"beta")
	equal(out.request.defender_strength, 6, "garrison 2 plus fleet 4")


func test_attacker_victory_transfers_the_planet() -> void:
	var s := _fixture()
	var f := _first_republic_fleet(s)
	var out := TurnResolver.move_fleet(s, f.id, &"beta")

	var res := Battle.Result.new()
	res.request_id = out.request.id
	res.victor = Faction.REPUBLIC
	res.attacker_losses = 1
	res.defender_losses = 2
	res.completed = true

	check(TurnResolver.apply_battle_result(s, res), "result applied")
	equal(s.get_planet(&"beta").owner, Faction.REPUBLIC, "planet captured")
	equal(f.location, &"beta", "fleet advanced")
	equal(f.strength, 4, "losses taken")
	check(not s.has_pending_battle(), "battle cleared")


func test_defender_victory_destroys_the_attacking_fleet() -> void:
	var s := _fixture()
	var f := _first_republic_fleet(s)
	var fleet_id := f.id
	var out := TurnResolver.move_fleet(s, f.id, &"beta")

	var res := Battle.Result.new()
	res.request_id = out.request.id
	res.victor = Faction.SEPARATIST
	res.attacker_losses = 3
	res.defender_losses = 1
	res.completed = true

	TurnResolver.apply_battle_result(s, res)
	equal(s.get_planet(&"beta").owner, Faction.SEPARATIST, "planet held")
	is_null(s.get_fleet(fleet_id), "a beaten attacking fleet is lost")
	equal(s.get_planet(&"beta").garrison, 1, "the failed assault still cost the defender")


func test_wiped_attacker_is_removed_even_on_a_win() -> void:
	var s := _fixture()
	var f := _first_republic_fleet(s)
	var fleet_id := f.id
	var out := TurnResolver.move_fleet(s, fleet_id, &"beta")

	var res := Battle.Result.new()
	res.request_id = out.request.id
	res.victor = Faction.REPUBLIC
	res.attacker_losses = 5
	res.completed = true

	TurnResolver.apply_battle_result(s, res)
	is_null(s.get_fleet(fleet_id), "destroyed fleet is gone")
	equal(s.get_planet(&"beta").owner, Faction.SEPARATIST, "a wiped force takes nothing")


func test_abandoned_match_spends_the_turn_and_changes_nothing_else() -> void:
	var s := _fixture()
	var f := _first_republic_fleet(s)
	var out := TurnResolver.move_fleet(s, f.id, &"beta")

	var res := Battle.Result.new()
	res.request_id = out.request.id
	res.completed = false

	check(TurnResolver.apply_battle_result(s, res), "handled")
	equal(f.strength, 5, "no losses")
	equal(s.get_planet(&"beta").owner, Faction.SEPARATIST, "no capture")
	check(f.has_moved, "turn is spent")
	check(not s.has_pending_battle(), "battle cleared")


func test_a_completed_battle_records_win_loss_and_capture_stats() -> void:
	var s := _fixture()
	var f := _first_republic_fleet(s)
	var out := TurnResolver.move_fleet(s, f.id, &"beta")

	var res := Battle.Result.new()
	res.request_id = out.request.id
	res.victor = Faction.REPUBLIC
	res.attacker_losses = 1
	res.defender_losses = 2
	res.completed = true

	TurnResolver.apply_battle_result(s, res)
	equal(s.battles_won_by(Faction.REPUBLIC), 1, "the attacker's win is recorded")
	equal(s.battles_lost_by(Faction.SEPARATIST), 1, "the defender's loss is recorded")
	equal(s.worlds_captured_by(Faction.REPUBLIC), 1, "the capture is recorded")


func test_a_defeat_records_a_loss_but_no_capture() -> void:
	var s := _fixture()
	var f := _first_republic_fleet(s)
	var out := TurnResolver.move_fleet(s, f.id, &"beta")

	var res := Battle.Result.new()
	res.request_id = out.request.id
	res.victor = Faction.SEPARATIST
	res.attacker_losses = 3
	res.defender_losses = 1
	res.completed = true

	TurnResolver.apply_battle_result(s, res)
	equal(s.battles_won_by(Faction.SEPARATIST), 1, "the defender's win is recorded")
	equal(s.battles_lost_by(Faction.REPUBLIC), 1, "the attacker's loss is recorded")
	equal(s.worlds_captured_by(Faction.REPUBLIC), 0, "no capture on a failed assault")


func test_an_abandoned_match_records_no_battle_or_capture_stats() -> void:
	var s := _fixture()
	var f := _first_republic_fleet(s)
	var out := TurnResolver.move_fleet(s, f.id, &"beta")

	TurnResolver.apply_battle_result(s, TurnResolver.abandoned_result(out.request))
	equal(s.battles_won_by(Faction.REPUBLIC), 0, "an abandoned match decides nothing")
	equal(s.battles_lost_by(Faction.SEPARATIST), 0)
	equal(s.worlds_captured_by(Faction.REPUBLIC), 0)


func test_mismatched_result_is_rejected() -> void:
	var s := _fixture()
	var f := _first_republic_fleet(s)
	TurnResolver.move_fleet(s, f.id, &"beta")

	var res := Battle.Result.new()
	res.request_id = "not-the-pending-one"
	res.victor = Faction.REPUBLIC
	res.completed = true

	check(not TurnResolver.apply_battle_result(s, res), "rejected")
	check(s.has_pending_battle(), "battle still pending")


func test_run_ai_opening_gives_the_enemy_a_move_without_advancing_the_round() -> void:
	var s := _fixture()
	s.credits = {Faction.REPUBLIC: 0, Faction.SEPARATIST: 500}
	TurnResolver.run_ai_opening(s, 7)
	equal(s.turn, 1, "still turn 1 — no round advance")
	check(s.ai_opened, "state records the enemy opened")
	equal(s.active_faction, Faction.REPUBLIC, "player takes over")
	check(int(s.credits.get(Faction.SEPARATIST, 0)) <= 500, "no income paid (a buy may spend, nothing is earned)")
	var s2 := _fixture()
	s2.credits = {Faction.REPUBLIC: 0, Faction.SEPARATIST: 500}
	TurnResolver.run_ai_opening(s2, 7)
	equal(s.to_dict(), s2.to_dict(), "same seed → same opening")


func test_run_ai_opening_skips_when_a_battle_is_already_pending() -> void:
	var s := _fixture()
	s.pending_battle = {"attacker": "separatist"}
	TurnResolver.run_ai_opening(s, 1)
	check(not s.ai_opened, "the opening doesn't run over a pending battle")


func test_end_turn_pays_income_and_refreshes_movement() -> void:
	var s := _fixture()
	var f := _first_republic_fleet(s)
	TurnResolver.move_fleet(s, f.id, &"gamma")

	check(TurnResolver.end_turn(s), "turn ended")
	equal(s.turn, 2)
	equal(int(s.credits[Faction.REPUBLIC]), 400, "(alpha 100 + gamma 60) doubled, plus half for the second world")
	equal(int(s.credits[Faction.SEPARATIST]), 235, "income plus the AI's difficulty bonus")
	check(not f.has_moved, "movement refreshed")


func test_the_ai_income_bonus_follows_the_ai_not_a_fixed_faction() -> void:
	var s := GalaxyState.new()
	s.player_faction = Faction.SEPARATIST
	s.difficulty = Difficulty.HARD

	var rep := Planet.new()
	rep.id = &"rep_world"
	rep.owner = Faction.REPUBLIC
	rep.income = 100
	s.add_planet(rep)

	var sep := Planet.new()
	sep.id = &"sep_world"
	sep.owner = Faction.SEPARATIST
	sep.income = 80
	s.add_planet(sep)

	check(TurnResolver.end_turn(s), "turn ended")
	equal(s.turn, 2, "the round actually advanced")
	equal(int(s.credits[Faction.REPUBLIC]), 200 + Difficulty.ai_income_bonus(Difficulty.HARD),
		"Republic is the AI now, so it gets the bonus")
	equal(int(s.credits[Faction.SEPARATIST]), 160, "the player faction never gets it")


func test_end_turn_blocked_by_a_pending_battle() -> void:
	var s := _fixture()
	var f := _first_republic_fleet(s)
	TurnResolver.move_fleet(s, f.id, &"beta")
	check(not TurnResolver.end_turn(s), "cannot end the turn mid-battle")
	equal(s.turn, 1)


func test_request_ids_are_deterministic() -> void:
	var a := Battle.make_request_id(3, &"beta", &"fleet_1")
	var b := Battle.make_request_id(3, &"beta", &"fleet_1")
	equal(a, b, "same situation, same id")
	check(a != Battle.make_request_id(4, &"beta", &"fleet_1"), "turn changes the id")


func test_manual_result_lets_a_human_report_an_attacker_win() -> void:
	var s := _fixture()
	var f := _first_republic_fleet(s)
	var out := TurnResolver.move_fleet(s, f.id, &"beta")
	var res := TurnResolver.manual_result(out.request, Faction.REPUBLIC)

	equal(res.request_id, out.request.id, "matches the pending battle")
	check(res.completed, "counts as fought")
	equal(res.attacker_losses, 1, "winner is lightly bloodied")
	equal(res.defender_losses, 1, "garrison of 2, half rounded up")

	TurnResolver.apply_battle_result(s, res)
	equal(s.get_planet(&"beta").owner, Faction.REPUBLIC, "planet captured")


func test_manual_result_lets_a_human_report_a_defender_win() -> void:
	var s := _fixture()
	var f := _first_republic_fleet(s)
	var out := TurnResolver.move_fleet(s, f.id, &"beta")
	var res := TurnResolver.manual_result(out.request, Faction.SEPARATIST)

	equal(res.attacker_losses, 3, "strength 5, half rounded up")
	equal(res.defender_losses, 1)

	var fleet_id := f.id
	TurnResolver.apply_battle_result(s, res)
	equal(s.get_planet(&"beta").owner, Faction.SEPARATIST, "planet held")
	is_null(s.get_fleet(fleet_id), "a losing attacker is destroyed outright")


func test_manual_result_is_deterministic() -> void:
	var s := _fixture()
	var f := _first_republic_fleet(s)
	var out := TurnResolver.move_fleet(s, f.id, &"beta")
	var a := TurnResolver.manual_result(out.request, Faction.REPUBLIC)
	var b := TurnResolver.manual_result(out.request, Faction.REPUBLIC)
	equal(a.to_dict(), b.to_dict(), "same report, same result")


func test_abandoned_result_changes_nothing_but_the_turn() -> void:
	var s := _fixture()
	var f := _first_republic_fleet(s)
	var out := TurnResolver.move_fleet(s, f.id, &"beta")
	TurnResolver.apply_battle_result(s, TurnResolver.abandoned_result(out.request))
	equal(f.strength, 5, "no losses")
	equal(s.get_planet(&"beta").owner, Faction.SEPARATIST, "no capture")
	check(f.has_moved, "turn spent")


func test_attacker_abandoning_destroys_the_attacking_fleet() -> void:
	var s := _fixture()
	var f := _first_republic_fleet(s)
	var out := TurnResolver.move_fleet(s, f.id, &"beta")
	TurnResolver.apply_battle_result(s,
		TurnResolver.abandoned_result(out.request, Faction.REPUBLIC))
	is_null(s.get_fleet(f.id), "the abandoning attacker forfeits its fleet")
	equal(s.get_planet(&"beta").owner, Faction.SEPARATIST, "no capture by forfeit")
	equal(s.battles_won_by(Faction.SEPARATIST), 1, "the defender is credited with the win")
	equal(s.battles_lost_by(Faction.REPUBLIC), 1, "the abandoning attacker takes the loss")


func test_defender_abandoning_destroys_the_defending_fleet() -> void:
	var s := _fixture()
	var d := s.spawn_fleet(Faction.SEPARATIST, &"beta", 4)
	var f := _first_republic_fleet(s)
	var out := TurnResolver.move_fleet(s, f.id, &"beta")
	TurnResolver.apply_battle_result(s,
		TurnResolver.abandoned_result(out.request, Faction.SEPARATIST))
	is_null(s.get_fleet(d.id), "the abandoning defender forfeits its fleet")
	not_null(s.get_fleet(f.id), "the attacker is not touched by the defender's forfeit")
	equal(s.get_planet(&"beta").owner, Faction.REPUBLIC, "the abandoned world falls")
	equal(f.location, &"beta", "the attacker moves in")
	equal(s.battles_won_by(Faction.REPUBLIC), 1, "the attacker is credited with the win")
	equal(s.battles_lost_by(Faction.SEPARATIST), 1, "the abandoning defender takes the loss")


func test_defender_abandoning_an_undefended_world_hands_it_to_the_attacker() -> void:
	var s := _fixture()
	var f := _first_republic_fleet(s)
	var out := TurnResolver.move_fleet(s, f.id, &"beta")
	equal(out.status, TurnResolver.MoveStatus.BATTLE_REQUIRED)
	TurnResolver.apply_battle_result(s,
		TurnResolver.abandoned_result(out.request, Faction.SEPARATIST))
	equal(s.get_planet(&"beta").owner, Faction.REPUBLIC, "the abandoned world falls")
	equal(s.get_planet(&"beta").garrison, f.strength, "the attacker garrisons it")
	equal(f.location, &"beta", "the attacker moves in")
	equal(s.battles_won_by(Faction.REPUBLIC), 1, "the attacker is credited with the win")
	equal(s.battles_lost_by(Faction.SEPARATIST), 1, "the abandoning defender takes the loss")


func test_defender_abandoning_a_lane_hands_the_position_to_the_attacker() -> void:
	var s := _with_lane()
	var parked := _first_republic_fleet(s)
	TurnResolver.move_fleet(s, parked.id, &"lane")
	var cis := s.spawn_fleet(Faction.SEPARATIST, &"beta", 4)
	var out := TurnResolver.move_fleet(s, cis.id, &"lane")
	equal(out.status, TurnResolver.MoveStatus.BATTLE_REQUIRED)
	TurnResolver.apply_battle_result(s,
		TurnResolver.abandoned_result(out.request, Faction.REPUBLIC))
	is_null(s.get_fleet(parked.id), "the abandoning defender's fleet is gone")
	equal(s.get_planet(&"lane").owner, Faction.NEUTRAL, "the lane itself stays unowned")
	equal(cis.location, &"lane", "the attacker holds the position")
	equal(s.fleets_at(&"lane").size(), 1, "only the attacker is left there")
	equal(s.battles_won_by(Faction.SEPARATIST), 1, "the attacker is credited with the win")
	equal(s.battles_lost_by(Faction.REPUBLIC), 1, "the abandoning defender takes the loss")


func _neutral_world(s: GalaxyState) -> void:
	var n := Planet.new()
	n.id = &"delta"
	n.display_name = "Delta"
	n.owner = Faction.NEUTRAL
	n.income = 50
	n.garrison = 2
	n.connections.append(&"alpha")
	s.add_planet(n)
	s.get_planet(&"alpha").connections.append(&"delta")


func test_moving_into_a_neutral_world_occupies_it_without_a_battle() -> void:
	var s := _fixture()
	_neutral_world(s)
	var f := _first_republic_fleet(s)
	var out := TurnResolver.move_fleet(s, f.id, &"delta")
	equal(out.status, TurnResolver.MoveStatus.OK, "no battle for a neutral world")
	check(not s.has_pending_battle(), "nothing is contested")
	equal(s.get_planet(&"delta").owner, Faction.REPUBLIC, "the world changes hands")
	equal(f.location, &"delta", "the fleet is there")
	equal(s.worlds_captured_by(Faction.REPUBLIC), 1, "occupying a neutral world counts as a capture")
	check(f.has_moved, "movement is spent")


func test_only_one_fleet_may_hold_a_planet() -> void:
	var s := _fixture()
	s.spawn_fleet(Faction.REPUBLIC, &"gamma", 4)
	var mover := _first_republic_fleet(s)
	var out := TurnResolver.move_fleet(s, mover.id, &"gamma")
	equal(out.status, TurnResolver.MoveStatus.INVALID, "gamma is taken")
	equal(mover.location, &"alpha", "the mover stayed put")


func test_buy_fleet_musters_a_strength_five_fleet_at_the_capital() -> void:
	var s := _fixture()
	s.get_planet(&"alpha").capital_faction = Faction.REPUBLIC
	_first_republic_fleet(s).location = &"gamma"
	s.credits[Faction.REPUBLIC] = 1200
	var out := TurnResolver.buy_fleet(s, Faction.REPUBLIC)
	check(out.ok, "purchase went through")
	equal(int(s.credits[Faction.REPUBLIC]), 200, "1000 spent")
	equal(s.fleets_owned_by(Faction.REPUBLIC).size(), 2, "one more fleet")
	equal(out.fleet.location, &"alpha", "mustered at the capital")
	equal(out.fleet.strength, 5, "full strength")


func test_buy_fleet_rejected_when_a_fleet_already_holds_the_capital() -> void:
	var s := _fixture()
	s.get_planet(&"alpha").capital_faction = Faction.REPUBLIC
	s.credits[Faction.REPUBLIC] = 3000
	var out := TurnResolver.buy_fleet(s, Faction.REPUBLIC)
	check(not out.ok, "no room at the capital")
	equal(int(s.credits[Faction.REPUBLIC]), 3000, "nothing spent")


func test_buy_fleet_rejected_at_the_fleet_cap() -> void:
	var s := _fixture()
	s.get_planet(&"alpha").capital_faction = Faction.REPUBLIC
	_first_republic_fleet(s).location = &"gamma"
	while s.fleets_owned_by(Faction.REPUBLIC).size() < TurnResolver.MAX_FLEETS:
		s.spawn_fleet(Faction.REPUBLIC, &"gamma", 5)
	s.credits[Faction.REPUBLIC] = 9000
	var out := TurnResolver.buy_fleet(s, Faction.REPUBLIC)
	check(not out.ok, "cannot exceed the fleet cap")
	equal(s.fleets_owned_by(Faction.REPUBLIC).size(), TurnResolver.MAX_FLEETS, "still at the cap")


func test_buy_fleet_rejected_when_broke() -> void:
	var s := _fixture()
	s.get_planet(&"alpha").capital_faction = Faction.REPUBLIC
	s.credits[Faction.REPUBLIC] = 999
	var out := TurnResolver.buy_fleet(s, Faction.REPUBLIC)
	check(not out.ok, "cannot afford it")
	check(out.reason != "", "says why")
	equal(int(s.credits[Faction.REPUBLIC]), 999, "nothing spent")


func test_buy_fleet_rejected_when_the_capital_is_lost() -> void:
	var s := _fixture()
	s.get_planet(&"alpha").capital_faction = Faction.REPUBLIC
	s.get_planet(&"alpha").owner = Faction.SEPARATIST
	s.credits[Faction.REPUBLIC] = 5000
	var out := TurnResolver.buy_fleet(s, Faction.REPUBLIC)
	check(not out.ok, "no capital, no muster")
	equal(int(s.credits[Faction.REPUBLIC]), 5000, "nothing spent")


func test_end_turn_runs_an_ai_phase_that_takes_a_neutral_world() -> void:
	var s := _fixture()
	_neutral_world(s)
	s.remove_fleet(_first_republic_fleet(s).id)
	s.get_planet(&"beta").connections.append(&"delta")
	s.get_planet(&"delta").connections.append(&"beta")
	s.spawn_fleet(Faction.SEPARATIST, &"beta", 5)

	check(TurnResolver.end_turn(s, 1), "turn ended")
	equal(s.get_planet(&"delta").owner, Faction.SEPARATIST, "AI walked into the neutral world")
	equal(s.turn, 2, "round advanced")
	equal(s.active_faction, Faction.REPUBLIC, "control is back with the player")
	check(not s.has_pending_battle(), "no battle, it was neutral")


func test_stepwise_ai_phase_plays_one_action_at_a_time_with_the_same_result() -> void:
	var build := func() -> GalaxyState:
		var s := _fixture()
		_neutral_world(s)
		s.remove_fleet(_first_republic_fleet(s).id)
		s.get_planet(&"beta").connections.append(&"delta")
		s.get_planet(&"delta").connections.append(&"beta")
		s.spawn_fleet(Faction.SEPARATIST, &"beta", 5)
		s.credits[Faction.SEPARATIST] = 5000
		return s
	var whole: GalaxyState = build.call()
	TurnResolver.end_turn(whole, 1)
	var paced: GalaxyState = build.call()
	TurnResolver.stepwise = true
	check(TurnResolver.end_turn(paced, 1), "turn handed over")
	equal(paced.active_faction, Faction.SEPARATIST, "the AI's phase is open, nothing has run")
	equal(paced.turn, 1, "round not advanced yet")
	var steps := 0
	var guard := 0
	while paced.active_faction != Faction.REPUBLIC and guard < 50:
		guard += 1
		var r := TurnResolver.step_ai_phase(paced)
		if bool(r["ran"]):
			steps += 1
	TurnResolver.stepwise = false
	check(steps >= 1, "the AI acted")
	equal(paced.turn, 2, "round advanced once the plan was done")
	equal(paced.get_planet(&"delta").owner, whole.get_planet(&"delta").owner, "same outcome as the one-go run")
	equal(int(paced.credits[Faction.SEPARATIST]), int(whole.credits[Faction.SEPARATIST]), "same spending")
	equal(paced.fleets_owned_by(Faction.SEPARATIST).size(), whole.fleets_owned_by(Faction.SEPARATIST).size())


func test_stepwise_opening_hands_the_turn_back_without_advancing() -> void:
	var s := _fixture()
	TurnResolver.stepwise = true
	TurnResolver.run_ai_opening(s, 7)
	check(s.ai_opening_phase, "opening phase flagged")
	equal(s.active_faction, Faction.SEPARATIST, "the enemy is acting")
	var guard := 0
	while s.active_faction != Faction.REPUBLIC and guard < 50:
		guard += 1
		TurnResolver.step_ai_phase(s)
	TurnResolver.stepwise = false
	check(not s.ai_opening_phase, "flag cleared")
	equal(s.turn, 1, "no round advance and no income for an opening")

	var round_trip := GalaxyState.from_dict(s.to_dict())
	check(not round_trip.ai_opening_phase, "saved flag round-trips")


func test_ai_attack_on_the_player_pauses_for_the_battle_then_resumes() -> void:
	var s := GalaxyState.new()
	s.player_faction = Faction.REPUBLIC
	s.active_faction = Faction.REPUBLIC

	var home := Planet.new()
	home.id = &"rep_home"
	home.owner = Faction.REPUBLIC
	home.capital_faction = Faction.REPUBLIC
	home.income = 100
	home.garrison = 2
	home.connections.append(&"cis_home")
	s.add_planet(home)

	var cis := Planet.new()
	cis.id = &"cis_home"
	cis.owner = Faction.SEPARATIST
	cis.capital_faction = Faction.SEPARATIST
	cis.income = 100
	cis.garrison = 2
	cis.connections.append(&"rep_home")
	s.add_planet(cis)

	s.spawn_fleet(Faction.SEPARATIST, &"cis_home", 5)

	check(TurnResolver.end_turn(s, 1), "turn ended")
	check(s.has_pending_battle(), "AI attack is waiting on the player")
	var req := Battle.Request.from_dict(s.pending_battle)
	equal(req.attacker, Faction.SEPARATIST, "the AI is attacking")
	equal(req.defender, Faction.REPUBLIC, "the player is defending")
	equal(s.turn, 1, "round has not advanced yet")
	equal(s.active_faction, Faction.SEPARATIST, "still the AI's phase")

	TurnResolver.apply_battle_result(s, TurnResolver.manual_result(req, Faction.REPUBLIC))
	equal(s.get_planet(&"rep_home").owner, Faction.REPUBLIC, "capital held")
	equal(s.turn, 2, "round advanced once the AI plan finished")
	equal(s.active_faction, Faction.REPUBLIC, "control returned to the player")
	check(not s.has_pending_battle(), "battle cleared")


func test_resolve_player_battle_ends_the_turn_on_a_loss() -> void:
	var s := _fixture()
	var f := _first_republic_fleet(s)
	var fleet_id := f.id
	var out := TurnResolver.move_fleet(s, f.id, &"beta")

	TurnResolver.resolve_player_battle(s, TurnResolver.manual_result(out.request, Faction.SEPARATIST))
	is_null(s.get_fleet(fleet_id), "the fleet was lost with the battle")
	equal(s.get_planet(&"beta").owner, Faction.SEPARATIST, "attack failed")
	equal(s.turn, 2, "the player's turn ended, win or lose")
	equal(s.active_faction, Faction.REPUBLIC, "and control came back around")
	check(not s.has_pending_battle(), "nothing pending")


func test_resolve_player_battle_ends_the_turn_on_a_win() -> void:
	var s := _fixture()
	var f := _first_republic_fleet(s)
	var out := TurnResolver.move_fleet(s, f.id, &"beta")

	TurnResolver.resolve_player_battle(s, TurnResolver.manual_result(out.request, Faction.REPUBLIC))
	equal(s.get_planet(&"beta").owner, Faction.REPUBLIC, "planet taken")
	equal(f.location, &"beta", "fleet advanced")
	equal(s.turn, 2, "the attack was the turn's decisive act")


func test_resolve_player_battle_leaves_ai_battles_to_the_ai_phase() -> void:
	var s := GalaxyState.new()
	s.player_faction = Faction.REPUBLIC
	s.active_faction = Faction.REPUBLIC

	var home := Planet.new()
	home.id = &"rep_home"
	home.owner = Faction.REPUBLIC
	home.capital_faction = Faction.REPUBLIC
	home.income = 100
	home.garrison = 2
	home.connections.append(&"cis_home")
	s.add_planet(home)

	var cis := Planet.new()
	cis.id = &"cis_home"
	cis.owner = Faction.SEPARATIST
	cis.capital_faction = Faction.SEPARATIST
	cis.income = 100
	cis.garrison = 2
	cis.connections.append(&"rep_home")
	s.add_planet(cis)

	s.spawn_fleet(Faction.SEPARATIST, &"cis_home", 5)
	TurnResolver.end_turn(s, 1)

	var req := Battle.Request.from_dict(s.pending_battle)
	TurnResolver.resolve_player_battle(s, TurnResolver.manual_result(req, Faction.REPUBLIC))
	equal(s.turn, 2, "the round advanced exactly once, not twice")
	equal(s.active_faction, Faction.REPUBLIC, "back to the player")
	equal(s.get_planet(&"rep_home").owner, Faction.REPUBLIC, "capital held")


func _two_capitals() -> GalaxyState:
	var s := GalaxyState.new()
	s.player_faction = Faction.REPUBLIC
	s.active_faction = Faction.REPUBLIC
	var rep := Planet.new()
	rep.id = &"kamino"
	rep.display_name = "Kamino"
	rep.owner = Faction.REPUBLIC
	rep.capital_faction = Faction.REPUBLIC
	rep.income = 120
	rep.garrison = 2
	rep.connections.append(&"geonosis")
	s.add_planet(rep)
	var cis := Planet.new()
	cis.id = &"geonosis"
	cis.display_name = "Geonosis"
	cis.owner = Faction.SEPARATIST
	cis.capital_faction = Faction.SEPARATIST
	cis.income = 120
	cis.garrison = 2
	cis.connections.append(&"kamino")
	s.add_planet(cis)
	return s


func test_player_wins_by_taking_geonosis() -> void:
	var s := _two_capitals()
	s.spawn_fleet(Faction.REPUBLIC, &"kamino", 5)
	var f := _first_republic_fleet(s)
	var out := TurnResolver.move_fleet(s, f.id, &"geonosis")

	TurnResolver.resolve_player_battle(s, TurnResolver.manual_result(out.request, Faction.REPUBLIC))
	equal(s.get_planet(&"geonosis").owner, Faction.REPUBLIC, "capital taken")
	equal(s.victor(), Faction.REPUBLIC, "and that is the win")
	check(s.is_over(), "no further turns")
	check(not TurnResolver.end_turn(s), "end_turn is inert once the war is decided")
	equal(s.turn, 1, "the round never advanced")


func test_cis_wins_by_taking_kamino() -> void:
	var s := _two_capitals()
	s.spawn_fleet(Faction.SEPARATIST, &"geonosis", 5)

	TurnResolver.end_turn(s, 1)
	check(s.has_pending_battle(), "the assault on Kamino is the player's to play")
	var req := Battle.Request.from_dict(s.pending_battle)
	equal(req.planet_id, &"kamino")

	TurnResolver.resolve_player_battle(s, TurnResolver.manual_result(req, Faction.SEPARATIST))
	equal(s.get_planet(&"kamino").owner, Faction.SEPARATIST, "capital lost")
	equal(s.victor(), Faction.SEPARATIST, "that is the loss")


func _with_lane() -> GalaxyState:
	var s := _fixture()
	var lane := Planet.new()
	lane.id = &"lane"
	lane.display_name = "Alpha–Beta lane"
	lane.capturable = false
	lane.connections.append(&"alpha")
	lane.connections.append(&"beta")
	s.add_planet(lane)
	s.get_planet(&"alpha").connections.append(&"lane")
	s.get_planet(&"beta").connections.append(&"lane")
	return s


func test_fleet_relocates_onto_an_empty_space_lane() -> void:
	var s := _with_lane()
	var f := _first_republic_fleet(s)
	var out := TurnResolver.move_fleet(s, f.id, &"lane")
	equal(out.status, TurnResolver.MoveStatus.OK)
	equal(f.location, &"lane")
	equal(s.get_planet(&"lane").owner, Faction.NEUTRAL, "a lane is never owned")


func test_attacking_a_fleet_parked_on_a_lane_is_a_battle() -> void:
	var s := _with_lane()
	TurnResolver.move_fleet(s, _first_republic_fleet(s).id, &"lane")
	var cis := s.spawn_fleet(Faction.SEPARATIST, &"beta", 4)
	var out := TurnResolver.move_fleet(s, cis.id, &"lane")
	equal(out.status, TurnResolver.MoveStatus.BATTLE_REQUIRED)
	equal(out.request.defender, Faction.REPUBLIC, "the parked fleet defends")
	equal(out.request.defender_strength, 5, "just the fleet — no garrison")


func test_winning_a_lane_fight_takes_the_position_not_the_node() -> void:
	var s := _with_lane()
	TurnResolver.move_fleet(s, _first_republic_fleet(s).id, &"lane")
	var cis := s.spawn_fleet(Faction.SEPARATIST, &"beta", 6)
	var out := TurnResolver.move_fleet(s, cis.id, &"lane")
	TurnResolver.resolve_player_battle(s, TurnResolver.manual_result(out.request, Faction.SEPARATIST))
	equal(cis.location, &"lane", "the winner holds the position")
	equal(s.get_planet(&"lane").owner, Faction.NEUTRAL, "the lane itself stays unowned")
	equal(s.fleets_at(&"lane").size(), 1, "the loser's fleet was swept away")


func test_reinforce_fleet_deducts_and_climbs_that_fleet_only() -> void:
	var s := _fixture()
	s.credits[Faction.REPUBLIC] = 5000
	var f := _first_republic_fleet(s)
	var other := s.spawn_fleet(Faction.REPUBLIC, &"alpha", 3)
	var o := TurnResolver.reinforce_fleet(s, f.id)
	check(o.ok, "tier 1 bought")
	equal(f.reinforcement_tier, 1)
	equal(other.reinforcement_tier, 0, "a different fleet is untouched")
	equal(int(s.credits[Faction.REPUBLIC]), 5000 - TurnResolver.reinforcement_cost(0))
	f.reinforced_this_turn = false
	TurnResolver.reinforce_fleet(s, f.id)
	equal(f.reinforcement_tier, 2, "each buy raises this fleet's tier")


func test_reinforce_fleet_cost_rises_and_caps() -> void:
	check(TurnResolver.reinforcement_cost(1) > TurnResolver.reinforcement_cost(0), "tier 2 costs more")
	var s := _fixture()
	s.credits[Faction.REPUBLIC] = 999999
	var f := _first_republic_fleet(s)
	for i in TurnResolver.MAX_REINFORCEMENTS:
		f.reinforced_this_turn = false
		check(TurnResolver.reinforce_fleet(s, f.id).ok, "tier %d" % (i + 1))
	f.reinforced_this_turn = false
	var over := TurnResolver.reinforce_fleet(s, f.id)
	check(not over.ok, "no tier past the max")
	check(over.reason.contains("maximum"), "says why")


func test_reinforce_fleet_rejects_when_poor() -> void:
	var s := _fixture()
	s.credits[Faction.REPUBLIC] = 10
	var f := _first_republic_fleet(s)
	var o := TurnResolver.reinforce_fleet(s, f.id)
	check(not o.ok, "too poor")
	equal(f.reinforcement_tier, 0, "tier unchanged")


func test_combat_training_climbs_four_levels_per_fleet() -> void:
	var s := _fixture()
	s.credits[Faction.REPUBLIC] = 50000
	var f := _first_republic_fleet(s)
	var other := s.spawn_fleet(Faction.REPUBLIC, &"alpha", 3)
	var o := TurnResolver.buy_combat_training(s, f.id)
	check(o.ok, "level 1 bought")
	check(f.combat_training_level == 1 and other.combat_training_level == 0, "this fleet only")
	equal(int(s.credits[Faction.REPUBLIC]), 50000 - TurnResolver.combat_training_cost(0))
	f.trained_this_turn = false
	check(TurnResolver.buy_combat_training(s, f.id).ok, "level 2 bought")
	equal(f.combat_training_level, 2)
	equal(int(s.credits[Faction.REPUBLIC]),
		50000 - TurnResolver.combat_training_cost(0) - TurnResolver.combat_training_cost(1))
	check(TurnResolver.combat_training_cost(1) > TurnResolver.combat_training_cost(0), "each level costs more")
	var step_before := TurnResolver.combat_training_cost(1) - TurnResolver.combat_training_cost(0)
	var top_step := TurnResolver.combat_training_cost(2) - TurnResolver.combat_training_cost(1)
	check(top_step > step_before * 2, "the last level costs disproportionately more")
	f.trained_this_turn = false
	check(TurnResolver.buy_combat_training(s, f.id).ok, "level 3 bought")
	equal(f.combat_training_level, 3)
	f.trained_this_turn = false
	var over := TurnResolver.buy_combat_training(s, f.id)
	check(not over.ok and over.reason.contains("maximum"), "can't climb past the top level")
	s.credits[Faction.REPUBLIC] = 10
	check(not TurnResolver.buy_combat_training(s, other.id).ok, "rejected when broke")


func test_one_reinforcement_and_one_training_per_fleet_per_turn() -> void:
	var s := _fixture()
	s.credits[Faction.REPUBLIC] = 6000
	var f := _first_republic_fleet(s)
	var other := s.spawn_fleet(Faction.REPUBLIC, &"alpha", 3)
	check(TurnResolver.reinforce_fleet(s, f.id).ok, "first reinforcement")
	var again := TurnResolver.reinforce_fleet(s, f.id)
	check(not again.ok and again.reason.contains("this turn"), "a second one is refused")
	equal(f.reinforcement_tier, 1)
	check(TurnResolver.buy_combat_training(s, f.id).ok, "training is a separate allowance")
	check(not TurnResolver.buy_combat_training(s, f.id).ok, "but only one a turn")
	check(TurnResolver.reinforce_fleet(s, other.id).ok, "another fleet has its own allowance")
	var copy := Fleet.from_dict(f.to_dict())
	check(copy.reinforced_this_turn and copy.trained_this_turn, "flags are saved")
	TurnResolver._advance_round(s)
	check(not f.reinforced_this_turn and not f.trained_this_turn, "cleared next turn")
	check(TurnResolver.reinforce_fleet(s, f.id).ok, "can upgrade again")


func test_treasury_is_capped_at_the_maximum() -> void:
	var s := _fixture()
	s.credits[Faction.REPUBLIC] = GalaxyState.MAX_CREDITS - 10
	TurnResolver._advance_round(s)
	check(int(s.credits[Faction.REPUBLIC]) <= GalaxyState.MAX_CREDITS, "income stops at the ceiling")
	check(int(s.credits[Faction.SEPARATIST]) <= GalaxyState.MAX_CREDITS, "the other side too")


func test_combat_training_does_not_touch_bot_count() -> void:
	var s := _fixture()
	s.credits[Faction.REPUBLIC] = 5000
	var f := _first_republic_fleet(s)
	TurnResolver.buy_combat_training(s, f.id)
	equal(f.reinforcement_tier, 0, "training leaves the reinforcement tier alone")


func test_a_destroyed_fleet_takes_its_reinforcements_with_it() -> void:
	var s := _fixture()
	s.credits[Faction.REPUBLIC] = 5000
	s.spawn_fleet(Faction.SEPARATIST, &"beta", 9)
	var f := _first_republic_fleet(s)
	TurnResolver.reinforce_fleet(s, f.id)
	var out := TurnResolver.move_fleet(s, f.id, &"beta")
	TurnResolver.apply_battle_result(s, TurnResolver.manual_result(out.request, Faction.SEPARATIST))
	is_null(s.get_fleet(f.id), "beaten attacker (and its reinforcements) are gone")


func test_two_player_end_turn_hands_off_then_advances_the_round() -> void:
	var s := _fixture()
	s.two_player = true
	equal(s.active_faction, Faction.REPUBLIC, "player_faction goes first each round")
	check(TurnResolver.end_turn(s), "Republic's phase ends")
	equal(s.active_faction, Faction.SEPARATIST, "control hands to the other human")
	equal(s.turn, 1, "only one side has gone — the round hasn't advanced")
	check(TurnResolver.end_turn(s), "Separatist's phase ends")
	equal(s.active_faction, Faction.REPUBLIC, "the new round starts with Republic again")
	equal(s.turn, 2, "both sides went — the round advances exactly once")
	check(s.ai_plan.is_empty(), "no AI plan is ever built in two_player")


func test_two_player_pays_no_ai_bonus_on_round_advance() -> void:
	var s := _fixture()
	s.two_player = true
	s.difficulty = Difficulty.HARD
	TurnResolver.end_turn(s)
	TurnResolver.end_turn(s)
	equal(int(s.credits.get(Faction.REPUBLIC, -1)), s.income_for(Faction.REPUBLIC),
		"plain income, no bonus, for either side")
	equal(int(s.credits.get(Faction.SEPARATIST, -1)), s.income_for(Faction.SEPARATIST),
		"even on Hard — two_player is always perfectly even")


func test_two_player_attacking_ends_only_the_attackers_own_phase() -> void:
	var s := _fixture()
	s.two_player = true
	var f := _first_republic_fleet(s)
	var out := TurnResolver.move_fleet(s, f.id, &"beta")
	check(out.status == TurnResolver.MoveStatus.BATTLE_REQUIRED, "battle queued")
	TurnResolver.resolve_player_battle(s, TurnResolver.manual_result(out.request, Faction.REPUBLIC))
	equal(s.get_planet(&"beta").owner, Faction.REPUBLIC, "Republic took it")
	equal(s.active_faction, Faction.SEPARATIST, "attacking spent Republic's own phase")
	equal(s.turn, 1, "only one side has gone — the round hasn't advanced")


func test_two_player_second_sides_attack_advances_the_round() -> void:
	var s := _fixture()
	s.two_player = true
	var sep_fleet := s.spawn_fleet(Faction.SEPARATIST, &"beta", 5)
	check(TurnResolver.end_turn(s), "Republic passes without attacking")
	equal(s.active_faction, Faction.SEPARATIST, "now Separatist's phase")

	var out := TurnResolver.move_fleet(s, sep_fleet.id, &"alpha")
	check(out.status == TurnResolver.MoveStatus.BATTLE_REQUIRED, "battle queued")
	TurnResolver.resolve_player_battle(s, TurnResolver.manual_result(out.request, Faction.SEPARATIST))
	equal(s.get_planet(&"alpha").owner, Faction.SEPARATIST, "Separatist took it")
	equal(s.active_faction, Faction.REPUBLIC, "both sides had a phase — back to Republic")
	equal(s.turn, 2, "the round advanced exactly once")


func test_two_player_apply_battle_result_alone_does_not_drain_a_nonexistent_ai_plan() -> void:
	var s := _fixture()
	s.two_player = true
	var sep_fleet := s.spawn_fleet(Faction.SEPARATIST, &"beta", 5)
	TurnResolver.end_turn(s)
	equal(s.active_faction, Faction.SEPARATIST)

	var out := TurnResolver.move_fleet(s, sep_fleet.id, &"alpha")
	TurnResolver.apply_battle_result(s, TurnResolver.manual_result(out.request, Faction.SEPARATIST))
	equal(s.active_faction, Faction.SEPARATIST, "still Separatist's phase — nothing auto-advanced it")
	equal(s.turn, 1, "the round must not advance on its own here")


func test_two_player_victory_can_belong_to_either_side() -> void:
	var s := _two_capitals()
	s.two_player = true
	var sep_fleet := s.spawn_fleet(Faction.SEPARATIST, &"geonosis", 5)
	TurnResolver.end_turn(s)
	var out := TurnResolver.move_fleet(s, sep_fleet.id, &"kamino")
	TurnResolver.resolve_player_battle(s, TurnResolver.manual_result(out.request, Faction.SEPARATIST))
	equal(s.get_planet(&"kamino").owner, Faction.SEPARATIST, "capital taken")
	equal(s.victor(), Faction.SEPARATIST, "either human can win — not just player_faction")
	check(s.is_over(), "no further turns")


func _retreat_fixture() -> GalaxyState:
	var s := _fixture()
	s.get_planet(&"alpha").capital_faction = Faction.REPUBLIC
	s.get_planet(&"beta").capital_faction = Faction.SEPARATIST
	var d := Planet.new()
	d.id = &"delta"
	d.display_name = "Delta"
	d.owner = Faction.SEPARATIST
	d.connections.append(&"beta")
	s.add_planet(d)
	s.get_planet(&"beta").connections.append(&"delta")
	return s


func _retreat_result(id: String, victor: StringName) -> Battle.Result:
	var res := Battle.Result.new()
	res.request_id = id
	res.victor = victor
	res.completed = true
	res.loser_retreats = true
	res.attacker_losses = 99 if victor != Faction.REPUBLIC else 1
	res.defender_losses = 1
	return res


func test_a_retreating_defender_falls_back_home_and_loses_the_world() -> void:
	var s := _retreat_fixture()
	s.get_planet(&"delta").capital_faction = Faction.SEPARATIST
	s.get_planet(&"beta").capital_faction = &""
	var enemy := s.spawn_fleet(Faction.SEPARATIST, &"beta", 3)
	var out := TurnResolver.move_fleet(s, _first_republic_fleet(s).id, &"beta")
	TurnResolver.apply_battle_result(s, _retreat_result(out.request.id, Faction.REPUBLIC))
	equal(s.get_planet(&"beta").owner, Faction.REPUBLIC, "world taken")
	check(s.get_fleet(enemy.id) != null, "enemy fleet survived")
	equal(s.get_fleet(enemy.id).location, &"delta", "back at its home")


func test_a_retreating_attacker_survives_at_home() -> void:
	var s := _retreat_fixture()
	var f := s.spawn_fleet(Faction.SEPARATIST, &"delta", 3)
	s.active_faction = Faction.SEPARATIST
	var out := TurnResolver.move_fleet(s, f.id, &"beta")
	check(out.request == null, "own world, no battle")
	s.active_faction = Faction.REPUBLIC
	var mine := _first_republic_fleet(s)
	var attack := TurnResolver.move_fleet(s, mine.id, &"beta")
	TurnResolver.apply_battle_result(s, _retreat_result(attack.request.id, Faction.SEPARATIST))
	check(s.get_fleet(mine.id) != null, "beaten attacker survived")
	equal(s.get_fleet(mine.id).location, &"alpha", "stayed at its home")
	check(s.get_fleet(mine.id).strength >= 1, "never left at zero")


func test_a_retreating_fleet_is_refunded_if_home_is_full() -> void:
	var s := _retreat_fixture()
	var enemy := s.spawn_fleet(Faction.SEPARATIST, &"beta", 3)
	s.get_planet(&"beta").capital_faction = &""
	s.get_planet(&"delta").capital_faction = Faction.SEPARATIST
	var garrisoned := s.spawn_fleet(Faction.SEPARATIST, &"delta", 2)
	var credits := int(s.credits.get(Faction.SEPARATIST, 0))
	var out := TurnResolver.move_fleet(s, _first_republic_fleet(s).id, &"beta")
	TurnResolver.apply_battle_result(s, _retreat_result(out.request.id, Faction.REPUBLIC))
	is_null(s.get_fleet(enemy.id), "disbanded")
	check(s.get_fleet(garrisoned.id) != null, "the fleet at home is untouched")
	check(int(s.credits.get(Faction.SEPARATIST, 0)) >= credits + TurnResolver.BUY_FLEET_COST, "price refunded")


func test_a_retreating_fleet_loses_its_upgrades() -> void:
	var s := _retreat_fixture()
	var enemy := s.spawn_fleet(Faction.SEPARATIST, &"beta", 9)
	enemy.reinforcement_tier = 3
	enemy.combat_training_level = 2
	s.get_planet(&"beta").capital_faction = &""
	s.get_planet(&"delta").capital_faction = Faction.SEPARATIST
	var out := TurnResolver.move_fleet(s, _first_republic_fleet(s).id, &"beta")
	TurnResolver.apply_battle_result(s, _retreat_result(out.request.id, Faction.REPUBLIC))
	equal(enemy.location, &"delta", "home")
	equal(enemy.strength, TurnResolver.BUY_FLEET_STRENGTH, "base strength")
	equal(enemy.reinforcement_tier, 0)
	equal(enemy.combat_training_level, 0)


func test_losing_a_fleet_pays_a_side_that_cannot_afford_another() -> void:
	for start in [999, 1000]:
		var s := _fixture()
		var out := TurnResolver.move_fleet(s, _first_republic_fleet(s).id, &"beta")
		s.credits[Faction.REPUBLIC] = start
		var res := Battle.Result.new()
		res.request_id = out.request.id
		res.victor = Faction.SEPARATIST
		res.completed = true
		check(TurnResolver.apply_battle_result(s, res), "applied")
		check(s.fleets_owned_by(Faction.REPUBLIC).is_empty(), "the fleet is gone")
		equal(int(s.credits[Faction.REPUBLIC]), 1499 if start == 999 else 1000, "paid only under 1000")


func _lane_fixture(space_battles: bool) -> GalaxyState:
	var s := _fixture()
	var lane := Planet.new()
	lane.id = &"lane"
	lane.display_name = "Lane"
	lane.owner = Faction.NEUTRAL
	lane.capturable = false
	lane.connections.append(&"alpha")
	s.add_planet(lane)
	s.get_planet(&"alpha").connections.append(&"lane")
	s.spawn_fleet(Faction.SEPARATIST, &"lane", 4)
	s.space_battles = space_battles
	return s


func test_meeting_in_empty_space_is_a_space_battle_only_when_enabled() -> void:
	for enabled in [true, false]:
		var s := _lane_fixture(enabled)
		var out := TurnResolver.move_fleet(s, _first_republic_fleet(s).id, &"lane")
		equal(out.status, TurnResolver.MoveStatus.BATTLE_REQUIRED)
		equal(out.request.space_battle, enabled, "space_battle follows the host's option")
		equal(Battle.Request.from_dict(s.pending_battle).space_battle, enabled, "and survives being saved")


func test_a_planet_battle_is_never_a_space_battle() -> void:
	var s := _fixture()
	s.space_battles = true
	var out := TurnResolver.move_fleet(s, _first_republic_fleet(s).id, &"beta")
	check(not out.request.space_battle, "a world is fought on the ground")
