extends Control

const MAIN_MENU_SCENE := "res://scenes/main_menu/main_menu.tscn"

@onready var back_button: Button = %BackButton


func _ready() -> void:
	back_button.grab_focus()


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()
