class_name GcRelay
extends RefCounted


enum Role { NONE, HOST, WATCHER }

const CODE_LENGTH := 8
const CODE_ALPHABET := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
const RETRY_MS := 3000

var role: Role = Role.NONE
var code: String = ""
var watchers := 0
var connected := false

var _base := ""
var _key := ""
var _socket: WebSocketPeer = null
var _retry_at := 0
var _view_text := ""
var _sent_text := ""
var _incoming: Dictionary = {}


static func new_code() -> String:
	var bytes := Crypto.new().generate_random_bytes(CODE_LENGTH)
	var out := ""
	for b in bytes:
		out += CODE_ALPHABET[b % CODE_ALPHABET.length()]
	return out


static func new_key() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()


static func normalise_code(text: String) -> String:
	var out := text.to_upper().replace(" ", "").replace("-", "")
	if out.length() != CODE_LENGTH:
		return ""
	for ch in out:
		if not CODE_ALPHABET.contains(ch):
			return ""
	return out


static func normalise_base(url: String) -> String:
	var u := url.strip_edges().trim_suffix("/")
	if u.is_empty():
		return ""
	for prefix in ["https://", "http://", "wss://", "ws://"]:
		u = u.trim_prefix(prefix)
	var local := u.begins_with("127.0.0.1") or u.begins_with("localhost")
	return ("ws://" if local else "wss://") + u


static func room_url(base: String, room_code: String, host_key := "") -> String:
	var url := "%s/r/%s" % [normalise_base(base), room_code]
	return url if host_key.is_empty() else url + "?host=" + host_key


func start_host(base: String, room_code: String = "", host_key: String = "") -> void:
	close()
	role = Role.HOST
	code = room_code if not room_code.is_empty() else new_code()
	_key = host_key if not host_key.is_empty() else new_key()
	_base = base
	_connect()


func start_watch(base: String, room_code: String) -> void:
	close()
	role = Role.WATCHER
	code = room_code
	_base = base
	_connect()


func publish(view: Dictionary) -> void:
	if role == Role.HOST:
		_view_text = JSON.stringify({"type": "view", "view": view})


func take_view() -> Dictionary:
	var out := _incoming
	_incoming = {}
	return out


func close() -> void:
	if _socket != null:
		_socket.close()
	_socket = null
	role = Role.NONE
	connected = false
	watchers = 0
	_view_text = ""
	_sent_text = ""
	_incoming = {}


func _connect() -> void:
	_socket = WebSocketPeer.new()
	_sent_text = ""
	if _socket.connect_to_url(room_url(_base, code, _key if role == Role.HOST else "")) != OK:
		_socket = null
		_retry_at = Time.get_ticks_msec() + RETRY_MS


func poll() -> void:
	if role == Role.NONE:
		return
	if _socket == null:
		if Time.get_ticks_msec() >= _retry_at:
			_connect()
		return
	_socket.poll()
	match _socket.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			connected = true
			while _socket.get_available_packet_count() > 0:
				_receive(_socket.get_packet().get_string_from_utf8())
			if role == Role.HOST and _view_text != _sent_text and _socket.send_text(_view_text) == OK:
				_sent_text = _view_text
		WebSocketPeer.STATE_CLOSED:
			connected = false
			watchers = 0
			_socket = null
			_retry_at = Time.get_ticks_msec() + RETRY_MS


func _receive(text: String) -> void:
	var message: Variant = JSON.parse_string(text)
	if not message is Dictionary:
		return
	match String(message.get("type", "")):
		"view":
			var view: Variant = message.get("view")
			if role == Role.WATCHER and view is Dictionary:
				_incoming = view
		"watchers":
			watchers = int(message.get("count", 0))
