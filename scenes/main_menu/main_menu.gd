extends Control

signal start_requested
signal settings_requested
signal credits_requested
signal quit_requested

const BACKGROUND_PATH := "res://assets/backgrounds/bg02_marked_door.png"
const BACKGROUND_FADE_SECONDS := 0.8
const MENU_ITEM_FADE_SECONDS := 0.28
const MENU_ITEM_STAGGER_SECONDS := 0.1
const MERCY_FADE_SECONDS := 0.45

@onready var start_button: Button = %StartButton
@onready var settings_button: Button = %SettingsButton
@onready var credits_button: Button = %CreditsButton
@onready var quit_button: Button = %QuitButton
@onready var menu_layout: MarginContainer = $Layout
@onready var background: TextureRect = $Background
@onready var exterior_fallback: ColorRect = $ExteriorFallback
@onready var mercy_box: PanelContainer = $DoorNotice
@onready var title: Label = $Layout/Columns/MenuColumn/Title
@onready var subtitle: Label = $Layout/Columns/MenuColumn/Subtitle
@onready var rule: ColorRect = $Layout/Columns/MenuColumn/Rule

var _entrance_complete := false
var _entrance_tweens: Array[Tween] = []


func _ready() -> void:
	if ResourceLoader.exists(BACKGROUND_PATH):
		background.texture = load(BACKGROUND_PATH) as Texture2D
		exterior_fallback.hide()
	else:
		background.hide()
	if UserSettings.reduce_motion:
		_finish_entrance()
		return
	start_button.grab_focus()
	_play_entrance()


func _play_entrance() -> void:
	var backdrop: CanvasItem = background if background.visible else exterior_fallback
	backdrop.modulate.a = 0.0
	mercy_box.modulate.a = 0.0
	var heading_items: Array[CanvasItem] = [title, subtitle, rule]
	for item: CanvasItem in heading_items:
		item.modulate.a = 0.0
	var buttons: Array[Button] = [start_button, settings_button, credits_button, quit_button]
	for button: Button in buttons:
		button.modulate.a = 0.0

	await _fade_in(backdrop, BACKGROUND_FADE_SECONDS)
	if not is_inside_tree() or _entrance_complete:
		return
	for item: CanvasItem in heading_items:
		_fade_in_without_wait(item, MENU_ITEM_FADE_SECONDS)
	for button: Button in buttons:
		await get_tree().create_timer(MENU_ITEM_STAGGER_SECONDS).timeout
		if not is_inside_tree() or _entrance_complete:
			return
		_fade_in_without_wait(button, MENU_ITEM_FADE_SECONDS)
	await get_tree().create_timer(MENU_ITEM_STAGGER_SECONDS).timeout
	if not is_inside_tree() or _entrance_complete:
		return
	await _fade_in(mercy_box, MERCY_FADE_SECONDS)
	if not is_inside_tree() or _entrance_complete:
		return
	_finish_entrance()


func _finish_entrance() -> void:
	_entrance_complete = true
	for tween: Tween in _entrance_tweens:
		if is_instance_valid(tween):
			tween.kill()
	_entrance_tweens.clear()
	var backdrop: CanvasItem = background if background.visible else exterior_fallback
	for item: CanvasItem in [backdrop, mercy_box, title, subtitle, rule,
			start_button, settings_button, credits_button, quit_button]:
		item.modulate.a = 1.0
	if get_viewport() != null and get_viewport().gui_get_focus_owner() == null:
		start_button.grab_focus()


func _fade_in(item: CanvasItem, duration: float) -> void:
	var tween := create_tween()
	_entrance_tweens.append(tween)
	tween.tween_property(item, "modulate:a", 1.0, duration)
	await tween.finished


func _fade_in_without_wait(item: CanvasItem, duration: float) -> void:
	var tween := create_tween()
	_entrance_tweens.append(tween)
	tween.tween_property(item, "modulate:a", 1.0, duration)


func _on_start_pressed() -> void:
	if not _entrance_complete:
		_finish_entrance()
	start_requested.emit()


func _on_settings_pressed() -> void:
	if not _entrance_complete:
		_finish_entrance()
	settings_requested.emit()


func set_settings_open(is_open: bool) -> void:
	menu_layout.visible = not is_open
	if not is_open:
		settings_button.grab_focus()


func _on_credits_pressed() -> void:
	if not _entrance_complete:
		_finish_entrance()
	credits_requested.emit()


func _on_quit_pressed() -> void:
	if not _entrance_complete:
		_finish_entrance()
	quit_requested.emit()
