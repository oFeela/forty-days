extends SceneTree

const REFLECTION := preload("res://game/reflection_content.gd")

var _failed := false


func _initialize() -> void:
	call_deferred("_check_playtest_views")


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failed = true
		push_error(message)


func _mutations() -> void:
	var watch: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RunContent.DEFAULT_PATH))
	var reflection := REFLECTION.load_data()
	_check(RunContent.validate(watch).is_empty() and not reflection.is_empty(), "Authored files validate")
	_check(GameText.validate().is_empty(), "Simple English language pack validates")
	var change := watch.duplicate(true)
	change.encounters.pop_back()
	_check(not RunContent.validate(change).is_empty(), "Missing encounter")
	change = watch.duplicate(true)
	change.follow_ups.clear()
	_check(not RunContent.validate(change).is_empty(), "Missing follow-ups")
	change = watch.duplicate(true)
	change.encounters[7].actions[1].requires_flags = ["work_booked"]
	_check(not RunContent.validate(change).is_empty(), "Gated fallback")
	change = watch.duplicate(true)
	change.encounters[6].evidence_ids = ["H99"]
	_check(not RunContent.validate(change).is_empty(), "Unknown source")
	change = reflection.duplicate(true)
	change.endings.erase("END05")
	_check(not REFLECTION.validate(change).is_empty(), "Missing ending")
	change = reflection.duplicate(true)
	change.notes.sources.sections.pop_back()
	_check(not REFLECTION.validate(change).is_empty(), "Missing note section")
	change = reflection.duplicate(true)
	change.sources[0].urls = ["file:///"]
	_check(not REFLECTION.validate(change).is_empty(), "Unsafe source URL")


func _check_playtest_views() -> void:
	_mutations()
	var fallback := OS.get_cmdline_user_args().has("missing-art")
	root.size = Vector2i(960, 540)
	var settings := root.get_node("UserSettings")
	settings.tutorial_step = settings.TutorialStep.COMPLETE
	settings.large_text = true
	settings.reduce_motion = true
	settings._apply_text_size()
	change_scene_to_file("res://scenes/app/app_window.tscn")
	await scene_changed
	await process_frame
	var app := current_scene.get_node("GameCanvas/GameViewport/AppRoot")
	var menu: Control = app._screen
	_check(menu.get_node("ExteriorFallback").visible == fallback, "Title background fallback")
	_check(_has_text(menu, "Lord, have mercy\nupon us"), "Native door notice")
	menu.credits_requested.emit()
	await process_frame
	await process_frame
	var credits: Control = app._modals.back().view
	var reading := credits.get_node("%Reading") as ScrollContainer
	var sources: Array = credits._link_buttons
	_check(sources.size() >= 16, "Individual source buttons")
	for link: Button in sources:
		_check(link.focus_mode == Control.FOCUS_ALL and link.size.y >= 44.0 \
			and link.size.x <= reading.size.x and link.text.begins_with("https://"), "Accessible source link")
	var copy_button := credits.get_node("%CopyLinks") as Button
	_check(copy_button.get_node_or_null(copy_button.focus_next) == sources[0], "Tab reaches individual links")
	credits.back_requested.emit()
	menu.start_requested.emit()
	await process_frame
	var opening: Control = app._screen
	_check(opening.has_method("skip"), "Opening scene follows Start Game")
	opening.skip()
	await process_frame
	var intro: Control = app._screen
	var intro_book := intro.get_node("LedgerShell/Book") as Control
	_check(intro_book.get_rect().get_center().is_equal_approx(intro.size / 2.0), "Intro ledger is centered")
	_check_book_bounds(intro.get_node("LedgerShell") as LedgerShell, "Intro ledger")
	var inventory := intro.get_node("LedgerShell/Book/Account/Scroll/Entries/People")
	_check(inventory.get_child_count() == 6, "Six intro supply quantities")
	_check(inventory.find_children("*", "TextureRect", true, false).size() == (5 if fallback else 6), "Intro stock icons and text fallback")
	_check(intro.get_node("LedgerShell/Book/PaperFallback").visible == fallback, "Native book fallback")
	intro.begin_requested.emit()
	await process_frame
	var house: Control = app._screen
	_check((house.get_node("Hotspots/Worktable") as BaseButton).has_focus(), "The tabletop ledger receives keyboard focus")
	var art: Node = house.get_node("Room/Art")
	_check((art.get_node("Background").get_child_count() > 0) == fallback, "Native room fallback")
	var table := house.get_node("Hotspots/Worktable") as Button
	table.grab_focus()
	_check(table.accessibility_description == "Customers’ names used to fill this book.", "Accessible worktable description")
	var hearth := art.get_node("HearthFlame") as AnimatedSprite2D
	_check(hearth.visible and not hearth.is_playing(), "Static hearth with Reduce Motion")
	app._apply_motion_preference(false)
	_check(hearth.is_playing(), "Hearth plays with motion enabled")
	app._apply_motion_preference(true)
	_check(app.watch_audio.music.playing and app.watch_audio.music.bus == &"Ambience", "Quiet house audio")

	var run: RunState = app._run
	_commit(run, "E01.A")
	run._open_turn(4)
	house.present(run.snapshot(), true)
	house.inspection_requested.emit("CH02")
	var detail: Control = app._modals.back().view
	_check(_has_text(detail, "Fever reported"), "Turn 4 card timing")
	_check(detail.find_children("*", "TextureRect", true, false).size() == (0 if fallback else 1), "Thomas portrait and text fallback")
	app._pop_modal()
	house.ledger_requested.emit(RunState.Phase.ENCOUNTER)
	var ledger: LedgerShell = app._ledger
	var room_book := ledger.get_node("Book") as Control
	_check(room_book.get_rect().get_center().is_equal_approx(house.size / 2.0), "In-game ledger is centered")
	_check_book_bounds(ledger, "Encounter ledger")
	var turn := run.snapshot()
	app._submit_ledger("E04.A", turn.token)
	app._submit_ledger(RunState.CONTINUE, run.snapshot().token)
	run._people["CH01"].first_help_date = "1665-09-23"
	app._present_ledger(run.snapshot())
	await process_frame
	_check_book_bounds(ledger, "Rations ledger")
	_check(_has_text(ledger, "Needed help during the watch"), "Recovered help marker on rations")
	_check(_has_text(ledger.get_node("Book/Account/Header/PinnedSummary"), "Food · %d portions · 0 chosen" % run.snapshot().stock.IT01),
		"Ration summary outside the scrolled account")
	app._ration_page._checks.CH01.button_pressed = true

	# Animated Settings stays centered and inside the viewport even after toggling Large text and SaveStatus.
	settings.reduce_motion = false
	app._open_settings()
	await create_timer(0.28).timeout
	var settings_view: Control = app._modals.back().view
	var settings_panel: Control = settings_view.get_node("Center/Panel")
	var vp_rect: Rect2 = app.get_viewport_rect()
	_check(vp_rect.encloses(settings_panel.get_global_rect()) and settings_panel.global_position.y > 24.0,
		"Animated Settings stays centered inside viewport")
	settings_view.get_node("%SaveStatus").visible = true
	await process_frame
	await process_frame
	_check(vp_rect.encloses(settings_panel.get_global_rect()) and settings_panel.global_position.y >= 24.0,
		"Settings with SaveStatus stays inside viewport")

	# Language toggle switches live between Old English (default) and Simple English, then resets cleanly.
	_check(settings.language == settings.LANGUAGE_OLD and settings_view.get_node("%OldEnglish").button_pressed,
		"Old English is selected by default")
	settings_view.get_node("%SimpleEnglish").pressed.emit()
	await process_frame
	await process_frame
	_check(settings.language == settings.LANGUAGE_SIMPLE and settings_view.get_node("%SimpleEnglish").button_pressed,
		"Selecting Simple English updates settings")
	var food: int = run.snapshot().stock.IT01
	_check(_has_text(ledger.get_node("Book/Account/Header/PinnedSummary"), "Food · %d meals · 1 chosen" % food) and app._ration_page._checks.CH01.button_pressed,
		"Live language switch updates the open ledger and keeps the selected ration")
	_check_book_bounds(ledger, "Simple English rations ledger")
	var simple_run := RunState.start_new()
	_check(simple_run.snapshot().turn.title == "Locked Inside"
		and "health inspector" in simple_run.snapshot().encounter.dialogue[0].text,
		"Simple English applies to watch encounters")
	settings_view.get_node("%OldEnglish").pressed.emit()
	await process_frame
	_check(settings.language == settings.LANGUAGE_OLD
		and _has_text(ledger.get_node("Book/Account/Header/PinnedSummary"), "Food · %d portions · 1 chosen" % food),
		"Switching back restores Old English live")
	app._pop_modal()
	settings.reduce_motion = true

	# Dialogue & state consistency checks: Turn 4 persistent fever, E05.C with exhausted Nell, Turn 8 clean vs breach.
	var persistent := RunState.start_new()
	persistent._set_illness_stage(2, RunState.THOMAS)
	persistent._open_turn(4)
	_check("not left me" in persistent.snapshot().encounter.dialogue[0].text,
		"Turn 4 adapts when Thomas’s fever never eased")
	persistent._people["CH03"].weariness = RunState.MAX_WEARINESS
	persistent._open_turn(5)
	_check(persistent.preview_action("E05.C", persistent.snapshot().token).ok,
		"Margaret can still comfort an exhausted Nell in E05.C")
	var clean_t8 := RunState.start_new()
	clean_t8._set_illness_stage(0, RunState.THOMAS)
	clean_t8._open_turn(8)
	_check("twenty-eighth" in clean_t8.snapshot().encounter.dialogue[0].text,
		"Turn 8 keeps its last-watch dialogue when clearance was not already held")
	var breached_t8 := RunState.start_new()
	breached_t8._set_illness_stage(0, RunState.THOMAS)
	breached_t8._breach_reported = true
	breached_t8._open_turn(8)
	_check("held the clearance" in breached_t8.snapshot().encounter.dialogue[0].text,
		"Turn 8 warns of held clearance after a quarantine breach")

	run._open_turn(8)
	_commit(run, "E08.B")
	_commit(run, RunState.CONTINUE)
	run._people["CH03"].weariness = RunState.MAX_WEARINESS - 1
	app._present_ledger(run.snapshot())
	_check(_has_text(ledger, "Weariness 7 → 8 · Worn down → Exhausted · Will leave after this watch"),
		"A healthy person’s final-watch crisis forecasts departure")
	_commit(run, RunState.COMMIT_RATIONS)
	_check(run.snapshot().people[2].presence == "Left", "The ending records the predicted departure")
	app._present_ledger(run.snapshot())
	app._submit_ledger(RunState.SEE_MORNING, run.snapshot().token)
	await process_frame
	_check_book_bounds(ledger, "Ending ledger")
	app._open_household_notes()
	var household: Control = app._modals.back().view
	_check(_has_text(household, "Food · %d portions" % RunState.START_STOCK[RunState.FOOD]) and _has_text(household, "What you asked Pike to do · Ask the parish to check on us"), "Starting stock and actual choice in the debrief")
	_check(_has_text(household, "No one went out on a supply trip during the quarantine."),
		"The debrief distinguishes leaving the household from taking a supply trip")
	app._open_source_notes()
	var notes: Control = app._modals.back().view
	_check(_has_text(notes, "7,165") and _has_text(notes, "101") \
		and _has_text(notes, "Selected figures in modern wording · London Museum 42.39/143a"), "Credited Weekly Bill in the notes")
	app.watch_audio.stop_all()
	await create_timer(0.35).timeout
	if not _failed:
		print("PASS playtest refinements", " with missing art" if fallback else "")
	quit(1 if _failed else 0)


func _check_book_bounds(ledger: LedgerShell, label: String) -> void:
	var reading := ledger.get_node("Book/Reading") as Control
	var footer := ledger.get_node("Book/Footer") as Control
	var account := ledger.get_node("Book/Account") as Control
	_check(reading.offset_top >= account.offset_top and reading.offset_bottom <= account.offset_bottom,
		"%s reading stays inside page" % label)
	if footer.visible:
		_check(footer.offset_bottom <= account.offset_bottom + 0.5 and footer.offset_top >= reading.offset_bottom,
			"%s footer stays inside book margin below reading" % label)


func _has_text(node: Node, text: String) -> bool:
	for label in node.find_children("*", "Label", true, false):
		if label.text == text:
			return true
	return false


func _commit(run: RunState, action: String) -> void:
	_check(run.commit_action(action, run.snapshot().token).ok, "Fixture action %s" % action)
