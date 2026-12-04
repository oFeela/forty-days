class_name RunState
extends RefCounted

## A run is created on Begin. Views read snapshots and submit actions with the
## token shown by their current snapshot. Opening a view has no gameplay effect.
enum Phase { ENCOUNTER, ENCOUNTER_RESULT, RATIONS, TURN_CLOSE, CITY_MAP, NIGHT_RUN, SCAVENGING_REPORT, ENDING }

const CONTINUE := "continue"
const COMMIT_RATIONS := "commit_rations"
const SEE_MORNING := "see_morning"
const MORNING_LABEL := "29 October 1665 · Morning after Day 40"
const FOOD := "IT01"
const COIN := "IT02"
const START_STOCK := {"IT01": 12, "IT02": 2, "IT03": 1, "IT04": 1, "IT05": 1, "IT06": 1}
const ITEM_NAMES := {
	"IT01": "Food", "IT02": "Coin", "IT03": "Lamp oil", "IT04": "Vinegar",
	"IT05": "Wool blanket", "IT06": "Mending kit",
}
const HOUSEHOLD := {"CH01": "Margaret", "CH02": "Thomas", "CH03": "Nell"}
const START_WEARINESS := {"CH01": 1, "CH02": 3, "CH03": 1}
const MAX_WEARINESS := 8
const MAX_ILLNESS := 3
const OPEN_MAP := "open_map"
const STAY := "stay_inside"
const DEPART := "depart"
const RETURN := "return_home"
const TRAVELERS := {
	"CH01": {"capacity": 3, "speed": 2.7, "sight": 1.0, "description": "Steady pace · 3 bundles. If Margaret dies, her ledger ends."},
	"CH02": {"capacity": 4, "speed": 2.5, "sight": 1.0, "description": "Slower · 4 bundles. Exposure is more likely to bring his fever back."},
	"CH03": {"capacity": 2, "speed": 3.1, "sight": 0.78, "description": "Quick and harder to see · 2 bundles. Nell is a child. Fever can take her life."},
}
const THOMAS := "CH02"
## Why a choice is locked, in words that point back to the earlier decision.
const MISSING_FLAG_REASONS := {
	"word_sent_to_baker": "You didn’t ask the baker to keep work for you.",
	"parish_follow_up_requested": "You didn’t ask the parish to check on you.",
	"joan_helped": "You didn’t help Joan.",
}

var _content: RunContent
var _content_path: String = RunContent.DEFAULT_PATH
var _stock := START_STOCK.duplicate()
var _people: Dictionary = {}
var _flags: Dictionary = {}
var _history: Array[Dictionary] = []
var _entry_events: Array[Dictionary] = []
var _turn: Dictionary
var _turn_number := 0
var _t4_fever_persisted := false
var _t8_held_on_entry := false
var _encounter: Dictionary
var _phase := Phase.ENCOUNTER
var _result: Dictionary = {}
var _revision := 0
var _outing: Dictionary = {}
var _map_used := false
var _breach_reported := false
var _trip_rng := RandomNumberGenerator.new()
var _forced_trip_roll := 0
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
	run._content_path = content_path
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
	return {
		"turn": _turn.duplicate(true), "phase": _phase, "token": _token(),
		"stock": _stock.duplicate(), "people": _public_people(), "flags": _flags.duplicate(),
		"encounter": _encounter.duplicate(true), "result": _result.duplicate(true),
		"history": _history.duplicate(true), "entry_events": _entry_events.duplicate(true),
		"map_available": _can_open_map(), "outing": _outing.duplicate(true),
		"districts": _content.districts.duplicate(true) if _phase in [Phase.CITY_MAP, Phase.NIGHT_RUN] else {},
		"margin": _content.margins[_turn_number - 1], "clearance_held": _clearance_held,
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


func preview_action(action_id: String, token: String, recipient_ids: Array = [], details: Dictionary = {}) -> Dictionary:
	if token != _token():
		return _blocked("stale_action", "This decision has already changed.")
	if not recipient_ids.is_empty() and action_id != COMMIT_RATIONS:
		return _blocked("invalid_action", "Only ration actions take recipients.")
	if not details.is_empty() and action_id not in [DEPART, RETURN]:
		return _blocked("invalid_action", "Unexpected trip details.")
	match _phase:
		Phase.ENCOUNTER:
			if _encounter.get("read_only", false) and action_id == CONTINUE:
				return {"ok": true, "read_only": true}
			for choice: Dictionary in _encounter.actions:
				if choice.id == action_id:
					return _preview_choice(choice)
		Phase.ENCOUNTER_RESULT, Phase.SCAVENGING_REPORT:
			if action_id == CONTINUE:
				return {"ok": true}
		Phase.CITY_MAP:
			if action_id == STAY:
				return {"ok": true}
			if action_id == DEPART:
				return _preview_departure(details)
		Phase.NIGHT_RUN:
			if action_id == RETURN:
				return _preview_return(details)
		Phase.RATIONS:
			if action_id == OPEN_MAP and _can_open_map():
				return {"ok": true}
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


func commit_action(action_id: String, token: String, recipient_ids: Array = [], details: Dictionary = {}) -> Dictionary:
	var preview := preview_action(action_id, token, recipient_ids, details)
	if not preview.ok:
		return preview

	match _phase:
		Phase.ENCOUNTER:
			if preview.get("read_only", false):
				_continue_read_only_encounter()
			else:
				_apply_choice(preview)
				if _critical_illness_was_ignored(preview):
					_record_death(THOMAS, _turn.start_date)
					_finish_after_losses(_turn.start_date)
		Phase.ENCOUNTER_RESULT:
			_phase = Phase.RATIONS
			_result = {}
		Phase.CITY_MAP:
			if action_id == STAY:
				_phase = Phase.RATIONS
			else:
				_outing = {"person": details.person, "district": details.district}
				_people[details.person].presence = "Away"
				_phase = Phase.NIGHT_RUN
		Phase.NIGHT_RUN:
			_settle_outing(details, preview.packed)
		Phase.SCAVENGING_REPORT:
			_phase = Phase.RATIONS
			_result = {}
		Phase.RATIONS:
			if action_id == OPEN_MAP:
				_map_used = true
				_phase = Phase.CITY_MAP
			else:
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
	if not _people.values().any(func(p: Dictionary) -> bool: return p.presence == "Home"):
		return "END06"
	if _people["CH01"].presence == "Deceased":
		return "END05"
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
		"cleared": ending_id not in ["END04", "END05", "END06"] and not _clearance_held, "stock": _stock.duplicate(),
		"people": people, "exhausted": exhausted,
		"saved_reserve": _stock[COIN] == START_STOCK[COIN], "work_booked": _flags.has("work_booked"),
		"first_request": _history_event("E01"),
		"weekly_bill": _content.encounter("E07").evidence_panel,
		"follow_ups": _history.filter(func(record: Dictionary) -> bool: return record.kind == "follow_up").duplicate(true),
		"trip_journal": _history.filter(
			func(record: Dictionary) -> bool: return record.kind == "scavenging"
		).duplicate(true),
	}
	_phase = Phase.ENDING


func _record_death(id: String, date: String) -> void:
	var person: Dictionary = _people[id]
	person.presence = "Deceased"
	person.symptom = ""
	_clearance_held = true
	var line := "%s died during the night. Pike took the name to the parish." % person.name
	_history.append({"kind": "death", "source_id": id + ".death", "date": date,
		"person_id": id, "record_label": line})


func _finish_after_losses(date: String) -> bool:
	var ending_id := _ending_id()
	if ending_id not in ["END04", "END05", "END06"]:
		return false
	var heading: String = {"END04": "Thomas died", "END05": "Margaret died", "END06": "The house is empty"}[ending_id]
	_finish_with_ending(date, "%s · %s" % [heading, _date_label(date)])
	return true


func _date_label(date: String) -> String:
	var month := "September" if date.substr(5, 2) == "09" else "October"
	return "%d %s 1665" % [int(date.right(2)), month]


func reload_language() -> void:
	var updated := RunContent.load_file(_content_path)
	if updated == null:
		return
	_content = updated
	if _turn_number >= 1:
		_turn = _content.turn(_turn_number)
		_encounter = _content.encounter(_turn.encounter_id)
		_apply_turn_dialogue_adaptations(_turn_number, _t4_fever_persisted, _t8_held_on_entry)


func _apply_turn_dialogue_adaptations(number: int, fever_persisted: bool, held_on_entry: bool) -> void:
	if number == 4 and fever_persisted:
		_encounter.dialogue[0].text = GameText.ui("state.t4_fever_persists", "The fever has not left me. It feels sharper tonight.")
		_encounter.note = GameText.ui("state.t4_note_persists", "The fever has not eased. No one knows which way it will go.")
	if number == 8 and held_on_entry:
		_encounter.dialogue = [{"speaker_id": "CH04", "text": GameText.ui("state.t8_clearance_held", "The examiner has held the clearance. I must bring him another account of this house.")}]
	if _people["CH03"].presence != "Home":
		_adapt_for_nells_absence()
	if _people["CH01"].presence != "Home":
		_adapt_for_margarets_absence()
	var thomas_now: Dictionary = _people[THOMAS]
	var critical_line: Dictionary = _encounter.get("critical_line", {})
	if thomas_now.presence == "Home" and thomas_now.illness_stage >= MAX_ILLNESS and not critical_line.is_empty():
		_encounter.dialogue.append(critical_line.duplicate(true))


func _open_turn(number: int) -> void:
	_turn_number = number
	_map_used = false
	_outing.clear()
	_turn = _content.turn(number)
	_encounter = _content.encounter(_turn.encounter_id)
	_phase = Phase.ENCOUNTER
	_result = {}
	_entry_events.clear()
	var thomas: Dictionary = _people[THOMAS]
	var thomas_fever_before: int = thomas.illness_stage
	var held_before_flare := _breach_reported or _people.values().any(func(p): return p.presence == "Deceased" or (p.presence == "Home" and p.illness_stage > 0))
	_t4_fever_persisted = number == 4 and thomas_fever_before > 0
	_t8_held_on_entry = number == 8 and held_before_flare
	if number in [4, 6, 8] and thomas.presence == "Home":
		if thomas.illness_stage == 0:
			_set_illness_stage(1)
		_clearance_held = true
	_resolve_entry_follow_ups()
	_apply_turn_dialogue_adaptations(number, _t4_fever_persisted, _t8_held_on_entry)


## When the keeper of the book has left, Pike records the surviving household.
func _adapt_for_margarets_absence() -> void:
	_turn.opening_line = "Pike sets down what he hears from the house."
	_encounter.dialogue = _encounter.dialogue.filter(func(line): return line.speaker_id != "CH01" and not "Margaret" in line.text)
	if _encounter.dialogue.is_empty():
		_encounter.dialogue.append({"speaker_id": "CH04", "text": "I put my ear to the boards and wait for an answer."})
	_encounter.erase("critical_line")
	_encounter.erase("conditional_dialogue")
	for choice: Dictionary in _encounter.actions:
		if choice.reaction.speaker_id == "CH01" or "Margaret" in choice.reaction.text:
			choice.reaction = {"speaker_id": "CH04", "text": "I set it down in the book before I make my rounds."}
		if choice.id == "E08.B":
			choice.label = "Ask Pike to keep watch over Thomas"
			_encounter.prompt = "What should Pike enter in the book?"


func _adapt_for_nells_absence() -> void:
	_encounter.dialogue = _encounter.dialogue.filter(func(line): return line.speaker_id != "CH03" and not "Nell" in line.text)
	if _encounter.id == "E06":
		_encounter.dialogue = [{"speaker_id": "CH02", "text": "The boards are cold. Could you bring the blanket?"}]
		_encounter.prompt = "How will you keep the cold out?"
	elif _encounter.id == "E05":
		_encounter.prompt = "What will you do while the lane is quiet?"
	for choice: Dictionary in _encounter.actions:
		if choice.id == "E05.A" or choice.id == "E06.C":
			choice.reaction = {"speaker_id": "CH01", "text": "I draw my chair closer to the lamp."}
		if choice.id == "E06.C":
			choice.label = "Light the lamp and sit with Thomas"
		if choice.id in ["E03.A", "E03.B"]:
			choice.reaction = {"speaker_id": "CH05", "text": "I’ll remember what you spared for me."}


func _can_open_map() -> bool:
	return _phase == Phase.RATIONS and _turn_number >= 2 and _turn_number <= 7 and not _map_used


func _preview_departure(details: Dictionary) -> Dictionary:
	if not _content.districts.has(details.get("district")) or not _people.has(details.get("person")):
		return _blocked("invalid_route", "Choose a district and a traveller.")
	var p: Dictionary = _people[details.person]
	if p.presence != "Home":
		return _blocked("absent", "%s · %s" % [p.name, p.presence])
	if p.illness_stage >= MAX_ILLNESS or p.weariness >= 7:
		return _blocked("unfit", GameText.ui("state.unfit", "%s cannot walk the lanes with critical fever or Weariness 7–8.") % p.name)
	return {"ok": true}


func _preview_return(d: Dictionary) -> Dictionary:
	if d.get("outcome") not in ["escaped", "caught", "dawn"] or not d.get("notice") is bool \
			or not d.get("exposure") is int or d.exposure < 0 or d.exposure > 100 or not d.get("caches") is Array:
		return _blocked("invalid_return", "Incomplete account of the night.")
	var district: Dictionary = _content.districts[_outing.district]
	var seen := {}
	var space: int = TRAVELERS[_outing.person].capacity
	for index: Variant in d.caches:
		if not index is int or index < 0 or index >= district.loot.size() or seen.has(index):
			return _blocked("invalid_cache", "Unknown or repeated cache.")
		if space <= 0:
			return _blocked("over_capacity", "There is no room for another item.")
		var amount := mini(space, district.loot[index].amount)
		seen[index] = amount
		space -= amount
	return {"ok": true, "packed": seen}


func _settle_outing(d: Dictionary, packed: Dictionary) -> void:
	var id: String = _outing.person
	var district: Dictionary = _content.districts[_outing.district]
	var traveler: Dictionary = _people[id]
	traveler.presence = "Home"
	var caught: bool = d.outcome == "caught"
	var escaped: bool = d.outcome == "escaped"
	var deltas := {}
	var notes: Array[String] = []
	if caught:
		_breach_reported = true
		_clearance_held = true
		notes.append(GameText.ui("state.scav_caught", "The watch brought %s back empty-handed. Pike reported the breach. Clearance is held.") % traveler.name)
	elif not escaped:
		notes.append(GameText.ui("state.scav_dawn", "The watch changed. %s dropped the bundles and slipped home at dawn.") % traveler.name)
	elif d.caches.is_empty():
		notes.append(GameText.ui("state.scav_empty", "The latch lifted quietly. No provisions came back."))
	else:
		notes.append(GameText.ui("state.scav_home", "The latch lifted quietly. The bundles are in the cupboard."))
	var weariness := _change_weariness(id, 3 if caught else 1)
	if d.exposure > 0:
		var chance := mini(95, d.exposure + (15 if id == THOMAS else 0))
		var roll := _forced_trip_roll if _forced_trip_roll > 0 else _trip_rng.randi_range(1, 100)
		if roll <= chance:
			_set_illness_stage(traveler.illness_stage + 1, id)
			notes.append(GameText.ui("state.scav_shiver", "On the second night %s began to shiver. %s.") % [traveler.name, traveler.symptom])
	if escaped:
		for index: int in d.caches:
			var cache: Dictionary = district.loot[index]
			if cache.item == "remedy":
				var patient := traveler
				for member: Dictionary in _people.values():
					if member.presence == "Home" and member.illness_stage > patient.illness_stage:
						patient = member
				if patient.illness_stage > 0:
					_set_illness_stage(patient.illness_stage - 1, patient.id)
					notes.append(GameText.ui("state.herbs_eased", "The herbs eased %s’s fever by one stage (a game rule, not a historical cure).") % patient.name)
				else:
					notes.append(GameText.ui("state.herbs_none", "The herbs scented the room. No one had a fever."))
			else:
				_stock[cache.item] += packed[index]
				deltas[cache.item] = deltas.get(cache.item, 0) + packed[index]
	var date := Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(_turn.start_date) + 2 * RunContent.SECONDS_PER_DAY)
	_result = {"kind": "scavenging", "source_id": _turn.id + ".outing", "title": "Scavenging Report",
		"date": date, "record_label": "%s · %s · Returned after two nights" % [traveler.name, district.name],
		"outcome": d.outcome, "exposure": d.exposure, "note": " ".join(notes),
		"stock_deltas": deltas, "weariness_deltas": {id: weariness}, "evidence_ids": district.evidence_ids.duplicate()}
	if escaped and d.notice:
		_result["street_notice"] = district.notice
	_history.append(_result.duplicate(true))
	_outing.clear()
	_phase = Phase.SCAVENGING_REPORT


func _change_weariness(id: String, delta: int) -> int:
	var before: int = _people[id].weariness
	_people[id].weariness = clampi(before + delta, 0, MAX_WEARINESS)
	return _people[id].weariness - before


func _set_illness_stage(stage: int, id: String = THOMAS) -> void:
	var person: Dictionary = _people[id]
	var previous: int = person.illness_stage
	person.illness_stage = clampi(stage, 0, MAX_ILLNESS)
	_clearance_held = _breach_reported or _people.values().any(func(p): return p.presence == "Deceased" or (p.presence == "Home" and p.illness_stage > 0))
	if person.illness_stage == MAX_ILLNESS and previous < MAX_ILLNESS:
		person.critical_since_turn = _turn_number
	elif person.illness_stage < MAX_ILLNESS:
		person.critical_since_turn = -1
	person.symptom = ["Fever eased", "Fever reported", "Fever worsening", "Critical fever"][person.illness_stage]


func _critical_illness_was_ignored(preview: Dictionary) -> bool:
	if _encounter.id not in ["E02", "E04", "E05", "E06", "E07", "E08"]:
		return false
	var thomas: Dictionary = _people[THOMAS]
	return int(preview.get("illness_delta", 0)) >= 0 \
		and int(preview.get("illness_stage_before", 0)) >= MAX_ILLNESS \
		and int(thomas.critical_since_turn) < _turn_number


func _resolve_ration_crises(date: String, rows: Array) -> void:
	for row: Dictionary in rows:
		var person: Dictionary = _people[row.id]
		if person.presence != "Home":
			continue
		var last_watch := _turn_number == RunContent.TURN_COUNT
		if row.get("fatal_fever", false) or (last_watch and row.id == THOMAS and person.illness_stage == MAX_ILLNESS):
			row["died"] = true
			_record_death(row.id, date)
			continue
		if person.weariness < MAX_WEARINESS:
			person.crisis_since_turn = -1
			continue
		if person.crisis_since_turn < 0 and not last_watch:
			person.crisis_since_turn = _turn_number
			continue
		if row.id == THOMAS or person.illness_stage > 0:
			row["died"] = true
			_record_death(row.id, date)
		else:
			row["left"] = true
			person.presence = "Left"
			person.symptom = ""
			_history.append({
				"kind": "departure", "source_id": "%s.departed" % row.id, "date": date,
				"person_id": row.id, "record_label": "%s left to seek a life beyond the shut house." % person.name,
			})


func _resolve_entry_follow_ups() -> void:
	for entry_id: String in _turn.entry_ids:
		var follow_up := _content.follow_up(entry_id)
		if follow_up.is_empty():
			continue
		if entry_id == "F06" and _people["CH03"].presence != "Home":
			follow_up.line.text = "I have come back. Shall I sit by the door a while?"
			follow_up.record_label = "Joan returned to the house."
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
	if choice.id == "E08.A" and _people["CH01"].presence != "Home":
		return _blocked("absent", "Margaret is no longer here to take the work.")
	if _people["CH03"].presence != "Home" and "Nell" in choice.label:
		return _blocked("absent", "Nell is no longer in the house.")
	for flag: String in choice.requires_flags:
		if not _flags.has(flag):
			var flag_key: String = {"word_sent_to_baker": "state.flag_baker", "parish_follow_up_requested": "state.flag_parish", "joan_helped": "state.flag_joan"}.get(flag, "")
			var reason: String = MISSING_FLAG_REASONS.get(flag, "This depends on an earlier choice you didn’t make.")
			if not flag_key.is_empty():
				reason = GameText.ui(flag_key, reason)
			return _blocked("missing_flag", reason)
	for item_id: String in choice.requires_stock:
		if _stock[item_id] < choice.requires_stock[item_id]:
			return _blocked("insufficient_stock", "You don’t have what this needs.")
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
			return _blocked("insufficient_stock", "You don’t have enough for this.")
		stock_deltas[item_id] = -cost
	var illness_before: int = _people[THOMAS].illness_stage
	var illness_delta := clampi(illness_before + int(choice.get("illness_delta", 0)), 0, MAX_ILLNESS) - illness_before
	var weariness_deltas: Dictionary = {}
	for id: String in choice.weariness_deltas:
		if _people[id].presence != "Home":
			continue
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
			row["fever"] = person.illness_stage
			row["crisis_due"] = person.crisis_since_turn >= 0 or _turn_number == 8
			var before: int = person.weariness
			var illness_load := 0
			if person.illness_stage >= 2:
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
		if row.id != THOMAS and person.illness_stage > 0:
			if row.status == "Served":
				_set_illness_stage(person.illness_stage - 1, row.id)
			elif person.illness_stage == MAX_ILLNESS:
				if person.critical_since_turn < _turn_number or _turn_number == 8:
					row["fatal_fever"] = true
			else:
				_set_illness_stage(person.illness_stage + 1, row.id)
			row["fever_after"] = person.illness_stage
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
	_resolve_ration_crises(date, preview.rows)
	if not _finish_after_losses(date):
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
