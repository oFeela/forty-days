class_name RunState
extends RefCounted

## A run is created on Begin. Views read snapshots and submit actions with the
## token shown by their current snapshot. Opening a view has no gameplay effect.
enum Phase { ENCOUNTER, ENCOUNTER_RESULT, RATIONS, TURN_CLOSE }

const CONTINUE := "continue"
const COMMIT_RATIONS := "commit_rations"
const FOOD := "IT01"
const START_STOCK := {"IT01": 18, "IT02": 2, "IT03": 1, "IT04": 1, "IT05": 1, "IT06": 1}
const ITEM_NAMES := {
	"IT01": "Food", "IT02": "Coin", "IT03": "Lamp oil", "IT04": "Vinegar",
	"IT05": "Wool blanket", "IT06": "Mending kit",
}
const HOUSEHOLD := {"CH01": "Margaret", "CH02": "Thomas", "CH03": "Nell"}
const START_WEARINESS := {"CH01": 1, "CH02": 3, "CH03": 1}
const MAX_WEARINESS := 8

var _content: RunContent
var _stock := START_STOCK.duplicate()
var _people: Dictionary = {}
var _flags: Dictionary = {}
var _history: Array[Dictionary] = []
var _entry_events: Array[Dictionary] = []
var _turn: Dictionary
var _turn_number := 0
var _encounter: Dictionary
var _phase := Phase.ENCOUNTER
var _result: Dictionary = {}
var _revision := 0


static func start_new(content_path: String = RunContent.DEFAULT_PATH) -> RunState:
	var content := RunContent.load_file(content_path)
	if content == null:
		return null
	var run := RunState.new()
	run._content = content
	for id: String in RunContent.HOUSEHOLD_IDS:
		run._people[id] = {
			"id": id, "name": HOUSEHOLD[id], "presence": "Home",
			"weariness": START_WEARINESS[id], "symptom": "Fever reported" if id == "CH02" else "",
			"last_ration": "", "portions_served": 0, "first_help_date": "",
		}
	run._open_turn(1)
	return run


func snapshot() -> Dictionary:
	var people: Array[Dictionary] = []
	for id: String in RunContent.HOUSEHOLD_IDS:
		var person: Dictionary = _people[id].duplicate()
		person["condition"] = _condition(person.weariness) if person.presence != "Deceased" else ""
		people.append(person)
	return {
		"turn": _turn.duplicate(true), "phase": _phase, "token": _token(),
		"stock": _stock.duplicate(), "people": people, "flags": _flags.duplicate(),
		"encounter": _encounter.duplicate(true), "result": _result.duplicate(true),
		"history": _history.duplicate(true), "entry_events": _entry_events.duplicate(true),
	}


func preview_action(action_id: String, token: String, recipient_ids: Array = []) -> Dictionary:
	if token != _token():
		return _blocked("stale_action", "This decision has already changed.")
	if not recipient_ids.is_empty() and action_id != COMMIT_RATIONS:
		return _blocked("invalid_action", "Only ration actions take recipients.")
	match _phase:
		Phase.ENCOUNTER:
			if _encounter.get("read_only", false) and action_id == CONTINUE:
				return {"ok": true, "read_only": true}
			for choice: Dictionary in _encounter.actions:
				if choice.id == action_id:
					return _preview_choice(choice)
		Phase.ENCOUNTER_RESULT:
			if action_id == CONTINUE:
				return {"ok": true}
		Phase.RATIONS:
			if action_id == COMMIT_RATIONS:
				return _preview_rations(recipient_ids)
		Phase.TURN_CLOSE:
			if action_id == CONTINUE:
				var next_turn := _content.turn(_turn_number + 1)
				if next_turn.is_empty() or _content.encounter(next_turn.encounter_id).is_empty():
					return _blocked("content_unavailable", "The next entry is unavailable.")
				return {"ok": true}
	return _blocked("invalid_action", "That action is unavailable on this page.")


func commit_action(action_id: String, token: String, recipient_ids: Array = []) -> Dictionary:
	var preview := preview_action(action_id, token, recipient_ids)
	if not preview.ok:
		return preview

	match _phase:
		Phase.ENCOUNTER:
			if preview.get("read_only", false):
				_continue_read_only_encounter()
			else:
				_apply_choice(preview)
		Phase.ENCOUNTER_RESULT:
			_phase = Phase.RATIONS
			_result = {}
		Phase.RATIONS:
			_apply_rations(preview)
		Phase.TURN_CLOSE:
			_open_turn(_turn_number + 1)
	_revision += 1
	return {"ok": true, "phase": _phase, "token": _token(), "result": _result.duplicate(true)}


func _open_turn(number: int) -> void:
	_turn_number = number
	_turn = _content.turn(number)
	_encounter = _content.encounter(_turn.encounter_id)
	_phase = Phase.ENCOUNTER
	_result = {}
	_entry_events.clear()
	if number == 4:
		_people["CH02"].symptom = "Visible signs passed"
	_resolve_entry_follow_ups()


func _resolve_entry_follow_ups() -> void:
	for entry_id: String in _turn.entry_ids:
		var follow_up := _content.follow_up(entry_id)
		if follow_up.is_empty():
			continue
		var previous_event := _history_event(entry_id)
		if not previous_event.is_empty():
			_entry_events.append(previous_event)
			continue
		var eligible := true
		for flag: String in follow_up.requires_flags:
			if not _flags.has(flag):
				eligible = false
				break
		if not eligible:
			continue

		var actual_deltas: Dictionary = {}
		for person_id: String in follow_up.weariness_deltas:
			if not _people.has(person_id) or _people[person_id].presence != "Home":
				continue
			var before: int = _people[person_id].weariness
			var after := clampi(before + int(follow_up.weariness_deltas[person_id]), 0, MAX_WEARINESS)
			_people[person_id].weariness = after
			actual_deltas[person_id] = after - before
		var entry_event := {
			"kind": "follow_up", "source_id": entry_id, "date": _turn.start_date,
			"title": _turn.title, "record_label": follow_up.record_label,
			"line": follow_up.line.duplicate(true), "stock_deltas": {},
			"weariness_deltas": actual_deltas,
		}
		_entry_events.append(entry_event.duplicate(true))
		_history.append(entry_event.duplicate(true))


func _history_event(source_id: String) -> Dictionary:
	for record: Dictionary in _history:
		if record.get("source_id", "") == source_id:
			return record.duplicate(true)
	return {}


func _continue_read_only_encounter() -> void:
	var record := {
		"kind": "read_only_encounter", "source_id": _encounter.id,
		"date": _turn.start_date, "title": _turn.title,
	}
	_history.append(record)
	_result = {}
	_phase = Phase.RATIONS


func _preview_choice(choice: Dictionary) -> Dictionary:
	for flag: String in choice.requires_flags:
		if not _flags.has(flag):
			return _blocked("missing_flag", "An earlier decision is required.")
	for item_id: String in choice.requires_stock:
		if _stock[item_id] < choice.requires_stock[item_id]:
			return _blocked("insufficient_stock", "The required supply is unavailable.")
	for person_id: String in choice.get("requires_weariness_below", {}):
		var threshold := int(choice.requires_weariness_below[person_id])
		if _people[person_id].weariness >= threshold:
			return _blocked(
				"weariness_too_high",
				"%s is too exhausted to prepare the work." % HOUSEHOLD[person_id]
			)
	var stock_deltas: Dictionary = {}
	for item_id: String in choice.stock_costs:
		var cost := int(choice.stock_costs[item_id])
		if _stock[item_id] < cost:
			return _blocked("insufficient_stock", "There is not enough of the required supply.")
		stock_deltas[item_id] = -cost
	var weariness_deltas: Dictionary = {}
	for id: String in choice.weariness_deltas:
		var before: int = _people[id].weariness
		weariness_deltas[id] = clampi(before + int(choice.weariness_deltas[id]), 0, MAX_WEARINESS) - before
	return {
		"ok": true, "action_id": choice.id, "label": choice.label, "preview_text": choice.preview,
		"stock_deltas": stock_deltas, "weariness_deltas": weariness_deltas,
		"set_flags": choice.set_flags.duplicate(), "reaction": choice.reaction.duplicate(),
	}


func _apply_choice(preview: Dictionary) -> void:
	for id: String in preview.stock_deltas:
		_stock[id] += preview.stock_deltas[id]
	for id: String in preview.weariness_deltas:
		_people[id].weariness += preview.weariness_deltas[id]
	for flag: String in preview.set_flags:
		_flags[flag] = true
	_result = {
		"kind": "encounter", "source_id": _encounter.id, "date": _turn.start_date,
		"title": _turn.title, "action_id": preview.action_id, "response": preview.label,
		"stock_deltas": preview.stock_deltas, "weariness_deltas": preview.weariness_deltas,
		"flags_set": preview.set_flags.duplicate(), "reaction": preview.reaction,
	}
	_history.append(_result)
	_phase = Phase.ENCOUNTER_RESULT


func _preview_rations(recipient_ids: Array) -> Dictionary:
	var selected: Dictionary = {}
	for id: Variant in recipient_ids:
		if not id is String or not _people.has(id) or selected.has(id):
			return _blocked("invalid_recipients", "Choose each household member at most once.")
		if _people[id].presence != "Home":
			return _blocked("recipient_unavailable", "Only household members who are home can be served.")
		selected[id] = true
	var food_left: int = _stock[FOOD] - selected.size()
	if food_left < 0:
		return _blocked("insufficient_food", "There are not enough portions for this selection.")
	var rows: Array[Dictionary] = []
	for id: String in RunContent.HOUSEHOLD_IDS:
		var person: Dictionary = _people[id]
		var row := {"id": id, "name": person.name, "status": person.presence}
		if person.presence == "Home":
			var served := selected.has(id)
			var before: int = person.weariness
			var after := clampi(before + (-1 if served else 2), 0, MAX_WEARINESS)
			row.merge({
				"status": "Served" if served else "Unserved", "weariness_before": before,
				"weariness_after": after, "needs_help": after == MAX_WEARINESS,
				"first_help": after == MAX_WEARINESS and person.first_help_date.is_empty(),
			}, true)
		rows.append(row)
	return {"ok": true, "rows": rows, "food_spent": selected.size(), "food_left": food_left}


func _apply_rations(preview: Dictionary) -> void:
	_stock[FOOD] = preview.food_left
	var date: String = _turn.end_date
	for row: Dictionary in preview.rows:
		var person: Dictionary = _people[row.id]
		person.last_ration = row.status
		if not row.has("weariness_after"):
			continue
		person.weariness = row.weariness_after
		if row.status == "Served":
			person.portions_served += 1
		if row.first_help:
			person.first_help_date = date
			_history.append({
				"kind": "first_help", "source_id": "%s.help" % row.id,
				"date": date, "person_id": row.id,
			})
	_result = {
		"kind": "rations", "source_id": "%s.rations" % _turn.id, "date": date, "title": _turn.title,
		"rows": preview.rows, "food_spent": preview.food_spent, "food_left": preview.food_left,
	}
	_history.append(_result)
	_phase = Phase.TURN_CLOSE


func _token() -> String:
	return "%d:%d" % [get_instance_id(), _revision]


static func _blocked(code: String, reason: String) -> Dictionary:
	return {"ok": false, "code": code, "reason": reason}


static func _condition(weariness: int) -> String:
	if weariness <= 2:
		return "Managing"
	if weariness <= 5:
		return "Tired"
	if weariness < MAX_WEARINESS:
		return "Worn down"
	return "Exhausted"
