extends VBoxContainer

signal map_requested(draft: Array[String])

const ENTRY := preload("res://scenes/ledger/watch_entry.gd")
const RULES := "Pick who eats. A portion lowers that person’s Weariness by 1. Going without raises it by 1. " + \
	"Worsening fever adds strain. At Weariness 8 a person is in crisis. " + \
	"If they are still at 8 after the next five days, they may die or leave."

var _map_available := false
var _run: RunState
var _token: String
var _submit: Callable
var _picked: Array[String] = []
var _eligible: Array[String] = []
var _checks: Dictionary = {}
var _projections: Dictionary = {}
var _food_summary: Label
var _serve_everyone: Button
var _serve_reason: Label
var _clear_selection: Button
var _confirmation: Button


func build(run: RunState, snapshot: Dictionary, submit: Callable, open_help: Callable, draft: Array[String] = []) -> Dictionary:
	_picked.assign(draft)
	_run = run
	_map_available = snapshot.map_available
	_token = snapshot.token
	_submit = submit
	add_theme_constant_override(&"separation", 8)
	add_child(ENTRY.label("Who eats?", &"LedgerHeading"))
	if snapshot.turn.id == "T01":
		add_child(ENTRY.label(RULES, &"PaperCaption"))
	_food_summary = ENTRY.label("")
	var tools := VBoxContainer.new()
	tools.add_theme_constant_override(&"separation", 10)
	for person: Dictionary in snapshot.people:
		_add_person(person)

	_serve_everyone = ENTRY.action("Serve everyone here", _select_everyone)
	_clear_selection = ENTRY.action("Clear selection", _clear_picks)
	if snapshot.map_available:
		tools.add_child(ENTRY.action("City map · Slip out at night", func(): map_requested.emit(_picked.duplicate())))
	tools.add_child(_serve_everyone)
	_serve_reason = ENTRY.label("There are fewer portions than people here.", &"PaperCaption")
	tools.add_child(_serve_reason)
	tools.add_child(_clear_selection)
	tools.add_child(ENTRY.action("Ration help", open_help))
	_confirmation = ENTRY.action("", _confirm)
	_refresh()
	return {"confirmation": _confirmation, "account_context": tools, "summary": _food_summary}


func _add_person(person: Dictionary) -> void:
	add_child(ENTRY.rule())
	var row := VBoxContainer.new()
	row.add_theme_constant_override(&"separation", 4)
	row.add_child(ENTRY.label(person.name, &"SpeakerName"))
	var projection := ENTRY.label("", &"PaperCaption")
	_projections[person.id] = projection
	row.add_child(projection)
	if not person.first_help_date.is_empty() and person.presence not in ["Deceased", "Left"]:
		row.add_child(ENTRY.label("Needed help during the watch", &"PaperCaption"))
	if person.presence == "Home":
		_eligible.append(person.id)
		var checkbox := CheckBox.new()
		checkbox.theme_type_variation = &"RationCheck"
		checkbox.custom_minimum_size.y = 44
		checkbox.add_theme_constant_override(&"h_separation", 10)
		checkbox.add_theme_icon_override(&"unchecked", _paper_box_icon(false))
		checkbox.add_theme_icon_override(&"checked", _paper_box_icon(true))
		checkbox.add_theme_icon_override(&"unchecked_disabled", _paper_box_icon(false, true))
		checkbox.add_theme_icon_override(&"checked_disabled", _paper_box_icon(true, true))
		checkbox.text = "Serve 1 portion"
		checkbox.accessibility_name = "Serve 1 portion to %s" % person.name
		checkbox.toggled.connect(_toggle.bind(person.id))
		_checks[person.id] = checkbox
		row.add_child(checkbox)
	add_child(row)


static func _paper_box_icon(checked: bool, disabled := false) -> ImageTexture:
	var size := 16
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var bg := Color("#e4d1af") if disabled else Color("#f2e3c6")
	var ink := Color("#7a6851") if disabled else Color("#302218")
	image.fill(bg)
	for i in range(size):
		for b in range(2):
			image.set_pixel(i, b, ink)
			image.set_pixel(i, size - 1 - b, ink)
			image.set_pixel(b, i, ink)
			image.set_pixel(size - 1 - b, i, ink)
	if checked:
		var check_points := [
			Vector2i(3, 8), Vector2i(4, 9), Vector2i(5, 10), Vector2i(6, 11),
			Vector2i(7, 10), Vector2i(8, 9), Vector2i(9, 8), Vector2i(10, 7),
			Vector2i(11, 6), Vector2i(12, 5),
		]
		for pt: Vector2i in check_points:
			for dy in [0, 1]:
				image.set_pixel(pt.x, pt.y + dy, ink)
	return ImageTexture.create_from_image(image)


func _toggle(enabled: bool, id: String) -> void:
	if enabled:
		_picked.append(id)
	else:
		_picked.erase(id)
	_refresh()


func _select_everyone() -> void:
	_picked.assign(_eligible)
	_refresh()


func _clear_picks() -> void:
	_picked.clear()
	_refresh()
	if _clear_selection.has_focus():
		if not _serve_everyone.disabled:
			_serve_everyone.grab_focus()
		elif not _eligible.is_empty():
			_checks[_eligible[0]].grab_focus()


func _refresh() -> void:
	var preview := _run.preview_action(RunState.COMMIT_RATIONS, _token, _picked)
	if not preview.ok:
		_confirmation.disabled = true
		_food_summary.text = preview.reason
		return
	var food: int = preview.food_left + preview.food_spent
	_food_summary.text = "Food · %d portions · %d chosen" % [food, preview.food_spent]
	for row: Dictionary in preview.rows:
		var projection: Label = _projections[row.id]
		if not _checks.has(row.id):
			projection.text = "Away · ration unavailable" if row.status == "Away" else row.status
			continue
		var checkbox: CheckBox = _checks[row.id]
		var selected := _picked.has(row.id)
		checkbox.set_pressed_no_signal(selected)
		checkbox.disabled = not selected and preview.food_left == 0
		projection.text = "Weariness %d → %d" % [row.weariness_before, row.weariness_after]
		var condition_before := RunState.condition_label(row.weariness_before)
		var condition_after := RunState.condition_label(row.weariness_after)
		if condition_before == condition_after:
			projection.text += " · %s" % condition_after
		else:
			projection.text += " · %s → %s" % [condition_before, condition_after]
		if checkbox.disabled:
			projection.text += " · No portions available"
		if row.get("illness_load", 0) > 0:
			projection.text += " · Fever adds %d" % row.illness_load
		if row.weariness_after >= RunState.MAX_WEARINESS - 2 and row.weariness_after < RunState.MAX_WEARINESS:
			projection.text += " · Close to crisis"
		if row.fever == RunState.MAX_ILLNESS and row.id == RunState.THOMAS:
			projection.text += " · Critical fever can be fatal · Fever herbs may still help" if _map_available else " · Critical fever can be fatal"
		if row.fever > 0 and row.id != RunState.THOMAS:
			projection.text += " · Food eases fever" if selected else (" · Untended critical fever can be fatal" if row.fever == 3 else " · Fever will worsen")
		if row.weariness_after == RunState.MAX_WEARINESS:
			projection.text += " · Unresolved crisis can be fatal" if row.crisis_due else " · Crisis begins"
		checkbox.accessibility_description = projection.text
	_serve_everyone.disabled = _eligible.is_empty() or food < _eligible.size()
	_serve_reason.visible = food < _eligible.size()
	_serve_everyone.accessibility_description = _serve_reason.text if _serve_reason.visible else ""
	_clear_selection.disabled = _picked.is_empty()
	_confirmation.disabled = false
	if food == 0:
		_confirmation.text = "No food left · end these five days"
	elif _picked.is_empty():
		_confirmation.text = "Serve no one this time"
	else:
		_confirmation.text = "Serve %d %s" % [_picked.size(), "portion" if _picked.size() == 1 else "portions"]


func _confirm() -> void:
	_submit.call(RunState.COMMIT_RATIONS, _token, _picked.duplicate())
