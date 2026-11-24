extends RefCounted

const PORTRAITS := {
	"CH01": "res://assets/portraits/por01_margaret.png",
	"CH02": "res://assets/portraits/por02_thomas.png",
	"CH03": "res://assets/portraits/por03_nell.png",
	"CH04": "res://assets/portraits/por04_pike.png",
	"CH05": "res://assets/portraits/por05_joan.png",
}
const SPEAKERS := {"CH01": "Margaret", "CH02": "Thomas", "CH03": "Nell", "CH04": "Pike", "CH05": "Joan"}


static func build(snapshot: Dictionary, run: RunState, submit: Callable,
		show_room_cue: bool, show_page_cue: bool) -> Dictionary:
	var page := VBoxContainer.new()
	page.add_theme_constant_override(&"separation", 12)
	var encounter: Dictionary = snapshot.encounter
	page.add_child(label(snapshot.turn.title, &"LedgerHeading"))
	page.add_child(label(snapshot.turn.opening_line))
	if show_room_cue:
		page.add_child(label(snapshot.turn.room_cue.caption, &"PaperCaption"))
	var shown_portraits: Dictionary = {}
	for entry_event: Dictionary in snapshot.get("entry_events", []):
		if entry_event.kind == "trip_observation":
			page.add_child(label(entry_event.title, &"LedgerHeading"))
			var entry_cue: Dictionary = entry_event.get("cue", {})
			if entry_cue.has("caption"):
				page.add_child(label(entry_cue.caption, &"PaperCaption"))
			for line: Dictionary in entry_event.dialogue:
				_add_line(page, line, shown_portraits)
			page.add_child(label(entry_event.record_label, &"PaperCaption"))
			for item_id: String in entry_event.stock_deltas:
				page.add_child(label("%s  %+d" % [RunState.ITEM_NAMES[item_id], entry_event.stock_deltas[item_id]], &"PaperCaption"))
		else:
			page.add_child(label(entry_event.record_label, &"LedgerHeading"))
			_add_line(page, entry_event.line, shown_portraits)
		add_sources(page, entry_event)
		for person_id: String in entry_event.weariness_deltas:
			page.add_child(label("%s  %+d Weariness" % [
				RunState.HOUSEHOLD[person_id], entry_event.weariness_deltas[person_id],
			], &"PaperCaption"))
	var cue: Dictionary = encounter.get("cue", {})
	if not cue.get("caption", "").is_empty():
		page.add_child(label(cue.caption, &"PaperCaption"))
	for line: Dictionary in encounter.dialogue:
		_add_line(page, line, shown_portraits)
	for conditional: Dictionary in encounter.get("conditional_dialogue", []):
		var flag_is_set: bool = snapshot.flags.get(conditional.flag, false)
		if flag_is_set == conditional.when_set:
			page.add_child(label(speech(conditional.line)))
	for term: Dictionary in encounter.get("glossary", []):
		page.add_child(label("%s · %s" % [term.term, term.definition]))
	var evidence := evidence_panel(encounter)
	if evidence != null:
		if show_page_cue:
			page.add_child(label(cue.audio_caption, &"PaperCaption"))
		page.add_child(evidence)
	var first_choice: Button
	for choice: Dictionary in encounter.actions:
		var preview := run.preview_action(choice.id, snapshot.token)
		var button := action(choice.label, submit.bind(choice.id, snapshot.token))
		button.disabled = not preview.ok
		if button.disabled:
			button.accessibility_description = preview.reason
		if first_choice == null and not button.disabled:
			first_choice = button
		page.add_child(button)
		for item_id: String in choice.stock_costs:
			page.add_child(label("Spend %s · %d" % [RunState.ITEM_NAMES[item_id], choice.stock_costs[item_id]], &"PaperCaption"))
		for item_id: String in choice.requires_stock:
			if not choice.stock_costs.has(item_id):
				page.add_child(label("Use %s · reusable" % RunState.ITEM_NAMES[item_id], &"PaperCaption"))
		var weariness_deltas: Dictionary = preview.get("weariness_deltas", choice.weariness_deltas)
		for person_id: String in weariness_deltas:
			page.add_child(label("%s  %+d Weariness" % [
				RunState.HOUSEHOLD[person_id], weariness_deltas[person_id],
			], &"PaperCaption"))
		var hint: String = choice.preview if not choice.preview.is_empty() else ""
		if not preview.ok:
			hint = preview.reason if hint.is_empty() else "%s %s" % [hint, preview.reason]
		if not hint.is_empty():
			page.add_child(label(hint, &"PaperCaption"))
	if encounter.has("note"):
		page.add_child(label(encounter.note, &"PaperCaption"))
	add_sources(page, encounter)
	return {"body": page, "first_choice": first_choice, "read_only": encounter.get("read_only", false)}


static func trip_page(snapshot: Dictionary, run: RunState, submit: Callable) -> Dictionary:
	var trip: Dictionary = snapshot.trip
	var page := VBoxContainer.new()
	page.add_theme_constant_override(&"separation", 12)
	page.add_child(label(trip.title, &"LedgerHeading"))
	var shown_portraits: Dictionary = {}
	for line: Dictionary in trip.dialogue:
		_add_line(page, line, shown_portraits)
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"DocumentPanel"
	var odds := VBoxContainer.new()
	odds.add_theme_constant_override(&"separation", 5)
	odds.add_child(label("Trip outcomes", &"LedgerHeading"))
	for outcome: Dictionary in trip.odds:
		odds.add_child(label("%d%% · %s" % [outcome.percent, outcome.label]))
	panel.add_child(odds)
	page.add_child(label(trip.note, &"PaperCaption"))
	add_sources(page, trip)
	var stay: Dictionary = trip.choices[0]
	var keep_inside := action(stay.label, submit.bind(stay.id, snapshot.token))
	page.add_child(keep_inside)
	var send: Dictionary = trip.choices[1]
	page.add_child(label("Thomas +2 Weariness · Away until 14 October", &"PaperCaption"))
	var send_preview := run.preview_action(send.id, snapshot.token)
	var send_outside := action(send.label, submit.bind(send.id, snapshot.token))
	send_outside.disabled = not send_preview.ok
	page.add_child(send_outside)
	if send_outside.disabled:
		send_outside.accessibility_description = send_preview.reason
		page.add_child(label(send_preview.reason, &"PaperCaption"))
	return {"body": page, "first_choice": keep_inside, "account_context": panel}


static func reaction(snapshot: Dictionary) -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override(&"separation", 12)
	page.add_child(label(snapshot.result.title, &"LedgerHeading"))
	page.add_child(label(snapshot.result.response))
	_add_line(page, snapshot.result.reaction, {})
	for item_id: String in snapshot.result.stock_deltas:
		page.add_child(label("%s  %+d" % [RunState.ITEM_NAMES[item_id], snapshot.result.stock_deltas[item_id]]))
	for id: String in snapshot.result.weariness_deltas:
		page.add_child(label("%s  %+d Weariness" % [RunState.HOUSEHOLD[id], snapshot.result.weariness_deltas[id]]))
	var evidence := evidence_panel(snapshot.encounter)
	if evidence != null:
		page.add_child(evidence)
	add_sources(page, snapshot.result)
	return page


static func turn_close(snapshot: Dictionary) -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override(&"separation", 12)
	var result: Dictionary = snapshot.result
	var month := "September" if result.date.substr(5, 2) == "09" else "October"
	page.add_child(label("Turn complete", &"LedgerHeading"))
	page.add_child(label("Closed through %d %s 1665" % [int(result.date.right(2)), month], &"PaperDate"))
	page.add_child(label("Food spent %d  ·  Food left %d" % [result.food_spent, result.food_left]))
	for row: Dictionary in result.rows:
		page.add_child(label("%s  ·  %s" % [row.name, row.status]))
		if row.has("weariness_after"):
			page.add_child(label("Weariness  %d → %d" % [row.weariness_before, row.weariness_after], &"PaperCaption"))
		if row.get("needs_help", false):
			var message := "%s needs help getting up." if row.first_help else "%s still needs help getting up."
			page.add_child(label(message % row.name))
		if row.status == "Away":
			page.add_child(label("Thomas is still outside. You will learn what happened next turn."))
	return page


static func action(text: String, pressed: Callable) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"PaperButton"
	button.custom_minimum_size.y = 44
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.text = text
	button.pressed.connect(pressed)
	return button


static func label(text: String, variation := &"PaperLabel") -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = text
	return label


static func evidence_panel(encounter: Dictionary) -> Control:
	var evidence: Dictionary = encounter.get("evidence_panel", {})
	if evidence.is_empty():
		return null
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"DocumentPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var content := VBoxContainer.new()
	content.add_theme_constant_override(&"separation", 6)
	content.add_child(label(evidence.title, &"LedgerHeading"))
	for figure: Dictionary in evidence.get("figures", []):
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 12)
		var figure_label := label(figure.label)
		figure_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(figure_label)
		var value := label(figure.value)
		value.autowrap_mode = TextServer.AUTOWRAP_OFF
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(value)
		content.add_child(row)
	content.add_child(label(evidence.attribution, &"PaperCaption"))
	panel.add_child(content)
	return panel


static func speech(line: Dictionary) -> String:
	return "%s: %s" % [SPEAKERS[line.speaker_id], line.text]

static func portrait(speaker_id: String, display_size: int) -> TextureRect:
	var path: String = PORTRAITS.get(speaker_id, "")
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var image := TextureRect.new()
	image.texture = load(path) as Texture2D
	image.custom_minimum_size = Vector2(display_size, display_size)
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return image


static func _add_line(page: Control, line: Dictionary, shown: Dictionary) -> void:
	var dialogue := label(speech(line))
	var speaker_id: String = line.speaker_id
	var image := portrait(speaker_id, 128) if not shown.has(speaker_id) else null
	if image == null:
		page.add_child(dialogue)
		return
	shown[speaker_id] = true
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	dialogue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dialogue.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(image)
	row.add_child(dialogue)
	page.add_child(row)


static func add_sources(page: Control, record: Dictionary) -> void:
	var ids: Array = record.get("evidence_ids", [])
	if not ids.is_empty():
		page.add_child(label("Historical basis · %s" % ", ".join(ids), &"PaperCaption"))
