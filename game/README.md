# Run state and watch content

[RunState](run_state.gd) owns the rules and committed history. [RunContent](run_content.gd) loads and validates [watch.json](../data/watch.json). The [game specification](../GAME_DESIGN_AND_DEVELOPMENT_SPEC.md) is the source for dates, copy, and gameplay rules.

## Using RunState

1. Call `RunState.start_new()` when the player accepts **Begin the watch**. It returns `null` if the content fails validation. Use `RunState.START_STOCK` for the intro inventory preview.
2. Call `snapshot()` to read the phase, current turn and encounter, stock by item ID, household in Margaret–Thomas–Nell order, flags, result, current-turn `entry_events`, and committed `history`. Snapshot data can be used by room, ledger, and inspection views.
3. Pass the snapshot’s `token` to `preview_action(action_id, token, recipient_ids)` or `commit_action(action_id, token, recipient_ids)`. Use the encounter’s authored choice IDs, `RunState.CONTINUE`, or `RunState.COMMIT_RATIONS`. Pass the chosen person IDs only for rations. Ration previews report projected rows and Food totals. The caller can keep those choices while moving between views.
4. After a successful commit, refresh the snapshot. Failure returns `ok = false`, a stable `code`, and a readable `reason`. Preview and rejected commits preserve the run. Tokens expire with each successful commit and belong to the run that issued them.

The baseline flow is encounter, reaction, rations, then turn close. E04 and the held-clearance versions of E08 open rations directly on Continue. E05 inserts `TRIP_CHOICE` and `TRIP_RESULT` before rations. Read the X05 choices and displayed odds from `snapshot().trip`. A successful Send locks one private roll. Development tests can pass a roll from 1 to 100 as the second argument to `start_new()`. Dated trip observations run before F05 or F06 and appear in the snapshot and history as they happen. `clearance_held` becomes visible when the new fever is observed.

After Turn 8 rations, `RunState.SEE_MORNING` freezes the ending ID, clearance, household, stock, and observed trip and follow-up records in `snapshot().result`. `ENDING` accepts no further gameplay commits. Copy for the ending, historical notes, and credits lives in [reflection.json](../data/reflection.json).

## JSON version 1

| Record | Fields |
|---|---|
| Top level | `schema_version`, ordered `turns`, E01–E08 `encounters`, F05/F06 `follow_ups`, and the `trip` definition. |
| Turn | `id` T01–T08, `start_day`, `end_day`, ISO `start_date` and `end_date`, `date_label`, `title`, `opening_line`, `station_id`, `tint` resource path, `encounter_id`, and ordered `entry_ids` for scheduled effects. Optional `room_cue` supplies a turn-entry sound and caption. |
| Encounter | `id` E01–E08, `station_id`, `dialogue`, and ordered `actions`. Optional fields include `read_only`, `portrait_id`, `cue`, `glossary`, `conditional_dialogue`, `evidence_panel`, `note`, and `evidence_ids`. A cue can define a room `caption` and `audio_id`. E07 supplies an additional `audio_caption` for the evidence page. Dialogue and reactions name a `speaker_id` and supply `text`. |
| Choice | `id` such as E01.A, `label`, `tags`, `requires_flags`, `requires_stock`, optional `requires_weariness_below`, `stock_costs`, `weariness_deltas`, `set_flags`, `preview`, and `reaction`. Stock maps use item IDs and positive integers. Weariness maps use household IDs and signed integers. `requires_stock` checks for an item and `stock_costs` consumes it. Tags classify authored choices using `RunContent.ACTION_TAGS`. |
| Follow-up | `id`, scheduled `turn_number`, `requires_flags`, a `line`, signed `weariness_deltas`, and a `record_label`. Follow-ups are resolved once as the turn opens, before the encounter. |
| Trip | `decision` holds X05 dialogue and its two choices. `outcomes` lists the four ordered upper roll bounds and display labels. The return, fever, death, and held-clearance variants supply dialogue and a record label. |

`RunContent.validate()` checks the calendar, record IDs, encounter stations, dialogue speakers, choice requirements, follow-up schedule, and integer effects before the watch starts. History records committed choices and flags, dated follow-ups, read-only encounters, ration results, and first-help entries. Choice and follow-up records retain actual stock and Weariness deltas; ration records retain each person’s before/after Weariness and the Food totals. See E01 and F05 in `watch.json` for authoring examples.
