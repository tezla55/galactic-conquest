class_name FactionSettings
extends RefCounted


const CONFIG_PATH := "user://faction.cfg"
const DEFAULT := Faction.REPUBLIC


static func load_saved() -> StringName:
	var cf := ConfigFile.new()
	cf.load(CONFIG_PATH)
	var f := StringName(cf.get_value("campaign", "faction", DEFAULT))
	return f if Faction.is_playable(f) else DEFAULT


static func save(faction: StringName) -> void:
	if not Faction.is_playable(faction):
		return
	var cf := ConfigFile.new()
	cf.load(CONFIG_PATH)
	cf.set_value("campaign", "faction", String(faction))
	cf.save(CONFIG_PATH)
