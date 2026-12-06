# Run state and watch content

[RunState](run_state.gd) owns the rules and committed history. [RunContent](run_content.gd) loads and validates [watch.json](../data/watch.json), and [GameText](game_text.gd) applies the optional [Simple English pack](../data/simple_english.json) when the player switches away from the default Old English text in Settings. The [game specification](../GAME_DESIGN_AND_DEVELOPMENT_SPEC.md) records the earlier design and historical references.

## Using RunState

1. Call `RunState.start_new()` when the player accepts **Begin the watch**. It returns `null` if the content fails validation. Use `RunState.START_STOCK` for the intro inventory preview.
2. Call `snapshot()` to read the phase, current turn and encounter, stock by item ID, household in Margaret–Thomas–Nell order, flags, result, current-turn `entry_events`, and committed `history`. Snapshot data can be used by room, ledger, and inspection views.
3. Pass the snapshot’s `token` to `preview_action(action_id, token, recipient_ids)` or `commit_action(action_id, token, recipient_ids)`. Use the encounter’s authored choice IDs, `RunState.CONTINUE`, or `RunState.COMMIT_RATIONS`. Pass the chosen person IDs only for rations. Ration previews report projected rows and Food totals. The caller can keep those choices while moving between views.
4. After a successful commit, refresh the snapshot. Failure returns `ok = false`, a stable `code`, and a readable `reason`. Preview and rejected commits preserve the run. Tokens expire with each successful commit and belong to the run that issued them.

Turns 2–7 offer `OPEN_MAP` before confirming rations. Use `STAY` to close the map or `DEPART` with a fourth argument containing the chosen `person` and `district`. The street scene submits `RETURN` with an outcome, collected cache indices, exposure and a notice flag. RunState validates the haul, records the two-night absence and settles the return before rations. Tests can fix the exposure roll by passing a value from 1 to 100 as the second argument to `start_new()`.

Each household member has four fever stages. Encounter choices govern Thomas’s fever. Food helps Margaret and Nell recover, and going hungry can worsen an existing fever. Unresolved critical fever can kill. Weariness 8 starts a crisis, with the final ration close as the last chance to recover. Margaret’s or Thomas’s death ends the watch. Turn 4 adapts Thomas’s dialogue if his fever never eased, and Turn 8 preserves its last-watch dialogue unless clearance was already held entering the watch. [Reflection content](../data/reflection.json) holds the endings and historical notes.

## JSON version 1

| Record | Fields |
|---|---|
| Top level | `schema_version`, ordered `turns`, E01–E08 `encounters`, and F05/F06 `follow_ups`. |
| Turn | `id` T01–T08, `start_day`, `end_day`, ISO `start_date` and `end_date`, `date_label`, `title`, `opening_line`, `station_id`, `tint` resource path, `encounter_id`, and ordered `entry_ids` for scheduled effects. Optional `room_cue` supplies a turn-entry sound and caption. |
| Encounter | `id` E01–E08, `station_id`, `dialogue`, and ordered `actions`. Optional fields include `read_only`, `portrait_id`, `cue`, `glossary`, `conditional_dialogue`, `critical_line`, `evidence_panel`, `note`, and `evidence_ids`. A cue can define a room `caption` and `audio_id`. E07 supplies an additional `audio_caption` for the evidence page. Dialogue and reactions name a `speaker_id` and supply `text`. |
| Choice | `id` such as E01.A, `label`, `tags`, `requires_flags`, `requires_stock`, optional `requires_weariness_below`, `stock_costs`, `weariness_deltas`, optional signed `illness_delta` (−1 to +1), `set_flags`, `preview`, and `reaction`. Stock maps use item IDs and positive integers. Weariness maps use household IDs and signed integers. `requires_stock` checks for an item and `stock_costs` consumes it. Tags classify authored choices using `RunContent.ACTION_TAGS`. |
| Follow-up | `id`, scheduled `turn_number`, `requires_flags`, a `line`, signed `weariness_deltas`, and a `record_label`. Follow-ups are resolved once as the turn opens, before the encounter. |
| District | [scavenging.json](../data/scavenging.json) defines the map margins, sources, patrol and exposure ratings, caches, lane grids and patrol waypoints. Every cache and notice must be reachable from the gate. |

To reproduce the street checks, run `godot --headless --path . --script res://tests/scavenging.gd`. For captures, use a graphical renderer and pass `-- screenshots=res://docs/scavenging/1280x720`. Add `large` and choose a separate output folder for 960×540 with Large Text.

`RunContent.validate()` checks the calendar, record IDs, encounter stations, dialogue speakers, choice requirements, follow-up schedule, and integer effects before the watch starts. History records committed choices and flags, dated follow-ups, ration results, crises, departures, and deaths. Choice records retain actual stock, Weariness, and illness effects; ration records retain each person’s before/after Weariness and the Food totals. See E01 and F05 in `watch.json` for authoring examples.
