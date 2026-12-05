extends Control

signal back_requested

@onready var effects: HSlider = %Effects
@onready var ambience: HSlider = %Ambience
@onready var effects_percent: Label = %EffectsPercent
@onready var ambience_percent: Label = %AmbiencePercent
@onready var simple_english: Button = %SimpleEnglish
@onready var old_english: Button = %OldEnglish
@onready var large_text: CheckBox = %LargeText
@onready var reduce_motion: CheckBox = %ReduceMotion
@onready var fullscreen: CheckBox = %Fullscreen
@onready var reset_button: Button = %ResetButton
@onready var back_button: Button = %BackButton
@onready var save_status: Label = %SaveStatus


func _ready() -> void:
	var unchecked_icon := _hollow_box_icon()
	for toggle: CheckBox in [large_text, reduce_motion, fullscreen]:
		toggle.add_theme_icon_override(&"unchecked", unchecked_icon)
	_refresh()
	var focus_order: Array[Control] = [
		effects, ambience, old_english, simple_english,
		large_text, reduce_motion, fullscreen, reset_button, back_button,
	]
	for i in range(focus_order.size()):
		var control := focus_order[i]
		control.focus_next = control.get_path_to(focus_order[(i + 1) % focus_order.size()])
		control.focus_previous = control.get_path_to(focus_order[i - 1])
	effects.grab_focus()


static func _hollow_box_icon() -> ImageTexture:
	var size := 16
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.11, 0.10, 0.13, 1.0))
	var border := Color(0.82, 0.75, 0.67, 1.0)
	for x in range(size):
		for b in range(2):
			image.set_pixel(x, b, border)
			image.set_pixel(x, size - 1 - b, border)
			image.set_pixel(b, x, border)
			image.set_pixel(size - 1 - b, x, border)
	return ImageTexture.create_from_image(image)


func _refresh() -> void:
	effects.set_value_no_signal(UserSettings.effects_volume)
	ambience.set_value_no_signal(UserSettings.ambience_volume)
	simple_english.set_pressed_no_signal(UserSettings.language == UserSettings.LANGUAGE_SIMPLE)
	old_english.set_pressed_no_signal(UserSettings.language == UserSettings.LANGUAGE_OLD)
	large_text.set_pressed_no_signal(UserSettings.large_text)
	reduce_motion.set_pressed_no_signal(UserSettings.reduce_motion)
	fullscreen.set_pressed_no_signal(UserSettings.fullscreen)
	effects_percent.text = "%d%%" % UserSettings.effects_volume
	ambience_percent.text = "%d%%" % UserSettings.ambience_volume


func _on_language_selected(selected: String) -> void:
	var result := UserSettings.update(
		roundi(effects.value), roundi(ambience.value),
		large_text.button_pressed, reduce_motion.button_pressed, fullscreen.button_pressed, selected
	)
	_refresh()
	save_status.visible = result != OK


func _on_setting_changed(_value: Variant) -> void:
	var result := UserSettings.update(
		roundi(effects.value), roundi(ambience.value),
		large_text.button_pressed, reduce_motion.button_pressed, fullscreen.button_pressed, UserSettings.language
	)
	_refresh()
	save_status.visible = result != OK


func _on_reset_pressed() -> void:
	var result := UserSettings.reset_to_defaults()
	_refresh()
	save_status.visible = result != OK


func _on_back_pressed() -> void:
	back_requested.emit()
