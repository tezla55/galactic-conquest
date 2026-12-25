class_name TestRunner
extends RefCounted


const SUITES := [
	"res://tests/test_galaxy_state.gd",
	"res://tests/test_campaigns.gd",
	"res://tests/test_campaign_map.gd",
	"res://tests/test_turn_resolver.gd",
	"res://tests/test_ai_commander.gd",
	"res://tests/test_kyber_bridge.gd",
	"res://tests/test_rotation_encoder.gd",
	"res://tests/test_battle_result_parser.gd",
	"res://tests/test_kyber_match_watch.gd",
	"res://tests/test_plugin_installer.gd",
	"res://tests/test_activity_log.gd",
	"res://tests/test_kyber_link.gd",
	"res://tests/test_kyber_host.gd",
	"res://tests/test_display_settings.gd",
	"res://tests/test_mod_check.gd",
	"res://tests/test_gc_prefs.gd",
	"res://tests/test_faction_settings.gd",
	"res://tests/test_kyber_grpc.gd",
	"res://tests/test_join_code.gd",
	"res://tests/test_gc_net.gd",
	"res://tests/test_kyber_ea_id.gd",
	"res://tests/test_save_game.gd",
	"res://tests/test_release_consistency.gd",
	"res://tests/test_gc_stun.gd",
	"res://tests/test_controller_device.gd",
	"res://tests/test_controller_glyphs.gd",
	"res://tests/test_map_cursor.gd",
	"res://tests/test_cross_era.gd",
	"res://tests/test_spectator_view.gd",
	"res://tests/test_gc_relay.gd",
	"res://tests/test_window_keeper.gd",
	"res://tests/test_font_glyphs.gd",
]


static func run_all() -> Dictionary:
	var lines: Array[String] = []
	var failures: Array[String] = []
	var total_assertions := 0
	var suites_run := 0

	for path in SUITES:
		var script: GDScript = load(path)
		if script == null:
			failures.append("%s: could not be loaded" % path)
			continue
		var suite: TestCase = script.new()
		suites_run += 1
		var ran := 0
		for method in suite.get_method_list():
			var method_name: String = method.get("name", "")
			if not method_name.begins_with("test_"):
				continue
			suite.begin(method_name)
			suite.call(method_name)
			ran += 1
		var label := "ok  " if suite.failures.is_empty() else "FAIL"
		lines.append("%s  %-34s %2d tests, %3d assertions" % [
			label, path.get_file(), ran, suite.assertions
		])
		total_assertions += suite.assertions
		failures.append_array(suite.failures)

	lines.append("")
	if failures.is_empty():
		lines.append("%d suites, %d assertions, all passing." % [suites_run, total_assertions])
		return {"passed": true, "lines": lines}

	for f in failures:
		lines.append("  x %s" % f)
	lines.append("")
	lines.append("%d failure(s) across %d suites." % [failures.size(), suites_run])
	return {"passed": false, "lines": lines}
