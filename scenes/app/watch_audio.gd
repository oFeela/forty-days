extends Node

signal caption_changed

const AMBIENCE_PATH := "res://assets/audio/amb01_timber_wind.ogg"
const MUSIC_PATH := "res://assets/audio/mus01_lamplight.ogg"
const WATCH_MUSIC_ATTENUATION_DB := 4.0
const MUSIC_MIX_FADE_SECONDS := 0.8

const STREAM_PATHS := {
	"SFX01": "res://assets/audio/effects/sfx01_key_turn.wav",
	"SFX02": "res://assets/audio/effects/sfx02_two_knocks.wav",
	"SFX03": "res://assets/audio/effects/sfx03_blanket_shift.wav",
	"SFX04": "res://assets/audio/effects/sfx04_passing_cart.wav",
	"SFX05": "res://assets/audio/effects/sfx05_paper_shift.wav",
	"SFX06": "res://assets/audio/effects/sfx06_door_bolt.wav",
	"SFX07": "res://assets/audio/effects/sfx07_distant_bell.wav",
	"SFX08": "res://assets/audio/effects/sfx08_door_touch.wav",
	"SFX09": "res://assets/audio/effects/sfx09_turn_passage.wav",
}

const TURN_PASSAGE := {"audio_id": "SFX09"}

var caption := ""
var _turn_id := ""
var _scheduled: Dictionary = {}
var _pending: Array[Dictionary] = []
var _title_music_db: float
var _music_mix: Tween

@onready var effects: AudioStreamPlayer = $Effects
@onready var feedback: AudioStreamPlayer = $Feedback
@onready var ambience: AudioStreamPlayer = $Ambience
@onready var music: AudioStreamPlayer = $Music
@onready var _cue_timer: Timer = $CueTimer


func _ready() -> void:
	_title_music_db = music.volume_db
	if ResourceLoader.exists(MUSIC_PATH):
		var stream := load(MUSIC_PATH) as AudioStream
		if stream != null:
			music.stream = stream
			music.play()


func start_watch(snapshot: Dictionary) -> void:
	_clear_watch()
	_fade_music_to(_title_music_db - WATCH_MUSIC_ATTENUATION_DB)
	if ResourceLoader.exists(AMBIENCE_PATH):
		var stream := load(AMBIENCE_PATH) as AudioStream
		if stream != null:
			ambience.stream = stream
			ambience.play()
	if snapshot.phase == RunState.Phase.ENCOUNTER:
		enter_turn(snapshot)


func stop_watch() -> void:
	_clear_watch()
	_fade_music_to(_title_music_db)


func stop_all() -> void:
	_clear_watch()
	if _music_mix:
		_music_mix.kill()
	music.stop()


func _clear_watch() -> void:
	ambience.stop()
	_turn_id = ""
	_scheduled.clear()
	_clear_cues()


func _fade_music_to(target_db: float) -> void:
	if _music_mix:
		_music_mix.kill()
	if is_equal_approx(music.volume_db, target_db):
		return
	_music_mix = create_tween()
	_music_mix.tween_property(music, "volume_db", target_db, MUSIC_MIX_FADE_SECONDS)


func enter_turn(snapshot: Dictionary, play_passage := false) -> void:
	if snapshot.turn.id == _turn_id:
		return
	_clear_cues()
	_turn_id = snapshot.turn.id
	if play_passage:
		_queue_cue(_turn_id + ".passage", TURN_PASSAGE)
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


func leave_turn(next_turn_id: String) -> void:
	_clear_cues()
	_queue_cue(next_turn_id + ".passage", TURN_PASSAGE)


func touch_door(turn_id: String) -> void:
	_play_feedback(turn_id + ".door", "SFX08")


func open_ledger(snapshot: Dictionary) -> void:
	if snapshot.phase == RunState.Phase.ENCOUNTER and _scheduled.has(snapshot.encounter.id + ".paper"):
		return
	_play_feedback(snapshot.turn.id + ".ledger", "SFX05")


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


func play_street_sound(sound_id: String) -> void:
	if has_effect(sound_id):
		var stream := load(STREAM_PATHS[sound_id]) as AudioStream
		if stream != null:
			feedback.stream = stream
			feedback.play()


func mourning_cue(person_id: String, death: bool, turn_id: String) -> void:
	var key := person_id + (".death" if death else ".critical." + turn_id)
	_queue_cue(key, {"audio_id": "SFX07", "caption": "[A single bell sounds across the parish.]"})


func _play_feedback(key: String, id: String) -> void:
	# Keep input feedback immediate and leave story audio and its caption intact.
	if _scheduled.has(key) or effects.playing or feedback.playing or not has_effect(id):
		return
	var stream := load(STREAM_PATHS[id]) as AudioStream
	if stream == null:
		return
	_scheduled[key] = true
	feedback.stream = stream
	feedback.play()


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
		var stream := load(STREAM_PATHS[sound_id]) as AudioStream
		if stream != null:
			feedback.stop()
			effects.stream = stream
			match sound_id:
				"SFX07":
					effects.volume_db = -15.0
				"SFX09":
					effects.volume_db = -17.0
				_:
					effects.volume_db = -8.0
			effects.play()
			duration = stream.get_length()
	var text: String = cue.get("caption", "")
	_set_caption(text)
	if not text.is_empty():
		duration = maxf(duration, maxf(2.35, 0.55 + text.length() / 17.0))
	_cue_timer.start(duration)


func _clear_cues() -> void:
	_pending.clear()
	_cue_timer.stop()
	effects.stop()
	feedback.stop()
	_set_caption("")


func _set_caption(text: String) -> void:
	if caption != text:
		caption = text
		caption_changed.emit()
