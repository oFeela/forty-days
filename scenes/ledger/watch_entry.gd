extends RefCounted

const PORTRAITS := {
	"CH01": "res://assets/portraits/por01_margaret.png",
	"CH02": "res://assets/portraits/por02_thomas.png",
	"CH03": "res://assets/portraits/por03_nell.png",
	"CH04": "res://assets/portraits/por04_pike.png",
	"CH05": "res://assets/portraits/por05_joan.png",
}
const SPEAKERS := {"CH01": "Margaret", "CH02": "Thomas", "CH03": "Nell", "CH04": "Pike", "CH05": "Joan"}
## Shown with a speaker's first line on each page, so a new player knows who everyone is.
const SPEAKER_ROLES := {
	"CH01": "Margaret · you",
	"CH02": "Thomas · your husband",
	"CH03": "Nell · your daughter",
	"CH04": "Pike · the watchman",
	"CH05": "Joan · a neighbour",
}
const PORTRAIT_SIZE := 64
const MINUS := "−"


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
			page.add_child(label(entry_event.title, &"LedgerSubheading"))
			var entry_cue: Dictionary = entry_event.get("cue", {})
			if entry_cue.has("caption"):
				page.add_child(label(entry_cue.caption, &"PaperCaption"))
			for line: Dictionary in entry_event.dialogue:
				add_line(page, line, shown_portraits)
			page.add_child(label(entry_event.record_label, &"PaperCaption"))
			for item_id: String in entry_event.stock_deltas:
				page.add_child(label(stock_change(item_id, entry_event.stock_deltas[item_id]), &"PaperCaption"))
		else:
			page.add_child(label(entry_event.record_label, &"LedgerSubheading"))
			add_line(page, entry_event.line, shown_portraits)
		for person_id: String in entry_event.weariness_deltas:
			if entry_event.weariness_deltas[person_id] != 0:
				page.add_child(label(weariness_change(person_id, entry_event.weariness_deltas[person_id]), &"PaperCaption"))
		add_sources(page, entry_event)
	var cue: Dictionary = encounter.get("cue", {})
	if not cue.get("caption", "").is_empty():
		page.add_child(label(cue.caption, &"PaperCaption"))
	for line: Dictionary in encounter.dialogue:
		add_line(page, line, shown_portraits)
	for conditional: Dictionary in encounter.get("conditional_dialogue", []):
		var flag_is_set: bool = snapshot.flags.get(conditional.flag, false)
		if flag_is_set == conditional.when_set:
			add_line(page, conditional.line, shown_portraits)
	for term: Dictionary in encounter.get("glossary", []):
		page.add_child(label("%s: %s" % [term.term, term.definition], &"PaperCaption"))
	var evidence := evidence_panel(encounter)
	if evidence != null:
		if show_page_cue:
			page.add_child(label(cue.audio_caption, &"PaperCaption"))
		page.add_child(evidence)
	if encounter.has("note"):
		page.add_child(label(encounter.note, &"PaperCaption"))
	page.add_child(rule())
	page.add_child(label(encounter.get("prompt", "What will you do?"), &"LedgerSubheading"))
	var first_choice: Button
	for choice: Dictionary in encounter.actions:
		var preview := run.preview_action(choice.id, snapshot.token)
		var button := action(choice.label, submit.bind(choice.id, snapshot.token))
		button.disabled = not preview.ok
		page.add_child(button)
		if button.disabled:
			button.accessibility_description = preview.reason
			page.add_child(label(preview.reason, &"PaperCaption"))
		if first_choice == null and not button.disabled:
			first_choice = button
	add_sources(page, encounter)
	return {"body": page, "first_choice": first_choice, "read_only": encounter.get("read_only", false)}


static func trip_page(snapshot: Dictionary, run: RunState, submit: Callable) -> Dictionary:
	var trip: Dictionary = snapshot.trip
	var page := VBoxContainer.new()
	page.add_theme_constant_override(&"separation", 12)
	page.add_child(label(trip.title, &"LedgerHeading"))
	var shown_portraits: Dictionary = {}
	for line: Dictionary in trip.dialogue:
		add_line(page, line, shown_portraits)
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"DocumentPanel"
	var odds := VBoxContainer.new()
	odds.add_theme_constant_override(&"separation", 6)
	odds.add_child(label("If Thomas goes", &"LedgerSubheading"))
	for outcome: Dictionary in trip.odds:
		odds.add_child(label("%d%% · %s" % [outcome.percent, outcome.label]))
	panel.add_child(odds)
	page.add_child(label(trip.note, &"PaperCaption"))
	add_sources(page, trip)
	page.add_child(rule())
	page.add_child(label(trip.get("prompt", "What will you do?"), &"LedgerSubheading"))
	var stay: Dictionary = trip.choices[0]
	var keep_inside := action(stay.label, submit.bind(stay.id, snapshot.token))
	page.add_child(keep_inside)
	var send: Dictionary = trip.choices[1]
	page.add_child(label("Thomas leaves until 14 October and gains 2 Weariness. The chances are on the left.", &"PaperCaption"))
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
	var result: Dictionary = snapshot.result
	page.add_child(label(result.title, &"LedgerHeading"))
	page.add_child(label("You chose", &"SpeakerName"))
	page.add_child(label(result.response))
	page.add_child(rule())
	add_line(page, result.reaction, {})
	var changes: Array[String] = []
	for item_id: String in result.stock_deltas:
		changes.append(stock_change(item_id, result.stock_deltas[item_id]))
	for id: String in result.weariness_deltas:
		if result.weariness_deltas[id] != 0:
			changes.append(weariness_change(id, result.weariness_deltas[id]))
	if result.get("illness_delta", 0) < 0:
		changes.append("Thomas's fever eased.")
	elif result.get("illness_delta", 0) > 0:
		changes.append("Thomas's fever got worse.")
	if not changes.is_empty():
		page.add_child(label("What changed", &"LedgerSubheading"))
		for change in changes:
			page.add_child(label(change))
	var evidence := evidence_panel(snapshot.encounter)
	if evidence != null:
		page.add_child(evidence)
	add_sources(page, result)
	return page


static func turn_close(snapshot: Dictionary) -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override(&"separation", 12)
	var result: Dictionary = snapshot.result
	var month := "September" if result.date.substr(5, 2) == "09" else "October"
	page.add_child(label("Five days pass", &"LedgerHeading"))
	page.add_child(label("Through %d %s 1665" % [int(result.date.right(2)), month], &"PaperDate"))
	page.add_child(label("Food eaten %d · Food left %d" % [result.food_spent, result.food_left]))
	for row: Dictionary in result.rows:
		page.add_child(rule())
		page.add_child(label("%s · %s" % [row.name, row.status]))
		if row.has("weariness_after"):
			page.add_child(label("Weariness  %d → %d" % [row.weariness_before, row.weariness_after], &"PaperCaption"))
		if row.get("needs_help", false):
			var message := "%s has reached the end of their strength." if row.first_help else "%s is still at the end of their strength."
			page.add_child(label(message % row.name))
			page.add_child(label("If their Weariness stays at 8 through the next five days, they may die or leave.", &"PaperCaption"))
		if row.get("illness_load", 0) > 0:
			page.add_child(label("Thomas's fever added %d Weariness." % row.illness_load, &"PaperCaption"))
		if row.status == "Away":
			page.add_child(label("Thomas is still outside. You'll hear what happened next."))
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


## A speaker's first line on a page shows their portrait, name and role above the words.
## Later lines show the name only, so the words keep the full page width.
static func add_line(page: Control, line: Dictionary, shown: Dictionary) -> void:
	var speaker_id: String = line.speaker_id
	var block := VBoxContainer.new()
	block.add_theme_constant_override(&"separation", 4)
	var first := not shown.has(speaker_id)
	shown[speaker_id] = true
	var speaker := label(SPEAKER_ROLES.get(speaker_id, SPEAKERS[speaker_id]) if first else SPEAKERS[speaker_id], &"SpeakerName")
	var image := portrait(speaker_id, PORTRAIT_SIZE) if first else null
	if image == null:
		block.add_child(speaker)
	else:
		var header := HBoxContainer.new()
		header.add_theme_constant_override(&"separation", 12)
		header.add_child(image)
		speaker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		speaker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		header.add_child(speaker)
		block.add_child(header)
	block.add_child(label(line.text))
	page.add_child(block)


static func rule() -> ColorRect:
	var line := ColorRect.new()
	line.color = Color("#a28665")
	line.custom_minimum_size.y = 1
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


static func signed(amount: int) -> String:
	return ("+%d" % amount) if amount >= 0 else ("%s%d" % [MINUS, -amount])


static func stock_change(item_id: String, amount: int) -> String:
	return "%s %s" % [RunState.ITEM_NAMES[item_id], signed(amount)]


static func weariness_change(person_id: String, amount: int) -> String:
	return "%s · Weariness %s" % [RunState.HOUSEHOLD[person_id], signed(amount)]


static func add_sources(page: Control, record: Dictionary) -> void:
	var ids: Array = record.get("evidence_ids", [])
	if not ids.is_empty():
		page.add_child(label("Sources: %s (see Sources and Credits)" % ", ".join(ids), &"PaperCaption"))
