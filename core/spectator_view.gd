class_name SpectatorView
extends RefCounted


const VERSION := 1


static func from_state(s: GalaxyState) -> Dictionary:
	var owners := {}
	for p: Planet in s.planets.values():
		if p.capturable:
			owners[String(p.id)] = String(p.owner)
	var fleet_list: Array = []
	for f: Fleet in s.fleets.values():
		fleet_list.append({"id": String(f.id), "owner": String(f.owner), "location": String(f.location)})
	var battle := {}
	if s.has_pending_battle():
		for key in ["planet_id", "attacker", "defender", "attacker_fleet_id"]:
			battle[key] = String(s.pending_battle.get(key, ""))
	return {
		"v": VERSION,
		"campaign_id": String(s.campaign_id),
		"turn": s.turn,
		"active_faction": String(s.active_faction),
		"owners": owners,
		"fleets": fleet_list,
		"battle": battle,
		"victor": String(s.victor()),
	}


static func is_readable(view: Dictionary) -> bool:
	return int(view.get("v", 0)) == VERSION and view.has("campaign_id") \
		and view.get("owners") is Dictionary and view.get("fleets") is Array


static func apply(base: GalaxyState, view: Dictionary) -> GalaxyState:
	base.turn = int(view.get("turn", 1))
	base.active_faction = StringName(view.get("active_faction", base.active_faction))
	base.pending_battle = {}
	base.credits = {}
	base.ai_plan = []
	var owners: Dictionary = view.get("owners", {})
	for key in owners:
		var p := base.get_planet(StringName(key))
		if p != null and p.capturable:
			p.owner = StringName(owners[key])
	base.fleets.clear()
	for fd in view.get("fleets", []):
		var f := Fleet.new()
		f.id = StringName(fd.get("id", ""))
		f.owner = StringName(fd.get("owner", Faction.NEUTRAL))
		f.location = StringName(fd.get("location", ""))
		if f.id != &"" and base.get_planet(f.location) != null:
			base.fleets[f.id] = f
	return base
