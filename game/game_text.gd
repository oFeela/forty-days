class_name GameText
extends RefCounted

const SIMPLE_ENGLISH_PATH := "res://data/simple_english.json"

static var _cache: Dictionary = {}
static var _loaded := false


static func _data() -> Dictionary:
	if not _loaded:
		_loaded = true
		if FileAccess.file_exists(SIMPLE_ENGLISH_PATH):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SIMPLE_ENGLISH_PATH))
			if parsed is Dictionary:
				_cache = parsed
	return _cache


static func is_simple_english() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return false
	var settings := tree.root.get_node_or_null("UserSettings")
	return settings != null and settings.get("language") == "simple"


static func ui(key: String, default_text: String) -> String:
	if not is_simple_english():
		return default_text
	var ui_map: Dictionary = _data().get("ui", {})
	return str(ui_map.get(key, default_text))


static func apply_watch(watch: Dictionary) -> Dictionary:
	if not is_simple_english():
		return watch
	var pack := _data()
	var copy: Dictionary = watch.duplicate(true)
	var turns: Dictionary = pack.get("turns", {})
	var room_cues: Dictionary = pack.get("room_cues", {})
	for turn: Dictionary in copy.get("turns", []):
		if turns.has(turn.id):
			var t: Dictionary = turns[turn.id]
			if t.has("title"):
				turn.title = t.title
			if t.has("opening_line"):
				turn.opening_line = t.opening_line
		if room_cues.has(turn.id) and turn.has("room_cue"):
			turn.room_cue.caption = room_cues[turn.id]
	var encounters: Dictionary = pack.get("encounters", {})
	for enc: Dictionary in copy.get("encounters", []):
		if not encounters.has(enc.id):
			continue
		var e: Dictionary = encounters[enc.id]
		if e.has("cue") and enc.has("cue"):
			if e.cue.has("caption"):
				enc.cue.caption = e.cue.caption
			if e.cue.has("audio_caption"):
				enc.cue.audio_caption = e.cue.audio_caption
		if e.has("glossary") and enc.has("glossary"):
			for i in mini(e.glossary.size(), enc.glossary.size()):
				enc.glossary[i].term = e.glossary[i].term
				enc.glossary[i].definition = e.glossary[i].definition
		if e.has("dialogue"):
			for i in mini(e.dialogue.size(), enc.dialogue.size()):
				enc.dialogue[i].text = e.dialogue[i]
		if e.has("conditional_dialogue") and enc.has("conditional_dialogue"):
			for i in mini(e.conditional_dialogue.size(), enc.conditional_dialogue.size()):
				enc.conditional_dialogue[i].line.text = e.conditional_dialogue[i]
		if e.has("actions"):
			for i in mini(e.actions.size(), enc.actions.size()):
				enc.actions[i].label = e.actions[i].label
				enc.actions[i].reaction.text = e.actions[i].reaction
		if e.has("critical_line") and enc.has("critical_line"):
			enc.critical_line.text = e.critical_line
		for field: String in ["note", "record_label", "prompt"]:
			if e.has(field) and enc.has(field):
				enc[field] = e[field]
	var follow_ups: Dictionary = pack.get("follow_ups", {})
	for fu: Dictionary in copy.get("follow_ups", []):
		if follow_ups.has(fu.id):
			fu.line.text = follow_ups[fu.id].line
			fu.record_label = follow_ups[fu.id].record_label
	return copy


static func apply_scavenging(city: Dictionary) -> Dictionary:
	if not is_simple_english():
		return city
	var scav: Dictionary = _data().get("scavenging", {})
	if scav.is_empty():
		return city
	var copy: Dictionary = city.duplicate(true)
	if scav.has("margins") and scav.margins.size() == copy.margins.size():
		copy.margins = scav.margins.duplicate()
	var districts: Dictionary = scav.get("districts", {})
	for d: Dictionary in copy.get("districts", []):
		if not districts.has(d.id):
			continue
		var src: Dictionary = districts[d.id]
		for field: String in ["lore", "notice"]:
			if src.has(field):
				d[field] = src[field]
		if src.has("street_notes") and src.street_notes.size() == d.street_notes.size():
			d.street_notes = src.street_notes.duplicate()
	return copy


static func apply_reflection(reflection: Dictionary) -> Dictionary:
	if not is_simple_english():
		return reflection
	var ref_pack: Dictionary = _data().get("reflection", {})
	if ref_pack.is_empty():
		return reflection
	var copy: Dictionary = reflection.duplicate(true)
	for id: String in ref_pack.get("endings", {}):
		if copy.endings.has(id):
			copy.endings[id].title = ref_pack.endings[id].title
			copy.endings[id].paragraph = ref_pack.endings[id].paragraph
	for key: String in ["released", "held"]:
		if ref_pack.get("clearance", {}).has(key) and copy.clearance.has(key):
			for field: String in ["status", "caption", "text"]:
				if ref_pack.clearance[key].has(field):
					copy.clearance[key][field] = ref_pack.clearance[key][field]
	if ref_pack.get("notes", {}).has("household"):
		for field: String in ref_pack.notes.household:
			copy.notes.household[field] = ref_pack.notes.household[field]
	if ref_pack.get("notes", {}).has("sources"):
		copy.notes.sources.title = ref_pack.notes.sources.title
		var sections: Array = ref_pack.notes.sources.sections
		for i in mini(sections.size(), copy.notes.sources.sections.size()):
			copy.notes.sources.sections[i].text = sections[i].text
	return copy


static func validate() -> String:
	var pack := _data()
	if pack.is_empty() or pack.get("schema_version") != 1:
		return "Missing or invalid simple_english.json."
	var watch: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/watch.json"))
	var city: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/scavenging.json"))
	var reflection: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/reflection.json"))
	if not watch is Dictionary or not city is Dictionary or not reflection is Dictionary:
		return "Base content files unavailable."
	var turns: Dictionary = pack.get("turns", {})
	for t: Dictionary in watch.turns:
		if not turns.has(t.id):
			return "Missing Simple English turn %s." % t.id
	var encounters: Dictionary = pack.get("encounters", {})
	for enc: Dictionary in watch.encounters:
		if not encounters.has(enc.id):
			return "Missing Simple English encounter %s." % enc.id
		var e: Dictionary = encounters[enc.id]
		if e.get("dialogue", []).size() != enc.dialogue.size():
			return "Dialogue count mismatch in %s." % enc.id
		if e.get("actions", []).size() != enc.actions.size():
			return "Action count mismatch in %s." % enc.id
	var scav: Dictionary = pack.get("scavenging", {})
	if scav.get("margins", []).size() != city.margins.size():
		return "Margin count mismatch."
	for d: Dictionary in city.districts:
		if not scav.get("districts", {}).has(d.id):
			return "Missing Simple English district %s." % d.id
	var ref_pack: Dictionary = pack.get("reflection", {})
	for id: String in reflection.endings:
		if not ref_pack.get("endings", {}).has(id):
			return "Missing Simple English ending %s." % id
	var rations: String = ref_pack.get("notes", {}).get("household", {}).get("rations", "")
	if rations.count("%d") != 3:
		return "Simple English household rations must contain three %d placeholders."
	if pack.get("ui", {}).is_empty():
		return "Missing Simple English UI table."
	return ""
