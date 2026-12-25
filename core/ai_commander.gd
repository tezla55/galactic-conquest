class_name AiCommander
extends RefCounted


const AI_ATTACK_EDGE_BY_DIFFICULTY := {
	Difficulty.EASY: 2,
	Difficulty.NORMAL: 1,
	Difficulty.HARD: 0,
}
const RESTLESS_CREDITS := 10000
const RESTLESS_EDGE := -4
const FIGHT_SIZE_CAP := 7


static func _attack_edge_for(difficulty: StringName) -> int:
	return int(AI_ATTACK_EDGE_BY_DIFFICULTY.get(Difficulty.normalise(difficulty), AI_ATTACK_EDGE_BY_DIFFICULTY[Difficulty.NORMAL]))

const TIER_WEIGHT := 2
const TRAINING_WEIGHT := 2

const SCORE_TIE_TOLERANCE := 0.08
const DEFENCE_TIE_TOLERANCE := 1


static func _kit_edge(fleet: Fleet) -> int:
	return fleet.reinforcement_tier * TIER_WEIGHT + fleet.combat_training_level * TRAINING_WEIGHT


static func _defence_kit_edge(state: GalaxyState, planet_id: StringName, attacker: StringName) -> int:
	var edge := 0
	for f in state.fleets_at(planet_id):
		if f.owner != attacker and Faction.is_playable(f.owner):
			edge += _kit_edge(f)
	return edge


static func _worth_attacking(fleet: Fleet, defence: int, defence_edge: int, garrison_only := false, edge := AI_ATTACK_EDGE_BY_DIFFICULTY[Difficulty.NORMAL]) -> bool:
	var attack := mini(fleet.strength, FIGHT_SIZE_CAP) + _kit_edge(fleet)
	var defend := mini(defence, FIGHT_SIZE_CAP) + defence_edge
	var required := (-2 if garrison_only else edge) - fleet.combat_training_level
	return attack >= defend + maxi(required, -3)


static func plan(state: GalaxyState, faction: StringName, seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var edge := _attack_edge_for(state.difficulty)

	var actions: Array = []
	var credits := int(state.credits.get(faction, 0))
	if credits >= RESTLESS_CREDITS:
		edge = RESTLESS_EDGE

	var owned_fleets := state.fleets_owned_by(faction).size()
	var capital: Planet = state.capital_for(faction)
	var capital_ready := (
		capital != null
		and capital.owner == faction
		and state.fleet_at(capital.id, faction) == null
	)
	var best_tier := 0
	for f in state.fleets_owned_by(faction):
		best_tier = maxi(best_tier, f.reinforcement_tier)

	const RESERVE := 150

	var growing := owned_fleets < 2 and capital_ready and credits >= TurnResolver.BUY_FLEET_COST
	if growing:
		actions.append({"type": "buy"})
		credits -= TurnResolver.BUY_FLEET_COST
		owned_fleets += 1

	var reinforce_target := _fleet_to_reinforce(state, faction)
	if reinforce_target != null:
		var reinforce_cost := TurnResolver.reinforcement_cost(reinforce_target.reinforcement_tier)
		if credits - reinforce_cost >= RESERVE:
			actions.append({"type": "reinforce", "fleet_id": String(reinforce_target.id)})
			credits -= reinforce_cost

	if reinforce_target != null \
			and reinforce_target.combat_training_level < TurnResolver.MAX_COMBAT_TRAINING:
		var train_cost := TurnResolver.combat_training_cost(reinforce_target.combat_training_level)
		if credits - train_cost >= RESERVE:
			actions.append({"type": "train", "fleet_id": String(reinforce_target.id)})
			credits -= train_cost

	if not growing and capital_ready and owned_fleets == 2 and best_tier >= 2 \
			and owned_fleets < TurnResolver.MAX_FLEETS \
			and credits >= TurnResolver.BUY_FLEET_COST + 500:
		actions.append({"type": "buy"})
		credits -= TurnResolver.BUY_FLEET_COST

	var fleets := state.fleets_owned_by(faction)
	fleets.sort_custom(func(a: Fleet, b: Fleet) -> bool: return String(a.id) < String(b.id))

	var claimed := {}

	var recalled_fleet_id := &""
	if capital_ready and owned_fleets > 1:
		var best_dist := -1
		var best_fleet: Fleet = null
		var best_hop := &""
		for f in fleets:
			if f.has_moved or f.location == capital.id:
				continue
			var bfs := _bfs(state, f.location)
			if not bfs.has(capital.id):
				continue
			var dist := int((bfs[capital.id] as Dictionary)["dist"])
			if best_fleet == null or dist < best_dist \
					or (dist == best_dist and String(f.id) < String(best_fleet.id)):
				best_dist = dist
				best_fleet = f
				best_hop = (bfs[capital.id] as Dictionary)["hop"]
		if best_fleet != null and best_hop != &"":
			recalled_fleet_id = best_fleet.id
			claimed[best_hop] = true
			actions.append({
				"type": "move",
				"fleet_id": String(best_fleet.id),
				"dest": String(best_hop),
			})

	for fleet in fleets:
		if fleet.has_moved or fleet.id == recalled_fleet_id:
			continue
		var dest := _choose_destination(state, faction, fleet, claimed, rng, edge)
		if dest == &"":
			continue
		claimed[dest] = true
		actions.append({
			"type": "move",
			"fleet_id": String(fleet.id),
			"dest": String(dest),
		})
	return actions


static func _choose_destination(
	state: GalaxyState,
	faction: StringName,
	fleet: Fleet,
	claimed: Dictionary,
	rng: RandomNumberGenerator,
	edge: int
) -> StringName:
	var origin: Planet = state.get_planet(fleet.location)
	if origin == null:
		return &""
	var enemy := Faction.opponent(faction)

	if _only_friendly_fleet_here(state, fleet, faction) \
			and _threatened_by_fleet(state, fleet.location, faction):
		return _adjacent_attack(state, faction, fleet, claimed, rng, edge)

	var best_income := -1
	var richest_neutrals: Array = []
	for n in _sorted_ids(origin.connections):
		if claimed.has(n) or state.fleet_at(n, faction) != null:
			continue
		var p: Planet = state.get_planet(n)
		if p == null or p.owner != Faction.NEUTRAL or not p.capturable:
			continue
		if p.income > best_income:
			best_income = p.income
			richest_neutrals = [n]
		elif p.income == best_income:
			richest_neutrals.append(n)
	if not richest_neutrals.is_empty():
		return _pick(richest_neutrals, rng)

	var strike := _adjacent_attack(state, faction, fleet, claimed, rng, edge)
	if strike != &"":
		return strike

	if _is_exposed(state, fleet.location, faction):
		return &""

	var scan := _best_reachable(state, faction, fleet, claimed, rng, edge)
	if scan != &"":
		return scan

	var hop := _step_toward_enemy(state, fleet.location, enemy, claimed)
	if hop != &"" and state.fleet_at(hop, faction) != null:
		return &""
	return hop


static func _adjacent_attack(
	state: GalaxyState,
	faction: StringName,
	fleet: Fleet,
	claimed: Dictionary,
	rng: RandomNumberGenerator,
	edge: int
) -> StringName:
	var origin: Planet = state.get_planet(fleet.location)
	if origin == null:
		return &""
	var enemy := Faction.opponent(faction)
	var candidates: Array = []
	for n in _sorted_ids(origin.connections):
		if claimed.has(n):
			continue
		var p: Planet = state.get_planet(n)
		if p == null:
			continue
		var is_target := p.owner == enemy or (not p.capturable and _has_enemy_fleet(state, n, faction))
		if not is_target:
			continue
		var defence := TurnResolver.defender_strength(state, n)
		var defence_edge := _defence_kit_edge(state, n, faction)
		var garrison_only := p.capturable and not _has_enemy_fleet(state, n, faction)
		if not _worth_attacking(fleet, defence, defence_edge, garrison_only, edge):
			continue
		candidates.append([n, defence + defence_edge])
	if candidates.is_empty():
		return &""
	var softest := 0x7FFFFFFF
	for c in candidates:
		softest = mini(softest, int(c[1]))
	var soft_targets: Array = []
	for c in candidates:
		if int(c[1]) <= softest + DEFENCE_TIE_TOLERANCE:
			soft_targets.append(c[0])
	return _pick(soft_targets, rng)


static func _only_friendly_fleet_here(state: GalaxyState, fleet: Fleet, faction: StringName) -> bool:
	var count := 0
	for f in state.fleets_at(fleet.location):
		if f.owner == faction:
			count += 1
	return count <= 1


static func _threatened_by_fleet(state: GalaxyState, planet_id: StringName, faction: StringName) -> bool:
	var p: Planet = state.get_planet(planet_id)
	if p == null or not p.capturable:
		return false
	var enemy := Faction.opponent(faction)
	var reach := 2 if p.capital_faction == faction else 1
	var bfs := _bfs(state, planet_id)
	for f in state.fleets.values():
		if f.owner == enemy and bfs.has(f.location) and int(bfs[f.location]["dist"]) <= reach:
			return true
	return false


static func _bfs(state: GalaxyState, from_id: StringName) -> Dictionary:
	var out := {from_id: {"dist": 0, "hop": &""}}
	var frontier: Array = [from_id]
	while not frontier.is_empty():
		var cur: StringName = frontier.pop_front()
		var cp: Planet = state.get_planet(cur)
		if cp == null:
			continue
		var cur_info: Dictionary = out[cur]
		for n in _sorted_ids(cp.connections):
			if out.has(n) or state.get_planet(n) == null:
				continue
			out[n] = {
				"dist": int(cur_info["dist"]) + 1,
				"hop": n if cur == from_id else cur_info["hop"],
			}
			frontier.append(n)
	return out


static func _is_exposed(state: GalaxyState, planet_id: StringName, faction: StringName) -> bool:
	var p: Planet = state.get_planet(planet_id)
	if p == null or not p.capturable:
		return false
	var enemy := Faction.opponent(faction)
	for n in p.connections:
		var np: Planet = state.get_planet(n)
		if np == null:
			continue
		if np.capturable and np.owner == enemy:
			return true
		if _has_enemy_fleet(state, n, faction):
			return true
	return false


static func _best_reachable(
	state: GalaxyState,
	faction: StringName,
	fleet: Fleet,
	claimed: Dictionary,
	rng: RandomNumberGenerator,
	edge: int
) -> StringName:
	var enemy := Faction.opponent(faction)
	var reach := _bfs(state, fleet.location)
	var scored: Array = []
	for id in _sorted_ids(reach.keys()):
		var info: Dictionary = reach[id]
		var hop: StringName = info["hop"]
		if hop == &"" or claimed.has(hop) or state.fleet_at(hop, faction) != null:
			continue
		var tp: Planet = state.get_planet(id)
		if tp == null or not tp.capturable:
			continue
		var dist := int(info["dist"])
		var score := 0.0
		if tp.owner == faction:
			if _is_exposed(state, id, faction) and state.fleet_at(id, faction) == null:
				score = float(tp.income + 60) / float(dist + 1)
		elif tp.owner == Faction.NEUTRAL:
			if state.fleet_at(id, faction) == null:
				score = float(tp.income + 40) / float(dist + 1)
		elif tp.owner == enemy:
			var garrison_only := not _has_enemy_fleet(state, id, faction)
			var defence := TurnResolver.defender_strength(state, id)
			var d_edge := _defence_kit_edge(state, id, faction)
			if _worth_attacking(fleet, defence, d_edge, garrison_only, edge):
				var undef := 45 if garrison_only else 0
				score = float(tp.income + undef - defence * 5 - d_edge * 4) / float(dist + 1)
		if score > 0.0:
			scored.append([hop, score])
	if scored.is_empty():
		return &""
	var best := 0.0
	for pair in scored:
		best = maxf(best, float(pair[1]))
	var picks: Array = []
	for pair in scored:
		if float(pair[1]) >= best * (1.0 - SCORE_TIE_TOLERANCE) and not picks.has(pair[0]):
			picks.append(pair[0])
	return _pick(picks, rng)


static func _step_toward_enemy(
	state: GalaxyState,
	from_id: StringName,
	enemy: StringName,
	claimed: Dictionary
) -> StringName:
	var came_from := {from_id: from_id}
	var frontier: Array = [from_id]
	var goal := &""
	while not frontier.is_empty():
		var cur: StringName = frontier.pop_front()
		var cp: Planet = state.get_planet(cur)
		if cp == null:
			continue
		if cur != from_id and cp.owner == enemy:
			goal = cur
			break
		for n in _sorted_ids(cp.connections):
			if not came_from.has(n) and state.get_planet(n) != null:
				came_from[n] = cur
				frontier.append(n)
	if goal == &"":
		return &""

	var step: StringName = goal
	while came_from[step] != from_id:
		step = came_from[step]
	if claimed.has(step):
		return &""
	return step


static func _has_enemy_fleet(state: GalaxyState, planet_id: StringName, faction: StringName) -> bool:
	for f in state.fleets_at(planet_id):
		if f.owner != faction:
			return true
	return false


static func _fleet_to_reinforce(state: GalaxyState, faction: StringName) -> Fleet:
	var enemy := Faction.opponent(faction)
	var frontline: Fleet = null
	var strongest: Fleet = null
	for f in state.fleets_owned_by(faction):
		if f.reinforcement_tier >= TurnResolver.MAX_REINFORCEMENTS:
			continue
		if strongest == null or f.strength > strongest.strength \
				or (f.strength == strongest.strength and String(f.id) < String(strongest.id)):
			strongest = f
		if _is_frontline(state, f, enemy) and (frontline == null or f.strength > frontline.strength \
				or (f.strength == frontline.strength and String(f.id) < String(frontline.id))):
			frontline = f
	return frontline if frontline != null else strongest


static func _is_frontline(state: GalaxyState, fleet: Fleet, enemy: StringName) -> bool:
	var origin: Planet = state.get_planet(fleet.location)
	if origin == null:
		return false
	for n in origin.connections:
		var p: Planet = state.get_planet(n)
		if p == null:
			continue
		if p.owner == enemy:
			return true
		if not p.capturable and _has_enemy_fleet(state, n, fleet.owner):
			return true
	return false


static func _pick(options: Array, rng: RandomNumberGenerator) -> StringName:
	if options.size() == 1:
		return options[0]
	return options[rng.randi() % options.size()]


static func _sorted_ids(ids: Array) -> Array:
	var out: Array = []
	for i in ids:
		out.append(i)
	out.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
	return out
