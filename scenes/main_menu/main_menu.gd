extends Control

const INTRO_SCENE := "res://scenes/intro/intro_placeholder.tscn"
const SETTINGS_SCENE := "res://scenes/settings/settings_placeholder.tscn"
const CREDITS_SCENE := "res://scenes/credits/credits_placeholder.tscn"

@onready var start_button: Button = %StartButton


func _ready() -> void:
	start_button.grab_focus()


func _on_start_pressed() -> void:
	get_tree().change_scene_to_file(INTRO_SCENE)


func _on_settings_pressed() -> void:
	get_tree().change_scene_to_file(SETTINGS_SCENE)


func _on_credits_pressed() -> void:
	get_tree().change_scene_to_file(CREDITS_SCENE)


func _on_quit_pressed() -> void:
	get_tree().quit()
