class_name Fleet
extends RefCounted


const MIN_STRENGTH := 1
const MAX_STRENGTH := 10

const MAX_REINFORCEMENT_TIER := 3

const MAX_COMBAT_TRAINING := 3

var id: StringName = &""
var owner: StringName = Faction.NEUTRAL
var location: StringName = &""
var strength: int = 1
var has_moved: bool = false

var reinforcement_tier: int = 0

var combat_training_level: int = 0

var reinforced_this_turn: bool = false
var trained_this_turn: bool = false


static func from_dict(d: Dictionary) -> Fleet:
	var f := Fleet.new()
	f.id = StringName(d.get("id", ""))
	f.owner = StringName(d.get("owner", Faction.NEUTRAL))
	f.location = StringName(d.get("location", ""))
	f.strength = clampi(int(d.get("strength", 1)), MIN_STRENGTH, MAX_STRENGTH)
	f.has_moved = bool(d.get("has_moved", false))
	f.reinforced_this_turn = bool(d.get("reinforced_this_turn", false))
	f.trained_this_turn = bool(d.get("trained_this_turn", false))
	f.reinforcement_tier = clampi(int(d.get("reinforcement_tier", 0)), 0, MAX_REINFORCEMENT_TIER)
	var training: int = int(d.get("combat_training_level", int(bool(d.get("combat_training", false)))))
	f.combat_training_level = clampi(training, 0, MAX_COMBAT_TRAINING)
	return f


func to_dict() -> Dictionary:
	return {
		"id": String(id),
		"owner": String(owner),
		"location": String(location),
		"strength": strength,
		"has_moved": has_moved,
		"reinforced_this_turn": reinforced_this_turn,
		"trained_this_turn": trained_this_turn,
		"reinforcement_tier": reinforcement_tier,
		"combat_training_level": combat_training_level,
	}


func copy() -> Fleet:
	return Fleet.from_dict(to_dict())


func is_destroyed() -> bool:
	return strength < MIN_STRENGTH


func apply_losses(amount: int) -> void:
	strength = maxi(0, strength - maxi(0, amount))
