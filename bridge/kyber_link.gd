class_name KyberLink
extends RefCounted


enum Status { OFFLINE, CONNECTING, ONLINE }

const DEFAULT_HOST := "127.0.0.1"
const DEFAULT_PORT := 45702
const RECONNECT_INTERVAL_MS := 3000

const EXPECTED_PLUGIN_BUILD := "2026-12-28n"

var status: int = Status.OFFLINE
var last_level: Dictionary = {}
var last_result: Dictionary = {}
var plugin_build: String = ""

var _events: Array[Dictionary] = []
var hero_price_status: String = ""

var _hero_violations: Array[Dictionary] = []

var _peer := StreamPeerTCP.new()
var _host := DEFAULT_HOST
var _port := DEFAULT_PORT
var _in_buf := ""
var _results: Array[Dictionary] = []
var _ship_failed_team: int = 0
var _last_seq := 0
var _next_retry_ms := 0
var _want := false


func connect_to(host := DEFAULT_HOST, port := DEFAULT_PORT) -> void:
	_host = host
	_port = port
	_want = true
	_open()


func close_link() -> void:
	_want = false
	_peer.disconnect_from_host()
	_set_status(Status.OFFLINE)


func is_online() -> bool:
	return status == Status.ONLINE


static func plugin_listening() -> bool:
	var peer := StreamPeerTCP.new()
	if peer.connect_to_host(DEFAULT_HOST, DEFAULT_PORT) != OK:
		return false
	var deadline := Time.get_ticks_msec() + 250
	while Time.get_ticks_msec() < deadline:
		peer.poll()
		var st := peer.get_status()
		if st == StreamPeerTCP.STATUS_CONNECTED:
			peer.disconnect_from_host()
			return true
		if st == StreamPeerTCP.STATUS_ERROR:
			break
		OS.delay_msec(5)
	peer.disconnect_from_host()
	return false


func retry_now() -> void:
	if not _want:
		return
	_next_retry_ms = 0
	if status == Status.OFFLINE:
		_open()


func poll() -> void:
	if not _want:
		return
	if status == Status.OFFLINE:
		if Time.get_ticks_msec() >= _next_retry_ms:
			_open()
		return

	_peer.poll()
	match _peer.get_status():
		StreamPeerTCP.STATUS_CONNECTED:
			if status == Status.CONNECTING:
				_set_status(Status.ONLINE)
			var available := _peer.get_available_bytes()
			if available > 0:
				var chunk := _peer.get_data(available)
				if chunk[0] == OK:
					_ingest((chunk[1] as PackedByteArray).get_string_from_utf8())
		StreamPeerTCP.STATUS_ERROR, StreamPeerTCP.STATUS_NONE:
			_set_status(Status.OFFLINE)
			_next_retry_ms = Time.get_ticks_msec() + RECONNECT_INTERVAL_MS


static func compose_load(level_path: String, frostbite_mode: String,
		bots_t1 := 0, bots_t2 := 0, aim_t1 := -1.0, aim_t2 := -1.0, bp_t1 := 0, bp_t2 := 0,
		max_s := 0, margin := 0) -> String:
	var line := "load %s %s" % [level_path, frostbite_mode]
	if bots_t1 > 0 and bots_t2 > 0:
		line += " %d %d" % [bots_t1, bots_t2]
		if aim_t1 >= 0.0 and aim_t2 >= 0.0:
			line += " %s %s" % [aim_t1, aim_t2]
			if bp_t1 > 0 and bp_t2 > 0:
				line += " %d %d" % [bp_t1, bp_t2]
				line += " %d %d" % [maxi(0, max_s), maxi(0, margin)]
	return line


func load_level(level_path: String, frostbite_mode: String,
		bots_t1 := 0, bots_t2 := 0, aim_t1 := -1.0, aim_t2 := -1.0, bp_t1 := 0, bp_t2 := 0,
		max_s := 0, margin := 0) -> bool:
	return send_line(compose_load(level_path, frostbite_mode, bots_t1, bots_t2, aim_t1, aim_t2, bp_t1, bp_t2, max_s, margin))


func start_match() -> bool:
	return send_line("start")


static func compose_end(winner := 0) -> String:
	return "end" if winner == 0 else "end %d" % winner


func end_match(winner := 0) -> bool:
	return send_line(compose_end(winner))


static func compose_boarding(params: Dictionary) -> String:
	if params.is_empty():
		return "boarding off"
	return "boarding %d %d %d %d" % [int(bool(params["help_t1"])), int(bool(params["help_t2"])),
		int(params["share_t1"]), int(params["share_t2"])]


func send_boarding(params: Dictionary) -> bool:
	return send_line(compose_boarding(params))


func restart_match() -> bool:
	return send_line("restart")


static func compose_stop_eor(on: bool) -> String:
	return "stopeor %d" % (1 if on else 0)


func set_stop_eor(on: bool) -> bool:
	return send_line(compose_stop_eor(on))


static func compose_teamname(player_name: String, team: int) -> String:
	return "teamname %d %s" % [team, player_name.replace("\n", " ").strip_edges()]


func send_teamname(player_name: String, team: int) -> bool:
	return send_line(compose_teamname(player_name, team))


static func compose_teamid(player_id: int, team: int) -> String:
	return "teamid %d %d" % [player_id, team]


func send_teamid(player_id: int, team: int) -> bool:
	return send_line(compose_teamid(player_id, team))


static func compose_herogate(allow: Dictionary) -> String:
	var parts: Array[String] = []
	for team in [1, 2]:
		if not allow.has(team) or allow[team] == null:
			parts.append("all")
		elif (allow[team] as Array).is_empty():
			parts.append("none")
		else:
			var frags: Array[String] = []
			for f in allow[team]:
				var s := String(f).to_lower().strip_edges().replace(",", "").replace(" ", "")
				if not s.is_empty() and not frags.has(s):
					frags.append(s)
			parts.append(",".join(frags) if not frags.is_empty() else "none")
	if parts[0] == "all" and parts[1] == "all":
		return "herogate off"
	return "herogate %s %s" % [parts[0], parts[1]]


static func compose_herogate_line(allow: Dictionary, price_gate: bool) -> String:
	var line := compose_herogate(allow)
	if line != "herogate off" and not price_gate:
		line += " noprice"
	return line


func send_herogate(allow: Dictionary, price_gate: bool = true) -> bool:
	return send_line(compose_herogate_line(allow, price_gate))


func take_hero_violation() -> Dictionary:
	return _hero_violations.pop_front() if not _hero_violations.is_empty() else {}


func ping() -> bool:
	return send_line("ping")


func send_line(text: String) -> bool:
	if status != Status.ONLINE:
		GcLog.note("kyber", "not connected — dropped command: %s" % text)
		return false
	var err := _peer.put_data((text + "\n").to_utf8_buffer())
	if err != OK:
		GcLog.note("kyber", "send failed: %s" % error_string(err))
		return false
	GcLog.note("kyber", "→ %s" % text)
	return true


func take_result() -> Dictionary:
	return _results.pop_front() if not _results.is_empty() else {}


func take_ship_failed() -> int:
	var team := _ship_failed_team
	_ship_failed_team = 0
	return team


func take_event() -> Dictionary:
	return _events.pop_front() if not _events.is_empty() else {}


func clear_level() -> void:
	last_level = {}


func _open() -> void:
	_peer = StreamPeerTCP.new()
	_in_buf = ""
	var err := _peer.connect_to_host(_host, _port)
	if err == OK:
		_set_status(Status.CONNECTING)
	else:
		_set_status(Status.OFFLINE)
		_next_retry_ms = Time.get_ticks_msec() + RECONNECT_INTERVAL_MS


func _ingest(text: String) -> void:
	_in_buf += text
	while true:
		var nl := _in_buf.find("\n")
		if nl == -1:
			break
		var line := _in_buf.substr(0, nl).strip_edges()
		_in_buf = _in_buf.substr(nl + 1)
		if not line.is_empty():
			_handle_line(line)


func _handle_line(line: String) -> void:
	var parser := JSON.new()
	if parser.parse(line) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		GcLog.note("kyber", "unparsable line: %s" % line.left(120))
		return
	var msg: Dictionary = parser.data
	match String(msg.get("type", "")):
		"gc_result":
			var seq := int(msg.get("seq", 0))
			if seq > 0 and seq <= _last_seq:
				GcLog.note("kyber", "duplicate result (seq %d) ignored" % seq)
				return
			_last_seq = seq
			_results.append(msg)
			last_result = msg
			GcLog.note("kyber", "result received (seq %d)" % seq)
		"ship_failed":
			_ship_failed_team = int(msg.get("attacker_team", 0))
			GcLog.note("kyber", "capital-ship boarding failed (team %d)" % _ship_failed_team)
		"level":
			last_level = msg
			GcLog.note("kyber", "match running: %s / %s" % [msg.get("mode", "?"), msg.get("map", "?")])
		"load_ack":
			_events.append(msg)
			if bool(msg.get("running", true)):
				GcLog.note("kyber", "plugin got the load — waiting for SWBF2 to switch maps")
			else:
				GcLog.note("kyber", "plugin got the load but NO match is running — start one in SWBF2 first")
		"load_failed":
			_events.append(msg)
			GcLog.note("kyber", "load failed: %s" % msg.get("reason", "SWBF2 did not switch maps"))
		"hello":
			_last_seq = 0
			var build := String(msg.get("build", "unknown"))
			plugin_build = build
			if build == EXPECTED_PLUGIN_BUILD:
				GcLog.note("kyber", "plugin connected (build %s)" % build)
			else:
				GcLog.note("kyber", "STALE PLUGIN: build %s, GC expects %s — close KYBER and relaunch from KYBER Setup" % [build, EXPECTED_PLUGIN_BUILD])
		"herogate_violation":
			_hero_violations.append(msg)
			GcLog.note("kyber", "hero gate: team %d fielded %s (%s)" % [
				int(msg.get("team", 0)), String(msg.get("kit", "?")), "bot" if bool(msg.get("is_bot", false)) else "human"])
		"herogate_prices":
			hero_price_status = String(msg.get("status", ""))
			GcLog.note("kyber", "hero price gate: " + hero_price_status)
		"pong":
			GcLog.note("kyber", "pong")
		_:
			GcLog.note("kyber", "message: %s" % line.left(120))


func _set_status(s: int) -> void:
	if s == status:
		return
	var was := status
	status = s
	if s == Status.ONLINE:
		GcLog.note("kyber", "plugin link established")
	elif s == Status.OFFLINE and was == Status.ONLINE:
		GcLog.note("kyber", "plugin link lost — retrying")
