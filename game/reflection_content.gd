extends RefCounted

const PATH := "res://data/reflection.json"


static func load_data() -> Dictionary:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(PATH)) != OK or not json.data is Dictionary:
		push_error("Cannot read reflection content at %s." % PATH)
		return {}
	return json.data
