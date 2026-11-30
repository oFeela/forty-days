extends "res://scenes/scavenging/night_sheet.gd"

const LANES := preload("res://scenes/scavenging/lane_canvas.gd")
signal decision(action: String, details: Dictionary)
signal sound_requested(sound_id: String)
signal pause_requested

var lanes := LANES.new()
var clock_label: Label
var bundle_label: Label
var exposure_label: Label
var caption: Label


func configure(snapshot: Dictionary) -> void:
	var d: Dictionary = snapshot.districts[snapshot.outing.district]
	var id: String = snapshot.outing.person
	build_sheet(d.name, snapshot.turn.date_label)
	mount_plan(lanes)
	side.add_child(ENTRY.label("%s’s night watch" % RunState.HOUSEHOLD[id], &"LedgerSubheading"))
	clock_label = ENTRY.label("")
	bundle_label = ENTRY.label("")
	exposure_label = ENTRY.label("")
	for line: Label in [clock_label, bundle_label, exposure_label]:
		side.add_child(line)
	side.add_child(ENTRY.rule())
	side.add_child(ENTRY.label("Find your way home", &"LedgerSubheading"))
	side.add_child(ENTRY.label("Move with WASD, arrows, or hold the mouse in a lane. Touch a bundle to take it. Return to the gate before dawn.", &"PaperCaption"))
	side.add_child(ENTRY.label("◆  Bundle     ▤  Street notice\n×  Exposure     ▲  Watchman", &"SpeakerName"))
	side.add_child(ENTRY.label("A lantern can see down a clear lane. Break sight behind a building. Red rings and stained bundles add exposure.", &"PaperCaption"))
	caption = ENTRY.label("[A watchman’s lantern sweeps the lane.]", &"PaperCaption")
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(caption)
	var pause := ENTRY.action("Pause", pause_requested.emit)
	pause.size_flags_horizontal = Control.SIZE_SHRINK_END
	pause.custom_minimum_size.x = 130
	footer.add_child(pause)
	first_focus = lanes
	focus_loop([lanes, pause, reading])
	lanes.configure(d, RunState.TRAVELERS[id])
	lanes.status_changed.connect(_status)
	lanes.cue.connect(_cue)
	lanes.finished.connect(func(result: Dictionary): decision.emit(RunState.RETURN, result))
	_status()


func _status() -> void:
	clock_label.text = "Watch change   %d:%02d" % [int(ceil(lanes.remaining)) / 60, int(ceil(lanes.remaining)) % 60]
	bundle_label.text = "Bundles   %d / %d" % [lanes.packed, lanes.profile.capacity]
	exposure_label.text = "Exposure   %d / 100" % ceili(lanes.exposure)


func _cue(line: String, sound: String) -> void:
	caption.text = line
	sound_requested.emit(sound)
