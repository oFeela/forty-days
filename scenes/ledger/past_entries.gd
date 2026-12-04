extends RefCounted

const ENTRY := preload("res://scenes/ledger/watch_entry.gd")


static func build(history: Array) -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override(&"separation", 12)
	page.add_child(ENTRY.label(GameText.ui("ledger.past_heading", "Past entries"), &"LedgerHeading"))
	if history.is_empty():
		page.add_child(ENTRY.label(GameText.ui("ledger.past_empty", "You have not entered an encounter or a ration yet.")))
	for i in range(history.size() - 1, -1, -1):
		var record: Dictionary = history[i]
		var section := PanelContainer.new()
		section.theme_type_variation = &"DocumentPanel"
		var content := VBoxContainer.new()
		content.add_theme_constant_override(&"separation", 6)
		section.add_child(content)
		page.add_child(section)
		content.add_child(ENTRY.label(date_label(record.date), &"PaperDate"))
		_show_record(content, record)
	return page


static func _show_record(content: VBoxContainer, record: Dictionary) -> void:
	match record.kind:
		"scavenging":
			content.add_child(ENTRY.scavenging_report(record))
			return
		"rations":
			_show_rations(content, record)
			return
		"first_help":
			content.add_child(ENTRY.label("%s reached the end of their strength." % RunState.HOUSEHOLD[record.person_id]))
			return
		"departure":
			content.add_child(ENTRY.label(record.record_label))
			return
		"death":
			content.add_child(ENTRY.label(record.record_label, &"LedgerSubheading"))
			for line: Dictionary in record.get("dialogue", []):
				content.add_child(ENTRY.label(ENTRY.speech(line)))
			return
	content.add_child(ENTRY.label(record.get("record_label", record.title), &"LedgerSubheading"))
	if record.has("response"):
		content.add_child(ENTRY.label("You chose: %s" % record.response))
	if record.has("reaction"):
		content.add_child(ENTRY.label(ENTRY.speech(record.reaction)))
	if record.get("illness_delta", 0) < 0:
		content.add_child(ENTRY.label(GameText.ui("ledger.thomas_eased", "Thomas’s fever eased.")))
	elif record.get("illness_delta", 0) > 0:
		content.add_child(ENTRY.label(GameText.ui("ledger.thomas_worse", "Thomas’s fever got worse.")))
	if record.has("line"):
		content.add_child(ENTRY.label(ENTRY.speech(record.line)))
	for line: Dictionary in record.get("dialogue", []):
		content.add_child(ENTRY.label(ENTRY.speech(line)))
	if record.has("note") and record.note != record.get("record_label", ""):
		content.add_child(ENTRY.label(record.note, &"PaperCaption"))
	for id: String in record.get("stock_deltas", {}):
		content.add_child(ENTRY.label(ENTRY.stock_change(id, record.stock_deltas[id])))
	for id: String in record.get("weariness_deltas", {}):
		if record.weariness_deltas[id] != 0:
			content.add_child(ENTRY.label(ENTRY.weariness_change(id, record.weariness_deltas[id])))
	var evidence := ENTRY.evidence_panel(record)
	if evidence != null:
		content.add_child(evidence)
	ENTRY.add_sources(content, record)


static func _show_rations(content: VBoxContainer, record: Dictionary) -> void:
	content.add_child(ENTRY.label("Rations", &"LedgerSubheading"))
	content.add_child(ENTRY.label(GameText.ui("ledger.food_tally", "Food eaten: %d · Food left: %d") % [record.food_spent, record.food_left]))
	for row: Dictionary in record.rows:
		content.add_child(ENTRY.label("%s · %s" % [row.name, row.status]))
		if row.has("weariness_after"):
			content.add_child(ENTRY.label("%s %d → %d" % [GameText.ui("ledger.weariness_word", "Weariness"), row.weariness_before, row.weariness_after], &"PaperCaption"))
		if row.get("needs_help", false) and not row.first_help:
			content.add_child(ENTRY.label(GameText.ui("ledger.crisis_still", "%s is still at the end of their strength.") % row.name, &"PaperCaption"))


static func date_label(iso_date: String) -> String:
	var month := "September" if iso_date.substr(5, 2) == "09" else "October"
	return "%d %s 1665" % [int(iso_date.right(2)), month]
