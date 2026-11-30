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
const TAG_OFFSETS := [Vector2.ZERO, Vector2(-16, -15), Vector2(12, 4), Vector2(18, 4), Vector2.ZERO]
const FONT := preload("res://assets/ui/fonts/eb_garamond_semibold.tres")
var _tags: Array[String] = []
var _label_size := 23
var selected := 0
var _turn: int
var _count: int
var _map_scale := Vector2.ONE


func configure(districts: Array, turn: int) -> void:
	_count = districts.size()
	for district: Dictionary in districts:
		_tags.append(district.subtitle if district.id == "apothecary" else district.name)
	_turn = turn


func _junction(p: Vector2i) -> Vector2:
	return Vector2(25 + p.x * 91 + sin(p.y * 1.5 + p.x * 0.8) * 18,
		33 + p.y * 59 + cos(p.x * 1.2 + p.y * 0.7) * 17)


func _tag_rect(index: int) -> Rect2:
	var center: Vector2 = (_junction(ROUTES[index].back()) + TAG_OFFSETS[index]) * _map_scale
	var width := FONT.get_string_size(_tags[index], HORIZONTAL_ALIGNMENT_LEFT, -1, _label_size).x + 18
	var height := FONT.get_height(_label_size) + 2
	return Rect2(center - Vector2(width, height) / 2, Vector2(width, height))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var point: Vector2 = event.position
		for i in _count:
			if _tag_rect(i).has_point(point):
				district_selected.emit(i)
				accept_event()
				return


func _draw() -> void:
	if size.x <= 0 or size.y <= 0:
		return
	_map_scale = size / MAP_SIZE
	_label_size = 24 if get_theme_font_size(&"font_size", &"PaperButton") >= 27 else 21
	draw_set_transform(Vector2.ZERO, 0, _map_scale)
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
		if i != selected:
			_draw_route(i, false)
	_draw_route(selected, true)
	var home := _junction(HOME)
	draw_circle(home, 16, INK)
	_cross(home, 10, Color("#ea8972"))
	draw_rect(Rect2(Vector2.ZERO, MAP_SIZE), ROUTE, false, 1)
	# Draw the engraved lettering and compass in screen space so they stay upright.
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	var river_pos := Vector2(26, 444) * _map_scale
	draw_string(FONT, river_pos.round(), "River Thames", HORIZONTAL_ALIGNMENT_LEFT, -1, _label_size - 1, INK)
	var compass := Vector2(721, 424) * _map_scale
	draw_circle(compass, 15, Color("#ead7b4"))
	draw_arc(compass, 15, 0, TAU, 36, ROUTE, 1.3, true)
	draw_colored_polygon(PackedVector2Array([compass + Vector2(0, -12), compass + Vector2(4, 4), compass, compass + Vector2(-4, 4)]), INK)
	draw_line(compass, compass + Vector2(0, 11), INK, 1.5)
	draw_string(FONT, (compass + Vector2(18, 6)).round(), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK)
	for i in _count:
		_tag(i)
	var home_size := _label_size - 2
	var label_size := FONT.get_string_size("Ward house", HORIZONTAL_ALIGNMENT_LEFT, -1, home_size) + Vector2(12, 0)
	var house_label := Rect2(home * _map_scale + Vector2(-label_size.x / 2, 15), label_size)
	draw_rect(house_label, Color("#ead7b4"))
	draw_rect(house_label, CROSS, false, 1)
	_letter(house_label, "Ward house", home_size)


func _draw_route(i: int, active: bool) -> void:
	var last := _junction(HOME)
	for cell: Vector2i in ROUTES[i]:
		var next := _junction(cell)
		draw_dashed_line(last, next, CROSS if active else ROUTE, 4 if active else 2, 7)
		last = next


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
	_letter(box, _tags[i], _label_size)


func _letter(box: Rect2, text: String, font_size: int) -> void:
	var baseline := (box.size.y - FONT.get_height(font_size)) / 2.0 + FONT.get_ascent(font_size)
	draw_string(FONT, (box.position + Vector2(0, baseline)).round(), text,
		HORIZONTAL_ALIGNMENT_CENTER, box.size.x, font_size, INK)


func _cross(center: Vector2, radius: float, color: Color) -> void:
	draw_line(center - Vector2(radius, 0), center + Vector2(radius, 0), color, 2.5)
	draw_line(center - Vector2(0, radius), center + Vector2(0, radius), color, 2.5)
