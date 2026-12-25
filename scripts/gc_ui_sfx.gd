class_name GcUiSfx
extends Node


const CONFIRM_PATH := "res://sound/swbf2_ui_sfx_wav/ui_planetzoom.wav"
const CANCEL_PATH := "res://sound/swbf2_ui_sfx_wav/ui_menuBack.wav"
const MOVE_PATH := "res://sound/swbf2_ui_sfx_wav/ui_menuMove.wav"

const VOLUME_SCALE := 0.6

var _confirm: AudioStreamPlayer
var _cancel: AudioStreamPlayer
var _move: AudioStreamPlayer


func _ready() -> void:
	_confirm = _make_player(CONFIRM_PATH)
	_cancel = _make_player(CANCEL_PATH)
	_move = _make_player(MOVE_PATH)


func _make_player(path: String) -> AudioStreamPlayer:
	var stream: AudioStream = load(path)
	var p := AudioStreamPlayer.new()
	if stream == null:
		push_warning("GcUiSfx: %s missing — that cue stays silent" % path)
	else:
		p.stream = stream
	p.bus = "Master"
	p.volume_db = linear_to_db(VOLUME_SCALE)
	add_child(p)
	return p


func _play(p: AudioStreamPlayer) -> void:
	if p.stream != null:
		p.play()


func confirm() -> void:
	_play(_confirm)


func cancel() -> void:
	_play(_cancel)


func move() -> void:
	_play(_move)
