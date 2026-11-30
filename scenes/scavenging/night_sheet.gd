extends ColorRect

const ENTRY := preload("res://scenes/ledger/watch_entry.gd")
const READING := preload("res://scenes/shared/reading_scroll.gd")
const RULE := Color("#897352")
const PAPER := Color("#e8d5b0")

var heading: Label
var dateline: Label
var spread: HBoxContainer
var selectors: VBoxContainer
var reading: ScrollContainer
var side: VBoxContainer
var footnote: VBoxContainer
var footer: HBoxContainer
var first_focus: Control


func build_sheet(title: String, date: String) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color("#352e27")
	var inset := MarginContainer.new()
	add_child(inset)
	inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "right"]:
		inset.add_theme_constant_override("margin_" + edge, 40)
	for edge in ["top", "bottom"]:
		inset.add_theme_constant_override("margin_" + edge, 24)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	inset.add_child(column)
	var masthead := HBoxContainer.new()
	column.add_child(masthead)
	heading = ENTRY.label(title, &"LedgerHeading")
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	masthead.add_child(heading)
	dateline = ENTRY.label(date, &"PaperDate")
	dateline.autowrap_mode = TextServer.AUTOWRAP_OFF
	masthead.add_child(dateline)
	column.add_child(ENTRY.rule())
	spread = HBoxContainer.new()
	spread.add_theme_constant_override("separation", 24)
	spread.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spread)
	var rail := VBoxContainer.new()
	rail.custom_minimum_size.x = 410
	spread.add_child(rail)
	selectors = VBoxContainer.new()
	selectors.add_theme_constant_override("separation", 8)
	rail.add_child(selectors)
	selectors.hide()
	reading = READING.new()
	reading.size_flags_vertical = Control.SIZE_EXPAND_FILL
	reading.focus_mode = Control.FOCUS_ALL
	reading.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	reading.follow_focus = true
	rail.add_child(reading)
	side = VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 8)
	reading.add_child(side)
	footnote = VBoxContainer.new()
	column.add_child(footnote)
	column.add_child(ENTRY.rule())
	footer = HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	column.add_child(footer)


func mount_plan(plan: Control) -> void:
	plan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spread.add_child(plan)
	spread.move_child(plan, 0)


func focus_loop(order: Array) -> void:
	for i in order.size():
		order[i].focus_next = order[i].get_path_to(order[(i + 1) % order.size()])
		order[i].focus_previous = order[i].get_path_to(order[(i - 1 + order.size()) % order.size()])


func _draw() -> void:
	draw_rect(Rect2(Vector2(8, 6), size - Vector2(16, 12)), Color("#bda27a"))
	draw_rect(Rect2(Vector2(11, 8), size - Vector2(22, 17)), PAPER)
	draw_rect(Rect2(Vector2(16, 13), size - Vector2(32, 28)), RULE, false, 1)
	draw_rect(Rect2(Vector2(10, 10), size - Vector2(20, 20)), RULE, false, 1)
