extends Node

signal motion_changed(reduced: bool)
signal language_changed(language: String)

# Keep the existing values for saved settings, including COMPLETE for players who skipped the tips.
enum TutorialStep { ROOM, LEDGER, RATIONS, COMPLETE, SCAVENGING, CITY_MAP, NIGHT_RUN }

const SAVE_PATH := "user://settings.cfg"
const DEFAULT_EFFECTS := 70
const DEFAULT_AMBIENCE := 45
const LANGUAGE_SIMPLE := "simple"
const LANGUAGE_OLD := "old"
const GAME_THEME := preload("res://assets/ui/ui01_forty_days_theme.tres")

var effects_volume := DEFAULT_EFFECTS
var ambience_volume := DEFAULT_AMBIENCE
var large_text := false
var reduce_motion := false
var fullscreen := false
var language := LANGUAGE_OLD
var tutorial_step := TutorialStep.ROOM


func _ready() -> void:
	var config := ConfigFile.new()
	var result := config.load(SAVE_PATH)
	if result == OK:
		effects_volume = _read_volume(config, "effects", DEFAULT_EFFECTS)
		ambience_volume = _read_volume(config, "ambience", DEFAULT_AMBIENCE)
		large_text = _read_toggle(config, "accessibility", "large_text")
		reduce_motion = _read_toggle(config, "accessibility", "reduce_motion")
		language = _read_language(config)
		fullscreen = _read_toggle(config, "display", "fullscreen")
		var saved_step: Variant = config.get_value("tutorial", "step", TutorialStep.ROOM)
		if saved_step is int and saved_step in TutorialStep.values():
			tutorial_step = saved_step
	elif result != ERR_FILE_NOT_FOUND:
		push_warning("Could not load settings: %s" % error_string(result))
	_apply_audio()
	_apply_text_size()
	_apply_fullscreen()


func update(effects: int, ambience: int, use_large_text: bool, use_reduce_motion: bool,
		use_fullscreen: bool, use_language: String = language) -> Error:
	var text_changed := large_text != use_large_text
	var reduce_motion_changed := reduce_motion != use_reduce_motion
	var fullscreen_changed := fullscreen != use_fullscreen
	var normalized_language := LANGUAGE_SIMPLE if use_language == LANGUAGE_SIMPLE else LANGUAGE_OLD
	var lang_changed := language != normalized_language
	effects_volume = clampi(effects, 0, 100)
	ambience_volume = clampi(ambience, 0, 100)
	large_text = use_large_text
	reduce_motion = use_reduce_motion
	fullscreen = use_fullscreen
	language = normalized_language
	_apply_audio()
	if text_changed:
		_apply_text_size()
	if reduce_motion_changed:
		motion_changed.emit(reduce_motion)
	if fullscreen_changed:
		_apply_fullscreen()
	if lang_changed:
		language_changed.emit(language)
	return _save()


func reset_to_defaults() -> Error:
	return update(DEFAULT_EFFECTS, DEFAULT_AMBIENCE, false, false, false, LANGUAGE_OLD)


func advance_tutorial(next_step: TutorialStep) -> void:
	tutorial_step = next_step
	var result := _save()
	if result != OK:
		push_warning("Could not save tutorial progress: %s" % error_string(result))


func _save() -> Error:
	var config := ConfigFile.new()
	config.set_value("audio", "effects", effects_volume)
	config.set_value("audio", "ambience", ambience_volume)
	config.set_value("accessibility", "large_text", large_text)
	config.set_value("accessibility", "reduce_motion", reduce_motion)
	config.set_value("accessibility", "language", language)
	config.set_value("display", "fullscreen", fullscreen)
	config.set_value("tutorial", "step", tutorial_step)
	var result := config.save(SAVE_PATH + ".tmp")
	if result != OK:
		return result
	return DirAccess.rename_absolute(SAVE_PATH + ".tmp", SAVE_PATH)


func _read_volume(config: ConfigFile, key: String, fallback: int) -> int:
	var value: Variant = config.get_value("audio", key, fallback)
	if value is int:
		return clampi(value, 0, 100)
	return fallback


func _read_toggle(config: ConfigFile, section: String, key: String) -> bool:
	var value: Variant = config.get_value(section, key, false)
	return value is bool and value


func _read_language(config: ConfigFile) -> String:
	var value: Variant = config.get_value("accessibility", "language", LANGUAGE_OLD)
	return LANGUAGE_SIMPLE if value is String and value == LANGUAGE_SIMPLE else LANGUAGE_OLD


func _apply_audio() -> void:
	_apply_volume(&"Effects", effects_volume)
	_apply_volume(&"Ambience", ambience_volume)


func _apply_volume(bus: StringName, percent: int) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index == -1:
		return
	var muted := percent == 0
	AudioServer.set_bus_mute(index, muted)
	if not muted:
		AudioServer.set_bus_volume_linear(index, percent / 100.0)


func _apply_text_size() -> void:
	var size := 27 if large_text else 22
	GAME_THEME.set_default_font_size(size)
	for type in [&"Label", &"Button", &"CheckBox", &"PaperButton", &"RationCheck"]:
		GAME_THEME.set_font_size(&"font_size", type, size)
	GAME_THEME.set_type_variation(&"Caption", &"Label")
	GAME_THEME.set_type_variation(&"PaperCaption", &"PaperLabel")
	for type in [&"Caption", &"PaperCaption", &"StationLabel", &"NextBadge", &"NeedsHelpBadge",
			&"SpeakerName", &"ModalSubheading"]:
		GAME_THEME.set_font_size(&"font_size", type, 22 if large_text else 18)
	GAME_THEME.set_font_size(&"font_size", &"NightHeading", 46 if large_text else 42)
	GAME_THEME.set_font_size(&"font_size", &"CityObservation", 29 if large_text else 25)
	GAME_THEME.set_font_size(&"font_size", &"OpeningText", 32 if large_text else 28)


func _apply_fullscreen() -> void:
	var mode := Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
	var window := get_window()
	if window.mode != mode:
		window.mode = mode
