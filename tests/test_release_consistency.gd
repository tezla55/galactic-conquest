extends TestCase


func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _capture(text: String, pattern: String) -> String:
	var re := RegEx.create_from_string(pattern)
	var m := re.search(text)
	return m.get_string(1) if m != null else ""


func test_app_version_matches_project_setting() -> void:
	var main_text := _read("res://scripts/main.gd")
	var version := _capture(main_text, 'const GC_VERSION := "([^"]+)"')
	check(not version.is_empty(), "main.gd declares GC_VERSION")
	var project := _read("res://project.godot")
	equal(version, _capture(project, 'config/version="([^"]+)"'),
		"the start-screen version matches project.godot")


func test_gc_expects_the_plugin_build_it_ships() -> void:
	var lua := _read("res://bridge/kyber_plugin/gc_result/server/__init__.lua")
	var link := _read("res://bridge/kyber_link.gd")
	var shipped := _capture(lua, 'PLUGIN_BUILD = "([^"]+)"')
	var expected := _capture(link, 'EXPECTED_PLUGIN_BUILD := "([^"]+)"')
	check(not shipped.is_empty(), "the plugin declares a build string")
	check(not expected.is_empty(), "KyberLink declares the expected build")
	equal(shipped, expected,
		"bump PLUGIN_BUILD and EXPECTED_PLUGIN_BUILD together on every plugin change")


func test_export_metadata_matches_the_app_version_when_present() -> void:
	if not FileAccess.file_exists("res://export_presets.cfg"):
		return
	var cfg := _read("res://export_presets.cfg")
	var version := _capture(_read("res://scripts/main.gd"), 'const GC_VERSION := "([^"]+)"')
	var file_version := _capture(cfg, 'application/file_version="([^"]+)"')
	var product_version := _capture(cfg, 'application/product_version="([^"]+)"')
	check(file_version.begins_with(version + "."),
		"exe file_version (%s) starts with GC_VERSION %s" % [file_version, version])
	check(product_version.begins_with(version + "."),
		"exe product_version (%s) starts with GC_VERSION %s" % [product_version, version])


func test_the_plugin_sources_the_installer_packages_are_present() -> void:
	for rel in ["plugin.json", "server/__init__.lua"]:
		check(FileAccess.file_exists("res://bridge/kyber_plugin/gc_result/" + rel),
			"missing plugin source: %s" % rel)
