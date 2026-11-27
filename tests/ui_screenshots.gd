extends SceneTree
## Walks every screen of the game and saves a PNG of each, for a visual check.
## Needs a real window (do not pass --headless):
##   godot --path . --script res://tests/ui_screenshots.gd -- out=/tmp/shots size=1280x720 [large]

var _app: Node
var _out := ""
var _count := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var size := Vector2i(1280, 720)
	var large := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.trim_prefix("out=")
		elif arg.begins_with("size="):
			var parts := arg.trim_prefix("size=").split("x")
			size = Vector2i(int(parts[0]), int(parts[1]))
		elif arg == "large":
			large = true
	if _out.is_empty():
		push_error("Pass out=<folder>")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	root.size = size
	var settings := root.get_node("UserSettings")
	settings.tutorial_step = settings.TutorialStep.COMPLETE
	settings.reduce_motion = true
	settings.large_text = large
	settings._apply_text_size()
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"), true)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Ambience"), true)
	change_scene_to_file("res://scenes/app/app_window.tscn")
	await scene_changed
	_app = current_scene.get_node("GameCanvas/GameViewport/AppRoot")
	await _shot("main_menu")
	_app._open_settings()
	await _shot("settings")
	_app._pop_modal()
	_app._open_credits()
	await _shot("credits")
	_app._pop_modal()

	await _app._start_game()
	var opening: Node = _app._screen
	for i in range(opening.card_count()):
		opening.show_card(i)
		await _shot("opening_card_%d" % (i + 1))
	opening.advance()
	await process_frame
	await _shot("starting_supplies")

	await _app._begin_watch()
	await _shot("room_turn1")
	var run: RunState = _app._run
	_app._open_ledger(run.snapshot().phase)
	await _shot("ledger_encounter_E01")
	_app._open_inspection("ST01")
	await _shot("inspection_door_over_ledger")
	_app._pop_modal()
	_app._submit_ledger("E01.A", run.snapshot().token)
	await _shot("ledger_reaction_E01")
	_app._submit_ledger(RunState.CONTINUE, run.snapshot().token)
	await _shot("ledger_rations_T01")
	_app._open_ration_help()
	await _shot("ration_help")
	_app._pop_modal()
	_app._open_history()
	await _shot("past_entries")
	_app._pop_modal()
	_app._submit_ledger(RunState.COMMIT_RATIONS, run.snapshot().token, ["CH01", "CH02", "CH03"])
	await _shot("ledger_turn_close_T01")
	_app._close_ledger(true)
	await process_frame
	_app._open_inspection("ST02")
	await _shot("inspection_cupboard")
	_app._pop_modal()
	_app._open_inspection("CH02")
	await _shot("inspection_thomas")
	_app._pop_modal()
	_app._open_pause()
	await _shot("pause")
	_app._confirm_leave(true)
	await _shot("confirm_restart")
	_app._pop_modal()
	_app._pop_modal()

	# Play on with the household's safest choices until each remaining page type appears.
	var seen := {}
	for step in range(80):
		var snapshot := run.snapshot()
		var page_name := "%s_%s" % [snapshot.turn.id, RunState.Phase.keys()[snapshot.phase].to_lower()]
		if snapshot.phase == RunState.Phase.ENDING:
			_app._present_ledger(snapshot)
			await _shot("ending")
			_app._open_household_notes()
			await _shot("notes_household")
			_app._open_source_notes()
			await _shot("notes_sources")
			break
		if snapshot.phase in [RunState.Phase.ENCOUNTER, RunState.Phase.TRIP_CHOICE, RunState.Phase.ENCOUNTER_RESULT,
				RunState.Phase.TRIP_RESULT] and not seen.has(page_name) and snapshot.turn.id != "T01":
			seen[page_name] = true
			_app._screen.present(snapshot, true)
			if _app._ledger == null or not _app._ledger.visible:
				_app._open_ledger(snapshot.phase)
			else:
				_app._present_ledger(snapshot)
			await _shot("ledger_" + page_name)
			var reading := _app._ledger.get_node("Book/Reading") as ScrollContainer
			if reading.get_v_scroll_bar().max_value > reading.size.y + 1:
				reading.scroll_vertical = int(reading.get_v_scroll_bar().max_value)
				await _shot("ledger_%s_end" % page_name)
		var action := _pick(run, snapshot)
		var picks: Array = action[1]
		var result := run.commit_action(action[0], snapshot.token, picks)
		if not result.ok:
			push_error("Auto-play stuck at %s: %s" % [page_name, result.reason])
			break
	_app.watch_audio.stop_watch()
	print("Saved %d screenshots to %s" % [_count, _out])
	quit(0)


func _pick(run: RunState, snapshot: Dictionary) -> Array:
	match snapshot.phase:
		RunState.Phase.ENCOUNTER:
			var fallback := ""
			for choice: Dictionary in snapshot.encounter.actions:
				if not run.preview_action(choice.id, snapshot.token).ok:
					continue
				if choice.get("illness_delta", 0) < 0:
					return [choice.id, []]
				if fallback.is_empty():
					fallback = choice.id
			return [fallback if not fallback.is_empty() else RunState.CONTINUE, []]
		RunState.Phase.TRIP_CHOICE:
			return [RunState.SEND_THOMAS if run.preview_action(RunState.SEND_THOMAS, snapshot.token).ok else RunState.KEEP_THOMAS, []]
		RunState.Phase.RATIONS:
			var picks := []
			for person: Dictionary in snapshot.people:
				if person.presence == "Home" and picks.size() < snapshot.stock[RunState.FOOD]:
					picks.append(person.id)
			return [RunState.COMMIT_RATIONS, picks]
		RunState.Phase.TURN_CLOSE:
			return [RunState.SEE_MORNING if snapshot.turn.id == "T08" else RunState.CONTINUE, []]
	return [RunState.CONTINUE, []]


func _shot(name: String) -> void:
	for i in range(3):
		await process_frame
	await RenderingServer.frame_post_draw
	_count += 1
	var path := _out.path_join("%02d_%s.png" % [_count, name])
	root.get_texture().get_image().save_png(path)
