extends Control
## A short, skippable introduction shown after Start Game and before the starting supplies.

signal finished
signal back_requested

const STREET_PATH := "res://assets/backgrounds/bg02_marked_door.png"
const FADE_SECONDS := 0.3
const CARDS := [
	{
		"place": "street",
		"kicker": "London · September 1665",
		"text": "Plague is spreading through the city. Each week, thousands of people die of it.",
	},
	{
		"place": "street",
		"kicker": "A shut house",
		"text": "When the parish suspects plague in a house, everyone inside is locked in together. " +
			"A red cross marks the door, and a watchman guards it day and night.",
	},
	{
		"place": "room",
		"kicker": "The Ward household · near Cheapside",
		"text": "You are Margaret Ward, a mender. You live here with your husband, Thomas, and your daughter, Nell.",
	},
	{
		"place": "room",
		"kicker": "19 September 1665",
		"text": "Thomas has a fever. The parish examiner suspects plague. " +
			"This morning, Pike the watchman locked your door from the outside.",
	},
	{
		"place": "room",
		"kicker": "Forty days",
		"text": "The house stays shut until the examiner clears it. Every five days, something happens " +
			"and you choose how to respond. Then you decide who eats.",
	},
]

var _index := 0
var _done := false
var _fade: Tween

@onready var _street: TextureRect = $Street
@onready var _room: Control = $Room
@onready var _card: PanelContainer = $Card
@onready var _kicker: Label = %Kicker
@onready var _text: Label = %Text
@onready var _progress: Label = %Progress
@onready var _skip: Button = %Skip
@onready var _next: Button = %Next


func _ready() -> void:
	if ResourceLoader.exists(STREET_PATH):
		_street.texture = load(STREET_PATH) as Texture2D
	_next.focus_next = _next.get_path_to(_skip)
	_next.focus_previous = _next.get_path_to(_skip)
	_skip.focus_next = _skip.get_path_to(_next)
	_skip.focus_previous = _skip.get_path_to(_next)
	show_card(0)
	_next.grab_focus()


func card_count() -> int:
	return CARDS.size()


func current_card() -> int:
	return _index


func show_card(index: int) -> void:
	_index = clampi(index, 0, CARDS.size() - 1)
	var card: Dictionary = CARDS[_index]
	var last := _index == CARDS.size() - 1
	_street.visible = card.place == "street"
	_room.visible = not _street.visible
	_kicker.text = GameText.ui("opening.%d.kicker" % _index, card.kicker)
	_text.text = GameText.ui("opening.%d.text" % _index, card.text)
	_progress.text = "%d of %d" % [_index + 1, CARDS.size()]
	_next.text = GameText.ui("opening.last", "See what we have") if last else GameText.ui("opening.next", "Next")
	_skip.text = GameText.ui("opening.skip", "Skip")
	_skip.visible = not last
	if last and not _next.has_focus():
		_next.grab_focus()
	if _fade != null:
		_fade.kill()
	if get_node("/root/UserSettings").reduce_motion:
		_card.modulate.a = 1.0
	else:
		_card.modulate.a = 0.0
		_fade = create_tween()
		_fade.tween_property(_card, "modulate:a", 1.0, FADE_SECONDS)


func refresh_language() -> void:
	show_card(_index)


func advance() -> void:
	if _index >= CARDS.size() - 1:
		skip()
	else:
		show_card(_index + 1)


func skip() -> void:
	if _done:
		return
	_done = true
	finished.emit()


func _on_backdrop_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		advance()
