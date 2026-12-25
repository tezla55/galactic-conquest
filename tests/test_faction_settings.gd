extends TestCase


func _cfg_path() -> String:
	return FactionSettings.CONFIG_PATH


func test_load_saved_defaults_to_republic_when_absent() -> void:
	if FileAccess.file_exists(_cfg_path()):
		DirAccess.remove_absolute(_cfg_path())
	equal(FactionSettings.load_saved(), Faction.REPUBLIC)


func test_save_then_load_round_trips() -> void:
	FactionSettings.save(Faction.SEPARATIST)
	equal(FactionSettings.load_saved(), Faction.SEPARATIST)
	FactionSettings.save(Faction.REPUBLIC)


func test_unplayable_values_fall_back_to_default() -> void:
	var cf := ConfigFile.new()
	cf.load(_cfg_path())
	cf.set_value("campaign", "faction", "neutral")
	cf.save(_cfg_path())
	equal(FactionSettings.load_saved(), Faction.REPUBLIC)
	FactionSettings.save(Faction.REPUBLIC)
