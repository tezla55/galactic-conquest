class_name KyberBridge
extends RefCounted


const IMAGE := "ghcr.io/armchairdevelopers/kyber-server:latest"

const BOTS_BASE := 4
const BOTS_PER_STRENGTH := 2
const BOTS_MAX := 20

const MODE_BOTS := {
	"galactic_assault": [20, 4, 24],
	"blast": [14, 3, 20],
	"extraction": [8, 2, 12],
	"coop": [8, 0, 8],
	"supremacy": [20, 4, 32],
	"capital_supremacy": [20, 4, 32],
}
const MODE_BOTS_DEFAULT := [20, 4, 32]
const LEVELLED_ASSAULT_BONUS := 2
const KYBER_BOTS_PER_TIER := 4

const COOP_PLAYER_BOTS := 8
const OFFLINE_COOP_BASE := 17
const COOP_ENEMY_BOTS: Array[int] = [10, 12, 14, 16]

const KYBER_AIM_PLAYER := [2.5, 2.0, 1.5, 1.0]
const KYBER_AIM_ENEMY := [1.75, 1.25, 1.0, 0.5]
const KYBER_AIM_COOP_PLAYER := [1.1, 0.8, 0.5, 0.25]
const KYBER_AIM_COOP_ENEMY := [2.25, 1.75, 1.25, 0.75]

const HERO_PROB_BASE := 0.04
const HERO_PROB_PER_TIER := 0.10
const HERO_PROB_TWO_PLAYER := 0.30


static func hero_spawn_probability(ai_reinforcement_tier: int, two_player: bool = false) -> float:
	if two_player:
		return HERO_PROB_TWO_PLAYER
	return clampf(HERO_PROB_BASE + HERO_PROB_PER_TIER * maxi(0, ai_reinforcement_tier), 0.0, 1.0)


const KYBER_MATCH_MAX_S := 0
const KYBER_MATCH_MARGIN := 0


class LaunchSpec extends RefCounted:
	var ok: bool = false
	var reason: String = ""
	var request_id: String = ""
	var map_key: String = ""
	var mode: String = ""
	var attacker_bots: int = 0
	var defender_bots: int = 0
	var max_players: int = 40
	var rotation_base64: String = ""
	var env: Dictionary = {}

	func to_dict() -> Dictionary:
		return {
			"ok": ok,
			"reason": reason,
			"request_id": request_id,
			"map_key": map_key,
			"mode": mode,
			"attacker_bots": attacker_bots,
			"defender_bots": defender_bots,
			"max_players": max_players,
			"rotation_base64": rotation_base64,
			"env": env,
		}


static func bots_for_strength(strength: int) -> int:
	return clampi(BOTS_BASE + strength * BOTS_PER_STRENGTH, BOTS_BASE, BOTS_MAX)


static func _mode_bots(mode: String) -> Array:
	return MODE_BOTS.get(mode, MODE_BOTS_DEFAULT)


static func fleet_bots(reinforcement_tier: int, mode: String = "") -> int:
	var s := _mode_bots(mode)
	return clampi(int(s[0]) + maxi(0, reinforcement_tier) * int(s[1]), int(s[0]), int(s[2]))


static func garrison_bots(mode: String) -> int:
	return int(_mode_bots(mode)[0])


static func defender_bots(has_fleet: bool, reinforcement_tier: int, mode: String, _is_home: bool) -> int:
	if has_fleet:
		return fleet_bots(reinforcement_tier, mode)
	return garrison_bots(mode)


static func coop_enemy_bots(reinforcement_tier: int) -> int:
	return COOP_ENEMY_BOTS[clampi(reinforcement_tier, 0, COOP_ENEMY_BOTS.size() - 1)]


static func reserve_human_slots(bots_t1: int, bots_t2: int, humans_t1: int, humans_t2: int) -> Array[int]:
	return [maxi(1, bots_t1 - humans_t1), maxi(1, bots_t2 - humans_t2)]


const BOARDING_SHARE_BY_TRAINING := [35, 50, 65, 80]


static func boarding_params(human_team: int, two_humans: bool, training_t1: int, training_t2: int) -> Dictionary:
	var top := BOARDING_SHARE_BY_TRAINING.size() - 1
	return {
		"help_t1": two_humans or human_team != 1,
		"help_t2": two_humans or human_team != 2,
		"share_t1": int(BOARDING_SHARE_BY_TRAINING[clampi(training_t1, 0, top)]),
		"share_t2": int(BOARDING_SHARE_BY_TRAINING[clampi(training_t2, 0, top)]),
	}


static func team_aim(is_player_team: bool, training_level: int, coop: bool = false) -> float:
	var table: Array
	if coop:
		table = KYBER_AIM_COOP_PLAYER if is_player_team else KYBER_AIM_COOP_ENEMY
	else:
		table = KYBER_AIM_PLAYER if is_player_team else KYBER_AIM_ENEMY
	return float(table[clampi(training_level, 0, table.size() - 1)])


static func choose_map_key(request: Battle.Request, planet: Planet, catalog: Dictionary = {},
		player_faction: StringName = Faction.REPUBLIC, offline: bool = false) -> String:
	if planet.map_pool.is_empty():
		return ""

	if request.space_battle and not planet.capturable and not ContentLoader.find_map(catalog, "space_battle").is_empty():
		return "space_battle"

	if not planet.capturable:
		if offline:
			var coop_key := _lane_coop_key(request, catalog, player_faction)
			if coop_key != "":
				return coop_key
		if request.lane_map_key != "" and planet.map_pool.has(request.lane_map_key):
			return request.lane_map_key
		for end in catalog.get("lane_ends", {}).get(String(planet.id), []):
			var supremacy := _supremacy_key(catalog, String(end))
			if supremacy != "":
				return supremacy
		var want_role := "attack" if player_faction == request.attacker else "defend"
		for key in planet.map_pool:
			var e := ContentLoader.find_map(catalog, key)
			if String(e.get("defender_faction", "")) != String(request.defender):
				continue
			if not e.has("coop_role") or String(e.get("coop_role", "")) == want_role:
				return key
		for key2 in planet.map_pool:
			if not ContentLoader.find_map(catalog, key2).is_empty():
				return key2
		return planet.map_pool[0]

	if planet.home_defence:
		for m in catalog.get("maps", []):
			if String(m.get("planet", "")) == String(planet.id) and String(m.get("mode", "")) == "galactic_assault":
				return String(m.get("key", ""))

	var is_fleet_battle := request.defender_fleet_strength > 0
	var defender := String(request.defender)
	var best_key := ""
	var best_score := -1
	for m in catalog.get("maps", []):
		if String(m.get("planet", "")) != String(planet.id):
			continue
		var score := _score_map_entry(m, is_fleet_battle, defender)
		if score > best_score:
			best_score = score
			best_key = String(m.get("key", ""))
	return best_key if best_key != "" else planet.map_pool[0]


static func _supremacy_key(catalog: Dictionary, planet_id: String) -> String:
	for m in catalog.get("maps", []):
		if String(m.get("planet", "")) == planet_id and String(m.get("mode", "")) == "supremacy" \
				and String(m.get("trigger", "any")) != "lane":
			return String(m.get("key", ""))
	return ""


static func _lane_coop_key(request: Battle.Request, catalog: Dictionary, player_faction: StringName) -> String:
	var want_role := "attack" if player_faction == request.attacker else "defend"
	for m in catalog.get("maps", []):
		if String(m.get("mode", "")) == "coop" and String(m.get("coop_role", "")) == want_role 				and String(m.get("defender_faction", "")) == String(request.defender):
			return String(m.get("key", ""))
	return ""


static func _score_map_entry(m: Dictionary, is_fleet_battle: bool, defender: String) -> int:
	var score := 0
	match String(m.get("trigger", "any")):
		"fleet":
			if not is_fleet_battle:
				return -1
			score += 4
		"garrison":
			if is_fleet_battle:
				return -1
			score += 4
		"lane":
			return -1
		_:
			score += 2
	var held := String(m.get("held_by", ""))
	if held != "":
		if held != defender:
			return -1
		score += 1
	return score


static func resolve_map(request: Battle.Request, planet: Planet, catalog: Dictionary,
		player_faction: StringName = Faction.REPUBLIC, offline: bool = false) -> Dictionary:
	var key := choose_map_key(request, planet, catalog, player_faction, offline)
	var entry := ContentLoader.find_map(catalog, key)
	var fallback_from := ""
	if _is_placeholder(entry):
		var supr := _planet_supremacy_key(planet, catalog)
		if supr != "" and supr != key:
			fallback_from = mode_display_name(String(entry.get("mode", "")))
			key = supr
			entry = ContentLoader.find_map(catalog, key)
	return {"key": key, "entry": entry, "fallback_from": fallback_from}


static func build_briefing(request: Battle.Request, planet: Planet, catalog: Dictionary,
		player_faction: StringName = Faction.REPUBLIC, offline: bool = false) -> Dictionary:
	var resolved := resolve_map(request, planet, catalog, player_faction, offline)
	var key: String = resolved["key"]
	var entry: Dictionary = resolved["entry"]
	return {
		"map_key": key,
		"map_name": String(entry.get("display_name", planet.display_name)),
		"mode": String(entry.get("mode", "")),
		"mode_name": mode_display_name(String(entry.get("mode", "")), String(entry.get("coop_role", ""))),
		"fallback_from": String(resolved["fallback_from"]),
		"attacker": Faction.display_name(request.attacker),
		"defender": Faction.display_name(request.defender),
		"attacker_bots": fleet_bots(request.attacker_reinforcement, String(entry.get("mode", ""))),
		"defender_bots": defender_bots(request.defender_fleet_strength > 0, request.defender_reinforcement,
			String(entry.get("mode", "")), planet.home_defence),
		"attacker_reinforcement": request.attacker_reinforcement,
		"defender_reinforcement": request.defender_reinforcement,
		"defender_has_fleet": request.defender_fleet_strength > 0,
	}


const IA_DIFFICULTIES: Array[String] = ["Rookie", "Default", "Expert", "Elite"]
const IA_HEROES: Array[int] = [1, 1, 2, 2]
const IA_REINFORCEMENTS: Array[int] = [4, 6, 8, 10]
const IA_LIGHT_VEHICLES: Array[int] = [1, 1, 2, 3]
const IA_HEAVY_VEHICLES: Array[int] = [0, 1, 1, 2]
const IA_VEHICLE_MODES := ["supremacy", "capital_supremacy", "galactic_assault"]
const IA_AGGRESSION := {"Rookie": "Passive", "Default": "Default", "Expert": "Aggressive", "Elite": "Very Aggressive"}
const IA_ERAS := {&"republic": "Prequel Era", &"separatist": "Prequel Era", &"rebellion": "Original Era",
	&"empire": "Original Era", &"resistance": "Sequel Era", &"first_order": "Sequel Era"}
const IA_COOP_DEFAULT_SIDE := {
	"yavin_iv": {"attack": 2, "defend": 1},
	"kashyyyk": {"attack": 2, "defend": 1},
	"felucia": {"attack": 1, "defend": 2},
	"scarif": {"attack": 1, "defend": 2},
	"kessel": {"attack": 1, "defend": 2},
	"jakku": {"attack": 2, "defend": 1},
	"takodana": {"attack": 2, "defend": 1},
}
const IA_COOP_LAYOUTS := {
	"tatooine": {"attack": {1: "Jabba's Palace", 2: "Mos Eisley"}, "defend": {1: "Mos Eisley", 2: "Jabba's Palace"}},
}
const IA_SUPREMACY: Array[String] = ["geonosis", "kamino", "naboo", "kashyyyk", "felucia", "scarif",
	"tatooine", "yavin_iv", "hoth", "death_star_ii", "jakku", "takodana", "ajan_kloss"]
const IA_COOP: Array[String] = ["geonosis", "kamino", "naboo", "kashyyyk", "felucia", "kessel",
	"scarif", "tatooine", "yavin_iv", "hoth", "endor", "death_star_ii", "jakku", "takodana",
	"starkiller_base", "ajan_kloss"]
const IA_ASSAULT_DEFENDER := {"geonosis": &"separatist", "kamino": &"republic", "naboo": &"republic",
	"kashyyyk": &"republic", "tatooine": &"rebellion", "yavin_iv": &"rebellion", "hoth": &"rebellion",
	"endor": &"empire", "death_star_ii": &"empire", "takodana": &"resistance",
	"starkiller_base": &"first_order", "crait": &"resistance"}
const IA_MOVEMENT := {"Rookie": "Default", "Default": "Default", "Expert": "High", "Elite": "Very High"}
const IA_ENEMY_GAP := 1.5
const IA_PLAYER_GAP := 0.5


static func arcade_ai(campaign_difficulty: StringName, big: bool, enemy_training: int,
		player_training: int, coop := false) -> Dictionary:
	if coop:
		return _coop_ai(campaign_difficulty, enemy_training, player_training)
	var lead := enemy_training - player_training
	var difficulty := 1 if lead < 0 else (2 if lead == 0 else 3)
	var reactivity := 1 if lead < 0 else (2 if lead < 2 else 3)
	if not big:
		if enemy_training >= TurnResolver.MAX_COMBAT_TRAINING:
			reactivity = 3
		else:
			reactivity = 2 if enemy_training > 0 else 1
	var shift := 0
	if campaign_difficulty == Difficulty.EASY:
		shift = -1
	elif campaign_difficulty == Difficulty.HARD:
		shift = 1
	if coop:
		shift -= 1
	var top := IA_DIFFICULTIES.size() - 1
	var lowest := 0 if campaign_difficulty == Difficulty.EASY else 1
	difficulty = clampi(difficulty + shift, lowest, top)
	reactivity = clampi(reactivity + shift, lowest, top)
	return {
		"difficulty": IA_DIFFICULTIES[difficulty],
		"reactivity": IA_DIFFICULTIES[reactivity],
		"aggression": IA_AGGRESSION[IA_DIFFICULTIES[difficulty]],
		"movement": IA_MOVEMENT[IA_DIFFICULTIES[difficulty]],
	}


static func _coop_ai(campaign_difficulty: StringName, enemy_training: int, player_training: int) -> Dictionary:
	var difficulty := "Default"
	if campaign_difficulty == Difficulty.EASY:
		difficulty = "Rookie"
	elif campaign_difficulty == Difficulty.HARD:
		difficulty = "Expert"
	var fast := enemy_training >= 1 or player_training <= 1
	var ability := player_training <= 2
	var reactivity := "Expert" if (enemy_training >= 3 or player_training <= 0) else "Default"
	return {
		"difficulty": difficulty,
		"reactivity": reactivity,
		"aggression": "Aggressive" if enemy_training >= 2 else "Default",
		"movement": "High" if fast else "Default",
		"ability": "Aggressive" if ability else "Default",
	}


static func arcade_team_sizes(mode: String, player_level: int, enemy_level: int) -> Array[int]:
	var table := _mode_bots(mode)
	var base := fleet_bots(mini(player_level, enemy_level), mode)
	var lead := enemy_level - player_level
	var gap := ceili(absi(lead) * int(table[1]) * (IA_ENEMY_GAP if lead > 0 else IA_PLAYER_GAP))
	var strong := mini(int(table[2]), base + gap)
	var weak := base - (gap - (strong - base))
	var out: Array[int] = []
	out.append(weak if lead > 0 else strong)
	out.append(strong if lead > 0 else weak)
	return out


static func arcade_factions(mode: String, coop_role: String, planet_id: StringName, lane: bool,
		player_faction: StringName) -> Dictionary:
	var side := Faction.team_side(player_faction)
	var out := {"cross_era": String(IA_ERAS.get(player_faction, "Disabled")), "play_as": side,
		"light": "", "dark": "", "note": "", "layout": ""}
	if mode != "coop" or lane:
		return out
	var layouts: Dictionary = IA_COOP_LAYOUTS.get(String(planet_id), {})
	if layouts.has(coop_role):
		out["layout"] = String(layouts[coop_role][side])
		return out
	var fixed := int((IA_COOP_DEFAULT_SIDE.get(String(planet_id), {}) as Dictionary).get(coop_role, 0))
	if fixed == side:
		return out
	out["cross_era"] = "Faction Selector"
	var me := Faction.display_name(player_faction)
	var them := Faction.display_name(Faction.opponent(player_faction))
	if fixed == 0:
		out["play_as"] = 0
		var doing := "attacking" if coop_role == "attack" else "defending"
		out["note"] = "Give %s the side that is %s, and %s the other." % [me, doing, them]
	else:
		out["play_as"] = fixed
		out["light"] = me if fixed == 1 else them
		out["dark"] = them if fixed == 1 else me
	return out


static func arcade_side_units(level: int, mode: String) -> Dictionary:
	var i := clampi(level, 0, IA_HEROES.size() - 1)
	var out := {"heroes": IA_HEROES[i], "reinforcements": IA_REINFORCEMENTS[i]}
	if IA_VEHICLE_MODES.has(mode):
		out["light_vehicles"] = IA_LIGHT_VEHICLES[i]
		out["heavy_vehicles"] = IA_HEAVY_VEHICLES[i]
	return out


static func offline_map(request: Battle.Request, planet: Planet, catalog: Dictionary,
		player_faction: StringName) -> Dictionary:
	var resolved := resolve_map(request, planet, catalog, player_faction, true)
	var entry: Dictionary = resolved["entry"]
	var out := {"entry": entry, "mode": String(entry.get("mode", "")), "coop_role": String(entry.get("coop_role", "")),
		"ok": not _is_placeholder(entry), "fallback_from": String(resolved["fallback_from"])}
	if out["mode"] == "coop" and out["coop_role"] == "":
		out["coop_role"] = "attack" if String(request.attacker) == String(player_faction) else "defend"
	if not planet.capturable or planet.home_defence:
		return out
	var world := String(planet.id)
	var mode := "blast"
	var role := ""
	if request.defender_fleet_strength > 0:
		if IA_SUPREMACY.has(world):
			mode = "supremacy"
	elif StringName(IA_ASSAULT_DEFENDER.get(world, &"")) == request.defender:
		mode = "galactic_assault"
	elif IA_COOP.has(world):
		mode = "coop"
		role = "attack" if String(request.attacker) == String(player_faction) else "defend"
	out.merge({"mode": mode, "coop_role": role, "fallback_from": ""}, true)
	return out


static func offline_briefing(request: Battle.Request, planet: Planet, catalog: Dictionary,
		player_faction: StringName, campaign_difficulty: StringName) -> Dictionary:
	var picked := offline_map(request, planet, catalog, player_faction)
	var entry: Dictionary = picked["entry"]
	var mode := String(picked["mode"])
	var ok := bool(picked["ok"])
	var player_attacks := String(request.attacker) == String(player_faction)
	var attacker_bots := fleet_bots(request.attacker_reinforcement, mode)
	var defender_bot_count := defender_bots(request.defender_fleet_strength > 0,
		request.defender_reinforcement, mode, planet.home_defence)
	if mode == "coop":
		if player_attacks:
			attacker_bots = COOP_PLAYER_BOTS
			defender_bot_count = coop_enemy_bots(request.defender_reinforcement)
		else:
			attacker_bots = coop_enemy_bots(request.attacker_reinforcement)
			defender_bot_count = COOP_PLAYER_BOTS
	var has_fleet := request.defender_fleet_strength > 0
	var attacker_level := request.attacker_reinforcement
	var defender_level := request.defender_reinforcement if has_fleet else 0
	var your_level := attacker_level if player_attacks else defender_level
	var enemy_level := defender_level if player_attacks else attacker_level
	var your_total := attacker_bots if player_attacks else defender_bot_count
	var enemy_total := defender_bot_count if player_attacks else attacker_bots
	var enemy_unit_level := enemy_level
	if mode == "coop":
		var lead := enemy_level - your_level
		your_total = OFFLINE_COOP_BASE
		enemy_total = clampi(OFFLINE_COOP_BASE + lead, OFFLINE_COOP_BASE - 1, OFFLINE_COOP_BASE + 3)
		enemy_unit_level = clampi(your_level + lead / 2, 0, 3)
	if has_fleet and mode != "coop":
		var sizes := arcade_team_sizes(mode, your_level, enemy_level)
		your_total = sizes[0]
		enemy_total = sizes[1]
	var your_training := request.attacker_training if player_attacks else request.defender_training
	var enemy_training := request.defender_training if player_attacks else request.attacker_training
	if not has_fleet:
		if player_attacks:
			enemy_training = 0
		else:
			your_training = 0
	var ai := arcade_ai(campaign_difficulty, has_fleet or planet.home_defence, enemy_training, your_training,
		mode == "coop")

	var reason := ""
	if not ok:
		reason = "%s has no verified KYBER map/mode in data/maps.json." % planet.display_name
	elif String(picked["fallback_from"]) != "":
		reason = "%s (%s) is not captured yet — playing %s as a stand-in." % [
			planet.display_name, picked["fallback_from"], mode_display_name(mode)]

	var map_name := String(entry.get("display_name", planet.display_name))
	if mode != String(entry.get("mode", "")):
		map_name = planet.display_name
	return {
		"ok": ok,
		"reason": reason,
		"fallback_from": String(picked["fallback_from"]),
		"map_name": map_name,
		"mode_name": mode_display_name(mode, String(picked["coop_role"])),
		"your_bots": maxi(1, your_total - 1),
		"enemy_bots": enemy_total,
		"your_units": arcade_side_units(your_level, mode),
		"enemy_units": arcade_side_units(enemy_unit_level, mode),
		"ai": ai,
		"factions": arcade_factions(mode, String(picked["coop_role"]), planet.id, not planet.capturable,
			player_faction),
		"your_side": Faction.display_name(player_faction),
		"enemy_side": Faction.display_name(Faction.opponent(player_faction)),
	}


static func match_params(request: Battle.Request, planet: Planet, catalog: Dictionary,
		player_faction: StringName = Faction.REPUBLIC, two_player: bool = false,
		offline: bool = false) -> Dictionary:
	var resolved := resolve_map(request, planet, catalog, player_faction, offline)
	var key: String = resolved["key"]
	var entry: Dictionary = resolved["entry"]
	var fallback_from: String = resolved["fallback_from"]

	var level_path := String(entry.get("level_path", ""))
	var frostbite_mode := String(entry.get("frostbite_mode", ""))
	var mode := String(entry.get("mode", ""))
	var coop_role := String(entry.get("coop_role", ""))
	var ok := not _is_placeholder(entry) and not level_path.is_empty() and not frostbite_mode.is_empty()

	var attacker_bots := fleet_bots(request.attacker_reinforcement, mode)
	var defender_bot_count := defender_bots(request.defender_fleet_strength > 0,
		request.defender_reinforcement, mode, planet.home_defence)
	if not offline and mode != "coop" and request.defender_fleet_strength <= 0 \
			and request.attacker_reinforcement > 0:
		attacker_bots += LEVELLED_ASSAULT_BONUS
	if mode == "coop" and not two_player:
		if String(request.attacker) == String(player_faction):
			attacker_bots = COOP_PLAYER_BOTS
			defender_bot_count = coop_enemy_bots(request.defender_reinforcement)
		else:
			attacker_bots = coop_enemy_bots(request.attacker_reinforcement)
			defender_bot_count = COOP_PLAYER_BOTS

	if mode == "starfighter_assault":
		attacker_bots = 0
		defender_bot_count = 0

	var one_faction := String(entry.get("team_one_faction", Faction.REPUBLIC))
	var one_is_attacker := one_faction == String(request.attacker)
	var aim_attacker := team_aim(two_player or String(request.attacker) == String(player_faction),
		request.attacker_training, mode == "coop")
	var aim_defender := team_aim(two_player or String(request.defender) == String(player_faction),
		request.defender_training, mode == "coop")

	var reason := ""
	if not ok:
		reason = "%s has no verified KYBER map/mode in data/maps.json." % planet.display_name
	elif fallback_from != "":
		reason = "%s (%s) is not captured yet — playing %s as a stand-in." % [
			planet.display_name, fallback_from, mode_display_name(mode)]

	return {
		"ok": ok,
		"reason": reason,
		"fallback": fallback_from != "",
		"map_key": key,
		"map_name": String(entry.get("display_name", planet.display_name)),
		"level_path": level_path,
		"frostbite_mode": frostbite_mode,
		"botless": mode == "starfighter_assault",
		"mode_name": mode_display_name(mode, coop_role),
		"coop_role": coop_role,
		"team_one_faction": one_faction,
		"attacker_bots": attacker_bots,
		"defender_bots": defender_bot_count,
		"hero_probability": hero_spawn_probability(
			request.attacker_reinforcement if String(request.attacker) != String(player_faction)
			else request.defender_reinforcement, two_player),
		"aim_attacker": aim_attacker,
		"aim_defender": aim_defender,
		"aim_t1": aim_attacker if one_is_attacker else aim_defender,
		"aim_t2": aim_defender if one_is_attacker else aim_attacker,
		"match_max_s": KYBER_MATCH_MAX_S,
		"match_margin": KYBER_MATCH_MARGIN,
	}


static func _is_placeholder(entry: Dictionary) -> bool:
	if entry.is_empty():
		return true
	return String(entry.get("level_path", "")).contains("PLACEHOLDER") \
		or String(entry.get("frostbite_mode", "")).contains("PLACEHOLDER")


static func _planet_supremacy_key(planet: Planet, catalog: Dictionary) -> String:
	for m in catalog.get("maps", []):
		if String(m.get("planet", "")) == String(planet.id) and String(m.get("mode", "")) == "supremacy":
			return String(m.get("key", ""))
	return ""


static func mode_display_name(mode: String, coop_role: String = "") -> String:
	match mode:
		"galactic_assault":
			return "Galactic Assault"
		"supremacy", "capital_supremacy":
			return "Supremacy"
		"starfighter_assault":
			return "Starfighter Assault"
		"blast":
			return "Blast"
		"extraction":
			return "Extraction"
		"coop":
			match coop_role:
				"attack":
					return "Co-Op Attack"
				"defend":
					return "Co-Op Defense"
			return "CO-OP"
		"instant_action":
			return "Instant Action"
	return mode


static func build_launch_spec(
	request: Battle.Request,
	planet: Planet,
	catalog: Dictionary,
	server_name: String = "GC Campaign"
) -> LaunchSpec:
	var spec := LaunchSpec.new()
	spec.request_id = request.id

	var key := choose_map_key(request, planet)
	if key.is_empty():
		spec.reason = "%s has no maps in its pool." % planet.display_name
		return spec

	var map_entry := ContentLoader.find_map(catalog, key)
	if map_entry.is_empty():
		spec.reason = "Map key '%s' is not in the catalog." % key
		return spec

	spec.map_key = key
	spec.mode = String(map_entry.get("mode", ""))
	spec.attacker_bots = bots_for_strength(request.attacker_strength)
	spec.defender_bots = bots_for_strength(request.defender_strength)

	if not bool(catalog.get("schema_verified", false)):
		spec.reason = (
			"The map rotation strings have not been verified. Export a rotation from the "
			+ "KYBER Launcher Host tab, decode it to tests/fixtures/map_rotation.txt, "
			+ "replace the PLACEHOLDER frostbite_mode / level_path values in data/maps.json, "
			+ "then set schema_verified to true."
		)
		return spec

	spec.rotation_base64 = RotationEncoder.encode(_build_rotation(map_entry))
	spec.env = {
		"KYBER_SERVER_NAME": server_name.substr(0, 24),
		"KYBER_MAP_ROTATION": spec.rotation_base64,
		"KYBER_SERVER_MAX_PLAYERS": str(spec.max_players),
		"KYBER_LOG_LEVEL": "debug",
	}
	spec.ok = true
	return spec


static func _build_rotation(map_entry: Dictionary) -> Array:
	return [{
		"mode": map_entry.get("frostbite_mode", ""),
		"map": map_entry.get("level_path", ""),
	}]


static func docker_args(spec: LaunchSpec, battlefront_path: String, credentials_env: String, token_env: String) -> PackedStringArray:
	var args := PackedStringArray(["run", "--rm"])
	args.append_array(["-e", "MAXIMA_CREDENTIALS=%s" % credentials_env])
	args.append_array(["-e", "KYBER_TOKEN=%s" % token_env])
	for k in spec.env:
		args.append_array(["-e", "%s=%s" % [k, spec.env[k]]])
	args.append_array(["-v", "%s:/mnt/battlefront" % battlefront_path])
	args.append(IMAGE)
	return args
