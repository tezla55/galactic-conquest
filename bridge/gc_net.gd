class_name GcNet
extends RefCounted


signal peer_joined
signal joined(host_faction: StringName, my_faction: StringName, campaign_id: StringName, initial_state: Dictionary)
signal state_received(state_dict: Dictionary)
signal intent_received(action: Dictionary)
signal server_invite(invite: Dictionary)
signal error_received(reason: String)
signal disconnected
signal punch_progress(seconds_left: float)

enum Role { NONE, HOST, CLIENT }
enum Transport { TCP, UDP, RELAY }

const DEFAULT_PORT := 45703
const PUNCH_RETRY_MS := 300
const PUNCH_TIMEOUT_MS := 15000

var role: int = Role.NONE
var my_faction: StringName = &""
var peer_connected := false

var _server := TCPServer.new()
var _peer: StreamPeerTCP = null
var _in_buf := ""
var _listen_port := 0
var _client_active := false

var _transport: int = Transport.TCP
var _udp: PacketPeerUDP = null
var _remote_ip := ""
var _remote_port := 0
var _local_udp_port := 0
var _send_seq := 0
var _last_seq_seen := -1
var _last_hello_msg: Dictionary = {}
var _punch_deadline_ms := 0
var _punch_last_send_ms := 0
var _ws: WebSocketPeer = null
var _ws_url := ""
var _ws_retry_at := 0
var relay_connected := false


func host(port: int, faction: StringName) -> bool:
	close()
	role = Role.HOST
	my_faction = faction
	_listen_port = port
	return _server.listen(port) == OK


func join(host_ip: String, port: int) -> bool:
	close()
	role = Role.CLIENT
	_peer = StreamPeerTCP.new()
	_client_active = _peer.connect_to_host(host_ip, port) == OK
	return _client_active


func host_udp(local_port: int, faction: StringName) -> Dictionary:
	close()
	role = Role.HOST
	my_faction = faction
	_transport = Transport.UDP
	_udp = PacketPeerUDP.new()
	var err := _udp.bind(local_port)
	if err != OK:
		role = Role.NONE
		_transport = Transport.TCP
		return {"ok": false, "reason": "couldn't bind local UDP port %d (%s)" % [local_port, error_string(err)]}
	_local_udp_port = local_port
	return {"ok": true}


func join_udp(local_port: int, host_ip: String, host_port: int) -> Dictionary:
	close()
	role = Role.CLIENT
	_transport = Transport.UDP
	_udp = PacketPeerUDP.new()
	var err := _udp.bind(local_port)
	if err != OK:
		role = Role.NONE
		_transport = Transport.TCP
		return {"ok": false, "reason": "couldn't bind local UDP port %d (%s)" % [local_port, error_string(err)]}
	_local_udp_port = local_port
	_remote_ip = host_ip
	_remote_port = host_port
	_client_active = true
	_punch_deadline_ms = Time.get_ticks_msec() + PUNCH_TIMEOUT_MS
	_punch_last_send_ms = 0
	return {"ok": true}


func udp_socket() -> PacketPeerUDP:
	return _udp


func host_relay(base: String, code: String, key: String, faction: StringName) -> void:
	close()
	role = Role.HOST
	my_faction = faction
	_transport = Transport.RELAY
	_ws_url = "%s/g/%s?host=%s" % [GcRelay.normalise_base(base), code, key]
	_ws_dial()


func join_relay(base: String, code: String) -> bool:
	close()
	role = Role.CLIENT
	_transport = Transport.RELAY
	_ws_url = "%s/g/%s" % [GcRelay.normalise_base(base), code]
	_client_active = true
	_ws_dial()
	return _ws != null


func close() -> void:
	if _peer != null:
		_peer.disconnect_from_host()
	_peer = null
	if _udp != null:
		_udp.close()
	_udp = null
	_server.stop()
	role = Role.NONE
	my_faction = &""
	peer_connected = false
	_client_active = false
	_in_buf = ""
	_transport = Transport.TCP
	_remote_ip = ""
	_remote_port = 0
	_send_seq = 0
	_last_seq_seen = -1
	_last_hello_msg = {}
	_punch_deadline_ms = 0
	_punch_last_send_ms = 0
	if _ws != null:
		_ws.close()
	_ws = null
	_ws_url = ""
	relay_connected = false


func is_peer_connected() -> bool:
	return peer_connected


func poll() -> void:
	if _transport == Transport.RELAY:
		_poll_relay()
		return
	if _transport == Transport.UDP:
		_poll_udp()
		return
	match role:
		Role.HOST:
			_poll_host()
		Role.CLIENT:
			_poll_client()


const ALREADY_FULL_REASON := "This game already has two players — Galactic Conquest online play is 1v1."

func _poll_host() -> void:
	if _server.is_connection_available():
		if _peer == null:
			_peer = _server.take_connection()
			peer_connected = true
			peer_joined.emit()
		else:
			var extra := _server.take_connection()
			extra.poll()
			extra.put_data((JSON.stringify({"type": "error", "reason": ALREADY_FULL_REASON}) + "\n").to_utf8_buffer())
			extra.disconnect_from_host()
	if _peer == null:
		return
	_peer.poll()
	match _peer.get_status():
		StreamPeerTCP.STATUS_CONNECTED:
			_drain()
		StreamPeerTCP.STATUS_ERROR, StreamPeerTCP.STATUS_NONE:
			if peer_connected:
				_peer = null
				peer_connected = false
				disconnected.emit()


func _poll_client() -> void:
	if _peer == null:
		return
	_peer.poll()
	match _peer.get_status():
		StreamPeerTCP.STATUS_CONNECTED:
			peer_connected = true
			_drain()
		StreamPeerTCP.STATUS_ERROR, StreamPeerTCP.STATUS_NONE:
			if _client_active:
				_client_active = false
				peer_connected = false
				disconnected.emit()


func _ws_dial() -> void:
	_ws = WebSocketPeer.new()
	_ws.inbound_buffer_size = 1 << 20
	if _ws.connect_to_url(_ws_url) != OK:
		_ws = null
		_ws_retry_at = Time.get_ticks_msec() + 3000


func _poll_relay() -> void:
	if _ws == null:
		if role == Role.HOST and Time.get_ticks_msec() >= _ws_retry_at and not _ws_url.is_empty():
			_ws_dial()
		elif role == Role.CLIENT and _client_active:
			_client_active = false
			disconnected.emit()
		return
	_ws.poll()
	match _ws.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			relay_connected = true
			while _ws != null and _ws.get_available_packet_count() > 0:
				_handle_line(_ws.get_packet().get_string_from_utf8())
		WebSocketPeer.STATE_CLOSED:
			relay_connected = false
			_ws = null
			_ws_retry_at = Time.get_ticks_msec() + 3000
			if peer_connected:
				peer_connected = false
				if role == Role.CLIENT:
					_client_active = false
				disconnected.emit()
			elif role == Role.CLIENT and _client_active:
				_client_active = false
				disconnected.emit()


func _handle_relay_event(event: String) -> void:
	match event:
		"peer_joined":
			if role == Role.HOST:
				peer_connected = true
				peer_joined.emit()
		"peer_left":
			if role == Role.HOST and peer_connected:
				peer_connected = false
				disconnected.emit()
		"host_gone", "no_host", "full":
			if role == Role.CLIENT and _client_active:
				_client_active = false
				peer_connected = false
				if event == "full":
					error_received.emit(ALREADY_FULL_REASON)
				disconnected.emit()


func _drain() -> void:
	var available := _peer.get_available_bytes()
	if available > 0:
		var chunk := _peer.get_data(available)
		if chunk[0] == OK:
			_ingest((chunk[1] as PackedByteArray).get_string_from_utf8())


func _poll_udp() -> void:
	if _udp == null:
		return
	while _udp.get_available_packet_count() > 0:
		var bytes := _udp.get_packet()
		var from_ip := _udp.get_packet_ip()
		var from_port := _udp.get_packet_port()
		_handle_udp_datagram(bytes, from_ip, from_port)

	if role == Role.CLIENT and not peer_connected and _client_active:
		var now := Time.get_ticks_msec()
		if now >= _punch_deadline_ms:
			_client_active = false
			disconnected.emit()
		elif now - _punch_last_send_ms >= PUNCH_RETRY_MS:
			_punch_last_send_ms = now
			punch_progress.emit(maxf(0.0, float(_punch_deadline_ms - now) / 1000.0))
			_udp.set_dest_address(_remote_ip, _remote_port)
			_udp.put_packet(JSON.stringify({"type": "punch_hello"}).to_utf8_buffer())


func _handle_udp_datagram(bytes: PackedByteArray, from_ip: String, from_port: int) -> void:
	var parser := JSON.new()
	if parser.parse(bytes.get_string_from_utf8()) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return
	var msg: Dictionary = parser.data
	var kind := String(msg.get("type", ""))
	if kind == "punch_hello":
		_handle_punch_hello(from_ip, from_port)
		return
	if role == Role.CLIENT and not peer_connected:
		if from_ip != _remote_ip or from_port != _remote_port:
			return
		peer_connected = true
	elif peer_connected and (from_ip != _remote_ip or from_port != _remote_port):
		return
	var seq := int(msg.get("_seq", -1))
	if seq >= 0:
		if seq <= _last_seq_seen:
			return
		_last_seq_seen = seq
	_handle_message(msg)


func _handle_punch_hello(from_ip: String, from_port: int) -> void:
	if role != Role.HOST:
		return
	if not peer_connected:
		_remote_ip = from_ip
		_remote_port = from_port
		peer_connected = true
		peer_joined.emit()
	elif _udp != null and from_ip == _remote_ip and from_port == _remote_port and not _last_hello_msg.is_empty():
		_udp.set_dest_address(_remote_ip, _remote_port)
		var raw := JSON.stringify(_last_hello_msg).to_utf8_buffer()
		_udp.put_packet(raw)
		_udp.put_packet(raw)


func host_send_hello(host_faction: StringName, campaign_id: StringName, initial_state: Dictionary) -> bool:
	return _send({
		"type": "hello",
		"host_faction": String(host_faction),
		"campaign_id": String(campaign_id),
		"state": initial_state,
	})


func send_state(state_dict: Dictionary) -> bool:
	return _send({"type": "state", "state": state_dict})


func host_send_invite(invite: Dictionary) -> bool:
	return _send({"type": "kyber_server", "invite": invite})


func send_intent(action: Dictionary) -> bool:
	return _send({"type": "intent", "action": action})


func host_send_error(reason: String) -> bool:
	return _send({"type": "error", "reason": reason})


func _send(msg: Dictionary) -> bool:
	if _transport == Transport.RELAY:
		if _ws == null or not relay_connected or (role == Role.HOST and not peer_connected):
			return false
		return _ws.send_text(JSON.stringify(msg)) == OK
	if _transport == Transport.UDP:
		return _send_udp(msg)
	if _peer == null or not peer_connected:
		return false
	var err := _peer.put_data((JSON.stringify(msg) + "\n").to_utf8_buffer())
	return err == OK


func _send_udp(msg: Dictionary) -> bool:
	if _udp == null or not peer_connected:
		return false
	msg = msg.duplicate(true)
	msg["_seq"] = _send_seq
	_send_seq += 1
	if String(msg.get("type", "")) == "hello":
		_last_hello_msg = msg.duplicate(true)
	_udp.set_dest_address(_remote_ip, _remote_port)
	var raw := JSON.stringify(msg).to_utf8_buffer()
	var ok1 := _udp.put_packet(raw) == OK
	var ok2 := _udp.put_packet(raw) == OK
	return ok1 or ok2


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
		return
	_handle_message(parser.data as Dictionary)


func _handle_message(msg: Dictionary) -> void:
	match String(msg.get("type", "")):
		"relay":
			_handle_relay_event(String(msg.get("event", "")))
		"hello":
			if role == Role.CLIENT and _transport == Transport.RELAY:
				peer_connected = true
			var host_faction := StringName(msg.get("host_faction", &""))
			my_faction = Faction.opponent(host_faction)
			joined.emit(host_faction, my_faction, StringName(msg.get("campaign_id", &"")),
				(msg.get("state", {}) as Dictionary))
		"state":
			state_received.emit(msg.get("state", {}))
		"kyber_server":
			var invite: Variant = msg.get("invite", {})
			if role == Role.CLIENT and typeof(invite) == TYPE_DICTIONARY:
				server_invite.emit(invite)
		"intent":
			intent_received.emit(msg.get("action", {}))
		"error":
			error_received.emit(String(msg.get("reason", "The host rejected that.")))
