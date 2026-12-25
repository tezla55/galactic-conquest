extends TestCase


func _state() -> GalaxyState:
	var s := ContentLoader.new_campaign(&"clone_wars", Faction.REPUBLIC, 1, Difficulty.DEFAULT, false)
	s.credits = {Faction.REPUBLIC: 4321, Faction.SEPARATIST: 987}
	for f: Fleet in s.fleets.values():
		f.strength = 7
		f.reinforcement_tier = 3
		f.combat_training_level = 2
	return s


func test_the_view_never_carries_hidden_information() -> void:
	var text := JSON.stringify(SpectatorView.from_state(_state()))
	for secret in ["credits", "4321", "987", "strength", "reinforcement", "training", "difficulty",
			"seed", "ai_plan", "garrison", "income"]:
		check(not text.contains(secret), "the view must not mention '%s'" % secret)


func test_each_fleet_exposes_only_who_and_where() -> void:
	for f in SpectatorView.from_state(_state())["fleets"]:
		equal((f as Dictionary).keys().size(), 3, "id, owner, location - nothing else")


func test_a_pending_battle_shows_only_where_and_who() -> void:
	var s := _state()
	s.pending_battle = {"planet_id": "naboo", "attacker": "republic", "defender": "separatist",
		"attacker_strength": 9, "attacker_training": 3, "attacker_fleet_id": "f1"}
	var battle: Dictionary = SpectatorView.from_state(s)["battle"]
	equal(battle, {"planet_id": "naboo", "attacker": "republic", "defender": "separatist",
		"attacker_fleet_id": "f1"})


func test_applying_a_view_reproduces_the_visible_map() -> void:
	var s := _state()
	s.turn = 5
	s.get_planet(&"naboo").owner = Faction.SEPARATIST
	var fleet: Fleet = s.fleets.values()[0]
	fleet.location = &"naboo"
	var view: Dictionary = JSON.parse_string(JSON.stringify(SpectatorView.from_state(s)))
	check(SpectatorView.is_readable(view), "survives the trip through JSON")
	var seen := SpectatorView.apply(_state(), view)
	equal(seen.turn, 5)
	equal(seen.get_planet(&"naboo").owner, Faction.SEPARATIST)
	equal(seen.fleets.size(), s.fleets.size())
	equal((seen.fleets[fleet.id] as Fleet).location, &"naboo")
	equal((seen.fleets[fleet.id] as Fleet).strength, 1, "strength was never sent")
	equal((seen.fleets[fleet.id] as Fleet).reinforcement_tier, 0)
	check(seen.credits.is_empty(), "no treasury on the viewer's side")


func test_junk_is_not_readable() -> void:
	check(not SpectatorView.is_readable({}), "empty")
	check(not SpectatorView.is_readable({"v": 99, "campaign_id": "clone_wars", "owners": {}, "fleets": []}), "other version")
	check(not SpectatorView.is_readable({"v": 1, "campaign_id": "clone_wars", "owners": [], "fleets": []}), "wrong shape")
