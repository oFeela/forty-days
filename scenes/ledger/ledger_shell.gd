class_name LedgerShell
extends Control

signal look_around_requested
signal history_requested
signal closed

const MOTION_SECONDS := 0.18
const SETTLED_TOP_OFFSET := -304.0
const LIFT_DISTANCE := 12.0
const PAGE_TOP := 40.0
const PAGE_BOTTOM := 570.0
const FOOTER_GAP := 12.0
const STOCK := preload("res://scenes/shared/stock_view.gd")
const PAPER_PATH := "res://assets/ui/ui07_ledger_open.png"

var _transition: Tween
var _closing := false
var _previous_focus: Control

@onready var _book: Control = $Book
@onready var _pinned_summary: VBoxContainer = $Book/Account/Header/PinnedSummary
@onready var _account_scroll: ScrollContainer = $Book/Account/Scroll
@onready var _date: Label = $Book/Account/Header/Date
@onready var _food: Label = $Book/Account/Header/Food
@onready var _people: VBoxContainer = $Book/Account/Scroll/Entries/People
@onready var _account_context: VBoxContainer = $Book/Account/Scroll/Entries/Context
@onready var _reading: ScrollContainer = $Book/Reading
@onready var _reading_focus: Panel = $Book/ReadingFocus
@onready var _page: VBoxContainer = $Book/Reading/PageMargin/Page
@onready var _footer: HBoxContainer = $Book/Footer
@onready var _return_button: Button = $Book/Account/Navigation/LookAround
@onready var _history_button: Button = $Book/Account/Navigation/PastEntries


func _ready() -> void:
	if ResourceLoader.exists(PAPER_PATH):
		$Book/Paper.texture = load(PAPER_PATH) as Texture2D
		$Book/PaperFallback.hide()
	_footer.minimum_size_changed.connect(_layout_right_page)
	theme_changed.connect(_layout_right_page)
	_layout_right_page()


func present_account(snapshot: Dictionary) -> void:
	_date.text = snapshot.result.date_label if snapshot.phase == RunState.Phase.ENDING else snapshot.turn.date_label
	_food.text = GameText.ui("ledger.food_portions", "Food · %d portions") % snapshot.stock[RunState.FOOD]
	if _history_button.visible:
		_return_button.text = GameText.ui("ledger.look_around", "Look around")
		_history_button.text = GameText.ui("ledger.past_entries", "Past entries")
	_clear(_people)
	for person: Dictionary in snapshot.people:
		var status: String = person.presence
		if person.presence == "Home":
			status = person.symptom if not person.symptom.is_empty() else person.condition
		var label := Label.new()
		label.theme_type_variation = &"PaperLabel"
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.text = "%s · %s" % [person.name, status]
		_people.add_child(label)


func present_intro(stock: Dictionary) -> void:
	_date.text = "19 September 1665"
	_food.text = GameText.ui("intro.supplies_label", "Starting supplies")
	_clear(_people)
	for id: String in RunContent.ITEM_IDS:
		_people.add_child(STOCK.row(id, stock[id], true))
	_return_button.text = "Back"


func enable_history_navigation() -> void:
	_history_button.show()


func use_back_label() -> void:
	_return_button.text = "Back"


func scroll_position() -> Vector2i:
	return Vector2i(_account_scroll.scroll_vertical, _reading.scroll_vertical)


func restore_scroll(position: Vector2i) -> void:
	_account_scroll.scroll_vertical = position.x
	_reading.scroll_vertical = position.y


## Replace the contents for a new page. Hide and reopen the shell to retain them.
func set_page(body: Control, footer: Control = null, account_context: Control = null,
		context_before_roster := false, pinned_summary: Control = null) -> void:
	_previous_focus = null
	_clear(_page)
	_clear(_footer)
	_clear(_account_context)
	_clear(_pinned_summary)
	# A page summary (such as the ration count) takes the place of the plain food line.
	_pinned_summary.visible = pinned_summary != null
	_food.visible = pinned_summary == null
	if pinned_summary != null:
		_pinned_summary.add_child(pinned_summary)
	_account_context.get_parent().move_child(_account_context, _people.get_index() if context_before_roster else -1)
	_page.add_child(body)
	if footer != null:
		_footer.add_child(footer)
	if account_context != null:
		var padded := MarginContainer.new()
		padded.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		padded.add_theme_constant_override(&"margin_right", 10)
		padded.add_child(account_context)
		_account_context.add_child(padded)
	_layout_right_page()
	call_deferred("_layout_right_page")
	_account_scroll.scroll_vertical = 0
	_reading.scroll_vertical = 0
	if visible:
		_reading.grab_focus()


func _layout_right_page() -> void:
	if _footer == null or _reading == null:
		return
	var has_footer := false
	for child in _footer.get_children():
		if child is Control and child.visible:
			has_footer = true
			break
	_footer.visible = has_footer
	if not has_footer:
		_reading.offset_top = PAGE_TOP
		_reading.offset_bottom = PAGE_BOTTOM
	else:
		var footer_height := maxf(44.0, _footer.get_combined_minimum_size().y)
		_footer.offset_top = PAGE_BOTTOM - footer_height
		_footer.offset_bottom = PAGE_BOTTOM
		_reading.offset_top = PAGE_TOP
		_reading.offset_bottom = _footer.offset_top - FOOTER_GAP
	if _reading_focus != null:
		_reading_focus.offset_left = _reading.offset_left
		_reading_focus.offset_top = _reading.offset_top
		_reading_focus.offset_right = _reading.offset_right
		_reading_focus.offset_bottom = _reading.offset_bottom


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
	_refresh_focus_loop()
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
	if focused != _return_button and focused != null and is_ancestor_of(focused):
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


func finish_motion() -> void:
	if _transition != null and _transition.is_running() and can_submit():
		_transition.kill()
		_set_progress(1.0)


func _finish_close() -> void:
	hide()
	closed.emit()


func _set_progress(progress: float) -> void:
	modulate.a = progress
	var lift := snappedf(LIFT_DISTANCE * (1.0 - progress), 4.0)
	_book.offset_top = SETTLED_TOP_OFFSET + lift
	_book.offset_bottom = -SETTLED_TOP_OFFSET + lift


func _on_look_around_pressed() -> void:
	if not _closing:
		look_around_requested.emit()


func _on_past_entries_pressed() -> void:
	if can_submit():
		history_requested.emit()


func _input(event: InputEvent) -> void:
	if not can_submit():
		return
	# Ration buttons can become enabled as selection changes.
	if event.is_action_pressed("ui_focus_next") or event.is_action_pressed("ui_focus_prev"):
		_refresh_focus_loop()


func _refresh_focus_loop() -> void:
	var order: Array[Control] = [_reading]
	for area in [_page, _footer, _account_context]:
		if area == _account_context:
			order.append(_account_scroll)
		for child in area.find_children("*", "BaseButton", true, false):
			var button := child as BaseButton
			if button.is_visible_in_tree() and not button.disabled:
				order.append(button)
	if _history_button.visible:
		order.append(_history_button)
	order.append(_return_button)
	for i in range(order.size()):
		order[i].focus_next = order[i].get_path_to(order[(i + 1) % order.size()])
		order[i].focus_previous = order[i].get_path_to(order[i - 1])


func _clear(container: Control) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()
