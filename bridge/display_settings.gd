class_name DisplaySettings
extends RefCounted


const CONFIG_PATH := "user://display.cfg"

const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
	Vector2i(3840, 2160),
]

const DEFAULT_SIZE := Vector2i(1600, 900)


static func load_saved() -> Dictionary:
	var cf := ConfigFile.new()
	cf.load(CONFIG_PATH)
	var w := int(cf.get_value("display", "width", DEFAULT_SIZE.x))
	var h := int(cf.get_value("display", "height", DEFAULT_SIZE.y))
	return {
		"size": Vector2i(maxi(640, w), maxi(480, h)),
		"fullscreen": bool(cf.get_value("display", "fullscreen", false)),
	}


static func save(size: Vector2i, fullscreen: bool) -> void:
	var cf := ConfigFile.new()
	cf.load(CONFIG_PATH)
	cf.set_value("display", "width", size.x)
	cf.set_value("display", "height", size.y)
	cf.set_value("display", "fullscreen", fullscreen)
	cf.save(CONFIG_PATH)


static func apply(settings: Dictionary) -> void:
	var fullscreen := bool(settings.get("fullscreen", false))
	var size: Vector2i = settings.get("size", DEFAULT_SIZE)
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	if OS.has_feature("web"):
		return
	var screen_size := DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
	size = Vector2i(mini(size.x, screen_size.x), mini(size.y, screen_size.y))
	DisplayServer.window_set_size(size)
	var pos := DisplayServer.screen_get_position(DisplayServer.window_get_current_screen())
	DisplayServer.window_set_position(pos + (screen_size - size) / 2)
