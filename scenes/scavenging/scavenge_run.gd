extends "res://scenes/scavenging/night_sheet.gd"

const FIGURES := preload("res://assets/ui/fonts/eb_garamond_semibold.tres")
const LANES := preload("res://scenes/scavenging/lane_canvas.gd")
const INK := Color("#30271e")
const DEEP_TEAL := Color("#315953")
const OCHRE := Color("#765624")
const BLOOD_INK := Color("#85372b")
const TRACK := Color("#d8c7a6")
const PAPER_LIGHT := Color("#f0dfbe")

signal decision(action: String, details: Dictionary)
signal sound_requested(sound_id: String)
signal pause_requested

var lanes := LANES.new()
var clock_label := ENTRY.label("", &"LedgerHeading")
var bundle_label := ENTRY.label("", &"SpeakerName")
var exposure_label := ENTRY.label("", &"SpeakerName")
var caption: Label
var exposure_bar := ProgressBar.new()
var clock_dial := Control.new()
var bundle_slots := Control.new()
var _clock_note := ENTRY.label("", &"PaperCaption")
var _traveler: String


func configure(snapshot: Dictionary) -> void:
	var district: Dictionary = snapshot.districts[snapshot.outing.district]
	var id: String = snapshot.outing.person
	_traveler = RunState.HOUSEHOLD[id]
	build_sheet(district.name, snapshot.turn.date_label)
	mount_plan(lanes)
	lanes.configure(district, RunState.TRAVELERS[id])
	_build_watch_panel()
	side.add_child(ENTRY.label(GameText.ui("lanes.heading", "Back to the gate"), &"LedgerSubheading"))
	side.add_child(ENTRY.label(GameText.ui("lanes.controls", "Use WASD, arrow keys, or hold the left mouse button. Touch bundles, then return to the gate before dawn."), &"PaperCaption"))
	_add_key()
	side.add_child(ENTRY.label(GameText.ui("lanes.hazards", "Buildings block lanterns. Red rings and stained bundles raise exposure."), &"PaperCaption"))
	caption = ENTRY.label(GameText.ui("lanes.opening_cue", "[A watchman’s lantern sweeps the lane.]"), &"PaperCaption")
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(caption)
	var pause := ENTRY.action("Pause", pause_requested.emit)
	pause.size_flags_horizontal = Control.SIZE_SHRINK_END
	pause.custom_minimum_size.x = 130
	footer.add_child(pause)
	first_focus = lanes
	focus_loop([lanes, pause, reading])
	lanes.status_changed.connect(_status)
	lanes.cue.connect(_cue)
	lanes.finished.connect(func(result: Dictionary): decision.emit(RunState.RETURN, result))
	theme_changed.connect(_size_figures)
	_size_figures()
	_status()


func _add_key() -> void:
	var key := GridContainer.new()
	key.columns = 4
	key.add_theme_constant_override(&"h_separation", 8)
	key.add_theme_constant_override(&"v_separation", 2)
	side.add_child(key)
	for mark in [
			["◆", GameText.ui("lanes.key_bundle", "Bundle"), OCHRE],
			["▤", GameText.ui("lanes.key_notice", "Street notice"), INK],
			["×", GameText.ui("lanes.key_exposure", "Exposure"), BLOOD_INK],
			["▲", GameText.ui("lanes.key_guard", "Watchman"), INK]]:
		var symbol := ENTRY.label(mark[0], &"SpeakerName")
		symbol.autowrap_mode = TextServer.AUTOWRAP_OFF
		symbol.custom_minimum_size.x = 20
		symbol.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		symbol.add_theme_color_override(&"font_color", mark[2])
		key.add_child(symbol)
		var title := ENTRY.label(mark[1], &"SpeakerName")
		title.autowrap_mode = TextServer.AUTOWRAP_OFF
		key.add_child(title)


func _build_watch_panel() -> void:
	selectors.show()
	var inset := MarginContainer.new()
	selectors.add_child(inset)
	lanes.resized.connect(func():
		inset.add_theme_constant_override(&"margin_top", roundi(lanes.map_rect().position.y))
	)
	var panel := PanelContainer.new()
	var card := StyleBoxFlat.new()
	card.bg_color = PAPER_LIGHT
	card.border_color = RULE
	card.set_border_width_all(1)
	card.border_width_top = 2
	card.content_margin_left = 16
	card.content_margin_right = 16
	card.content_margin_top = 10
	card.content_margin_bottom = 12
	panel.add_theme_stylebox_override(&"panel", card)
	inset.add_child(panel)
	var metrics := VBoxContainer.new()
	metrics.add_theme_constant_override(&"separation", 6)
	panel.add_child(metrics)

	var clock_row := HBoxContainer.new()
	clock_row.add_theme_constant_override(&"separation", 12)
	metrics.add_child(clock_row)
	clock_dial.custom_minimum_size = Vector2(48, 48)
	clock_dial.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	clock_dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock_dial.draw.connect(_draw_clock)
	clock_row.add_child(clock_dial)
	var clock_copy := VBoxContainer.new()
	clock_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clock_copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	clock_copy.add_theme_constant_override(&"separation", 0)
	clock_row.add_child(clock_copy)
	clock_copy.add_child(ENTRY.label(GameText.ui("lanes.time_left", "Time left"), &"LedgerSubheading"))
	clock_copy.add_child(_clock_note)
	clock_label.add_theme_font_override(&"font", FIGURES)
	clock_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock_row.add_child(clock_label)
	metrics.add_child(ENTRY.rule())

	bundle_slots.draw.connect(_draw_slots)
	_add_metric(metrics, GameText.ui("lanes.bundles", "Bundles"), bundle_slots, bundle_label)
	exposure_bar.max_value = 100
	exposure_bar.show_percentage = false
	exposure_bar.accessibility_name = GameText.ui("lanes.exposure", "Exposure")
	var track_style := StyleBoxFlat.new()
	track_style.bg_color = TRACK
	track_style.border_color = Color("#827052")
	track_style.set_border_width_all(1)
	var fill := StyleBoxFlat.new()
	fill.bg_color = BLOOD_INK
	exposure_bar.add_theme_stylebox_override(&"background", track_style)
	exposure_bar.add_theme_stylebox_override(&"fill", fill)
	_add_metric(metrics, GameText.ui("lanes.exposure", "Exposure"), exposure_bar, exposure_label)


func _add_metric(parent: VBoxContainer, title: String, gauge: Control, value: Label) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	parent.add_child(row)
	var label := ENTRY.label(title, &"PaperLabel")
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size.x = 110
	row.add_child(label)
	gauge.custom_minimum_size.y = 20 if gauge == bundle_slots else 12
	gauge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gauge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gauge)
	value.autowrap_mode = TextServer.AUTOWRAP_OFF
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)


func _size_figures() -> void:
	var body_size := get_theme_font_size(&"font_size", &"PaperButton")
	clock_label.add_theme_font_size_override(&"font_size", body_size + 22)
	var figure_size := body_size + 2
	var font := bundle_label.get_theme_font(&"font")
	var figure_width := ceilf(font.get_string_size("100 / 100", HORIZONTAL_ALIGNMENT_LEFT, -1, figure_size).x)
	for label: Label in [bundle_label, exposure_label]:
		label.add_theme_font_size_override(&"font_size", figure_size)
		label.custom_minimum_size.x = figure_width


func _status() -> void:
	var seconds := ceili(lanes.remaining)
	var urgent := seconds <= 12
	clock_label.text = "%d:%02d" % [seconds / 60, seconds % 60]
	clock_label.accessibility_description = "%d seconds until the watch changes" % seconds
	clock_label.add_theme_color_override(&"font_color", BLOOD_INK if urgent else DEEP_TEAL)
	_clock_note.text = GameText.ui("lanes.return_gate", "Return to the gate") if urgent else (GameText.ui("lanes.watch_of", "%s’s watch") % _traveler)
	clock_dial.queue_redraw()

	bundle_label.text = "%d / %d" % [lanes.packed, lanes.profile.capacity]
	bundle_label.accessibility_description = "%d of %d bundles packed" % [lanes.packed, lanes.profile.capacity]
	bundle_slots.queue_redraw()
	var exposure := ceili(lanes.exposure)
	exposure_label.text = "%d / 100" % exposure
	exposure_label.add_theme_color_override(&"font_color", BLOOD_INK if exposure > 0 else INK)
	exposure_bar.value = exposure


func _draw_clock() -> void:
	var center := clock_dial.size * 0.5
	var radius := 19.5
	var remaining := clampf(lanes.remaining / lanes.WATCH_LENGTH, 0.0, 1.0)
	var ink := BLOOD_INK if ceili(lanes.remaining) <= 12 else DEEP_TEAL
	clock_dial.draw_arc(center, radius, 0, TAU, 64, TRACK, 4, true)
	clock_dial.draw_arc(center, radius, -PI/2, -PI/2 + TAU * remaining, 64, ink, 4, true)
	for i in 4:
		var tick := Vector2.UP.rotated(i * PI/2.0)
		clock_dial.draw_line(center + tick * 13.5, center + tick * 16.0, INK, 1.5, true)
	var hand := Vector2.UP.rotated(TAU * remaining)
	clock_dial.draw_line(center, center + hand * 12, ink, 2.0, true)
	clock_dial.draw_circle(center, 2.6, ink, true, -1, true)


func _draw_slots() -> void:
	var count: int = lanes.profile.capacity
	var gap := 4.0
	var width := floorf((bundle_slots.size.x - (count - 1) * gap) / count)
	var height := bundle_slots.size.y
	for i in count:
		var slot := Rect2(i * (width + gap), 0, width, height)
		var packed := i < lanes.packed
		bundle_slots.draw_rect(slot, OCHRE if packed else TRACK)
		bundle_slots.draw_rect(slot, OCHRE, false, 1)
		var center := slot.get_center()
		var radius := height * 0.28
		var diamond := PackedVector2Array([center + Vector2.UP * radius, center + Vector2.RIGHT * radius,
			center + Vector2.DOWN * radius, center + Vector2.LEFT * radius])
		if packed:
			bundle_slots.draw_colored_polygon(diamond, PAPER_LIGHT)
		else:
			diamond.append(diamond[0])
			bundle_slots.draw_polyline(diamond, OCHRE, 1.3, true)


func _cue(line: String, sound: String) -> void:
	caption.text = line
	sound_requested.emit(sound)
