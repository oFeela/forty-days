extends RefCounted

const PANEL := preload("res://scenes/house/modal_panel.gd")
const STOCK := {
	"IT01": [preload("res://assets/ui/icons/ui02_food.png"), "portions"],
	"IT02": [preload("res://assets/ui/icons/ui02_coin.png"), "units"],
	"IT03": [preload("res://assets/ui/icons/ui02_lamp_oil.png"), "uses"],
	"IT04": [preload("res://assets/ui/icons/ui02_vinegar.png"), "uses"],
	"IT05": [preload("res://assets/ui/icons/ui02_wool_blanket.png"), ""],
	"IT06": [preload("res://assets/ui/icons/ui02_mending_kit.png"), ""],
}
# const STOCK := preload("res://scenes/shared/stock_view.gd")
const ENTRY := preload("res://scenes/ledger/watch_entry.gd")
const WATCH_DATES := "His visible signs passed on 30 September. The examiner counts 1–28 October as the rest of the watch."


static func build(target: String, snapshot: Dictionary) -> Dictionary:
	match target:
		"ST01":
			if snapshot.phase == RunState.Phase.ENDING:
				return _detail("Door", "The door is open. The watch is done." if snapshot.result.cleared else "Clearance pending.")
			return _detail("Door", "Pike keeps the key. He says a red cross and a printed plea face the street.")
		"ST02":
			return {"title": "Cupboard", "body": _supplies(snapshot.stock), "reading_height": 440}
		"ST03":
			return _detail("Bed", _bed_copy(snapshot))
		"ST04":
			return _detail("Window", "One roof, a strip of sky, and whatever noise reaches the glass.")
	for person: Dictionary in snapshot.people:
		if person.id == target:
			return {"title": person.name, "body": _person(person), "reading_height": 0}
	return {}


static func _detail(title: String, copy: String) -> Dictionary:
	return {"title": title, "body": PANEL.label(copy), "reading_height": 0}


static func _bed_copy(snapshot: Dictionary) -> String:
	if snapshot.phase == RunState.Phase.ENDING and snapshot.result.id == "END01":
		return "Thomas is standing by the threshold."
	var thomas: Dictionary = snapshot.people[1]
	if thomas.presence == "Away":
		return "His bed is empty. You keep looking at the door."
	if thomas.presence == "Deceased":
		return "The bed is empty again."
	if snapshot.clearance_held:
		return "Thomas has a new fever. Pike has told the examiner."
	if thomas.symptom == "Fever reported":
		return "The fever is still on your mind."
	return WATCH_DATES


static func _supplies(stock: Dictionary) -> Control:
	var body := VBoxContainer.new()
	body.add_theme_constant_override(&"separation", 9)
	for id: String in RunContent.ITEM_IDS:
		var item: Array = STOCK[id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 12)
		body.add_child(row)
		var icon := TextureRect.new()
		icon.texture = item[0]
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(32, 32)
		icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
		var prose := VBoxContainer.new()
		prose.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(prose)
		var unit: String = item[1]
		if stock[id] == 1:
			unit = unit.trim_suffix("s")
		var amount := ("%d %s" % [stock[id], unit]).strip_edges()
		prose.add_child(PANEL.label("%s · %s" % [RunState.ITEM_NAMES[id], amount]))
		body.add_child(STOCK.row(id, stock[id], false, true))
	return body


static func _person(person: Dictionary) -> Control:
	var body := VBoxContainer.new()
	body.add_theme_constant_override(&"separation", 8)
	if person.presence == "Deceased":
		body.add_child(PANEL.label("Deceased"))
		return body
	if person.presence == "Away":
		body.add_child(PANEL.label("Away"))
		body.add_child(PANEL.label("Weariness · %d/%d" % [person.weariness, RunState.MAX_WEARINESS]))
		return body
	var portrait := ENTRY.portrait(person.id, 128)
	if portrait != null:
		body.add_child(portrait)
	body.add_child(PANEL.label("Weariness · %d/%d · %s" % [person.weariness, RunState.MAX_WEARINESS, person.condition]))
	if not person.symptom.is_empty():
		body.add_child(PANEL.label(person.symptom))
	if person.symptom in ["Visible signs passed", "First fever passed"]:
		body.add_child(PANEL.label(WATCH_DATES))
	if not person.first_help_date.is_empty():
		body.add_child(PANEL.label("Needed help during the watch"))
	if person.last_ration in ["Served", "Unserved"]:
		body.add_child(PANEL.label("Last ration · %s" % person.last_ration))
	return body
