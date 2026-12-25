extends TestCase


func _dest() -> String:
	return OS.get_user_data_dir().path_join("kyber_test/gc_result.kbplugin")


func test_build_kbplugin_puts_plugin_json_at_the_archive_root() -> void:
	var res := KyberPluginInstaller.build_kbplugin(_dest())
	check(res.get("ok", false), "packaged (%s)" % res.get("reason", ""))

	var reader := ZIPReader.new()
	equal(reader.open(_dest()), OK, "archive opens")
	var files := reader.get_files()
	check(files.has("plugin.json"), "plugin.json at the zip root (KYBER requires it there)")
	check(files.has("server/__init__.lua"), "server/__init__.lua is the entry point")

	var manifest: Variant = JSON.parse_string(reader.read_file("plugin.json").get_string_from_utf8())
	check(typeof(manifest) == TYPE_DICTIONARY, "plugin.json parses")
	check(not String((manifest as Dictionary).get("name", "")).is_empty(), "manifest has a name")
	check(reader.read_file("server/__init__.lua").size() > 100, "entry script has real content")
	reader.close()


func test_packaging_twice_yields_a_valid_archive() -> void:
	KyberPluginInstaller.build_kbplugin(_dest())
	var res := KyberPluginInstaller.build_kbplugin(_dest())
	check(res.get("ok", false), "second build ok")
	var reader := ZIPReader.new()
	equal(reader.open(_dest()), OK)
	check(reader.get_files().has("plugin.json"), "still valid")
	reader.close()


func test_plugin_package_lives_in_a_writable_dir_not_next_to_the_launcher() -> void:
	var pdir := KyberPluginInstaller.plugin_dir()
	check(pdir.begins_with(OS.get_user_data_dir().replace("\\", "/")), "under the user data dir")
	equal(KyberPluginInstaller.kbplugin_path(), pdir.path_join("gc_result.kbplugin"))
	check(not pdir.contains("kyber_launcher"), "independent of where KYBER is installed")


func test_legacy_path_is_still_derivable_for_cleanup() -> void:
	var lp := "E:/Games/KYBER Launcher/kyber_launcher.exe"
	equal(KyberPluginInstaller.legacy_plugin_dir_for(lp), "E:/Games/KYBER Launcher/GalacticConquest")
	equal(KyberPluginInstaller.legacy_plugin_dir_for(""), "")


func test_status_has_the_documented_keys() -> void:
	var s := KyberPluginInstaller.status("")
	for key in ["on_windows", "launcher_path", "launcher_found", "kbplugin_present", "kyber_running"]:
		check(s.has(key), "status has '%s'" % key)
	equal(s["on_windows"], OS.get_name() == "Windows")


func test_launch_without_a_path_is_refused_not_guessed() -> void:
	if KyberPluginInstaller.kyber_running() and KyberPluginInstaller.gc_kyber_running():
		check(true, "GC's own KYBER is open on this PC: launch() rightly has nothing to do")
		return
	var res := KyberPluginInstaller.launch("")
	check(not res.get("ok", false), "refused")
	check(String(res.get("reason", "")).length() > 0, "says why")


func test_gungame_packages_into_a_valid_kbplugin() -> void:
	var dest := OS.get_user_data_dir().path_join("kyber_test/gungame.kbplugin")
	var res := KyberPluginInstaller.build_kbplugin(
		dest, KyberPluginInstaller.PLAYTEST_GUNGAME_SRC, KyberPluginInstaller.PLAYTEST_GUNGAME_FILES)
	check(res.get("ok", false), "packaged (%s)" % res.get("reason", ""))

	var reader := ZIPReader.new()
	equal(reader.open(dest), OK, "archive opens")
	var files := reader.get_files()
	check(files.has("plugin.json"), "plugin.json at the zip root (KYBER requires it there)")
	check(files.has("server/__init__.lua"), "server/__init__.lua is the entry point")
	check(files.has("common/sdk.lua"), "common/sdk.lua (require \"common/sdk\") is included")

	var manifest: Variant = JSON.parse_string(reader.read_file("plugin.json").get_string_from_utf8())
	check(typeof(manifest) == TYPE_DICTIONARY, "plugin.json parses")
	equal(String((manifest as Dictionary).get("name", "")), "GunGame")
	reader.close()


func test_gungame_plugin_dir_never_collides_with_gc_results_own() -> void:
	var gc_dir := KyberPluginInstaller.plugin_dir()
	var gg_dir := KyberPluginInstaller.gungame_plugin_dir()
	check(gc_dir != gg_dir, "distinct KYBER_SERVER_PLUGINS_PATH targets")
	check(gg_dir.begins_with(OS.get_user_data_dir().replace("\\", "/")), "still under the user data dir")


func test_gungame_playtest_without_a_path_is_refused_not_guessed() -> void:
	var res := KyberPluginInstaller.launch_gungame_playtest("")
	check(not res.get("ok", false), "refused")
	check(String(res.get("reason", "")).length() > 0, "says why")


func test_session_matches_only_the_exact_launcher_gc_started() -> void:
	var mine := "kyber_launcher|638000000000000000"
	var build := "2026-11-03a"
	check(KyberPluginInstaller.session_matches(mine, build, mine, build), "same process, same plugin")
	check(not KyberPluginInstaller.session_matches(mine, build, "", build), "KYBER was closed")
	check(not KyberPluginInstaller.session_matches(mine, build, "kyber_launcher|638000000099999999", build),
		"same PID reused later: different start time")
	check(not KyberPluginInstaller.session_matches(mine, build, "chrome|638000000000000000", build),
		"PID now belongs to another program")
	check(not KyberPluginInstaller.session_matches(mine, build, mine, "2027-01-01a"),
		"GC updated since: the running KYBER has the old plugin")
	check(not KyberPluginInstaller.session_matches("", build, "", build), "nothing recorded")


func test_process_identity_reads_a_live_process_and_nothing_else() -> void:
	equal(KyberPluginInstaller.process_identity(0), "", "no PID")
	if OS.get_name() == "Windows":
		var me := KyberPluginInstaller.process_identity(OS.get_process_id())
		check(me.to_lower().begins_with("godot") and me.contains("|"), "this test run: %s" % me)
		equal(me, KyberPluginInstaller.process_identity(OS.get_process_id()), "stable across calls")
