class_name BattleResultParser
extends RefCounted


const PLUGIN_CONTRACT_VERIFIED := false

const RESULT_TYPE := "gc_result"


class ParseReport extends RefCounted:
	var verified: bool = false
	var result: Battle.Result = null
	var note: String = ""


static func parse(payload: String, request: Battle.Request, team_one_faction: StringName) -> ParseReport:
	var report := ParseReport.new()

	var json := JSON.new()
	if json.parse(payload.strip_edges()) != OK or typeof(json.data) != TYPE_DICTIONARY:
		report.note = "Plugin payload was not a JSON object."
		return report
	var data: Dictionary = json.data
	if String(data.get("type", "")) != RESULT_TYPE:
		report.note = "Payload is not a '%s' object." % RESULT_TYPE
		return report
	if not data.has("winner_team"):
		report.note = "Payload has no 'winner_team'."
		return report

	var teams: Dictionary = data.get("teams", {})
	var one_score := _team_score(teams, "1")
	var two_score := _team_score(teams, "2")
	var winner_team := int(data.get("winner_team", 0))
	var loser_retreats := bool(data.get("loser_retreats", false))

	if winner_team != 1 and winner_team != 2:
		report.note = (
			"KYBER reported no winner (%s) — Supremacy / GA give no end-of-round score, so "
			+ "the campaign can't read this one. Use the \"won\" / Abandoned buttons."
		) % String(data.get("reason", "no score"))
		return report

	var result := Battle.Result.new()
	result.request_id = request.id
	result.completed = true
	result.loser_retreats = loser_retreats
	result.victor = team_one_faction if winner_team == 1 else Faction.opponent(team_one_faction)

	var attacker_score := one_score if team_one_faction == request.attacker else two_score
	var defender_score := two_score if team_one_faction == request.attacker else one_score
	var pool := attacker_score + defender_score
	if pool <= 0:
		var winner_is_attacker := result.victor == request.attacker
		result.attacker_losses = 1 if winner_is_attacker else int(ceil(request.attacker_strength / 2.0))
		result.defender_losses = int(ceil(request.defender_strength / 2.0)) if winner_is_attacker else 1
		report.result = result
		report.verified = false
		report.note = "Winner known, no end-of-round score — losses use the default split."
		return report
	result.attacker_losses = losses_from_ticket_ratio(attacker_score, pool, request.attacker_strength)
	result.defender_losses = losses_from_ticket_ratio(defender_score, pool, request.defender_strength)

	report.result = result
	report.verified = PLUGIN_CONTRACT_VERIFIED
	if not report.verified:
		report.note = (
			"Parsed, but the plugin contract is unverified. Capture a real gc_result "
			+ "emission, then set PLUGIN_CONTRACT_VERIFIED."
		)
	return report


static func _team_score(teams: Dictionary, key: String) -> int:
	var t: Variant = teams.get(key, {})
	if typeof(t) != TYPE_DICTIONARY:
		return 0
	return int(t.get("score", 0))


static func losses_from_ticket_ratio(loser_tickets: int, starting_tickets: int, max_losses: int) -> int:
	if starting_tickets <= 0:
		return 0
	var remaining := clampf(float(loser_tickets) / float(starting_tickets), 0.0, 1.0)
	return int(round((1.0 - remaining) * float(max_losses)))
