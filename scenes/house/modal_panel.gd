extends Control

const GAME_THEME := preload("res://assets/ui/ui01_forty_days_theme.tres")
const READING_SCROLL := preload("res://scenes/shared/reading_scroll.gd")

var initial_focus: Control


func build(title: String, body: Control, actions: Dictionary, reading_height := 0,
		background_dismiss := Callable()) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = GAME_THEME
	mouse_filter = Control.MOUSE_FILTER_STOP
	var scrim := ColorRect.new()
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.038, 0.051, 0.074, 0.66)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)
	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = 24.0
	center.offset_top = 24.0
	center.offset_right = -24.0
	center.offset_bottom = -24.0
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size.x = 600
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override(&"separation", 12)
	panel.add_child(content)
	content.add_child(label(title, &"ModalHeading"))
	if background_dismiss.is_valid():
		panel.mouse_filter = Control.MOUSE_FILTER_PASS
		content.mouse_filter = Control.MOUSE_FILTER_PASS
		gui_input.connect(_dismiss_on_click.bind(background_dismiss))

	var order: Array[Control] = []
	if reading_height > 0:
		var scroll := READING_SCROLL.new()
		scroll.custom_minimum_size.y = reading_height
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.focus_mode = Control.FOCUS_ALL
		scroll.accessibility_name = title
		scroll.custom_minimum_size.x = 530
		scroll.add_theme_stylebox_override(&"focus", GAME_THEME.get_stylebox(&"focus", &"Button"))
		content.add_child(scroll)
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(body)
		order.append(scroll)
	elif body != null:
		content.add_child(body)

	for caption: String in actions:
		var button := Button.new()
		button.text = caption
		button.custom_minimum_size.y = 44
		button.pressed.connect(actions[caption])
		content.add_child(button)
		order.append(button)

	for i in range(order.size()):
		order[i].focus_next = order[i].get_path_to(order[(i + 1) % order.size()])
		order[i].focus_previous = order[i].get_path_to(order[i - 1])
	initial_focus = order[0]


func _dismiss_on_click(event: InputEvent, dismiss: Callable) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		accept_event()
		dismiss.call()


static func label(copy: String, variation := &"Label") -> Label:
	var result := Label.new()
	result.text = copy
	result.theme_type_variation = variation
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result
