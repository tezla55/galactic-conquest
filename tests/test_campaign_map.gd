extends TestCase


func _campaign() -> GalaxyState:
	return ContentLoader.new_campaign(&"clone_wars", Faction.REPUBLIC, 1, Difficulty.DEFAULT, false)


func test_every_connection_is_symmetric_and_resolves() -> void:
	var s := _campaign()
	for p: Planet in s.planets.values():
		for c in p.connections:
			var other: Planet = s.get_planet(c)
			not_null(other, "%s → %s resolves to a real node" % [p.id, c])
			if other != null:
				check(other.connections.has(p.id),
					"%s ↔ %s is a two-way hyperlane" % [p.id, c])


func test_geonosis_reaches_the_map_through_two_lanes() -> void:
	var s := _campaign()
	var geo := s.get_planet(&"geonosis")
	not_null(geo, "Geonosis exists")
	equal(geo.connections.size(), 2, "Geonosis has exactly two hyperlanes")
	check(geo.connections.has(&"geonosis_felucia_space"), "Geonosis ↔ Felucia lane")
	check(geo.connections.has(&"kashyyyk_geonosis_space"), "Geonosis ↔ Kashyyyk lane")
	check(not geo.connections.has(&"kashyyyk"), "no direct edge to Kashyyyk — the lane sits between them")
	is_null(s.get_planet(&"ryloth"), "Ryloth no longer exists")
	is_null(s.get_planet(&"geonosis_ryloth_space"), "its lane is gone too")

	for lane_id in [&"geonosis_felucia_space", &"kashyyyk_geonosis_space"]:
		var lane := s.get_planet(lane_id)
		not_null(lane, "%s exists" % lane_id)
		check(not lane.capturable, "%s is a non-ownable space lane" % lane_id)

	var felucia := s.get_planet(&"felucia")
	check(felucia.connections.has(&"geonosis_felucia_space"), "Felucia is on the Geonosis lane")
	var kashyyyk := s.get_planet(&"kashyyyk")
	check(kashyyyk.connections.has(&"kashyyyk_geonosis_space"), "Kashyyyk is on the Geonosis lane")
	check(not kashyyyk.connections.has(&"geonosis"), "no direct edge — the lane sits between them")


func test_geonosis_sits_clear_of_kamino() -> void:
	var s := _campaign()
	var geo := s.get_planet(&"geonosis")
	var kam := s.get_planet(&"kamino")
	check(geo.position.distance_to(kam.position) > 500.0,
		"Geonosis is well away from Kamino on the map")


func test_the_capitals_are_still_the_win_conditions() -> void:
	var s := _campaign()
	equal(s.get_planet(&"geonosis").capital_faction, Faction.SEPARATIST, "Geonosis is the CIS capital")
	equal(s.get_planet(&"kamino").capital_faction, Faction.REPUBLIC, "Kamino is the Republic capital")
