extends TestCase


func _planet(owner := Faction.SEPARATIST) -> Planet:
	var p := Planet.new()
	p.id = &"naboo"
	p.display_name = "Naboo"
	p.owner = owner
	p.garrison = 3
	p.map_pool.append("naboo_supremacy")
	p.map_pool.append("naboo_ga")
	p.map_pool.append("naboo_blast")
	return p


func _request() -> Battle.Request:
	var r := Battle.Request.new()
	r.id = Battle.make_request_id(1, &"naboo", &"fleet_1")
	r.planet_id = &"naboo"
	r.attacker = Faction.REPUBLIC
	r.defender = Faction.SEPARATIST
	r.attacker_fleet_id = &"fleet_1"
	r.attacker_strength = 5
	r.defender_strength = 3
	r.turn = 1
	return r


func _fleet_request() -> Battle.Request:
	var r := _request()
	r.defender_fleet_strength = 4
	r.defender_strength = 7
	return r


func _catalog(fleet_mode := "Mode1", garrison_mode := "Blast") -> Dictionary:
	return {
		"schema_verified": true,
		"maps": [
			{"key": "naboo_supremacy", "planet": "naboo", "trigger": "fleet", "mode": "supremacy",
				"frostbite_mode": fleet_mode, "level_path": "S7_2/Levels/Naboo_03/Naboo_03", "team_one_faction": "republic"},
			{"key": "naboo_ga", "planet": "naboo", "trigger": "garrison", "held_by": "republic", "mode": "galactic_assault",
				"frostbite_mode": "PlanetaryBattles", "level_path": "Levels/MP/Naboo_01/Naboo_01", "team_one_faction": "republic"},
			{"key": "naboo_blast", "planet": "naboo", "trigger": "garrison", "held_by": "separatist", "mode": "blast",
				"frostbite_mode": garrison_mode, "level_path": "Levels/MP/Naboo_01/Naboo_blast", "team_one_faction": "republic"},
		],
	}


func _placeholder_catalog() -> Dictionary:
	var c := _catalog()
	c["maps"][0]["level_path"] = "PLACEHOLDER/naboo"
	c["maps"][0]["frostbite_mode"] = "PLACEHOLDER_CS"
	return c


func test_a_human_takes_an_ais_slot() -> void:
	equal(KyberBridge.reserve_human_slots(24, 24, 1, 0), [23, 24], "single player: 23 AI + you vs 24 AI")
	equal(KyberBridge.reserve_human_slots(24, 24, 0, 1), [24, 23], "on the other team")
	equal(KyberBridge.reserve_human_slots(20, 20, 1, 1), [19, 19], "online: a human each side")
	equal(KyberBridge.reserve_human_slots(8, 8, 1, 0), [7, 8], "co-op 8 slots -> 7 AI + you vs 8")
	equal(KyberBridge.reserve_human_slots(1, 1, 1, 1), [1, 1], "never below one bot")


func test_hero_spawn_probability_starts_low_and_rises_with_the_ai_fleets_tier() -> void:
	var p0 := KyberBridge.hero_spawn_probability(0)
	check(p0 > 0.0 and p0 < 0.10, "tier 0 (or a garrison) starts low but not zero — heroes DO spawn")
	for t in 3:
		check(KyberBridge.hero_spawn_probability(t + 1) > KyberBridge.hero_spawn_probability(t),
			"tier %d -> %d raises it" % [t, t + 1])
	check(KyberBridge.hero_spawn_probability(99) <= 1.0, "clamped to a valid probability")
	check(KyberBridge.hero_spawn_probability(0, true) >= 0.25,
		"two-player has no AI fleet to key off — a fixed, reasonably high value")
	equal(KyberBridge.hero_spawn_probability(0, true), KyberBridge.hero_spawn_probability(3, true),
		"two-player ignores tiers")


func test_fleet_bots_scale_with_reinforcement_tier() -> void:
	equal(KyberBridge.fleet_bots(0), 20, "a base fleet")
	equal(KyberBridge.fleet_bots(1), 24)
	equal(KyberBridge.fleet_bots(3), 32)
	equal(KyberBridge.fleet_bots(9), 32, "clamped to the default cap")
	equal(KyberBridge.fleet_bots(0, "galactic_assault"), 20)
	equal(KyberBridge.fleet_bots(9, "galactic_assault"), 24, "GA caps at 24")
	equal(KyberBridge.fleet_bots(0, "blast"), 14)
	equal(KyberBridge.fleet_bots(9, "blast"), 20, "Blast caps at 20")
	equal(KyberBridge.fleet_bots(0, "extraction"), 8, "Extraction is ~8v8…")
	equal(KyberBridge.fleet_bots(2, "extraction"), 12, "…scaling to 12 with fleet power, capped")


func test_coop_bots_use_the_player_ceiling_and_scale_the_enemy() -> void:
	equal(KyberBridge.fleet_bots(0, "coop"), 8)
	equal(KyberBridge.fleet_bots(9, "coop"), 8, "the human side never requests past its cap")
	equal(KyberBridge.garrison_bots("coop"), 8)
	equal(KyberBridge.defender_bots(false, 0, "coop", false), 8)
	equal(KyberBridge.defender_bots(true, 9, "coop", false), 8)
	equal(KyberBridge.coop_enemy_bots(0), 10, "enemy level 1")
	equal(KyberBridge.coop_enemy_bots(1), 12, "enemy level 2")
	equal(KyberBridge.coop_enemy_bots(2), 14, "enemy level 3")
	equal(KyberBridge.coop_enemy_bots(3), 16, "enemy level 4")
	equal(KyberBridge.coop_enemy_bots(9), 16, "never past 16")


func test_coop_player_bots_are_sharper_than_their_normal_curve() -> void:
	for t in 4:
		check(KyberBridge.team_aim(true, t, true) < KyberBridge.team_aim(true, t),
			"co-op player boost at training %d" % t)
	equal(KyberBridge.team_aim(true, 0, true), 1.1, "co-op player base aim noise")
	equal(KyberBridge.team_aim(true, 3, true), 0.25, "top training reaches the floor")
	check(KyberBridge.team_aim(true, 0, true) < KyberBridge.team_aim(false, 0),
		"untrained co-op teammate is more accurate than an untrained enemy bot")


func test_coop_enemy_aim_is_eased_one_step() -> void:
	equal(KyberBridge.team_aim(false, 0, true), 2.25, "untrained co-op enemy")
	equal(KyberBridge.team_aim(false, 1, true), 1.75, "co-op enemy, Combat Training I")
	for t in 4:
		check(KyberBridge.team_aim(false, t, true) > KyberBridge.team_aim(false, t),
			"co-op enemy is sloppier than a normal-mode enemy at training %d" % t)
		check(KyberBridge.team_aim(true, t, true) < KyberBridge.team_aim(false, t, true),
			"your co-op teammates out-aim the enemy at equal training %d" % t)


func test_coop_single_player_enemy_scales_with_tier() -> void:
	var r := _fleet_request()
	r.attacker = Faction.REPUBLIC
	r.defender = Faction.SEPARATIST
	r.attacker_reinforcement = 0
	for tier in [0, 1, 2, 3]:
		r.defender_reinforcement = tier
		var mp := KyberBridge.match_params(r, _lane(), _coop_catalog(), Faction.REPUBLIC)
		equal(int(mp["attacker_bots"]), 8, "player side always asks for its 8 slots")
		equal(int(mp["defender_bots"]), KyberBridge.coop_enemy_bots(tier),
			"enemy level %d -> %d bots" % [tier + 1, KyberBridge.coop_enemy_bots(tier)])

	var r2 := _fleet_request()
	r2.attacker = Faction.SEPARATIST
	r2.defender = Faction.REPUBLIC
	r2.attacker_reinforcement = 2
	r2.defender_reinforcement = 3
	var mp2 := KyberBridge.match_params(r2, _lane(), _coop_catalog(), Faction.REPUBLIC)
	equal(int(mp2["attacker_bots"]), 14, "enemy attacker level 3 -> 14")
	equal(int(mp2["defender_bots"]), 8, "player garrison/fleet side stays at 8")
	equal(float(mp2["aim_defender"]), 1.1, "player's co-op side gets the sharper aim table")

	var mp3 := KyberBridge.match_params(r, _lane(), _coop_catalog(), Faction.REPUBLIC, true)
	equal(int(mp3["attacker_bots"]), 8)
	equal(int(mp3["defender_bots"]), 8)


func test_defender_bots_is_the_force_present_no_home_bonus() -> void:
	equal(KyberBridge.defender_bots(false, 0, "galactic_assault", false), 20)
	equal(KyberBridge.defender_bots(false, 0, "blast", false), 14)
	equal(KyberBridge.defender_bots(false, 0, "extraction", false), 8)
	equal(KyberBridge.defender_bots(true, 1, "galactic_assault", false), 24)
	equal(KyberBridge.defender_bots(false, 0, "galactic_assault", true),
		KyberBridge.defender_bots(false, 0, "galactic_assault", false))
	equal(KyberBridge.defender_bots(true, 1, "galactic_assault", true),
		KyberBridge.defender_bots(true, 1, "galactic_assault", false))


func test_a_more_upgraded_attacker_out_bots_a_weaker_defence() -> void:
	check(KyberBridge.fleet_bots(2, "galactic_assault") > KyberBridge.defender_bots(false, 0, "galactic_assault", true),
		"a tier-2 attacker out-bots a home garrison (24 vs 20)")
	check(KyberBridge.fleet_bots(3, "galactic_assault") > KyberBridge.defender_bots(true, 0, "galactic_assault", true),
		"a tier-3 attacker out-bots a base home fleet")
	equal(KyberBridge.fleet_bots(9, "galactic_assault"), 24)
	equal(KyberBridge.defender_bots(true, 9, "galactic_assault", true), 24)


func test_match_params_ga_bots_stay_inside_24() -> void:
	var away := _planet(Faction.REPUBLIC)
	var r := _request()
	r.attacker = Faction.SEPARATIST
	r.defender = Faction.REPUBLIC
	r.attacker_reinforcement = 9
	var p := KyberBridge.match_params(r, away, _catalog())
	equal(int(p["attacker_bots"]), 24, "GA attacker never past 24")
	equal(int(p["defender_bots"]), 20, "a GA garrison is the mode floor")


func test_team_aim_is_deadlier_for_the_ai_and_for_combat_training() -> void:
	equal(KyberBridge.team_aim(true, 0), 2.5, "player, untrained")
	equal(KyberBridge.team_aim(true, 1), 2.0, "player, Combat Training I")
	equal(KyberBridge.team_aim(true, 2), 1.5, "player, Combat Training II")
	equal(KyberBridge.team_aim(true, 3), 1.0, "player, Combat Training III")
	equal(KyberBridge.team_aim(false, 0), 1.75, "AI enemy, untrained")
	equal(KyberBridge.team_aim(false, 1), 1.25, "AI enemy, Combat Training I")
	equal(KyberBridge.team_aim(false, 2), 1.0, "AI enemy, Combat Training II")
	equal(KyberBridge.team_aim(false, 3), 0.5, "AI enemy, Combat Training III")
	equal(KyberBridge.team_aim(false, 9), 0.5, "level clamps to the deepest tier")
	check(KyberBridge.team_aim(false, 0) < KyberBridge.team_aim(true, 0), "AI is deadlier than the player's own bots")
	check(KyberBridge.team_aim(true, 3) < KyberBridge.team_aim(true, 0), "each Combat Training level = deadlier")


func test_a_fleet_defence_triggers_supremacy() -> void:
	var params := KyberBridge.match_params(_fleet_request(), _planet(), _catalog())
	equal(String(params["map_key"]), "naboo_supremacy", "fleet vs fleet → Supremacy")
	equal(String(params["frostbite_mode"]), "Mode1")


func test_a_home_world_is_always_galactic_assault() -> void:
	var home := _planet(Faction.SEPARATIST)
	home.home_defence = true
	var fleet_battle := KyberBridge.match_params(_fleet_request(), home, _catalog())
	equal(String(fleet_battle["map_key"]), "naboo_ga", "home + fleet → Galactic Assault")
	equal(String(fleet_battle["frostbite_mode"]), "PlanetaryBattles")
	check(int(fleet_battle["defender_bots"]) >= 20 and int(fleet_battle["defender_bots"]) <= 24,
		"a home GA defence sits between the floor+tier and the 24 cap")


func test_garrison_only_defence_picks_the_holder_map() -> void:
	equal(String(KyberBridge.match_params(_request(), _planet(Faction.SEPARATIST), _catalog())["map_key"]),
		"naboo_blast", "CIS-held garrison → Blast")
	var r := _request()
	r.attacker = Faction.SEPARATIST
	r.defender = Faction.REPUBLIC
	equal(String(KyberBridge.match_params(r, _planet(Faction.REPUBLIC), _catalog())["map_key"]),
		"naboo_ga", "Republic-held garrison → Galactic Assault")


func test_a_fleet_defence_at_an_ordinary_world_is_supremacy() -> void:
	equal(String(KyberBridge.match_params(_fleet_request(), _planet(Faction.SEPARATIST), _catalog())["map_key"]),
		"naboo_supremacy", "a defending fleet → Supremacy")


func test_selection_is_deterministic() -> void:
	var r := _fleet_request()
	equal(KyberBridge.choose_map_key(r, _planet(), _catalog()),
		KyberBridge.choose_map_key(r, _planet(), _catalog()), "same situation, same map")


func test_ryloth_is_always_starfighter_assault() -> void:
	var p := Planet.new()
	p.id = &"ryloth"
	p.display_name = "Ryloth"
	p.map_pool.append("ryloth_space")
	var cat := {"schema_verified": true, "maps": [
		{"key": "ryloth_space", "planet": "ryloth", "trigger": "any", "mode": "starfighter_assault",
			"frostbite_mode": "SpaceBattle", "level_path": "Levels/Space/SB_DroidBattleShip_01/SB_DroidBattleShip_01"},
	]}
	equal(String(KyberBridge.match_params(_fleet_request_for(&"ryloth"), p, cat)["map_key"]), "ryloth_space",
		"even a fleet battle at Ryloth is Starfighter Assault")
	equal(String(KyberBridge.match_params(_request_for(&"ryloth"), p, cat)["map_key"]), "ryloth_space",
		"and a garrison battle too")


func test_match_params_exposes_mode_name_not_a_raw_mode_key() -> void:
	var planet := Planet.new()
	planet.id = &"alpha"
	planet.display_name = "Alpha"
	planet.map_pool.append("alpha_sup")
	var cat := {"schema_verified": true, "maps": [
		{"key": "alpha_sup", "planet": "alpha", "trigger": "fleet", "mode": "supremacy",
			"display_name": "Alpha - Supremacy", "frostbite_mode": "Mode1",
			"level_path": "Levels/MP/Alpha_01/Alpha_01", "team_one_faction": "republic"},
	]}
	var params := KyberBridge.match_params(_fleet_request_for(&"alpha"), planet, cat)
	equal(String(params.get("mode_name", "")), "Supremacy")
	equal(String(params.get("frostbite_mode", "")), "Mode1")
	check(not params.has("mode"), "raw mode is not part of match_params")


func _request_for(planet_id: StringName) -> Battle.Request:
	var r := _request()
	r.planet_id = planet_id
	return r


func _fleet_request_for(planet_id: StringName) -> Battle.Request:
	var r := _fleet_request()
	r.planet_id = planet_id
	return r


func test_no_battle_has_a_time_or_kill_cap() -> void:
	equal(KyberBridge.KYBER_MATCH_MAX_S, 0, "no time cap")
	equal(KyberBridge.KYBER_MATCH_MARGIN, 0, "no kill-margin end")
	var supr := KyberBridge.match_params(_fleet_request(), _planet(), _catalog())
	equal(int(supr["match_max_s"]), 0, "not even Supremacy caps out")
	equal(int(supr["match_margin"]), 0)


func test_match_params_only_lever_is_bots_and_aim() -> void:
	var params := KyberBridge.match_params(_fleet_request(), _planet(), _catalog())
	check(not params.has("attacker_bp") and not params.has("attacker_bp_max"), "no BP fields any more")
	equal(int(params["match_max_s"]), 0, "no time cap")


func test_match_params_aim_is_per_team_player_vs_ai() -> void:
	var p := KyberBridge.match_params(_fleet_request(), _planet(), _catalog(), Faction.REPUBLIC)
	equal(float(p["aim_t1"]), 2.5, "team 1 is the player → sloppier aim")
	equal(float(p["aim_t2"]), 1.75, "team 2 is the AI → deadlier aim")
	var r := _fleet_request()
	r.attacker_training = 2
	var p2 := KyberBridge.match_params(r, _planet(), _catalog(), Faction.REPUBLIC)
	equal(float(p2["aim_t1"]), 1.5, "trained player fleet → sharper aim")
	equal(float(p2["aim_t2"]), 1.75, "AI team unchanged")


func test_match_params_two_player_uses_the_same_aim_curve_for_both_sides() -> void:
	var r := _fleet_request()
	r.attacker_training = 0
	r.defender_training = 2
	var p := KyberBridge.match_params(r, _planet(), _catalog(), Faction.REPUBLIC, true)
	equal(float(p["aim_t1"]), 2.5, "team 1 (attacker, untrained) — player curve, not the AI's")
	equal(float(p["aim_t2"]), 1.5, "team 2 (defender, Combat Training II) — also the player curve")
	var p2 := KyberBridge.match_params(r, _planet(), _catalog(), Faction.REPUBLIC, false)
	equal(float(p2["aim_t2"]), 1.0, "single player: the defending AI side is the deadlier curve")


func test_match_params_reinforcements_raise_bot_count() -> void:
	var r := _fleet_request()
	r.attacker_reinforcement = 2
	var spec := KyberBridge.match_params(r, _planet(), _catalog())
	check(int(spec["attacker_bots"]) > int(spec["defender_bots"]), "the invested attacker fields more bots")
	equal(int(spec["attacker_bots"]), KyberBridge.fleet_bots(2))


func _lane() -> Planet:
	var p := Planet.new()
	p.id = &"felucia_kashyyyk_space"
	p.display_name = "Felucia–Kashyyyk hyperlane"
	p.capturable = false
	for k in ["coop_venator_defend", "coop_venator_attack", "coop_dreadnought_defend", "coop_dreadnought_attack"]:
		p.map_pool.append(k)
	return p


func _coop_catalog() -> Dictionary:
	return {"schema_verified": true, "maps": [
		{"key": "coop_venator_defend", "mode": "coop", "coop_role": "defend", "frostbite_mode": "ModeDefend",
			"level_path": "S7_1/Levels/Kamino_03/Kamino_03", "defender_faction": "republic",
			"team_one_faction": "republic"},
		{"key": "coop_venator_attack", "mode": "coop", "coop_role": "attack", "frostbite_mode": "Mode9",
			"level_path": "S7_1/Levels/Kamino_03/Kamino_03", "defender_faction": "republic",
			"team_one_faction": "republic"},
		{"key": "coop_dreadnought_defend", "mode": "coop", "coop_role": "defend", "frostbite_mode": "ModeDefend",
			"level_path": "S6_2/Geonosis_02/Levels/Geonosis_02/Geonosis_02", "defender_faction": "separatist",
			"team_one_faction": "republic"},
		{"key": "coop_dreadnought_attack", "mode": "coop", "coop_role": "attack", "frostbite_mode": "Mode9",
			"level_path": "S6_2/Geonosis_02/Levels/Geonosis_02/Geonosis_02", "defender_faction": "separatist",
			"team_one_faction": "republic"},
	]}


func test_a_space_lane_battle_is_a_boarding_coop_by_ship_and_role() -> void:
	var r := _fleet_request()
	r.attacker = Faction.REPUBLIC
	r.defender = Faction.SEPARATIST
	var mp := KyberBridge.match_params(r, _lane(), _coop_catalog(), Faction.REPUBLIC)
	equal(mp["map_key"], "coop_dreadnought_attack", "player boards the CIS Dreadnought")
	equal(mp["frostbite_mode"], "Mode9", "attack co-op")
	equal(mp["mode_name"], "Co-Op Attack")
	var r2 := _fleet_request()
	r2.attacker = Faction.SEPARATIST
	r2.defender = Faction.REPUBLIC
	var mp2 := KyberBridge.match_params(r2, _lane(), _coop_catalog(), Faction.REPUBLIC)
	equal(mp2["map_key"], "coop_venator_defend", "player defends the Republic Venator")
	equal(mp2["frostbite_mode"], "ModeDefend", "defend co-op")
	equal(mp2["mode_name"], "Co-Op Defense")


func test_a_space_lane_battle_is_a_boarding_coop_for_the_cis_player_too() -> void:
	var r := _fleet_request()
	r.attacker = Faction.SEPARATIST
	r.defender = Faction.REPUBLIC
	var mp := KyberBridge.match_params(r, _lane(), _coop_catalog(), Faction.SEPARATIST)
	equal(mp["map_key"], "coop_venator_attack", "CIS player boards the Republic Venator")
	equal(mp["frostbite_mode"], "Mode9", "attack co-op")
	equal(mp["mode_name"], "Co-Op Attack")
	var r2 := _fleet_request()
	r2.attacker = Faction.REPUBLIC
	r2.defender = Faction.SEPARATIST
	var mp2 := KyberBridge.match_params(r2, _lane(), _coop_catalog(), Faction.SEPARATIST)
	equal(mp2["map_key"], "coop_dreadnought_defend", "CIS player defends the Dreadnought")
	equal(mp2["frostbite_mode"], "ModeDefend", "defend co-op")
	equal(mp2["mode_name"], "Co-Op Defense")
	equal(mp2["team_one_faction"], "republic", "Team 1 is the light-side Republic, not the CIS crew")


func test_match_params_refuses_placeholder_entries() -> void:
	var spec := KyberBridge.match_params(_fleet_request(), _planet(), _placeholder_catalog())
	check(not spec["ok"], "not usable")
	check(String(spec["reason"]).length() > 0, "says why")


func test_ryloth_stays_starfighter_even_for_a_fleet_battle() -> void:
	var p := Planet.new()
	p.id = &"ryloth"
	p.map_pool.append("ryloth_space")
	var cat := {"schema_verified": true, "maps": [
		{"key": "ryloth_space", "planet": "ryloth", "mode": "starfighter_assault",
			"frostbite_mode": "SpaceBattle", "level_path": "Levels/Space/SB_DroidBattleShip_01/SB_DroidBattleShip_01"},
	]}
	equal(String(KyberBridge.match_params(_fleet_request_for(&"ryloth"), p, cat)["frostbite_mode"]), "SpaceBattle")


func test_shipped_catalog_entries_all_have_real_kyber_strings() -> void:
	var known := ["Mode1", "Mode5", "PlanetaryBattles", "Mode9", "ModeDefend", "SpaceBattle", "Blast"]
	for cd in ContentLoader.load_campaigns():
		for m in ContentLoader.load_map_catalog(cd.id).get("maps", []):
			var lvl := String(m.get("level_path", ""))
			var mode := String(m.get("frostbite_mode", ""))
			check(lvl.contains("/") and not lvl.contains("PLACEHOLDER"),
				"%s/%s has a real level_path" % [cd.id, m.get("key", "?")])
			check(mode in known, "%s/%s has a known mode (%s)" % [cd.id, m.get("key", "?"), mode])


func test_empty_map_pool_is_reported_not_guessed() -> void:
	var p := _planet()
	p.map_pool.clear()
	var spec := KyberBridge.build_launch_spec(_fleet_request(), p, _catalog())
	check(not spec.ok, "refused")
	check(spec.reason.contains("no maps"), "reason names the problem")


func test_docker_args_carry_every_env_var() -> void:
	var spec := KyberBridge.LaunchSpec.new()
	spec.env = {"KYBER_SERVER_NAME": "GC", "KYBER_LOG_LEVEL": "debug"}
	var args := KyberBridge.docker_args(spec, "C:/Battlefront", "user:pass", "tok")
	var joined := " ".join(args)
	check(joined.contains("KYBER_SERVER_NAME=GC"), "server name passed")
	check(joined.contains("MAXIMA_CREDENTIALS=user:pass"), "credentials passed")
	check(args[args.size() - 1] == KyberBridge.IMAGE, "image is the last argument")


func test_briefing_names_the_forces() -> void:
	var brief := KyberBridge.build_briefing(_request(), _planet(), _catalog())
	check(not String(brief["map_name"]).is_empty(), "names a map")
	check(not String(brief["mode_name"]).is_empty(), "names a mode")
	equal(brief["attacker_bots"], 14, "a base fleet in Blast")
	equal(brief["defender_bots"], 14, "a CIS garrison in Blast")
	equal(brief["attacker"], "Galactic Republic")


func test_mode_names_are_human_readable() -> void:
	equal(KyberBridge.mode_display_name("supremacy"), "Supremacy")
	equal(KyberBridge.mode_display_name("galactic_assault"), "Galactic Assault")
	equal(KyberBridge.mode_display_name("blast"), "Blast")
	equal(KyberBridge.mode_display_name("something_new"), "something_new", "unknown passes through")


func _gcw_state() -> GalaxyState:
	return ContentLoader.new_campaign(&"galactic_civil_war", Faction.EMPIRE, 1, Difficulty.DEFAULT, false)


func _gcw_mode(planet_id: StringName, defender: StringName, defender_has_fleet: bool) -> String:
	var s := _gcw_state()
	var planet := s.get_planet(planet_id)
	var r := Battle.Request.new()
	r.planet_id = planet_id
	r.attacker = Faction.opponent(defender)
	r.defender = defender
	r.defender_fleet_strength = 4 if defender_has_fleet else 0
	var cat := ContentLoader.load_map_catalog(&"galactic_civil_war")
	var entry := ContentLoader.find_map(cat, KyberBridge.choose_map_key(r, planet, cat))
	return String(entry.get("mode", ""))


func test_gcw_map_mode_table() -> void:
	var E := Faction.EMPIRE
	var R := Faction.REBELLION
	equal(_gcw_mode(&"death_star_ii", E, true), "galactic_assault", "Death Star II is always GA")
	equal(_gcw_mode(&"hoth", R, false), "galactic_assault", "Hoth is always GA")
	equal(_gcw_mode(&"endor", E, false), "galactic_assault", "Empire-held Endor → GA")
	equal(_gcw_mode(&"endor", R, true), "blast", "Rebel-held Endor → Blast")
	equal(_gcw_mode(&"scarif", E, true), "supremacy", "Scarif fleet battle → Supremacy")
	equal(_gcw_mode(&"scarif", E, false), "coop", "Empire garrison on Scarif → CO-OP")
	equal(_gcw_mode(&"scarif", R, false), "supremacy", "Rebel garrison on Scarif → Supremacy")
	equal(_gcw_mode(&"kessel", E, true), "blast", "Kessel fleet battle → Blast")
	equal(_gcw_mode(&"kessel", E, false), "coop", "Empire garrison on Kessel → CO-OP")
	equal(_gcw_mode(&"kessel", R, false), "extraction", "Rebel garrison on Kessel → Extraction")
	equal(_gcw_mode(&"yavin_iv", E, true), "blast", "Yavin fleet battle → Blast")
	equal(_gcw_mode(&"yavin_iv", R, false), "galactic_assault", "Rebel garrison on Yavin → GA")
	equal(_gcw_mode(&"yavin_iv", E, false), "blast", "Empire garrison on Yavin → Blast")
	equal(_gcw_mode(&"tatooine", E, true), "supremacy", "Tatooine fleet battle → Supremacy")
	equal(_gcw_mode(&"tatooine", R, false), "galactic_assault", "Rebel garrison on Tatooine → GA")
	equal(_gcw_mode(&"tatooine", E, false), "coop", "Empire garrison on Tatooine → Jabba's Palace CO-OP")
	equal(_gcw_mode(&"bespin", E, true), "blast", "Bespin fleet battle → Blast")
	equal(_gcw_mode(&"bespin", R, false), "blast", "Bespin garrison → Blast")


func test_gcw_space_lane_is_a_blast_on_the_nearest_planet() -> void:
	var s := _gcw_state()
	var cat := ContentLoader.load_map_catalog(&"galactic_civil_war")
	var lane := s.get_planet(&"bespin_tatooine_space")
	not_null(lane, "the lane exists")
	equal(lane.map_pool, ["tatooine_blast"], "the 3-way junction's nearest Blast planet is Tatooine")
	var r := Battle.Request.new()
	r.planet_id = lane.id
	r.attacker = Faction.EMPIRE
	r.defender = Faction.REBELLION
	equal(KyberBridge.choose_map_key(r, lane, cat), "tatooine_blast", "online lane battle → nearest Blast")
	for p in s.planets.values():
		if p.capturable:
			continue
		var rr := Battle.Request.new()
		rr.planet_id = p.id
		rr.attacker = Faction.EMPIRE
		rr.defender = Faction.REBELLION
		var key := KyberBridge.choose_map_key(rr, p, cat)
		equal(String(ContentLoader.find_map(cat, key).get("mode", "")), "blast", "%s → a Blast (%s)" % [p.id, key])


func test_gcw_space_lane_offline_is_the_defenders_ship_coop() -> void:
	var s := _gcw_state()
	var cat := ContentLoader.load_map_catalog(&"galactic_civil_war")
	var lane := s.get_planet(&"bespin_tatooine_space")
	var r := Battle.Request.new()
	r.planet_id = lane.id
	r.attacker = Faction.EMPIRE
	r.defender = Faction.REBELLION
	equal(KyberBridge.choose_map_key(r, lane, cat, Faction.EMPIRE, true), "coop_mc85_attack", "attacking Rebels → MC85 attack")
	equal(KyberBridge.choose_map_key(r, lane, cat, Faction.REBELLION, true), "coop_mc85_defend", "defending → MC85 defend")
	r.attacker = Faction.REBELLION
	r.defender = Faction.EMPIRE
	equal(KyberBridge.choose_map_key(r, lane, cat, Faction.REBELLION, true), "coop_fosd_attack", "attacking Empire → Star Destroyer attack")
	equal(KyberBridge.choose_map_key(r, lane, cat, Faction.EMPIRE, true), "coop_fosd_defend", "Empire defending → Star Destroyer defend")


func _ai(campaign: StringName, big: bool, enemy: int, mine: int) -> Array:
	var ai := KyberBridge.arcade_ai(campaign, big, enemy, mine)
	return [ai["difficulty"], ai["reactivity"]]


func test_arcade_ai_in_a_fleet_or_home_battle_follows_the_training_lead() -> void:
	equal(_ai(Difficulty.NORMAL, true, 2, 0), ["Elite", "Elite"])
	equal(_ai(Difficulty.NORMAL, true, 2, 1), ["Elite", "Expert"])
	equal(_ai(Difficulty.NORMAL, true, 2, 2), ["Expert", "Expert"])
	equal(_ai(Difficulty.NORMAL, true, 0, 1), ["Default", "Default"])
	equal(_ai(Difficulty.EASY, true, 2, 2), ["Default", "Default"], "one step down")
	equal(_ai(Difficulty.HARD, true, 2, 2), ["Elite", "Elite"], "one step up")


func test_arcade_ai_against_a_garrison_only_reacts_fully_to_maximum_training() -> void:
	equal(_ai(Difficulty.NORMAL, false, 0, 0), ["Expert", "Default"])
	equal(_ai(Difficulty.NORMAL, false, 2, 0), ["Elite", "Expert"])
	equal(_ai(Difficulty.NORMAL, false, 3, 0), ["Elite", "Elite"])
	equal(_ai(Difficulty.HARD, false, 2, 0), ["Elite", "Elite"])
	equal(_ai(Difficulty.EASY, false, 0, 0), ["Default", "Rookie"])


func test_arcade_aggression_uses_the_games_own_names() -> void:
	equal(KyberBridge.arcade_ai(Difficulty.NORMAL, true, 2, 0)["aggression"], "Very Aggressive")
	equal(KyberBridge.arcade_ai(Difficulty.NORMAL, true, 2, 0)["movement"], "Very High")
	equal(KyberBridge.arcade_ai(Difficulty.NORMAL, true, 0, 0)["movement"], "High")
	equal(KyberBridge.arcade_ai(Difficulty.NORMAL, true, 1, 0, true)["difficulty"], "Default", "co-op: fixed by difficulty")
	equal(KyberBridge.arcade_ai(Difficulty.EASY, false, 0, 1)["aggression"], "Passive")


func test_arcade_team_sizes_favour_an_enemy_advantage() -> void:
	equal(KyberBridge.arcade_team_sizes("supremacy", 1, 1), [24, 24] as Array[int])
	equal(KyberBridge.arcade_team_sizes("supremacy", 1, 2), [24, 30] as Array[int])
	equal(KyberBridge.arcade_team_sizes("supremacy", 2, 1), [26, 24] as Array[int])
	equal(KyberBridge.arcade_team_sizes("galactic_assault", 0, 2), [12, 24] as Array[int], "the cap comes off your side")


func test_cross_era_setting_follows_the_war_and_the_coop_sides() -> void:
	var mine := KyberBridge.arcade_factions("supremacy", "", &"yavin_iv", false, Faction.REPUBLIC)
	equal([mine["cross_era"], mine["play_as"]], ["Prequel Era", 1])
	var swapped := KyberBridge.arcade_factions("coop", "defend", &"kessel", false, Faction.REPUBLIC)
	equal([swapped["cross_era"], swapped["light"], swapped["dark"]],
		["Faction Selector", "Separatist Alliance", "Galactic Republic"])
	equal(KyberBridge.arcade_factions("coop", "defend", &"kessel", false, Faction.EMPIRE)["cross_era"], "Original Era")
	equal(KyberBridge.arcade_factions("coop", "defend", &"", true, Faction.REPUBLIC)["cross_era"], "Prequel Era",
		"a boarding co-op follows the ship")
	equal(KyberBridge.arcade_factions("coop", "attack", &"felucia", false, Faction.REPUBLIC)["cross_era"], "Prequel Era")
	equal(KyberBridge.arcade_factions("coop", "defend", &"jakku", false, Faction.FIRST_ORDER)["cross_era"],
		"Faction Selector")
	for side in [Faction.REPUBLIC, Faction.SEPARATIST]:
		var spot := KyberBridge.arcade_factions("coop", "defend", &"tatooine", false, side)
		equal([spot["cross_era"], spot["layout"]],
			["Prequel Era", "Mos Eisley" if side == Faction.REPUBLIC else "Jabba's Palace"])
	var unknown := KyberBridge.arcade_factions("coop", "attack", &"ajan_kloss", false, Faction.REPUBLIC)
	equal([unknown["cross_era"], unknown["light"]], ["Faction Selector", ""])
	check(String(unknown["note"]).contains("attacking"), "says which side to take")


func test_arcade_units_follow_the_fleet_level() -> void:
	equal(KyberBridge.arcade_side_units(0, "supremacy"),
		{"heroes": 1, "reinforcements": 4, "light_vehicles": 1, "heavy_vehicles": 0})
	equal(KyberBridge.arcade_side_units(3, "galactic_assault"),
		{"heroes": 2, "reinforcements": 10, "light_vehicles": 3, "heavy_vehicles": 2})
	equal(KyberBridge.arcade_side_units(2, "blast"), {"heroes": 2, "reinforcements": 8}, "no vehicles in Blast")


func test_offline_a_defending_fleet_means_supremacy_except_at_home() -> void:
	var req := _request()
	req.defender_fleet_strength = 5
	var b := KyberBridge.offline_briefing(req, _planet(), _catalog(), Faction.REPUBLIC, Difficulty.NORMAL)
	equal(b["mode_name"], "Supremacy")
	check(b["your_units"].has("heavy_vehicles"), "Supremacy has vehicle sliders")
	var home := _planet()
	home.home_defence = true
	var catalog := {"maps": [{"key": "ga", "planet": String(home.id), "mode": "galactic_assault", "display_name": "Home"}]}
	home.map_pool.clear()
	home.map_pool.append("ga")
	equal(KyberBridge.offline_briefing(req, home, catalog, Faction.REPUBLIC, Difficulty.NORMAL)["mode_name"],
		"Galactic Assault")


func test_offline_defending_a_garrison_is_coop_defend_where_the_assault_is_not_yours() -> void:
	var req := _request()
	req.attacker = Faction.REPUBLIC
	req.defender = Faction.SEPARATIST
	var b := KyberBridge.offline_briefing(req, _planet(), _catalog(), Faction.SEPARATIST, Difficulty.NORMAL)
	equal(b["mode_name"], KyberBridge.mode_display_name("coop", "defend"))
	equal(b["your_side"], "Separatist Alliance")
	equal(int(b["your_bots"]), KyberBridge.OFFLINE_COOP_BASE - 1)


func test_offline_difficulty_follows_the_training_lead() -> void:
	var req := _request()
	req.defender_fleet_strength = 5
	req.attacker_training = 3
	req.defender_training = 1
	equal(KyberBridge.offline_briefing(req, _planet(), _catalog(), Faction.REPUBLIC, Difficulty.NORMAL)["ai"]["difficulty"],
		"Default", "your lead in training eases it")


func test_offline_briefing_is_from_the_players_point_of_view() -> void:
	var b := KyberBridge.offline_briefing(_request(), _planet(), _catalog(),
		Faction.REPUBLIC, Difficulty.NORMAL)
	check(bool(b["ok"]), "a verified catalog")
	equal(b["your_side"], "Galactic Republic")
	equal(b["enemy_side"], "Separatist Alliance")
	equal(b["mode_name"], KyberBridge.mode_display_name("coop", "attack"))
	equal(int(b["your_bots"]), KyberBridge.OFFLINE_COOP_BASE - 1, "your co-op team")
	equal(int(b["enemy_bots"]), KyberBridge.OFFLINE_COOP_BASE, "the CIS garrison, level for level")
	equal(b["ai"]["difficulty"], "Default")


func test_offline_briefing_flips_bots_when_the_player_defends() -> void:
	var req := _request()
	req.attacker = Faction.SEPARATIST
	req.defender = Faction.REPUBLIC
	var b := KyberBridge.offline_briefing(req, _planet(Faction.REPUBLIC), _catalog(),
		Faction.REPUBLIC, Difficulty.HARD)
	equal(b["your_side"], "Galactic Republic")
	equal(int(b["your_bots"]), 19, "you are the GA garrison now")
	equal(int(b["enemy_bots"]), 20, "the CIS attacking fleet (GA, tier 0)")
	equal(b["ai"]["difficulty"], "Elite")


func test_offline_briefing_reports_an_unverified_map() -> void:
	var b := KyberBridge.offline_briefing(_request(), _planet(), _placeholder_catalog(),
		Faction.REPUBLIC, Difficulty.NORMAL)
	check(not String(b["map_name"]).is_empty(), "still names a map")


func test_boarding_helps_a_lone_human_only_on_defence() -> void:
	var p := KyberBridge.boarding_params(1, false, 0, 2)
	equal(bool(p["help_t1"]), false, "the human's own team gets no help when it boards")
	equal(bool(p["help_t2"]), true, "the AI is helped when the human defends")
	equal(int(p["share_t1"]), 35, "untrained share")
	equal(int(p["share_t2"]), 65, "Combat Training II share")


func test_boarding_helps_either_attacker_with_two_humans() -> void:
	var p := KyberBridge.boarding_params(1, true, 9, 1)
	equal(bool(p["help_t1"]) and bool(p["help_t2"]), true, "whoever attacks is helped")
	equal(int(p["share_t1"]), 80, "level clamps to the deepest tier")
	equal(KyberLink.compose_boarding(p), "boarding 1 1 80 50", "wire form")
	equal(KyberLink.compose_boarding({}), "boarding off", "off outside a ship battle")


func _offline(world: StringName, holder: StringName, fleet: bool, player: StringName,
		attacker: StringName) -> Array:
	var req := _request()
	req.attacker = attacker
	req.defender = holder
	req.defender_fleet_strength = 5 if fleet else 0
	var p := Planet.new()
	p.id = world
	p.capturable = true
	var picked := KyberBridge.offline_map(req, _with_pool(p), _catalog(), player)
	return [picked["mode"], picked["coop_role"]]


func _with_pool(p: Planet) -> Planet:
	p.map_pool.append("naboo_ga")
	return p


func test_offline_modes_are_what_the_world_offers() -> void:
	const R := Faction.REBELLION
	const E := Faction.EMPIRE
	equal(_offline(&"yavin_iv", R, false, R, E), ["galactic_assault", ""], "Rebels hold Yavin")
	equal(_offline(&"yavin_iv", E, false, R, R), ["coop", "attack"], "the wrong defender for Yavin's assault")
	equal(_offline(&"kashyyyk", R, false, R, E), ["coop", "defend"], "its assault is Clone Wars only")
	equal(_offline(&"kessel", E, true, R, R), ["blast", ""], "no Supremacy on Kessel")
	equal(_offline(&"yavin_iv", E, true, R, R), ["supremacy", ""])
	equal(_offline(&"bespin", E, false, R, R), ["blast", ""], "no co-op there")
	equal(_offline(&"felucia", Faction.SEPARATIST, false, Faction.REPUBLIC, Faction.REPUBLIC), ["coop", "attack"])
	equal(KyberBridge.arcade_factions("coop", "defend", &"kashyyyk", false, R)["cross_era"], "Original Era")


func test_normal_and_hard_never_go_below_default_ai() -> void:
	equal(_ai(Difficulty.NORMAL, false, 0, 3), ["Default", "Default"])
	equal(_ai(Difficulty.HARD, true, 0, 3), ["Expert", "Expert"], "Hard is a step above")
	equal(_ai(Difficulty.EASY, false, 0, 3), ["Rookie", "Rookie"])


func test_offline_coop_counts_stay_close() -> void:
	var req := _request()
	req.attacker = Faction.REBELLION
	req.defender = Faction.EMPIRE
	req.attacker_reinforcement = 3
	var p := Planet.new()
	p.id = &"yavin_iv"
	p.capturable = true
	p.map_pool.append("naboo_ga")
	var up := KyberBridge.offline_briefing(req, p, _catalog(), Faction.REBELLION, Difficulty.NORMAL)
	check(int(up["enemy_bots"]) <= int(up["your_bots"]) + 1, "you are not outnumbered")
	req.defender = Faction.REBELLION
	req.attacker = Faction.EMPIRE
	req.attacker_reinforcement = 3
	req.defender_reinforcement = 0
	p.id = &"kessel"
	var down := KyberBridge.offline_briefing(req, p, _catalog(), Faction.REBELLION, Difficulty.NORMAL)
	equal(int(down["enemy_bots"]), KyberBridge.OFFLINE_COOP_BASE + 3)
	equal(int(down["enemy_units"]["reinforcements"]), KyberBridge.IA_REINFORCEMENTS[1])


func test_offline_coop_ai_rules() -> void:
	var c := func(d: StringName, enemy: int, mine: int) -> Dictionary:
		return KyberBridge.arcade_ai(d, false, enemy, mine, true)
	equal(c.call(Difficulty.EASY, 0, 3)["difficulty"], "Rookie")
	equal(c.call(Difficulty.NORMAL, 0, 3)["difficulty"], "Default")
	equal(c.call(Difficulty.HARD, 0, 3)["difficulty"], "Expert")
	var a: Dictionary = c.call(Difficulty.NORMAL, 0, 3)
	equal([a["reactivity"], a["aggression"], a["movement"], a["ability"]], ["Default", "Default", "Default", "Default"])
	a = c.call(Difficulty.NORMAL, 0, 0)
	equal(a["reactivity"], "Expert", "no training of your own")
	a = c.call(Difficulty.NORMAL, 0, 2)
	equal([a["movement"], a["ability"]], ["Default", "Aggressive"])
	a = c.call(Difficulty.NORMAL, 1, 3)
	equal([a["movement"], a["aggression"], a["reactivity"]], ["High", "Default", "Default"])
	a = c.call(Difficulty.NORMAL, 2, 3)
	equal(a["aggression"], "Aggressive")
	a = c.call(Difficulty.NORMAL, 3, 3)
	equal(a["reactivity"], "Expert")


func test_space_battle_option_turns_a_lane_fight_into_a_botless_starfighter_assault() -> void:
	var expect := {&"clone_wars": "SB_DroidBattleShip_01", &"galactic_civil_war": "SB_Endor_01", &"sequel_era": "SB_Resurgent_01"}
	for cid in expect:
		var s := ContentLoader.new_campaign(cid, ContentLoader.campaign_def(cid).factions[0], 1, Difficulty.DEFAULT, false, true)
		var cat := ContentLoader.load_map_catalog(cid)
		var lane: Planet = null
		for p: Planet in s.planets.values():
			if not p.capturable:
				lane = p
				break
		var fleet: Fleet = s.fleets.values()[0]
		var defender: StringName = Faction.opponent(fleet.owner)
		for enabled in [true, false]:
			s.space_battles = enabled
			var req := TurnResolver.build_battle_request(s, fleet, lane.id, defender)
			var params := KyberBridge.match_params(req, lane, cat, fleet.owner, true)
			if enabled:
				check(bool(params["ok"]), "%s: playable" % cid)
				equal(String(params["frostbite_mode"]), "SpaceBattle", "%s: Starfighter Assault" % cid)
				check(String(params["level_path"]).ends_with(expect[cid]), "%s: the era's space map" % cid)
				equal(int(params["attacker_bots"]) + int(params["defender_bots"]), 0, "%s: no bots" % cid)
			else:
				check(String(params["frostbite_mode"]) != "SpaceBattle", "%s: normal lane fight when off" % cid)
