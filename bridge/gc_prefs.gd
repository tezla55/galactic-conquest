class_name GcPrefs
extends RefCounted


const PATH := "user://gc_prefs.cfg"
const SECTION := "kyber"


static func _cfg() -> ConfigFile:
	var c := ConfigFile.new()
	c.load(PATH)
	return c


static func _read(key: String, default: Variant) -> Variant:
	return _cfg().get_value(SECTION, key, default)


static func _write(key: String, value: Variant) -> void:
	var c := _cfg()
	c.set_value(SECTION, key, value)
	c.save(PATH)


static func auto_apply_results() -> bool:
	return bool(_read("auto_apply_results", false))

static func set_auto_apply_results(v: bool) -> void:
	_write("auto_apply_results", v)


static func offline_mode() -> bool:
	return offline_only() or bool(_read("offline_mode", false))


static func offline_only() -> bool:
	return OS.get_name() != "Windows" or OS.has_feature("offline_only")

static func relay_only() -> bool:
	return OS.has_feature("web")


static func set_offline_mode(v: bool) -> void:
	_write("offline_mode", v)


const DEFAULT_RELAY_URL := "gc-relay.galacticconquest.workers.dev"

static func relay_url() -> String:
	var saved := String(_read("relay_url", ""))
	return saved if not saved.is_empty() else DEFAULT_RELAY_URL

static func set_relay_url(v: String) -> void:
	_write("relay_url", v.strip_edges())


static func kyber_cli_path() -> String:
	return String(_read("kyber_cli_path", ""))

static func set_kyber_cli_path(v: String) -> void:
	_write("kyber_cli_path", v.strip_edges())

static func host_preset() -> String:
	return String(_read("host_preset", "bfplus"))

static func set_host_preset(v: String) -> void:
	_write("host_preset", v)

static func server_hosted() -> bool:
	return bool(_read("server_hosted", false))

static func set_server_hosted(v: bool) -> void:
	_write("server_hosted", v)

static func host_extra_mods() -> PackedStringArray:
	return PackedStringArray(_read("host_extra_mods", PackedStringArray()))

static func set_host_extra_mods(v: PackedStringArray) -> void:
	_write("host_extra_mods", v)

static func host_name() -> String:
	return String(_read("host_name", ""))

static func set_host_name(v: String) -> void:
	_write("host_name", v.strip_edges())


static func kyber_message_debug() -> bool:
	return bool(_read("kyber_message_debug", false))

static func set_kyber_message_debug(v: bool) -> void:
	_write("kyber_message_debug", v)


static func my_kyber_name() -> String:
	return String(_read("my_kyber_name", ""))


static func set_my_kyber_name(value: String) -> void:
	_write("my_kyber_name", value)


static func friend_kyber_name() -> String:
	return String(_read("friend_kyber_name", ""))


static func set_friend_kyber_name(value: String) -> void:
	_write("friend_kyber_name", value)


static func my_kyber_player_id() -> int:
	return int(_read("my_kyber_player_id", 0))

static func set_my_kyber_player_id(id: int) -> void:
	_write("my_kyber_player_id", id)


static func friend_kyber_player_id() -> int:
	return int(_read("friend_kyber_player_id", 0))

static func set_friend_kyber_player_id(id: int) -> void:
	_write("friend_kyber_player_id", id)


const SOUND_SECTION := "sound"

static func music_muted() -> bool:
	return bool(_cfg().get_value(SOUND_SECTION, "music_muted", false))

static func set_music_muted(v: bool) -> void:
	var c := _cfg()
	c.set_value(SOUND_SECTION, "music_muted", v)
	c.save(PATH)


const DEBUG_SECTION := "debug"

static func hotseat_enabled() -> bool:
	return bool(_cfg().get_value(DEBUG_SECTION, "hotseat_enabled", false))

static func set_hotseat_enabled(v: bool) -> void:
	var c := _cfg()
	c.set_value(DEBUG_SECTION, "hotseat_enabled", v)
	c.save(PATH)


static func hero_price_gate() -> bool:
	return bool(_cfg().get_value(DEBUG_SECTION, "hero_price_gate", false))

static func set_hero_price_gate(v: bool) -> void:
	var c := _cfg()
	c.set_value(DEBUG_SECTION, "hero_price_gate", v)
	c.save(PATH)


static func show_online_more_menu() -> bool:
	return bool(_cfg().get_value(DEBUG_SECTION, "show_online_more_menu", false))


static func set_show_online_more_menu(v: bool) -> void:
	var c := _cfg()
	c.set_value(DEBUG_SECTION, "show_online_more_menu", v)
	c.save(PATH)


const INPUT_SECTION := "input"
const GLYPH_STYLES := ["auto", "xbox360", "xbox", "ps4", "ps5", "generic"]

static func glyph_style() -> String:
	var v := String(_cfg().get_value(INPUT_SECTION, "glyph_style", "auto"))
	return v if GLYPH_STYLES.has(v) else "auto"

static func set_glyph_style(v: String) -> void:
	var c := _cfg()
	c.set_value(INPUT_SECTION, "glyph_style", v if GLYPH_STYLES.has(v) else "auto")
	c.save(PATH)

static func vibration() -> bool:
	return bool(_cfg().get_value(INPUT_SECTION, "vibration", true))

static func set_vibration(v: bool) -> void:
	var c := _cfg()
	c.set_value(INPUT_SECTION, "vibration", v)
	c.save(PATH)
