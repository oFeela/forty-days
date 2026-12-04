class_name HouseView
extends Control

signal ledger_requested(phase: RunState.Phase)
signal door_interacted
signal inspection_requested(target_id: String)
signal history_requested
signal pause_requested

const RESTING_TAGS := ["ST02", "ST05"]
const TABLE_NOTE := "Customers’ names used to fill this book."
const ENCOUNTER_LABELS := {
	"ST01": "Read at the door",
	"ST03": "Read by the bed",
	"ST04": "Read at the window",
}

var _snapshot: Dictionary = {}
var _reduce_motion := false
var _active_station := ""
var _spots: Dictionary = {}
var _labels: Dictionary = {}
var _ledger_caller: Control
var _ledger_seen := false

@onready var _room: WardRoom = $Room
@onready var _hotspots: Control = $Hotspots
@onready var _date: Label = $Date
@onready var _ledger_button: TextureButton = $OpenLedger
@onready var _history_button: Button = $TopActions/PastEntries
@onready var _pause_button: Button = $TopActions/Pause
@onready var _caption: PanelContainer = $RoomCaption
@onready var _caption_text: Label = $RoomCaption/Text
@onready var _table_note: Label = $WorktableNote


func _ready() -> void:
	var empty := StyleBoxEmpty.new()
	_table_note.text = TABLE_NOTE
	var ledger_focus := Panel.new()
	ledger_focus.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ledger_focus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ledger_focus.visible = false
	ledger_focus.add_theme_stylebox_override(&"panel", get_theme_stylebox(&"focus", &"Button"))
	_ledger_button.add_child(ledger_focus)
	_ledger_button.focus_entered.connect(ledger_focus.show)
	_ledger_button.focus_exited.connect(ledger_focus.hide)
	var focus_order: Array[Control] = [_ledger_button, _history_button, _pause_button]
	for button: Button in _hotspots.get_children():
		var id: String = button.get_meta("target_id")
		_spots[id] = button
		_labels[id] = button.accessibility_name
		if id == "ST05":
			button.accessibility_description = TABLE_NOTE
		for style: String in ["normal", "disabled", "hover", "pressed", "hover_pressed", "focus"]:
			button.add_theme_stylebox_override(style, empty)
		button.pressed.connect(_on_hotspot_pressed.bind(id))
		button.mouse_entered.connect(_refresh_tag_visibility.bind(id))
		button.mouse_exited.connect(_refresh_tag_visibility.bind(id))
		button.focus_entered.connect(_refresh_tag_visibility.bind(id))
		button.focus_exited.connect(_refresh_tag_visibility.bind(id))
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
	if enter_turn:
		_ledger_seen = false
		_ledger_caller = null
	if is_node_ready():
		_render()
		if enter_turn:
			_ledger_button.grab_focus()


func _render() -> void:
	_table_note.text = GameText.ui("room.table_note", TABLE_NOTE)
	_history_button.text = GameText.ui("room.past_entries_btn", "Past entries")
	if _spots.has("ST05"):
		_spots["ST05"].accessibility_description = _table_note.text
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
	_active_station = ""
	if _snapshot.phase == RunState.Phase.ENCOUNTER:
		_active_station = _snapshot.turn.station_id
	elif _snapshot.phase == RunState.Phase.RATIONS:
		_active_station = "ST02"

	for id: String in RunContent.STATION_IDS:
		var is_active := id == _active_station
		var base_label: String = GameText.ui("room.open_ledger_tag", _labels[id]) if id == "ST05" else _labels[id]
		var active_key: String = {"ST01": "room.read_door", "ST03": "room.read_bed", "ST04": "room.read_window"}.get(id, "")
		var active_label: String = GameText.ui(active_key, ENCOUNTER_LABELS.get(id, base_label)) if not active_key.is_empty() else base_label
		var label: String = active_label if is_active else base_label
		_set_tag(id, label, "Next" if is_active else "", &"NextBadge")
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
	tags.visible = id in RESTING_TAGS or not tags.get_node("Status").text.is_empty() \
		or button.has_focus() or button.is_hovered()
	if id == "ST05":
		_table_note.visible = _hotspots.visible and (button.has_focus() or button.is_hovered())


func _on_hotspot_pressed(id: String) -> void:
	if id == "ST01":
		door_interacted.emit()
	if id == "ST05" or id == _active_station:
		_request_ledger()
	else:
		inspection_requested.emit(id)


func _request_ledger() -> void:
	if not _snapshot.is_empty():
		ledger_requested.emit(_snapshot.phase)


func set_room_caption(text: String) -> void:
	_caption_text.text = text
	_caption.visible = not text.is_empty()


func apply_motion_preference(reduced: bool) -> void:
	_reduce_motion = reduced
	_room.apply_motion_preference(reduced)


func set_ledger_open(is_open: bool) -> void:
	if is_open:
		_ledger_caller = get_viewport().gui_get_focus_owner()
		_ledger_seen = true
		_refresh_ledger_label()
	_hotspots.visible = not is_open
	if is_open:
		_table_note.hide()
	$TopActions.visible = not is_open
	_ledger_button.visible = not is_open
	_date.visible = not is_open
	if not is_open:
		if is_instance_valid(_ledger_caller) and _ledger_caller.is_visible_in_tree():
			_ledger_caller.grab_focus()
		else:
			_ledger_button.grab_focus()


func _refresh_ledger_label() -> void:
	var label := ""
	if _snapshot.phase == RunState.Phase.ENDING:
		label = GameText.ui("room.read_final", "Read the final ledger")
	else:
		var seen: bool = _ledger_seen or _snapshot.phase != RunState.Phase.ENCOUNTER
		label = GameText.ui("room.return_ledger", "Return to ledger") if seen else GameText.ui("room.open_today", "Open today’s ledger")
	_ledger_button.accessibility_name = label
	_ledger_button.tooltip_text = label


func _request_history() -> void:
	history_requested.emit()


func request_pause() -> void:
	pause_requested.emit()
