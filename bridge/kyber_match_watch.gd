class_name KyberMatchWatch
extends RefCounted


enum State { IDLE, WAIT_LOAD, IN_MATCH, DONE }

static func _ship_owner(ship_name: String) -> StringName:
	match ship_name:
		"Venator":
			return Faction.REPUBLIC
		"Dreadnought", "Providence":
			return Faction.SEPARATIST
		"MC85":
			return Faction.RESISTANCE
		"FOSD":
			return Faction.FIRST_ORDER
	return &""

var state: int = State.IDLE
var _target: String = ""
var _winner: int = 0
var _load_confirmed: bool = false
var _load_confirmed_pending: bool = false
var _ship_faction_seen: StringName = &""
var _ship_faction_pending: StringName = &""
var _boarding_failed: StringName = &""
var _declares_winners := false
const BOARDING_FAILED_MARK := "BXL Ground Phase Restart Triggered"
const CORE_STAGE_MARK := "BXL Capital Ship Disabled AP Randomness Functions"
var _core_stage_pending: bool = false
var _watch_capital_ship: bool = true


func arm(level_path: String, watch_capital_ship: bool = true) -> void:
	_declares_winners = false
	state = State.WAIT_LOAD
	_target = level_path.strip_edges()
	_winner = 0
	_load_confirmed = false
	_load_confirmed_pending = false
	_ship_faction_seen = &""
	_ship_faction_pending = &""
	_boarding_failed = &""
	_core_stage_pending = false
	_watch_capital_ship = watch_capital_ship


func disarm() -> void:
	state = State.IDLE
	_target = ""
	_winner = 0
	_load_confirmed = false
	_load_confirmed_pending = false
	_ship_faction_seen = &""
	_ship_faction_pending = &""


func take_load_confirmed() -> bool:
	var v := _load_confirmed_pending
	_load_confirmed_pending = false
	return v


func confirm_live(level_path: String) -> void:
	if state == State.WAIT_LOAD and level_path == _target:
		state = State.IN_MATCH


func take_core_stage() -> bool:
	var v := _core_stage_pending
	_core_stage_pending = false
	return v


func is_armed() -> bool:
	return state == State.WAIT_LOAD or state == State.IN_MATCH


func declares_winners() -> bool:
	return _declares_winners


static func should_hold_for_declaration(result: Dictionary, declares: bool) -> bool:
	return declares and String(result.get("reason", "")).begins_with("blast kills")


func winner_so_far() -> int:
	return _winner


func feed(line: String) -> int:
	if state != State.IDLE and (line.contains("In_StartGameMode") or line.contains("In_VictoryDeclarationTeam")):
		_declares_winners = true
	match state:
		State.WAIT_LOAD:
			if _is_load_of_target(line):
				state = State.IN_MATCH
		State.IN_MATCH:
			if not _load_confirmed and _is_server_level_loaded(line):
				_load_confirmed = true
				_load_confirmed_pending = true
			if _watch_capital_ship and _ship_faction_seen == &"":
				var ship_faction := KyberMatchWatch.capital_ship_faction(line)
				if ship_faction != &"":
					_ship_faction_seen = ship_faction
					_ship_faction_pending = ship_faction
					return 0
			if _ship_faction_seen != &"" and line.contains(CORE_STAGE_MARK):
				_core_stage_pending = true
				return 0
			if _ship_faction_seen != &"" and line.contains(BOARDING_FAILED_MARK):
				_boarding_failed = _ship_faction_seen
				return 0
			var w := KyberMatchWatch.winner_in_line(line)
			if w != 0:
				_winner = w
				state = State.DONE
				return w
			if _is_match_end(line):
				state = State.DONE
				return _winner
	return 0


func take_capital_ship_boarded() -> StringName:
	var f := _ship_faction_pending
	_ship_faction_pending = &""
	return f


func take_boarding_failed() -> StringName:
	var f := _boarding_failed
	_boarding_failed = &""
	return f


func _is_load_of_target(line: String) -> bool:
	return line.contains("Loading level") and _target != "" and line.contains(_target)


func _is_server_level_loaded(line: String) -> bool:
	return line.contains("[Server] Server level loaded") \
		or line.contains("[Server] Level loaded, executing startup commands")


func _is_match_end(line: String) -> bool:
	if line.contains("Game ended, moving to next level"):
		return true
	if line.contains("Loading level") and _target != "" and not line.contains(_target):
		return true
	return false


static var _winner_re: RegEx = null

static func winner_in_line(line: String) -> int:
	if _winner_re == null:
		_winner_re = RegEx.new()
		_winner_re.compile("(?:Outro_Team|VictoryDeclarationTeam)([12])")
	var m := _winner_re.search(line)
	if m == null:
		return 0
	return m.get_string(1).to_int()


static var _ship_re: RegEx = null

static func capital_ship_faction(line: String) -> StringName:
	if not line.contains("Loading bundle"):
		return &""
	if _ship_re == null:
		_ship_re = RegEx.new()
		_ship_re.compile("/(Venator|Dreadnought|Providence|MC85|FOSD)(?:_[A-Za-z]+)?(?:[ /]|$)")
	var m := _ship_re.search(line)
	if m == null:
		return &""
	return KyberMatchWatch._ship_owner(m.get_string(1))
