class_name GcLog
extends RefCounted


const MAX_ENTRIES := 500
const LOG_DIR := "user://logs"
const LOG_PATH := LOG_DIR + "/gc.log"
const MAX_FILE_BYTES := 2 * 1024 * 1024

static var _entries: Array[Dictionary] = []
static var _file_logging := false


static func enable_file_logging() -> void:
	if _file_logging:
		return
	DirAccess.make_dir_recursive_absolute(LOG_DIR)
	var existing := FileAccess.open(LOG_PATH, FileAccess.READ)
	if existing != null:
		var size := existing.get_length()
		existing.close()
		if size > MAX_FILE_BYTES:
			DirAccess.remove_absolute(LOG_PATH)
	_file_logging = true
	note("gc", "session started")


static func log_path() -> String:
	return LOG_PATH


static func note(tag: String, text: String) -> void:
	var stamp := Time.get_time_string_from_system()
	_entries.append({
		"time": stamp,
		"tag": tag,
		"text": text,
	})
	if _entries.size() > MAX_ENTRIES:
		_entries = _entries.slice(_entries.size() - MAX_ENTRIES)
	if _file_logging:
		_append_to_file("%s  [%s]  %s" % [Time.get_datetime_string_from_system(), tag, text])


static func _append_to_file(line: String) -> void:
	var f := FileAccess.open(LOG_PATH, FileAccess.READ_WRITE)
	if f == null:
		f = FileAccess.open(LOG_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line(line)
	f.close()


static func entries() -> Array:
	return _entries


static func as_text() -> String:
	var lines := PackedStringArray()
	for e in _entries:
		lines.append("%s  [%s]  %s" % [e["time"], e["tag"], e["text"]])
	return "\n".join(lines)


static func clear() -> void:
	_entries.clear()
