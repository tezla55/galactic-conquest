class_name KyberHost
extends RefCounted


const SERVER_NAME := "Galactic Conquest"
const SERVER_PREFIX := SERVER_NAME + ": "
const DEFAULT_SERVER_SUFFIX := "Campaign"
const SERVER_NAME_MAX := 40
const PASSWORD_MAX := 25
const MAX_PLAYERS := 8
const FIRST_LEVEL := "Levels/MP/Naboo_02/Naboo_02"
const FIRST_MODE := "Blast"
const PRESET_BF_PLUS := "bfplus"
const PRESET_IOI := "ioi"
const GAME_EXE := "starwarsbattlefrontii.exe"
const CLI_RELATIVE := ".local/kyber_cli/kyber_cli.exe"

const CLI_URL := "https://api.prod.kyber.gg/download/kyber-cli-win64.zip?branch=main"
const CLI_DIR := "user://kyber_cli"
const CRASH_FIX_MOD := "GalacticConquestCompatabilityPatch.fbmod"
const CLI_FILES: Array[String] = ["kyber_cli.exe", "maxima-bootstrap.exe", "maxima-service.exe", "rust_lib.dll"]


static var _session_password := ""
static var _hosted: Dictionary = {}


static func session_password() -> String:
	if _session_password.is_empty():
		_session_password = random_password()
	return _session_password


static func set_session_password(text: String) -> void:
	var cleaned := clean_password(text)
	if not cleaned.is_empty():
		_session_password = cleaned


static func name_suffix(text: String) -> String:
	var out := ""
	for c in text:
		if c.unicode_at(0) >= 32 and c != "\"":
			out += c
	out = out.strip_edges()
	while out.to_lower().begins_with(SERVER_PREFIX.strip_edges().to_lower()):
		out = out.substr(SERVER_PREFIX.strip_edges().length()).strip_edges()
	if out.is_empty():
		return ""
	return out.left(SERVER_NAME_MAX - SERVER_PREFIX.length()).strip_edges()


static func clean_server_name(text: String) -> String:
	var suffix := name_suffix(text)
	return SERVER_PREFIX + (DEFAULT_SERVER_SUFFIX if suffix.is_empty() else suffix)


static func mod_category(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var head := file.get_buffer(1024)
	if head.size() < 32 or head.slice(0, 6).get_string_from_ascii() != "FROSTY":
		return ""
	var at := 24
	at += 1 + head[at] + 4
	var strings: Array[String] = []
	while at < head.size() and strings.size() < 3:
		var end := head.find(0, at)
		if end < 0:
			return ""
		strings.append(head.slice(at, end).get_string_from_utf8())
		at = end + 1
	return strings[2] if strings.size() == 3 else ""


static func required_mods(mods: PackedStringArray, dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for m in mods:
		if mod_category(dir.path_join(m)).to_lower() in ["", "gameplay", "maps", "map"]:
			out.append(m)
	return out


static func server_id_in_log(text: String) -> String:
	const MARK := "Registered server successfully, id: "
	var at := text.rfind(MARK)
	if at < 0:
		return ""
	var id := text.substr(at + MARK.length(), 80).get_slice("\n", 0).strip_edges()
	return id if _is_server_id(id) else ""


static func _is_server_id(id: String) -> bool:
	if id.length() < 8 or id.length() > 64:
		return false
	for c in id:
		if not ((c >= "a" and c <= "f") or (c >= "0" and c <= "9") or c == "-"):
			return false
	return true


static func _log_length(path: String) -> int:
	var file := FileAccess.open(path, FileAccess.READ)
	return 0 if file == null else file.get_length()


static func registration_failed() -> bool:
	return bool(_hosted.get("failed", false))


static func poll_invite() -> Dictionary:
	if _hosted.is_empty():
		return {}
	var path := KyberLogReader.log_path()
	if path != String(_hosted["log"]):
		_hosted["log"] = path
		_hosted["at"] = 0
	var file := FileAccess.open(path, FileAccess.READ)
	if file != null:
		var length := file.get_length()
		var at := int(_hosted["at"])
		if at > length:
			at = 0
		while at < length:
			var start := maxi(0, at - 128)
			file.seek(start)
			var chunk := file.get_buffer(mini(length - start, 1 << 20))
			var text := chunk.get_string_from_utf8()
			var id := server_id_in_log(text)
			if not id.is_empty():
				_hosted["id"] = id
				_hosted["failed"] = false
			elif text.contains("Failed to register server"):
				_hosted["failed"] = true
			at = start + chunk.size()
		_hosted["at"] = at
	return {"id": _hosted["id"], "password": _hosted["password"], "name": _hosted["name"],
		"mods": Array(_hosted["mods"])}


static func clean_invite(raw: Dictionary) -> Dictionary:
	var id := String(raw.get("id", ""))
	var password := String(raw.get("password", ""))
	var listed: Variant = raw.get("mods", [])
	if (not id.is_empty() and not _is_server_id(id)) or password.is_empty() or password != clean_password(password) \
			or typeof(listed) != TYPE_ARRAY or (listed as Array).size() > 300:
		return {}
	var mods := PackedStringArray()
	for entry in listed as Array:
		var m := String(entry)
		if not m.ends_with(".fbmod") or m.contains("..") or m.contains(":") or m.is_absolute_path():
			return {}
		mods.append(m)
	return {"id": id, "password": password, "mods": mods,
		"name": clean_server_name(String(raw.get("name", "")))}


static func _find_mod(dir: String, file_name: String, depth := 2) -> String:
	if FileAccess.file_exists(dir.path_join(file_name)):
		return file_name
	if depth > 0:
		for folder in DirAccess.get_directories_at(dir):
			var found := _find_mod(dir.path_join(folder), file_name, depth - 1)
			if not found.is_empty():
				return folder.path_join(found)
	return ""


static func join_mods(wanted: PackedStringArray, dir: String) -> Dictionary:
	var mods := PackedStringArray()
	var missing := PackedStringArray()
	for m in wanted:
		var found := m if FileAccess.file_exists(dir.path_join(m)) else _find_mod(dir, m.get_file())
		if found.is_empty():
			missing.append(m.get_file().get_basename())
		else:
			mods.append(found)
	return {"mods": mods, "missing": missing}


static func join_args(server_id: String, raw_mods_path: String, game_path: String) -> PackedStringArray:
	return PackedStringArray(["start_game", "--server-id", server_id,
		"--raw-mods", raw_mods_path, "--game-path", game_path])


static func join(cli: String, invite: Dictionary) -> Dictionary:
	var by_hand := "Find \"%s\" in KYBER's server browser, password %s." % [invite["name"], invite["password"]]
	if not FileAccess.file_exists(cli):
		return {"ok": false, "reason": "KYBER's server tool is missing. " + by_hand}
	if game_running():
		return {"ok": false, "reason": "Battlefront II is already running. " + by_hand}
	var dir := mods_dir()
	install_crash_fix(dir)
	var resolved := join_mods(invite["mods"], dir)
	if not (resolved["missing"] as PackedStringArray).is_empty():
		return {"ok": false, "reason": "You don't have: %s. %s KYBER downloads them when you join." % [
			", ".join(resolved["missing"]), by_hand]}
	var game_path := kyber_game_path()
	if game_path.is_empty():
		return {"ok": false, "reason": "Launch the game from the KYBER Launcher once, then rejoin. " + by_hand}
	close_stale_cli()
	var raw := FileAccess.open("user://gc_rawmods.json", FileAccess.WRITE)
	if raw == null:
		return {"ok": false, "reason": "Couldn't write the mod list. " + by_hand}
	raw.store_string(JSON.stringify({"basePath": dir, "modPaths": Array(resolved["mods"])}))
	raw.close()
	if KyberPluginInstaller.kyber_running():
		KyberPluginInstaller.close_kyber()
		OS.delay_msec(2000)
	var pid := spawn(cli, join_args(invite["id"], ProjectSettings.globalize_path("user://gc_rawmods.json"),
			game_path), {"KYBER_SERVER_PASSWORD": invite["password"]}, free_log_path())
	if pid <= 0:
		return {"ok": false, "reason": "KYBER didn't start. " + by_hand}
	return {"ok": true, "reason": "Starting Battlefront II and joining \"%s\". KYBER may ask you to sign in." % invite["name"]}


static func managed_cli() -> String:
	return ProjectSettings.globalize_path(CLI_DIR).path_join("kyber_cli.exe")


static func install_cli(zip_path: String, dir := CLI_DIR) -> Dictionary:
	var zip := ZIPReader.new()
	if zip.open(zip_path) != OK:
		return {"ok": false, "reason": "The download wasn't a zip file."}
	var names := zip.get_files()
	for wanted in CLI_FILES:
		if not names.has(wanted):
			zip.close()
			return {"ok": false, "reason": "The download is missing %s." % wanted}
	DirAccess.make_dir_recursive_absolute(dir)
	var order := CLI_FILES.duplicate()
	order.reverse()
	for wanted: String in order:
		var file := FileAccess.open(dir.path_join(wanted), FileAccess.WRITE)
		if file == null:
			zip.close()
			return {"ok": false, "reason": "Couldn't write %s (is a server still running?)." % wanted}
		file.store_buffer(zip.read_file(wanted))
		file.close()
	zip.close()
	return {"ok": true, "reason": ""}


static func fetch_cli(parent: Node) -> Dictionary:
	var zip_path := "user://kyber_cli.zip"
	var http := HTTPRequest.new()
	http.download_file = zip_path
	http.timeout = 180.0
	parent.add_child(http)
	if http.request(CLI_URL) != OK:
		http.queue_free()
		return {"ok": false, "reason": "Couldn't start the download."}
	var done: Array = await http.request_completed
	http.queue_free()
	if int(done[0]) != HTTPRequest.RESULT_SUCCESS or int(done[1]) != 200:
		return {"ok": false, "reason": "Download failed (%d/%d)." % [int(done[0]), int(done[1])]}
	var res := install_cli(zip_path)
	DirAccess.remove_absolute(zip_path)
	return res


static func install_crash_fix(dir: String) -> bool:
	if not DirAccess.dir_exists_absolute(dir):
		return false
	var bytes := FileAccess.get_file_as_bytes("res://bridge/kyber_mod/" + CRASH_FIX_MOD)
	if bytes.is_empty():
		return false
	var target := dir.path_join(CRASH_FIX_MOD)
	if FileAccess.get_file_as_bytes(target) == bytes:
		return true
	var out := FileAccess.open(target, FileAccess.WRITE)
	if out == null:
		return false
	out.store_buffer(bytes)
	out.close()
	return true


static func mods_dir() -> String:
	return OS.get_environment("APPDATA").path_join("ArmchairDevelopers/Kyber/Mods")


static func detect_cli() -> String:
	var exe_dir := OS.get_executable_path().get_base_dir()
	for path: String in [
			exe_dir.path_join("kyber_cli.exe"),
			exe_dir.path_join(CLI_RELATIVE),
			exe_dir.path_join("..").path_join(CLI_RELATIVE).simplify_path(),
			ProjectSettings.globalize_path("res://" + CLI_RELATIVE),
			managed_cli()]:
		if FileAccess.file_exists(path):
			return path
	return ""


static func collection_mods(bytes: PackedByteArray) -> PackedStringArray:
	var out := PackedStringArray()
	if bytes.size() < 16:
		return out
	var offset := bytes.decode_u32(8)
	var size := bytes.decode_u32(12)
	if offset + size > bytes.size():
		return out
	var json := JSON.new()
	if json.parse(bytes.slice(offset, offset + size).get_string_from_utf8()) != OK \
			or typeof(json.data) != TYPE_DICTIONARY:
		return out
	for m: Variant in (json.data as Dictionary).get("mods", []):
		out.append(String(m))
	return out


static func _newest(names: PackedStringArray, prefix: String) -> String:
	var best := ""
	for n in names:
		if n.begins_with(prefix) and n.naturalnocasecmp_to(best) > 0:
			best = n
	return best


static func collections(dir: String) -> Dictionary:
	var out := {}
	if not DirAccess.dir_exists_absolute(dir):
		return out
	for folder in DirAccess.get_directories_at(dir):
		for file in DirAccess.get_files_at(dir.path_join(folder)):
			if not file.ends_with(".fbcollection"):
				continue
			var path := dir.path_join(folder).path_join(file)
			var bytes := FileAccess.get_file_as_bytes(path)
			var mods := PackedStringArray()
			var missing := 0
			for m in collection_mods(bytes):
				mods.append(folder.path_join(m))
				if not FileAccess.file_exists(dir.path_join(folder).path_join(m)):
					missing += 1
			if mods.is_empty():
				continue
			var title := file.get_basename()
			var found := {"mods": mods, "missing": missing, "version": _collection_version(bytes),
				"time": FileAccess.get_modified_time(path)}
			if not out.has(title) or _better(found, out[title]):
				out[title] = found
	return out


static func _better(a: Dictionary, b: Dictionary) -> bool:
	if (int(a["missing"]) == 0) != (int(b["missing"]) == 0):
		return int(a["missing"]) == 0
	var order := String(a["version"]).naturalnocasecmp_to(String(b["version"]))
	return order > 0 if order != 0 else int(a["time"]) > int(b["time"])


static func _collection_version(bytes: PackedByteArray) -> String:
	var json := JSON.new()
	var text := bytes.slice(bytes.decode_u32(8), bytes.decode_u32(8) + bytes.decode_u32(12))
	if json.parse(text.get_string_from_utf8()) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return ""
	return String((json.data as Dictionary).get("version", ""))


static func preset_mods(preset: String, dir: String) -> Dictionary:
	var mods := PackedStringArray()
	if not DirAccess.dir_exists_absolute(dir):
		return {"mods": mods, "reason": "KYBER's Mods folder wasn't found."}
	if preset == PRESET_BF_PLUS:
		var packs := collections(dir)
		if not packs.has("Battlefront Plus"):
			return {"mods": mods, "reason": "Battlefront+ isn't downloaded in KYBER yet."}
		mods = packs["Battlefront Plus"]["mods"]
	else:
		var files := DirAccess.get_files_at(dir)
		for prefix in ["IOI - Instant Online Improvements", "IOI Collection-CompatibilityPatch"]:
			var found := _newest(files, prefix)
			if found.is_empty():
				return {"mods": PackedStringArray(), "reason": "The IOI mod isn't downloaded in KYBER yet."}
			mods.append(found)
	for m in mods:
		if not FileAccess.file_exists(dir.path_join(m)):
			return {"mods": PackedStringArray(), "reason": "Mod file missing: %s" % m}
	return {"mods": mods, "reason": ""}


static func usable_preset(saved: String, dir: String) -> String:
	var first := PRESET_IOI if saved == PRESET_IOI else PRESET_BF_PLUS
	var other := PRESET_BF_PLUS if first == PRESET_IOI else PRESET_IOI
	if String(preset_mods(first, dir)["reason"]) != "" and String(preset_mods(other, dir)["reason"]) == "":
		return other
	return first


static func extra_choices(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	if not DirAccess.dir_exists_absolute(dir):
		return out
	for title: String in collections(dir):
		if title != "Battlefront Plus":
			out.append(title)
	for n in DirAccess.get_files_at(dir):
		if n.ends_with(".fbmod") and not n.begins_with("IOI"):
			out.append(n)
	return out


static func with_extras(mods: PackedStringArray, extras: PackedStringArray, dir: String) -> PackedStringArray:
	var out := mods.duplicate()
	var packs := collections(dir)
	for choice in extras:
		var members := PackedStringArray([choice])
		if packs.has(choice):
			members = packs[choice]["mods"]
		for m in members:
			var doubled := m.get_file().begins_with("IOI - Instant Online") and _has_ioi(out)
			if not doubled and not out.has(m) and FileAccess.file_exists(dir.path_join(m)):
				out.append(m)
	return out


static func needs_crash_fix(preset: String, mods: PackedStringArray) -> bool:
	return preset == PRESET_BF_PLUS or _has_ioi(mods)


static func _has_ioi(mods: PackedStringArray) -> bool:
	for m in mods:
		if m.get_file().begins_with("IOI - Instant Online"):
			return true
	return false


static func server_args(raw_mods_path: String, password: String, game_path := "",
		server_name := SERVER_PREFIX + DEFAULT_SERVER_SUFFIX) -> PackedStringArray:
	var args := PackedStringArray(["start_server", "--no-dedicated",
		"--server-name", server_name, "--server-password", password,
		"--max-players", str(MAX_PLAYERS), "--mode", FIRST_MODE, "--map", FIRST_LEVEL,
		"--raw-mods", raw_mods_path])
	if not game_path.is_empty():
		args.append_array(PackedStringArray(["--game-path", game_path]))
	return args


const KYBER_GAME_EXE := "kyber_" + GAME_EXE


static func game_path_in_log(log_text: String) -> String:
	const MARK := "Game path: "
	var at := log_text.rfind(KYBER_GAME_EXE)
	if at < 0:
		return ""
	var begin := log_text.rfind(MARK, at)
	if begin < 0 or log_text.substr(begin, at - begin).contains("\n"):
		return ""
	begin += MARK.length()
	return log_text.substr(begin, at - begin) + KYBER_GAME_EXE


static func kyber_game_path() -> String:
	var found := game_path_in_log(FileAccess.get_file_as_string(
		OS.get_environment("APPDATA").path_join("ArmchairDevelopers/Kyber/Launcher/log.txt")))
	if not FileAccess.file_exists(found):
		var out: Array = []
		OS.execute("reg", ["query", "HKLM\\SOFTWARE\\WOW6432Node\\EA Games\\STAR WARS Battlefront II",
			"/v", "Install Dir"], out)
		var text := "" if out.is_empty() else String(out[0])
		var at := text.find("REG_SZ")
		if at >= 0:
			found = text.substr(at + 6).get_slice("\n", 0).strip_edges().path_join(KYBER_GAME_EXE)
	return found.replace("\\", "/") if FileAccess.file_exists(found) else ""


static func random_password() -> String:
	const LETTERS := "abcdefghjkmnpqrstuvwxyz23456789"
	var out := ""
	for i in 6:
		out += LETTERS[randi() % LETTERS.length()]
	return out


static func game_running() -> bool:
	return running_images().contains(GAME_EXE)


static func running_images() -> String:
	var out: Array = []
	OS.execute("tasklist", ["/NH", "/FO", "CSV"], out, false)
	return "" if out.is_empty() else String(out[0]).to_lower()


static func close_stale_cli() -> bool:
	if not running_images().contains("kyber_cli.exe"):
		return false
	OS.execute("taskkill", ["/F", "/IM", "kyber_cli.exe"])
	OS.delay_msec(1500)
	return true


static func cli_outdated(cli: String) -> bool:
	var launcher := KyberPluginInstaller.configured_launcher_path()
	if launcher.is_empty():
		launcher = KyberPluginInstaller.detect_launcher()
	var library := launcher.get_base_dir().path_join("rust_lib.dll")
	var mine := cli.get_base_dir().path_join("rust_lib.dll")
	if not FileAccess.file_exists(library) or not FileAccess.file_exists(mine):
		return false
	return FileAccess.get_modified_time(library) - FileAccess.get_modified_time(mine) > 3 * 86400


static func free_log_path() -> String:
	if FileAccess.file_exists(CLI_LOG) and DirAccess.remove_absolute(CLI_LOG) != OK:
		return "user://logs/kyber_cli_%d.log" % int(Time.get_unix_time_from_system())
	return CLI_LOG


const CLI_LOG := "user://logs/kyber_cli.log"


static func host_script(cli: String, args: PackedStringArray, env: Dictionary, log_path: String) -> String:
	var lines := PackedStringArray(["@echo off", "chcp 65001 >nul"])
	for key: String in env:
		lines.append('set "%s=%s"' % [key, String(env[key]).replace("%", "%%")])
	var command := '"%s"' % cli.replace("%", "%%")
	for arg in args:
		command += ' "%s"' % arg.replace("%", "%%")
	lines.append('%s > "%s" 2>&1' % [command, log_path.replace("%", "%%")])
	return "\r\n".join(lines) + "\r\n"


static func spawn(cli: String, args: PackedStringArray, env: Dictionary, log_path := CLI_LOG) -> int:
	DirAccess.make_dir_recursive_absolute("user://logs")
	var file := FileAccess.open("user://gc_host.cmd", FileAccess.WRITE)
	if file == null:
		return -1
	file.store_string(host_script(cli.replace("/", "\\"), args, env,
		ProjectSettings.globalize_path(log_path)))
	file.close()
	return OS.create_process("cmd.exe", ["/c", ProjectSettings.globalize_path("user://gc_host.cmd")])


static func clean_password(text: String) -> String:
	var out := ""
	for c in text:
		if (c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or (c >= "0" and c <= "9"):
			out += c
	return out.left(PASSWORD_MAX)


static func start(cli: String, preset: String, extras: PackedStringArray, password: String,
		server_name := "") -> Dictionary:
	if not FileAccess.file_exists(cli):
		return {"ok": false, "reason": "kyber_cli.exe not found."}
	password = clean_password(password)
	if password.is_empty():
		return {"ok": false, "reason": "Set a server password (letters and numbers)."}
	if name_suffix(server_name).is_empty():
		return {"ok": false, "reason": "Give your server a name."}
	if game_running():
		return {"ok": false, "reason": "Close Battlefront II first."}
	if close_stale_cli():
		GcLog.note("kyber", "closed a kyber_cli left over from an earlier server")
	var dir := mods_dir()
	var picked := preset_mods(preset, dir)
	if String(picked["reason"]) != "":
		var other := PRESET_IOI if preset == PRESET_BF_PLUS else PRESET_BF_PLUS
		var usable := String(preset_mods(other, dir)["reason"]) == ""
		return {"ok": false, "reason": "%s %s" % [picked["reason"],
			"Or pick %s above." % ("IOI" if other == PRESET_IOI else "Battlefront+") if usable
			else "Download Battlefront+ or IOI in the KYBER Launcher first."]}
	var mods := with_extras(picked["mods"], extras, dir)
	if needs_crash_fix(preset, mods):
		if not install_crash_fix(dir):
			return {"ok": false, "reason": "Couldn't copy the crash fix into KYBER's Mods folder."}
		if not mods.has(CRASH_FIX_MOD):
			mods.append(CRASH_FIX_MOD)
	var built := KyberPluginInstaller.build_kbplugin(KyberPluginInstaller.kbplugin_path())
	if not bool(built.get("ok", false)):
		return {"ok": false, "reason": String(built.get("reason", "Couldn't package the plugin."))}
	var raw := FileAccess.open("user://gc_rawmods.json", FileAccess.WRITE)
	if raw == null:
		return {"ok": false, "reason": "Couldn't write the mod list."}
	raw.store_string(JSON.stringify({"basePath": dir, "modPaths": Array(mods)}))
	raw.close()
	if KyberPluginInstaller.kyber_running():
		KyberPluginInstaller.close_kyber()
		OS.delay_msec(2000)
	var game_path := kyber_game_path()
	if game_path.is_empty():
		return {"ok": false, "reason": "Launch the game from the KYBER Launcher once, then try again."}
	server_name = clean_server_name(server_name)
	var kyber_log := KyberLogReader.log_path()
	var kyber_log_at := _log_length(kyber_log)
	var log_path := free_log_path()
	var pid := spawn(cli, server_args(ProjectSettings.globalize_path("user://gc_rawmods.json"),
			password, game_path, server_name), {
		"KYBER_BYPASS_DOCKER_I_REALLY_KNOW_WHAT_I_AM_DOING": "1",
		"KYBER_LOG_LEVEL": "debug",
		"KYBER_SERVER_PLUGINS_PATH": KyberPluginInstaller.plugin_dir(),
	}, log_path)
	if pid <= 0:
		return {"ok": false, "reason": "kyber_cli didn't start."}
	_hosted = {"password": password, "name": server_name, "mods": required_mods(mods, dir),
		"log": kyber_log, "at": kyber_log_at, "id": "", "failed": false}
	return {"ok": true, "pid": pid, "log": log_path,
		"reason": "Starting Battlefront II with %d mod(s)." % mods.size()}
