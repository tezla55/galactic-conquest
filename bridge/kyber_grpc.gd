class_name KyberGrpc
extends RefCounted


const GRPCURL_REL_PATH := "res://tools/grpcurl.exe"
const PROTO_DIR_REL := "res://bridge/kyber_grpc"
const PROTO_FILE := "Proto/kyber_interface.proto"
const DEFAULT_PORT := 3005
const INTERFACE_PORT_VAR := "KYBER_INTERFACE_PORT"
const CONNECT_TIMEOUT_S := 3
const MAX_TIME_S := 6

static var _threads: Array[Thread] = []


static func grpcurl_path() -> String:
	return ProjectSettings.globalize_path(GRPCURL_REL_PATH)


static func proto_dir() -> String:
	return ProjectSettings.globalize_path(PROTO_DIR_REL)


static func grpcurl_present() -> bool:
	return FileAccess.file_exists(grpcurl_path())


static func _win_arg_escape(s: String) -> String:
	return s.replace("\"", "\\\"")


static func discover_port(path: String = "") -> int:
	if path.is_empty():
		path = KyberLogReader.log_path()
	if path.is_empty() or not FileAccess.file_exists(path):
		return DEFAULT_PORT
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return DEFAULT_PORT
	const NEEDLE := "[RPC] Started interface server on port "
	var length := f.get_length()
	var window: int = 1 << 19
	var found := -1
	while true:
		var start: int = maxi(0, length - window)
		f.seek(start)
		var chunk := f.get_buffer(length - start).get_string_from_utf8()
		var idx := chunk.rfind(NEEDLE)
		if idx >= 0:
			var tail := chunk.substr(idx + NEEDLE.length())
			var end := 0
			while end < tail.length() and tail[end] >= "0" and tail[end] <= "9":
				end += 1
			var num := tail.substr(0, end)
			if not num.is_empty():
				found = num.to_int()
			break
		if start == 0:
			break
		window *= 2
	f.close()
	return found if found > 0 else DEFAULT_PORT


static func call_rpc(service_method: String, body: Dictionary, port: int = -1) -> Dictionary:
	if OS.get_name() != "Windows":
		return {"ok": false, "reason": "grpcurl calls are Windows-only here (untested elsewhere)."}
	if not grpcurl_present():
		return {"ok": false, "reason": "grpcurl.exe not found at %s — download it from https://github.com/fullstorydev/grpcurl/releases and place it there." % grpcurl_path()}
	if port <= 0:
		port = discover_port()

	var args := PackedStringArray([
		"-plaintext",
		"-connect-timeout", str(CONNECT_TIMEOUT_S),
		"-max-time", str(MAX_TIME_S),
		"-import-path", proto_dir(),
		"-proto", PROTO_FILE,
		"-d", _win_arg_escape(JSON.stringify(body)),
		"127.0.0.1:%d" % port,
		"kyber_interface.%s" % service_method,
	])

	var out: Array = []
	var code := OS.execute(grpcurl_path(), args, out, true)
	var text := "\n".join(PackedStringArray(out)).strip_edges()
	if code != 0:
		return {"ok": false, "reason": text if not text.is_empty() else "grpcurl exited %d" % code}
	if text.is_empty():
		return {"ok": true, "data": {}}

	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"ok": false, "reason": "grpcurl output wasn't JSON: %s" % text.left(200)}
	return {"ok": true, "data": parsed}


static func run_command(command: String, port: int = -1) -> Dictionary:
	return call_rpc("Common/RunCommand", {"command": command}, port)


static func get_info(port: int = -1) -> Dictionary:
	return call_rpc("Common/GetInfo", {}, port)


static func call_rpc_async(service_method: String, body: Dictionary, on_done: Callable, port: int = -1) -> void:
	var thread := Thread.new()
	_threads.append(thread)
	thread.start(func() -> void:
		var result := call_rpc(service_method, body, port)
		on_done.call_deferred(result)
		_join_thread.call_deferred(thread)
	)


static func _join_thread(thread: Thread) -> void:
	thread.wait_to_finish()
	_threads.erase(thread)


static func run_command_async(command: String, on_done: Callable, port: int = -1) -> void:
	call_rpc_async("Common/RunCommand", {"command": command}, on_done, port)


static func get_info_async(on_done: Callable, port: int = -1) -> void:
	call_rpc_async("Common/GetInfo", {}, on_done, port)
