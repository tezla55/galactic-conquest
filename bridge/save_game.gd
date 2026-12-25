class_name SaveGame
extends RefCounted


const DIR := "user://saves"
const SLOTS: Array[String] = ["auto", "1", "2", "3"]
const FORMAT := 1


static func path_for(slot: String) -> String:
	return "%s/slot_%s.json" % [DIR, slot]


static func save(slot: String, state: GalaxyState, dir := DIR, offline := false) -> bool:
	DirAccess.make_dir_recursive_absolute(dir)
	var payload := {
		"gc_save": FORMAT,
		"saved_at": int(Time.get_unix_time_from_system()),
		"campaign_id": String(state.campaign_id),
		"player_faction": String(state.player_faction),
		"turn": state.turn,
		"two_player": state.two_player,
		"offline": offline,
		"state": state.to_dict(),
	}
	var final_path := "%s/slot_%s.json" % [dir, slot]
	var tmp_path := final_path + ".tmp"
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(payload))
	f.flush()
	var write_error := f.get_error()
	f.close()
	if write_error != OK:
		DirAccess.remove_absolute(tmp_path)
		return false
	if FileAccess.file_exists(final_path):
		DirAccess.remove_absolute(final_path)
	if DirAccess.rename_absolute(tmp_path, final_path) != OK:
		DirAccess.remove_absolute(tmp_path)
		return false
	return true


static func _read(slot: String, dir: String) -> Dictionary:
	var p := "%s/slot_%s.json" % [dir, slot]
	if not FileAccess.file_exists(p):
		return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(p)) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return {}
	var d: Dictionary = parser.data
	if int(d.get("gc_save", 0)) != FORMAT or typeof(d.get("state")) != TYPE_DICTIONARY:
		return {}
	return d


static func was_offline(slot: String, dir := DIR) -> bool:
	return bool(_read(slot, dir).get("offline", false))


static func exists(slot: String, dir := DIR) -> bool:
	return not _read(slot, dir).is_empty()


static func load_state(slot: String, dir := DIR) -> GalaxyState:
	var d := _read(slot, dir)
	if d.is_empty():
		return null
	var sd: Dictionary = d["state"]
	if int(sd.get("version", GalaxyState.SAVE_VERSION)) > GalaxyState.SAVE_VERSION:
		return null
	var s := GalaxyState.from_dict(sd)
	if s.planets.is_empty():
		return null
	return s


static func describe(slot: String, dir := DIR) -> String:
	var d := _read(slot, dir)
	if d.is_empty():
		return ""
	var cid := StringName(d.get("campaign_id", ""))
	var cname := String(cid)
	for c in ContentLoader.load_campaigns():
		if c.id == cid:
			cname = c.display_name
	var who := "2 Players" if bool(d.get("two_player", false)) \
		else Faction.display_name(StringName(d.get("player_faction", "")))
	var when := Time.get_datetime_string_from_unix_time(int(d.get("saved_at", 0)), true)
	return "%s · %s · Turn %d · %s" % [cname, who, int(d.get("turn", 1)), when.left(16)]


static func delete(slot: String, dir := DIR) -> void:
	var p := "%s/slot_%s.json" % [dir, slot]
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(p)
