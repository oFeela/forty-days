class_name RunContent
extends RefCounted

const DEFAULT_PATH := "res://data/watch.json"
const ITEM_IDS := ["IT01", "IT02", "IT03", "IT04", "IT05", "IT06"]
const HOUSEHOLD_IDS := ["CH01", "CH02", "CH03"]
const STATION_IDS := ["ST01", "ST02", "ST03", "ST04", "ST05"]
const SPEAKER_IDS := ["CH01", "CH02", "CH03", "CH04", "CH05"]
const FLAG_IDS := ["parish_follow_up_requested", "word_sent_to_baker", "joan_helped", "work_booked"]
const SOURCE_IDS := ["H01", "H02", "H03", "H04", "H05", "H06", "H07", "H08",
	"H09", "H10", "H11", "H12", "H13", "H14", "H15", "H16"]
const ACTION_TAGS := ["parish", "work", "comfort", "conserve", "gift", "message", "reusable", "evidence"]
const AUDIO_IDS := ["SFX01", "SFX02", "SFX03", "SFX04", "SFX05", "SFX06", "SFX07"]
const FALLBACK_ACTIONS := {"E01": [0, 1], "E02": [2], "E03": [2], "E04": [2], "E05": [3], "E06": [0, 1], "E07": [2], "E08": [1]}
const ENTRY_SCHEDULE := {5: ["F05"], 6: ["F06"]}
const TURN_COUNT := 8
const DAYS_PER_TURN := 5
const FIRST_DATE := "1665-09-19"
const SECONDS_PER_DAY := 86400

var _turns: Array
var _encounters: Dictionary
var _follow_ups: Dictionary
const DISTRICTS_PATH := "res://data/scavenging.json"
var districts: Dictionary = {}
var margins: Array = []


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

	var localized_watch: Dictionary = GameText.apply_watch(json.data)
	var content := RunContent.new()
	content._turns = localized_watch.turns
	for encounter: Dictionary in localized_watch.encounters:
		content._encounters[encounter.id] = encounter
	for follow_up: Dictionary in localized_watch.get("follow_ups", []):
		content._follow_ups[follow_up.id] = follow_up
	var city: Variant = JSON.parse_string(FileAccess.get_file_as_string(DISTRICTS_PATH))
	error = validate_scavenging(city)
	if not error.is_empty():
		push_error("%s: %s" % [DISTRICTS_PATH, error])
		return null
	var localized_city: Dictionary = GameText.apply_scavenging(city)
	content.margins = localized_city.margins
	for district: Dictionary in localized_city.districts:
		content.districts[district.id] = district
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


## Validate the whole watch so a bad record cannot strand a run on a later turn.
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
			if not _valid_cue(cue) or cue.get("audio_id") not in AUDIO_IDS:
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
		if record.has("critical_line") and not _valid_line(record.critical_line):
			return "%s has an invalid critical-fever line." % id
		if not _valid_evidence_refs(record) or not _valid_pairs(record.get("glossary", []), "term", "definition"):
			return "%s has invalid source references or glossary." % id
		if record.has("cue") and not _valid_cue(record.cue):
			return "%s has an invalid cue." % id
		for field in ["note", "record_label", "prompt"]:
			if (id == "E04" or record.has(field)) and not _text(record.get(field)):
				return "%s is missing its %s." % [id, field]
		if id == "E07" or record.has("evidence_panel"):
			if not _valid_evidence_panel(record.get("evidence_panel")):
				return "%s is missing its credited evidence panel." % id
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
	for id: String in stations:
		if not seen.has(id):
			return "%s is required to complete the watch." % id
	for id in ["F05", "F06"]:
		if not seen_follow_ups.has(id):
			return "%s is required to complete the watch." % id
	return ""


static func validate_scavenging(city: Variant) -> String:
	if not city is Dictionary or not city.get("districts") is Array or city.districts.size() not in [4, 5]:
		return "Expected four or five districts."
	if not city.get("margins") is Array or city.margins.size() != TURN_COUNT:
		return "Each watch needs a map note."
	for note: Variant in city.margins:
		if not _text(note):
			return "An empty map note cannot be shown."
	var seen := {}
	var citation := RegEx.create_from_string("\\bH[0-9]+\\b")
	for d: Variant in city.districts:
		if not d is Dictionary or not _text(d.get("id")) or seen.has(d.id):
			return "District ID missing or repeated."
		seen[d.id] = true
		for key in ["name", "subtitle", "lore", "notice"]:
			if not _text(d.get(key)):
				return "%s lacks %s." % [d.id, key]
		if not d.get("street_notes") is Array or d.street_notes.size() != 3 or not d.street_notes.all(_text):
			return "%s needs early, middle and late street observations." % d.id
		if not _refs(d.get("evidence_ids"), SOURCE_IDS) or d.evidence_ids.is_empty():
			return "%s has invalid sources." % d.id
		for ref: RegExMatch in citation.search_all(d.lore + " " + d.notice):
			if ref.get_string() not in d.evidence_ids:
				return "%s cites an unlisted source." % d.id
		for key in ["patrol", "risk"]:
			if not _integer(d.get(key)) or d[key] < 1 or d[key] > 5:
				return "%s has an invalid %s rating." % [d.id, key]
		if not d.get("loot") is Array or d.loot.size() < 4 or d.loot.size() > 6:
			return "%s needs four to six caches." % d.id
		for cache: Variant in d.loot:
			if not cache is Dictionary or cache.get("item") not in ["IT01", "IT02", "IT03", "IT04", "remedy"] \
					or (not _integer(cache.get("amount")) or cache.amount < 1 or cache.amount > 2) or not cache.get("tainted") is bool:
				return "%s has an invalid cache." % d.id
		var issue := _validate_lanes(d)
		if not issue.is_empty():
			return "%s: %s" % [d.id, issue]
	return ""


static func _validate_lanes(d: Dictionary) -> String:
	if not d.get("maze") is Array or d.maze.size() < 5 or d.maze.size() > 40 or not d.maze[0] is String:
		return "Invalid maze height."
	var width: int = d.maze[0].length()
	if width < 5 or width > 60:
		return "Invalid maze width."
	var streets := {}
	var markers := {}
	var entrance := Vector2i.ZERO
	for y in d.maze.size():
		var row: Variant = d.maze[y]
		if not row is String or row.length() != width:
			return "Ragged maze."
		for x in width:
			var mark: String = row[x]
			if mark == "#":
				continue
			if x == 0 or y == 0 or x == width - 1 or y == d.maze.size() - 1:
				return "Open maze boundary."
			var cell := Vector2i(x, y)
			streets[cell] = true
			if mark == "E":
				entrance = cell
			if mark in ["H", "."]:
				continue
			if mark not in ["E", "N"] and mark not in "123456".left(d.loot.size()):
				return "Unknown maze marker."
			if markers.has(mark):
				return "Repeated maze marker."
			markers[mark] = true
	if markers.size() != d.loot.size() + 2 or not "H" in "".join(d.maze):
		return "Missing entrance, notice, hazard or cache."
	var frontier: Array[Vector2i] = [entrance]
	var reached := {entrance: true}
	while not frontier.is_empty():
		var cell: Vector2i = frontier.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + step
			if streets.has(next) and not reached.has(next):
				reached[next] = true
				frontier.append(next)
	if reached.size() != streets.size():
		return "A lane is cut off from the exit."
	if not d.get("patrols") is Array or d.patrols.is_empty():
		return "Missing patrols."
	for route: Variant in d.patrols:
		if not route is Array or route.size() < 2:
			return "Invalid patrol route."
		var cells: Array[Vector2i] = []
		for pair: Variant in route:
			if not pair is Array or pair.size() != 2 or not _integer(pair[0]) or not _integer(pair[1]):
				return "Invalid patrol point."
			var cell := Vector2i(int(pair[0]), int(pair[1]))
			if not streets.has(cell):
				return "A patrol point is inside a building."
			cells.append(cell)
		for i in cells.size():
			var a := cells[i]
			var b := cells[(i + 1) % cells.size()]
			if a == b or (a.x != b.x and a.y != b.y):
				return "Patrol legs must follow a straight lane."
			while a != b:
				a += (b - a).sign()
				if not streets.has(a):
					return "Patrol crosses a building."
	return ""


static func _integer(value: Variant) -> bool:
	return (value is int or value is float) and value == int(value)


static func _validate_actions(encounter_id: String, actions: Variant, read_only: Variant) -> String:
	if not read_only is bool or read_only:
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
		if not _refs(action.get("tags"), ACTION_TAGS) or action.tags.is_empty():
			return "%s requires at least one recognised action tag." % id
		if not _counts(action.get("requires_stock"), ITEM_IDS, 1, 21) \
				or not _counts(action.get("stock_costs"), ITEM_IDS, 1, 21) \
				or not _counts(action.get("requires_weariness_below", {}), HOUSEHOLD_IDS, 1, 8) \
				or not _counts(action.get("weariness_deltas"), HOUSEHOLD_IDS, -8, 8):
			return "%s has invalid stock or Weariness effects." % id
		if action.has("illness_delta"):
			var illness_delta: Variant = action.illness_delta
			if not (illness_delta is int or illness_delta is float):
				return "%s has an invalid illness effect." % id
			var illness_value := float(illness_delta)
			if not is_finite(illness_value) or illness_value < -1.0 or illness_value > 1.0 \
					or illness_value != floor(illness_value):
				return "%s has an invalid illness effect." % id
		for reusable in ["IT05", "IT06"]:
			if action.stock_costs.has(reusable):
				return "%s cannot consume a reusable supply." % id
	for index: int in FALLBACK_ACTIONS.get(encounter_id, []):
		if index >= actions.size():
			return "%s is missing its mandatory fallback choice." % encounter_id
		var fallback: Dictionary = actions[index]
		var required: Dictionary = fallback.requires_stock
		var stock_ok := required.is_empty()
		if encounter_id == "E06":
			stock_ok = required.size() == 1 and required.get("IT05") == 1
		if not fallback.requires_flags.is_empty() or not stock_ok \
				or not fallback.stock_costs.is_empty() or not fallback.get("requires_weariness_below", {}).is_empty():
			return "%s has a gated fallback choice." % encounter_id
	return ""


static func _valid_evidence_refs(record: Dictionary) -> bool:
	return _refs(record.get("evidence_ids", []), SOURCE_IDS)


static func _valid_cue(cue: Variant) -> bool:
	return cue is Dictionary and _text(cue.get("caption")) \
		and (not cue.has("audio_id") or cue.audio_id in AUDIO_IDS) \
		and (not cue.has("audio_caption") or (cue.has("audio_id") and _text(cue.audio_caption)))


static func _valid_evidence_panel(panel: Variant) -> bool:
	return panel is Dictionary and _text(panel.get("title")) and _text(panel.get("attribution")) \
		and panel.get("figures") is Array and panel.figures.size() == 2 \
		and _valid_pairs(panel.figures, "label", "value")


static func _valid_pairs(rows: Variant, first: String, second: String) -> bool:
	if not rows is Array:
		return false
	for row: Variant in rows:
		if not row is Dictionary or not _text(row.get(first)) or not _text(row.get(second)):
			return false
	return true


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
