extends RefCounted

const ENTRY := preload("res://scenes/ledger/watch_entry.gd")
const PAST_ENTRIES := preload("res://scenes/ledger/past_entries.gd")
const STOCK := preload("res://scenes/shared/stock_view.gd")


static func ending(result: Dictionary, content: Dictionary, replay: Callable, menu: Callable) -> Control:
	var copy: Dictionary = content.endings[result.id]
	var clearance: Dictionary = content.clearance.released if result.cleared else content.clearance.held
	var page := _page(copy.title)
	page.add_child(ENTRY.label(clearance.status, &"PaperCaption"))
	page.add_child(ENTRY.label(clearance.caption, &"PaperCaption"))
	page.add_child(ENTRY.label(ENTRY.speech({"speaker_id": "CH04", "text": clearance.text})))
	page.add_child(ENTRY.label(copy.paragraph))
	page.add_child(ENTRY.label("Household", &"LedgerHeading"))
	for person: Dictionary in result.people:
		var status: String = person.presence
		if person.presence == "Home":
			status = "%s · Weariness %d/%d" % [person.condition, person.weariness, RunState.MAX_WEARINESS]
		page.add_child(ENTRY.label("%s · %s" % [person.name, status]))
		if not person.symptom.is_empty():
			page.add_child(ENTRY.label(person.symptom, &"PaperCaption"))
		if not person.first_help_date.is_empty():
			page.add_child(ENTRY.label(
				"Needed help during the watch · %s" % PAST_ENTRIES.date_label(person.first_help_date), &"PaperCaption"
			))
	if result.id == "END03":
		page.add_child(ENTRY.label("Still needs assistance · %s" % ", ".join(result.exhausted)))
	for record: Dictionary in result.follow_ups:
		page.add_child(ENTRY.label(record.record_label))
	if result.work_booked:
		page.add_child(ENTRY.label("Mending order booked."))
	if result.saved_reserve:
		page.add_child(ENTRY.label("Two coins saved as a working reserve."))
	_add_trip_record(page, result.trip_journal, content.notes.household.stayed)
	page.add_child(ENTRY.action("Play again", replay))
	page.add_child(ENTRY.action("Main menu", menu))
	return page


static func remaining_stock(stock: Dictionary) -> Control:
	var list := VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 6)
	for id: String in RunContent.ITEM_IDS:
		if id == RunState.FOOD:
			continue # The ledger account already displays the remaining portions.
		list.add_child(ENTRY.label("%s · %d" % [RunState.ITEM_NAMES[id], stock[id]]))
	return list


static func household_notes(result: Dictionary, notes: Dictionary) -> Control:
	var page := _page(notes.title)
	var people: Array = result.people
	page.add_child(ENTRY.label(notes.rations % [
		people[0].portions_served, people[1].portions_served, people[2].portions_served,
	]))
	page.add_child(ENTRY.label(notes.starting_stock, &"LedgerHeading"))
	for id: String in RunContent.ITEM_IDS:
		page.add_child(STOCK.row(id, RunState.START_STOCK[id], true))
	_add_trip_record(page, result.trip_journal, notes.stayed)
	page.add_child(ENTRY.label(notes.orders))
	var first_request: Dictionary = result.first_request
	if not first_request.is_empty():
		page.add_child(ENTRY.label("%s · %s" % [notes.first_request, first_request.response]))
		var connection: String = notes.parish_connection if first_request.action_id == "E01.A" else notes.baker_connection
		page.add_child(ENTRY.label(connection))
	page.add_child(ENTRY.label(notes.question))
	page.add_child(ENTRY.label(notes.missing_voices))
	return page


static func source_notes(notes: Dictionary, weekly_bill: Dictionary) -> Control:
	var page := _page(notes.title)
	for section: Dictionary in notes.sections:
		page.add_child(ENTRY.label(section.label, &"LedgerHeading"))
		page.add_child(ENTRY.label(section.text))
		if section.label == "Interpretation and uncertainty":
			page.add_child(ENTRY.evidence_panel({"evidence_panel": weekly_bill}))
	return page


static func _page(title: String) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override(&"separation", 12)
	page.add_child(ENTRY.label(title, &"LedgerHeading"))
	return page


static func _add_trip_record(page: VBoxContainer, journal: Array, stayed: String) -> void:
	if journal.is_empty():
		return
	if journal[0].action_id == RunState.KEEP_THOMAS:
		page.add_child(ENTRY.label(stayed))
		return
	page.add_child(ENTRY.label("Supply trip", &"LedgerHeading"))
	for record: Dictionary in journal:
		if record.kind == "trip_observation":
			page.add_child(ENTRY.label("%s · %s" % [
				PAST_ENTRIES.date_label(record.date), record.record_label,
			]))
