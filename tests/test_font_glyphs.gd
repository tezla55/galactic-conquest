extends TestCase


const DIRS := ["res://scripts", "res://ui", "res://bridge", "res://core"]


func _has(font: FontFile, cp: int) -> bool:
	if font.has_char(cp):
		return true
	for fb: Font in font.fallbacks:
		if fb.has_char(cp):
			return true
	return false


func test_known_symbols_are_covered_by_every_ui_font() -> void:
	var cps: Array[int] = [0x2190, 0x2192, 0x25B4, 0x25BE, 0xB7, 0x2014, 0x2026, 0x2013]
	for f: FontFile in [Tokens.FONT_HEAVY, Tokens.FONT_BOLD, Tokens.FONT_MEDIUM,
			Tokens.FONT_BOOK, Tokens.FONT_LIGHT, Tokens.FONT_TRAJAN]:
		for cp in cps:
			check(_has(f, cp), "%s draws U+%04X" % [f.resource_path.get_file(), cp])


func test_every_non_ascii_char_in_ui_strings_is_covered() -> void:
	var chars: Dictionary = {}
	for d in DIRS:
		_scan(d, chars)
	for c: String in chars:
		check(_has(Tokens.FONT_BOLD, c.unicode_at(0)) and _has(Tokens.FONT_BOOK, c.unicode_at(0)),
				"U+%04X %s is in the font chain" % [c.unicode_at(0), c])


func _scan(dir: String, chars: Dictionary) -> void:
	var da := DirAccess.open(dir)
	if da == null:
		return
	for sub in da.get_directories():
		_scan(dir + "/" + sub, chars)
	for fn in da.get_files():
		if not fn.ends_with(".gd"):
			continue
		var fa := FileAccess.open(dir + "/" + fn, FileAccess.READ)
		if fa == null:
			continue
		for line in fa.get_as_text().split("\n"):
			if line.strip_edges().begins_with("#"):
				continue
			var in_str := false
			var i := 0
			while i < line.length():
				var ch := line[i]
				if ch == "\\" and in_str:
					i += 2
					continue
				if ch == "\"":
					in_str = not in_str
				elif in_str and ch.unicode_at(0) > 127:
					chars[ch] = true
				i += 1
