extends Control

signal begin_requested
signal back_requested

const ENTRY := preload("res://scenes/ledger/watch_entry.gd")

@onready var _ledger: LedgerShell = $LedgerShell


func _ready() -> void:
	var page := VBoxContainer.new()
	page.add_theme_constant_override(&"separation", 14)
	page.add_child(ENTRY.label("What we have", &"LedgerHeading"))
	page.add_child(ENTRY.label(
		"Everything left in the house is on the left. It has to last forty days."
	))
	page.add_child(ENTRY.label("Every five days", &"LedgerSubheading"))
	page.add_child(ENTRY.label("1. Something happens. Read it, then choose what to do."))
	page.add_child(ENTRY.label("2. Decide who gets a portion of food."))
	page.add_child(ENTRY.rule())
	page.add_child(ENTRY.label(
		"Weariness shows how worn down someone is. Food lowers it; hunger raises it. " +
		"Thomas's fever can get worse if no one tends him.", &"PaperCaption"
	))
	_ledger.present_intro(RunState.START_STOCK)
	_ledger.look_around_requested.connect(back_requested.emit)
	_ledger.set_page(page, ENTRY.action("Begin the watch", begin_requested.emit))
	_ledger.open(UserSettings.reduce_motion)
