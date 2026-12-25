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
	s.add_planet(a)

	var b := Planet.new()
	b.id = &"beta"
	b.display_name = "Beta"
	b.owner = Faction.SEPARATIST
	b.income = 80
	b.garrison = 2
	b.connections.append(&"alpha")
	s.add_planet(b)

	s.spawn_fleet(Faction.REPUBLIC, &"alpha", 5)
	s.spawn_fleet(Faction.SEPARATIST, &"beta", 4)
	return s


func test_ownership_queries() -> void:
	var s := _fixture()
	equal(s.planets_owned_by(Faction.REPUBLIC).size(), 1, "republic planets")
	equal(s.planets_owned_by(Faction.SEPARATIST).size(), 1, "separatist planets")
	equal(s.fleets_at(&"alpha").size(), 1, "fleets at alpha")


func test_income_sums_owned_planets() -> void:
	var s := _fixture()
	equal(s.income_for(Faction.REPUBLIC), 200)
	equal(s.income_for(Faction.SEPARATIST), 160)


func test_income_scales_with_the_number_of_worlds_held() -> void:
	var s := _fixture()

	var g := Planet.new()
	g.id = &"gamma"
	g.display_name = "Gamma"
	g.owner = Faction.REPUBLIC
	g.income = 50
	s.add_planet(g)

	var d := Planet.new()
	d.id = &"delta"
	d.display_name = "Delta"
	d.owner = Faction.REPUBLIC
	d.income = 30
	s.add_planet(d)

	equal(s.income_for(Faction.REPUBLIC), 540, "base 180: doubled, plus half for each of two extra worlds")
	equal(s.income_for(Faction.SEPARATIST), 160, "still one world")


func test_income_multiplier_caps_past_four_worlds() -> void:
	var s := _fixture()

	for i in range(4):
		var p := Planet.new()
		p.id = StringName("extra_%d" % i)
		p.display_name = "Extra %d" % i
		p.owner = Faction.REPUBLIC
		p.income = 10
		s.add_planet(p)

	equal(s.income_for(Faction.REPUBLIC), 490,
		"multiplier capped even though five worlds are owned")


func test_income_is_hard_capped_per_turn() -> void:
	var s := _fixture()
	for i in range(3):
		var p := Planet.new()
		p.id = StringName("rich_%d" % i)
		p.owner = Faction.REPUBLIC
		p.income = 150
		s.add_planet(p)
	equal(s.income_for(Faction.REPUBLIC), GalaxyState.INCOME_CAP,
		"four rich worlds stop at 1000")
	var extra := Planet.new()
	extra.id = &"rich_extra"
	extra.owner = Faction.REPUBLIC
	extra.income = 100
	s.add_planet(extra)
	equal(s.income_for(Faction.REPUBLIC), GalaxyState.INCOME_CAP, "fifth world adds nothing")


func test_income_ignores_space_lanes() -> void:
	var s := _fixture()

	var lane := Planet.new()
	lane.id = &"lane"
	lane.display_name = "Hyperlane"
	lane.capturable = false
	lane.owner = Faction.REPUBLIC
	lane.income = 500
	s.add_planet(lane)

	equal(s.income_for(Faction.REPUBLIC), 200, "lane neither adds income nor bumps the multiplier")


func test_fleet_ids_are_unique() -> void:
	var s := _fixture()
	var third := s.spawn_fleet(Faction.REPUBLIC, &"alpha", 2)
	equal(s.fleets.size(), 3, "three distinct fleets")
	check(third.id != &"", "spawned fleet has an id")


func test_no_victor_while_both_capitals_stand() -> void:
	var s := _fixture()
	s.get_planet(&"alpha").capital_faction = Faction.REPUBLIC
	s.get_planet(&"beta").capital_faction = Faction.SEPARATIST
	equal(s.victor(), Faction.NEUTRAL)
	check(not s.is_over(), "war still running")


func test_victor_when_a_capital_is_captured() -> void:
	var s := _fixture()
	s.get_planet(&"alpha").capital_faction = Faction.REPUBLIC
	s.get_planet(&"beta").capital_faction = Faction.SEPARATIST
	s.get_planet(&"beta").owner = Faction.REPUBLIC
	equal(s.victor(), Faction.REPUBLIC, "took the enemy capital")
	check(s.is_over(), "war decided")


func test_no_victor_without_capitals_defined() -> void:
	var s := _fixture()
	s.get_planet(&"beta").owner = Faction.REPUBLIC
	equal(s.victor(), Faction.NEUTRAL, "holding ground is not a win by itself")


func test_serialisation_round_trip() -> void:
	var s := _fixture()
	s.turn = 7
	s.credits[Faction.REPUBLIC] = 450
	var restored := GalaxyState.from_dict(s.to_dict())
	equal(restored.turn, 7, "turn survives")
	equal(int(restored.credits[Faction.REPUBLIC]), 450, "credits survive")
	equal(restored.planets.size(), 2, "planet count survives")
	equal(restored.fleets.size(), 2, "fleet count survives")
	equal(restored.get_planet(&"beta").owner, Faction.SEPARATIST, "ownership survives")
	check(restored.get_planet(&"alpha").is_connected_to(&"beta"), "hyperlanes survive")

	s.get_planet(&"beta").capturable = false
	s.get_planet(&"alpha").home_defence = true
	var r2 := GalaxyState.from_dict(s.to_dict())
	check(not r2.get_planet(&"beta").capturable, "capturable survives")
	check(r2.get_planet(&"alpha").home_defence, "home_defence survives")

	var fleet: Fleet = s.fleets_owned_by(Faction.SEPARATIST)[0]
	fleet.reinforcement_tier = 2
	var back := GalaxyState.from_dict(s.to_dict()).get_fleet(fleet.id)
	equal(back.reinforcement_tier, 2, "per-fleet reinforcement tier survives")


func test_fleet_upgrades_round_trip() -> void:
	var s := _fixture()
	var f: Fleet = s.fleets_owned_by(Faction.REPUBLIC)[0]
	f.reinforcement_tier = 3
	f.combat_training_level = 2
	var bf := GalaxyState.from_dict(s.to_dict()).get_fleet(f.id)
	equal(bf.reinforcement_tier, 3, "reinforcement tier survives a save round-trip")
	equal(bf.combat_training_level, 2, "Combat Training level survives a save round-trip")


func test_campaign_id_round_trips_and_defaults() -> void:
	var s := _fixture()
	s.campaign_id = &"galactic_civil_war"
	equal(GalaxyState.from_dict(s.to_dict()).campaign_id, &"galactic_civil_war", "campaign survives a save")
	var d := s.to_dict()
	d.erase("campaign_id")
	equal(GalaxyState.from_dict(d).campaign_id, &"clone_wars", "a save from before multi-campaign is Clone Wars")


func test_two_player_round_trips_and_defaults() -> void:
	var s := _fixture()
	s.two_player = true
	check(GalaxyState.from_dict(s.to_dict()).two_player, "two_player survives a save")
	var d := s.to_dict()
	d.erase("two_player")
	check(not GalaxyState.from_dict(d).two_player, "a save from before hotseat mode defaults to single player")


func test_difficulty_round_trips() -> void:
	var s := _fixture()
	s.difficulty = Difficulty.HARD
	equal(GalaxyState.from_dict(s.to_dict()).difficulty, Difficulty.HARD, "difficulty survives a save")
	s.difficulty = &"nonsense"
	equal(GalaxyState.from_dict(s.to_dict()).difficulty, Difficulty.DEFAULT, "a bad value normalises to the default")


func test_difficulty_bonus_curve() -> void:
	equal(Difficulty.ai_starting_bonus(Difficulty.EASY), 0, "even start on Easy")
	equal(Difficulty.ai_starting_bonus(Difficulty.NORMAL), 600)
	equal(Difficulty.ai_starting_bonus(Difficulty.HARD), 1000)
	check(Difficulty.ai_starting_bonus(Difficulty.HARD) > Difficulty.ai_starting_bonus(Difficulty.NORMAL), "monotonic")


func test_difficulty_income_bonus_curve() -> void:
	equal(Difficulty.ai_income_bonus(Difficulty.EASY), 0, "no recurring edge on Easy")
	equal(Difficulty.ai_income_bonus(Difficulty.NORMAL), 75)
	equal(Difficulty.ai_income_bonus(Difficulty.HARD), 150)
	check(Difficulty.ai_income_bonus(Difficulty.HARD) > Difficulty.ai_income_bonus(Difficulty.NORMAL), "monotonic")


func test_turn_and_ai_state_round_trips() -> void:
	var s := _fixture()
	s.active_faction = Faction.SEPARATIST
	s.campaign_seed = 9182
	s.ai_plan = [{"type": "move", "fleet_id": "fleet_2", "dest": "alpha"}, {"type": "buy"}]
	var restored := GalaxyState.from_dict(s.to_dict())
	equal(restored.active_faction, Faction.SEPARATIST, "active faction survives")
	equal(restored.campaign_seed, 9182, "campaign seed survives")
	equal(restored.ai_plan.size(), 2, "queued AI actions survive")
	equal(String(restored.ai_plan[0]["dest"]), "alpha", "action payload survives")


func test_capital_lookup() -> void:
	var s := _fixture()
	s.get_planet(&"alpha").capital_faction = Faction.REPUBLIC
	equal(s.capital_for(Faction.REPUBLIC).id, &"alpha", "finds the capital")
	is_null(s.capital_for(Faction.SEPARATIST), "no capital for the other side")


func test_battle_and_capture_stats_default_to_zero_and_accumulate() -> void:
	var s := _fixture()
	equal(s.battles_won_by(Faction.REPUBLIC), 0, "no battles fought yet")
	equal(s.battles_lost_by(Faction.REPUBLIC), 0)
	equal(s.worlds_captured_by(Faction.REPUBLIC), 0)

	s.record_battle_result(Faction.REPUBLIC, Faction.SEPARATIST)
	s.record_battle_result(Faction.REPUBLIC, Faction.SEPARATIST)
	s.record_world_captured(Faction.REPUBLIC)
	equal(s.battles_won_by(Faction.REPUBLIC), 2, "two wins accumulate")
	equal(s.battles_lost_by(Faction.SEPARATIST), 2, "the other side's losses accumulate")
	equal(s.battles_won_by(Faction.SEPARATIST), 0, "no cross-contamination")
	equal(s.worlds_captured_by(Faction.REPUBLIC), 1)


func test_battle_and_capture_stats_round_trip_and_default_on_an_old_save() -> void:
	var s := _fixture()
	s.record_battle_result(Faction.REPUBLIC, Faction.SEPARATIST)
	s.record_world_captured(Faction.REPUBLIC)
	var restored := GalaxyState.from_dict(s.to_dict())
	equal(restored.battles_won_by(Faction.REPUBLIC), 1, "battle wins survive a save")
	equal(restored.battles_lost_by(Faction.SEPARATIST), 1, "battle losses survive a save")
	equal(restored.worlds_captured_by(Faction.REPUBLIC), 1, "captures survive a save")

	var d := s.to_dict()
	d.erase("battles_won")
	d.erase("battles_lost")
	d.erase("worlds_captured")
	var old := GalaxyState.from_dict(d)
	equal(old.battles_won_by(Faction.REPUBLIC), 0, "a save from before stat tracking defaults to zero")
	equal(old.worlds_captured_by(Faction.REPUBLIC), 0)


func test_copy_is_independent() -> void:
	var s := _fixture()
	var c := s.copy()
	c.get_planet(&"alpha").owner = Faction.SEPARATIST
	equal(s.get_planet(&"alpha").owner, Faction.REPUBLIC, "original is untouched")


func test_capture_all_ignores_capitals_until_every_world_is_held() -> void:
	var s := _fixture()
	s.capture_all = true
	s.get_planet(&"alpha").capital_faction = Faction.REPUBLIC
	s.get_planet(&"beta").capital_faction = Faction.SEPARATIST
	s.get_planet(&"beta").owner = Faction.REPUBLIC
	var gamma := Planet.new()
	gamma.id = &"gamma"
	gamma.owner = Faction.SEPARATIST
	s.add_planet(gamma)
	equal(s.victor(), Faction.NEUTRAL, "a lost capital does not end the war")
	gamma.owner = Faction.REPUBLIC
	equal(s.victor(), Faction.REPUBLIC, "holding every world wins")
	gamma.owner = Faction.NEUTRAL
	equal(s.victor(), Faction.NEUTRAL, "an unclaimed world is not held")


func test_capture_all_skips_space_lanes_and_round_trips() -> void:
	var s := _fixture()
	s.capture_all = true
	s.get_planet(&"beta").owner = Faction.REPUBLIC
	var lane := Planet.new()
	lane.id = &"lane"
	lane.capturable = false
	lane.owner = Faction.NEUTRAL
	s.add_planet(lane)
	equal(s.victor(), Faction.REPUBLIC, "lanes are not worlds")
	check(GalaxyState.from_dict(s.to_dict()).capture_all, "the setting survives a save")
	check(not GalaxyState.from_dict(_fixture().to_dict()).capture_all, "off by default")


func test_a_faction_without_its_capital_cannot_buy_fleets() -> void:
	var s := _fixture()
	s.capture_all = true
	s.get_planet(&"alpha").capital_faction = Faction.REPUBLIC
	s.get_planet(&"alpha").owner = Faction.SEPARATIST
	s.credits[Faction.REPUBLIC] = 5000
	check(not TurnResolver.buy_fleet(s, Faction.REPUBLIC).ok, "no home world, no new fleets")


func test_space_battles_option_round_trips() -> void:
	var s := GalaxyState.new()
	check(not s.space_battles, "off by default")
	s.space_battles = true
	check(GalaxyState.from_dict(s.to_dict()).space_battles, "saved and restored")
