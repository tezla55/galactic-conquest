class_name KyberPluginInstaller
extends RefCounted


const PLUGIN_SRC := "res://bridge/kyber_plugin/gc_result"
const PLUGIN_FILES: Array[String] = ["plugin.json", "server/__init__.lua"]
const ENV_VAR := "KYBER_SERVER_PLUGINS_PATH"
const LOG_LEVEL_VAR := "KYBER_LOG_LEVEL"
const LOG_LEVEL := "debug"
const MESSAGE_DEBUG_VAR := "KYBER_MESSAGE_DEBUG"
const CONFIG_PATH := "user://kyber_setup.cfg"
const LAUNCHER_EXE := "kyber_launcher.exe"
const PLUGIN_SUBDIR := "GalacticConquest"
const KBPLUGIN_NAME := "gc_result.kbplugin"

const PLAYTEST_GUNGAME_SRC := "res://bridge/kyber_plugin/playtest_gungame"
const PLAYTEST_GUNGAME_FILES: Array[String] = [
	"plugin.json", "common/sdk.lua", "server/__init__.lua", "server/admins.lua",
	"server/bfplus_gun_list.lua", "server/input_blocks.lua", "server/vanilla_gun_list.lua",
]
const PLAYTEST_SUBDIR := "GalacticConquestPlaytest"
const GUNGAME_KBPLUGIN_NAME := "gungame.kbplugin"


static func plugin_dir() -> String:
	return OS.get_user_data_dir().replace("\\", "/").path_join(PLUGIN_SUBDIR)


static func kbplugin_path() -> String:
	return plugin_dir().path_join(KBPLUGIN_NAME)


static func gungame_plugin_dir() -> String:
	return OS.get_user_data_dir().replace("\\", "/").path_join(PLAYTEST_SUBDIR)


static func gungame_kbplugin_path() -> String:
	return gungame_plugin_dir().path_join(GUNGAME_KBPLUGIN_NAME)


static func legacy_plugin_dir_for(launcher_path: String) -> String:
	if launcher_path.is_empty():
		return ""
	return launcher_path.get_base_dir().path_join(PLUGIN_SUBDIR)


static func configured_launcher_path() -> String:
	var cf := ConfigFile.new()
	cf.load(CONFIG_PATH)
	return String(cf.get_value("kyber", "launcher_path", ""))


static func _save_launcher_path(p: String) -> void:
	var cf := ConfigFile.new()
	cf.load(CONFIG_PATH)
	cf.set_value("kyber", "launcher_path", p)
	cf.save(CONFIG_PATH)


static func detect_launcher() -> String:
	if OS.get_name() != "Windows":
		return ""
	var lnks: Array[String] = []
	for raw in [OS.get_environment("ProgramData"), OS.get_environment("APPDATA")]:
		var base := String(raw)
		if base.is_empty():
			continue
		lnks.append(base.replace("\\", "/").path_join(
			"Microsoft/Windows/Start Menu/Programs/KYBER Launcher.lnk"))
	for raw in [OS.get_environment("USERPROFILE"), OS.get_environment("PUBLIC")]:
		var base := String(raw)
		if base.is_empty():
			continue
		lnks.append(base.replace("\\", "/").path_join("Desktop/KYBER Launcher.lnk"))
	for lnk in lnks:
		var target := _shortcut_target(lnk)
		if not target.is_empty():
			return target
	var candidates: Array[String] = []
	for base in [OS.get_environment("ProgramFiles(x86)"), OS.get_environment("ProgramFiles"),
			OS.get_environment("LOCALAPPDATA")]:
		var base_str := String(base)
		if base_str.is_empty():
			continue
		var root: String = base_str.replace("\\", "/")
		candidates.append(root.path_join("KYBER Launcher/kyber_launcher.exe"))
		candidates.append(root.path_join("Programs/KYBER Launcher/kyber_launcher.exe"))
	for p in candidates:
		if FileAccess.file_exists(p):
			return p
	return ""


static func _shortcut_target(lnk: String) -> String:
	if not FileAccess.file_exists(lnk):
		return ""
	var out: Array = []
	var code := OS.execute("powershell", [
		"-NoProfile", "-NonInteractive", "-Command",
		"(New-Object -ComObject WScript.Shell).CreateShortcut('%s').TargetPath" % lnk.replace("/", "\\"),
	], out, false)
	if code != 0 or out.is_empty():
		return ""
	var target := String(out[0]).strip_edges().replace("\\", "/")
	return target if not target.is_empty() and FileAccess.file_exists(target) else ""


static func open_launcher(leave_game: bool = false) -> void:
	if kyber_running():
		return
	var path := configured_launcher_path()
	if not FileAccess.file_exists(path):
		path = detect_launcher()
	if path.is_empty():
		GcLog.note("kyber", "couldn't find the KYBER Launcher to open it")
		return
	WindowKeeper.start(30, ["kyber_launcher", "kyber_cli"] as Array[String] if leave_game else WindowKeeper.IMAGES)
	OS.create_process(path, PackedStringArray())


static func kyber_running() -> bool:
	if OS.get_name() != "Windows":
		return false
	var out: Array = []
	OS.execute("tasklist", ["/FI", "IMAGENAME eq %s" % LAUNCHER_EXE, "/NH", "/FO", "CSV"], out, false)
	return not out.is_empty() and String(out[0]).to_lower().contains(LAUNCHER_EXE)


const SESSION_SECTION := "session"


static func process_identity(pid: int) -> String:
	if OS.get_name() != "Windows" or pid <= 0:
		return ""
	var out: Array = []
	var cmd := ("Get-Process -Id %d -ErrorAction SilentlyContinue | "
		+ "ForEach-Object { $_.ProcessName + '|' + $_.StartTime.ToUniversalTime().Ticks }") % pid
	OS.execute("powershell", ["-NoProfile", "-NonInteractive", "-Command", cmd], out, false)
	return String(out[0]).strip_edges() if not out.is_empty() else ""


static func session_matches(saved_identity: String, saved_build: String,
		current_identity: String, expected_build: String) -> bool:
	return saved_identity.to_lower().begins_with(LAUNCHER_EXE.get_basename() + "|") 		and current_identity == saved_identity 		and saved_build == expected_build


static func gc_kyber_running() -> bool:
	var cf := ConfigFile.new()
	if cf.load(CONFIG_PATH) != OK:
		return false
	var pid := int(cf.get_value(SESSION_SECTION, "pid", 0))
	if pid <= 0:
		return false
	return session_matches(String(cf.get_value(SESSION_SECTION, "identity", "")),
		String(cf.get_value(SESSION_SECTION, "build", "")),
		process_identity(pid), KyberLink.EXPECTED_PLUGIN_BUILD)


static func _remember_session(pid: int) -> void:
	var cf := ConfigFile.new()
	cf.load(CONFIG_PATH)
	cf.set_value(SESSION_SECTION, "pid", pid)
	cf.set_value(SESSION_SECTION, "identity", process_identity(pid))
	cf.set_value(SESSION_SECTION, "build", KyberLink.EXPECTED_PLUGIN_BUILD)
	cf.save(CONFIG_PATH)


static func forget_session() -> void:
	var cf := ConfigFile.new()
	if cf.load(CONFIG_PATH) != OK or not cf.has_section(SESSION_SECTION):
		return
	cf.erase_section(SESSION_SECTION)
	cf.save(CONFIG_PATH)


static func dev_plugin_path_set() -> bool:
	if OS.get_name() != "Windows":
		return false
	var out: Array = []
	OS.execute("reg", ["query", "HKCU\\Environment", "/v", "KYBER_DEV_PLUGIN_PATH"], out, false)
	return not out.is_empty() and String(out[0]).contains("KYBER_DEV_PLUGIN_PATH")


static func status(launcher_path := "") -> Dictionary:
	if launcher_path.is_empty():
		launcher_path = configured_launcher_path()
	var found := not launcher_path.is_empty() and FileAccess.file_exists(launcher_path)
	return {
		"on_windows": OS.get_name() == "Windows",
		"launcher_path": launcher_path,
		"launcher_found": found,
		"kbplugin_present": FileAccess.file_exists(kbplugin_path()),
		"kyber_running": kyber_running(),
		"dev_plugin_path_set": dev_plugin_path_set(),
	}


static func build_kbplugin(dest_kbplugin_path: String, src_dir: String = PLUGIN_SRC,
		files: Array[String] = PLUGIN_FILES) -> Dictionary:
	var dir := dest_kbplugin_path.get_base_dir()
	var derr := DirAccess.make_dir_recursive_absolute(dir)
	if derr != OK and derr != ERR_ALREADY_EXISTS:
		return {"ok": false, "reason": "Cannot create %s (%s). Pick a writable folder — a path under Program Files needs admin rights." % [dir, error_string(derr)]}
	if FileAccess.file_exists(dest_kbplugin_path):
		DirAccess.remove_absolute(dest_kbplugin_path)

	var packer := ZIPPacker.new()
	var oerr := packer.open(dest_kbplugin_path, ZIPPacker.APPEND_CREATE)
	if oerr != OK:
		return {"ok": false, "reason": "Cannot write %s (%s). A path under Program Files needs admin rights." % [dest_kbplugin_path, error_string(oerr)]}

	for rel in files:
		var bytes := FileAccess.get_file_as_bytes("%s/%s" % [src_dir, rel])
		if bytes.is_empty():
			packer.close()
			return {"ok": false, "reason": "Missing plugin source file: %s" % rel}
		packer.start_file(rel)
		packer.write_file(bytes)
		packer.close_file()

	packer.close()
	return {"ok": true, "path": dest_kbplugin_path}


static func launch(launcher_path: String) -> Dictionary:
	var built := build_kbplugin(kbplugin_path())
	if not built.get("ok", false):
		return {"ok": false, "reason": built.get("reason", "Could not package the plugin.")}
	if kyber_running() and gc_kyber_running():
		return {"ok": true, "already_running": true, "plugin_dir": plugin_dir()}
	var result := _launch_process(launcher_path, plugin_dir())
	if result.get("ok", false):
		_remember_session(int(result.get("pid", 0)))
		GcLog.note("setup", "launched KYBER with the gc_result plugin (%s)" % plugin_dir())
		GcLog.note("setup", "now click Host in KYBER — GC will connect when the match starts")
	return result


static func launch_gungame_playtest(launcher_path: String) -> Dictionary:
	var built := build_kbplugin(gungame_kbplugin_path(), PLAYTEST_GUNGAME_SRC, PLAYTEST_GUNGAME_FILES)
	if not built.get("ok", false):
		return {"ok": false, "reason": built.get("reason", "Could not package GunGame.")}
	var result := _launch_process(launcher_path, gungame_plugin_dir())
	if result.get("ok", false):
		forget_session()
		GcLog.note("setup", "launched KYBER with the GunGame playtest plugin (%s) — gc_result is NOT active" % gungame_plugin_dir())
		GcLog.note("setup", "click Host in KYBER, then pick any multiplayer map/mode yourself — GunGame doesn't load one for you")
	return result


static func _launch_process(launcher_path: String, plugins_dir: String) -> Dictionary:
	if OS.get_name() != "Windows":
		return {"ok": false, "reason": "Launching KYBER from GC is Windows only."}
	launcher_path = launcher_path.strip_edges().replace("\\", "/")
	if launcher_path.is_empty() or not FileAccess.file_exists(launcher_path):
		return {"ok": false, "reason": "Set the path to kyber_launcher.exe first."}
	_save_launcher_path(launcher_path)

	if kyber_running():
		return {
			"ok": false,
			"already_running": true,
			"reason": "KYBER is already open WITHOUT the GC plugin loaded (it can only load at "
				+ "KYBER's own startup — nothing can inject it into an already-running KYBER). "
				+ "Without the plugin, GC cannot see match results, apply bot counts or aim, "
				+ "enforce your team, or send the in-match briefing — you'd be limited to the "
				+ "manual winner buttons for every battle. Close KYBER now and launch it from "
				+ "here instead.",
		}

	OS.set_environment(ENV_VAR, plugins_dir)
	OS.set_environment(LOG_LEVEL_VAR, LOG_LEVEL)
	OS.set_environment(KyberGrpc.INTERFACE_PORT_VAR, str(KyberGrpc.DEFAULT_PORT))
	if GcPrefs.kyber_message_debug():
		OS.set_environment(MESSAGE_DEBUG_VAR, "1")
		GcLog.note("setup", "KYBER_MESSAGE_DEBUG is ON — the log will be much larger than usual")
	else:
		OS.unset_environment(MESSAGE_DEBUG_VAR)
	OS.unset_environment("KYBER_DEV_PLUGIN_PATH")
	var pid := OS.create_process(launcher_path, [])
	if pid <= 0:
		GcLog.note("setup", "could not start %s" % launcher_path)
		return {"ok": false, "reason": "Could not start %s." % launcher_path}
	return {"ok": true, "pid": pid, "plugin_dir": plugins_dir}


static func close_kyber() -> Dictionary:
	if OS.get_name() != "Windows":
		return {"ok": false, "reason": "Windows only."}
	var out: Array = []
	var code := OS.execute("taskkill", ["/IM", LAUNCHER_EXE, "/F"], out, true)
	forget_session()
	return {"ok": code == 0, "reason": "\n".join(PackedStringArray(out)).strip_edges()}


static func uninstall(launcher_path := "") -> Dictionary:
	if launcher_path.is_empty():
		launcher_path = configured_launcher_path()

	var removed: Array[String] = []
	var dirs: Array[String] = [plugin_dir()]
	var legacy := legacy_plugin_dir_for(launcher_path)
	if not legacy.is_empty():
		dirs.append(legacy)
	for pdir in dirs:
		var kb := pdir.path_join(KBPLUGIN_NAME)
		if FileAccess.file_exists(kb):
			DirAccess.remove_absolute(kb)
			removed.append(kb)
		var da := DirAccess.open(pdir)
		if da != null:
			da.list_dir_begin()
			var is_empty := da.get_next() == ""
			da.list_dir_end()
			if is_empty:
				DirAccess.remove_absolute(pdir)

	var gg_kb := gungame_kbplugin_path()
	if FileAccess.file_exists(gg_kb):
		DirAccess.remove_absolute(gg_kb)
		removed.append(gg_kb)
		var gda := DirAccess.open(gungame_plugin_dir())
		if gda != null:
			gda.list_dir_begin()
			var gg_empty := gda.get_next() == ""
			gda.list_dir_end()
			if gg_empty:
				DirAccess.remove_absolute(gungame_plugin_dir())

	var cf := ConfigFile.new()
	cf.load(CONFIG_PATH)
	if cf.has_section("kyber"):
		cf.erase_section("kyber")
		cf.save(CONFIG_PATH)
	GcLog.note("setup", "removed the gc_result plugin")
	if removed.is_empty():
		return {"ok": true, "reason": "Nothing to remove."}
	return {"ok": true, "reason": "Removed %s. Nothing else was changed." % ", ".join(removed)}
