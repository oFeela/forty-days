extends SceneTree

const M := "CH01"
const T := "CH02"
const N := "CH03"
const NEXT := RunState.CONTINUE

var _failures := 0


func _initialize() -> void:
	call_deferred("_run_checks")


func _run_checks() -> void:
	_check_start()
	_check_costs_and_gates()
	_check_rations()
	_check_stay_routes()
	if _failures == 0:
		print("PASS Forty Days state acceptance: stock, choices, ration projections, eight watches and endings")
	quit(0 if _failures == 0 else 1)


func _check(condition: bool, description: String) -> void:
	if not condition:
		_failures += 1
		push_error(description)


func _commit(run: RunState, action: String, recipients := []) -> Dictionary:
	var before := run.snapshot()
	var commit := run.commit_action(action, before.token, recipients)
	_check(commit.ok, "%s rejected on %s: %s" % [action, before.turn.id, commit.get("reason", "")])
	var after := run.snapshot()
	for id: String in RunContent.ITEM_IDS:
		var change: int = after.stock[id] - before.stock[id]
		_check(after.stock[id] >= 0 and change <= 0, "Unexpected %s inventory change: %+d" % [id, change])
	return after


func _check_start() -> void:
	var original := RunState.start_new().snapshot()
	var replay := RunState.start_new()
	var start := replay.snapshot()
	_check(start.stock.keys() == RunContent.ITEM_IDS and start.stock.values() == [12, 2, 1, 1, 1, 1],
		"Fresh stock and order")
	_check(start.people.map(func(person): return person.id) == [M, T, N], "Fresh household and order")
	_check(_weariness(start.people) == [1, 3, 1], "Fresh Weariness")
	_check(start.turn.start_date == "1665-09-19" and start.history.is_empty(), "Fresh date and history")
	_check(not replay.commit_action("E01.A", original.token).ok and replay.snapshot() == start,
		"Previous run's token cannot change a replay")


func _check_costs_and_gates() -> void:
	var run := RunState.start_new()
	run._open_turn(2)
	_check(_commit(run, "E02.A").stock.IT04 == 0, "Vinegar is consumed once")
	run._open_turn(3)
	var gift := run.preview_action("E03.A", run.snapshot().token)
	var coin := run.preview_action("E03.B", run.snapshot().token)
	_check(gift.stock_deltas == {"IT01": -1} and coin.stock_deltas == {"IT02": -1}, "Exact gift costs")
	_check(_commit(run, "E03.B").stock.IT02 == 1, "Coin gift spends one unit")
	run._open_turn(4)
	run._open_turn(5)
	_check(run.preview_action("E05.B", run.snapshot().token).stock_deltas == {"IT02": -1}, "Message costs one Coin")
	_check(_commit(run, "E05.A").stock.IT03 == 0, "Lamp oil is consumed once")
	_commit(run, NEXT)
	run._open_turn(6)
	_check(not run.preview_action("E06.C", run.snapshot().token).ok, "Spent oil blocks E06")
	_check(_commit(run, "E06.A").stock.IT05 == 1, "The blanket is reusable")
	run._open_turn(7)
	var bill := run.snapshot()
	_check(not run.preview_action("E07.A", bill.token).ok and not run.preview_action("E07.B", bill.token).ok,
		"Spent oil and vinegar block E07")
	run._open_turn(8)
	var token: String = run.snapshot().token
	_check(not run.preview_action("E08.A", token).ok, "Booking requires word sent to the baker")
	run._flags["word_sent_to_baker"] = true
	run._people[M].weariness = 8
	_check(not run.preview_action("E08.A", token).ok, "Weariness 8 blocks booking")
	run._people[M].weariness = 7
	run._stock["IT06"] = 0
	_check(not run.preview_action("E08.A", token).ok, "Booking requires the mending kit")
	run._stock["IT06"] = 1
	var result := _commit(run, "E08.A")
	_check(result.flags.has("work_booked") and result.stock.IT06 == 1 and result.result.stock_deltas.is_empty(),
		"Eligible booking reuses kit and pays nothing during the watch")


func _check_rations() -> void:
	for food in [0, 1, 3]:
		var run := RunState.start_new()
		_commit(run, "E01.A")
		_commit(run, NEXT)
		run._stock[RunState.FOOD] = food
		if food == 1:
			run._people[M].weariness = 8
		var snapshot := run.snapshot()
		var recipients := {0: [], 1: [M], 3: [N, M, T]}[food] as Array
		var preview := run.preview_action(RunState.COMMIT_RATIONS, snapshot.token, recipients)
		var reversed := recipients.duplicate()
		reversed.reverse()
		_check(preview == run.preview_action(RunState.COMMIT_RATIONS, snapshot.token, reversed),
			"Ration previews are simultaneous at Food %d" % food)
		_check(run.snapshot() == snapshot, "Ration preview leaves the run untouched")
		_check(not run.commit_action(RunState.COMMIT_RATIONS, snapshot.token, [M, M]).ok,
			"One person cannot receive two rations")
		if food < 3:
			_check(not run.commit_action(RunState.COMMIT_RATIONS, snapshot.token, [M, T, N]).ok,
				"Rations cannot spend unavailable food")
		var close := _commit(run, RunState.COMMIT_RATIONS, recipients)
		var expected := {0: [2, 4, 2], 1: [7, 4, 2], 3: [0, 2, 0]}[food] as Array
		_check(_weariness(close.people) == expected and close.stock.IT01 == 0 and close.result.food_spent == food,
			"Committed rations match the preview")
		_check(close.people[0].first_help_date.is_empty(), "A temporary 8 does not create a first-help note")
		_check(not run.commit_action(RunState.COMMIT_RATIONS, snapshot.token, recipients).ok,
			"Repeated ration confirmation cannot spend stock")


func _check_stay_routes() -> void:
	# A household can survive on twelve portions with care and uneven meals.
	var run := RunState.start_new()
	var choices := ["E01.A", "E02.C", "E03.B", "E04.A", "E05.E", "E06.A", "E07.C", "E08.B"]
	var meals := [[M,T], [M,N], [T], [M,N], [T], [M,N], [T], [N]]
	for i in 8:
		var before := run.snapshot()
		_check(before.turn.start_day == i * 5 + 1 and before.encounter.id == "E%02d" % (i + 1), "Eight dated encounters")
		_check(not run.preview_action(RunState.SEE_MORNING, before.token).ok, "Morning requires the last close")
		_commit(run, choices[i])
		_commit(run, NEXT)
		_commit(run, RunState.COMMIT_RATIONS, meals[i])
		if i < 7:
			_commit(run, NEXT)
	var day_forty := run.snapshot()
	var ending := _commit(run, RunState.SEE_MORNING)
	_check(ending.result.id == "END01" and ending.result.date == "1665-10-29", "The household reached the morning")
	_check(ending.result.stock.IT01 == 0 and ending.result.cleared, "The bread is gone and the fever has eased")
	_check(ending.result.follow_ups.map(func(event): return event.source_id) == ["F05", "F06"], "Both parish and neighbour returned")
	_check(ending.history == day_forty.history and ending.result.people == day_forty.people, "Frozen day-40 record")
	_check(ending.history.filter(func(record): return record.kind == "rations").size() == 8, "Eight ration decisions")
	ending.result.stock.IT01 = -1
	_check(run.snapshot().result.stock.IT01 == 0, "Ending snapshots are detached")
	_check(not run.commit_action(RunState.SEE_MORNING, ending.token).ok, "Morning applies only once")
	for absent in [[M], [M,N]]:
		var other := RunState.start_new()
		for id: String in absent:
			other._people[id].presence = "Left"
		other._open_turn(8)
		_commit(other, "E08.B")
		_commit(other, NEXT)
		_commit(other, RunState.COMMIT_RATIONS, [T])
		_check(_commit(other, RunState.SEE_MORNING).result.id == ("END02" if absent.size() == 1 else "END03"), "Absent members change the ending")


func _weariness(people: Array) -> Array:
	return people.map(func(person): return person.get("weariness"))
