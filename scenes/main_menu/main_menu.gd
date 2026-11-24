extends Control

signal start_requested
signal settings_requested
signal credits_requested
signal quit_requested

const BACKGROUND_PATH := "res://assets/backgrounds/bg02_marked_door.png"

@onready var start_button: Button = %StartButton
@onready var settings_button: Button = %SettingsButton
@onready var menu_layout: MarginContainer = $Layout


func _ready() -> void:
	if ResourceLoader.exists(BACKGROUND_PATH):
		$Background.texture = load(BACKGROUND_PATH) as Texture2D
		$ExteriorFallback.hide()
	start_button.grab_focus()


func _on_start_pressed() -> void:
	start_requested.emit()


func _on_settings_pressed() -> void:
	settings_requested.emit()


func set_settings_open(is_open: bool) -> void:
	menu_layout.visible = not is_open
	if not is_open:
		settings_button.grab_focus()


func _on_credits_pressed() -> void:
	credits_requested.emit()


func _on_quit_pressed() -> void:
	quit_requested.emit()
