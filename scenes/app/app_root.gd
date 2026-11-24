extends Control

const MAIN_MENU := preload("res://scenes/main_menu/main_menu.tscn")
const SETTINGS := preload("res://scenes/settings/settings.tscn")
const INTRO := preload("res://scenes/intro/intro.tscn")
const CREDITS := preload("res://scenes/credits/credits_placeholder.tscn")
const HOUSE := preload("res://scenes/house/house.tscn")
const LEDGER := preload("res://scenes/ledger/ledger_shell.tscn")
const WATCH_ENTRY := preload("res://scenes/ledger/watch_entry.gd")
const RATION_PAGE := preload("res://scenes/ledger/ration_page.gd")
const TURN_FADE_SECONDS := 0.2
const TURN_CARD_HOLD_SECONDS := 2.0

var _screen: Control
var _overlay: Control
var _screen_scene: PackedScene
var _run: RunState
var _ledger: LedgerShell
var _ledger_token := ""
var _turn_transition_active := false

@onready var screen_host: Control = $ScreenHost
@onready var overlay_host: Control = $OverlayHost
@onready var transition_fade: ColorRect = $TransitionFade
@onready var transition_label: Label = $TransitionFade/TurnLabel
@onready var return_knock: AudioStreamPlayer = $ReturnKnock


func _ready() -> void:
	_show_screen(MAIN_MENU)


func _show_screen(scene: PackedScene) -> void:
	if _ledger != null:
		_ledger.hide()
		_ledger.queue_free()
		_ledger = null
		_ledger_token = ""
	if _screen != null:
		_screen.queue_free()
		screen_host.remove_child(_screen)
	_screen_scene = scene
	_screen = scene.instantiate()
	if scene == MAIN_MENU:
		_screen.start_requested.connect(_show_screen.bind(INTRO))
		_screen.credits_requested.connect(_show_screen.bind(CREDITS))
		_screen.settings_requested.connect(_open_settings)
		_screen.quit_requested.connect(_quit)
	elif scene == HOUSE:
		_screen.present(_run.snapshot(), UserSettings.reduce_motion)
		_screen.ledger_requested.connect(_open_ledger)
	else:
		_screen.back_requested.connect(_go_back)
		if scene == INTRO:
			_screen.begin_requested.connect(_begin_watch)
	screen_host.add_child(_screen)


func _begin_watch() -> void:
	_run = RunState.start_new()
	if _run != null:
		_show_screen(HOUSE)


func _open_ledger(_phase: RunState.Phase) -> void:
	if _ledger != null and _ledger.visible:
		return
	if _ledger == null:
		_ledger = LEDGER.instantiate()
		_ledger.look_around_requested.connect(_close_ledger)
		_ledger.closed.connect(_restore_room_focus)
		overlay_host.add_child(_ledger)
	var snapshot := _run.snapshot()
	if _ledger_token != snapshot.token:
		_present_ledger(snapshot)
	_screen.set_ledger_open(true)
	_ledger.open(UserSettings.reduce_motion)


func _present_ledger(snapshot: Dictionary) -> void:
	_ledger_token = snapshot.token
	_ledger.present_account(snapshot)
	var advance := _submit_ledger.bind(RunState.CONTINUE, snapshot.token)
	match snapshot.phase:
		RunState.Phase.ENCOUNTER:
			var entry := WATCH_ENTRY.build(snapshot, _run, _submit_ledger)
			var footer: Button
			if entry.read_only:
				footer = WATCH_ENTRY.action("Continue", advance)
			elif entry.first_choice != null:
				footer = WATCH_ENTRY.action("Read choices", _ledger.focus_reading_control.bind(entry.first_choice))
			_ledger.set_page(entry.body, footer)
		RunState.Phase.TRIP_CHOICE:
			var trip := WATCH_ENTRY.trip_page(snapshot, _run, _submit_ledger)
			var footer := WATCH_ENTRY.action("Read choices", _ledger.focus_reading_control.bind(trip.first_choice))
			_ledger.set_page(trip.body, footer, trip.account_context, true)
		RunState.Phase.ENCOUNTER_RESULT, RunState.Phase.TRIP_RESULT:
			_ledger.set_page(WATCH_ENTRY.reaction(snapshot), WATCH_ENTRY.action("Continue", advance))
		RunState.Phase.RATIONS:
			var rations := RATION_PAGE.new()
			var page := rations.build(_run, snapshot, _submit_ledger)
			_ledger.set_page(rations, page.confirmation, page.account_context)
		RunState.Phase.TURN_CLOSE:
			var page: Control = WATCH_ENTRY.turn_close(snapshot)
			if snapshot.turn.id == "T08":
				page.add_child(WATCH_ENTRY.label("All eight turns are closed.", &"PaperCaption"))
				_ledger.set_page(page)
				return
			var next := WATCH_ENTRY.action("Next turn", advance)
			var preview := _run.preview_action(RunState.CONTINUE, snapshot.token)
			next.disabled = not preview.ok
			if next.disabled:
				page.add_child(WATCH_ENTRY.label(preview.reason, &"PaperCaption"))
			_ledger.set_page(page, next)


func _submit_ledger(action_id: String, token: String, recipient_ids: Array = []) -> void:
	if _turn_transition_active or _ledger == null or not _ledger.can_submit() or token != _ledger_token:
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
		transition_label.text = "TURN %d" % int(next_snapshot.turn.id.substr(1))
		transition_label.show()
		_show_committed_result(result, true)
		await get_tree().create_timer(TURN_CARD_HOLD_SECONDS).timeout
		transition_label.hide()
	await _animate_turn_fade(0.0)
	transition_fade.hide()
	_turn_transition_active = false
	if result.ok:
		_play_return_knock(_run.snapshot())


func _animate_turn_fade(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(transition_fade, "modulate:a", alpha, TURN_FADE_SECONDS)
	await tween.finished


func _show_committed_result(_result: Dictionary, close_immediately := false) -> void:
	var snapshot := _run.snapshot()
	_screen.present(snapshot, UserSettings.reduce_motion)
	if snapshot.phase == RunState.Phase.ENCOUNTER:
		_close_ledger(close_immediately)
		if not _turn_transition_active:
			_play_return_knock(snapshot)
	else:
		_present_ledger(snapshot)


func _play_return_knock(snapshot: Dictionary) -> void:
	for entry: Dictionary in snapshot.entry_events:
		if entry.source_id == "X06":
			return_knock.play()
			return


func _close_ledger(immediate := false) -> void:
	_ledger.close(immediate or UserSettings.reduce_motion)


func _restore_room_focus() -> void:
	_screen.set_ledger_open(false)


func _open_settings() -> void:
	if _overlay != null:
		return
	_screen.set_settings_open(true)
	_overlay = SETTINGS.instantiate()
	_overlay.back_requested.connect(_go_back)
	overlay_host.add_child(_overlay)


func _go_back() -> void:
	if _overlay != null:
		_overlay.queue_free()
		overlay_host.remove_child(_overlay)
		_overlay = null
		_screen.set_settings_open(false)
	elif _screen_scene == HOUSE:
		_screen.request_pause()
	elif _screen_scene != MAIN_MENU:
		_show_screen(MAIN_MENU)


func _unhandled_input(event: InputEvent) -> void:
	if _turn_transition_active:
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") and (_overlay != null or _screen_scene != MAIN_MENU):
		get_viewport().set_input_as_handled()
		_go_back()


func _quit() -> void:
	get_tree().quit()
