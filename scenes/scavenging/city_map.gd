extends "res://scenes/scavenging/night_sheet.gd"

const PLAN := preload("res://scenes/scavenging/city_plan.gd")
signal decision(action: String, details: Dictionary)

var _period: int
var _districts: Array
var _people: Array
var _plan := PLAN.new()
var _district := OptionButton.new()
var _person := OptionButton.new()
var _lore: Label
var _risks: Label
var _goods: Label
var _walker: Label
var _send: Button
var _run: RunState
var _token: String


func configure(run: RunState, snapshot: Dictionary) -> void:
	_run = run
	_token = snapshot.token
	_period = clampi((int(snapshot.turn.id.right(2)) - 2) / 2, 0, 2)
	_districts = snapshot.districts.values()
	_people = snapshot.people
	build_sheet("London, after dark", snapshot.turn.date_label)
	mount_plan(_plan)
	_plan.configure(_districts, int(snapshot.turn.id.right(2)), snapshot.margin)
	_plan.district_selected.connect(_select_district)
	selectors.show()
	_add_picker(_district, "District")
	for d: Dictionary in _districts:
		_district.add_item(d.name)
	_district.item_selected.connect(_select_district)
	_lore = ENTRY.label("", &"PaperCaption")
	side.add_child(_lore)
	_risks = ENTRY.label("", &"SpeakerName")
	side.add_child(_risks)
	_goods = ENTRY.label("", &"PaperCaption")
	side.add_child(_goods)
	_add_picker(_person, "Traveler")
	var selected := -1
	for i in _people.size():
		var p: Dictionary = _people[i]
		var available: bool = _departure(i).ok
		var status: String = p.presence
		if p.presence == "Home":
			status = p.symptom if p.illness_stage > 0 else p.condition
			if p.weariness >= 7:
				status = "Weariness %d/8" % p.weariness
		_person.add_item("%s · %s" % [p.name, status])
		_person.set_item_disabled(i, not available)
		if not available:
			_person.set_item_tooltip(i, _departure(i).reason)
		if available and selected < 0:
			selected = i
	_person.select(selected)
	_person.item_selected.connect(_select_person)
	_walker = ENTRY.label("", &"PaperCaption")
	footnote.add_child(_walker)
	_plan.set_legend("Routes and risks are invented. The district notes cite historical sources.")
	first_focus = ENTRY.action("Stay inside", func(): decision.emit(RunState.STAY, {}))
	footer.add_child(first_focus)
	_send = ENTRY.action("", _depart)
	footer.add_child(_send)
	_select_district(0)
	var order := [first_focus, _district, _person, reading]
	if not _send.disabled:
		order.append(_send)
	focus_loop(order)


func _add_picker(picker: OptionButton, description: String) -> void:
	var row := HBoxContainer.new()
	selectors.add_child(row)
	var label := ENTRY.label(description, &"SpeakerName")
	label.custom_minimum_size.x = 82
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.theme_type_variation = &"PaperButton"
	picker.add_theme_constant_override(&"modulate_arrow", 1)
	picker.custom_minimum_size.y = 43
	picker.accessibility_name = description
	picker.fit_to_longest_item = false
	row.add_child(picker)
	var popup := picker.get_popup()
	popup.theme = preload("res://scenes/scavenging/paper_menu.tres")
	popup.about_to_popup.connect(func():
		popup.theme.set_font_size(&"font_size", &"PopupMenu", picker.get_theme_font_size(&"font_size"))
		for i in popup.item_count:
			popup.set_item_as_radio_checkable(i, false)
	)


func _departure(i: int) -> Dictionary:
	return _run.preview_action(RunState.DEPART, _token, [], {"person": _people[i].id, "district": _districts[_district.selected].id})


func _select_district(i: int) -> void:
	_district.select(i)
	_plan.selected = i
	_plan.queue_redraw()
	var d: Dictionary = _districts[i]
	reading.scroll_vertical = 0
	_lore.text = "%s\n%s [%s]" % [d.street_notes[_period], d.lore, ", ".join(d.evidence_ids)]
	_risks.text = "Patrol  %d/5     Exposure  %d/5" % [d.patrol, d.risk]
	var goods: Array[String] = []
	for cache: Dictionary in d.loot:
		var item: String = RunState.ITEM_NAMES.get(cache.item, "Fever herbs")
		if item not in goods:
			goods.append(item)
	_goods.text = "Caches · " + ", ".join(goods)
	_select_person(_person.selected)


func _select_person(i: int) -> void:
	_send.disabled = i < 0 or not _departure(i).ok
	if _send.disabled:
		_walker.text = "No one can walk the lanes. Critical fever or Weariness 7–8 keeps a traveler home."
		_send.text = "No traveler available"
		return
	var p: Dictionary = _people[i]
	_walker.text = "%s · %s Weariness %d/8. The trip adds 1 Weariness, or 3 if caught." % [p.name, RunState.TRAVELERS[p.id].description, p.weariness]
	_send.text = "Send %s for two nights" % p.name


func _depart() -> void:
	decision.emit(RunState.DEPART, {"person": _people[_person.selected].id, "district": _districts[_district.selected].id})
