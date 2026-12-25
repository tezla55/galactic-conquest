extends TestCase


func test_both_campaigns_are_indexed() -> void:
	var ids := []
	for cd in ContentLoader.load_campaigns():
		ids.append(String(cd.id))
	check("clone_wars" in ids, "Clone Wars is a campaign")
	check("galactic_civil_war" in ids, "Galactic Civil War is a campaign")
	check("sequel_era" in ids, "the sequel era is a campaign")


func test_campaign_def_falls_back_to_clone_wars() -> void:
	equal(String(ContentLoader.campaign_def(&"nonsense").id), "clone_wars")


func test_faction_opponent_covers_all_four() -> void:
	equal(Faction.opponent(Faction.REPUBLIC), Faction.SEPARATIST)
	equal(Faction.opponent(Faction.SEPARATIST), Faction.REPUBLIC)
	equal(Faction.opponent(Faction.EMPIRE), Faction.REBELLION)
	equal(Faction.opponent(Faction.REBELLION), Faction.EMPIRE)
	equal(Faction.opponent(Faction.FIRST_ORDER), Faction.RESISTANCE)
	equal(Faction.opponent(Faction.RESISTANCE), Faction.FIRST_ORDER)
	equal(Faction.opponent(Faction.NEUTRAL), Faction.NEUTRAL)


func test_faction_short_name_is_unambiguous() -> void:
	equal(Faction.short_name(Faction.REPUBLIC), "Republic")
	equal(Faction.short_name(Faction.SEPARATIST), "CIS", "not 'Alliance' — that reads as Rebels")
	equal(Faction.short_name(Faction.EMPIRE), "Empire")
	equal(Faction.short_name(Faction.REBELLION), "Rebels")
	equal(Faction.short_name(Faction.FIRST_ORDER), "First Order")
	equal(Faction.short_name(Faction.RESISTANCE), "Resistance")
	var seen := {}
	for f in Faction.ALL:
		var s := Faction.short_name(f)
		check(not seen.has(s), "%s is unique" % s)
		seen[s] = true


func _gcw() -> GalaxyState:
	return ContentLoader.new_campaign(&"galactic_civil_war", Faction.EMPIRE, 1, Difficulty.DEFAULT, false)


func test_new_campaign_flips_a_coin_for_who_opens() -> void:
	for seed in 12:
		check(not ContentLoader.new_campaign(&"clone_wars", Faction.REPUBLIC, seed,
			Difficulty.DEFAULT, false).ai_opened, "opt-out is honoured")
	var opened := 0
	for seed in 20:
		if ContentLoader.new_campaign(&"clone_wars", Faction.REPUBLIC, seed).ai_opened:
			opened += 1
	check(opened > 0 and opened < 20, "roughly 50/50 across seeds, not stuck (%d/20)" % opened)
	equal(ContentLoader.new_campaign(&"clone_wars", Faction.REPUBLIC, 3).to_dict(),
		ContentLoader.new_campaign(&"clone_wars", Faction.REPUBLIC, 3).to_dict())


func test_ai_takes_opening_matches_what_new_campaign_does() -> void:
	for seed in 20:
		equal(ContentLoader.ai_takes_opening(seed),
			ContentLoader.new_campaign(&"clone_wars", Faction.REPUBLIC, seed).ai_opened,
			"seed %d: helper agrees with new_campaign" % seed)


func test_two_player_campaign_starts_perfectly_even() -> void:
	for seed in 12:
		var s := ContentLoader.new_campaign(&"clone_wars", Faction.REPUBLIC, seed,
			Difficulty.HARD, true, true)
		check(s.two_player, "two_player flag survives")
		check(not s.ai_opened, "no opening move for a side with no AI")
		equal(int(s.credits.get(Faction.SEPARATIST, -1)), 0, "no AI starting bonus, even on Hard")
		equal(int(s.credits.get(Faction.REPUBLIC, -1)), 0, "and the two sides start equal")


func test_gcw_has_eight_worlds_and_ten_lane_nodes() -> void:
	var s := _gcw()
	equal(s.campaign_id, &"galactic_civil_war")
	var worlds := 0
	var lanes := 0
	for p: Planet in s.planets.values():
		if p.capturable:
			worlds += 1
		else:
			lanes += 1
	equal(worlds, 8, "eight ownable planets")
	equal(lanes, 10, "ten space-lane nodes (plus three direct planet-to-planet edges)")


func test_gcw_capitals() -> void:
	var s := _gcw()
	var ds := s.get_planet(&"death_star_ii")
	var hoth := s.get_planet(&"hoth")
	equal(ds.capital_faction, Faction.EMPIRE, "Death Star II is the Empire capital")
	equal(hoth.capital_faction, Faction.REBELLION, "Hoth is the Rebel capital")
	check(ds.home_defence and hoth.home_defence, "both capitals are home worlds")
	var s2 := _gcw()
	s2.get_planet(&"hoth").owner = Faction.EMPIRE
	equal(s2.victor(), Faction.EMPIRE, "take Hoth to win as the Empire")


func test_gcw_connections_are_symmetric_and_resolve() -> void:
	var s := _gcw()
	for p: Planet in s.planets.values():
		for c in p.connections:
			var other: Planet = s.get_planet(c)
			not_null(other, "%s → %s resolves" % [p.id, c])
			if other != null:
				check(other.connections.has(p.id), "%s ↔ %s is two-way" % [p.id, c])


func test_gcw_has_three_direct_planet_edges() -> void:
	var s := _gcw()
	var direct: Array = []
	for p: Planet in s.planets.values():
		if not p.capturable:
			continue
		for c in p.connections:
			var other := s.get_planet(c)
			if other != null and other.capturable:
				var pair := [String(p.id), String(c)]
				pair.sort()
				if pair not in direct:
					direct.append(pair)
	equal(direct.size(), 3, "exactly three direct planet-to-planet edges")
	check(["death_star_ii", "endor"] in direct, "Death Star II <-> Endor is direct")
	check(["bespin", "hoth"] in direct, "Hoth <-> Bespin is direct")
	check(["kessel", "yavin_iv"] in direct, "Kessel <-> Yavin 4 is direct")


func test_gcw_endor_reaches_tatooine_through_two_lane_nodes() -> void:
	var s := _gcw()
	var n1 := s.get_planet(&"endor_tatooine_1_space")
	var n2 := s.get_planet(&"endor_tatooine_2_space")
	not_null(n1, "first Endor-Tatooine lane node exists")
	not_null(n2, "second Endor-Tatooine lane node exists")
	if n1 == null or n2 == null:
		return
	check(n1.connections.has(&"endor") and n1.connections.has(&"endor_tatooine_2_space"), "node 1 links Endor to node 2")
	check(n2.connections.has(&"tatooine"), "node 2 links on to Tatooine")
	check(not s.get_planet(&"bespin").connections.has(&"endor_tatooine_2_space"), "Bespin is no longer on the Endor chain")
	check(not s.get_planet(&"endor").connections.has(&"bespin"), "no Endor-Bespin edge")


func test_gcw_death_star_is_only_reachable_through_endor() -> void:
	var conns := _gcw().get_planet(&"death_star_ii").connections
	equal(conns.size(), 1, "the Death Star has exactly one approach")
	check(conns.has(&"endor"), "and it is Endor (the shield-generator moon)")


func test_gcw_hyperlane_graph_is_planar() -> void:
	var s := _gcw()
	var seen := {}
	var segments: Array = []
	for p: Planet in s.planets.values():
		for c in p.connections:
			var other := s.get_planet(c)
			if other == null:
				continue
			var ka := String(p.id)
			var kb := String(c)
			var key := ka + "|" + kb if ka < kb else kb + "|" + ka
			if key in seen:
				continue
			seen[key] = true
			segments.append([p.position, other.position, ka, kb])
	for i in segments.size():
		for j in range(i + 1, segments.size()):
			var a: Array = segments[i]
			var b: Array = segments[j]
			if a[2] == b[2] or a[2] == b[3] or a[3] == b[2] or a[3] == b[3]:
				continue
			check(not _segments_cross(a[0], a[1], b[0], b[1]),
				"edge %s–%s does not cross edge %s–%s" % [a[2], a[3], b[2], b[3]])


func _segments_cross(p1: Vector2, p2: Vector2, p3: Vector2, p4: Vector2) -> bool:
	var d1 := _orient(p3, p4, p1)
	var d2 := _orient(p3, p4, p2)
	var d3 := _orient(p1, p2, p3)
	var d4 := _orient(p1, p2, p4)
	return ((d1 > 0 and d2 < 0) or (d1 < 0 and d2 > 0)) \
		and ((d3 > 0 and d4 < 0) or (d3 < 0 and d4 > 0))


func _orient(a: Vector2, b: Vector2, c: Vector2) -> float:
	return (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)


func _sequel() -> GalaxyState:
	return ContentLoader.new_campaign(&"sequel_era", Faction.FIRST_ORDER, 1, Difficulty.DEFAULT, false)


func test_sequel_era_has_five_worlds_and_ten_lanes() -> void:
	var s := _sequel()
	equal(s.campaign_id, &"sequel_era")
	var worlds := 0
	var lanes := 0
	for p: Planet in s.planets.values():
		if p.capturable:
			worlds += 1
		else:
			lanes += 1
	equal(worlds, 5, "five ownable planets")
	equal(lanes, 10, "ten space-lane nodes")


func test_sequel_era_starkiller_and_jakku_have_two_separate_routes() -> void:
	var s := _sequel()
	var sk := s.get_planet(&"starkiller_base")
	var direct_to_jakku := 0
	for c in sk.connections:
		var lane := s.get_planet(c)
		if lane != null and lane.connections.has(&"jakku"):
			direct_to_jakku += 1
	equal(direct_to_jakku, 2, "Starkiller Base reaches Jakku by two different one-node lanes")


func test_sequel_era_crait_ajankloss_arc_has_two_middle_routes() -> void:
	var s := _sequel()
	var space_1 := s.get_planet(&"crait_ajankloss_space_1")
	var space_3 := s.get_planet(&"crait_ajankloss_space_3")
	not_null(space_1, "the arc's Crait-side node resolves")
	not_null(space_3, "the arc's Ajan Kloss-side node resolves")
	check(space_1.connections.has(&"crait"), "space_1 reaches Crait directly")
	check(space_3.connections.has(&"ajan_kloss"), "space_3 reaches Ajan Kloss directly")

	var middle_routes := 0
	for c in space_1.connections:
		if c == &"crait":
			continue
		var mid := s.get_planet(c)
		not_null(mid, "%s resolves as one of space_1's middle nodes" % c)
		if mid != null and mid.connections.has(&"crait_ajankloss_space_3"):
			middle_routes += 1
	equal(middle_routes, 2, "two separate single-node routes from space_1 to space_3")


func test_sequel_era_capitals() -> void:
	var s := _sequel()
	var sk := s.get_planet(&"starkiller_base")
	var crait := s.get_planet(&"crait")
	equal(sk.capital_faction, Faction.FIRST_ORDER, "Starkiller Base is the First Order capital")
	equal(crait.capital_faction, Faction.RESISTANCE, "Crait is the Resistance capital")
	check(sk.home_defence and crait.home_defence, "both capitals are home worlds")
	var s2 := _sequel()
	s2.get_planet(&"crait").owner = Faction.FIRST_ORDER
	equal(s2.victor(), Faction.FIRST_ORDER, "take Crait to win as the First Order")


func test_sequel_era_connections_are_symmetric_and_resolve() -> void:
	var s := _sequel()
	for p: Planet in s.planets.values():
		for c in p.connections:
			var other: Planet = s.get_planet(c)
			not_null(other, "%s → %s resolves" % [p.id, c])
			if other != null:
				check(other.connections.has(p.id), "%s ↔ %s is two-way" % [p.id, c])


func test_sequel_era_every_planet_pair_has_at_least_one_lane_between() -> void:
	var s := _sequel()
	for p: Planet in s.planets.values():
		if not p.capturable:
			continue
		for c in p.connections:
			var other := s.get_planet(c)
			check(other != null and not other.capturable,
				"%s's every connection is a lane node, not a direct planet edge" % p.id)


func test_sequel_era_lane_is_a_boarding_coop_by_ship_and_role() -> void:
	var s := _sequel()
	var catalog := ContentLoader.load_map_catalog(&"sequel_era")
	var lane := s.get_planet(&"ajankloss_starkiller_space")
	not_null(lane, "the lane resolves")

	var req := Battle.Request.new()
	req.attacker = Faction.RESISTANCE
	req.defender = Faction.FIRST_ORDER
	req.defender_fleet_strength = 5
	var mp := KyberBridge.match_params(req, lane, catalog, Faction.RESISTANCE)
	equal(mp["map_key"], "coop_fosd_attack", "Resistance player boards the First Order Star Destroyer")
	equal(mp["frostbite_mode"], "Mode9", "attack co-op")
	equal(mp["team_one_faction"], "resistance", "Team 1 is the light-side Resistance")

	var req2 := Battle.Request.new()
	req2.attacker = Faction.FIRST_ORDER
	req2.defender = Faction.RESISTANCE
	req2.defender_fleet_strength = 5
	var mp2 := KyberBridge.match_params(req2, lane, catalog, Faction.RESISTANCE)
	equal(mp2["map_key"], "coop_mc85_defend", "Resistance player defends the MC85 Star Cruiser")
	equal(mp2["frostbite_mode"], "ModeDefend", "defend co-op")
	equal(mp2["team_one_faction"], "resistance", "Team 1 is the light-side Resistance")


func test_sequel_era_ship_coop_team_one_is_the_light_side() -> void:
	var s := _sequel()
	var catalog := ContentLoader.load_map_catalog(&"sequel_era")
	var lane := s.get_planet(&"ajankloss_starkiller_space")
	for c in [
		[Faction.RESISTANCE, Faction.FIRST_ORDER, Faction.RESISTANCE, "coop_fosd_attack"],
		[Faction.FIRST_ORDER, Faction.RESISTANCE, Faction.FIRST_ORDER, "coop_mc85_attack"],
		[Faction.FIRST_ORDER, Faction.RESISTANCE, Faction.RESISTANCE, "coop_mc85_defend"],
		[Faction.RESISTANCE, Faction.FIRST_ORDER, Faction.FIRST_ORDER, "coop_fosd_defend"],
	]:
		var req := Battle.Request.new()
		req.attacker = c[0]
		req.defender = c[1]
		req.defender_fleet_strength = 5
		var mp := KyberBridge.match_params(req, lane, catalog, c[2])
		equal(mp["map_key"], c[3], "map for %s attacking %s (player %s)" % [c[0], c[1], c[2]])
		equal(mp["team_one_faction"], "resistance", "Team 1 is the light side for %s" % c[3])


func test_team_side_is_light_one_dark_two() -> void:
	equal(Faction.team_side(Faction.REPUBLIC), 1, "Republic is Team 1")
	equal(Faction.team_side(Faction.REBELLION), 1, "Rebellion is Team 1")
	equal(Faction.team_side(Faction.RESISTANCE), 1, "Resistance is Team 1")
	equal(Faction.team_side(Faction.SEPARATIST), 2, "CIS is Team 2")
	equal(Faction.team_side(Faction.EMPIRE), 2, "Empire is Team 2")
	equal(Faction.team_side(Faction.FIRST_ORDER), 2, "First Order is Team 2")
	equal(Faction.team_side(Faction.NEUTRAL), 0, "Neutral has no team")


func test_sequel_era_garrison_mode_depends_on_who_holds_it() -> void:
	var s := _sequel()
	var catalog := ContentLoader.load_map_catalog(&"sequel_era")

	for case in [
		{"planet": "jakku", "coop_key": "jakku_coop", "other_key": "jakku_blast", "other_mode": "Blast"},
		{"planet": "takodana", "coop_key": "takodana_coop", "other_key": "takodana_blast", "other_mode": "Blast"},
		{"planet": "ajan_kloss", "coop_key": "ajankloss_coop", "other_key": "ajankloss_supremacy", "other_mode": "Mode1"},
	]:
		var planet := s.get_planet(StringName(case["planet"]))
		not_null(planet, "%s resolves" % case["planet"])

		var req := Battle.Request.new()
		req.attacker = Faction.FIRST_ORDER
		req.defender = Faction.RESISTANCE
		req.defender_fleet_strength = 0
		var mp := KyberBridge.match_params(req, planet, catalog, Faction.RESISTANCE)
		equal(mp["map_key"], case["coop_key"], "%s held by the Resistance is CO-OP" % case["planet"])
		equal(mp["frostbite_mode"], "Mode9", "%s CO-OP is the attack role" % case["planet"])

		var req2 := Battle.Request.new()
		req2.attacker = Faction.RESISTANCE
		req2.defender = Faction.FIRST_ORDER
		req2.defender_fleet_strength = 0
		var mp2 := KyberBridge.match_params(req2, planet, catalog, Faction.RESISTANCE)
		equal(mp2["map_key"], case["other_key"], "%s held by the First Order is not CO-OP" % case["planet"])
		equal(mp2["frostbite_mode"], case["other_mode"], "%s's other mode matches" % case["planet"])


func test_sequel_era_hyperlane_graph_is_planar() -> void:
	var s := _sequel()
	var seen := {}
	var segments: Array = []
	for p: Planet in s.planets.values():
		for c in p.connections:
			var other := s.get_planet(c)
			if other == null:
				continue
			var ka := String(p.id)
			var kb := String(c)
			var key := ka + "|" + kb if ka < kb else kb + "|" + ka
			if key in seen:
				continue
			seen[key] = true
			segments.append([p.position, other.position, ka, kb])
	for i in segments.size():
		for j in range(i + 1, segments.size()):
			var a: Array = segments[i]
			var b: Array = segments[j]
			if a[2] == b[2] or a[2] == b[3] or a[3] == b[2] or a[3] == b[3]:
				continue
			check(not _segments_cross(a[0], a[1], b[0], b[1]),
				"edge %s–%s does not cross edge %s–%s" % [a[2], a[3], b[2], b[3]])


func test_every_faction_has_a_victory_and_a_defeat_epilogue() -> void:
	for f in Faction.ALL:
		var v := CampaignEndings.epilogue(f, true, "Kamino")
		check(v.contains("Kamino") and not v.contains("{cap}"), "%s victory names the capital" % f)
		var d := CampaignEndings.epilogue(Faction.opponent(f), false, "Kamino")
		check(d.contains("Kamino") and not d.contains("{cap}"), "%s defeat (loser's view) names the capital" % Faction.opponent(f))
	check(CampaignEndings.epilogue(Faction.REPUBLIC, true, "X") != CampaignEndings.epilogue(Faction.SEPARATIST, true, "X"),
		"each side's ending is its own")
