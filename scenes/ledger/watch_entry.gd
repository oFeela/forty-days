extends RefCounted

const PIKE_PORTRAIT := preload("res://assets/portraits/por04_pike.png")
const SPEAKERS := {"CH01": "Margaret", "CH02": "Thomas", "CH03": "Nell", "CH04": "Pike", "CH05": "Joan"}


static func build(snapshot: Dictionary) -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override(&"separation", 12)
	var encounter: Dictionary = snapshot.encounter
	page.add_child(_label(snapshot.turn.title, &"LedgerHeading"))
	page.add_child(_label(snapshot.turn.opening_line))
	var cue: Dictionary = encounter.get("cue", {})
	if not cue.get("caption", "").is_empty():
		page.add_child(_label(cue.caption, &"PaperCaption"))
	for i in range(encounter.dialogue.size()):
		var line: Dictionary = encounter.dialogue[i]
		var dialogue := _label("%s: %s" % [SPEAKERS[line.speaker_id], line.text])
		if i == 0 and encounter.get("portrait_id") == "POR04":
			var row := HBoxContainer.new()
			row.add_theme_constant_override(&"separation", 16)
			var portrait := TextureRect.new()
			portrait.custom_minimum_size = Vector2(128, 128)
			portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			portrait.texture = PIKE_PORTRAIT
			portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(portrait)
			dialogue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			dialogue.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(dialogue)
			page.add_child(row)
		else:
			page.add_child(dialogue)
	for term: Dictionary in encounter.get("glossary", []):
		page.add_child(_label("%s · %s" % [term.term, term.definition]))
	return page


static func _label(text: String, variation := &"PaperLabel") -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = text
	return label
