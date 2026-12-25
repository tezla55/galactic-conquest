class_name KyberEaId
extends RefCounted


const _MARKER := "] [Server] "
const _SUFFIX := ") successfully authenticated"


static func find_own_identity(path: String = "") -> Dictionary:
	var log_path := path if path != "" else KyberLogReader.log_path()
	if log_path.is_empty() or not FileAccess.file_exists(log_path):
		return {"ok": false}
	var f := FileAccess.open(log_path, FileAccess.READ)
	if f == null:
		return {"ok": false}
	var best := {"ok": false}
	while not f.eof_reached():
		var line := f.get_line()
		var parsed := _parse_line(line)
		if bool(parsed.get("ok", false)):
			best = parsed
	f.close()
	return best


static func find_identities_since(path: String, offset: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if path.is_empty() or not FileAccess.file_exists(path):
		return out
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	if offset > 0 and offset <= f.get_length():
		f.seek(offset)
	var seen_ids := {}
	while not f.eof_reached():
		var parsed := _parse_line(f.get_line())
		if bool(parsed.get("ok", false)):
			var pid: int = parsed["player_id"]
			if not seen_ids.has(pid):
				seen_ids[pid] = true
				out.append(parsed)
	f.close()
	return out


static func current_log_length(path: String = "") -> int:
	var log_path := path if path != "" else KyberLogReader.log_path()
	if log_path.is_empty() or not FileAccess.file_exists(log_path):
		return 0
	var f := FileAccess.open(log_path, FileAccess.READ)
	if f == null:
		return 0
	var length := f.get_length()
	f.close()
	return length


static func _parse_line(line: String) -> Dictionary:
	if not line.ends_with(_SUFFIX):
		return {"ok": false}
	var marker := line.find(_MARKER)
	if marker == -1:
		return {"ok": false}
	var rest := line.substr(marker + _MARKER.length())
	var paren := rest.find(" (")
	if paren == -1:
		return {"ok": false}
	var name := rest.substr(0, paren)
	var id_start := paren + 2
	var id_len := rest.length() - id_start - _SUFFIX.length()
	if id_len <= 0:
		return {"ok": false}
	var id_str := rest.substr(id_start, id_len)
	if name.is_empty() or not id_str.is_valid_int():
		return {"ok": false}
	return {"ok": true, "name": name, "player_id": int(id_str)}
