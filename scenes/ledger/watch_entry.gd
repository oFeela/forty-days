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
		page.add_child(label(entry_event.record_label, &"LedgerSubheading"))
		add_line(page, entry_event.line, shown_portraits)
		for person_id: String in entry_event.weariness_deltas:
			if entry_event.weariness_deltas[person_id] != 0:
				page.add_child(label(weariness_change(person_id, entry_event.weariness_deltas[person_id]), &"PaperCaption"))
		add_sources(page, entry_event)
	if snapshot.people[1].illness_stage == RunState.MAX_ILLNESS and encounter.actions.any(func(a): return a.get("illness_delta", 0) < 0):
		page.add_child(label(GameText.ui("ledger.thomas_critical_warn", "Thomas is critically ill. Choose an action that eases his fever. Leaving him without care can end his life."), &"LedgerSubheading"))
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


static func scavenging_report(record: Dictionary) -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override(&"separation", 8)
	var heading := VBoxContainer.new()
	heading.add_theme_constant_override(&"separation", 0)
	page.add_child(heading)
	heading.add_child(label(GameText.ui("scav.report_title", record.title), &"SpeakerName"))
	var outcomes := {
		"escaped": GameText.ui("scav.escaped", "Home before dawn"),
		"dawn": GameText.ui("scav.dawn", "Home at daybreak"),
		"caught": GameText.ui("scav.caught", "Caught by the watch"),
	}
	heading.add_child(label(outcomes.get(record.outcome, "Back at the house"), &"LedgerHeading"))
	var route := str(record.record_label).trim_suffix(" · Returned after two nights")
	heading.add_child(label(route, &"PaperDate"))
	heading.add_child(label(GameText.ui("scav.returned_sub", "Returned after two nights"), &"PaperCaption"))
	var tally_rule := rule()
	tally_rule.custom_minimum_size.y = 2
	page.add_child(tally_rule)
	var tally := GridContainer.new()
	tally.columns = 2
	tally.add_theme_constant_override(&"h_separation", 12)
	tally.add_theme_constant_override(&"v_separation", 2)
	page.add_child(tally)
	if record.stock_deltas.is_empty():
		_report_tally(tally, GameText.ui("scav.none", "Supplies added"), "None")
	for item: String in record.stock_deltas:
		_report_tally(tally, RunState.ITEM_NAMES[item], signed(record.stock_deltas[item]))
	for id: String in record.weariness_deltas:
		_report_tally(tally, GameText.ui("ledger.weariness_word", "Weariness"), signed(record.weariness_deltas[id]))
	_report_tally(tally, GameText.ui("scav.exposure", "Exposure"), "%d / 100" % record.exposure)
	page.add_child(tally_rule.duplicate())
	page.add_child(label(record.note))
	if record.has("street_notice"):
		page.add_child(label(GameText.ui("scav.street_notice", "Street notice"), &"LedgerSubheading"))
		page.add_child(label(record.street_notice))
	add_sources(page, record)
	return page


static func _report_tally(tally: GridContainer, name: String, amount: String) -> void:
	var entry := label(name, &"PaperLabel")
	entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tally.add_child(entry)
	var value := label(amount)
	value.add_theme_font_override(&"font", preload("res://assets/ui/fonts/eb_garamond_semibold.tres"))
	value.autowrap_mode = TextServer.AUTOWRAP_OFF
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tally.add_child(value)


static func reaction(snapshot: Dictionary) -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override(&"separation", 12)
	var result: Dictionary = snapshot.result
	page.add_child(label(result.title, &"LedgerHeading"))
	page.add_child(label(GameText.ui("ledger.you_chose", "You chose"), &"SpeakerName"))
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
		changes.append(GameText.ui("ledger.thomas_eased", "Thomas’s fever eased."))
	elif result.get("illness_delta", 0) > 0:
		changes.append(GameText.ui("ledger.thomas_worse", "Thomas’s fever got worse."))
	if not changes.is_empty():
		page.add_child(label(GameText.ui("ledger.what_changed", "What changed"), &"LedgerSubheading"))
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
	page.add_child(label(GameText.ui("ledger.five_days_pass", "Five days pass"), &"LedgerHeading"))
	page.add_child(label(GameText.ui("ledger.through_date", "Through %d %s 1665") % [int(result.date.right(2)), month], &"PaperDate"))
	page.add_child(label(GameText.ui("ledger.food_tally", "Food eaten: %d · Food left: %d") % [result.food_spent, result.food_left]))
	for row: Dictionary in result.rows:
		page.add_child(rule())
		page.add_child(label("%s · %s" % [row.name, row.status]))
		if row.has("weariness_after"):
			page.add_child(label("%s %d → %d" % [GameText.ui("ledger.weariness_word", "Weariness"), row.weariness_before, row.weariness_after], &"PaperCaption"))
		if row.get("needs_help", false) and not row.get("died", false) and not row.get("left", false):
			var message := GameText.ui("ledger.crisis_first", "%s has reached the end of their strength.") if row.first_help else GameText.ui("ledger.crisis_still", "%s is still at the end of their strength.")
			page.add_child(label(message % row.name))
			page.add_child(label(GameText.ui("ledger.crisis_hint", "If their Weariness stays at 8 through the next five days, they may die or leave."), &"PaperCaption"))
		if row.get("illness_load", 0) > 0:
			page.add_child(label(GameText.ui("ledger.fever_load", "%s’s fever added %d Weariness.") % [row.name, row.illness_load], &"PaperCaption"))
		if row.get("died", false) or row.get("fatal_fever", false):
			page.add_child(label(GameText.ui("ledger.died_night", "%s died during the night.") % row.name))
		elif row.get("left", false):
			page.add_child(label(GameText.ui("ledger.left_boards", "%s left to seek help beyond the boards.") % row.name))
		elif row.has("fever_after") and row.fever_after != row.fever:
			page.add_child(label("Fever · stage %d → %d" % [row.fever, row.fever_after]))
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
	var default_role: String = SPEAKER_ROLES.get(speaker_id, SPEAKERS[speaker_id])
	var role_label: String = GameText.ui("speaker." + speaker_id, default_role) if first else SPEAKERS[speaker_id]
	var speaker := label(role_label, &"SpeakerName")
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
	return "%s · %s %s" % [RunState.HOUSEHOLD[person_id], GameText.ui("ledger.weariness_word", "Weariness"), signed(amount)]


static func add_sources(page: Control, record: Dictionary) -> void:
	var ids: Array = record.get("evidence_ids", [])
	if not ids.is_empty():
		page.add_child(label("Sources: %s (see Sources and Credits)" % ", ".join(ids), &"PaperCaption"))
