class_name Battle
extends RefCounted


class Request extends RefCounted:
	var id: String = ""
	var planet_id: StringName = &""
	var attacker: StringName = Faction.NEUTRAL
	var defender: StringName = Faction.NEUTRAL
	var attacker_fleet_id: StringName = &""
	var attacker_strength: int = 0
	var defender_strength: int = 0
	var attacker_reinforcement: int = 0
	var defender_reinforcement: int = 0
	var defender_fleet_strength: int = 0
	var attacker_training: int = 0
	var defender_training: int = 0
	var turn: int = 0
	var lane_map_key: String = ""
	var space_battle: bool = false

	func to_dict() -> Dictionary:
		return {
			"id": id,
			"planet_id": String(planet_id),
			"attacker": String(attacker),
			"defender": String(defender),
			"attacker_fleet_id": String(attacker_fleet_id),
			"attacker_strength": attacker_strength,
			"defender_strength": defender_strength,
			"attacker_reinforcement": attacker_reinforcement,
			"defender_reinforcement": defender_reinforcement,
			"defender_fleet_strength": defender_fleet_strength,
			"attacker_training": attacker_training,
			"defender_training": defender_training,
			"turn": turn,
			"lane_map_key": lane_map_key,
			"space_battle": space_battle,
		}

	static func from_dict(d: Dictionary) -> Request:
		var r := Request.new()
		r.id = String(d.get("id", ""))
		r.planet_id = StringName(d.get("planet_id", ""))
		r.attacker = StringName(d.get("attacker", Faction.NEUTRAL))
		r.defender = StringName(d.get("defender", Faction.NEUTRAL))
		r.attacker_fleet_id = StringName(d.get("attacker_fleet_id", ""))
		r.attacker_strength = int(d.get("attacker_strength", 0))
		r.defender_strength = int(d.get("defender_strength", 0))
		r.attacker_reinforcement = int(d.get("attacker_reinforcement", 0))
		r.defender_reinforcement = int(d.get("defender_reinforcement", 0))
		r.defender_fleet_strength = int(d.get("defender_fleet_strength", 0))
		r.attacker_training = int(d.get("attacker_training", int(bool(d.get("attacker_has_training", false)))))
		r.defender_training = int(d.get("defender_training", int(bool(d.get("defender_has_training", false)))))
		r.turn = int(d.get("turn", 0))
		r.lane_map_key = String(d.get("lane_map_key", ""))
		r.space_battle = bool(d.get("space_battle", false))
		return r


class Result extends RefCounted:
	var request_id: String = ""
	var victor: StringName = Faction.NEUTRAL
	var attacker_losses: int = 0
	var defender_losses: int = 0
	var completed: bool = false
	var abandoned_by: StringName = Faction.NEUTRAL
	var loser_retreats: bool = false

	func to_dict() -> Dictionary:
		return {
			"request_id": request_id,
			"victor": String(victor),
			"attacker_losses": attacker_losses,
			"defender_losses": defender_losses,
			"completed": completed,
			"abandoned_by": String(abandoned_by),
			"loser_retreats": loser_retreats,
		}

	static func from_dict(d: Dictionary) -> Result:
		var r := Result.new()
		r.request_id = String(d.get("request_id", ""))
		r.victor = StringName(d.get("victor", Faction.NEUTRAL))
		r.attacker_losses = int(d.get("attacker_losses", 0))
		r.defender_losses = int(d.get("defender_losses", 0))
		r.completed = bool(d.get("completed", false))
		r.abandoned_by = StringName(d.get("abandoned_by", Faction.NEUTRAL))
		r.loser_retreats = bool(d.get("loser_retreats", false))
		return r


static func make_request_id(turn: int, planet_id: StringName, fleet_id: StringName) -> String:
	return "t%d-%s-%s" % [turn, String(planet_id), String(fleet_id)]
