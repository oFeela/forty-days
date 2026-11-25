extends VBoxContainer

const ENTRY := preload("res://scenes/ledger/watch_entry.gd")
const RULES := "Choose who gets a portion. Eating lowers Weariness by 1; going without adds 1. " + \
	"Thomas's fever adds strain as it worsens. At 8, someone enters a crisis; if it lasts, they may be lost."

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


func build(run: RunState, snapshot: Dictionary, submit: Callable, open_help: Callable) -> Dictionary:
	_run = run
	_token = snapshot.token
	_submit = submit
	add_theme_constant_override(&"separation", 8)
	add_child(ENTRY.label("Assign rations", &"LedgerHeading"))
	_food_summary = ENTRY.label("")
	var tools := VBoxContainer.new()
	tools.add_theme_constant_override(&"separation", 10)
	if snapshot.turn.id == "T01":
		tools.add_child(ENTRY.label(RULES, &"PaperCaption"))
	for person: Dictionary in snapshot.people:
		_add_person(person)

	_serve_everyone = ENTRY.action("Serve everyone here", _select_everyone)
	_clear_selection = ENTRY.action("Clear selection", _clear_picks)
	tools.add_child(_serve_everyone)
	_serve_reason = ENTRY.label("There are fewer portions than people here.", &"PaperCaption")
	tools.add_child(_serve_reason)
	tools.add_child(_clear_selection)
	if snapshot.turn.id != "T01":
		tools.add_child(ENTRY.action("Ration help", open_help))
	_confirmation = ENTRY.action("", _confirm)
	_refresh()
	return {"confirmation": _confirmation, "account_context": tools, "summary": _food_summary}


func _add_person(person: Dictionary) -> void:
	var rule := ColorRect.new()
	rule.color = Color("#a28665")
	rule.custom_minimum_size.y = 1
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rule)
	var row := VBoxContainer.new()
	row.add_child(ENTRY.label(person.name))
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
		checkbox.text = "Serve 1 portion"
		checkbox.accessibility_name = "Serve 1 portion to %s" % person.name
		checkbox.toggled.connect(_toggle.bind(person.id))
		_checks[person.id] = checkbox
		row.add_child(checkbox)
	add_child(row)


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
		else:
			_checks[_eligible[0]].grab_focus()


func _refresh() -> void:
	var preview := _run.preview_action(RunState.COMMIT_RATIONS, _token, _picked)
	if not preview.ok:
		_confirmation.disabled = true
		_food_summary.text = preview.reason
		return
	var food: int = preview.food_left + preview.food_spent
	_food_summary.text = "Food · %d selected · %d remaining" % [preview.food_spent, preview.food_left]
	for row: Dictionary in preview.rows:
		var projection: Label = _projections[row.id]
		if not _checks.has(row.id):
			projection.text = "Away · ration unavailable" if row.status == "Away" else row.status
			continue
		var checkbox: CheckBox = _checks[row.id]
		var selected := _picked.has(row.id)
		checkbox.set_pressed_no_signal(selected)
		checkbox.disabled = not selected and preview.food_left == 0
		projection.text = "Weariness  %d → %d" % [row.weariness_before, row.weariness_after]
		projection.text += " · %s → %s" % [
			RunState.condition_label(row.weariness_before), RunState.condition_label(row.weariness_after),
		]
		if checkbox.disabled:
			projection.text += " · No portions available"
		if row.get("illness_load", 0) > 0:
			projection.text += " · Fever strain +%d" % row.illness_load
		if row.weariness_after >= RunState.MAX_WEARINESS - 2 and row.weariness_after < RunState.MAX_WEARINESS:
			projection.text += " · Close to crisis"
		checkbox.accessibility_description = projection.text
	_serve_everyone.disabled = _eligible.is_empty() or food < _eligible.size()
	_serve_reason.visible = food < _eligible.size()
	_serve_everyone.accessibility_description = _serve_reason.text if _serve_reason.visible else ""
	_clear_selection.disabled = _picked.is_empty()
	_confirmation.disabled = false
	if food == 0:
		_confirmation.text = "Finish this stretch without food"
	elif _picked.is_empty():
		_confirmation.text = "Save the food and finish this stretch"
	else:
		_confirmation.text = "Serve selected portions"


func _confirm() -> void:
	_submit.call(RunState.COMMIT_RATIONS, _token, _picked.duplicate())
