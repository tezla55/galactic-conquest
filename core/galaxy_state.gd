class_name GalaxyState
extends RefCounted


const SAVE_VERSION := 7

var version: int = SAVE_VERSION
var turn: int = 1
var campaign_id: StringName = &"clone_wars"
var player_faction: StringName = Faction.REPUBLIC
var active_faction: StringName = Faction.REPUBLIC
var two_player: bool = false
var capture_all: bool = false
var space_battles: bool = false
var planets: Dictionary = {}
var fleets: Dictionary = {}
var credits: Dictionary = {}
var pending_battle: Dictionary = {}
var ai_plan: Array = []
var campaign_seed: int = 0
var difficulty: StringName = Difficulty.DEFAULT
var ai_opened: bool = false
var ai_opening_phase: bool = false
var battles_won: Dictionary = {}
var battles_lost: Dictionary = {}
var worlds_captured: Dictionary = {}
var _fleet_serial: int = 0


func _init() -> void:
	credits = {}


func get_planet(planet_id: StringName) -> Planet:
	return planets.get(planet_id, null)


func get_fleet(fleet_id: StringName) -> Fleet:
	return fleets.get(fleet_id, null)


func capital_for(faction: StringName) -> Planet:
	for p: Planet in planets.values():
		if p.capital_faction == faction:
			return p
	return null


func planets_owned_by(faction: StringName) -> Array[Planet]:
	var out: Array[Planet] = []
	for p: Planet in planets.values():
		if p.owner == faction:
			out.append(p)
	return out


func fleets_owned_by(faction: StringName) -> Array[Fleet]:
	var out: Array[Fleet] = []
	for f: Fleet in fleets.values():
		if f.owner == faction:
			out.append(f)
	return out


func fleets_at(planet_id: StringName) -> Array[Fleet]:
	var out: Array[Fleet] = []
	for f: Fleet in fleets.values():
		if f.location == planet_id:
			out.append(f)
	return out


func fleet_at(planet_id: StringName, faction: StringName) -> Fleet:
	for f: Fleet in fleets.values():
		if f.location == planet_id and f.owner == faction:
			return f
	return null


const INCOME_MULTIPLIER_CAP := 4
const INCOME_BONUS_PER_WORLD := 0.5
const BASE_INCOME_MULTIPLIER := 2.0
const INCOME_CAP := 1000
const MAX_CREDITS := 6000
const INCOME_EXTRA_PER_WORLD := 50

func income_for(faction: StringName) -> int:
	var base := 0
	var owned := 0
	for p: Planet in planets.values():
		if p.owner == faction and p.capturable:
			base += p.income
			owned += 1
	if owned == 0:
		return 0
	var total := int(base * (BASE_INCOME_MULTIPLIER + INCOME_BONUS_PER_WORLD * (mini(owned, INCOME_MULTIPLIER_CAP) - 1)))
	return mini(total, INCOME_CAP)


func victor() -> StringName:
	if capture_all:
		return _holder_of_every_world()
	for p: Planet in planets.values():
		if p.capital_faction == &"":
			continue
		if Faction.is_playable(p.owner) and p.owner != p.capital_faction:
			return p.owner
	return Faction.NEUTRAL


func _holder_of_every_world() -> StringName:
	var holder: StringName = Faction.NEUTRAL
	for p: Planet in planets.values():
		if not p.capturable:
			continue
		if not Faction.is_playable(p.owner):
			return Faction.NEUTRAL
		if holder != Faction.NEUTRAL and p.owner != holder:
			return Faction.NEUTRAL
		holder = p.owner
	return holder


func is_over() -> bool:
	return victor() != Faction.NEUTRAL


func has_pending_battle() -> bool:
	return not pending_battle.is_empty()


func battles_won_by(faction: StringName) -> int:
	return int(battles_won.get(faction, 0))


func battles_lost_by(faction: StringName) -> int:
	return int(battles_lost.get(faction, 0))


func worlds_captured_by(faction: StringName) -> int:
	return int(worlds_captured.get(faction, 0))


func add_planet(planet: Planet) -> void:
	planets[planet.id] = planet


func spawn_fleet(owner: StringName, location: StringName, strength: int) -> Fleet:
	_fleet_serial += 1
	var f := Fleet.new()
	f.id = StringName("fleet_%d" % _fleet_serial)
	f.owner = owner
	f.location = location
	f.strength = clampi(strength, Fleet.MIN_STRENGTH, Fleet.MAX_STRENGTH)
	fleets[f.id] = f
	return f


func remove_fleet(fleet_id: StringName) -> void:
	fleets.erase(fleet_id)


func record_battle_result(winner: StringName, loser: StringName) -> void:
	battles_won[winner] = battles_won_by(winner) + 1
	battles_lost[loser] = battles_lost_by(loser) + 1


func record_world_captured(faction: StringName) -> void:
	worlds_captured[faction] = worlds_captured_by(faction) + 1


func to_dict() -> Dictionary:
	var planet_list: Array = []
	for p: Planet in planets.values():
		planet_list.append(p.to_dict())
	var fleet_list: Array = []
	for f: Fleet in fleets.values():
		fleet_list.append(f.to_dict())
	var credit_map := {}
	for k: StringName in credits:
		credit_map[String(k)] = int(credits[k])
	return {
		"version": version,
		"turn": turn,
		"campaign_id": String(campaign_id),
		"player_faction": String(player_faction),
		"active_faction": String(active_faction),
		"two_player": two_player,
		"capture_all": capture_all,
		"space_battles": space_battles,
		"planets": planet_list,
		"fleets": fleet_list,
		"credits": credit_map,
		"pending_battle": pending_battle,
		"difficulty": String(difficulty),
		"ai_opened": ai_opened,
		"ai_opening_phase": ai_opening_phase,
		"ai_plan": ai_plan.duplicate(true),
		"campaign_seed": campaign_seed,
		"fleet_serial": _fleet_serial,
		"battles_won": _stringify_faction_map(battles_won),
		"battles_lost": _stringify_faction_map(battles_lost),
		"worlds_captured": _stringify_faction_map(worlds_captured),
	}


static func _stringify_faction_map(m: Dictionary) -> Dictionary:
	var out := {}
	for k: StringName in m:
		out[String(k)] = int(m[k])
	return out


static func _faction_map_from_dict(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[StringName(k)] = int(d[k])
	return out


static func from_dict(d: Dictionary) -> GalaxyState:
	var s := GalaxyState.new()
	s.version = int(d.get("version", SAVE_VERSION))
	s.turn = int(d.get("turn", 1))
	s.campaign_id = StringName(d.get("campaign_id", "clone_wars"))
	s.player_faction = StringName(d.get("player_faction", Faction.REPUBLIC))
	s.active_faction = StringName(d.get("active_faction", d.get("player_faction", Faction.REPUBLIC)))
	s.two_player = bool(d.get("two_player", false))
	s.capture_all = bool(d.get("capture_all", false))
	s.space_battles = bool(d.get("space_battles", false))
	s.campaign_seed = int(d.get("campaign_seed", 0))
	s.ai_opened = bool(d.get("ai_opened", false))
	s.ai_opening_phase = bool(d.get("ai_opening_phase", false))
	s._fleet_serial = int(d.get("fleet_serial", 0))
	for pd in d.get("planets", []):
		var p := Planet.from_dict(pd)
		s.planets[p.id] = p
	for fd in d.get("fleets", []):
		var f := Fleet.from_dict(fd)
		s.fleets[f.id] = f
	var credit_map: Dictionary = d.get("credits", {})
	for k in credit_map:
		s.credits[StringName(k)] = int(credit_map[k])
	s.pending_battle = d.get("pending_battle", {})
	s.difficulty = Difficulty.normalise(StringName(d.get("difficulty", Difficulty.DEFAULT)))
	s.ai_plan = (d.get("ai_plan", []) as Array).duplicate(true)
	s.battles_won = _faction_map_from_dict(d.get("battles_won", {}))
	s.battles_lost = _faction_map_from_dict(d.get("battles_lost", {}))
	s.worlds_captured = _faction_map_from_dict(d.get("worlds_captured", {}))
	return s


func copy() -> GalaxyState:
	return GalaxyState.from_dict(to_dict())
