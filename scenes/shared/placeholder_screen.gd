extends Control

signal back_requested

@onready var back_button: Button = %BackButton


func _ready() -> void:
	back_button.grab_focus()


func _on_back_pressed() -> void:
	back_requested.emit()
