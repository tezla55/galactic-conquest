extends TestCase


func test_paths_resolve_under_the_project() -> void:
	check(KyberGrpc.grpcurl_path().ends_with("tools/grpcurl.exe"), "grpcurl_path points at tools/grpcurl.exe")
	check(KyberGrpc.proto_dir().ends_with("bridge/kyber_grpc"), "proto_dir is one level above Proto/")
	check(not KyberGrpc.proto_dir().ends_with("kyber_grpc/Proto"), "not pointed at Proto/ itself")
	check(KyberGrpc.PROTO_FILE.begins_with("Proto/"), "the entry proto path still carries the Proto/ prefix")
	check(FileAccess.file_exists(KyberGrpc.proto_dir().path_join(KyberGrpc.PROTO_FILE)),
		"proto_dir() + PROTO_FILE resolves to a real, vendored file")


func test_missing_grpcurl_fails_clearly_not_silently() -> void:
	if KyberGrpc.grpcurl_present():
		return
	var res := KyberGrpc.call_rpc("Common/GetInfo", {})
	check(not res.get("ok", false), "refused without grpcurl")
	var reason := String(res.get("reason", ""))
	check(reason.contains("grpcurl.exe"), "says what's missing")
	check(reason.contains(KyberGrpc.grpcurl_path()), "names the exact expected path")


func test_run_command_and_get_info_delegate_to_call_rpc() -> void:
	if KyberGrpc.grpcurl_present():
		return
	var cmd_res := KyberGrpc.run_command("Kyber.startgame")
	check(not cmd_res.get("ok", false), "run_command also refused without grpcurl")
	var info_res := KyberGrpc.get_info()
	check(not info_res.get("ok", false), "get_info also refused without grpcurl")


func test_default_port_matches_kybers_own_documented_default() -> void:
	equal(KyberGrpc.DEFAULT_PORT, 3005)
	equal(KyberGrpc.INTERFACE_PORT_VAR, "KYBER_INTERFACE_PORT")


func _write_fake_log(lines: PackedStringArray) -> String:
	var path := ProjectSettings.globalize_path("user://test_kyber_grpc_fake_log.log")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	return path


func test_discover_port_falls_back_when_the_log_is_missing() -> void:
	var missing_path := ProjectSettings.globalize_path("user://this_file_does_not_exist_%d.log" % Time.get_ticks_usec())
	equal(KyberGrpc.discover_port(missing_path), KyberGrpc.DEFAULT_PORT)


func test_discover_port_parses_a_real_looking_line() -> void:
	var path := _write_fake_log(PackedStringArray([
		"[2026-09-11 19:46:11.774] [KYBER] [info] [Engine] Initializing KYBER v2.0.0-beta8",
		"[2026-09-11 19:46:11.766] [KYBER] [info] [RPC] Started interface server on port 61967",
		"[2026-09-11 19:46:11.767] [KYBER] [info] [Entity] Initializing Entity Manager",
	]))
	equal(KyberGrpc.discover_port(path), 61967)
	DirAccess.remove_absolute(path)


func test_win_arg_escape_fixes_the_exact_bug_that_shipped() -> void:
	var raw := JSON.stringify({"command": "AutoPlayers.ForceFillGameplayBotsTeam1 20"})
	var escaped := KyberGrpc._win_arg_escape(raw)
	check(escaped.contains("\\\""), "embedded quotes got backslash-escaped")
	check(not escaped.contains("\" ") or escaped.contains("\\\" "),
		"no bare (unescaped) quote sits right before the space that broke argument parsing")
	equal(escaped.replace("\\\"", "\""), raw)


func test_win_arg_escape_is_a_no_op_without_embedded_quotes() -> void:
	equal(KyberGrpc._win_arg_escape("Kyber.startgame"), "Kyber.startgame")


func test_discover_port_takes_the_last_occurrence_not_the_first() -> void:
	var path := _write_fake_log(PackedStringArray([
		"[RPC] Started interface server on port 55680",
		"[RPC] Started interface server on port 65474",
		"[RPC] Started interface server on port 61967",
	]))
	equal(KyberGrpc.discover_port(path), 61967)
	DirAccess.remove_absolute(path)


func test_dial_and_call_are_time_bounded() -> void:
	check(KyberGrpc.CONNECT_TIMEOUT_S > 0, "connect timeout is set, not left unbounded")
	check(KyberGrpc.MAX_TIME_S >= KyberGrpc.CONNECT_TIMEOUT_S, "overall call budget covers at least the dial")
	check(KyberGrpc.MAX_TIME_S <= 10, "still fails fast enough to not look like a hang")


func test_async_wrappers_exist_alongside_the_blocking_calls() -> void:
	var inst := KyberGrpc.new()
	check(inst.has_method("call_rpc_async"), "call_rpc_async exists")
	check(inst.has_method("run_command_async"), "run_command_async exists")
	check(inst.has_method("get_info_async"), "get_info_async exists")
