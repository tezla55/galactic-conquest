class_name TurnResolver
extends RefCounted


enum MoveStatus {
	OK,
	BATTLE_REQUIRED,
	INVALID,
}

static var stepwise: bool = false

const BUY_FLEET_COST := 1000
const FLEET_LOSS_BONUS := 500
const BUY_FLEET_STRENGTH := 5
const MAX_FLEETS := 3

const REINFORCEMENT_COST := 400
const MAX_REINFORCEMENTS := 3

const COMBAT_TRAINING_COST := 500
const MAX_COMBAT_TRAINING := 3
const COMBAT_TRAINING_TOP_TIER_MULTIPLIER := 3


class MoveOutcome extends RefCounted:
	var status: int = MoveStatus.INVALID
	var reason: String = ""
	var request: Battle.Request = null


class BuyOutcome extends RefCounted:
	var ok: bool = false
	var reason: String = ""
	var fleet: Fleet = null


static func _reject(reason: String) -> MoveOutcome:
	var o := MoveOutcome.new()
	o.status = MoveStatus.INVALID
	o.reason = reason
	return o


static func move_fleet(state: GalaxyState, fleet_id: StringName, dest_id: StringName) -> MoveOutcome:
	if state.is_over():
		return _reject("The war is over.")
	if state.has_pending_battle():
		return _reject("A battle is already awaiting its result.")

	var fleet: Fleet = state.get_fleet(fleet_id)
	if fleet == null:
		return _reject("No such fleet: %s" % fleet_id)
	if fleet.has_moved:
		return _reject("%s has already moved this turn." % fleet_id)

	var origin: Planet = state.get_planet(fleet.location)
	var dest: Planet = state.get_planet(dest_id)
	if origin == null or dest == null:
		return _reject("Unknown planet in move %s -> %s" % [fleet.location, dest_id])
	if not origin.is_connected_to(dest_id):
		return _reject("%s is not on a hyperlane from %s." % [dest.display_name, origin.display_name])

	var outcome := MoveOutcome.new()

	if state.fleet_at(dest_id, fleet.owner) != null:
		return _reject("%s already has a fleet stationed there." % dest.display_name)

	if not dest.capturable:
		var blocker := _enemy_fleet_at(state, dest_id, fleet.owner)
		if blocker == null:
			fleet.location = dest_id
			fleet.has_moved = true
			outcome.status = MoveStatus.OK
			return outcome
		return _start_battle(state, fleet, dest_id, blocker.owner, outcome)

	if dest.owner == fleet.owner or dest.owner == Faction.NEUTRAL:
		if dest.owner == Faction.NEUTRAL:
			dest.owner = fleet.owner
			dest.garrison = fleet.strength
			state.record_world_captured(fleet.owner)
		fleet.location = dest_id
		fleet.has_moved = true
		outcome.status = MoveStatus.OK
		return outcome

	return _start_battle(state, fleet, dest_id, dest.owner, outcome)


static func _enemy_fleet_at(state: GalaxyState, planet_id: StringName, faction: StringName) -> Fleet:
	for f in state.fleets_at(planet_id):
		if f.owner != faction:
			return f
	return null


static func build_battle_request(state: GalaxyState, fleet: Fleet, dest_id: StringName, defender: StringName) -> Battle.Request:
	var req := Battle.Request.new()
	req.id = Battle.make_request_id(state.turn, dest_id, fleet.id)
	req.planet_id = dest_id
	req.attacker = fleet.owner
	req.defender = defender
	req.attacker_fleet_id = fleet.id
	req.attacker_strength = fleet.strength
	req.defender_strength = defender_strength(state, dest_id)
	req.attacker_reinforcement = fleet.reinforcement_tier
	req.attacker_training = fleet.combat_training_level
	var def_fleet: Fleet = state.fleet_at(dest_id, defender)
	req.defender_reinforcement = def_fleet.reinforcement_tier if def_fleet != null else 0
	req.defender_fleet_strength = def_fleet.strength if def_fleet != null else 0
	req.defender_training = def_fleet.combat_training_level if def_fleet != null else 0
	req.turn = state.turn
	var target: Planet = state.get_planet(dest_id)
	req.space_battle = state.space_battles and target != null and not target.capturable
	return req


static func _start_battle(state: GalaxyState, fleet: Fleet, dest_id: StringName, defender: StringName, outcome: MoveOutcome) -> MoveOutcome:
	var req := build_battle_request(state, fleet, dest_id, defender)
	state.pending_battle = req.to_dict()
	outcome.status = MoveStatus.BATTLE_REQUIRED
	outcome.request = req
	return outcome


static func _friendly_fleet_strength(state: GalaxyState, planet_id: StringName, faction: StringName) -> int:
	var total := 0
	for f in state.fleets_at(planet_id):
		if f.owner == faction:
			total += f.strength
	return total


static func defender_strength(state: GalaxyState, planet_id: StringName) -> int:
	var planet: Planet = state.get_planet(planet_id)
	if planet == null:
		return 0
	if not planet.capturable:
		var total := 0
		for f in state.fleets_at(planet_id):
			total += f.strength
		return total
	return planet.garrison + _friendly_fleet_strength(state, planet_id, planet.owner)


static func buy_fleet(state: GalaxyState, faction: StringName) -> BuyOutcome:
	var o := BuyOutcome.new()
	if state.fleets_owned_by(faction).size() >= MAX_FLEETS:
		o.reason = "You already command the maximum of %d fleets." % MAX_FLEETS
		return o
	if int(state.credits.get(faction, 0)) < BUY_FLEET_COST:
		o.reason = "Not enough credits — a fleet costs %d." % BUY_FLEET_COST
		return o
	var capital: Planet = state.capital_for(faction)
	if capital == null or capital.owner != faction:
		o.reason = "Your capital has been lost; there is nowhere to muster a fleet."
		return o
	if state.fleet_at(capital.id, faction) != null:
		o.reason = "A fleet is already stationed at %s — move it out first." % capital.display_name
		return o
	state.credits[faction] = int(state.credits.get(faction, 0)) - BUY_FLEET_COST
	o.fleet = state.spawn_fleet(faction, capital.id, BUY_FLEET_STRENGTH)
	o.ok = true
	return o


static func reinforcement_cost(tier: int) -> int:
	return REINFORCEMENT_COST * (tier + 1)


static func reinforce_fleet(state: GalaxyState, fleet_id: StringName) -> BuyOutcome:
	var o := BuyOutcome.new()
	if state.is_over():
		o.reason = "The war is over."
		return o
	var fleet: Fleet = state.get_fleet(fleet_id)
	if fleet == null:
		o.reason = "No such fleet: %s" % fleet_id
		return o
	if fleet.reinforcement_tier >= MAX_REINFORCEMENTS:
		o.reason = "This fleet's reinforcements are already at the maximum tier."
		return o
	if fleet.reinforced_this_turn:
		o.reason = "This fleet was already reinforced this turn."
		return o
	var cost := reinforcement_cost(fleet.reinforcement_tier)
	if int(state.credits.get(fleet.owner, 0)) < cost:
		o.reason = "Not enough credits — the next reinforcement tier costs %d." % cost
		return o
	state.credits[fleet.owner] = int(state.credits.get(fleet.owner, 0)) - cost
	fleet.reinforcement_tier += 1
	fleet.reinforced_this_turn = true
	o.fleet = fleet
	o.ok = true
	return o


static func combat_training_cost(level: int) -> int:
	var lvl := maxi(0, level)
	var linear := COMBAT_TRAINING_COST * (lvl + 1)
	return linear * COMBAT_TRAINING_TOP_TIER_MULTIPLIER if lvl == MAX_COMBAT_TRAINING - 1 else linear


static func buy_combat_training(state: GalaxyState, fleet_id: StringName) -> BuyOutcome:
	var o := BuyOutcome.new()
	if state.is_over():
		o.reason = "The war is over."
		return o
	var fleet: Fleet = state.get_fleet(fleet_id)
	if fleet == null:
		o.reason = "No such fleet: %s" % fleet_id
		return o
	if fleet.combat_training_level >= MAX_COMBAT_TRAINING:
		o.reason = "This fleet's Combat Training is already at the maximum level."
		return o
	if fleet.trained_this_turn:
		o.reason = "This fleet already trained this turn."
		return o
	var cost := combat_training_cost(fleet.combat_training_level)
	if int(state.credits.get(fleet.owner, 0)) < cost:
		o.reason = "Not enough credits — the next Combat Training level costs %d." % cost
		return o
	state.credits[fleet.owner] = int(state.credits.get(fleet.owner, 0)) - cost
	fleet.combat_training_level += 1
	fleet.trained_this_turn = true
	o.fleet = fleet
	o.ok = true
	return o


static func apply_battle_result(state: GalaxyState, result: Battle.Result) -> bool:
	if not state.has_pending_battle():
		return false
	var req := Battle.Request.from_dict(state.pending_battle)
	if req.id != result.request_id:
		return false

	var applied := _fold_battle_result(state, req, result)
	state.pending_battle = {}
	_resume_ai_phase(state)
	return applied


static func resolve_player_battle(state: GalaxyState, result: Battle.Result) -> bool:
	var acting_faction := state.active_faction if state.two_player else state.player_faction
	var player_attack := (
		state.has_pending_battle()
		and StringName(state.pending_battle.get("attacker", &"")) == acting_faction
	)
	var applied := apply_battle_result(state, result)
	if applied and player_attack and not state.has_pending_battle() \
			and state.active_faction == acting_faction:
		end_turn(state)
	return applied


static func _fold_battle_result(state: GalaxyState, req: Battle.Request, result: Battle.Result) -> bool:
	var fleet: Fleet = state.get_fleet(req.attacker_fleet_id)
	var planet: Planet = state.get_planet(req.planet_id)
	if fleet == null or planet == null:
		return false

	if not result.completed:
		fleet.has_moved = true
		if result.abandoned_by == req.attacker:
			state.record_battle_result(req.defender, req.attacker)
			_lose_fleet(state, fleet)
		elif result.abandoned_by == req.defender:
			state.record_battle_result(req.attacker, req.defender)
			for f in state.fleets_at(req.planet_id):
				if f.owner == req.defender:
					_lose_fleet(state, f)
			_take_planet(state, req, fleet, planet)
		return true

	fleet.apply_losses(result.attacker_losses)
	planet.garrison = maxi(0, planet.garrison - result.defender_losses)
	state.record_battle_result(result.victor,
		req.defender if result.victor == req.attacker else req.attacker)

	if result.victor == req.attacker and not fleet.is_destroyed():
		if result.loser_retreats:
			for f in state.fleets_at(req.planet_id):
				if f.owner == req.defender:
					_retreat_home(state, f)
		_take_planet(state, req, fleet, planet)
	elif result.loser_retreats and result.victor == req.defender:
		fleet.has_moved = true
		_retreat_home(state, fleet)
	else:
		_lose_fleet(state, fleet)

	return true


static func _lose_fleet(state: GalaxyState, fleet: Fleet) -> void:
	var credits := int(state.credits.get(fleet.owner, 0))
	if credits < BUY_FLEET_COST:
		state.credits[fleet.owner] = mini(credits + FLEET_LOSS_BONUS, GalaxyState.MAX_CREDITS)
	state.remove_fleet(fleet.id)


static func _retreat_home(state: GalaxyState, fleet: Fleet) -> void:
	var home: Planet = state.capital_for(fleet.owner)
	var free := home != null and home.owner == fleet.owner
	if free:
		for f in state.fleets_at(home.id):
			if f.id != fleet.id:
				free = false
	if not free:
		state.credits[fleet.owner] = mini(int(state.credits.get(fleet.owner, 0)) + BUY_FLEET_COST,
			GalaxyState.MAX_CREDITS)
		state.remove_fleet(fleet.id)
		return
	fleet.location = home.id
	fleet.strength = BUY_FLEET_STRENGTH
	fleet.reinforcement_tier = 0
	fleet.combat_training_level = 0


static func _take_planet(state: GalaxyState, req: Battle.Request, fleet: Fleet, planet: Planet) -> void:
	if planet.capturable:
		planet.owner = req.attacker
		planet.garrison = fleet.strength
		state.record_world_captured(req.attacker)
	fleet.location = req.planet_id
	for f in state.fleets_at(req.planet_id):
		if f.owner == req.defender:
			_lose_fleet(state, f)
	fleet.has_moved = true


static func manual_result(request: Battle.Request, victor: StringName) -> Battle.Result:
	var r := Battle.Result.new()
	r.request_id = request.id
	r.victor = victor
	r.completed = true
	if victor == request.attacker:
		r.attacker_losses = 1
		r.defender_losses = int(ceil(request.defender_strength / 2.0))
	else:
		r.attacker_losses = int(ceil(request.attacker_strength / 2.0))
		r.defender_losses = 1
	return r


static func abandoned_result(request: Battle.Request, abandoned_by: StringName = Faction.NEUTRAL) -> Battle.Result:
	var r := Battle.Result.new()
	r.request_id = request.id
	r.completed = false
	r.abandoned_by = abandoned_by
	return r


static func end_turn(state: GalaxyState, seed: int = -1) -> bool:
	if state.has_pending_battle() or state.is_over():
		return false
	if state.two_player:
		return _end_turn_two_player(state)
	if state.active_faction != state.player_faction:
		_run_ai_plan(state)
		return true
	var resolved_seed := seed if seed >= 0 else state.campaign_seed + state.turn
	state.active_faction = Faction.opponent(state.player_faction)
	state.ai_plan = AiCommander.plan(state, state.active_faction, resolved_seed)
	_run_ai_plan(state)
	return true


static func _end_turn_two_player(state: GalaxyState) -> bool:
	if state.active_faction == state.player_faction:
		state.active_faction = Faction.opponent(state.player_faction)
	else:
		_advance_round(state)
	return true


static func _apply_ai_action(state: GalaxyState, action: Dictionary, faction: StringName) -> bool:
	match String(action.get("type", "")):
		"buy":
			buy_fleet(state, faction)
		"reinforce":
			reinforce_fleet(state, StringName(action.get("fleet_id", "")))
		"train":
			buy_combat_training(state, StringName(action.get("fleet_id", "")))
		"move":
			var res := move_fleet(
				state,
				StringName(action.get("fleet_id", "")),
				StringName(action.get("dest", ""))
			)
			if res.status == MoveStatus.BATTLE_REQUIRED:
				return true
	return false


static func _run_ai_plan(state: GalaxyState) -> void:
	if state.is_over():
		state.ai_plan = []
		return
	if stepwise:
		return
	while not state.ai_plan.is_empty():
		if state.has_pending_battle():
			return
		if _apply_ai_action(state, state.ai_plan.pop_front(), state.active_faction):
			return
	_advance_round(state)


static func step_ai_phase(state: GalaxyState) -> Dictionary:
	var out := {"ran": false, "type": "", "fleet_id": "", "dest": "", "battle": false, "done": false}
	if state.two_player or state.is_over() or state.has_pending_battle() \
			or state.active_faction == state.player_faction:
		return out
	if state.ai_plan.is_empty():
		_finish_ai_phase(state)
		out["done"] = true
		return out
	var action: Dictionary = state.ai_plan.pop_front()
	out["ran"] = true
	out["type"] = String(action.get("type", ""))
	out["fleet_id"] = String(action.get("fleet_id", ""))
	out["dest"] = String(action.get("dest", ""))
	out["battle"] = _apply_ai_action(state, action, state.active_faction)
	return out


static func _finish_ai_phase(state: GalaxyState) -> void:
	if state.ai_opening_phase:
		state.ai_opening_phase = false
		state.active_faction = state.player_faction
		for f: Fleet in state.fleets.values():
			f.has_moved = false
	else:
		_advance_round(state)


static func run_ai_opening(state: GalaxyState, seed: int) -> void:
	if state.is_over() or state.has_pending_battle():
		return
	var ai := Faction.opponent(state.player_faction)
	state.ai_opened = true
	state.active_faction = ai
	state.ai_plan = AiCommander.plan(state, ai, seed)
	if stepwise:
		state.ai_opening_phase = true
		return
	while not state.ai_plan.is_empty():
		if state.has_pending_battle():
			return
		if _apply_ai_action(state, state.ai_plan.pop_front(), ai):
			return
	state.active_faction = state.player_faction
	for f: Fleet in state.fleets.values():
		f.has_moved = false


static func _resume_ai_phase(state: GalaxyState) -> void:
	if state.two_player:
		return
	if state.active_faction != state.player_faction:
		_run_ai_plan(state)


static func _advance_round(state: GalaxyState) -> void:
	var ai_faction := Faction.opponent(state.player_faction)
	for faction in Faction.ALL:
		var pay := state.income_for(faction)
		if faction == ai_faction and not state.two_player:
			pay += Difficulty.ai_income_bonus(state.difficulty)
		pay = mini(pay, GalaxyState.INCOME_CAP)
		state.credits[faction] = mini(int(state.credits.get(faction, 0)) + pay, GalaxyState.MAX_CREDITS)
	for f: Fleet in state.fleets.values():
		f.has_moved = false
		f.reinforced_this_turn = false
		f.trained_this_turn = false
	state.turn += 1
	state.active_faction = state.player_faction
	state.ai_plan = []
