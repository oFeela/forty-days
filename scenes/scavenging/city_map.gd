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
var _person_selector: Button
var _person_menu_overlay: Control
var _person_menu: PanelContainer
var _person_menu_buttons: Array[Button] = []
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
	_person.theme_type_variation = &"PaperButton"
	_person.visible = false
	add_child(_person)
	_person.get_popup().theme = preload("res://scenes/scavenging/paper_menu.tres")
	_add_traveler_picker(traveler, GameText.ui("map.traveller", "Traveller"))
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
	_build_person_menu()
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
	var order := [first_focus, _district, _person_selector, reading]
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
	atlas.add_child(ENTRY.label(GameText.ui("map.disclaimer", "The routes and risks are part of the game's reconstruction."), &"PaperCaption"))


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
		popup.reset_size()
		for i in popup.item_count:
			popup.set_item_as_radio_checkable(i, false)
	)


func _add_traveler_picker(parent: VBoxContainer, description: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var label := ENTRY.label(description, &"SpeakerName")
	label.custom_minimum_size.x = LABEL_WIDTH
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	_person_selector = ENTRY.action("", _toggle_person_menu)
	_person_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_person_selector.custom_minimum_size.y = 43
	_person_selector.theme_type_variation = &"PaperButton"
	_person_selector.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_person_selector.accessibility_name = description
	row.add_child(_person_selector)


func _build_person_menu() -> void:
	_person_menu_overlay = Control.new()
	_person_menu_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_person_menu_overlay.z_index = 100
	_person_menu_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_person_menu_overlay.gui_input.connect(_person_menu_overlay_input)
	_person_menu_overlay.hide()
	add_child(_person_menu_overlay)

	_person_menu = PanelContainer.new()
	_person_menu.add_theme_stylebox_override("panel", _person.get_popup().get_theme_stylebox("panel"))
	_person_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	_person_menu_overlay.add_child(_person_menu)
	var options := VBoxContainer.new()
	options.add_theme_constant_override("separation", 2)
	_person_menu.add_child(options)
	for i in _person.item_count:
		var option := ENTRY.action(_person.get_item_text(i), _choose_traveler.bind(i))
		option.theme_type_variation = &"PaperButton"
		option.alignment = HORIZONTAL_ALIGNMENT_LEFT
		option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		option.custom_minimum_size.y = maxi(44, _person_selector.get_theme_font_size(&"font_size", &"PaperButton") + 20)
		option.disabled = _person.is_item_disabled(i)
		option.tooltip_text = _person.get_item_tooltip(i)
		options.add_child(option)
		_person_menu_buttons.append(option)
	options.custom_minimum_size.y = _person_menu_buttons.size() * (maxi(44, _person_selector.get_theme_font_size(&"font_size", &"PaperButton") + 20) + 2)
	_person_menu.custom_minimum_size.y = options.custom_minimum_size.y + 16


func _toggle_person_menu() -> void:
	if _person_menu_overlay.visible:
		_close_person_menu()
		return
	for i in _person_menu_buttons.size():
		_person_menu_buttons[i].text = _person.get_item_text(i)
		_person_menu_buttons[i].disabled = _person.is_item_disabled(i)
		_person_menu_buttons[i].tooltip_text = _person.get_item_tooltip(i)
	_person_menu.hide()
	_person_menu_overlay.show()
	await get_tree().process_frame
	_position_person_menu()
	_person_menu.show()
	for i in _person_menu_buttons.size():
		if not _person_menu_buttons[i].disabled:
			_person_menu_buttons[i].grab_focus()
			break


func _position_person_menu() -> void:
	var bounds := get_viewport_rect()
	var margin := 16.0
	var available_size := bounds.size - Vector2(margin * 2.0, margin * 2.0)
	var minimum_size := _person_menu.get_combined_minimum_size()
	var width := minf(maxf(_person_selector.size.x, minimum_size.x), available_size.x)
	_person_menu.size = Vector2(width, minf(minimum_size.y, available_size.y))
	var anchor := _person_selector.get_global_rect()
	var x := clampf(anchor.position.x, margin, maxf(margin, bounds.size.x - _person_menu.size.x - margin))
	var above := anchor.position.y - _person_menu.size.y
	var below := anchor.end.y
	var y := above if above >= margin or below + _person_menu.size.y > bounds.size.y - margin else below
	y = clampf(y, margin, maxf(margin, bounds.size.y - _person_menu.size.y - margin))
	_person_menu.position = Vector2(x, y)


func _choose_traveler(index: int) -> void:
	_person.select(index)
	_select_person(index)
	_close_person_menu()
	_person_selector.grab_focus()


func _close_person_menu() -> void:
	_person_menu_overlay.hide()
	_person_selector.grab_focus()


func _person_menu_overlay_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if not _person_menu.get_global_rect().has_point(event.position):
			_close_person_menu()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_close_person_menu()
		_person_menu_overlay.accept_event()


func _departure(i: int) -> Dictionary:
	return _run.preview_action(RunState.DEPART, _token, [], {"person": _people[i].id, "district": _districts[_district.selected].id})


func _select_district(i: int) -> void:
	_district.select(i)
	_plan.selected = i
	_plan.queue_redraw()
	var d: Dictionary = _districts[i]
	reading.scroll_vertical = 0
	_observation.text = d.street_notes[_period]
	_lore.text = d.lore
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
	if is_instance_valid(_person_selector):
		var selected_text := _person.get_item_text(i) if i >= 0 else GameText.ui("map.no_traveller", "No traveller available")
		_person_selector.text = "%s  ▾" % selected_text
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
