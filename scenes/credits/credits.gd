extends Control

signal back_requested

const MODAL_PANEL := preload("res://scenes/house/modal_panel.gd")

var _link_list := PackedStringArray()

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
		var attribution: String = source.author
		if not source.date.is_empty():
			attribution += " · " + source.date
		_add_card("%s · %s" % [source.id, source.title], attribution, source.urls)
	_entries.add_child(MODAL_PANEL.label("Game credits"))
	for credit: Dictionary in content.credits:
		_add_card(credit.title, credit.text, credit.get("urls", []))
	var order: Array[Control] = [_reading, _back, _copy]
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
		var link := RichTextLabel.new()
		link.fit_content = true
		link.scroll_active = false
		link.selection_enabled = true
		link.focus_mode = Control.FOCUS_CLICK
		link.add_theme_color_override(&"default_color", Color("#f0bc75"))
		link.add_theme_font_override(&"normal_font", get_theme_font(&"font", &"Label"))
		link.add_theme_font_size_override(&"normal_font_size", get_theme_font_size(&"font_size", &"Caption"))
		link.push_meta(url)
		link.add_text(url)
		link.pop()
		link.meta_clicked.connect(_open_link)
		card.add_child(link)
	if not urls.is_empty():
		_link_list.append("%s\n%s" % [title, "\n".join(urls)])


func _open_link(url: Variant) -> void:
	OS.shell_open(str(url))


func _on_copy_links_pressed() -> void:
	DisplayServer.clipboard_set("\n\n".join(_link_list))
	%Status.show()


func _on_back_pressed() -> void:
	back_requested.emit()
