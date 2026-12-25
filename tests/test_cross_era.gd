extends TestCase


const CROSS := [&"cross_clone_wars", &"cross_galactic_civil_war", &"cross_sequel_era"]
const HOMES := {
	&"cross_clone_wars": [&"kamino", &"geonosis"],
	&"cross_galactic_civil_war": [&"hoth", &"death_star_ii"],
	&"cross_sequel_era": [&"crait", &"starkiller_base"],
}
const ALL_HOMES := [&"kamino", &"geonosis", &"hoth", &"death_star_ii", &"crait", &"starkiller_base"]
const SHARED := [&"naboo", &"kashyyyk", &"felucia", &"endor", &"bespin", &"kessel", &"scarif",
	&"tatooine", &"yavin_iv", &"jakku", &"takodana", &"ajan_kloss"]


func _state(id: StringName) -> GalaxyState:
	var cd := ContentLoader.campaign_def(id)
	return ContentLoader.new_campaign(id, cd.factions[0], 1, Difficulty.DEFAULT, false)


func _worlds(s: GalaxyState) -> Array:
	return s.planets.values().filter(func(p): return p.capturable)


func _lanes(s: GalaxyState) -> Array:
	return s.planets.values().filter(func(p): return not p.capturable)


func test_cross_campaigns_are_indexed_flagged_and_offline_only() -> void:
	for id in CROSS:
		var cd := ContentLoader.campaign_def(id)
		equal(cd.id, id, "%s resolves" % id)
		check(cd.cross_era, "%s is cross_era" % id)
		check(cd.offline_only, "%s is offline_only" % id)
		equal(cd.factions.size(), 2)
	for id in [&"clone_wars", &"galactic_civil_war", &"sequel_era"]:
		var cd := ContentLoader.campaign_def(id)
		check(not cd.cross_era and not cd.offline_only, "%s stays a normal KYBER campaign" % id)


func test_each_cross_campaign_is_its_eras_faction_pair() -> void:
	equal(ContentLoader.campaign_def(&"cross_clone_wars").factions, [Faction.REPUBLIC, Faction.SEPARATIST])
	equal(ContentLoader.campaign_def(&"cross_galactic_civil_war").factions, [Faction.REBELLION, Faction.EMPIRE])
	equal(ContentLoader.campaign_def(&"cross_sequel_era").factions, [Faction.RESISTANCE, Faction.FIRST_ORDER])


func test_fourteen_worlds_and_a_connected_lane_graph() -> void:
	for id in CROSS:
		var s := _state(id)
		equal(_worlds(s).size(), 14, "%s: 12 shared worlds + 2 homes" % id)
		check(_lanes(s).size() >= 13, "%s: plenty of star-nodes to cross (%d)" % [id, _lanes(s).size()])
		for w: Planet in _worlds(s):
			check(not w.connections.is_empty(), "%s/%s is on the lane network" % [id, w.id])


func test_only_the_chosen_eras_homes_exist_and_every_shared_world_does() -> void:
	for id in CROSS:
		var s := _state(id)
		for w in SHARED:
			check(s.get_planet(w) != null, "%s has %s" % [id, w])
		for h in ALL_HOMES:
			var should_exist: bool = (HOMES[id] as Array).has(h)
			equal(s.get_planet(h) != null, should_exist, "%s: home %s present only in its own era" % [id, h])


func test_homes_are_the_capitals_and_everything_else_starts_neutral() -> void:
	for id in CROSS:
		var s := _state(id)
		var cd := ContentLoader.campaign_def(id)
		for p: Planet in _worlds(s):
			if (HOMES[id] as Array).has(p.id):
				check(p.home_defence, "%s home %s is home_defence" % [id, p.id])
				check(p.capital_faction in cd.factions, "%s capital belongs to the era's factions" % p.id)
			else:
				equal(p.owner, Faction.NEUTRAL, "%s/%s starts neutral" % [id, p.id])
				check(not p.home_defence, "%s/%s is not a home" % [id, p.id])
		equal(s.fleets.size(), 2, "%s: one starting fleet per side" % id)


func test_no_neutral_world_offers_galactic_assault() -> void:
	for id in CROSS:
		var s := _state(id)
		var catalog := ContentLoader.load_map_catalog(id)
		for p: Planet in _worlds(s):
			var modes: Array = []
			for key in p.map_pool:
				var e := ContentLoader.find_map(catalog, key)
				check(not e.is_empty(), "%s/%s: pool key %s is in the catalog" % [id, p.id, key])
				modes.append(String(e.get("mode", "")))
			if (HOMES[id] as Array).has(p.id):
				check(modes.has("galactic_assault"), "%s home %s keeps its Galactic Assault" % [id, p.id])
			else:
				check(not modes.has("galactic_assault"), "%s/%s has no Galactic Assault (cross-era)" % [id, p.id])


func test_lanes_are_the_eras_boarding_coop() -> void:
	var expect := {
		&"cross_clone_wars": ["coop_venator_defend", "coop_venator_attack", "coop_dreadnought_defend", "coop_dreadnought_attack"],
		&"cross_galactic_civil_war": ["coop_mc85_defend", "coop_mc85_attack", "coop_fosd_defend", "coop_fosd_attack"],
		&"cross_sequel_era": ["coop_mc85_defend", "coop_mc85_attack", "coop_fosd_defend", "coop_fosd_attack"],
	}
	for id in CROSS:
		var s := _state(id)
		var catalog := ContentLoader.load_map_catalog(id)
		for lane: Planet in _lanes(s):
			equal(lane.map_pool, expect[id], "%s/%s lane pool" % [id, lane.id])
			var branches: int = {&"kamino_space": 3, &"endor_kessel_space": 4, &"kashyyyk_naboo_space": 3,
				&"ajan_kloss_naboo_space_3": 3}.get(lane.id, 2)
			check(lane.connections.size() == 2 or lane.connections.size() == branches,
				"%s/%s lane joins two places unless it is a reviewed branch" % [id, lane.id])
			for c in lane.connections:
				check(not _worlds_beyond(s, lane.id, c).is_empty(), "%s lane %s leads to a world every way" % [id, lane.id])
		for key in expect[id]:
			check(not ContentLoader.find_map(catalog, key).is_empty(), "%s has %s" % [id, key])


func test_connections_are_symmetric_and_resolve() -> void:
	for id in CROSS:
		var s := _state(id)
		for p: Planet in s.planets.values():
			for c in p.connections:
				var other := s.get_planet(c)
				check(other != null, "%s/%s -> %s resolves" % [id, p.id, c])
				if other != null:
					check(other.connections.has(p.id), "%s: %s <-> %s is symmetric" % [id, p.id, c])
		var start: StringName = (HOMES[id] as Array)[0]
		var seen := {start: true}
		var queue: Array = [start]
		while not queue.is_empty():
			var cur: StringName = queue.pop_front()
			for c in s.get_planet(cur).connections:
				if not seen.has(c):
					seen[c] = true
					queue.append(c)
		equal(seen.size(), s.planets.size(), "%s: the whole map is connected" % id)


func _worlds_beyond(s: GalaxyState, from: StringName, next: StringName) -> Array:
	var found: Array = []
	var seen := {from: true, next: true}
	var queue: Array = [next]
	while not queue.is_empty():
		var p := s.get_planet(queue.pop_back())
		if p == null:
			continue
		if p.capturable:
			found.append(p.id)
			continue
		for c in p.connections:
			if not seen.has(c):
				seen[c] = true
				queue.append(c)
	return found


func _world_graph(s: GalaxyState) -> Dictionary:
	var out := {}
	for w: Planet in _worlds(s):
		var near := {}
		for c in w.connections:
			for far in _worlds_beyond(s, w.id, c):
				near[far] = true
		out[w.id] = near.keys()
	return out


func _reaches(graph: Dictionary, from: StringName, to: StringName, blocked: Array) -> bool:
	var seen := {from: true}
	var queue: Array = [from]
	while not queue.is_empty():
		for n in graph[queue.pop_back()]:
			if n == to:
				return true
			if not seen.has(n) and not blocked.has(n):
				seen[n] = true
				queue.append(n)
	return false


func test_there_are_always_several_ways_around() -> void:
	for id in CROSS:
		var s := _state(id)
		var graph := _world_graph(s)
		var home: Array = HOMES[id]
		for w in graph:
			var wanted := 3 if home.has(w) and not [&"hoth", &"starkiller_base"].has(w) else 2
			check((graph[w] as Array).size() >= wanted, "%s/%s has routes to choose from" % [id, w])
		var others: Array = graph.keys().filter(func(w): return not home.has(w))
		var sealed := PackedStringArray()
		for i in others.size():
			for j in range(i + 1, others.size()):
				if not _reaches(graph, home[0], home[1], [others[i], others[j]]):
					sealed.append("%s+%s" % [others[i], others[j]])
		var accepted: Array = {&"cross_galactic_civil_war": ["felucia+bespin", "bespin+tatooine", "scarif+tatooine", "felucia+scarif"],
			&"cross_sequel_era": ["jakku+ajan_kloss"]}.get(id, [])
		var unexpected: Array = Array(sealed).filter(func(pair): return not accepted.has(pair))
		equal(unexpected.size(), 0, "%s: pairs that cut the capitals apart: %s" % [id, ", ".join(unexpected)])


func test_moves_are_evenly_spaced() -> void:
	for id in CROSS:
		var s := _state(id)
		for p: Planet in s.planets.values():
			for c in p.connections:
				var d := CampaignDef.layout_from_position(p.position) - CampaignDef.layout_from_position(s.get_planet(c).position)
				var hop := Vector2(d.x * 13.6, d.y * 5.6).length()
				check(hop >= 1.5 and hop <= 5.9, "%s: %s -> %s is %.1f long" % [id, p.id, c, hop])


func test_reviewed_paths() -> void:
	var s := _state(&"cross_clone_wars")
	var home := s.get_planet(&"kamino")
	equal(home.connections.size(), 2, "Kamino has two ways out")
	equal(s.get_planet(&"kamino_space").connections, [&"kamino", &"endor", &"takodana"], "one of them branches")
	equal(s.get_planet(&"kamino_jakku_space").connections, [&"kamino", &"jakku"], "the other goes to Jakku")
	var graph := _world_graph(s)
	check(not graph[&"geonosis"].has(&"tatooine"), "no Geonosis-Tatooine path")
	equal(graph[&"geonosis"].size(), 3, "three paths lead to Geonosis")
	check(not graph[&"takodana"].has(&"tatooine"), "no Takodana-Tatooine path")
	equal(s.get_planet(&"bespin_scarif_space").connections, [&"bespin", &"scarif"], "one node, those two only")
	equal(s.get_planet(&"bespin_tatooine_space").connections, [&"bespin", &"tatooine"], "one node to Tatooine")
	equal(s.get_planet(&"endor_kessel_space").connections,
		[&"endor", &"kessel", &"takodana", &"felucia_takodana_space"], "the shared Endor-Kessel node")
	equal(s.get_planet(&"felucia_takodana_space").connections, [&"endor_kessel_space", &"felucia"], "on to Felucia")
	equal(s.get_planet(&"kashyyyk_naboo_space").connections, [&"kashyyyk", &"naboo", &"yavin_iv"], "also to Yavin 4")


func test_reviewed_paths_in_the_other_eras() -> void:
	var gcw := _world_graph(_state(&"cross_galactic_civil_war"))
	check(not gcw[&"hoth"].has(&"felucia") and not gcw[&"hoth"].has(&"scarif"), "no Hoth-Felucia or Hoth-Scarif")
	var s := _state(&"cross_sequel_era")
	var seq := _world_graph(s)
	check(not seq[&"crait"].has(&"yavin_iv"), "no Crait-Yavin 4 path")
	check(not seq[&"starkiller_base"].has(&"naboo"), "no Starkiller-Naboo path")
	equal(s.get_planet(&"crait_takodana_space").connections, [&"crait", &"takodana"], "one node on Crait-Takodana")


func test_hyperlane_graph_is_planar() -> void:
	for id in CROSS:
		var s := _state(id)
		var seen := {}
		var segments: Array = []
		for p: Planet in s.planets.values():
			for c in p.connections:
				var ka := String(p.id)
				var kb := String(c)
				var key := ka + "|" + kb if ka < kb else kb + "|" + ka
				if key in seen:
					continue
				seen[key] = true
				segments.append([p.position, s.get_planet(c).position, ka, kb])
		var crossings := 0
		for i in segments.size():
			for j in range(i + 1, segments.size()):
				var a: Array = segments[i]
				var b: Array = segments[j]
				if a[2] == b[2] or a[2] == b[3] or a[3] == b[2] or a[3] == b[3]:
					continue
				if _segments_cross(a[0], a[1], b[0], b[1]):
					crossings += 1
		equal(crossings, 0, "%s: no two constellation lines cross" % id)


func _segments_cross(p1: Vector2, p2: Vector2, p3: Vector2, p4: Vector2) -> bool:
	var d1 := _orient(p3, p4, p1)
	var d2 := _orient(p3, p4, p2)
	var d3 := _orient(p1, p2, p3)
	var d4 := _orient(p1, p2, p4)
	return ((d1 > 0 and d2 < 0) or (d1 < 0 and d2 > 0)) and ((d3 > 0 and d4 < 0) or (d3 < 0 and d4 > 0))


func _orient(a: Vector2, b: Vector2, c: Vector2) -> float:
	return (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)


func test_layout_round_trip_and_range() -> void:
	equal(CampaignDef.layout_from_position(Vector2(500, 400)), Vector2.ZERO, "the encoded centre is the layout origin")
	equal(CampaignDef.layout_from_position(Vector2(900, 70)), Vector2(1, 1), "x right, y up")
	for id in CROSS:
		for p: Planet in _state(id).planets.values():
			var n := CampaignDef.layout_from_position(p.position)
			check(absf(n.x) <= 1.2 and n.y >= -1.0 and n.y <= 1.7, "%s/%s sits on the galaxy image" % [id, p.id])


func _req(attacker: StringName, defender: StringName, fleet: int) -> Battle.Request:
	var r := Battle.Request.new()
	r.attacker = attacker
	r.defender = defender
	r.defender_fleet_strength = fleet
	return r


func test_neutral_garrison_battles_are_blast_or_coop_never_ga() -> void:
	var catalog := ContentLoader.load_map_catalog(&"cross_clone_wars")
	var s := _state(&"cross_clone_wars")
	var dark := Faction.SEPARATIST
	var light := Faction.REPUBLIC
	var cases := [
		[&"naboo", dark, 0, "naboo_blast"],
		[&"naboo", light, 0, "naboo_blast"],
		[&"naboo", dark, 3, "naboo_supremacy"],
		[&"endor", dark, 0, "endor_blast"],
		[&"kessel", dark, 0, "kessel_coop"],
		[&"kessel", light, 0, "kessel_extraction"],
		[&"tatooine", light, 0, "tatooine_blast"],
		[&"tatooine", dark, 0, "tatooine_coop"],
		[&"jakku", light, 0, "jakku_coop"],
		[&"jakku", dark, 0, "jakku_blast"],
		[&"yavin_iv", dark, 0, "yavin_blast"],
	]
	for c in cases:
		var planet := s.get_planet(c[0])
		var attacker := light if c[1] == dark else dark
		var key := KyberBridge.choose_map_key(_req(attacker, c[1], c[2]), planet, catalog, light, true)
		equal(key, c[3], "%s held by %s, fleet %d" % [c[0], c[1], c[2]])


func test_a_home_world_is_still_galactic_assault() -> void:
	for id in CROSS:
		var s := _state(id)
		var cd := ContentLoader.campaign_def(id)
		var catalog := ContentLoader.load_map_catalog(id)
		for h in HOMES[id]:
			var key := KyberBridge.choose_map_key(_req(cd.factions[0], cd.factions[1], 0), s.get_planet(h), catalog, cd.factions[0], true)
			equal(String(ContentLoader.find_map(catalog, key).get("mode", "")), "galactic_assault", "%s/%s" % [id, h])


func test_offline_briefing_is_ok_for_every_world_and_lane_in_every_era() -> void:
	for id in CROSS:
		var s := _state(id)
		var cd := ContentLoader.campaign_def(id)
		var catalog := ContentLoader.load_map_catalog(id)
		for p: Planet in s.planets.values():
			for fleet in [0, 3]:
				var req := _req(cd.factions[1], cd.factions[0], fleet)
				req.planet_id = p.id
				var b := KyberBridge.offline_briefing(req, p, catalog, cd.factions[0], Difficulty.DEFAULT)
				check(bool(b["ok"]), "%s/%s (fleet %d) has a verified map" % [id, p.id, fleet])
				check(String(b["reason"]) == "", "%s/%s needs no stand-in" % [id, p.id])


func _main_layout(const_name: String) -> Dictionary:
	var text := FileAccess.get_file_as_string("res://scripts/main.gd")
	var start := text.find("const %s := {" % const_name)
	var end := text.find("\n}", start)
	var rx := RegEx.new()
	rx.compile("&\"([a-z_0-9]+)\":\\s*Vector2\\(\\s*(-?[0-9.]+)\\s*,\\s*(-?[0-9.]+)\\s*\\)")
	var out := {}
	for m in rx.search_all(text.substr(start, end - start)):
		out[StringName(m.get_string(1))] = Vector2(float(m.get_string(2)), float(m.get_string(3)))
	return out


func test_every_world_sits_where_it_does_in_its_own_campaign() -> void:
	var layouts := {
		&"clone_wars": _main_layout("GALAXY_LAYOUT"),
		&"galactic_civil_war": _main_layout("GCW_LAYOUT"),
		&"sequel_era": _main_layout("SEQUEL_LAYOUT"),
	}
	check(not (layouts[&"clone_wars"] as Dictionary).is_empty(), "parsed GALAXY_LAYOUT")
	var home_era := {&"cross_clone_wars": &"clone_wars", &"cross_galactic_civil_war": &"galactic_civil_war",
		&"cross_sequel_era": &"sequel_era"}
	for id in CROSS:
		var s := _state(id)
		for p: Planet in _worlds(s):
			var want := Vector2.INF
			for era in layouts:
				if (layouts[era] as Dictionary).has(p.id):
					if (HOMES[id] as Array).has(p.id) and era != home_era[id]:
						continue
					want = layouts[era][p.id]
					break
			check(want != Vector2.INF, "%s/%s has a source layout" % [id, p.id])
			var got := CampaignDef.layout_from_position(p.position)
			var limit := 0.24 if [&"kamino", &"bespin", &"kashyyyk", &"jakku", &"tatooine", &"endor", &"takodana", &"felucia", &"crait"].has(p.id) else 0.004
			if p.id == &"jakku":
				limit = 0.4
			if p.id == &"death_star_ii":
				limit = 0.35
			check(got.distance_to(want) < limit, "%s/%s at %s, expected %s" % [id, p.id, got, want])
