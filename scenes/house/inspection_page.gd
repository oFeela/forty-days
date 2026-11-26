extends RefCounted

const PANEL := preload("res://scenes/house/modal_panel.gd")
const STOCK := preload("res://scenes/shared/stock_view.gd")
const ENTRY := preload("res://scenes/ledger/watch_entry.gd")
const WATCH_DATES := "The examiner counts from Thomas's last visible signs. A returning fever may move the release date."


static func build(target: String, snapshot: Dictionary) -> Dictionary:
	match target:
		"ST01":
			if snapshot.phase == RunState.Phase.ENDING:
				return _detail("Door", "The door is open. The watch is done." if snapshot.result.cleared else "Clearance pending.")
			return _detail("Door", "Pike keeps the key. Outside, a red cross and a printed plea mark the house.")
		"ST02":
			return {"title": "Cupboard", "body": _supplies(snapshot.stock), "reading_height": 0}
		"ST03":
			return _detail("Bed", _bed_copy(snapshot))
		"ST04":
			return _detail("Window", "The roofs nearly touch. A narrow strip of sky shows between them.")
	for person: Dictionary in snapshot.people:
		if person.id == target:
			return {"title": person.name, "body": _person(person), "reading_height": 0}
	return {}


static func _detail(title: String, copy: String) -> Dictionary:
	return {"title": title, "body": PANEL.label(copy), "reading_height": 0}


static func _bed_copy(snapshot: Dictionary) -> String:
	if snapshot.phase == RunState.Phase.ENDING and snapshot.result.id == "END01" and snapshot.result.cleared:
		return "Thomas is standing by the threshold."
	var thomas: Dictionary = snapshot.people[1]
	if thomas.presence == "Away":
		return "His bed is empty. You keep looking at the door."
	if thomas.presence == "Left":
		return "Thomas left to seek help beyond the shut house."
	if thomas.presence == "Deceased":
		return "The bed is empty again."
	if snapshot.clearance_held:
		return "Thomas has a new fever. Pike has told the examiner."
	if thomas.illness_stage >= 3:
		return "Thomas cannot keep his eyes open. The fever has grown dangerous."
	if thomas.illness_stage == 2:
		return "The fever comes harder now. Thomas needs someone beside him."
	if thomas.illness_stage == 1:
		return "Thomas is feverish. You keep watch beside the bed."
	return WATCH_DATES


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
		body.add_child(PANEL.label("Left to seek a life beyond the shut house"))
		return body
	if person.presence == "Away":
		body.add_child(PANEL.label("Away"))
		body.add_child(PANEL.label("Weariness · %d/%d" % [person.weariness, RunState.MAX_WEARINESS]))
		return body
	var portrait := ENTRY.portrait(person.id, 128)
	if portrait != null:
		portrait.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		body.add_child(portrait)
	body.add_child(PANEL.label("Weariness · %d/%d · %s" % [person.weariness, RunState.MAX_WEARINESS, person.condition]))
	if not person.symptom.is_empty():
		body.add_child(PANEL.label(person.symptom))
	if person.symptom == "Fever eased":
		body.add_child(PANEL.label(WATCH_DATES))
	if not person.first_help_date.is_empty():
		body.add_child(PANEL.label("Needed help during the watch"))
	if person.last_ration in ["Served", "Unserved"]:
		body.add_child(PANEL.label("Last ration · %s" % person.last_ration))
	return body
