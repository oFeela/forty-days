class_name HouseView
extends Control

signal ledger_requested(phase: RunState.Phase)
signal door_interacted
signal inspection_requested(target_id: String)
signal history_requested
signal pause_requested

const RESTING_TAGS := ["ST02", "ST05"]
const TABLE_NOTE := "Customers’ names used to fill this book."

var _snapshot: Dictionary = {}
var _reduce_motion := false
var _spots: Dictionary = {}

@onready var _room: WardRoom = $Room
@onready var _hotspots: Control = $Hotspots
@onready var _date: Label = $Date
@onready var _ledger_button: Button = $Hotspots/Worktable
@onready var _ledger_hint: Label = $Hotspots/Worktable/Tags/Name
@onready var _history_button: Button = $TopActions/PastEntries
@onready var _pause_button: Button = $TopActions/Pause
@onready var _caption: PanelContainer = $RoomCaption
@onready var _caption_text: Label = $RoomCaption/Text


func _ready() -> void:
	var empty := StyleBoxEmpty.new()
	var focus_order: Array[Control] = [_ledger_button, _history_button, _pause_button]
	for button: Button in _hotspots.get_children():
		var id: String = button.get_meta("target_id")
		_spots[id] = button
		for style: String in ["normal", "disabled", "hover", "pressed", "hover_pressed", "focus"]:
			button.add_theme_stylebox_override(style, empty)
		button.pressed.connect(_on_hotspot_pressed.bind(id))
		button.mouse_entered.connect(_refresh_tag_visibility.bind(id))
		button.mouse_exited.connect(_refresh_tag_visibility.bind(id))
		button.focus_entered.connect(_refresh_tag_visibility.bind(id))
		button.focus_exited.connect(_refresh_tag_visibility.bind(id))
		if button != _ledger_button:
			focus_order.append(button)
	for i in range(focus_order.size()):
		var button := focus_order[i]
		button.focus_next = button.get_path_to(focus_order[(i + 1) % focus_order.size()])
		button.focus_previous = button.get_path_to(focus_order[i - 1])
	if not _snapshot.is_empty():
		_render()
	_ledger_button.grab_focus()


## Binds visuals and navigation to a RunState snapshot. Call again after a commit.
func present(snapshot: Dictionary, reduce_motion := false) -> void:
	var enter_turn: bool = _snapshot.is_empty() or snapshot.turn.id != _snapshot.turn.id
	_snapshot = snapshot
	_reduce_motion = reduce_motion
	if is_node_ready():
		_render()
		if enter_turn:
			_ledger_button.grab_focus()


func _render() -> void:
	_history_button.text = GameText.ui("room.past_entries_btn", "Past entries")
	_ledger_button.accessibility_description = GameText.ui("room.table_note", TABLE_NOTE)
	_room.present(_snapshot, _reduce_motion)
	_date.text = "Days %d–%d · %s" % [
		_snapshot.turn.start_day, _snapshot.turn.end_day, _snapshot.turn.date_label,
	]
	if _snapshot.phase == RunState.Phase.ENDING:
		_date.text = _snapshot.result.date_label
		if _snapshot.result.id == "END01" and _snapshot.result.cleared \
				and ResourceLoader.exists(WardRoom.THOMAS_AT_THRESHOLD):
			_spots["CH02"].position = Vector2(1072, 400)
			_spots["CH02"].size = Vector2(120, 220)
			var thomas_tags: HBoxContainer = _spots["CH02"].get_node("Tags")
			thomas_tags.anchor_left = 1.0
			thomas_tags.anchor_right = 1.0
			thomas_tags.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			thomas_tags.offset_left = -200.0
			thomas_tags.offset_right = -4.0
	_refresh_ledger_label()
	for id: String in RunContent.STATION_IDS:
		_refresh_tag_visibility(id)
	for person: Dictionary in _snapshot.people:
		var status := ""
		var style := &"StationLabel"
		if person.presence != "Home":
			status = person.presence
		elif person.illness_stage >= RunState.MAX_ILLNESS:
			status = "Critical fever"
			style = &"NeedsHelpBadge"
		elif person.weariness == RunState.MAX_WEARINESS:
			status = "In crisis"
			style = &"NeedsHelpBadge"
		elif person.weariness >= RunState.MAX_WEARINESS - 2:
			status = "Close to crisis"
		_set_tag(person.id, person.name, status, style)


func _set_tag(id: String, label: String, status: String, style: StringName) -> void:
	var button: Button = _spots[id]
	var status_label: Label = button.get_node("Tags/Status")
	button.get_node("Tags/Name").text = label
	status_label.text = status
	status_label.theme_type_variation = style
	status_label.visible = not status.is_empty()
	button.accessibility_name = label if status.is_empty() else "%s, %s" % [label, status]
	_refresh_tag_visibility(id)


func _refresh_tag_visibility(id: String) -> void:
	var button: Button = _spots[id]
	var tags: HBoxContainer = button.get_node("Tags")
	var status := tags.get_node_or_null("Status") as Label
	tags.visible = id in RESTING_TAGS or (status != null and not status.text.is_empty()) \
		or button.has_focus() or button.is_hovered()


func _on_hotspot_pressed(id: String) -> void:
	if id == "ST01":
		door_interacted.emit()
	if id == "ST05":
		ledger_requested.emit(_snapshot.phase)
	else:
		inspection_requested.emit(id)


func set_room_caption(text: String) -> void:
	_caption_text.text = text
	_caption.visible = not text.is_empty()


func apply_motion_preference(reduced: bool) -> void:
	_reduce_motion = reduced
	_room.apply_motion_preference(reduced)


func set_ledger_open(is_open: bool) -> void:
	_hotspots.visible = not is_open
	$TopActions.visible = not is_open
	_date.visible = not is_open
	if not is_open:
		_ledger_button.grab_focus()


func _refresh_ledger_label() -> void:
	var label := ""
	if _snapshot.phase == RunState.Phase.ENDING:
		label = GameText.ui("room.read_final", "Read the final ledger")
	else:
		label = GameText.ui("room.open_today", "Open the ledger to continue")
	_ledger_button.accessibility_name = label
	_ledger_hint.text = label


func _request_history() -> void:
	history_requested.emit()


func request_pause() -> void:
	pause_requested.emit()
