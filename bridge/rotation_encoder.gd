class_name RotationEncoder
extends RefCounted


static func encode(entries: Array) -> String:
	var lines := PackedStringArray()
	for entry in entries:
		var mode := String(entry.get("mode", ""))
		var map := String(entry.get("map", ""))
		lines.append("%s;%s" % [mode, map])
	return Marshalls.utf8_to_base64("\n".join(lines))


static func decode(b64: String) -> Array:
	var text := Marshalls.base64_to_utf8(b64)
	var out: Array = []
	for raw in text.split("\n"):
		var line := String(raw).strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		var sep := line.find(";")
		if sep == -1:
			continue
		out.append({
			"mode": line.substr(0, sep),
			"map": line.substr(sep + 1),
		})
	return out


static func from_catalog(catalog: Dictionary, map_keys: Array) -> String:
	var entries: Array = []
	for key in map_keys:
		var entry := ContentLoader.find_map(catalog, String(key))
		if entry.is_empty():
			continue
		var mode := String(entry.get("frostbite_mode", ""))
		var path := String(entry.get("level_path", ""))
		if mode.is_empty() or path.is_empty():
			continue
		entries.append({"mode": mode, "map": path})
	return encode(entries)
