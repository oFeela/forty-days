extends SceneTree
## Use a fresh Godot user-data directory for this check, then run again with -- verify-saved.

var _app: Node
var _settings: Node
var _failures := 0
var _shots := ""


func _initialize() -> void:
	call_deferred("_run_checks")


func _check(condition: bool, description: String) -> void:
	if not condition:
		_failures += 1
		push_error(description)


func _button(node: Node, caption: String) -> Button:
	for button: Button in node.find_children("*", "Button", true, false):
		if button.text == caption and button.is_visible_in_tree():
			return button
	_check(false, "Missing visible button: " + caption)
	return null


func _click(control: Control) -> void:
	if control == null:
		return
	var viewport: SubViewport = _app.get_viewport()
	var canvas := current_scene.get_node("GameCanvas") as Control
	var point := canvas.get_global_transform_with_canvas() * (
		viewport.get_final_transform() * control.get_global_rect().get_center()
	)
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = pressed
		root.push_input(event, true)
	await process_frame
	await process_frame


func _enter() -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ENTER
		event.pressed = pressed
		_app.get_viewport().push_input(event, true)
	await process_frame
	await process_frame


func _start_watch() -> void:
	await _click(_button(_app._screen, "Start Game"))
	await _finish_start_fade()
	await _click(_button(_app._screen, "Skip"))
	await _finish_start_fade()
	await _click(_button(_app._screen, "Begin the watch"))
	await _finish_start_fade()


func _finish_start_fade() -> void:
	while _app.transition_fade.visible:
		await process_frame


func _tip(title: String) -> Label:
	if not _app._modals.is_empty() and _app._modals.back().kind == &"tutorial":
		var panel: Control = _app._modals.back().view
		for label: Label in panel.find_children("*", "Label", true, false):
			if label.text == title:
				return label
	_check(false, "Expected tutorial tip: " + title)
	return null


func _shot(name: String) -> void:
	if not _shots.is_empty():
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_png(_shots.path_join(name + ".png")) == OK, name)


func _run_checks() -> void:
	var args := OS.get_cmdline_user_args()
	for arg: String in args:
		if arg.begins_with("screenshots="):
			_shots = arg.trim_prefix("screenshots=")
	root.size = Vector2i(1280, 720) if args.has("normal") else Vector2i(960, 540)
	_settings = root.get_node("UserSettings")
	_settings.large_text = not args.has("normal")
	_settings.reduce_motion = not args.has("animated")
	_settings._apply_text_size()
	change_scene_to_file("res://scenes/app/app_window.tscn")
	await scene_changed
	await process_frame
	_app = current_scene.get_node("GameCanvas/GameViewport/AppRoot")
	var music: AudioStreamPlayer = _app.watch_audio.music
	_check(music.playing and music.stream.loop and not _app.watch_audio.ambience.playing,
		"The main menu plays the music without room ambience")
	var title_playback := music.get_stream_playback()
	await _start_watch()
	_check(music.playing and music.get_stream_playback() == title_playback,
		"The same music loop continues from the main menu into the house")
	if args.has("verify-saved"):
		_check(_app._screen is HouseView and _app._modals.is_empty(), "Returning player goes directly to the room")
		_check(_settings.tutorial_step == _settings.TutorialStep.COMPLETE, "Tutorial progress loaded from disk")
	else:
		await _first_watch()
		_app._leave_run(false)
		_check(_app._screen_scene == _app.MAIN_MENU and music.playing
			and music.get_stream_playback() == title_playback and not _app.watch_audio.ambience.playing,
			"Returning to the main menu keeps the music and stops the room ambience")
	_app.watch_audio.stop_all()
	await create_timer(0.35).timeout
	if _failures == 0:
		print("PASS tutorial persistence" if args.has("verify-saved") else "PASS first-turn tutorial and audio")
	quit(_failures)


func _first_watch() -> void:
	var house: HouseView = _app._screen
	var launcher := house.get_node("Hotspots/Worktable") as BaseButton
	var audio: Node = _app.watch_audio
	var run: RunState = _app._run
	_check(_tip("Look around the room") != null, "Begin the watch shows the room tip")
	await _shot("tutorial_room")
	_check(audio.ambience.playing and audio.ambience.stream.loop and audio.music.playing
		and audio.music.stream.loop, "Room ambience and music are looped")
	await _click(house.get_node("Hotspots/Door"))
	_check(_app._modals.is_empty() and _app._ledger == null and launcher.has_focus()
		and _settings.tutorial_step == _settings.TutorialStep.LEDGER,
		"Clicking the tutorial backdrop advances one tip without activating controls underneath")
	await create_timer(1.45).timeout
	await _click(house.get_node("Hotspots/Door"))
	_check(audio.feedback.playing and audio.feedback.stream.resource_path.ends_with("sfx08_door_touch.wav"),
		"Door interaction plays the timber sound")
	_check(_app._ledger == null, "The door only opens its inspection")
	await _click(_button(_app._modals.back().view, "Close"))
	await create_timer(0.8).timeout
	await _click(launcher)
	_check(audio.feedback.playing and audio.feedback.stream.resource_path.ends_with("sfx05_paper_shift.wav"),
		"Opening the ledger plays a quiet paper sound")
	var ledger: LedgerShell = _app._ledger
	var ledger_tip := _tip("Read and choose")
	_check(is_equal_approx(ledger.modulate.a, 1.0), "The book is visible during the ledger tip")
	await _shot("tutorial_ledger")
	await _click(ledger_tip)
	_check(_app._modals.is_empty() and ledger.get_node("Book/Reading").has_focus(),
		"Clicking the tutorial panel restores ledger focus")
	await _click(_button(ledger, "Look around"))
	await create_timer(0.9).timeout
	await _click(launcher)
	_check(not audio.feedback.playing and _app._modals.is_empty(),
		"Reopening the same ledger repeats neither the sound nor the tip")
	if not _settings.reduce_motion:
		await create_timer(0.22).timeout
	await _click(_button(ledger, "Go to the choices"))
	await _enter()
	_check(run.snapshot().phase == RunState.Phase.ENCOUNTER_RESULT, "A first-time player can commit a choice")
	await _click(_button(ledger, "Continue"))
	_check(_tip("Share the food") != null, "The ration tip appears when food can be allocated")
	await _shot("tutorial_rations")
	await _enter()
	_check(_app._modals.is_empty() and _settings.tutorial_step == _settings.TutorialStep.COMPLETE,
		"Keyboard dismissal completes the tutorial")
	await _click(_button(ledger, "Serve everyone here"))
	await _click(_button(ledger, "Serve 3 portions"))
	_check(run.snapshot().phase == RunState.Phase.TURN_CLOSE and run.snapshot().stock[RunState.FOOD] == RunState.START_STOCK[RunState.FOOD] - 3,
		"First-turn rations apply exactly once")
	await _click(_button(ledger, "Next five days"))
	if _settings.reduce_motion:
		_check(not _app.transition_fade.visible, "Reduced motion skips the date animation")
	else:
		await create_timer(0.3).timeout
		_check(_app.transition_label.is_visible_in_tree(), "The animated date card accompanies the turn sound")
	_check(run.snapshot().turn.id == "T02" and audio.effects.playing
		and audio.effects.stream.resource_path.ends_with("sfx09_turn_passage.wav"), "Advancing the watch plays the turn sound")
	if _settings.reduce_motion:
		await create_timer(0.9).timeout
	else:
		await _finish_start_fade()
		await process_frame
	_check(audio.effects.playing and audio.effects.stream.resource_path.ends_with("sfx03_blanket_shift.wav"),
		"The turn sound gives way to the next story cue")

	await _click(_button(house, "Pause"))
	await _click(_button(_app._modals.back().view, "Settings"))
	var panel: Control = _app._modals.back().view
	await _shot("audio_settings")
	panel.get_node("%Effects").value = 0
	panel.get_node("%Ambience").value = 0
	_check(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Effects"))
		and AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Ambience")),
		"Setting both sliders to zero mutes effects, ambience and music")
	_check(not audio.caption.is_empty(), "Mute leaves the story caption intact")
	await _click(_button(panel, "Back"))
	await _click(_button(_app._modals.back().view, "Restart run"))
	await _click(_button(_app._modals.back().view, "Restart run"))
	await _finish_start_fade()
	_check(_app._modals.is_empty() and _app._run.snapshot().turn.id == "T01", "Restart skips completed tips")
	_settings.tutorial_step = _settings.TutorialStep.ROOM
	await _app._begin_watch()
	_check(_tip("Look around the room") != null, "A fresh profile can opt out from the first tip")
	await _click(_button(_app._modals.back().view, "Skip tutorial"))
	await _click(_app._screen.get_node("Hotspots/Worktable"))
	_check(_settings.tutorial_step == _settings.TutorialStep.COMPLETE and _app._modals.is_empty(),
		"Skip tutorial also suppresses the remaining tips")
