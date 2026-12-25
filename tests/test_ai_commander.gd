extends TestCase


func _planet(s: GalaxyState, id: StringName, owner: StringName, garrison: int, income: int, conns: Array, capital := &"") -> void:
	var p := Planet.new()
	p.id = id
	p.display_name = String(id).capitalize()
	p.owner = owner
	p.garrison = garrison
	p.income = income
	p.capital_faction = capital
	for c in conns:
		p.connections.append(c)
	s.add_planet(p)


func _front(garrison_rep_edge := 2) -> GalaxyState:
	var s := GalaxyState.new()
	s.player_faction = Faction.REPUBLIC
	s.active_faction = Faction.SEPARATIST
	_planet(s, &"cap", Faction.SEPARATIST, 3, 100, [&"neutral_a", &"neutral_b", &"rep_edge"], Faction.SEPARATIST)
	_planet(s, &"neutral_a", Faction.NEUTRAL, 1, 40, [&"cap"])
	_planet(s, &"neutral_b", Faction.NEUTRAL, 1, 90, [&"cap"])
	_planet(s, &"rep_edge", Faction.REPUBLIC, garrison_rep_edge, 100, [&"cap"], Faction.REPUBLIC)
	return s


func test_captures_the_richest_adjacent_neutral() -> void:
	var s := _front()
	s.spawn_fleet(Faction.SEPARATIST, &"cap", 5)
	var actions := AiCommander.plan(s, Faction.SEPARATIST, 1)
	equal(actions.size(), 1, "one order")
	equal(String(actions[0]["type"]), "move")
	equal(String(actions[0]["dest"]), "neutral_b", "the richer neutral world")


func test_attacks_a_weaker_adjacent_enemy_when_no_neutral_is_near() -> void:
	var s := GalaxyState.new()
	s.player_faction = Faction.REPUBLIC
	s.active_faction = Faction.SEPARATIST
	_planet(s, &"cap", Faction.SEPARATIST, 3, 100, [&"rep_edge"], Faction.SEPARATIST)
	_planet(s, &"rep_edge", Faction.REPUBLIC, 2, 100, [&"cap"], Faction.REPUBLIC)
	s.spawn_fleet(Faction.SEPARATIST, &"cap", 5)
	var actions := AiCommander.plan(s, Faction.SEPARATIST, 1)
	equal(actions.size(), 1, "one order")
	equal(String(actions[0]["dest"]), "rep_edge", "attacks the weaker world")


func test_a_mauled_fleet_holds_instead_of_attacking() -> void:
	var s := GalaxyState.new()
	s.player_faction = Faction.REPUBLIC
	s.active_faction = Faction.SEPARATIST
	_planet(s, &"cap", Faction.SEPARATIST, 3, 100, [&"rep_edge"], Faction.SEPARATIST)
	_planet(s, &"rep_edge", Faction.REPUBLIC, 6, 100, [&"cap"], Faction.REPUBLIC)
	s.spawn_fleet(Faction.SEPARATIST, &"cap", 2)
	var actions := AiCommander.plan(s, Faction.SEPARATIST, 1)
	equal(actions.size(), 0, "a strength-2 fleet does not storm a garrison of 6")


func test_a_huge_war_chest_ends_a_standoff() -> void:
	var s := GalaxyState.new()
	s.player_faction = Faction.REPUBLIC
	s.active_faction = Faction.SEPARATIST
	_planet(s, &"cap", Faction.SEPARATIST, 3, 100, [&"rep_edge"], Faction.SEPARATIST)
	_planet(s, &"rep_edge", Faction.REPUBLIC, 2, 100, [&"cap"], Faction.REPUBLIC)
	s.spawn_fleet(Faction.SEPARATIST, &"cap", 4)
	s.spawn_fleet(Faction.REPUBLIC, &"rep_edge", 5)
	var attacks := func() -> bool:
		return AiCommander.plan(s, Faction.SEPARATIST, 1).any(
			func(a): return String(a["type"]) == "move" and String(a["dest"]) == "rep_edge")
	s.credits[Faction.SEPARATIST] = AiCommander.RESTLESS_CREDITS - 1
	check(not attacks.call(), "outmatched: it waits while it still has things to save for")
	s.credits[Faction.SEPARATIST] = AiCommander.RESTLESS_CREDITS
	check(attacks.call(), "with nothing left to wait for, it commits")


func test_does_not_press_a_fight_it_is_losing() -> void:
	var s := GalaxyState.new()
	s.player_faction = Faction.REPUBLIC
	s.active_faction = Faction.SEPARATIST
	_planet(s, &"cap", Faction.SEPARATIST, 3, 100, [&"kamino"], Faction.SEPARATIST)
	_planet(s, &"kamino", Faction.REPUBLIC, 4, 120, [&"cap"], Faction.REPUBLIC)
	s.spawn_fleet(Faction.REPUBLIC, &"kamino", 5)
	s.spawn_fleet(Faction.SEPARATIST, &"cap", 5)
	for a in AiCommander.plan(s, Faction.SEPARATIST, 1):
		check(String(a.get("dest", "")) != "kamino", "holds instead of storming a stronger defence")


func test_does_not_attack_an_even_fleet_fight() -> void:
	var s := GalaxyState.new()
	s.player_faction = Faction.REPUBLIC
	s.active_faction = Faction.SEPARATIST
	_planet(s, &"cap", Faction.SEPARATIST, 3, 100, [&"rep_edge"], Faction.SEPARATIST)
	_planet(s, &"rep_edge", Faction.REPUBLIC, 2, 100, [&"cap"], Faction.REPUBLIC)
	s.spawn_fleet(Faction.REPUBLIC, &"rep_edge", 5)
	s.spawn_fleet(Faction.SEPARATIST, &"cap", 5)
	for a in AiCommander.plan(s, Faction.SEPARATIST, 1):
		check(String(a.get("dest", "")) != "rep_edge", "an even fleet fight is an easy player win — the AI waits")


func test_hard_difficulty_presses_a_tied_fleet_fight_normal_holds() -> void:
	var s := GalaxyState.new()
	s.player_faction = Faction.REPUBLIC
	s.active_faction = Faction.SEPARATIST
	_planet(s, &"cap", Faction.SEPARATIST, 3, 100, [&"rep_edge"], Faction.SEPARATIST)
	_planet(s, &"rep_edge", Faction.REPUBLIC, 0, 100, [&"cap"], Faction.REPUBLIC)
	s.spawn_fleet(Faction.REPUBLIC, &"rep_edge", 5)
	s.spawn_fleet(Faction.SEPARATIST, &"cap", 5)

	s.difficulty = Difficulty.NORMAL
	for a in AiCommander.plan(s, Faction.SEPARATIST, 1):
		check(String(a.get("dest", "")) != "rep_edge", "Normal still waits for a real edge")

	s.difficulty = Difficulty.HARD
	var attacked := false
	for a in AiCommander.plan(s, Faction.SEPARATIST, 1):
		if String(a.get("type", "")) == "move" and String(a.get("dest", "")) == "rep_edge":
			attacked = true
	check(attacked, "Hard presses the same tied fight instead of waiting")


func test_presses_a_garrison_only_world_on_a_low_bar() -> void:
	var s := GalaxyState.new()
	s.player_faction = Faction.REPUBLIC
	s.active_faction = Faction.SEPARATIST
	_planet(s, &"cap", Faction.SEPARATIST, 3, 100, [&"rep_edge"], Faction.SEPARATIST)
	_planet(s, &"rep_edge", Faction.REPUBLIC, 5, 100, [&"cap"], Faction.REPUBLIC)
	s.spawn_fleet(Faction.SEPARATIST, &"cap", 5)
	var hit := false
	for a in AiCommander.plan(s, Faction.SEPARATIST, 1):
		if String(a.get("dest", "")) == "rep_edge":
			hit = true
	check(hit, "no defending fleet → the AI takes the shot")


func test_attacks_once_it_has_a_clear_edge() -> void:
	var s := GalaxyState.new()
	s.player_faction = Faction.REPUBLIC
	s.active_faction = Faction.SEPARATIST
	_planet(s, &"cap", Faction.SEPARATIST, 3, 100, [&"rep_edge"], Faction.SEPARATIST)
	_planet(s, &"rep_edge", Faction.REPUBLIC, 2, 100, [&"cap"], Faction.REPUBLIC)
	var atk := s.spawn_fleet(Faction.SEPARATIST, &"cap", 6)
	atk.reinforcement_tier = 1
	var hit := false
	for a in AiCommander.plan(s, Faction.SEPARATIST, 1):
		if String(a.get("dest", "")) == "rep_edge":
			hit = true
	check(hit, "a strong reinforced fleet against a thin garrison commits")


func test_buys_a_fleet_when_flush_and_under_the_cap() -> void:
	var s := _front()
	s.get_planet(&"neutral_b").owner = Faction.SEPARATIST
	s.spawn_fleet(Faction.SEPARATIST, &"neutral_b", 5)
	s.credits[Faction.SEPARATIST] = 1500
	var actions := AiCommander.plan(s, Faction.SEPARATIST, 1)
	equal(String(actions[0]["type"]), "buy", "buys before moving")


func test_reinforces_its_strongest_fleet_when_very_flush() -> void:
	var s := _front()
	s.spawn_fleet(Faction.SEPARATIST, &"neutral_a", 3)
	var strong := s.spawn_fleet(Faction.SEPARATIST, &"neutral_b", 6)
	s.credits[Faction.SEPARATIST] = 6000
	var reinforce: Dictionary = {}
	for a in AiCommander.plan(s, Faction.SEPARATIST, 1):
		if String(a["type"]) == "reinforce":
			reinforce = a
	check(not reinforce.is_empty(), "invests in reinforcements with cash to spare")
	equal(String(reinforce.get("fleet_id", "")), String(strong.id), "picks the strongest fleet")


func test_does_not_reinforce_when_only_modestly_funded() -> void:
	var s := _front()
	s.spawn_fleet(Faction.SEPARATIST, &"neutral_b", 5)
	s.credits[Faction.SEPARATIST] = 1200
	for a in AiCommander.plan(s, Faction.SEPARATIST, 1):
		check(String(a["type"]) != "reinforce", "keeps the fleet buffer intact")


func test_does_not_reinforce_with_no_fleets() -> void:
	var s := _front()
	s.credits[Faction.SEPARATIST] = 9000
	for a in AiCommander.plan(s, Faction.SEPARATIST, 1):
		check(String(a["type"]) != "reinforce", "nothing to reinforce")


func test_does_not_buy_at_the_fleet_cap() -> void:
	var s := _front()
	s.get_planet(&"neutral_a").owner = Faction.SEPARATIST
	s.get_planet(&"neutral_b").owner = Faction.SEPARATIST
	s.spawn_fleet(Faction.SEPARATIST, &"neutral_a", 5)
	s.spawn_fleet(Faction.SEPARATIST, &"neutral_b", 5)
	s.spawn_fleet(Faction.SEPARATIST, &"cap", 5)
	s.credits[Faction.SEPARATIST] = 9000
	for a in AiCommander.plan(s, Faction.SEPARATIST, 1):
		check(String(a["type"]) != "buy", "already at the three-fleet cap")


func test_will_not_march_a_fleet_onto_one_of_its_own() -> void:
	var s := GalaxyState.new()
	s.player_faction = Faction.REPUBLIC
	s.active_faction = Faction.SEPARATIST
	_planet(s, &"rear", Faction.SEPARATIST, 2, 50, [&"mid"], Faction.SEPARATIST)
	_planet(s, &"mid", Faction.SEPARATIST, 2, 60, [&"rear", &"front"])
	_planet(s, &"front", Faction.REPUBLIC, 2, 100, [&"mid"], Faction.REPUBLIC)
	s.spawn_fleet(Faction.SEPARATIST, &"rear", 5)
	s.spawn_fleet(Faction.SEPARATIST, &"mid", 5)
	var actions := AiCommander.plan(s, Faction.SEPARATIST, 1)
	for a in actions:
		check(String(a["dest"]) != "mid", "the rear fleet is not marched onto occupied mid")


func test_does_not_buy_when_poor() -> void:
	var s := _front()
	s.spawn_fleet(Faction.SEPARATIST, &"cap", 5)
	s.credits[Faction.SEPARATIST] = 600
	for a in AiCommander.plan(s, Faction.SEPARATIST, 1):
		check(String(a["type"]) != "buy", "no purchase on a thin treasury")


func test_does_not_buy_without_holding_the_capital() -> void:
	var s := _front()
	s.get_planet(&"cap").owner = Faction.REPUBLIC
	s.spawn_fleet(Faction.SEPARATIST, &"neutral_a", 5)
	s.credits[Faction.SEPARATIST] = 5000
	for a in AiCommander.plan(s, Faction.SEPARATIST, 1):
		check(String(a["type"]) != "buy", "cannot muster with the capital lost")


func test_reinforces_once_when_very_flush() -> void:
	var s := _front()
	s.spawn_fleet(Faction.SEPARATIST, &"neutral_a", 3)
	s.spawn_fleet(Faction.SEPARATIST, &"neutral_b", 6)
	s.credits[Faction.SEPARATIST] = 12000
	var reinforces := 0
	for a in AiCommander.plan(s, Faction.SEPARATIST, 1):
		if String(a["type"]) == "reinforce":
			reinforces += 1
	equal(reinforces, 1, "one reinforcement per fleet per turn, however flush")


func test_keeps_a_reserve_when_only_modestly_funded() -> void:
	var s := _front()
	s.spawn_fleet(Faction.SEPARATIST, &"neutral_b", 6)
	s.credits[Faction.SEPARATIST] = 900
	var reinforces := 0
	for a in AiCommander.plan(s, Faction.SEPARATIST, 1):
		if String(a["type"]) == "reinforce":
			reinforces += 1
	check(reinforces <= 1, "keeps the reserve intact rather than double-reinforcing")


func test_will_not_storm_a_reinforced_fleet_with_an_un_kitted_one() -> void:
	var s := GalaxyState.new()
	s.player_faction = Faction.REPUBLIC
	s.active_faction = Faction.SEPARATIST
	_planet(s, &"cap", Faction.SEPARATIST, 3, 100, [&"rep_edge"], Faction.SEPARATIST)
	_planet(s, &"rep_edge", Faction.REPUBLIC, 2, 100, [&"cap"], Faction.REPUBLIC)
	var def := s.spawn_fleet(Faction.REPUBLIC, &"rep_edge", 3)
	def.reinforcement_tier = 3
	s.spawn_fleet(Faction.SEPARATIST, &"cap", 5)
	for a in AiCommander.plan(s, Faction.SEPARATIST, 1):
		check(String(a.get("dest", "")) != "rep_edge", "does not charge the reinforced defence")


func test_still_attacks_a_reinforced_fleet_when_its_own_is_a_match() -> void:
	var s := GalaxyState.new()
	s.player_faction = Faction.REPUBLIC
	s.active_faction = Faction.SEPARATIST
	_planet(s, &"cap", Faction.SEPARATIST, 3, 100, [&"rep_edge"], Faction.SEPARATIST)
	_planet(s, &"rep_edge", Faction.REPUBLIC, 2, 100, [&"cap"], Faction.REPUBLIC)
	var def := s.spawn_fleet(Faction.REPUBLIC, &"rep_edge", 3)
	def.reinforcement_tier = 2
	var atk := s.spawn_fleet(Faction.SEPARATIST, &"cap", 6)
	atk.reinforcement_tier = 3
	var hit := false
	for a in AiCommander.plan(s, Faction.SEPARATIST, 1):
		if String(a.get("dest", "")) == "rep_edge":
			hit = true
	check(hit, "a kitted attacker still presses")


func test_reinforces_the_front_line_fleet_first() -> void:
	var s := GalaxyState.new()
	s.player_faction = Faction.REPUBLIC
	s.active_faction = Faction.SEPARATIST
	_planet(s, &"cap", Faction.SEPARATIST, 3, 100, [&"mid"], Faction.SEPARATIST)
	_planet(s, &"mid", Faction.SEPARATIST, 2, 60, [&"cap", &"front"])
	_planet(s, &"front", Faction.REPUBLIC, 4, 100, [&"mid"], Faction.REPUBLIC)
	s.spawn_fleet(Faction.SEPARATIST, &"cap", 8)
	var edge := s.spawn_fleet(Faction.SEPARATIST, &"mid", 4)
	s.credits[Faction.SEPARATIST] = 6000
	var reinforced := ""
	for a in AiCommander.plan(s, Faction.SEPARATIST, 1):
		if String(a["type"]) == "reinforce":
			reinforced = String(a["fleet_id"])
	equal(reinforced, String(edge.id), "the front-line fleet gets the reinforcement, not the rear one")


func test_advances_toward_the_enemy_when_nothing_is_adjacent() -> void:
	var s := GalaxyState.new()
	s.player_faction = Faction.REPUBLIC
	s.active_faction = Faction.SEPARATIST
	_planet(s, &"rear", Faction.SEPARATIST, 2, 50, [&"cap"], Faction.SEPARATIST)
	_planet(s, &"cap", Faction.SEPARATIST, 2, 100, [&"rear", &"front"])
	_planet(s, &"front", Faction.REPUBLIC, 2, 100, [&"cap"], Faction.REPUBLIC)
	s.spawn_fleet(Faction.SEPARATIST, &"rear", 5)
	var actions := AiCommander.plan(s, Faction.SEPARATIST, 1)
	equal(actions.size(), 1, "one order")
	equal(String(actions[0]["dest"]), "cap", "steps one hop toward the front")


func test_plan_is_deterministic_even_with_a_tie() -> void:
	var a := _front()
	a.get_planet(&"neutral_a").income = 90
	a.spawn_fleet(Faction.SEPARATIST, &"cap", 5)
	var b := GalaxyState.from_dict(a.to_dict())
	equal(AiCommander.plan(a, Faction.SEPARATIST, 42), AiCommander.plan(b, Faction.SEPARATIST, 42), "same state and seed, same plan")


func test_plan_does_not_mutate_the_state() -> void:
	var s := _front()
	s.spawn_fleet(Faction.SEPARATIST, &"cap", 5)
	s.credits[Faction.SEPARATIST] = 1500
	var snapshot := s.to_dict()
	AiCommander.plan(s, Faction.SEPARATIST, 1)
	equal(s.to_dict(), snapshot, "planning is read-only")


func _attacks(train_level: int) -> bool:
	var s := GalaxyState.new()
	s.player_faction = Faction.REPUBLIC
	s.active_faction = Faction.SEPARATIST
	_planet(s, &"cap", Faction.SEPARATIST, 3, 100, [&"rep_edge"], Faction.SEPARATIST)
	_planet(s, &"rep_edge", Faction.REPUBLIC, 2, 100, [&"cap"], Faction.REPUBLIC)
	s.spawn_fleet(Faction.REPUBLIC, &"rep_edge", 4)
	var atk := s.spawn_fleet(Faction.SEPARATIST, &"cap", 5)
	atk.combat_training_level = train_level
	for a in AiCommander.plan(s, Faction.SEPARATIST, 1):
		if String(a.get("dest", "")) == "rep_edge":
			return true
	return false


func test_combat_training_makes_the_ai_press_an_attack_it_would_otherwise_skip() -> void:
	check(not _attacks(0), "strength 5, untrained, vs a defence of 6 → holds")
	check(_attacks(2), "the same fleet with Combat Training II commits — its bots out-shoot the defence")


func test_the_ai_invests_in_combat_training() -> void:
	var s := _front()
	s.spawn_fleet(Faction.SEPARATIST, &"cap", 6)
	s.credits[Faction.SEPARATIST] = 6000
	var trains := 0
	for a in AiCommander.plan(s, Faction.SEPARATIST, 1):
		if String(a["type"]) == "train":
			trains += 1
	check(trains >= 1, "a flush AI invests in its fleet's aim, not only bot count")


func test_marches_toward_the_richer_undefended_world_further_out() -> void:
	var s := GalaxyState.new()
	s.player_faction = Faction.REPUBLIC
	s.active_faction = Faction.SEPARATIST
	_planet(s, &"home", Faction.SEPARATIST, 3, 80, [&"fork"], Faction.SEPARATIST)
	_planet(s, &"fork", Faction.SEPARATIST, 1, 40, [&"home", &"poor", &"rich"])
	_planet(s, &"poor", Faction.NEUTRAL, 1, 30, [&"fork"])
	_planet(s, &"rich", Faction.NEUTRAL, 1, 120, [&"fork"])
	s.spawn_fleet(Faction.SEPARATIST, &"home", 5)
	var dest := ""
	for a in AiCommander.plan(s, Faction.SEPARATIST, 1):
		if String(a["type"]) == "move":
			dest = String(a["dest"])
	equal(dest, "fork", "steps toward the fork that leads to the richer neutral, not just any hop")


func test_a_clearly_better_target_wins_regardless_of_seed() -> void:
	for seed in range(1, 15):
		var s := GalaxyState.new()
		s.player_faction = Faction.REPUBLIC
		s.active_faction = Faction.SEPARATIST
		_planet(s, &"home", Faction.SEPARATIST, 3, 80, [&"fork"], Faction.SEPARATIST)
		_planet(s, &"fork", Faction.SEPARATIST, 1, 40, [&"home", &"poor", &"rich"])
		_planet(s, &"poor", Faction.NEUTRAL, 1, 30, [&"fork"])
		_planet(s, &"rich", Faction.NEUTRAL, 1, 120, [&"fork"])
		s.spawn_fleet(Faction.SEPARATIST, &"home", 5)
		var dest := ""
		for a in AiCommander.plan(s, Faction.SEPARATIST, seed):
			if String(a["type"]) == "move":
				dest = String(a["dest"])
		equal(dest, "fork", "seed %d still prefers the richer branch" % seed)


func test_near_tied_reachable_targets_vary_by_seed() -> void:
	var seen := {}
	for seed in range(1, 30):
		var s := GalaxyState.new()
		s.player_faction = Faction.REPUBLIC
		s.active_faction = Faction.SEPARATIST
		_planet(s, &"home", Faction.SEPARATIST, 3, 80, [&"hop_a", &"hop_b"], Faction.SEPARATIST)
		_planet(s, &"hop_a", Faction.SEPARATIST, 1, 10, [&"home", &"a"])
		_planet(s, &"hop_b", Faction.SEPARATIST, 1, 10, [&"home", &"b"])
		_planet(s, &"a", Faction.NEUTRAL, 1, 100, [&"hop_a"])
		_planet(s, &"b", Faction.NEUTRAL, 1, 105, [&"hop_b"])
		s.spawn_fleet(Faction.SEPARATIST, &"home", 5)
		for act in AiCommander.plan(s, Faction.SEPARATIST, seed):
			if String(act["type"]) == "move":
				seen[String(act["dest"])] = true
	check(seen.has("hop_a") and seen.has("hop_b"),
		"near-equal targets resolve differently across seeds, not the same way every time")


func test_guards_a_capital_an_enemy_fleet_is_closing_on_instead_of_grabbing_a_neutral() -> void:
	var s := GalaxyState.new()
	s.player_faction = Faction.REPUBLIC
	s.active_faction = Faction.SEPARATIST
	_planet(s, &"cap", Faction.SEPARATIST, 3, 120, [&"mid"], Faction.SEPARATIST)
	_planet(s, &"mid", Faction.NEUTRAL, 1, 90, [&"cap", &"rep"])
	_planet(s, &"rep", Faction.REPUBLIC, 2, 100, [&"mid"], Faction.REPUBLIC)
	s.spawn_fleet(Faction.REPUBLIC, &"rep", 6)
	s.spawn_fleet(Faction.SEPARATIST, &"cap", 5)
	for a in AiCommander.plan(s, Faction.SEPARATIST, 1):
		check(String(a.get("dest", "")) != "mid", "the lone capital fleet holds rather than leave the capital open")


func test_recalls_the_nearest_fleet_to_an_undefended_capital() -> void:
	var s := GalaxyState.new()
	s.player_faction = Faction.REPUBLIC
	s.active_faction = Faction.SEPARATIST
	_planet(s, &"cap", Faction.SEPARATIST, 3, 100, [&"near", &"mid"], Faction.SEPARATIST)
	_planet(s, &"near", Faction.SEPARATIST, 1, 20, [&"cap"])
	_planet(s, &"mid", Faction.SEPARATIST, 1, 20, [&"cap", &"far"])
	_planet(s, &"far", Faction.SEPARATIST, 1, 20, [&"mid"])
	s.spawn_fleet(Faction.SEPARATIST, &"near", 5)
	s.spawn_fleet(Faction.SEPARATIST, &"far", 5)
	var actions := AiCommander.plan(s, Faction.SEPARATIST, 1)
	equal(actions.size(), 1, "only the nearer fleet is recalled — nothing else to do for either")
	equal(String(actions[0]["dest"]), "cap", "heads straight for the empty capital")


func test_does_not_recall_its_only_fleet_from_a_neutral_grab() -> void:
	var s := GalaxyState.new()
	s.player_faction = Faction.REPUBLIC
	s.active_faction = Faction.SEPARATIST
	_planet(s, &"cap", Faction.SEPARATIST, 3, 100, [&"a"], Faction.SEPARATIST)
	_planet(s, &"a", Faction.SEPARATIST, 1, 20, [&"cap", &"b"])
	_planet(s, &"b", Faction.NEUTRAL, 1, 50, [&"a"])
	s.spawn_fleet(Faction.SEPARATIST, &"a", 5)
	var actions := AiCommander.plan(s, Faction.SEPARATIST, 1)
	equal(actions.size(), 1)
	equal(String(actions[0]["dest"]), "b", "a lone fleet is left free to expand, not recalled home")


func test_an_interior_world_is_left_to_advance() -> void:
	var s := GalaxyState.new()
	s.player_faction = Faction.REPUBLIC
	s.active_faction = Faction.SEPARATIST
	_planet(s, &"back", Faction.SEPARATIST, 2, 50, [&"core"], Faction.SEPARATIST)
	_planet(s, &"core", Faction.SEPARATIST, 2, 60, [&"back", &"edge"])
	_planet(s, &"edge", Faction.NEUTRAL, 1, 100, [&"core"])
	s.spawn_fleet(Faction.SEPARATIST, &"core", 5)
	var dest := ""
	for a in AiCommander.plan(s, Faction.SEPARATIST, 1):
		if String(a["type"]) == "move":
			dest = String(a["dest"])
	equal(dest, "edge", "an interior fleet is free to roll out and take the neutral")
