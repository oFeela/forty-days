class_name RunContent
extends RefCounted

const DEFAULT_PATH := "res://data/watch.json"
const ITEM_IDS := ["IT01", "IT02", "IT03", "IT04", "IT05", "IT06"]
const HOUSEHOLD_IDS := ["CH01", "CH02", "CH03"]
const STATION_IDS := ["ST01", "ST02", "ST03", "ST04", "ST05"]
const SPEAKER_IDS := ["CH01", "CH02", "CH03", "CH04", "CH05"]
const FLAG_IDS := ["parish_follow_up_requested", "word_sent_to_baker", "joan_helped", "work_booked"]
const ENTRY_SCHEDULE := {5: ["F05"], 6: ["X06", "F06"], 7: ["X07"], 8: ["X08"]}
const TURN_COUNT := 8
const DAYS_PER_TURN := 5
const FIRST_DATE := "1665-09-19"
const SECONDS_PER_DAY := 86400

var _turns: Array
var _encounters: Dictionary
var _follow_ups: Dictionary
var _trip: Dictionary


static func load_file(path: String = DEFAULT_PATH) -> RunContent:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Cannot open watch content '%s': %s" % [path, error_string(FileAccess.get_open_error())])
		return null
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK:
		push_error("%s:%d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return null
	var error := validate(json.data)
	if not error.is_empty():
		push_error("%s: %s" % [path, error])
		return null

	var content := RunContent.new()
	content._turns = json.data.turns
	for encounter: Dictionary in json.data.encounters:
		content._encounters[encounter.id] = encounter
	for follow_up: Dictionary in json.data.get("follow_ups", []):
		content._follow_ups[follow_up.id] = follow_up
	content._trip = json.data.get("trip", {})
	return content


func turn(number: int) -> Dictionary:
	if number < 1 or number > _turns.size():
		return {}
	return _turns[number - 1].duplicate(true)


func encounter(id: String) -> Dictionary:
	var record: Dictionary = _encounters.get(id, {})
	return record.duplicate(true)


func follow_up(id: String) -> Dictionary:
	var record: Dictionary = _follow_ups.get(id, {})
	return record.duplicate(true)


func trip() -> Dictionary:
	return _trip.duplicate(true)


## The calendar can reference encounters that will be authored in a later task.
## Every encounter supplied in the file is validated before a run can be created.
static func validate(data: Variant) -> String:
	if not data is Dictionary or data.get("schema_version") != 1:
		return "Expected watch content schema version 1."
	var turns: Variant = data.get("turns")
	var encounters: Variant = data.get("encounters")
	if not turns is Array or turns.size() != TURN_COUNT or not encounters is Array:
		return "Expected eight calendar turns and an encounters array."
	var first_timestamp := Time.get_unix_time_from_datetime_string(FIRST_DATE)
	var stations: Dictionary = {}
	for i in range(TURN_COUNT):
		var turn_data: Variant = turns[i]
		var turn_number := i + 1
		var encounter_id := "E%02d" % turn_number
		var day_offset := i * DAYS_PER_TURN
		var start_date := Time.get_date_string_from_unix_time(first_timestamp + day_offset * SECONDS_PER_DAY)
		var end_date := Time.get_date_string_from_unix_time(first_timestamp + (day_offset + DAYS_PER_TURN - 1) * SECONDS_PER_DAY)
		if not turn_data is Dictionary or turn_data.get("id") != "T%02d" % turn_number \
				or turn_data.get("encounter_id") != encounter_id:
			return "Turn %d must use T%02d and %s." % [turn_number, turn_number, encounter_id]
		if turn_data.get("start_day") != day_offset + 1 or turn_data.get("end_day") != day_offset + DAYS_PER_TURN \
				or turn_data.get("start_date") != start_date or turn_data.get("end_date") != end_date:
			return "Turn %d has an invalid five-day interval." % turn_number
		if turn_data.get("station_id") not in STATION_IDS or turn_data.get("entry_ids") != ENTRY_SCHEDULE.get(turn_number, []):
			return "Turn %d has an invalid station or entry schedule." % turn_number
		if not _text(turn_data.get("title")) or not _text(turn_data.get("opening_line")) \
				or not _text(turn_data.get("date_label")) or not _text(turn_data.get("tint")):
			return "Turn %d is missing presentation fields." % turn_number
		if turn_data.has("room_cue"):
			var cue: Variant = turn_data.room_cue
			if not cue is Dictionary or not _text(cue.get("audio_id")) or not _text(cue.get("caption")):
				return "Turn %d has an invalid room cue." % turn_number
		stations[encounter_id] = turn_data.station_id

	var seen: Dictionary = {}
	for record: Variant in encounters:
		if not record is Dictionary or not stations.has(record.get("id")) or seen.has(record.get("id")):
			return "Unknown or duplicate encounter ID."
		var id: String = record.id
		if record.get("station_id") != stations[id] or not _valid_dialogue(record.get("dialogue")):
			return "%s has an invalid station or dialogue." % id
		if not _valid_conditional_dialogue(record.get("conditional_dialogue", [])):
			return "%s has invalid conditional dialogue." % id
		var issue := _validate_actions(id, record.get("actions"), record.get("read_only", false))
		if not issue.is_empty():
			return issue
		seen[id] = true
	var follow_ups: Variant = data.get("follow_ups", [])
	if not follow_ups is Array:
		return "Expected a follow_ups array."
	var seen_follow_ups: Dictionary = {}
	for record: Variant in follow_ups:
		if not record is Dictionary:
			return "Expected a complete follow-up record."
		var id: Variant = record.get("id")
		var turn_number: Variant = record.get("turn_number")
		if not id is String or seen_follow_ups.has(id) \
				or not (turn_number is int or turn_number is float):
			return "Follow-up has an invalid ID or turn number."
		if turn_number != int(turn_number) or turn_number < 1 or turn_number > TURN_COUNT:
			return "Follow-up has an invalid ID or turn number."
		var scheduled_turn: Dictionary = turns[int(turn_number) - 1]
		if id not in scheduled_turn.get("entry_ids", []):
			return "%s is not scheduled on its declared turn." % id
		if not _refs(record.get("requires_flags"), FLAG_IDS) \
				or not _valid_line(record.get("line")) \
				or not _text(record.get("record_label")) \
				or not _counts(record.get("weariness_deltas"), HOUSEHOLD_IDS, -8, 8):
			return "%s has invalid follow-up content or effects." % id
		seen_follow_ups[id] = true
	if not seen.has("E01"):
		return "E01 is required to start the watch."
	if not seen.has("E05") and not data.has("trip"):
		return ""
	return _validate_trip(data.get("trip"))


static func _validate_trip(trip_data: Variant) -> String:
	if not trip_data is Dictionary:
		return "Expected a trip record."
	var decision: Variant = trip_data.get("decision")
	if not decision is Dictionary or decision.get("id") != "X05" \
			or not _text(decision.get("title")) or not _valid_dialogue(decision.get("dialogue")) \
			or not _text(decision.get("note")):
		return "X05 has an invalid decision record."
	var choices: Variant = decision.get("choices")
	if not choices is Array or choices.size() != 2:
		return "X05 requires a Stay choice and a Send choice."
	for i in range(choices.size()):
		var choice: Variant = choices[i]
		var id := "X05.%s" % String.chr(65 + i)
		if not choice is Dictionary or choice.get("id") != id \
				or not _text(choice.get("label")) or not _valid_line(choice.get("reaction")):
			return "Expected a complete choice record for %s." % id
	var outcomes: Variant = trip_data.get("outcomes")
	var bands := {"safe": 55, "caught": 80, "illness": 95, "fatal": 100}
	if not outcomes is Array or outcomes.size() != bands.size():
		return "Expected all four X05 outcome bands."
	for i in range(outcomes.size()):
		var band: Variant = outcomes[i]
		var id: String = bands.keys()[i]
		if not band is Dictionary or band.get("id") != id or band.get("max_roll") != bands[id] \
				or not _text(band.get("label")):
			return "Invalid X05 band for %s." % id
	for key: String in ["return_food", "return_caught", "new_fever", "death", "held_alive", "held_deceased"]:
		var record: Variant = trip_data.get(key)
		if not record is Dictionary or not _text(record.get("record_label")) \
				or not _valid_dialogue(record.get("dialogue")):
			return "Invalid trip entry for %s." % key
	return ""


static func _validate_actions(encounter_id: String, actions: Variant, read_only: Variant) -> String:
	if not read_only is bool:
		return "%s has an invalid read_only setting." % encounter_id
	if not actions is Array or (encounter_id == "E01" and actions.size() != 2) \
			or (read_only and not actions.is_empty()) or (not read_only and actions.is_empty()):
		return "%s has an invalid actions array." % encounter_id
	for i in range(actions.size()):
		var action: Variant = actions[i]
		var id := "%s.%s" % [encounter_id, String.chr(65 + i)]
		if not action is Dictionary or action.get("id") != id or not _text(action.get("label")) \
				or not action.get("preview") is String or not _valid_line(action.get("reaction")):
			return "Expected a complete action record for %s." % id
		if not _refs(action.get("requires_flags"), FLAG_IDS) or not _refs(action.get("set_flags"), FLAG_IDS):
			return "%s references an unknown or duplicate flag." % id
		if not _counts(action.get("requires_stock"), ITEM_IDS, 1, 21) \
				or not _counts(action.get("stock_costs"), ITEM_IDS, 1, 21) \
				or not _counts(action.get("requires_weariness_below", {}), HOUSEHOLD_IDS, 1, 8) \
				or not _counts(action.get("weariness_deltas"), HOUSEHOLD_IDS, -8, 8):
			return "%s has invalid stock or Weariness effects." % id
	return ""


static func _valid_dialogue(lines: Variant) -> bool:
	if not lines is Array or lines.is_empty():
		return false
	for line: Variant in lines:
		if not _valid_line(line):
			return false
	return true


static func _valid_conditional_dialogue(lines: Variant) -> bool:
	if not lines is Array:
		return false
	var seen: Dictionary = {}
	for entry: Variant in lines:
		if not entry is Dictionary or entry.get("flag") not in FLAG_IDS \
				or not entry.get("when_set") is bool or not _valid_line(entry.get("line")):
			return false
		var key := "%s:%s" % [entry.flag, entry.when_set]
		if seen.has(key):
			return false
		seen[key] = true
	return true


static func _valid_line(line: Variant) -> bool:
	return line is Dictionary and line.get("speaker_id") in SPEAKER_IDS and _text(line.get("text"))


static func _refs(values: Variant, allowed: Array) -> bool:
	if not values is Array:
		return false
	var seen: Dictionary = {}
	for value: Variant in values:
		if value not in allowed or seen.has(value):
			return false
		seen[value] = true
	return true


static func _counts(values: Variant, allowed: Array, minimum: int, maximum: int) -> bool:
	if not values is Dictionary:
		return false
	for key: Variant in values:
		var value: Variant = values[key]
		if key not in allowed or not (value is int or value is float) \
				or value < minimum or value > maximum or value != int(value):
			return false
	return true


static func _text(value: Variant) -> bool:
	return value is String and not value.strip_edges().is_empty()
