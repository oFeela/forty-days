extends Control

const INTRO_SCENE := "res://scenes/intro/intro_placeholder.tscn"
const SETTINGS_SCENE := preload("res://scenes/settings/settings.tscn")
const CREDITS_SCENE := "res://scenes/credits/credits_placeholder.tscn"

@onready var start_button: Button = %StartButton
@onready var settings_button: Button = %SettingsButton
@onready var menu_layout: MarginContainer = $Layout


func _ready() -> void:
	start_button.grab_focus()


func _on_start_pressed() -> void:
	get_tree().change_scene_to_file(INTRO_SCENE)


func _on_settings_pressed() -> void:
	menu_layout.hide()
	var settings := SETTINGS_SCENE.instantiate()
	settings.back_requested.connect(_on_settings_closed.bind(settings))
	add_child(settings)


func _on_settings_closed(settings: Control) -> void:
	settings.hide()
	settings.queue_free()
	menu_layout.show()
	settings_button.grab_focus()


func _on_credits_pressed() -> void:
	get_tree().change_scene_to_file(CREDITS_SCENE)


func _on_quit_pressed() -> void:
	get_tree().quit()
