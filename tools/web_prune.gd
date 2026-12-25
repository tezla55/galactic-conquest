extends SceneTree

const PRUNE_DIRS := ["3D", "ui/art", "images", "sound"]
const PRUNE_IMPORTERS := ["texture", "scene", "wavefront_obj", "wav", "mp3", "ogg_vorbis", "image", "dynamic_font"]
const KEEP_ALWAYS := ["res://ui/art/splash.png", "res://images/app_icon.png", "res://images/icon.svg"]

func _init() -> void:
	var literals: Array[String] = []
	var re := RegEx.new()
	re.compile("res://[^\"'\\n\\r\\t]+")
	for d in ["scripts", "ui", "core", "bridge", "data"]:
		_scan(d, re, literals)
	var queue: Array[String] = ["res://main.tscn"]
	queue.append_array(KEEP_ALWAYS)
	queue.append_array(literals)
	var used := {}
	var prefixes: Array[String] = []
	while queue.size() > 0:
		var p: String = queue.pop_back()
		if used.has(p):
			continue
		used[p] = true
		if p.ends_with("/") or p.contains("%") or not ResourceLoader.exists(p):
			prefixes.append(p)
			continue
		for dep in ResourceLoader.get_dependencies(p):
			var dp: String = (dep as String).split("::")[-1]
			if dp != "" and not dp.begins_with("uid://"):
				queue.append(dp)
	var pruned := 0
	for d in PRUNE_DIRS:
		for imp in _find_imports("res://" + d):
			var src := imp.trim_suffix(".import")
			if used.has(src) or _has_prefix(src, prefixes):
				continue
			var cfg := ConfigFile.new()
			cfg.load(imp)
			if not (str(cfg.get_value("remap", "importer", "")) in PRUNE_IMPORTERS):
				continue
			if FileAccess.file_exists(src):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(src))
			DirAccess.remove_absolute(ProjectSettings.globalize_path(imp))
			pruned += 1
	print("web_prune: removed %d unreferenced imported files" % pruned)
	quit()

func _has_prefix(p: String, prefixes: Array[String]) -> bool:
	for x in prefixes:
		if x != "res://" and p.begins_with(x.get_slice("%", 0)):
			return true
	return false

func _find_imports(dir: String) -> Array[String]:
	var out: Array[String] = []
	var da := DirAccess.open(dir)
	if da == null:
		return out
	for fn in da.get_files():
		if fn.ends_with(".import"):
			out.append(dir + "/" + fn)
	for sd in da.get_directories():
		if not sd.begins_with("."):
			out.append_array(_find_imports(dir + "/" + sd))
	return out

func _scan(dir: String, re: RegEx, out: Array[String]) -> void:
	var da := DirAccess.open("res://" + dir)
	if da == null:
		return
	for fn in da.get_files():
		if fn.get_extension() in ["gd", "tscn", "json", "tres"]:
			for m in re.search_all(FileAccess.get_file_as_string("res://%s/%s" % [dir, fn])):
				var s := m.get_string()
				for cut in [")", ",", "{"]:
					var i := s.find(cut)
					if i >= 0:
						s = s.substr(0, i)
				out.append(s)
	for sd in da.get_directories():
		if not sd.begins_with("."):
			_scan(dir + "/" + sd, re, out)
