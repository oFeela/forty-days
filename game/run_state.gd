class_name RunState
extends RefCounted

## A run is created on Begin. Views read snapshots and submit actions with the
## token shown by their current snapshot. Opening a view has no gameplay effect.
enum Phase { ENCOUNTER, ENCOUNTER_RESULT, RATIONS, TURN_CLOSE, TRIP_CHOICE, TRIP_RESULT, ENDING }

const CONTINUE := "continue"
const COMMIT_RATIONS := "commit_rations"
const SEE_MORNING := "see_morning"
const MORNING_LABEL := "29 October 1665 · Morning after Day 40"
const FOOD := "IT01"
const COIN := "IT02"
const START_STOCK := {"IT01": 18, "IT02": 2, "IT03": 1, "IT04": 1, "IT05": 1, "IT06": 1}
const ITEM_NAMES := {
	"IT01": "Food", "IT02": "Coin", "IT03": "Lamp oil", "IT04": "Vinegar",
	"IT05": "Wool blanket", "IT06": "Mending kit",
}
const HOUSEHOLD := {"CH01": "Margaret", "CH02": "Thomas", "CH03": "Nell"}
const START_WEARINESS := {"CH01": 1, "CH02": 3, "CH03": 1}
const MAX_WEARINESS := 8
const MAX_ILLNESS := 3
const KEEP_THOMAS := "X05.A"
const SEND_THOMAS := "X05.B"
const THOMAS := "CH02"
## Why a choice is locked, in words that point back to the earlier decision.
const MISSING_FLAG_REASONS := {
	"word_sent_to_baker": "You didn't ask the baker to keep work for you.",
	"parish_follow_up_requested": "You didn't ask the parish to check on you.",
	"joan_helped": "You didn't help Joan.",
}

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
var _trip_data: Dictionary
var _trip_rng := RandomNumberGenerator.new()
var _forced_trip_roll := 0
var _trip_outcome := ""
var _clearance_held := false


## A forced roll of 1–100 is available to development tests. Zero uses the run's RNG.
static func start_new(content_path: String = RunContent.DEFAULT_PATH, forced_trip_roll := 0) -> RunState:
	if forced_trip_roll < 0 or forced_trip_roll > 100:
		push_error("A forced trip roll must be from 1 to 100.")
		return null
	var content := RunContent.load_file(content_path)
	if content == null:
		return null
	var run := RunState.new()
	run._content = content
	run._trip_data = content.trip()
	run._forced_trip_roll = forced_trip_roll
	run._trip_rng.randomize()
	for id: String in RunContent.HOUSEHOLD_IDS:
		run._people[id] = {
			"id": id, "name": HOUSEHOLD[id], "presence": "Home",
			"weariness": START_WEARINESS[id], "symptom": "Fever reported" if id == THOMAS else "",
			"illness_stage": 1 if id == THOMAS else 0, "critical_since_turn": -1,
			"crisis_since_turn": -1,
			"last_ration": "", "portions_served": 0, "first_help_date": "",
		}
	run._open_turn(1)
	return run


func snapshot() -> Dictionary:
	var trip: Dictionary = {}
	if _phase == Phase.TRIP_CHOICE:
		trip = _trip_data.decision.duplicate(true)
		trip["odds"] = []
		var previous_max := 0
		for band: Dictionary in _trip_data.outcomes:
			var maximum := int(band.max_roll)
			trip.odds.append({"percent": maximum - previous_max, "label": band.label})
			previous_max = maximum
	return {
		"turn": _turn.duplicate(true), "phase": _phase, "token": _token(),
		"stock": _stock.duplicate(), "people": _public_people(), "flags": _flags.duplicate(),
		"encounter": _encounter.duplicate(true), "result": _result.duplicate(true),
		"history": _history.duplicate(true), "entry_events": _entry_events.duplicate(true),
		"trip": trip, "clearance_held": _clearance_held,
	}


func _public_people() -> Array[Dictionary]:
	var people: Array[Dictionary] = []
	for id: String in RunContent.HOUSEHOLD_IDS:
		var person: Dictionary = _people[id].duplicate()
		person.erase("critical_since_turn")
		person.erase("crisis_since_turn")
		if person.presence in ["Deceased", "Left"]:
			person.erase("weariness")
			person.erase("last_ration")
			person["condition"] = ""
		else:
			person["condition"] = condition_label(person.weariness)
		people.append(person)
	return people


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
		Phase.ENCOUNTER_RESULT, Phase.TRIP_RESULT:
			if action_id == CONTINUE:
				return {"ok": true}
		Phase.TRIP_CHOICE:
			return _preview_trip_choice(action_id)
		Phase.RATIONS:
			if action_id == COMMIT_RATIONS:
				return _preview_rations(recipient_ids)
		Phase.TURN_CLOSE:
			if _turn_number == 8:
				if action_id == SEE_MORNING:
					return {"ok": true}
				return _blocked("invalid_action", "Open the morning after the final close.")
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
				if _critical_illness_was_ignored(preview):
					_end_watch_for_thomas(_turn.start_date)
		Phase.ENCOUNTER_RESULT:
			_phase = Phase.TRIP_CHOICE if _encounter.id == "E05" else Phase.RATIONS
			_result = {}
		Phase.TRIP_CHOICE:
			_apply_trip_choice(action_id)
		Phase.TRIP_RESULT:
			_phase = Phase.RATIONS
			_result = {}
		Phase.RATIONS:
			_apply_rations(preview)
		Phase.TURN_CLOSE:
			if action_id == SEE_MORNING:
				_finish_watch()
			else:
				_open_turn(_turn_number + 1)
	_revision += 1
	return {"ok": true, "phase": _phase, "token": _token(), "result": _result.duplicate(true)}


func _finish_watch() -> void:
	if _people[THOMAS].illness_stage > 0:
		_clearance_held = true
	_finish_with_ending("1665-10-29", MORNING_LABEL)


func _ending_id() -> String:
	if _people[THOMAS].presence == "Deceased":
		return "END04"
	var present_count := 0
	for person: Dictionary in _people.values():
		if person.presence == "Home":
			present_count += 1
	if present_count == 3:
		return "END01"
	if present_count == 2:
		return "END02"
	return "END03"


func _finish_with_ending(date: String, date_label: String) -> void:
	var people := _public_people()
	var exhausted: Array[String] = []
	for person: Dictionary in people:
		if person.get("weariness", -1) == MAX_WEARINESS:
			exhausted.append(person.name)
	var ending_id := _ending_id()
	_result = {
		"kind": "ending", "id": ending_id, "date": date, "date_label": date_label,
		"cleared": ending_id != "END04" and not _clearance_held, "stock": _stock.duplicate(),
		"people": people, "exhausted": exhausted,
		"saved_reserve": _stock[COIN] == START_STOCK[COIN], "work_booked": _flags.has("work_booked"),
		"first_request": _history_event("E01"),
		"weekly_bill": _content.encounter("E07").evidence_panel,
		"follow_ups": _history.filter(func(record: Dictionary) -> bool: return record.kind == "follow_up").duplicate(true),
		"trip_journal": _history.filter(
			func(record: Dictionary) -> bool: return record.kind in ["trip_decision", "trip_observation"]
		).duplicate(true),
	}
	_phase = Phase.ENDING


func _end_watch_for_thomas(date: String) -> void:
	var thomas: Dictionary = _people[THOMAS]
	if thomas.presence == "Deceased":
		return
	thomas.presence = "Deceased"
	thomas.symptom = ""
	_clearance_held = true
	_history.append({
		"kind": "death", "source_id": "thomas_death", "date": date,
		"record_label": "Thomas died after the fever worsened.",
		"dialogue": [{"speaker_id": "CH01", "text": "Thomas died in the night. Pike has gone to tell the parish."}],
	})
	_finish_with_ending(date, "Thomas died · %s" % _date_label(date))


func _date_label(date: String) -> String:
	var month := "September" if date.substr(5, 2) == "09" else "October"
	return "%d %s 1665" % [int(date.right(2)), month]


func _open_turn(number: int) -> void:
	_turn_number = number
	_turn = _content.turn(number)
	_encounter = _content.encounter(_turn.encounter_id)
	_phase = Phase.ENCOUNTER
	_result = {}
	_entry_events.clear()
	var thomas: Dictionary = _people[THOMAS]
	if number in [4, 6, 8] and thomas.presence == "Home":
		if thomas.illness_stage == 0:
			_set_illness_stage(1)
		_clearance_held = true
	_resolve_trip_entry()
	_resolve_entry_follow_ups()
	if number == 8 and (_clearance_held or _people[THOMAS].illness_stage > 0):
		var key := "held_deceased" if _people[THOMAS].presence == "Deceased" else "held_alive"
		var entry: Dictionary = _trip_data[key]
		_encounter.dialogue = entry.dialogue.duplicate(true)
	var thomas_now: Dictionary = _people[THOMAS]
	var critical_line: Dictionary = _encounter.get("critical_line", {})
	if thomas_now.presence == "Home" and thomas_now.illness_stage >= MAX_ILLNESS and not critical_line.is_empty():
		_encounter.dialogue.append(critical_line.duplicate(true))


func _preview_trip_choice(action_id: String) -> Dictionary:
	if action_id == KEEP_THOMAS:
		return {"ok": true}
	if action_id != SEND_THOMAS:
		return _blocked("invalid_action", "That action is unavailable on this page.")
	var thomas: Dictionary = _people[THOMAS]
	if thomas.presence != "Home" or thomas.illness_stage >= MAX_ILLNESS:
		return _blocked("trip_unavailable", "Thomas needs to be home and able to stand before he can go.")
	if thomas.weariness > 5:
		return _blocked("weariness_too_high", "Thomas needs Weariness 5 or below to go.")
	return {"ok": true}


func _apply_trip_choice(action_id: String) -> void:
	var sent := action_id == SEND_THOMAS
	var choice: Dictionary = _trip_data.decision.choices[1 if sent else 0]
	var deltas: Dictionary = {}
	_trip_outcome = "stayed"
	if sent:
		var roll := _forced_trip_roll if _forced_trip_roll > 0 else _trip_rng.randi_range(1, 100)
		for band: Dictionary in _trip_data.outcomes:
			if roll <= int(band.max_roll):
				_trip_outcome = band.id
				break
		deltas[THOMAS] = _change_weariness(THOMAS, 2)
		_people[THOMAS].presence = "Away"
	_result = {
		"kind": "trip_decision", "source_id": "X05", "title": _trip_data.decision.title,
		"date": _turn.start_date, "action_id": choice.id, "response": choice.label,
		"reaction": choice.reaction.duplicate(true), "stock_deltas": {}, "weariness_deltas": deltas,
		"evidence_ids": _trip_data.decision.get("evidence_ids", []).duplicate(),
	}
	_history.append(_result)
	_phase = Phase.TRIP_RESULT


func _resolve_trip_entry() -> void:
	if _trip_outcome.is_empty() or _trip_outcome == "stayed" or _turn_number < 6:
		return
	var id := "X%02d" % _turn_number
	var previous := _history_event(id)
	if not previous.is_empty():
		_entry_events.append(previous)
		return
	var thomas: Dictionary = _people[THOMAS]
	var record: Dictionary
	var title: String
	var stock_deltas: Dictionary = {}
	var weariness_deltas: Dictionary = {}
	match id:
		"X06":
			title = "The Return"
			thomas.presence = "Home"
			_sync_thomas_symptom()
			if _trip_outcome == "caught":
				record = _trip_data.return_caught
				weariness_deltas[THOMAS] = _change_weariness(THOMAS, 2)
			else:
				record = _trip_data.return_food
				_stock[FOOD] += 3
				stock_deltas[FOOD] = 3
		"X07":
			if _trip_outcome not in ["illness", "critical"]:
				return
			title = "Fever Again"
			record = _trip_data.new_fever
			_set_illness_stage(MAX_ILLNESS if _trip_outcome == "critical" else maxi(thomas.illness_stage, 2))
			weariness_deltas[THOMAS] = _change_weariness(THOMAS, 2)
			_clearance_held = true
		"X08":
			if _trip_outcome != "critical":
				return
			title = "Fever Worsens"
			record = _trip_data.critical_fever
		_:
			return
	var event := {
		"kind": "trip_observation", "source_id": id, "title": title, "date": _turn.start_date,
		"record_label": record.record_label, "dialogue": record.dialogue.duplicate(true),
		"stock_deltas": stock_deltas, "weariness_deltas": weariness_deltas,
		"evidence_ids": record.get("evidence_ids", []).duplicate(),
	}
	if id == "X06":
		event["cue"] = {"audio_id": "SFX02", "caption": "[A knock at the door.]"}
	_entry_events.append(event)
	_history.append(event)


func _change_weariness(id: String, delta: int) -> int:
	var before: int = _people[id].weariness
	_people[id].weariness = clampi(before + delta, 0, MAX_WEARINESS)
	return _people[id].weariness - before


func _set_illness_stage(stage: int) -> void:
	var thomas: Dictionary = _people[THOMAS]
	var previous: int = thomas.illness_stage
	thomas.illness_stage = clampi(stage, 0, MAX_ILLNESS)
	_clearance_held = thomas.illness_stage > 0
	if thomas.illness_stage == MAX_ILLNESS and previous < MAX_ILLNESS:
		thomas.critical_since_turn = _turn_number
	elif thomas.illness_stage < MAX_ILLNESS:
		thomas.critical_since_turn = -1
	_sync_thomas_symptom()


func _sync_thomas_symptom() -> void:
	var thomas: Dictionary = _people[THOMAS]
	match int(thomas.illness_stage):
		0: thomas.symptom = "Fever eased"
		1: thomas.symptom = "Fever reported"
		2: thomas.symptom = "Fever worsening"
		3: thomas.symptom = "Critical fever"


func _critical_illness_was_ignored(preview: Dictionary) -> bool:
	if _encounter.id not in ["E02", "E04", "E05", "E06", "E07", "E08"]:
		return false
	var thomas: Dictionary = _people[THOMAS]
	return int(preview.get("illness_delta", 0)) >= 0 \
		and int(preview.get("illness_stage_before", 0)) >= MAX_ILLNESS \
		and int(thomas.critical_since_turn) < _turn_number


func _resolve_weariness_crises(date: String) -> bool:
	for id: String in RunContent.HOUSEHOLD_IDS:
		var person: Dictionary = _people[id]
		if person.presence != "Home":
			continue
		if person.weariness < MAX_WEARINESS:
			person.crisis_since_turn = -1
			continue
		if person.crisis_since_turn < 0:
			if _turn_number < RunContent.TURN_COUNT:
				person.crisis_since_turn = _turn_number
				continue
		if _turn_number <= person.crisis_since_turn and _turn_number < RunContent.TURN_COUNT:
			continue
		if id == THOMAS:
			_end_watch_for_thomas(date)
			return true
		person.presence = "Left"
		person.symptom = ""
		_history.append({
			"kind": "departure", "source_id": "%s.departed" % id, "date": date,
			"person_id": id, "record_label": "%s left to seek a life beyond the shut house." % person.name,
		})
	return false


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
			actual_deltas[person_id] = _change_weariness(person_id, int(follow_up.weariness_deltas[person_id]))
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
		"dialogue": _encounter.dialogue.duplicate(true),
		"evidence_ids": _encounter.get("evidence_ids", []).duplicate(),
	}
	if _encounter.has("record_label"):
		record["record_label"] = _encounter.record_label
	if _encounter.has("note"):
		record["note"] = _encounter.note
	_history.append(record)
	_result = {}
	_phase = Phase.RATIONS


func _preview_choice(choice: Dictionary) -> Dictionary:
	for flag: String in choice.requires_flags:
		if not _flags.has(flag):
			return _blocked("missing_flag", MISSING_FLAG_REASONS.get(flag, "This depends on an earlier choice you didn't make."))
	for item_id: String in choice.requires_stock:
		if _stock[item_id] < choice.requires_stock[item_id]:
			return _blocked("insufficient_stock", "You don't have what this needs.")
	for person_id: String in choice.get("requires_weariness_below", {}):
		var threshold := int(choice.requires_weariness_below[person_id])
		if _people[person_id].weariness >= threshold:
			return _blocked(
				"weariness_too_high",
				"%s is too worn out for this." % HOUSEHOLD[person_id]
			)
	var stock_deltas: Dictionary = {}
	for item_id: String in choice.stock_costs:
		var cost := int(choice.stock_costs[item_id])
		if _stock[item_id] < cost:
			return _blocked("insufficient_stock", "You don't have enough for this.")
		stock_deltas[item_id] = -cost
	var illness_before: int = _people[THOMAS].illness_stage
	var illness_delta := clampi(illness_before + int(choice.get("illness_delta", 0)), 0, MAX_ILLNESS) - illness_before
	var weariness_deltas: Dictionary = {}
	for id: String in choice.weariness_deltas:
		var before: int = _people[id].weariness
		weariness_deltas[id] = clampi(before + int(choice.weariness_deltas[id]), 0, MAX_WEARINESS) - before
	return {
		"ok": true, "action_id": choice.id, "label": choice.label, "preview_text": choice.preview,
		"stock_deltas": stock_deltas, "weariness_deltas": weariness_deltas,
		"illness_delta": illness_delta, "illness_stage_before": illness_before,
		"set_flags": choice.set_flags.duplicate(), "reaction": choice.reaction.duplicate(),
	}


func _apply_choice(preview: Dictionary) -> void:
	for id: String in preview.stock_deltas:
		_stock[id] += preview.stock_deltas[id]
	for id: String in preview.weariness_deltas:
		_people[id].weariness += preview.weariness_deltas[id]
	for flag: String in preview.set_flags:
		_flags[flag] = true
	if preview.illness_delta != 0:
		_set_illness_stage(_people[THOMAS].illness_stage + int(preview.illness_delta))
	_result = {
		"kind": "encounter", "source_id": _encounter.id, "date": _turn.start_date,
		"title": _turn.title, "action_id": preview.action_id, "response": preview.label,
		"stock_deltas": preview.stock_deltas, "weariness_deltas": preview.weariness_deltas,
		"illness_delta": preview.illness_delta,
		"flags_set": preview.set_flags.duplicate(), "reaction": preview.reaction,
		"evidence_ids": _encounter.get("evidence_ids", []).duplicate(),
	}
	if _encounter.has("evidence_panel"):
		_result["evidence_panel"] = _encounter.evidence_panel.duplicate(true)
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
			var illness_load := 0
			if id == THOMAS and person.illness_stage >= 2:
				illness_load = 2 if person.illness_stage >= MAX_ILLNESS else 1
			var after := clampi(before + (-1 if served else 1) + illness_load, 0, MAX_WEARINESS)
			row.merge({
				"status": "Served" if served else "Unserved", "weariness_before": before,
				"weariness_after": after, "needs_help": after == MAX_WEARINESS,
				"illness_load": illness_load,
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
	if _turn_number == RunContent.TURN_COUNT and _people[THOMAS].illness_stage >= MAX_ILLNESS:
		_end_watch_for_thomas(date)
	elif not _resolve_weariness_crises(date):
		_phase = Phase.TURN_CLOSE


func _token() -> String:
	return "%d:%d" % [get_instance_id(), _revision]


static func _blocked(code: String, reason: String) -> Dictionary:
	return {"ok": false, "code": code, "reason": reason}


static func condition_label(weariness: int) -> String:
	if weariness <= 2:
		return "Managing"
	if weariness <= 5:
		return "Tired"
	if weariness < MAX_WEARINESS:
		return "Worn down"
	return "Exhausted"
