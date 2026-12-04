extends RefCounted

const PATH := "res://data/reflection.json"
const END_IDS := ["END01", "END02", "END03", "END04", "END05", "END06"]
const NOTE_SECTIONS := ["Evidence", "Interpretation and uncertainty", "Reconstruction", "Glossary"]


static func load_data() -> Dictionary:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(PATH)) != OK:
		push_error("Cannot read reflection content at %s." % PATH)
		return {}
	var problem := validate(json.data)
	if not problem.is_empty():
		push_error("%s: %s" % [PATH, problem])
		return {}
	return GameText.apply_reflection(json.data)


static func validate(data: Variant) -> String:
	if not data is Dictionary or not data.get("endings") is Dictionary:
		return "Expected an endings dictionary."
	for id: String in END_IDS:
		if not _has_text(data.endings.get(id), ["title", "paragraph"]):
			return "%s is missing its title or paragraph." % id
	if not data.get("clearance") is Dictionary:
		return "Expected the released and held clearance records."
	for key in ["released", "held"]:
		if not _has_text(data.clearance.get(key), ["status", "caption", "text"]):
			return "Missing clearance copy for %s." % key
	if data.clearance.released.get("audio_id") != "SFX06" or data.clearance.held.has("audio_id"):
		return "The bolt cue must be reserved for release."
	if not data.get("notes") is Dictionary or not _has_text(data.notes.get("household"), [
		"title", "rations", "stayed", "orders", "question", "starting_stock", "first_request",
		"parish_connection", "baker_connection", "missing_voices",
	]):
		return "The household notes are incomplete."
	var rations: String = data.notes.household.rations
	if rations.count("%d") != 3 or rations.replace("%d", "").contains("%"):
		return "The ration summary must accept three household counts."
	var notes: Variant = data.notes.get("sources")
	if not _has_text(notes, ["title"]) or not notes.get("sections") is Array:
		return "The historical sources notes are incomplete."
	if notes.sections.size() != NOTE_SECTIONS.size():
		return "Expected all four historical note sections."
	for i in range(NOTE_SECTIONS.size()):
		var section: Variant = notes.sections[i]
		if not _has_text(section, ["label", "text"]) or section.label != NOTE_SECTIONS[i]:
			return "Missing historical note section %s." % NOTE_SECTIONS[i]
	if not data.get("sources") is Array or data.sources.size() != RunContent.SOURCE_IDS.size():
		return "Expected H01–H16 in the source register."
	for i in range(data.sources.size()):
		var source: Variant = data.sources[i]
		if not _has_text(source, ["id", "author", "date", "title"]) \
				or source.id != RunContent.SOURCE_IDS[i] or not _valid_urls(source.get("urls"), true):
			return "Invalid source card for %s." % RunContent.SOURCE_IDS[i]
	if not data.get("credits") is Array or data.credits.is_empty():
		return "Expected the game credits."
	for credit: Variant in data.credits:
		if not _has_text(credit, ["title", "text"]) or not _valid_urls(credit.get("urls", []), false):
			return "Invalid credits card."
	return ""


static func _has_text(record: Variant, keys: Array) -> bool:
	if not record is Dictionary:
		return false
	for key: String in keys:
		var value: Variant = record.get(key)
		if not value is String or value.strip_edges().is_empty():
			return false
	return true


static func _valid_urls(urls: Variant, required: bool) -> bool:
	if not urls is Array or (required and urls.is_empty()):
		return false
	for url: Variant in urls:
		if not url is String or not url.begins_with("https://") or url.length() <= 8:
			return false
	return true
