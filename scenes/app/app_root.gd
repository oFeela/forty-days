extends Control

const MAIN_MENU := preload("res://scenes/main_menu/main_menu.tscn")
const SETTINGS := preload("res://scenes/settings/settings.tscn")
const OPENING := preload("res://scenes/opening/opening.tscn")
const INTRO := preload("res://scenes/intro/intro.tscn")
const CREDITS := preload("res://scenes/credits/credits.tscn")
const HOUSE := preload("res://scenes/house/house.tscn")
const LEDGER := preload("res://scenes/ledger/ledger_shell.tscn")
const WATCH_ENTRY := preload("res://scenes/ledger/watch_entry.gd")
const CITY_MAP := preload("res://scenes/scavenging/city_map.tscn")
const NIGHT_RUN := preload("res://scenes/scavenging/scavenge_run.tscn")
const RATION_PAGE := preload("res://scenes/ledger/ration_page.gd")
const PAST_ENTRIES := preload("res://scenes/ledger/past_entries.gd")
const MODAL_PANEL := preload("res://scenes/house/modal_panel.gd")
const INSPECTION := preload("res://scenes/house/inspection_page.gd")
const FINAL_ENTRY := preload("res://scenes/ledger/final_entry.gd")
const REFLECTION_CONTENT := preload("res://game/reflection_content.gd")
const WATCH_AUDIO := preload("res://scenes/app/watch_audio.gd")
const TURN_FADE_SECONDS := 0.2
const TURN_CARD_HOLD_SECONDS := 2.0
const START_FADE_SECONDS := 0.45
const PANEL_ENTER_SECONDS := 0.18
const PANEL_ENTER_LIFT := 12.0

var _screen: Control
var _modals: Array[Dictionary] = []
var _screen_scene: PackedScene
var _run: RunState
var _ledger: LedgerShell
var _ration_page: RATION_PAGE
var _ledger_token := ""
var _ration_draft: Array[String] = []
var _turn_transition_active := false
var _reflection: Dictionary

@onready var screen_host: Control = $ScreenHost
@onready var overlay_host: Control = $OverlayHost
@onready var transition_fade: ColorRect = $TransitionFade
@onready var transition_label: Label = $TransitionFade/TurnLabel
@onready var watch_audio: WATCH_AUDIO = $WatchAudio


func _ready() -> void:
	_reflection = REFLECTION_CONTENT.load_data()
	watch_audio.caption_changed.connect(_update_room_caption)
	UserSettings.motion_changed.connect(_apply_motion_preference)
	UserSettings.language_changed.connect(_apply_language_preference)
	_show_screen(MAIN_MENU)


func _show_screen(scene: PackedScene) -> void:
	if _ledger != null:
		overlay_host.remove_child(_ledger)
		_ledger.queue_free()
		_ledger = null
		_ledger_token = ""
	if _screen != null:
		_screen.queue_free()
		screen_host.remove_child(_screen)
	_screen_scene = scene
	_screen = scene.instantiate()
	if scene == MAIN_MENU:
		_screen.start_requested.connect(_start_game)
		_screen.credits_requested.connect(_open_credits)
		_screen.settings_requested.connect(_open_settings)
		_screen.quit_requested.connect(_quit)
	elif scene == HOUSE:
		_screen.present(_run.snapshot(), UserSettings.reduce_motion)
		_screen.ledger_requested.connect(_open_ledger)
		_screen.door_interacted.connect(_play_door_feedback)
		_screen.inspection_requested.connect(_open_inspection)
		_screen.history_requested.connect(_open_history)
		_screen.pause_requested.connect(_open_pause)
	else:
		_screen.back_requested.connect(_go_back)
		if scene == OPENING:
			_screen.finished.connect(_open_starting_supplies)
		elif scene == INTRO:
			_screen.begin_requested.connect(_begin_watch)
	screen_host.add_child(_screen)
	if scene == HOUSE:
		watch_audio.start_watch(_run.snapshot())
	else:
		watch_audio.stop_watch()


func _begin_watch() -> void:
	if transition_fade.visible:
		return
	if _reflection.is_empty():
		_show_content_error()
		return
	var new_run := RunState.start_new()
	if new_run == null:
		_show_content_error()
		return
	_run = new_run
	_ration_draft.clear()
	await _show_screen_with_fade(HOUSE)
	_show_tutorial(UserSettings.TutorialStep.ROOM, UserSettings.TutorialStep.LEDGER,
		GameText.ui("tutorial.room.title", "Look around the room"),
		GameText.ui("tutorial.room.body",
			"Select people and objects to check on the household and your supplies. Open the ledger on the table to continue. " +
			"Use Tab to move between controls and Enter to select.\n\n" +
			"Open Pause → Settings any time to switch to Simple English, enlarge the text, reduce motion, or change the volume."))


func _show_content_error() -> void:
	var panel := MODAL_PANEL.new()
	panel.build("Content unavailable", MODAL_PANEL.label(
		"Check the watch and reflection data. The Godot output lists the invalid record."
	), {"Back": _pop_modal})
	_push_modal(panel, &"content_error", panel.initial_focus)


func _start_game() -> void:
	await _show_screen_with_fade(OPENING)


func _open_starting_supplies() -> void:
	await _show_screen_with_fade(INTRO)


func _show_screen_with_fade(scene: PackedScene) -> void:
	if UserSettings.reduce_motion:
		_show_screen(scene)
		return
	transition_label.hide()
	transition_fade.modulate.a = 0.0
	transition_fade.show()
	await _animate_fade(1.0, START_FADE_SECONDS)
	_show_screen(scene)
	await _animate_fade(0.0, START_FADE_SECONDS)
	transition_fade.hide()


func _open_ledger(_phase: RunState.Phase) -> void:
	if not _can_open_gameplay_view() or (_ledger != null and _ledger.visible):
		return
	if _ledger == null:
		_ledger = LEDGER.instantiate()
		_ledger.look_around_requested.connect(_close_ledger)
		_ledger.history_requested.connect(_open_history)
		_ledger.closed.connect(_restore_room_focus)
		overlay_host.add_child(_ledger)
		_ledger.enable_history_navigation()
	var snapshot := _run.snapshot()
	if _ledger_token != snapshot.token:
		_present_ledger(snapshot)
	_screen.set_ledger_open(true)
	_ledger.open(UserSettings.reduce_motion)
	watch_audio.open_ledger(snapshot)
	_update_room_caption()
	if snapshot.turn.id == "T01" and snapshot.phase == RunState.Phase.ENCOUNTER:
		_show_tutorial(UserSettings.TutorialStep.LEDGER, UserSettings.TutorialStep.RATIONS,
			GameText.ui("tutorial.ledger.title", "Read and choose"),
			GameText.ui("tutorial.ledger.body",
				"Read the entry and check what each choice costs. Go to the choices jumps to your answers. " +
				"After you choose, read what changed, then select Continue.\n\n" +
				"Past entries (L) shows what you did earlier. Look around puts the ledger down without losing your place. " +
				"At the end, Historical notes explains what the game draws from real sources."))


func _present_ledger(snapshot: Dictionary) -> void:
	_ledger_token = snapshot.token
	_ration_page = null
	_ledger.present_account(snapshot)
	var advance := _submit_ledger.bind(RunState.CONTINUE, snapshot.token)
	match snapshot.phase:
		RunState.Phase.ENCOUNTER:
			var room_cue: Dictionary = snapshot.turn.get("room_cue", {})
			var entry := WATCH_ENTRY.build(snapshot, _run, _submit_ledger,
				watch_audio.has_effect(room_cue.get("audio_id", "")),
				watch_audio.read_encounter(snapshot.encounter)
			)
			var footer: Button
			if entry.read_only:
				footer = WATCH_ENTRY.action(GameText.ui("ledger.continue", "Continue"), advance)
			elif entry.first_choice != null:
				footer = WATCH_ENTRY.action(GameText.ui("ledger.go_choices", "Go to the choices"), _ledger.focus_reading_control.bind(entry.first_choice))
			_ledger.set_page(entry.body, footer)
		RunState.Phase.CITY_MAP:
			var map := CITY_MAP.instantiate()
			map.configure(_run, snapshot)
			map.decision.connect(_night_decision.bind(snapshot.token))
			_push_modal(map, &"city_map", map.first_focus)
			_show_tutorial(UserSettings.TutorialStep.CITY_MAP, UserSettings.TutorialStep.NIGHT_RUN,
				GameText.ui("tutorial.map.title", "Plan a night trip"),
				GameText.ui("tutorial.map.body",
					"Compare the supplies, patrols and exposure in each district. Travellers vary in speed, carrying capacity and vulnerability to fever. " +
					"Check who is well enough to go before you dispatch them.\n\n" +
					"Stay inside returns you to the same ration page. You can make one trip decision per watch."))
		RunState.Phase.NIGHT_RUN:
			var night := NIGHT_RUN.instantiate()
			night.configure(snapshot)
			night.decision.connect(_night_decision.bind(snapshot.token))
			night.pause_requested.connect(_open_pause)
			night.sound_requested.connect(watch_audio.play_street_sound)
			_push_modal(night, &"night_run", night.first_focus)
			watch_audio.play_street_sound("SFX08")
			_show_tutorial(UserSettings.TutorialStep.NIGHT_RUN, UserSettings.TutorialStep.COMPLETE,
				GameText.ui("tutorial.lanes.title", "Get back before dawn"),
				GameText.ui("tutorial.lanes.body",
					"Move with WASD, the arrow keys, or by holding the left mouse button. Touch bundles to collect them. " +
					"Use buildings as cover from lanterns and avoid red exposure zones. Stained bundles also raise your risk of fever.\n\n" +
					"Watch the clock and return to the gate before dawn to keep your supplies. Pause (Esc) stops the clock."))
		RunState.Phase.SCAVENGING_REPORT:
			_ledger.set_page(WATCH_ENTRY.scavenging_report(snapshot.result), WATCH_ENTRY.action(GameText.ui("ledger.return_rations", "Return to rations"), advance))
		RunState.Phase.ENCOUNTER_RESULT:
			_ledger.set_page(WATCH_ENTRY.reaction(snapshot), WATCH_ENTRY.action(GameText.ui("ledger.continue", "Continue"), advance))
		RunState.Phase.RATIONS:
			var rations := RATION_PAGE.new()
			_ration_page = rations
			var page := rations.build(_run, snapshot, _submit_ledger, _open_ration_help, _ration_draft)
			_ration_draft.clear()
			rations.map_requested.connect(_open_city_map.bind(snapshot.token))
			_ledger.set_page(rations, page.confirmation, page.account_context, false, page.summary)
		RunState.Phase.TURN_CLOSE:
			var page: Control = WATCH_ENTRY.turn_close(snapshot)
			if snapshot.turn.id == "T08":
				var morning := WATCH_ENTRY.action(GameText.ui("ledger.see_morning", "See the morning after"), _submit_ledger.bind(RunState.SEE_MORNING, snapshot.token))
				_ledger.set_page(page, morning)
				return
			var next := WATCH_ENTRY.action(GameText.ui("ledger.next_five", "Next five days"), advance)
			var preview := _run.preview_action(RunState.CONTINUE, snapshot.token)
			next.disabled = not preview.ok
			if next.disabled:
				page.add_child(WATCH_ENTRY.label(preview.reason, &"PaperCaption"))
			_ledger.set_page(page, next)
		RunState.Phase.ENDING:
			var page := FINAL_ENTRY.ending(snapshot.result, _reflection,
				_leave_ending.bind(INTRO), _leave_ending.bind(MAIN_MENU)
			)
			_ledger.set_page(page, WATCH_ENTRY.action(GameText.ui("ledger.historical_notes", "Historical notes"), _open_household_notes),
				FINAL_ENTRY.remaining_stock(snapshot.result.stock)
			)


func _open_city_map(draft: Array[String], token: String) -> void:
	_ration_draft.assign(draft)
	_submit_ledger(RunState.OPEN_MAP, token)


func _night_decision(action_id: String, details: Dictionary, token: String) -> void:
	if _modals.is_empty() or _modals.back().kind not in [&"city_map", &"night_run"]:
		return
	var result := _run.commit_action(action_id, token, [], details)
	if result.ok:
		_pop_modal()
		_show_committed_result(result)


func _submit_ledger(action_id: String, token: String, recipient_ids: Array = []) -> void:
	if not _can_open_gameplay_view() or _ledger == null or not _ledger.can_submit() or token != _ledger_token:
		return
	if action_id == RunState.CONTINUE and _run.snapshot().phase == RunState.Phase.TURN_CLOSE:
		if UserSettings.reduce_motion:
			var reduced_motion_result := _run.commit_action(action_id, token, recipient_ids)
			if reduced_motion_result.ok:
				_show_committed_result(reduced_motion_result, true)
		else:
			_transition_to_next_turn(token)
		return
	var result := _run.commit_action(action_id, token, recipient_ids)
	if not result.ok:
		return
	_show_committed_result(result)


func _transition_to_next_turn(token: String) -> void:
	_turn_transition_active = true
	transition_fade.modulate.a = 0.0
	transition_fade.show()
	await _animate_turn_fade(1.0)
	var result := _run.commit_action(RunState.CONTINUE, token)
	if result.ok:
		var next_snapshot := _run.snapshot()
		watch_audio.leave_turn(next_snapshot.turn.id)
		transition_label.text = next_snapshot.turn.date_label.trim_suffix(" 1665").to_upper()
		transition_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		transition_label.offset_left = 64.0
		transition_label.offset_right = -64.0
		transition_label.add_theme_font_size_override(&"font_size", 72)
		transition_label.show()
		_show_committed_result(result, true)
		await get_tree().create_timer(TURN_CARD_HOLD_SECONDS).timeout
		transition_label.hide()
	await _animate_turn_fade(0.0)
	transition_fade.hide()
	_turn_transition_active = false
	if result.ok:
		watch_audio.enter_turn(_run.snapshot())


func _animate_turn_fade(alpha: float) -> void:
	await _animate_fade(alpha, TURN_FADE_SECONDS)


func _animate_fade(alpha: float, duration: float) -> void:
	var tween := create_tween()
	tween.tween_property(transition_fade, "modulate:a", alpha, duration)
	await tween.finished


func _show_committed_result(_result: Dictionary, close_immediately := false) -> void:
	var snapshot := _run.snapshot()
	_screen.present(snapshot, UserSettings.reduce_motion)
	if snapshot.phase == RunState.Phase.ENCOUNTER:
		_close_ledger(close_immediately)
		if not _turn_transition_active:
			watch_audio.enter_turn(snapshot, true)
	else:
		_present_ledger(snapshot)
		if snapshot.phase == RunState.Phase.RATIONS:
			_show_ration_tutorial(snapshot)
		if snapshot.phase == RunState.Phase.ENDING:
			var clearance: Dictionary = _reflection.clearance.released if snapshot.result.cleared else _reflection.clearance.held
			watch_audio.show_ending(snapshot.result, clearance)
		for person: Dictionary in snapshot.people:
			if person.presence == "Deceased" or person.illness_stage == RunState.MAX_ILLNESS:
				watch_audio.mourning_cue(person.id, person.presence == "Deceased", snapshot.turn.id)


func _update_room_caption() -> void:
	if _screen_scene == HOUSE:
		var room_visible := _modals.is_empty() and (_ledger == null or not _ledger.visible)
		_screen.set_room_caption(watch_audio.caption if room_visible else "")


func _apply_motion_preference(reduced: bool) -> void:
	if _screen_scene == HOUSE:
		_screen.apply_motion_preference(reduced)
		if reduced and _ledger != null:
			_ledger.finish_motion()


func _apply_language_preference(_language: String) -> void:
	_reflection = REFLECTION_CONTENT.load_data()
	if _run != null:
		_run.reload_language()
		if _screen_scene == HOUSE and _screen != null:
			_screen.present(_run.snapshot(), UserSettings.reduce_motion)
		var snapshot := _run.snapshot()
		if _ledger != null and snapshot.phase not in [RunState.Phase.CITY_MAP, RunState.Phase.NIGHT_RUN]:
			if snapshot.phase == RunState.Phase.RATIONS and is_instance_valid(_ration_page):
				_ration_draft = _ration_page.selected_recipients()
			_present_ledger(snapshot)
	elif _screen != null and _screen.has_method("refresh_language"):
		_screen.refresh_language()


func _close_ledger(immediate := false) -> void:
	_ledger.close(immediate or UserSettings.reduce_motion)


func _restore_room_focus() -> void:
	_screen.set_ledger_open(false)
	_update_room_caption()


func _can_open_gameplay_view() -> bool:
	return (
		_screen_scene == HOUSE and not transition_fade.visible and _modals.is_empty()
		and (_ledger == null or not _ledger.visible or _ledger.can_submit())
	)


func _play_door_feedback() -> void:
	if _can_open_gameplay_view():
		watch_audio.touch_door(_run.snapshot().turn.id)


func _open_inspection(target_id: String) -> void:
	if not _can_open_gameplay_view():
		return
	var detail := INSPECTION.build(target_id, _run.snapshot())
	if detail.is_empty():
		return
	var panel := MODAL_PANEL.new()
	panel.build(detail.title, detail.body, {"Close": _pop_modal}, detail.reading_height)
	_push_modal(panel, &"inspection", panel.initial_focus)


func _open_ration_help() -> void:
	if not _can_open_gameplay_view():
		return
	var panel := MODAL_PANEL.new()
	panel.build(
		GameText.ui("ration.help_title", "Ration help"),
		MODAL_PANEL.label(GameText.ui("ration.rules", RATION_PAGE.RULES)),
		{"Close": _pop_modal}
	)
	_push_modal(panel, &"inspection", panel.initial_focus)


func _show_ration_tutorial(snapshot: Dictionary) -> void:
	if UserSettings.tutorial_step == UserSettings.TutorialStep.RATIONS:
		_show_tutorial(UserSettings.TutorialStep.RATIONS, UserSettings.TutorialStep.SCAVENGING,
			GameText.ui("tutorial.rations.title", "Share the food"),
			GameText.ui("tutorial.rations.body",
				"Choose who gets one portion. Eating lowers Weariness. Going without raises it, and fever can add strain. " +
				"Check the preview before you confirm.\n\n" +
				"If someone is in crisis, use Ration help to check the risks. Once you confirm, select Next five days to advance the watch."))
	elif snapshot.map_available:
		_show_tutorial(UserSettings.TutorialStep.SCAVENGING, UserSettings.TutorialStep.CITY_MAP,
			GameText.ui("tutorial.scavenging.title", "Look for supplies outside"),
			GameText.ui("tutorial.scavenging.body",
				"The City map on the left page lets you send someone out for supplies before you confirm rations. " +
				"Scavenging is optional. It can bring food home, but exposure can cause fever and getting caught can delay your release."))


func _show_tutorial(step: int, next_step: int, title: String, copy: String) -> void:
	if UserSettings.tutorial_step != step:
		return
	if _ledger != null and _ledger.visible:
		_ledger.finish_motion()
	var actions := {"Got it": _pop_modal}
	if next_step != UserSettings.TutorialStep.COMPLETE:
		actions["Skip tutorial"] = _skip_tutorial
	var panel := MODAL_PANEL.new()
	panel.build(title, MODAL_PANEL.label(copy), actions, 0, _pop_modal)
	_push_modal(panel, &"tutorial", panel.initial_focus)
	_modals.back()["next_tutorial_step"] = next_step


func _skip_tutorial() -> void:
	_modals.back()["next_tutorial_step"] = UserSettings.TutorialStep.COMPLETE
	_pop_modal()


func _open_history() -> void:
	if not _can_open_gameplay_view():
		return
	var snapshot := _run.snapshot()
	_open_book_modal(&"history", snapshot, PAST_ENTRIES.build(snapshot.history))


func _open_household_notes() -> void:
	var snapshot := _run.snapshot()
	var body := FINAL_ENTRY.household_notes(snapshot.result, _reflection.notes.household)
	_open_book_modal(&"notes", snapshot, body, WATCH_ENTRY.action("Next", _open_source_notes),
		FINAL_ENTRY.remaining_stock(snapshot.result.stock))


func _open_source_notes() -> void:
	var snapshot := _run.snapshot()
	var body := FINAL_ENTRY.source_notes(_reflection.notes.sources, snapshot.result.weekly_bill)
	_open_book_modal(&"notes", snapshot, body, WATCH_ENTRY.action("Sources and Credits", _open_credits))


func _open_book_modal(kind: StringName, snapshot: Dictionary, body: Control,
		footer: Control = null, account_context: Control = null) -> void:
	var overlay: LedgerShell = LEDGER.instantiate()
	overlay.look_around_requested.connect(_pop_modal)
	_push_modal(overlay, kind)
	overlay.use_back_label()
	overlay.present_account(snapshot)
	overlay.set_page(body, footer, account_context)
	var over_book := _ledger != null and _ledger.visible
	overlay.get_node("Scrim").visible = not over_book
	overlay.open(UserSettings.reduce_motion or over_book)


func _open_credits() -> void:
	if _reflection.is_empty():
		_show_content_error()
		return
	var credits := CREDITS.instantiate()
	credits.back_requested.connect(_pop_modal)
	_push_modal(credits, &"credits")
	credits.present(_reflection)


func _leave_ending(destination: PackedScene) -> void:
	if not _can_open_gameplay_view():
		return
	_run = null
	_show_screen(destination)


func _open_pause() -> void:
	var in_lanes: bool = not _modals.is_empty() and _modals.back().kind in [&"city_map", &"night_run"]
	if not in_lanes and not _can_open_gameplay_view():
		return
	var panel := MODAL_PANEL.new()
	panel.build("Paused", null, {
		"Resume": _pop_modal,
		"Settings": _open_settings,
		"Restart run": _confirm_leave.bind(true),
		"Main menu": _confirm_leave.bind(false),
	})
	_push_modal(panel, &"pause", panel.initial_focus)


func _open_settings() -> void:
	var settings := SETTINGS.instantiate()
	settings.back_requested.connect(_pop_modal)
	_push_modal(settings, &"settings")
	if _screen_scene == MAIN_MENU:
		_screen.set_settings_open(true)


func _confirm_leave(restart: bool) -> void:
	var action := "Restart run" if restart else "Main menu"
	var title := "Confirm restart" if restart else "Return to main menu"
	var panel := MODAL_PANEL.new()
	panel.build(title, MODAL_PANEL.label("Leave this run? Its progress will be lost."), {
		"Cancel": _pop_modal,
		action: _leave_run.bind(restart),
	})
	_push_modal(panel, &"confirm", panel.initial_focus)


func _leave_run(restart: bool) -> void:
	while not _modals.is_empty():
		_pop_modal()
	if restart:
		_begin_watch()
	else:
		_run = null
		_show_screen(MAIN_MENU)


func _push_modal(view: Control, kind: StringName, first_focus: Control = null) -> void:
	var behind := _screen
	if not _modals.is_empty():
		behind = _modals.back().view
	elif _ledger != null and _ledger.visible:
		behind = _ledger
	# A pop-up opened from another pop-up replaces it on screen, so two panels never overlap.
	var hide_behind := not _modals.is_empty()
	var frame := {
		"view": view, "kind": kind, "behind": behind, "process_mode": behind.process_mode,
		"focus": get_viewport().gui_get_focus_owner(), "hid_behind": hide_behind,
	}
	if hide_behind:
		behind.hide()
	if behind is LedgerShell:
		frame["scroll"] = behind.scroll_position()
	_modals.append(frame)
	_update_room_caption()
	behind.process_mode = Node.PROCESS_MODE_DISABLED
	overlay_host.add_child(view)
	if not UserSettings.reduce_motion:
		_animate_panel_entrance(view)
	if first_focus != null:
		first_focus.grab_focus()


func _animate_panel_entrance(view: Control) -> void:
	var panel := view.find_child("Panel", true, false) as Control
	if panel == null:
		return
	var center := view.find_child("Center", true, false) as CenterContainer
	if center != null and center.is_ancestor_of(panel):
		var resting_top := center.offset_top
		var resting_bottom := center.offset_bottom
		center.offset_top = resting_top + PANEL_ENTER_LIFT
		center.offset_bottom = resting_bottom + PANEL_ENTER_LIFT
		panel.modulate.a = 0.0
		var tween := view.create_tween().set_parallel(true)
		tween.tween_property(center, "offset_top", resting_top, PANEL_ENTER_SECONDS) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(center, "offset_bottom", resting_bottom, PANEL_ENTER_SECONDS) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(panel, "modulate:a", 1.0, PANEL_ENTER_SECONDS)
		return
	var panel_top := panel.offset_top
	var panel_bottom := panel.offset_bottom
	panel.offset_top = panel_top + PANEL_ENTER_LIFT
	panel.offset_bottom = panel_bottom + PANEL_ENTER_LIFT
	panel.modulate.a = 0.0
	var tween := view.create_tween().set_parallel(true)
	tween.tween_property(panel, "offset_top", panel_top, PANEL_ENTER_SECONDS) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(panel, "offset_bottom", panel_bottom, PANEL_ENTER_SECONDS) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(panel, "modulate:a", 1.0, PANEL_ENTER_SECONDS)


func _pop_modal() -> void:
	var frame: Dictionary = _modals.pop_back()
	overlay_host.remove_child(frame.view)
	frame.view.queue_free()
	frame.behind.process_mode = frame.process_mode
	if frame.hid_behind:
		frame.behind.show()
	if _screen_scene == MAIN_MENU and frame.kind == &"settings":
		_screen.set_settings_open(false)
	var focus: Control = frame.focus
	if frame.kind == &"pause" and not _modals.is_empty() and _modals.back().kind == &"night_run":
		frame.behind.first_focus.grab_focus()
	elif is_instance_valid(focus) and focus.is_visible_in_tree():
		focus.grab_focus()
	if frame.has("scroll"):
		frame.behind.restore_scroll(frame.scroll)
	if frame.kind == &"tutorial":
		UserSettings.advance_tutorial(frame.next_tutorial_step)
	_update_room_caption()


func _go_back() -> void:
	if not _modals.is_empty() and _modals.back().kind == &"city_map" \
			and _modals.back().view.dismiss_traveler_menu():
		return
	if not _modals.is_empty() and _modals.back().kind in [&"city_map", &"night_run"]:
		_open_pause()
	elif not _modals.is_empty():
		_pop_modal()
	elif _screen_scene == HOUSE:
		_open_pause()
	elif _screen_scene != MAIN_MENU:
		_show_screen(MAIN_MENU)


func _input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	if event.is_echo() and event.is_action_pressed("ui_accept", true):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel", true) and (not _modals.is_empty() or _screen_scene != MAIN_MENU):
		get_viewport().set_input_as_handled()
		if not event.is_echo() and not transition_fade.visible:
			_go_back()
	elif event.pressed and event.keycode == KEY_L and not event.ctrl_pressed and not event.alt_pressed and not event.meta_pressed:
		if _screen_scene != HOUSE:
			return
		get_viewport().set_input_as_handled()
		if event.is_echo() or _turn_transition_active:
			return
		if _modals.is_empty():
			_open_history()
		elif _modals.back().kind == &"history":
			_pop_modal()


func _quit() -> void:
	watch_audio.stop_all()
	get_tree().quit()
