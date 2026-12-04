extends Control

signal status_changed
signal cue(line: String, sound: String)
signal finished(result: Dictionary)

const WATCH_LENGTH := 55.0
const INK := Color("#191716")
const RED := Color("#923930")
const LANTERN := Color("#ce8e2d70")
const FONT := preload("res://assets/ui/fonts/eb_garamond_semibold.tres")
const DIRECTIONS := {
	KEY_A: Vector2.LEFT, KEY_D: Vector2.RIGHT, KEY_W: Vector2.UP, KEY_S: Vector2.DOWN,
	KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN,
}
var district: Dictionary
var profile: Dictionary
var remaining := WATCH_LENGTH
var exposure := 0.0
var collected: Array[int] = []
var packed := 0
var player: Vector2
var entrance: Vector2
var notice: Vector2
var has_notice := false
var guards: Array[Dictionary] = []
var hazards: Array[Vector2] = []
var caches: Array[Vector2] = []
var _keys := {}
var _walk_to_mouse := false
var _left_gate := false
var _done := false
var _grid := AStarGrid2D.new()
var _buildings: Array[Rect2i] = []
var _cobbles := PackedVector2Array()
var _unit := 1.0
var _offset := Vector2.ZERO


func configure(d: Dictionary, traveler: Dictionary) -> void:
	focus_mode = FOCUS_ALL
	accessibility_name = "Street lanes. Use arrow keys or WASD to walk."
	district = d
	profile = traveler
	_grid.region = Rect2i(0, 0, d.maze[0].length(), d.maze.size())
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	_grid.update()
	caches.resize(d.loot.size())
	for y in d.maze.size():
		for x in d.maze[y].length():
			var cell := Vector2i(x, y)
			var center := Vector2(cell) + Vector2(0.5, 0.5)
			var mark: String = d.maze[y][x]
			match mark:
				"#": _grid.set_point_solid(cell)
				"E": entrance = center
				"N": notice = center
				"H": hazards.append(center)
				"." : pass
				_: caches[int(mark) - 1] = center
	_merge_footprints()
	var rng := RandomNumberGenerator.new()
	rng.seed = d.id.hash()
	for i in 430:
		var p := Vector2(rng.randf_range(1, _grid.region.size.x - 1), rng.randf_range(1, _grid.region.size.y - 1))
		if not _solid(Vector2i(p.floor())):
			_cobbles.append(p)
	player = entrance
	for route: Array in d.patrols:
		var points: Array[Vector2] = []
		for pair: Array in route:
			points.append(Vector2(pair[0] + 0.5, pair[1] + 0.5))
		guards.append({"pos": points[0], "facing": points[0].direction_to(points[1]), "route": points,
			"next": 1, "alert": 0.0, "seen": points[0], "rejoin": []})
	focus_exited.connect(clear_input)
	visibility_changed.connect(clear_input)


func clear_input() -> void:
	_keys.clear()
	_walk_to_mouse = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_DISABLED:
		clear_input()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_walk_to_mouse = event.pressed
		grab_focus()
		accept_event()
	elif event is InputEventKey:
		var key: int = event.physical_keycode if event.physical_keycode in DIRECTIONS else event.keycode
		if key in DIRECTIONS:
			if event.pressed:
				_keys[key] = true
			else:
				_keys.erase(key)
			accept_event()


func _physics_process(delta: float) -> void:
	if _done or district.is_empty() or not is_visible_in_tree():
		return
	var direction := Vector2.ZERO
	for key: int in _keys:
		direction += DIRECTIONS[key]
	if direction == Vector2.ZERO and _walk_to_mouse:
		var target := (get_local_mouse_position() - _offset) / _unit
		if player.distance_to(target) > 0.12:
			direction = player.direction_to(target)
	advance(delta, direction)


func advance(delta: float, direction: Vector2) -> void:
	if _done:
		return
	var seconds := ceili(remaining)
	var old_exposure := ceili(exposure)
	var old_count := collected.size()
	remaining = maxf(0, remaining - delta)
	var step := direction.normalized() * float(profile.speed) * delta
	player = _slide(player, step)
	if player.distance_to(entrance) > 0.95:
		_left_gate = true
	if _left_gate and player.distance_to(entrance) < 0.46:
		_finish("escaped")
		return
	if remaining <= 0:
		_finish("dawn")
		return
	if seconds > 12 and remaining <= 12:
		cue.emit(GameText.ui("lanes.bell_cue", "[A bell rings. The watch changes in twelve seconds.]"), "SFX07")
	for guard: Dictionary in guards:
		_move_guard(guard, delta)
		if guard.alert > 0 and guard.pos.distance_to(player) < 0.47 and _visible_to(guard.pos, player):
			_finish("caught")
			return
	for hazard: Vector2 in hazards:
		if player.distance_to(hazard) <= 1.15:
			exposure = minf(100.0, exposure + delta * (4.0 + district.risk * 2))
			if old_exposure == 0:
				cue.emit(GameText.ui("lanes.cart_cue", "[A dead-cart passes the marked door.]"), "SFX04")
			break
	for i in caches.size():
		if i in collected or packed >= profile.capacity or player.distance_to(caches[i]) > 0.48:
			continue
		collected.append(i)
		var cache: Dictionary = district.loot[i]
		var amount := mini(cache.amount, profile.capacity - packed)
		packed += amount
		var item: String = RunState.ITEM_NAMES.get(cache.item, "Fever herbs")
		if cache.tainted:
			exposure = minf(100, exposure + 4 + district.risk * 4)
		cue.emit("%s × %d%s" % [item, amount, " · stained wrapping" if cache.tainted else " · packed"], "SFX05")
	if not has_notice and player.distance_to(notice) < 0.48:
		has_notice = true
		cue.emit(GameText.ui("lanes.notice_cue", "Street notice folded into your coat. Bring it home to read it."), "SFX05")
	if seconds != ceili(remaining) or old_exposure != ceili(exposure) or old_count != collected.size():
		status_changed.emit()
	queue_redraw()


func _slide(pos: Vector2, step: Vector2) -> Vector2:
	for component: Vector2 in [Vector2(step.x, 0), Vector2(0, step.y)]:
		var target := pos + component
		var clear := true
		for corner: Vector2 in [Vector2(-0.2,-0.2), Vector2(0.2,-0.2), Vector2(-0.2,0.2), Vector2(0.2,0.2)]:
			if _solid(Vector2i((target + corner).floor())):
				clear = false
				break
		if clear:
			pos = target
	return pos


func _solid(cell: Vector2i) -> bool:
	return not _grid.region.has_point(cell) or _grid.is_point_solid(cell)


## Walk tile boundaries exactly. The same ray clips both the drawn lantern and detection.
func _ray(origin: Vector2, dir: Vector2, limit: float) -> float:
	var cell := Vector2i(origin.floor())
	var dx := absf(1.0 / dir.x) if absf(dir.x) > 0.00001 else INF
	var dy := absf(1.0 / dir.y) if absf(dir.y) > 0.00001 else INF
	var tx := ((cell.x + 1 - origin.x) if dir.x > 0 else (origin.x - cell.x)) * dx if is_finite(dx) else INF
	var ty := ((cell.y + 1 - origin.y) if dir.y > 0 else (origin.y - cell.y)) * dy if is_finite(dy) else INF
	var distance := 0.0
	while distance < limit:
		if tx < ty:
			distance = tx
			cell.x += 1 if dir.x > 0 else -1
			tx += dx
		else:
			distance = ty
			cell.y += 1 if dir.y > 0 else -1
			ty += dy
		if _solid(cell):
			break
	return minf(distance, limit)


func _visible_to(origin: Vector2, target: Vector2) -> bool:
	var dist := origin.distance_to(target)
	return dist < 0.01 or _ray(origin, origin.direction_to(target), dist) >= dist


func _range() -> float:
	return (3.1 + float(district.patrol) * 0.48) * float(profile.sight)


func _move_guard(g: Dictionary, delta: float) -> void:
	var pos: Vector2 = g.pos
	var toward := pos.direction_to(player)
	var sees: bool = pos.distance_to(player) < _range() and (g.alert > 0 or toward.dot(g.facing) > cos(0.56)) and _visible_to(pos, player)
	var speed: float = 1.05 + district.patrol * 0.13
	var target: Vector2 = g.route[g.next]
	if sees:
		if g.alert <= 0:
			cue.emit(GameText.ui("lanes.spotted_cue", "[Boots quicken. Break the watchman’s line of sight!]"), "SFX02")
		g.alert = 1.25
		g.seen = player
	if g.alert > 0:
		g.alert = maxf(0, g.alert - delta)
		target = g.seen
		speed += 0.95
		if g.alert <= 0:
			g.rejoin = _grid.get_id_path(Vector2i(pos.floor()), Vector2i(g.route[g.next].floor()))
	elif not g.rejoin.is_empty():
		target = Vector2(g.rejoin[0]) + Vector2(0.5, 0.5)
		if pos.distance_to(target) < 0.05:
			g.rejoin.pop_front()
	elif pos.distance_to(target) < 0.05:
		g.next = (g.next + 1) % g.route.size()
	var moved := _slide(pos, pos.move_toward(target, speed * delta) - pos)
	if moved.distance_squared_to(pos) > 0.000001:
		g.facing = pos.direction_to(moved)
	g.pos = moved


func _finish(outcome: String) -> void:
	if _done:
		return
	_done = true
	clear_input()
	finished.emit({"outcome": outcome, "exposure": ceili(exposure), "caches": collected.duplicate(), "notice": has_notice})


func _merge_footprints() -> void:
	var used := {}
	for y in _grid.region.size.y:
		for x in _grid.region.size.x:
			var start := Vector2i(x, y)
			if used.has(start) or not _grid.is_point_solid(start):
				continue
			var w := 1
			while x + w < _grid.region.size.x and _grid.is_point_solid(start + Vector2i(w, 0)) and not used.has(start + Vector2i(w, 0)):
				w += 1
			var h := 1
			while y + h < _grid.region.size.y:
				var matches := true
				for k in w:
					var cell := start + Vector2i(k, h)
					if not _grid.is_point_solid(cell) or used.has(cell):
						matches = false
						break
				if not matches:
					break
				h += 1
			_buildings.append(Rect2i(start, Vector2i(w, h)))
			for j in h:
				for k in w:
					used[start + Vector2i(k, j)] = true


func map_rect() -> Rect2:
	var dims := Vector2(_grid.region.size)
	var fitted := dims * minf(size.x / dims.x, size.y / dims.y)
	return Rect2((size - fitted) * 0.5, fitted)


func _draw() -> void:
	if district.is_empty():
		return
	var dims := Vector2(_grid.region.size)
	var bounds := map_rect()
	_unit = bounds.size.x / dims.x
	_offset = bounds.position
	draw_set_transform(_offset, 0, Vector2.ONE * _unit)
	draw_rect(Rect2(Vector2.ZERO, dims), Color("#e1cda9"))
	for x in [7.5, 15.5]:
		draw_line(Vector2(x, 0), Vector2(x, dims.y), Color("#9d896c66"), 0.07)
	for stone: Vector2 in _cobbles:
		draw_line(stone, stone + Vector2(0.10, -0.035), Color("#a494774f"), 0.03)
	for zone: Vector2 in hazards:
		draw_circle(zone, 1.15, Color("#a4453422"))
		for i in 26:
			draw_circle(zone + Vector2.RIGHT.rotated(TAU * i / 26) * 1.15, 0.034, RED)
		_cross(zone)
	for rect: Rect2i in _buildings:
		var box := Rect2(rect)
		draw_rect(box, INK)
		if rect.position.x > 0 and rect.position.y > 0 and rect.end.x < dims.x and rect.end.y < dims.y:
			_draw_roofs(box)
			if (rect.position.x + rect.position.y) % 3 == 0:
				_cross(box.get_center())
		else:
			draw_rect(box.grow(-0.11), Color("#68594b"), false, 0.035)
	for g: Dictionary in guards:
		var fan := PackedVector2Array([g.pos])
		for i in 41:
			var dir: Vector2 = g.facing.rotated(lerpf(-0.56, 0.56, i / 40.0))
			fan.append(g.pos + dir * _ray(g.pos, dir, _range()))
		draw_colored_polygon(fan, Color("#be502b99") if g.alert > 0 else LANTERN)
		var face: Vector2 = g.facing
		var p: Vector2 = g.pos
		draw_colored_polygon(PackedVector2Array([p + face * 0.35, p - face.rotated(0.85) * 0.32, p - face.rotated(-0.85) * 0.32]), INK)
		draw_circle(p + face * 0.3, 0.105, Color("#ffc05a"))
	for i in caches.size():
		if i in collected:
			continue
		var p := caches[i]
		var diamond := PackedVector2Array([p + Vector2.UP*0.29, p + Vector2.RIGHT*0.29, p + Vector2.DOWN*0.29, p + Vector2.LEFT*0.29])
		draw_colored_polygon(diamond, RED if district.loot[i].tainted else Color("#654914"))
		draw_circle(p, 0.075, Color("#ffe8bb"))
	if not has_notice:
		draw_rect(Rect2(notice - Vector2(0.25, 0.32), Vector2(0.5, 0.64)), INK, false, 0.06)
		for i in 3:
			draw_line(notice + Vector2(-0.16, -0.16 + i*0.14), notice + Vector2(0.16, -0.16 + i*0.14), INK, 0.04)
	draw_rect(Rect2(entrance - Vector2(0.44, 0.46), Vector2(0.88, 0.92)), Color("#44665a"), false, 0.1)
	draw_circle(player, 0.34, Color("#fff3cd"))
	draw_circle(player, 0.29, Color("#254d47"))
	draw_colored_polygon(PackedVector2Array([player - Vector2(0, 0.16), player + Vector2(0.15, 0.15), player + Vector2(-0.15, 0.15)]), Color("#f6e6bd"))
	draw_circle(player + Vector2(0, -0.10), 0.09, Color("#f6e6bd"))
	draw_arc(player, 0.34, 0, TAU, 20, INK, 0.04)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	var plaque := Rect2(_offset + Vector2(1.04, entrance.y + 0.56) * _unit, Vector2(52, 24))
	draw_rect(plaque, Color("#e8d5b0"))
	draw_rect(plaque, Color("#44665a"), false, 1)
	draw_string(FONT, plaque.position + Vector2(0, 18), "Gate", HORIZONTAL_ALIGNMENT_CENTER, 52, 19, INK)


## Each solid footprint is a terrace of ink roofs. The collision boundary is its eave.
func _draw_roofs(box: Rect2) -> void:
	var bays := maxi(1, roundi(box.size.x / 1.45))
	var roof_ink := Color("#695946")
	for i in bays:
		var w := box.size.x / bays
		var roof := Rect2(box.position + Vector2(i * w, 0), Vector2(w, box.size.y)).grow(-0.08)
		draw_rect(roof, roof_ink, false, 0.035)
		var hip := minf(roof.size.x, roof.size.y) * 0.34
		var peak := Vector2(roof.get_center().x, roof.position.y + hip)
		var tail := Vector2(peak.x, roof.end.y - hip)
		draw_line(roof.position, peak, roof_ink, 0.035)
		draw_line(Vector2(roof.end.x, roof.position.y), peak, roof_ink, 0.035)
		draw_line(peak, tail, roof_ink, 0.045)
		draw_line(Vector2(roof.position.x, roof.end.y), tail, roof_ink, 0.035)
		draw_line(roof.end, tail, roof_ink, 0.035)
		var chimney := peak + Vector2(-w * 0.20, hip * 0.6)
		draw_rect(Rect2(chimney, Vector2(0.18, 0.24)), roof_ink, false, 0.033)
		for j in 4:
			var hatch := Vector2(roof.position.x + 0.12, lerpf(peak.y, tail.y, (j + 1) / 5.0))
			draw_line(hatch, hatch + Vector2(w * 0.21, -0.08), Color("#494038"), 0.03)
		draw_line(Vector2(peak.x - 0.14, roof.end.y + 0.06), Vector2(peak.x + 0.14, roof.end.y + 0.06), Color("#bc9a6f"), 0.065)


func _cross(p: Vector2) -> void:
	draw_line(p - Vector2(0.16, 0), p + Vector2(0.16, 0), RED, 0.09)
	draw_line(p - Vector2(0, 0.24), p + Vector2(0, 0.24), RED, 0.09)
