extends TestCase


func _cfg_path() -> String:
	return DisplaySettings.CONFIG_PATH


func test_resolution_list_is_sane() -> void:
	check(DisplaySettings.RESOLUTIONS.size() >= 3, "several options")
	check(DisplaySettings.RESOLUTIONS.has(Vector2i(1920, 1080)), "1080p offered")
	check(DisplaySettings.RESOLUTIONS.has(Vector2i(3840, 2160)), "4K offered")
	for i in DisplaySettings.RESOLUTIONS.size() - 1:
		check(DisplaySettings.RESOLUTIONS[i].x <= DisplaySettings.RESOLUTIONS[i + 1].x, "ascending")


func test_save_then_load_round_trips() -> void:
	DisplaySettings.save(Vector2i(2560, 1440), true)
	var got := DisplaySettings.load_saved()
	equal(got["size"], Vector2i(2560, 1440))
	equal(got["fullscreen"], true)
	DisplaySettings.save(DisplaySettings.DEFAULT_SIZE, false)


func test_load_saved_defaults_when_absent() -> void:
	if FileAccess.file_exists(_cfg_path()):
		DirAccess.remove_absolute(_cfg_path())
	var got := DisplaySettings.load_saved()
	equal(got["size"], DisplaySettings.DEFAULT_SIZE)
	equal(got["fullscreen"], false)
