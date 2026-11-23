extends Control

signal back_requested

@onready var effects: HSlider = %Effects
@onready var ambience: HSlider = %Ambience
@onready var effects_percent: Label = %EffectsPercent
@onready var ambience_percent: Label = %AmbiencePercent
@onready var large_text: CheckBox = %LargeText
@onready var reduce_motion: CheckBox = %ReduceMotion
@onready var fullscreen: CheckBox = %Fullscreen
@onready var reset_button: Button = %ResetButton
@onready var back_button: Button = %BackButton
@onready var save_status: Label = %SaveStatus


func _ready() -> void:
	_refresh()
	var focus_order: Array[Control] = [
		effects, ambience, large_text, reduce_motion, fullscreen, reset_button, back_button,
	]
	for i in range(focus_order.size()):
		var control := focus_order[i]
		control.focus_next = control.get_path_to(focus_order[(i + 1) % focus_order.size()])
		control.focus_previous = control.get_path_to(focus_order[i - 1])
	effects.grab_focus()


func _refresh() -> void:
	effects.set_value_no_signal(UserSettings.effects_volume)
	ambience.set_value_no_signal(UserSettings.ambience_volume)
	large_text.set_pressed_no_signal(UserSettings.large_text)
	reduce_motion.set_pressed_no_signal(UserSettings.reduce_motion)
	fullscreen.set_pressed_no_signal(UserSettings.fullscreen)
	effects_percent.text = "%d%%" % UserSettings.effects_volume
	ambience_percent.text = "%d%%" % UserSettings.ambience_volume


func _on_setting_changed(_value: Variant) -> void:
	var result := UserSettings.update(
		roundi(effects.value), roundi(ambience.value),
		large_text.button_pressed, reduce_motion.button_pressed, fullscreen.button_pressed
	)
	_refresh()
	save_status.visible = result != OK


func _on_reset_pressed() -> void:
	var result := UserSettings.reset_to_defaults()
	_refresh()
	save_status.visible = result != OK


func _on_back_pressed() -> void:
	back_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()
