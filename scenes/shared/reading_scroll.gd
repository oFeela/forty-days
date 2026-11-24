extends ScrollContainer


func _gui_input(event: InputEvent) -> void:
	var step := 0
	if event.is_action_pressed("ui_page_down", true):
		step = roundi(size.y)
	elif event.is_action_pressed("ui_page_up", true):
		step = -roundi(size.y)
	elif event.is_action_pressed("ui_down", true):
		step = 32
	elif event.is_action_pressed("ui_up", true):
		step = -32
	if step != 0:
		scroll_vertical += step
		accept_event()
