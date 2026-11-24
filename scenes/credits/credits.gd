extends Control

signal back_requested

const MODAL_PANEL := preload("res://scenes/house/modal_panel.gd")

var _link_list := PackedStringArray()
var _link_buttons: Array[Button] = []

@onready var _reading: ScrollContainer = %Reading
@onready var _entries: VBoxContainer = %Entries
@onready var _back: Button = %Back
@onready var _copy: Button = %CopyLinks


func present(content: Dictionary) -> void:
	var heading := $Panel/Content/Title as Label
	heading.add_theme_font_override(&"font", get_theme_font(&"font", &"LedgerHeading"))
	heading.add_theme_font_size_override(&"font_size", get_theme_font_size(&"font_size", &"LedgerHeading"))
	_reading.add_theme_stylebox_override(&"focus", get_theme_stylebox(&"focus", &"Button"))
	_entries.add_child(MODAL_PANEL.label("Historical sources"))
	for source: Dictionary in content.sources:
		var attribution: String = "%s · %s" % [source.author, source.date]
		_add_card("%s · %s" % [source.id, source.title], attribution, source.urls)
	_entries.add_child(MODAL_PANEL.label("Game credits"))
	for credit: Dictionary in content.credits:
		_add_card(credit.title, credit.text, credit.get("urls", []))
	var order: Array[Control] = [_reading, _back, _copy]
	order.append_array(_link_buttons)
	_reading.follow_focus = true
	for i in range(order.size()):
		order[i].focus_next = order[i].get_path_to(order[(i + 1) % order.size()])
		order[i].focus_previous = order[i].get_path_to(order[i - 1])
	_reading.grab_focus()


func _add_card(title: String, detail: String, urls: Array) -> void:
	var panel := PanelContainer.new()
	_entries.add_child(panel)
	var card := VBoxContainer.new()
	card.add_theme_constant_override(&"separation", 6)
	panel.add_child(card)
	var heading := MODAL_PANEL.label(title)
	heading.add_theme_font_override(&"font", get_theme_font(&"font", &"Button"))
	card.add_child(heading)
	card.add_child(MODAL_PANEL.label(detail))
	for url: String in urls:
		var link := Button.new()
		link.text = url
		link.alignment = HORIZONTAL_ALIGNMENT_LEFT
		link.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		link.custom_minimum_size.y = 44
		link.accessibility_name = "Open source %s" % url
		link.accessibility_description = "Press Ctrl+C to copy this link."
		link.gui_input.connect(_copy_focused_link.bind(url, link))
		link.pressed.connect(_open_link.bind(url))
		card.add_child(link)
		_link_buttons.append(link)
	if not urls.is_empty():
		_link_list.append("%s\n%s" % [title, "\n".join(urls)])


func _open_link(url: Variant) -> void:
	OS.shell_open(str(url))


func _copy_focused_link(event: InputEvent, url: String, link: Button) -> void:
	if event is InputEventKey and event.pressed and event.ctrl_pressed and event.keycode == KEY_C:
		DisplayServer.clipboard_set(url)
		%Status.text = "Link copied."
		%Status.show()
		link.accept_event()


func _on_copy_links_pressed() -> void:
	DisplayServer.clipboard_set("\n\n".join(_link_list))
	%Status.text = "Links copied."
	%Status.show()


func _on_back_pressed() -> void:
	back_requested.emit()
