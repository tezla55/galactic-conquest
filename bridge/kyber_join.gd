class_name KyberJoin
extends RefCounted

const SILENT_S := 180.0
const UNHEARD_S := 45.0
const NO_LAUNCH_S := 150.0
const DOWNLOAD_S := 900.0
const SETTLE_S := 10.0
const MAX_SENDS := 6
const LAUNCHED := "[launch] - Initiating game launch"
const MODULE_BUSY := "Updating kyber-module to version"
const MODULE_DONE := "Updated kyber-module to version"
const NEXUS_DONE := "[nexus_mods_service] - User validated"
const DOWNLOADING := "Enqueued download:"
const DROPPED := "shellNavigator context is null"
const INSTALLED := "\\Kyber\\Mods\\"
const INSTALLED_S := 60.0
const LOGIN := "Beginning login flow"
const IMAGE := "kyber_launcher.exe"
const RECEIVED := "Received protocol url: "
const READY := "[maxima_cubit] - Initialized"

var url := ""
var launcher := ""
var sends := 0
var finished := ""
var _mark := 0
var _sent_at := 0.0
var _ready_at := -1.0
var _heard_at := -1.0
var _opened_at := -1.0


static func log_path() -> String:
	return OS.get_environment("APPDATA").replace("\\", "/").path_join("ArmchairDevelopers/Kyber/Launcher/log.txt")


static func log_length(path: String) -> int:
	var file := FileAccess.open(path, FileAccess.READ)
	return 0 if file == null else file.get_length()


static func log_since(path: String, mark: int) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var length := file.get_length()
	var from := 0 if mark > length else mark
	file.seek(from)
	return file.get_buffer(length - from).get_string_from_utf8()


static func received(log_text: String, link: String) -> bool:
	return log_text.contains(RECEIVED + link)


static func ready(log_text: String) -> bool:
	return log_text.contains(READY)


static func create(link: String, launcher_path: String) -> KyberJoin:
	var join := KyberJoin.new()
	join.url = link
	join.launcher = launcher_path
	join._mark = log_length(log_path())
	return join


func step(log_text: String, game_running: bool, now: float) -> String:
	if not finished.is_empty():
		return "wait"
	if log_text.contains(LAUNCHED) or (sends > 0 and game_running):
		finished = "started"
		return "done"
	if sends == 0:
		return _first_send(log_text, game_running, now)
	var heard := log_text.rfind(RECEIVED + url)
	if heard >= 0:
		return _after_heard(log_text, log_text.substr(heard), now)
	if ready(log_text):
		if _ready_at < 0.0:
			_ready_at = now
		if now - _ready_at < UNHEARD_S:
			return "wait"
	elif log_text.contains(LOGIN) or now - _sent_at < SILENT_S:
		return "wait"
	return _sent("send", now)


func _first_send(log_text: String, game_running: bool, now: float) -> String:
	if game_running:
		return _sent("send", now)
	if _opened_at < 0.0:
		_opened_at = now
		return "open"
	if ready(log_text):
		if _ready_at < 0.0:
			_ready_at = now
		return _sent("send", now) if now - _ready_at >= SETTLE_S else "wait"
	if log_text.contains(LOGIN) or now - _opened_at < SILENT_S:
		return "wait"
	return _sent("send", now)


func _after_heard(log_text: String, after: String, now: float) -> String:
	if _heard_at < 0.0:
		_heard_at = now
		return "heard"
	if log_text.rfind(MODULE_BUSY) > log_text.rfind(MODULE_DONE):
		_heard_at = now
		return "wait"
	var interrupted := after.contains(MODULE_DONE) or after.contains(NEXUS_DONE) or log_text.substr(maxi(0, log_text.length() - after.length() - 200)).contains(DROPPED)
	var patience := SETTLE_S if interrupted else NO_LAUNCH_S
	if after.contains(DOWNLOADING):
		patience = INSTALLED_S if after.contains(INSTALLED) else DOWNLOAD_S
	if now - _heard_at < patience:
		return "wait"
	return _sent("resend", now)


func _sent(action: String, now: float) -> String:
	if sends >= MAX_SENDS:
		finished = "gave_up"
		return "give_up"
	sends += 1
	_sent_at = now
	_ready_at = -1.0
	_heard_at = -1.0
	return action


static func close_launcher() -> bool:
	if not KyberHost.running_images().contains(IMAGE):
		return true
	OS.execute("taskkill", ["/F", "/IM", IMAGE])
	for i in 20:
		OS.delay_msec(250)
		if not KyberHost.running_images().contains(IMAGE):
			return true
	return false


func tick(now: float) -> String:
	var game := KyberHost.running_images().contains(KyberHost.GAME_EXE)
	var action := step(log_since(log_path(), _mark), game, now)
	var args := PackedStringArray([url])
	if action == "open":
		if not close_launcher():
			_opened_at = -1.0
			return "stuck"
		_mark = log_length(log_path())
		args = PackedStringArray()
	elif action != "send" and action != "resend":
		return action
	if OS.create_process(launcher, args) <= 0:
		return "failed"
	return action
