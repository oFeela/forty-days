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
		"City of London, 19 September 1665. You are Margaret Ward. You live near Cheapside with " +
		"Thomas and your daughter Nell. Thomas has a fever. The parish examiner suspects plague. " +
		"A watchman has locked the door."
	))
	page.add_child(ENTRY.label(
		"The three of you have eighteen portions and a few things already in the house. " +
		"Each turn covers five days. Answer what comes to the door or happens inside. Then decide who eats."
	))
	var content_note := ENTRY.label(
		"Content note. Illness, confinement, hunger, severe exhaustion and a possible offscreen death of a family member.",
		&"PaperCaption"
	)
	_ledger.present_intro(RunState.START_STOCK)
	_ledger.look_around_requested.connect(back_requested.emit)
	_ledger.set_page(page, ENTRY.action("Begin the watch", begin_requested.emit), content_note)
	_ledger.open(true)
