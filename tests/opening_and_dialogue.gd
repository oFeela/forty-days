extends SceneTree
## Checks the opening scene, the speaker layout of ledger dialogue, and stacked pop-ups.
##   godot --headless --path . --script res://tests/opening_and_dialogue.gd

const OPENING := preload("res://scenes/opening/opening.gd")

var _app: Node
var _failures := 0


func _initialize() -> void:
	call_deferred("_run_checks")


func _check(condition: bool, description: String) -> void:
	if not condition:
		_failures += 1
		push_error(description)


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		_app.get_viewport().push_input(event, true)
	await process_frame


func _labels(node: Node, variation: StringName = &"") -> Array[String]:
	var found: Array[String] = []
	for label: Label in node.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and (variation.is_empty() or label.theme_type_variation == variation):
			found.append(label.text)
	return found


func _run_checks() -> void:
	root.size = Vector2i(1280, 720)
	var settings := root.get_node("UserSettings")
	settings.tutorial_step = settings.TutorialStep.COMPLETE
	settings.reduce_motion = true
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"), true)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Ambience"), true)
	change_scene_to_file("res://scenes/app/app_window.tscn")
	await scene_changed
	await process_frame
	_app = current_scene.get_node("GameCanvas/GameViewport/AppRoot")

	# Start Game opens the opening scene; Enter walks through every card to the supplies page.
	await _app._start_game()
	var opening: Node = _app._screen
	_check(opening.get_script() == OPENING and opening.current_card() == 0, "Start Game shows the first opening card")
	_check(opening.get_node("%Next").has_focus(), "Next has keyboard focus")
	for i in range(opening.card_count() - 1):
		await _key(KEY_ENTER)
	_check(opening.current_card() == opening.card_count() - 1, "Enter steps through the cards")
	_check(opening.get_node("%Next").text == "See what we have" and not opening.get_node("%Skip").visible,
		"Last card leads to the supplies")
	await _key(KEY_ENTER)
	await process_frame
	_check(_app._screen_scene == _app.INTRO, "Last card opens the starting supplies")

	# Skip goes straight to the supplies; a click on the picture advances; Escape returns to the menu.
	await _app._start_game()
	opening = _app._screen
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	opening._on_backdrop_gui_input(click)
	_check(opening.current_card() == 1, "Clicking the picture shows the next card")
	opening.get_node("%Skip").pressed.emit()
	await process_frame
	_check(_app._screen_scene == _app.INTRO, "Skip opens the starting supplies")
	await _app._start_game()
	await _key(KEY_ESCAPE)
	_check(_app._screen_scene == _app.MAIN_MENU, "Escape leaves the opening for the main menu")

	# Dialogue names the speaker and their role, then asks the question before the choices.
	await _app._start_game()
	_app._screen.skip()
	await process_frame
	await _app._begin_watch()
	var run: RunState = _app._run
	_app._open_ledger(run.snapshot().phase)
	await process_frame
	var page: Node = _app._ledger.get_node("Book/Reading/PageMargin/Page")
	var speakers := _labels(page, &"SpeakerName")
	_check(speakers.has("Pike · the watchman") and speakers.has("Margaret · you"), "First lines name speaker and role")
	_check(speakers.count("Pike") == 1, "Later lines name the speaker only")
	var plain := _labels(page, &"PaperLabel")
	_check(not plain.any(func(text: String) -> bool: return text.begins_with("Pike:")), "Dialogue has no name prefix")
	_check(_labels(page, &"LedgerSubheading").has("Who should Pike take your message to?"), "Question before the choices")
	var watch: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RunContent.DEFAULT_PATH))
	for encounter: Dictionary in watch.encounters:
		_check(encounter.has("prompt"), "%s asks its question" % encounter.id)

	# The ration count replaces the plain food line in the account header.
	_app._submit_ledger("E01.A", run.snapshot().token)
	_app._submit_ledger(RunState.CONTINUE, run.snapshot().token)
	await process_frame
	var header: Node = _app._ledger.get_node("Book/Account/Header")
	_check(not header.get_node("Food").visible and _labels(header).has("Food · %d portions · 0 chosen" % run.snapshot().stock.IT01),
		"Ration summary sits in the header")

	# A pop-up opened from another pop-up replaces it, and closing it brings the first one back.
	_app._close_ledger(true)
	await process_frame
	_app._open_pause()
	var pause: Control = _app._modals.back().view
	_app._confirm_leave(true)
	_check(not pause.visible, "Pause panel hides under the confirmation")
	_app._pop_modal()
	_check(pause.visible, "Pause panel returns after the confirmation closes")
	_app._pop_modal()

	_app.watch_audio.stop_all()
	await create_timer(0.2).timeout
	if _failures == 0:
		print("PASS opening scene, dialogue speakers and questions, ration header, stacked pop-ups")
	quit(0 if _failures == 0 else 1)
