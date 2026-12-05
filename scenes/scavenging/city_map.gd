extends "res://scenes/scavenging/night_sheet.gd"

const PLAN := preload("res://scenes/scavenging/city_plan.gd")
const LABEL_WIDTH := 96

signal decision(action: String, details: Dictionary)

var _period: int
var _districts: Array
var _people: Array
var _plan := PLAN.new()
var _district := OptionButton.new()
var _person := OptionButton.new()
var _lore: Label
var _observation: Label
var _patrol: HBoxContainer
var _exposure: HBoxContainer
var _portrait := TextureRect.new()
var _condition: Label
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
	build_sheet(GameText.ui("map.heading", "London, after dark"), snapshot.turn.date_label)
	_build_atlas(snapshot)
	selectors.show()
	_add_picker(selectors, _district, GameText.ui("map.district", "District"))
	for d: Dictionary in _districts:
		_district.add_item(d.name)
	_district.item_selected.connect(_select_district)
	_observation = ENTRY.label("", &"CityObservation")
	side.add_child(_observation)
	side.add_child(ENTRY.rule())
	_patrol = _rating_row(GameText.ui("map.patrol", "Patrol"))
	_exposure = _rating_row(GameText.ui("map.exposure", "Exposure"))
	_goods = ENTRY.label("", &"SpeakerName")
	side.add_child(_goods)
	side.add_child(ENTRY.rule())
	_lore = ENTRY.label("", &"PaperCaption")
	side.add_child(_lore)
	var traveler := VBoxContainer.new()
	selectors.get_parent().add_child(traveler)
	traveler.add_child(ENTRY.rule())
	_add_picker(traveler, _person, GameText.ui("map.traveller", "Traveller"))
	var selected := -1
	for i in _people.size():
		var p: Dictionary = _people[i]
		var available: bool = _departure(i).ok
		var status: String = p.presence
		if p.presence == "Home":
			status = p.symptom if p.illness_stage > 0 else p.condition
			if p.weariness >= 7:
				status = "%s %d/8" % [GameText.ui("ledger.weariness_word", "Weariness"), p.weariness]
		_person.add_item("%s · %s" % [p.name, status])
		_person.set_item_disabled(i, not available)
		if not available:
			_person.set_item_tooltip(i, _departure(i).reason)
		if available and selected < 0:
			selected = i
	_person.select(selected)
	_person.item_selected.connect(_select_person)
	_build_traveler_footer()
	first_focus = ENTRY.action(GameText.ui("map.stay", "Stay inside"), func(): decision.emit(RunState.STAY, {}))
	first_focus.size_flags_horizontal = SIZE_SHRINK_END
	first_focus.size_flags_vertical = SIZE_SHRINK_CENTER
	first_focus.autowrap_mode = TextServer.AUTOWRAP_OFF
	footer.add_child(first_focus)
	_send = ENTRY.action("", _depart)
	_send.size_flags_horizontal = SIZE_SHRINK_END
	_send.size_flags_vertical = SIZE_SHRINK_CENTER
	_send.autowrap_mode = TextServer.AUTOWRAP_OFF
	_send.add_theme_stylebox_override("normal", theme.get_stylebox("pressed", "PaperButton"))
	footer.add_child(_send)
	_select_district(0)
	var order := [first_focus, _district, _person, reading]
	if not _send.disabled:
		order.append(_send)
	focus_loop(order)


func _build_atlas(snapshot: Dictionary) -> void:
	var atlas := VBoxContainer.new()
	atlas.add_theme_constant_override("separation", 7)
	mount_plan(atlas)
	_plan.size_flags_vertical = SIZE_EXPAND_FILL
	_plan.configure(_districts, int(snapshot.turn.id.right(2)))
	_plan.district_selected.connect(_select_district)
	atlas.add_child(_plan)
	atlas.add_child(ENTRY.label("“%s”" % snapshot.margin, &"CityObservation"))
	atlas.add_child(ENTRY.label(GameText.ui("map.disclaimer", "The routes and risks are fictional. Bracketed references identify the historical sources."), &"PaperCaption"))


func _rating_row(title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	side.add_child(row)
	var label := ENTRY.label(title, &"SpeakerName")
	label.custom_minimum_size.x = LABEL_WIDTH
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(label)
	var scale := HBoxContainer.new()
	scale.name = "Scale"
	scale.size_flags_horizontal = SIZE_EXPAND_FILL
	scale.size_flags_vertical = SIZE_SHRINK_CENTER
	scale.add_theme_constant_override("separation", 4)
	row.add_child(scale)
	for i in 5:
		var mark := ColorRect.new()
		mark.custom_minimum_size = Vector2(12, 7)
		mark.size_flags_horizontal = SIZE_EXPAND_FILL
		mark.mouse_filter = MOUSE_FILTER_IGNORE
		scale.add_child(mark)
	var value := ENTRY.label("", &"PaperCaption")
	value.name = "Value"
	value.autowrap_mode = TextServer.AUTOWRAP_OFF
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)
	return row


func _set_rating(row: HBoxContainer, score: int) -> void:
	for mark: ColorRect in row.get_node("Scale").get_children():
		mark.color = Color("#743d30") if mark.get_index() < score else Color("#c4af89")
	var value := row.get_node("Value") as Label
	value.text = "%d / 5" % score


func _build_traveler_footer() -> void:
	_portrait.custom_minimum_size = Vector2(66, 66)
	_portrait.texture_filter = TEXTURE_FILTER_NEAREST
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.mouse_filter = MOUSE_FILTER_IGNORE
	footer.add_child(_portrait)
	var profile := VBoxContainer.new()
	profile.size_flags_horizontal = SIZE_EXPAND_FILL
	profile.size_flags_vertical = SIZE_SHRINK_CENTER
	footer.add_child(profile)
	_condition = ENTRY.label("", &"SpeakerName")
	profile.add_child(_condition)
	_walker = ENTRY.label("", &"PaperCaption")
	profile.add_child(_walker)


func _add_picker(parent: VBoxContainer, picker: OptionButton, description: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var label := ENTRY.label(description, &"SpeakerName")
	label.custom_minimum_size.x = LABEL_WIDTH
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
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
	_observation.text = d.street_notes[_period]
	_lore.text = "%s [%s]" % [d.lore, ", ".join(d.evidence_ids)]
	_set_rating(_patrol, int(d.patrol))
	_set_rating(_exposure, int(d.risk))
	var goods: Array[String] = []
	for cache: Dictionary in d.loot:
		var item: String = RunState.ITEM_NAMES.get(cache.item, "Fever herbs")
		if item not in goods:
			goods.append(item)
	_goods.text = GameText.ui("map.caches", "Caches · %s") % ", ".join(goods)
	_select_person(_person.selected)


func _select_person(i: int) -> void:
	_send.disabled = i < 0 or not _departure(i).ok
	if _send.disabled:
		_portrait.hide()
		_condition.hide()
		_walker.text = GameText.ui("map.no_one_fit", "No one can walk the lanes. Critical fever or Weariness 7–8 keeps a traveller home.")
		_send.text = GameText.ui("map.no_traveller", "No traveller available")
		return
	var p: Dictionary = _people[i]
	var portrait_path: String = ENTRY.PORTRAITS[p.id]
	_portrait.texture = load(portrait_path) if ResourceLoader.exists(portrait_path) else null
	_portrait.visible = _portrait.texture != null
	_condition.show()
	_condition.text = GameText.ui("map.traveller_stat", "%s · Weariness %d/8 · +1 on return, +3 if caught") % [p.name, p.weariness]
	_walker.text = GameText.ui("state.traveller." + p.id, RunState.TRAVELERS[p.id].description)
	_send.text = GameText.ui("map.send", "Send %s for two nights") % p.name


func _depart() -> void:
	decision.emit(RunState.DEPART, {"person": _people[_person.selected].id, "district": _districts[_district.selected].id})
