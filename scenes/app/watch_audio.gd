extends Node

signal caption_changed

const AMBIENCE_PATH := "res://assets/audio/amb01_timber_wind.ogg"
const MUSIC_PATH := "res://assets/audio/mus01_low_drone.ogg"

const STREAM_PATHS := {
	"SFX01": "res://assets/audio/effects/sfx01_key_turn.wav",
	"SFX02": "res://assets/audio/effects/sfx02_two_knocks.wav",
	"SFX03": "res://assets/audio/effects/sfx03_blanket_shift.wav",
	"SFX04": "res://assets/audio/effects/sfx04_passing_cart.wav",
	"SFX05": "res://assets/audio/effects/sfx05_paper_shift.wav",
	"SFX06": "res://assets/audio/effects/sfx06_door_bolt.wav",
	"SFX07": "res://assets/audio/effects/sfx07_distant_bell.wav",
}

var caption := ""
var _turn_id := ""
var _scheduled: Dictionary = {}
var _pending: Array[Dictionary] = []

@onready var effects: AudioStreamPlayer = $Effects
@onready var ambience: AudioStreamPlayer = $Ambience
@onready var music: AudioStreamPlayer = $Music
@onready var _cue_timer: Timer = $CueTimer


func start_watch(snapshot: Dictionary) -> void:
	stop_watch()
	if ResourceLoader.exists(AMBIENCE_PATH):
		ambience.stream = load(AMBIENCE_PATH) as AudioStream
		ambience.play()
	if ResourceLoader.exists(MUSIC_PATH):
		music.stream = load(MUSIC_PATH) as AudioStream
		music.play()
	if snapshot.phase == RunState.Phase.ENCOUNTER:
		enter_turn(snapshot)


func stop_watch() -> void:
	ambience.stop()
	music.stop()
	_turn_id = ""
	_scheduled.clear()
	_clear_cues()


func enter_turn(snapshot: Dictionary) -> void:
	if snapshot.turn.id == _turn_id:
		return
	_clear_cues()
	_turn_id = snapshot.turn.id
	for entry: Dictionary in snapshot.entry_events:
		_queue_cue(entry.source_id, entry.get("cue", {}))
	var room_cue: Dictionary = snapshot.turn.get("room_cue", {})
	if has_effect(room_cue.get("audio_id", "")):
		_queue_cue(snapshot.turn.id + ".room", room_cue)
	var encounter: Dictionary = snapshot.encounter
	var cue: Dictionary = encounter.get("cue", {})
	if cue.has("audio_caption"):
		# The ambient call begins the encounter. The page sound belongs to the ledger.
		_queue_cue(encounter.id, {"caption": cue.caption})
	else:
		_queue_cue(encounter.id, cue)


func leave_turn() -> void:
	_clear_cues()


func read_encounter(encounter: Dictionary) -> bool:
	var cue: Dictionary = encounter.get("cue", {})
	if cue.has("audio_caption") and has_effect(cue.get("audio_id", "")):
		_queue_cue(encounter.id + ".paper", {"audio_id": cue.audio_id})
		return true
	return false


func has_effect(id: String) -> bool:
	return STREAM_PATHS.has(id) and ResourceLoader.exists(STREAM_PATHS[id])


func show_ending(result: Dictionary, clearance: Dictionary) -> void:
	if _scheduled.has(result.id):
		return
	_clear_cues()
	_queue_cue(result.id, clearance)


func _queue_cue(key: String, cue: Dictionary) -> void:
	if cue.is_empty() or _scheduled.has(key):
		return
	_scheduled[key] = true
	_pending.append(cue)
	if _cue_timer.is_stopped():
		_play_next()


func _play_next() -> void:
	effects.stop()
	if _pending.is_empty():
		_set_caption("")
		return
	var cue: Dictionary = _pending.pop_front()
	var sound_id: String = cue.get("audio_id", "")
	var duration := 0.05
	if has_effect(sound_id):
		effects.stream = load(STREAM_PATHS[sound_id]) as AudioStream
		effects.volume_db = -15.0 if sound_id == "SFX07" else -8.0
		effects.play()
		duration = effects.stream.get_length()
	var text: String = cue.get("caption", "")
	_set_caption(text)
	if not text.is_empty():
		duration = maxf(duration, maxf(2.35, 0.55 + text.length() / 17.0))
	_cue_timer.start(duration)


func _clear_cues() -> void:
	_pending.clear()
	_cue_timer.stop()
	effects.stop()
	_set_caption("")


func _set_caption(text: String) -> void:
	if caption != text:
		caption = text
		caption_changed.emit()
