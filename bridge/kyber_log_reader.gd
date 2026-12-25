class_name KyberLogReader
extends RefCounted


const KEEP: Array[String] = [
	"[gc_result]",
	"[Server] Loading level",
	"[Server] Server level loaded",
	"[Server] Game ended",
	"[Server] Level loaded",
	"[Plugin]",
	"[RPC]",
	"[Console]",
	"Outro_Team",
	"VictoryDeclarationTeam",
	"In_StartGameMode",
	"/Venator",
	"/Dreadnought",
	"/Providence",
	"/MC85",
	"/FOSD",
	"BXL Ground Phase Restart Triggered",
	"BXL Capital Ship Disabled AP Randomness Functions",
]

static func keeps(line: String) -> bool:
	for needle in KEEP:
		if line.contains(needle):
			return true
	return false


const FIRST_READ_TAIL := 262144


static func first_offset(length: int) -> int:
	return maxi(0, length - FIRST_READ_TAIL)


var _offset: int = 0
var _path: String = ""


static func log_path() -> String:
	if OS.get_name() != "Windows":
		return ""
	var appdata := OS.get_environment("APPDATA")
	if appdata.is_empty():
		return ""
	var day := Time.get_date_string_from_system()
	return appdata.replace("\\", "/").path_join(
		"ArmchairDevelopers/Kyber/Logs/kyber_%s.log" % day
	)


func poll() -> Array[String]:
	var path := log_path()
	if path.is_empty() or not FileAccess.file_exists(path):
		return []
	var fresh := path != _path
	if fresh:
		_path = path
		_offset = 0

	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return []
	var length := f.get_length()
	if fresh:
		_offset = first_offset(length)
		f.seek(_offset)
		if _offset > 0:
			f.get_line()
			_offset = f.get_position()
	if length < _offset:
		_offset = 0
	f.seek(_offset)

	var out: Array[String] = []
	while f.get_position() < length:
		var line := f.get_line()
		if KyberLogReader.keeps(line):
			out.append(line.strip_edges())
	_offset = f.get_position()
	f.close()
	return out
