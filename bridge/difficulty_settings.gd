class_name DifficultySettings
extends RefCounted


const CONFIG_PATH := "user://difficulty.cfg"


static func load_saved() -> StringName:
	var cf := ConfigFile.new()
	cf.load(CONFIG_PATH)
	return Difficulty.normalise(StringName(cf.get_value("campaign", "difficulty", Difficulty.DEFAULT)))


static func save(level: StringName) -> void:
	var cf := ConfigFile.new()
	cf.load(CONFIG_PATH)
	cf.set_value("campaign", "difficulty", String(Difficulty.normalise(level)))
	cf.save(CONFIG_PATH)
