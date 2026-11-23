extends Control

const MAIN_MENU := preload("res://scenes/main_menu/main_menu.tscn")
const SETTINGS := preload("res://scenes/settings/settings.tscn")
const INTRO := preload("res://scenes/intro/intro_placeholder.tscn")
const CREDITS := preload("res://scenes/credits/credits_placeholder.tscn")
const HOUSE := preload("res://scenes/house/house.tscn")
const LEDGER := preload("res://scenes/ledger/ledger_shell.tscn")
const WATCH_ENTRY := preload("res://scenes/ledger/watch_entry.gd")

var _screen: Control
var _overlay: Control
var _screen_scene: PackedScene
var _run: RunState
var _ledger: LedgerShell
var _ledger_token := ""

@onready var screen_host: Control = $ScreenHost
@onready var overlay_host: Control = $OverlayHost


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
		_ledger.present_account(snapshot)
		_ledger.set_page(WATCH_ENTRY.build(snapshot))
		_ledger_token = snapshot.token
	_screen.set_ledger_open(true)
	_ledger.open(UserSettings.reduce_motion)


func _close_ledger() -> void:
	_ledger.close(UserSettings.reduce_motion)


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
	if event.is_action_pressed("ui_cancel") and (_overlay != null or _screen_scene != MAIN_MENU):
		get_viewport().set_input_as_handled()
		_go_back()


func _quit() -> void:
	get_tree().quit()
