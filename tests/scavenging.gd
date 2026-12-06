extends SceneTree
## Run headless for checks. With a renderer, pass -- screenshots=<directory> [large].
const LANES := preload("res://scenes/scavenging/lane_canvas.gd")
var failures := 0
var output := ""
var app: Node


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func act(run: RunState, action: String, details := {}, portions := []) -> Dictionary:
	var result := run.commit_action(action, run.snapshot().token, portions, details)
	check(result.ok, "%s: %s" % [action, result.get("reason", "")])
	return run.snapshot()


func rations_at(turn: int, roll := 1) -> RunState:
	var run := RunState.start_new(RunContent.DEFAULT_PATH, roll)
	run._open_turn(turn)
	var choice: Dictionary = run.snapshot().encounter.actions[1 if turn == 8 else 0]
	act(run, choice.id)
	act(run, RunState.CONTINUE)
	return run


func depart(run: RunState, person: String, district: String) -> void:
	act(run, RunState.OPEN_MAP)
	act(run, RunState.DEPART, {"person": person, "district": district})


func account(outcome: String, caches: Array, exposure: int, notice := false) -> Dictionary:
	return {"outcome": outcome, "caches": caches, "exposure": exposure, "notice": notice}


func _state_checks() -> void:
	var city: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RunContent.DISTRICTS_PATH))
	check(RunContent.validate_scavenging(city).is_empty(), "Five authored districts validate")
	for field in ["evidence_ids", "loot", "maze", "patrols"]:
		var broken := city.duplicate(true)
		match field:
			"evidence_ids": broken.districts[0].evidence_ids = ["H00"]
			"loot": broken.districts[0].loot[0].item = "gold"
			"maze": broken.districts[0].maze[0] = "."
			"patrols": broken.districts[0].patrols = [[[2, 2], [3, 2]]]
		check(not RunContent.validate_scavenging(broken).is_empty(), "Reject malformed " + field)
	for turn in range(1, 9):
		var run := rations_at(turn)
		var before := run.snapshot()
		var eligible := turn >= 2 and turn <= 7
		check(run.preview_action(RunState.OPEN_MAP, before.token).ok == eligible, "Eligible turn %d" % turn)
		if eligible:
			var rng_state := run._trip_rng.state
			act(run, RunState.OPEN_MAP)
			var after := act(run, RunState.STAY)
			check(after.people == before.people and after.stock == before.stock and before.history == after.history and rng_state == run._trip_rng.state, "Staying inside costs nothing")
			check(not after.map_available, "One map decision per turn")
	var run := rations_at(2)
	act(run, RunState.OPEN_MAP)
	var token: String = run.snapshot().token
	for condition: String in ["Away", "Deceased", "Left", "weary", "fever"]:
		var p: Dictionary = run._people.CH03
		p.presence = condition if condition in ["Away", "Deceased", "Left"] else "Home"
		p.weariness = 7 if condition == "weary" else 1
		p.illness_stage = 3 if condition == "fever" else 0
		check(not run.preview_action(RunState.DEPART, token, [], {"person":"CH03", "district":"market"}).ok, "Traveler gate " + condition)
	run._people.CH03.illness_stage = 0
	act(run, RunState.DEPART, {"person":"CH03", "district":"market"})
	var sent := run.snapshot()
	for bags in [[0, 0], [0, 1, 2], [8]]:
		check(not run.commit_action(RunState.RETURN, sent.token, [], account("escaped", bags, 20)).ok and run.snapshot() == sent, "Reject invalid or oversized haul")
	var report := act(run, RunState.RETURN, account("caught", [0], 40, true))
	check(report.stock.IT01 == sent.stock.IT01 and report.result.weariness_deltas.CH03 == 3 and report.clearance_held, "Capture confiscates loot and holds clearance")
	check(report.people[2].illness_stage == 1 and not report.result.has("street_notice"), "Exposure on return and confiscated notice")
	check(not run.commit_action(RunState.RETURN, sent.token, [], account("caught", [], 0)).ok, "Return is idempotent")
	act(run, RunState.CONTINUE)
	act(run, RunState.COMMIT_RATIONS)
	check(run.snapshot().people[2].illness_stage == 2, "Unchecked fever worsens")
	act(run, RunState.CONTINUE)
	act(run, "E03.C")
	act(run, RunState.CONTINUE)
	act(run, RunState.COMMIT_RATIONS)
	check(run.snapshot().people[2].illness_stage == 3, "A watch remains to relieve critical fever")
	act(run, RunState.CONTINUE)
	act(run, "E04.A")
	act(run, RunState.CONTINUE)
	var loss := act(run, RunState.COMMIT_RATIONS)
	check(loss.people[2].presence == "Deceased" and loss.phase == RunState.Phase.TURN_CLOSE, "Nell's death is recorded and the watch continues")
	var next := act(run, RunState.CONTINUE)
	check(next.encounter.dialogue.all(func(line): return line.speaker_id != "CH03"), "Absent speakers stay absent")
	for id: String in ["CH01", "CH02"]:
		var fatal := rations_at(3)
		fatal._set_illness_stage(2, id)
		depart(fatal, id, "tenements")
		var food_before: int = fatal.snapshot().stock.IT01
		var infected := act(fatal, RunState.RETURN, account("escaped", [2], 85))
		check(infected.people[0 if id == "CH01" else 1].illness_stage == 3 and infected.stock.IT01 == food_before + 2, "Tainted haul and fever")
		act(fatal, RunState.CONTINUE)
		act(fatal, RunState.COMMIT_RATIONS, {}, ["CH02"])
		act(fatal, RunState.CONTINUE)
		var critical := act(fatal, "E04.C")
		if critical.phase != RunState.Phase.ENDING:
			act(fatal, RunState.CONTINUE)
			critical = act(fatal, RunState.COMMIT_RATIONS)
		check(critical.phase == RunState.Phase.ENDING and critical.result.id == ("END05" if id == "CH01" else "END04"), "Fever ending for " + id)
	var herbs := rations_at(3, 100)
	herbs._set_illness_stage(3, "CH03")
	depart(herbs, "CH02", "apothecary")
	var relief := act(herbs, RunState.RETURN, account("escaped", [0,1,4], 20, true))
	check(relief.people[2].illness_stage == 2 and relief.people[1].illness_stage == 1 and relief.result.has("street_notice"), "Herbs help the sickest at home and the notice survives")
	check(relief.result.date == "1665-10-01" and relief.result.stock_deltas == {"IT04":1, "IT03":1}, "Exact date and haul")
	var carry := rations_at(2)
	depart(carry, "CH03", "tenements")
	var loadout := act(carry, RunState.RETURN, account("escaped", [0, 2], 0))
	check(loadout.result.stock_deltas == {"IT01": 2}, "Nell takes only the last portion that fits")
	var empty := rations_at(8)
	for p: Dictionary in empty._people.values():
		p.weariness = RunState.MAX_WEARINESS
	var final_watch := act(empty, RunState.COMMIT_RATIONS)
	check(final_watch.result.id == "END06" and final_watch.people.all(func(p): return p.presence != "Home"), "All losses settle before the empty-house ending")
	var dawn := rations_at(2)
	depart(dawn, "CH01", "church")
	var late := act(dawn, RunState.RETURN, account("dawn", [0], 0))
	check(late.result.stock_deltas.is_empty() and late.result.weariness_deltas.CH01 == 1, "Dawn costs the haul")


func _lane_checks() -> void:
	var city := RunContent.load_file()
	for district: Dictionary in city.districts.values():
		var lane := LANES.new()
		lane.configure(district, RunState.TRAVELERS.CH01)
		check(not lane._visible_to(Vector2(1.5, 2.5), Vector2(10.5, 2.5)), "A building blocks the lantern in " + district.name)
		var entry := lane.player
		for i in 60:
			lane.advance(1.0 / 60, Vector2.LEFT)
		check(lane.player.x > 1 and lane.player.x < entry.x, "The player stops at a wall")
		lane.player = lane.hazards.front()
		lane.advance(0.02, Vector2.ZERO)
		check(lane.exposure > 0, "Marked lane adds exposure")
		var guard: Dictionary = lane.guards.front()
		lane.player = guard.pos + guard.facing * 0.28
		var events: Array = []
		lane.finished.connect(func(record): events.append(record))
		lane.advance(0.02, Vector2.ZERO)
		check(events.size() == 1 and events[0].outcome == "caught", "Patrol captures a visible player")
		lane.free()
	var late := LANES.new()
	late.configure(city.districts.bakers, RunState.TRAVELERS.CH03)
	var ended: Array = []
	late.finished.connect(func(record): ended.append(record))
	late.remaining = 0.01
	late.advance(0.02, Vector2.ZERO)
	check(ended.size() == 1 and ended[0].outcome == "dawn", "Watch change ends the run")
	late.free()


func _key(code: Key, pressed: bool) -> void:
	var input := InputEventKey.new()
	input.keycode = code
	input.pressed = pressed
	app.get_viewport().push_input(input, true)


func _walk(lanes: Control, code: Key, frames: int) -> void:
	_key(code, true)
	for i in frames:
		lanes._physics_process(1.0 / 60)
	_key(code, false)


func _contrast(ink: Color, paper: Color) -> float:
	var a := ink.srgb_to_linear().get_luminance()
	var b := paper.srgb_to_linear().get_luminance()
	return (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)


func _check_paper_text(view: Control, paper: Color) -> void:
	for label: Label in view.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and not label.text.is_empty():
			check(_contrast(label.get_theme_color(&"font_color"), paper) >= 4.5,
				"Dark ink for " + label.text.left(32))


func _check_map_layout(map: Control) -> void:
	var district: Rect2 = map._district.get_global_rect()
	var traveler: Rect2 = map._person_selector.get_global_rect()
	check(not district.intersects(traveler), "Both map choices can be read independently")
	check(is_equal_approx(district.position.x, traveler.position.x)
		or is_equal_approx(district.position.y, traveler.position.y), "The district and traveler controls share an alignment edge")
	for rating: Control in [map._patrol, map._exposure]:
		for label: Label in rating.find_children("*", "Label", true, false):
			check(label.get_line_count() == 1, "Map rating stays on one line: " + label.text)
	var warning: Rect2 = map._walker.get_global_rect()
	check(map._walker.is_visible_in_tree() and map.get_global_rect().encloses(warning)
		and not warning.intersects(map._send.get_global_rect()), "The traveler warning fits beside the dispatch action")


func _check_hud(night: Control) -> void:
	var lane: Control = night.lanes
	var seconds := ceili(lane.remaining)
	check(night.clock_label.text.contains("%d:%02d" % [seconds / 60, seconds % 60]), "The clock shows the actual time left")
	check(night.bundle_label.text.replace(" ", "").contains("%d/%d" % [lane.packed, lane.profile.capacity]),
		"The bundle count matches the traveler's load and capacity")
	check(night.exposure_label.text.replace(" ", "").contains("%d/100" % ceili(lane.exposure)),
		"The exposure reading matches the danger accumulated in the lane")
	check(is_equal_approx(night.exposure_bar.value, ceili(lane.exposure)), "The exposure gauge follows its numerical reading")
	for value: Label in [night.clock_label, night.bundle_label, night.exposure_label]:
		check(value.is_visible_in_tree() and night.get_global_rect().encloses(value.get_global_rect())
			and not night.reading.is_ancestor_of(value), "Live reading stays on screen while instructions scroll: " + value.text)


func _run() -> void:
	_state_checks()
	_lane_checks()
	var large := OS.get_cmdline_user_args().has("large")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("screenshots="):
			output = arg.trim_prefix("screenshots=")
	root.size = Vector2i(960, 540) if large else Vector2i(1280, 720)
	var settings := root.get_node("UserSettings")
	settings.reduce_motion = true
	settings.large_text = large
	settings.tutorial_step = settings.TutorialStep.COMPLETE
	settings._apply_text_size()
	change_scene_to_file("res://scenes/app/app_window.tscn")
	await scene_changed
	app = current_scene.get_node("GameCanvas/GameViewport/AppRoot")
	var run := rations_at(2)
	app._run = run
	app._show_screen(app.HOUSE)
	app._open_ledger(run.snapshot().phase)
	var ration: Control = app._ledger.get_node("Book/Reading/PageMargin/Page").get_child(0)
	ration._checks.CH02.button_pressed = true
	var map_button: Button
	for button: Button in app._ledger.find_children("*", "Button", true, false):
		if button.text == "City map · Slip out at night":
			map_button = button
	map_button.pressed.emit()
	await process_frame
	var map: Control = app._modals.back().view
	check(map.first_focus.has_focus(), "Keyboard opens on Stay inside")
	await _shot("city-map")
	_check_paper_text(map, map.PAPER)
	for picker: Control in [map._district, map._person_selector]:
		check(map.get_global_rect().encloses(picker.get_global_rect()) and not map.reading.is_ancestor_of(picker),
			"Both selectors stay outside the scrolling notes")
		var popup: PopupMenu = (map._district if picker == map._district else map._person).get_popup()
		var surface: StyleBoxFlat = popup.get_theme_stylebox("panel")
		var highlight: StyleBoxFlat = popup.get_theme_stylebox("hover")
		check(_contrast(popup.get_theme_color("font_color"), surface.bg_color) >= 4.5
			and _contrast(popup.get_theme_color("font_disabled_color"), surface.bg_color) >= 4.5
			and _contrast(popup.get_theme_color("font_hover_color"), highlight.bg_color) >= 4.5,
			"Readable menu items including focused and unavailable choices")
	_key(KEY_TAB, true)
	_key(KEY_TAB, false)
	check(map._district.has_focus(), "Tab reaches the visible district selector")
	for i in map._district.item_count:
		map._select_district(i)
		check(not map._lore.text.is_empty() and map._lore.text == map._districts[i].lore, "Selected district shows its historical note")
	map._select_district(0)
	map._person_selector.grab_focus()
	_key(KEY_ENTER, true)
	_key(KEY_ENTER, false)
	await process_frame
	await process_frame
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	check(not map._person_menu_overlay.visible and map._person_selector.has_focus() and app._modals.back().kind == &"city_map",
		"Escape dismisses the traveller list and restores its focus without pausing")
	_key(KEY_ENTER, true)
	_key(KEY_ENTER, false)
	await process_frame
	await process_frame
	for i in 2:
		_key(KEY_TAB, true)
		_key(KEY_TAB, false)
	check(map._person_menu_buttons[2].has_focus(), "Tab stays in the list and reaches Nell")
	_key(KEY_ENTER, true)
	_key(KEY_ENTER, false)
	await process_frame
	await process_frame
	_check_map_layout(map)
	check("Nell is a child" in map._walker.text, "Nell’s warning stays above the actions")
	map._person.select(0)
	map._select_person(0)
	map._send.grab_focus()
	_key(KEY_ENTER, true)
	_key(KEY_ENTER, false)
	await process_frame
	var night: Control = app._modals.back().view
	var lane: Control = night.lanes
	# Advance fixed ticks below so headless and rendered captures follow the same patrol.
	lane.set_physics_process(false)
	check(night.lanes.has_focus(), "Keyboard goes straight to the lanes")
	await _shot("stealth-maze")
	_check_hud(night)
	_check_paper_text(night, night.PAPER)
	_walk(lane, KEY_D, 89)
	_walk(lane, KEY_UP, 22)
	check(lane.collected == [0], "A keyboard walk reaches a cache")
	_walk(lane, KEY_S, 22)
	# Cross the edge of a marked lane, take cover, and wait for the watch-change bell.
	_walk(lane, KEY_RIGHT, 67)
	for i in 330:
		lane.advance(1.0 / 60, Vector2.ZERO)
	_walk(lane, KEY_LEFT, 27)
	for i in range(maxi(0, ceili((lane.remaining - 11.9) * 60))):
		lane.advance(1.0 / 60, Vector2.ZERO)
	check(lane.packed == 1 and lane.exposure > 20 and ceili(lane.remaining) == 12,
		"The return journey shows a loaded traveler with exposure and time pressure")
	_check_hud(night)
	await _shot("return-before-dawn")
	var food_before: int = run.snapshot().stock.IT01
	_walk(lane, KEY_LEFT, 133)
	var back := run.snapshot()
	check(back.phase == RunState.Phase.SCAVENGING_REPORT and back.stock.IT01 == food_before + 1, "Return to the gate banks the bread")
	check(back.result.record_label.ends_with("Returned after two nights") and back.history.back() == back.result, "Dated report recorded once in Past Entries")
	await _shot("scavenging-report")
	_check_paper_text(app._ledger.get_node("Book/Reading/PageMargin/Page"), Color("#e8d5b0"))
	app._submit_ledger(RunState.CONTINUE, back.token)
	check(run.snapshot().phase == RunState.Phase.RATIONS and not run.snapshot().map_available, "Return resumes the same ration step")
	ration = app._ledger.get_node("Book/Reading/PageMargin/Page").get_child(0)
	check(ration._checks.CH02.button_pressed, "Draft ration choices survive the two-night trip")
	app.watch_audio.stop_all()
	unload_current_scene()
	await create_timer(0.35).timeout
	if failures == 0:
		print("PASS scavenging content, five mazes, keyboard extraction, capture, dawn, reports and illness")
	quit(failures)


func _shot(label: String) -> void:
	if output.is_empty():
		return
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var directory := ProjectSettings.globalize_path(output)
	check(DirAccess.make_dir_recursive_absolute(directory) == OK, "Screenshot directory")
	var img := root.get_texture().get_image()
	check(img.get_size() == root.size, "Rendered at requested resolution")
	check(img.save_png(directory.path_join(label + ".png")) == OK, "Saved " + label)
