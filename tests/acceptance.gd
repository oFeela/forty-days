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
	_check_trip_routes()
	if _failures == 0:
		print("PASS Forty Days state acceptance: five Stay traces, four trip routes, and all eight roll boundaries")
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
		var supply_return: bool = id == RunState.FOOD and action == NEXT \
			and before.turn.id == "T05" and before.phase == RunState.Phase.TURN_CLOSE \
			and after.entry_events.any(func(event: Dictionary) -> bool: return event.source_id == "X06")
		_check(after.stock[id] >= 0 and (change <= 0 or (change == 3 and supply_return)),
			"Unexpected %s inventory change: %+d" % [id, change])
	return after


func _check_start() -> void:
	var original := RunState.start_new().snapshot()
	var replay := RunState.start_new()
	var start := replay.snapshot()
	_check(start.stock.keys() == RunContent.ITEM_IDS and start.stock.values() == [18, 2, 1, 1, 1, 1],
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
	var token := str(run.snapshot().token)
	run._people[T].weariness = 5
	_check(run.preview_action(RunState.SEND_THOMAS, token).ok, "Weariness 5 allows Send")
	run._people[T].weariness = 6
	var blocked := run.preview_action(RunState.SEND_THOMAS, token)
	_check(not blocked.ok and blocked.reason == "Thomas needs Weariness 5 or below to go.", "Weariness 6 blocks Send")
	var rng := run._trip_rng.state
	_commit(run, RunState.KEEP_THOMAS)
	_check(run._trip_rng.state == rng, "Stay consumes no draw")
	run._open_turn(6)
	_check(not run.preview_action("E06.C", run.snapshot().token).ok, "Spent oil blocks E06")
	_check(_commit(run, "E06.A").stock.IT05 == 1, "The blanket is reusable")
	run._open_turn(7)
	var bill := run.snapshot()
	_check(not run.preview_action("E07.A", bill.token).ok and not run.preview_action("E07.B", bill.token).ok,
		"Spent oil and vinegar block E07")
	run._open_turn(8)
	token = run.snapshot().token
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
		var expected := {0: [3, 5, 3], 1: [7, 5, 3], 3: [0, 2, 0]}[food] as Array
		_check(_weariness(close.people) == expected and close.stock.IT01 == 0 and close.result.food_spent == food,
			"Committed rations match the preview")
		_check(close.people[0].first_help_date.is_empty(), "A temporary 8 does not create a first-help note")
		_check(not run.commit_action(RunState.COMMIT_RATIONS, snapshot.token, recipients).ok,
			"Repeated ration confirmation cannot spend stock")


func _check_stay_routes() -> void:
	var choice_a := ["A", "A", "A", "", "C", "A", "A", "B"]
	var choices_b := ["B", "C", "B", "", "C", "A", "C", "B"]
	var rations_b := ["MTN", "MTN", "TN", "MT", "M", "MN", "TN", "MTN"]
	var choices_d := ["A", "C", "C", "", "D", "A", "C", "B"]
	_trace("QA07a", choice_a, ["MTN", "MTN", "MTN", "T", "M", "N", "TN", "MTN"],
		"END01", [0, 2, 0, 0], [0, 0, 0], ["F05", "F06"])
	_trace("QA07b", choices_b, rations_b, "END02", [0, 1, 1, 1], [0, 0, 0], ["F06"])
	choices_b[7] = "A"
	var booked := _trace("QA07c", choices_b, rations_b, "END01", [0, 1, 1, 1], [3, 0, 0], ["F06"])
	_check(booked.result.work_booked, "QA07c qualified by work order")
	var recovered := _trace("QA07d", choices_d, ["TN", "TN", "TN", "TN", "MN", "MN", "MTN", "MTN"],
		"END01", [0, 2, 1, 1], [1, 0, 0], ["F05"])
	var exhausted := _trace("QA07e", choices_d, ["TN", "TN", "TN", "TN", "TN", "TN", "TN", "TN"],
		"END03", [2, 2, 1, 1], [8, 0, 0], ["F05"])
	for finish in [recovered, exhausted]:
		_check(finish.result.people[0].first_help_date == "1665-10-08", "Dated first-help note survives")
		_check(finish.history.filter(func(event): return event.source_id == M + ".help").size() == 1,
			"Repeated exhaustion records first help once")


func _check_trip_routes() -> void:
	var common: Array = ["A", "A", "A", "", "D", "A", "C", "B"]
	var rations: Array = ["MTN", "MTN", "MTN", "T", "MN", "TN", "MT", "MN"]
	var alive_observations: Array = []
	for roll in [1, 55, 56, 80, 81, 95, 96, 100]:
		var caught: bool = roll >= 56 and roll <= 80
		var held: bool = roll >= 81
		var fatal: bool = roll >= 96
		common[7] = "" if held else "B"
		rations[7] = "" if caught else "MN"
		var id := "END05" if fatal else ("END04" if held else ("END02" if caught else "END01"))
		var expected_w := [0, null, 1] if fatal else ([0, 3, 1] if held else ([2, 2, 4] if caught else [0, 2, 1]))
		var finish := _trace("Roll %d" % roll, common, rations, id,
			[1 if caught else 2, 2, 1, 0], expected_w, ["F05", "F06"], roll)
		var journal: Array = finish.result.trip_journal
		var dates: Array = ["1665-10-09", "1665-10-14"]
		if held:
			dates.append("1665-10-19")
		if fatal:
			dates.append("1665-10-24")
		_check(journal.map(func(event): return event.date) == dates, "Trip observations occur on scheduled dates")
		_check(journal[1].stock_deltas.get(RunState.FOOD, 0) == (0 if caught else 3), "Actual return provisions")
		_check(journal[1].weariness_deltas.get(T, 0) == (2 if caught else 0), "Catch Weariness applies once")
		var observed: Array = journal.slice(0, 3)
		if roll == 81:
			alive_observations = observed
		elif held:
			_check(alive_observations == observed, "Fatal and surviving routes share observations through Day 31")


func _trace(name: String, choices: Array, rations: Array, expected_id: String,
		expected_stock: Array, expected_weariness: Array, follow_ups: Array, roll := 0) -> Dictionary:
	var run := RunState.start_new(RunContent.DEFAULT_PATH, roll)
	for index in range(8):
		var before := run.snapshot()
		var number := index + 1
		_check(before.turn.start_day == 1 + index * 5 and before.encounter.id == "E%02d" % number,
			name + " must show each dated encounter")
		_check(not run.preview_action(RunState.SEE_MORNING, before.token).ok, "Morning is blocked before final close")
		if number == 6 and roll > 0:
			_check(before.entry_events.map(func(event): return event.source_id) == ["X06", "F06"],
				"X06 resolves before F06")
		if choices[index].is_empty():
			_commit(run, NEXT)
		else:
			_commit(run, "E%02d.%s" % [number, choices[index]])
			_commit(run, NEXT)
		if number == 5:
			var trip := run.snapshot()
			_check(trip.phase == RunState.Phase.TRIP_CHOICE, "X05 follows E05")
			_check(trip.trip.odds.map(func(odd): return odd.percent) == [55, 25, 15, 5], "Published odds")
			var send := roll > 0
			var decision := _commit(run, RunState.SEND_THOMAS if send else RunState.KEEP_THOMAS)
			_check(decision.trip.is_empty() and (decision.people[1].presence == "Away") == send, "Only departure is visible")
			_check(not run.commit_action(RunState.SEND_THOMAS, trip.token).ok, "Repeated Send is rejected")
			_commit(run, NEXT)
		var ration := run.snapshot()
		var picks: Array = []
		for letter in rations[index]:
			picks.append({"M": M, "T": T, "N": N}[letter])
		var absent := (number == 5 and roll > 0) or (number == 8 and roll >= 96)
		if absent:
			_check(not run.preview_action(RunState.COMMIT_RATIONS, ration.token, [T]).ok, "Thomas cannot eat while absent")
		var close := _commit(run, RunState.COMMIT_RATIONS, picks)
		if absent:
			_check(not close.result.rows[1].has("weariness_after"), "Absent Thomas has no ration Weariness change")
		if number < 8:
			_commit(run, NEXT)
	var day_forty := run.snapshot()
	var ending := _commit(run, RunState.SEE_MORNING)
	_check(ending.result.id == expected_id and ending.result.date == "1665-10-29", name + " ending and date")
	_check(ending.result.cleared == (expected_id not in ["END04", "END05"]), name + " clearance")
	_check(ending.result.stock.values() == expected_stock + [1, 1], name + " stock")
	_check(_weariness(ending.result.people) == expected_weariness, name + " Weariness")
	_check(ending.result.follow_ups.map(func(event): return event.source_id) == follow_ups, name + " follow-ups")
	_check(ending.history.filter(func(event): return event.kind == "rations").size() == 8, name + " eight closes")
	_check(ending.history == day_forty.history and ending.result.people == day_forty.people, "Frozen day-40 record")
	ending.result.stock.IT01 = -1
	_check(run.snapshot().result.stock.IT01 == expected_stock[0], "Ending snapshots are detached copies")
	_check(not run.commit_action(RunState.SEE_MORNING, ending.token).ok, "Ending can only be evaluated once")
	return run.snapshot()


func _weariness(people: Array) -> Array:
	return people.map(func(person): return person.get("weariness"))
