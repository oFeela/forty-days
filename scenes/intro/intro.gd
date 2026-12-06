extends Control

signal begin_requested
signal back_requested

const ENTRY := preload("res://scenes/ledger/watch_entry.gd")

@onready var _ledger: LedgerShell = $LedgerShell


func _ready() -> void:
	_ledger.look_around_requested.connect(back_requested.emit)
	refresh_language()
	_ledger.open(UserSettings.reduce_motion)


func refresh_language() -> void:
	var page := VBoxContainer.new()
	page.add_theme_constant_override(&"separation", 14)
	page.add_child(ENTRY.label(GameText.ui("intro.heading", "What we have"), &"LedgerHeading"))
	var full_rations := RunContent.TURN_COUNT * RunContent.HOUSEHOLD_IDS.size()
	page.add_child(ENTRY.label(GameText.ui(
		"intro.summary",
		"There are %d portions in the cupboard. Feeding everyone at every watch would take %d."
	) % [RunState.START_STOCK[RunState.FOOD], full_rations]))
	page.add_child(ENTRY.label(GameText.ui("intro.subheading", "Every five days"), &"LedgerSubheading"))
	page.add_child(ENTRY.label(GameText.ui("intro.step1", "1. Something happens. Read it, then choose what to do.")))
	page.add_child(ENTRY.label(GameText.ui("intro.step2", "2. Decide who eats. From the second watch, the city map offers a chance to look for supplies.")))
	page.add_child(ENTRY.rule())
	page.add_child(ENTRY.label(GameText.ui(
		"intro.caption",
		"Weariness shows how worn down someone is. Food lowers it; hunger raises it. " +
		"Fever can worsen if someone goes without care."
	), &"PaperCaption"))
	_ledger.present_intro(RunState.START_STOCK)
	_ledger.set_page(page, ENTRY.action(GameText.ui("intro.begin", "Begin the watch"), begin_requested.emit))
