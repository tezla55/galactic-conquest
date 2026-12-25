class_name CampaignSettings
extends RefCounted


const CONFIG_PATH := "user://campaign.cfg"
const DEFAULT := &"clone_wars"


static func load_saved() -> StringName:
	var cf := ConfigFile.new()
	cf.load(CONFIG_PATH)
	var id := StringName(cf.get_value("campaign", "id", DEFAULT))
	for c in ContentLoader.load_campaigns():
		if c.id == id:
			return id
	return DEFAULT


static func save(campaign_id: StringName) -> void:
	var cf := ConfigFile.new()
	cf.load(CONFIG_PATH)
	cf.set_value("campaign", "id", String(campaign_id))
	cf.save(CONFIG_PATH)
