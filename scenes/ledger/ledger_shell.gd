class_name LedgerShell
extends Control

signal look_around_requested
signal closed

const MOTION_SECONDS := 0.18
const SETTLED_Y := 80.0
const LIFT_DISTANCE := 12.0

var _transition: Tween
var _closing := false
var _previous_focus: Control

@onready var _book: Control = $Book
@onready var _account_scroll: ScrollContainer = $Book/Account/Scroll
@onready var _date: Label = $Book/Account/Scroll/Entries/Date
@onready var _food: Label = $Book/Account/Scroll/Entries/Food
@onready var _people: VBoxContainer = $Book/Account/Scroll/Entries/People
@onready var _account_context: VBoxContainer = $Book/Account/Scroll/Entries/Context
@onready var _reading: ScrollContainer = $Book/Reading
@onready var _page: VBoxContainer = $Book/Reading/PageMargin/Page
@onready var _footer: HBoxContainer = $Book/Footer
@onready var _return_button: Button = $Book/Account/LookAround


func present_account(snapshot: Dictionary) -> void:
	_date.text = snapshot.turn.date_label
	_food.text = "Food  %d portions" % snapshot.stock[RunState.FOOD]
	_clear(_people)
	for person: Dictionary in snapshot.people:
		var status: String = person.presence
		if person.presence == "Home":
			status = person.symptom if not person.symptom.is_empty() else person.condition
		var label := Label.new()
		label.theme_type_variation = &"PaperLabel"
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.text = "%s  ·  %s" % [person.name, status]
		_people.add_child(label)


func present_intro(stock: Dictionary) -> void:
	_date.text = "19 September 1665"
	_food.text = "Starting supplies"
	var amounts := {
		"IT01": "%d portions", "IT02": "%d units", "IT03": "%d use",
		"IT04": "%d use", "IT05": "%d", "IT06": "%d",
	}
	_clear(_people)
	for id: String in RunContent.ITEM_IDS:
		var label := Label.new()
		label.theme_type_variation = &"PaperLabel"
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.text = "%s  ·  %s" % [RunState.ITEM_NAMES[id], amounts[id] % stock[id]]
		_people.add_child(label)
	_return_button.text = "Back"


## Replace the contents for a new page. Hide and reopen the shell to retain them.
func set_page(body: Control, footer: Control = null, account_context: Control = null,
		context_before_roster := false) -> void:
	_previous_focus = null
	_clear(_page)
	_clear(_footer)
	_clear(_account_context)
	_account_context.get_parent().move_child(_account_context, _food.get_index() if context_before_roster else -1)
	_page.add_child(body)
	if footer != null:
		_footer.add_child(footer)
	if account_context != null:
		_account_context.add_child(account_context)
	_account_scroll.scroll_vertical = 0
	_reading.scroll_vertical = 0
	if visible:
		_reading.grab_focus()


func focus_reading_control(control: Control) -> void:
	control.grab_focus()
	_reading.ensure_control_visible(control)


func open(reduce_motion: bool) -> void:
	_closing = false
	_book.process_mode = Node.PROCESS_MODE_INHERIT
	if _transition != null:
		_transition.kill()
	_set_progress(1.0 if reduce_motion else 0.0)
	show()
	if is_instance_valid(_previous_focus) and _previous_focus.is_visible_in_tree():
		_previous_focus.grab_focus()
	else:
		_reading.grab_focus()
	if not reduce_motion:
		_transition = create_tween()
		_transition.tween_method(_set_progress, 0.0, 1.0, MOTION_SECONDS)


func close(reduce_motion: bool) -> void:
	if _closing:
		return
	_closing = true
	var focused := get_viewport().gui_get_focus_owner()
	# Reopen at the reading region when the player closed with Look around.
	if focused != $Book/Account/LookAround and focused != null and is_ancestor_of(focused):
		_previous_focus = focused
	else:
		_previous_focus = _reading
	_book.process_mode = Node.PROCESS_MODE_DISABLED
	if _transition != null:
		_transition.kill()
	if reduce_motion:
		_finish_close()
	else:
		_transition = create_tween()
		_transition.tween_method(_set_progress, modulate.a, 0.0, MOTION_SECONDS)
		_transition.finished.connect(_finish_close)


func can_submit() -> bool:
	return visible and not _closing


func _finish_close() -> void:
	hide()
	closed.emit()


func _set_progress(progress: float) -> void:
	modulate.a = progress
	_book.position.y = SETTLED_Y + snappedf(LIFT_DISTANCE * (1.0 - progress), 4.0)


func _on_look_around_pressed() -> void:
	if not _closing:
		look_around_requested.emit()


func _on_reading_gui_input(event: InputEvent) -> void:
	var step := 0
	if event.is_action_pressed("ui_page_down", true):
		step = roundi(_reading.size.y)
	elif event.is_action_pressed("ui_page_up", true):
		step = -roundi(_reading.size.y)
	elif event.is_action_pressed("ui_down", true):
		step = 32
	elif event.is_action_pressed("ui_up", true):
		step = -32
	if step != 0:
		_reading.scroll_vertical += step
		_reading.accept_event()


func _clear(container: Control) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()
