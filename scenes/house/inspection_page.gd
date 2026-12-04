extends RefCounted

const PANEL := preload("res://scenes/house/modal_panel.gd")
const STOCK := preload("res://scenes/shared/stock_view.gd")
const ENTRY := preload("res://scenes/ledger/watch_entry.gd")
const WATCH_DATES := "The examiner counts from Thomas’s last visible signs. A returning fever may move the release date."


static func build(target: String, snapshot: Dictionary) -> Dictionary:
	match target:
		"ST01":
			if snapshot.phase == RunState.Phase.ENDING:
				return _detail("Door", GameText.ui("room.inspect.door_open", "The door is open. The watch is done.") if snapshot.result.cleared else GameText.ui("room.inspect.door_held", "Clearance pending."))
			return _detail("Door", GameText.ui("room.inspect.door_closed", "Pike keeps the key. Outside, a red cross and a printed plea mark the house."))
		"ST02":
			return {"title": "Cupboard", "body": _supplies(snapshot.stock), "reading_height": 0}
		"ST03":
			return _detail("Bed", _bed_copy(snapshot))
		"ST04":
			return _detail("Window", GameText.ui("room.inspect.window", "The roofs nearly touch. A narrow strip of sky shows between them."))
	for person: Dictionary in snapshot.people:
		if person.id == target:
			return {"title": person.name, "body": _person(person), "reading_height": 0}
	return {}


static func _detail(title: String, copy: String) -> Dictionary:
	return {"title": title, "body": PANEL.label(copy), "reading_height": 0}


static func _bed_copy(snapshot: Dictionary) -> String:
	if snapshot.phase == RunState.Phase.ENDING and snapshot.result.id == "END01" and snapshot.result.cleared:
		return GameText.ui("room.inspect.bed_threshold", "Thomas is standing by the threshold.")
	var thomas: Dictionary = snapshot.people[1]
	if thomas.presence == "Away":
		return GameText.ui("room.inspect.bed_away", "His bed is empty. You keep looking at the door.")
	if thomas.presence == "Left":
		return GameText.ui("room.inspect.bed_left", "Thomas left to seek help beyond the shut house.")
	if thomas.presence == "Deceased":
		return GameText.ui("room.inspect.bed_dead", "The bed is empty again.")
	if thomas.illness_stage >= 3:
		return GameText.ui("room.inspect.bed_3", "Thomas cannot keep his eyes open. The fever has grown dangerous.")
	if thomas.illness_stage == 2:
		return GameText.ui("room.inspect.bed_2", "The fever comes harder now. Thomas needs someone beside him.")
	if thomas.illness_stage == 1:
		return GameText.ui("room.inspect.bed_1", "Thomas is feverish. You keep watch beside the bed.")
	return GameText.ui("room.inspect.watch_dates", WATCH_DATES)


static func _supplies(stock: Dictionary) -> Control:
	var body := VBoxContainer.new()
	body.add_theme_constant_override(&"separation", 9)
	for id: String in RunContent.ITEM_IDS:
		body.add_child(STOCK.row(id, stock[id], false, true))
	return body


static func _person(person: Dictionary) -> Control:
	var body := VBoxContainer.new()
	body.add_theme_constant_override(&"separation", 8)
	if person.presence == "Deceased":
		body.add_child(PANEL.label("Deceased"))
		return body
	if person.presence == "Left":
		body.add_child(PANEL.label(GameText.ui("room.inspect.left_house", "Left to seek help beyond the shut house.")))
		return body
	if person.presence == "Away":
		body.add_child(PANEL.label("Away"))
		body.add_child(PANEL.label("%s · %d/%d" % [GameText.ui("ledger.weariness_word", "Weariness"), person.weariness, RunState.MAX_WEARINESS]))
		return body
	var portrait := ENTRY.portrait(person.id, 128)
	if portrait != null:
		portrait.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		body.add_child(portrait)
	body.add_child(PANEL.label("%s · %d/%d · %s" % [GameText.ui("ledger.weariness_word", "Weariness"), person.weariness, RunState.MAX_WEARINESS, person.condition]))
	if not person.symptom.is_empty():
		body.add_child(PANEL.label(person.symptom))
	if person.id == RunState.THOMAS and person.symptom == "Fever eased":
		body.add_child(PANEL.label(GameText.ui("room.inspect.watch_dates", WATCH_DATES)))
	if not person.first_help_date.is_empty():
		body.add_child(PANEL.label(GameText.ui("state.needed_help", "Needed help during the watch")))
	if person.last_ration in ["Served", "Unserved"]:
		body.add_child(PANEL.label("Last ration · %s" % person.last_ration))
	return body
