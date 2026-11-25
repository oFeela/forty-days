extends Control

signal begin_requested
signal back_requested

const ENTRY := preload("res://scenes/ledger/watch_entry.gd")

@onready var _ledger: LedgerShell = $LedgerShell


func _ready() -> void:
	var page := VBoxContainer.new()
	page.add_theme_constant_override(&"separation", 14)
	page.add_child(ENTRY.label("The house is shut", &"LedgerHeading"))
	page.add_child(ENTRY.label(
		"London, 19 September 1665. I'm Margaret Ward. Thomas, Nell and I live near Cheapside. " +
		"Thomas has a fever. The examiner suspects plague. Pike has locked our door."
	))
	page.add_child(ENTRY.label(
		"We have eighteen portions and a few things left in the house. We'll take the next five days as they come. " +
		"Read what happens at the door or inside, then decide who eats. Thomas's fever can worsen if left unattended."
	))
	_ledger.present_intro(RunState.START_STOCK)
	_ledger.look_around_requested.connect(back_requested.emit)
	_ledger.set_page(page, ENTRY.action("Begin the watch", begin_requested.emit))
	_ledger.open(UserSettings.reduce_motion)
