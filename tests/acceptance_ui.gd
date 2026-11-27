extends SceneTree

var _app: Node
var _viewport: Viewport
var _failures := 0


func _initialize() -> void:
	call_deferred("_run_checks")


func _check(condition: bool, description: String) -> void:
	if not condition:
		_failures += 1
		push_error(description)


func _mouse(position: Vector2, index := MOUSE_BUTTON_LEFT, double_click := false) -> void:
	var canvas := current_scene.get_node("GameCanvas") as Control
	var point := canvas.get_global_transform_with_canvas() * (_viewport.get_final_transform() * position)
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	var event := InputEventMouseButton.new()
	event.button_index = index
	event.double_click = double_click
	event.position = point
	event.global_position = point
	event.pressed = true
	root.push_input(event, true)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event, true)


func _key(code: Key, pressed: bool, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	event.echo = echo
	_viewport.push_input(event, true)


func _tap(code: Key) -> void:
	_key(code, true)
	_key(code, false)


func _button(node: Node, caption: String) -> BaseButton:
	for child in node.find_children("*", "BaseButton", true, false):
		if child.is_visible_in_tree() and (child.text == caption or child.accessibility_name == caption):
			return child
	return null


func _click(control: Control) -> void:
	_mouse(control.get_global_rect().get_center())
	await process_frame


func _choose(node: Node, caption: String) -> void:
	var button := _button(node, caption)
	assert(button != null and not button.disabled, caption)
	for i in range(28):
		if button.has_focus():
			break
		_tap(KEY_TAB)
	_check(button.has_focus(), "Keyboard reached %s" % caption)
	_tap(KEY_ENTER)
	await process_frame
	await process_frame


func _run_checks() -> void:
	var args := OS.get_cmdline_user_args()
	var target := Vector2i(960, 540) if args.has("small") else Vector2i(1280, 720)
	root.size = target
	var settings := root.get_node("UserSettings")
	settings.tutorial_step = settings.TutorialStep.COMPLETE
	settings.reduce_motion = true
	settings.large_text = args.has("large")
	settings._apply_text_size()
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"), true)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Ambience"), true)
	change_scene_to_file("res://scenes/app/app_window.tscn")
	await scene_changed
	await process_frame
	_app = current_scene.get_node("GameCanvas/GameViewport/AppRoot")
	_viewport = _app.get_viewport()
	_check((current_scene.get_node("GameCanvas") as Control).size == Vector2(target), "Integer-fit canvas")
	await _click(_button(_app._screen, "Start Game"))
	await _choose(_app._screen, "Skip")
	await _choose(_app._screen, "Begin the watch")
	var room := _app._screen as HouseView
	if args.has("short"):
		_app._run._stock[RunState.FOOD] = 1
	var before := _app._run.snapshot() as Dictionary
	var door := room.get_node("Hotspots/Door") as Button
	var table := room.get_node("Hotspots/Worktable") as Button
	var launcher := room.get_node("OpenLedger") as BaseButton
	_check(launcher is TextureButton and launcher.tooltip_text == "Open today’s ledger", "Illustrated ledger launcher has an action tooltip")
	var cupboard := room.get_node("Hotspots/Cupboard") as Button
	await _click(cupboard)
	if _app._modals.is_empty():
		_check(false, "Cupboard opens an inspection")
	else:
		var inspection: Control = _app._modals.back().view
		var food_rows := 0
		var has_usage_hint := false
		for label: Label in inspection.find_children("*", "Label", true, false):
			if label.text.begins_with("Food · "):
				food_rows += 1
				var stock_row := label.get_parent().get_parent() as Control
				has_usage_hint = stock_row.tooltip_text.begins_with("Feed one person per portion") \
					and label.accessibility_description == stock_row.tooltip_text
		_check(food_rows == 1, "Cupboard shows a single food row")
		_check(has_usage_hint, "Compact cupboard keeps the refined supply description as a hint")
		await _click(_button(inspection, "Close"))
	for source in [door, table, launcher]:
		await _click(source)
		var ledger: LedgerShell = _app._ledger
		_check(ledger != null and ledger.visible and _app._run.snapshot() == before,
			"Door, table and fallback open the same uncommitted page")
		_check(not room.get_node("Hotspots").visible and room.get_node("Room").visible,
			"Book leaves the room visible and suppresses its inputs")
		_mouse(door.get_global_rect().get_center())
		_check(_app._modals.is_empty() and _app._run.snapshot() == before, "No input leaks to the door")
		await _click(_button(ledger, "Look around"))
		_check(source.has_focus(), "Look around restores the room caller")
	_check(launcher.tooltip_text == "Return to ledger", "Ledger launcher shows the return action")

	await _click(launcher)
	var ledger: LedgerShell = _app._ledger
	await _choose(ledger, "Ask the parish to check on us")
	await _choose(ledger, "Continue")
	var next_choice := "Serve 1 portion to Margaret" if args.has("short") else "Serve everyone here"
	await _choose(ledger, next_choice)
	await _choose(ledger, "Clear selection")
	_check(_button(ledger, next_choice).has_focus() and _app._run.snapshot().stock == before.stock,
		"Clear selection keeps keyboard focus on an available ration action and preserves stock")
	await _choose(ledger, "Serve 1 portion to Margaret")
	var draft := _button(ledger, "Serve 1 portion to Margaret")
	var ration_page := _app._run.snapshot() as Dictionary
	_tap(KEY_L)
	_tap(KEY_ESCAPE)
	_check(draft.button_pressed and _app._run.snapshot() == ration_page, "Past entries retains draft portions")
	await _click(_button(ledger, "Look around"))
	await _click(launcher)
	_check(draft.button_pressed and _app._run.snapshot() == ration_page, "Look around retains draft portions")

	var trip := _prepare_trip()
	_app._run = trip
	room.present(trip.snapshot(), true)
	_app._present_ledger(trip.snapshot())
	await process_frame
	await process_frame
	var decision := trip.snapshot()
	var reading := ledger.get_node("Book/Reading") as ScrollContainer
	reading.scroll_vertical = 75
	var saved := ledger.scroll_position()
	_tap(KEY_L)
	_tap(KEY_ESCAPE)
	_check(ledger.scroll_position() == saved and trip.snapshot() == decision, "Past entries preserves trip page and scroll")
	await _click(_button(ledger, "Look around"))
	await _click(launcher)
	_check(ledger.scroll_position() == saved and trip.snapshot() == decision, "Look around preserves trip page and scroll")
	var send := _button(ledger, "Send Thomas to look for food")
	ledger.focus_reading_control(send)
	await process_frame
	var at := send.get_global_rect().get_center()
	var expected := RandomNumberGenerator.new()
	expected.state = trip._trip_rng.state
	expected.randi_range(1, 100)
	if args.has("double-click"):
		_mouse(at)
		_mouse(at, MOUSE_BUTTON_LEFT, true)
	else:
		_key(KEY_ENTER, true)
		for i in range(3):
			_key(KEY_ENTER, true, true)
		_key(KEY_ENTER, false)
		await process_frame
		for i in range(3):
			_key(KEY_ENTER, true, true)
	var sent := trip.snapshot()
	_check(sent.phase == RunState.Phase.TRIP_RESULT and sent.people[1].presence == "Away" and sent.people[1].weariness == 2,
		"Repeated activation applies just the departure")
	_check(trip._trip_rng.state == expected.state and sent.trip.is_empty(), "One private draw")
	_tap(KEY_ESCAPE)
	var resume := _button(_app._modals.back().view, "Resume")
	await _click(resume)
	_check(trip._trip_rng.state == expected.state and trip.snapshot() == sent, "Pause does not redraw the trip")
	await _click(_button(ledger, "Look around"))
	_check(not room.get_node("Room/Art/Thomas").visible
		and room.get_node("Room/Art/Margaret").visible and room.get_node("Room/Art/Nell").visible,
		"Only Thomas disappears")
	_check(room.get_node("Hotspots/Thomas/Tags/Status").text == "Away", "Room exposes Thomas's absence")
	_app.watch_audio.stop_watch()
	await create_timer(0.25).timeout
	if _failures == 0:
		print("PASS room routes, modal blocking, draft and scroll restoration, and single trip draw")
	quit(0 if _failures == 0 else 1)


func _prepare_trip() -> RunState:
	var run := RunState.start_new()
	for turn in range(1, 5):
		_commit(run, "E%02d.A" % turn)
		_commit(run, RunState.CONTINUE)
		_commit(run, RunState.COMMIT_RATIONS, ["CH01", "CH02", "CH03"] if turn < 4 else ["CH02"])
		_commit(run, RunState.CONTINUE)
	_commit(run, "E05.D")
	_commit(run, RunState.CONTINUE)
	return run


func _commit(run: RunState, action: String, picks := []) -> void:
	assert(run.commit_action(action, run.snapshot().token, picks).ok, action)
