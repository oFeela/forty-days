extends Control

signal district_selected(index: int)
const INK := Color("#211d1b")
const CROSS := Color("#8d302b")
const ROUTE := Color("#716047")
const MAP_SIZE := Vector2(780, 470)
const HOME := Vector2i(4, 3)
const ROUTES := [
	[Vector2i(3, 3), Vector2i(3, 2), Vector2i(2, 2)],
	[Vector2i(4, 2), Vector2i(5, 2), Vector2i(5, 1)],
	[Vector2i(5, 3), Vector2i(6, 3), Vector2i(6, 2)],
	[Vector2i(4, 4), Vector2i(5, 4), Vector2i(6, 4)],
	[Vector2i(3, 3), Vector2i(3, 4), Vector2i(2, 4)],
]
const FONT := preload("res://assets/ui/fonts/eb_garamond_semibold.tres")
var _tags: Array[String] = []
var _label_size := 23
var selected := 0
var _turn: int
var _count: int
var _note := Label.new()
var _legend := Label.new()
var _scale := 1.0
var _origin := Vector2.ZERO


func configure(districts: Array, turn: int, note: String) -> void:
	_count = districts.size()
	for district: Dictionary in districts:
		_tags.append(district.subtitle if district.id == "apothecary" else district.name)
	_turn = turn
	var margin := VBoxContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	margin.offset_top = -89
	margin.offset_left = 6
	margin.offset_right = -6
	margin.add_child(_note)
	margin.add_child(_legend)
	_legend.theme_type_variation = &"PaperCaption"
	_legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.theme_type_variation = &"PaperLabel"
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.text = "“%s”" % note
	_note.mouse_filter = MOUSE_FILTER_IGNORE


func set_legend(copy: String) -> void:
	_legend.text = copy


func _junction(p: Vector2i) -> Vector2:
	return Vector2(25 + p.x * 91 + sin(p.y * 1.5 + p.x * 0.8) * 18,
		33 + p.y * 59 + cos(p.x * 1.2 + p.y * 0.7) * 17)


func _tag_rect(index: int) -> Rect2:
	var end := _junction(ROUTES[index].back())
	var w := FONT.get_string_size(_tags[index], HORIZONTAL_ALIGNMENT_LEFT, -1, _label_size).x + 16
	return Rect2(end - Vector2(w / 2.0, 17), Vector2(w, 34))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var point: Vector2 = (event.position - _origin) / _scale
		for i in _count:
			if _tag_rect(i).has_point(point):
				district_selected.emit(i)
				accept_event()
				return


func _draw() -> void:
	_label_size = 28 if get_theme_font_size(&"font_size", &"PaperButton") >= 27 else 23
	var area := Vector2(size.x, size.y - 99)
	_scale = minf(area.x / MAP_SIZE.x, area.y / MAP_SIZE.y)
	if _scale <= 0:
		return
	_origin = (area - MAP_SIZE * _scale) * 0.5
	draw_set_transform(_origin, 0, Vector2.ONE * _scale)
	draw_rect(Rect2(Vector2.ZERO, MAP_SIZE), Color("#ddc69d"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1665
	for y in 6:
		for x in 8:
			var cell := Vector2i(x, y)
			var a := _junction(cell)
			var b := _junction(cell + Vector2i.RIGHT)
			var c := _junction(cell + Vector2i.ONE)
			var d := _junction(cell + Vector2i.DOWN)
			# Alternate frontages around courtyards instead of filling every block.
			if (x + y * 5) % 3 == 0:
				var temp := a
				a = b
				b = c
				c = d
				d = temp
			var plots := rng.randi_range(2, 4)
			for k in plots:
				var left := (k + 0.11) / plots
				var right := (k + 0.93) / plots
				var eave := rng.randf_range(0.08, 0.18)
				var depth := rng.randf_range(0.42, 0.80)
				var near_l := a.lerp(b, left)
				var near_r := a.lerp(b, right)
				var far_l := d.lerp(c, left)
				var far_r := d.lerp(c, right)
				var tl := near_l.lerp(far_l, eave)
				var tr := near_r.lerp(far_r, eave)
				var bl := near_l.lerp(far_l, depth)
				var br := near_r.lerp(far_r, depth)
				_roof(tl, tr, br, bl)
				if k % 2 == 0:
					_roof(bl, bl.lerp(br, 0.45), far_l.lerp(far_r, 0.45).lerp(tr, 0.12), far_l.lerp(tl, 0.12))
				if rng.randi_range(1, 30) <= _turn:
					_cross((tl + br) * 0.5, 4, Color("#e99679"))
	_riverside()
	for x in [260, 520]:
		draw_line(Vector2(x, 0), Vector2(x, 470), Color("#9b87656b"), 2)
		draw_line(Vector2(x + 2, 0), Vector2(x + 2, 470), Color("#f3e0b7b0"), 2)
	for i in _turn - 1:
		var p := _junction(Vector2i(1 + i % 6, 1 + (i * 3) % 5)) + Vector2(0, 20)
		draw_line(p - Vector2(8, 4), p + Vector2(8, 4), CROSS, 3)
		draw_line(p - Vector2(8, -2), p + Vector2(8, 10), CROSS, 2)
	for i in _count:
		var last := _junction(HOME)
		for cell: Vector2i in ROUTES[i]:
			var next := _junction(cell)
			draw_dashed_line(last, next, CROSS if selected == i else ROUTE, 4 if selected == i else 2, 7)
			last = next
	for i in _count:
		_tag(i)
	var home := _junction(HOME)
	draw_circle(home, 16, INK)
	_cross(home, 10, Color("#ea8972"))
	var cartouche := Rect2(home + Vector2(-53, 13), Vector2(106, 27))
	draw_rect(cartouche, Color("#ead7b4"))
	draw_rect(cartouche, CROSS, false, 1)
	draw_string(FONT, cartouche.position + Vector2(0, 20), "Ward house", HORIZONTAL_ALIGNMENT_CENTER, 106, 20, INK)
	draw_string(FONT, Vector2(26, 444), "River Thames", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, INK)
	var compass := Vector2(721, 424)
	draw_circle(compass, 18, Color("#ead7b4"))
	draw_arc(compass, 18, 0, TAU, 36, ROUTE, 1.4)
	draw_colored_polygon(PackedVector2Array([compass + Vector2(0, -15), compass + Vector2(5, 4), compass, compass + Vector2(-5, 4)]), INK)
	draw_line(compass, compass + Vector2(0, 13), INK, 2)
	draw_string(FONT, compass + Vector2(21, 7), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, INK)
	draw_rect(Rect2(Vector2.ZERO, MAP_SIZE), ROUTE, false, 1)


func _roof(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> void:
	draw_colored_polygon(PackedVector2Array([a,b,c,d]), INK)
	var ridge_a := a.lerp(b, 0.5).lerp(d.lerp(c, 0.5), 0.23)
	var ridge_b := d.lerp(c, 0.5).lerp(a.lerp(b, 0.5), 0.23)
	var etching := Color("#655646")
	draw_line(a, ridge_a, etching, 0.85)
	draw_line(b, ridge_a, etching, 0.85)
	draw_line(ridge_a, ridge_b, etching, 1)
	draw_line(d, ridge_b, etching, 0.85)


func _riverside() -> void:
	var bank := PackedVector2Array()
	for x in range(0, 781, 10):
		bank.append(Vector2(x, 394 + 14 * sin(x * 0.009) + 14 * sin(x * 0.003)))
	var water := bank.duplicate()
	water.append(Vector2(780, 470))
	water.append(Vector2(0, 470))
	draw_colored_polygon(water, Color("#b2b3a0"))
	draw_polyline(bank, ROUTE, 2)
	for i in range(0, bank.size() - 1, 2):
		var start := bank[i] + Vector2(0, 5)
		draw_line(start, bank[i+1] + Vector2(0, 5), Color("#797f72"), 1)
		if i % 6 == 0:
			draw_line(start + Vector2(6, 28), start + Vector2(28, 28), Color("#818a7a"), 1)


func _tag(i: int) -> void:
	var box := _tag_rect(i)
	draw_rect(box, Color("#efd09c") if selected == i else Color("#f0dfbf"))
	draw_rect(box, CROSS if selected == i else ROUTE, false, 3 if selected == i else 1.5)
	draw_string(FONT, box.position + Vector2(0, 17 + _label_size * 0.33), _tags[i], HORIZONTAL_ALIGNMENT_CENTER,
		box.size.x, _label_size, INK)


func _cross(center: Vector2, radius: float, color: Color) -> void:
	draw_line(center - Vector2(radius, 0), center + Vector2(radius, 0), color, 2.5)
	draw_line(center - Vector2(0, radius), center + Vector2(0, radius), color, 2.5)
