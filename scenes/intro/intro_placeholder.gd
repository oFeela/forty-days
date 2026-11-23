extends "res://scenes/shared/placeholder_screen.gd"

signal begin_requested


func _ready() -> void:
	%BeginButton.grab_focus()


func _on_begin_pressed() -> void:
	begin_requested.emit()
