# Run state and watch content

[RunState](run_state.gd) owns the rules and committed history. [RunContent](run_content.gd) loads and validates [watch.json](../data/watch.json). The [game specification](../GAME_DESIGN_AND_DEVELOPMENT_SPEC.md) is the source for dates, copy, and gameplay rules.

## Using RunState

1. Call `RunState.start_new()` when the player accepts **Begin the watch**. It returns `null` if the content fails validation. Use `RunState.START_STOCK` for the intro inventory preview.
2. Call `snapshot()` to read the phase, current turn and encounter, stock by item ID, household in Margaret–Thomas–Nell order, flags, result, and committed history. Snapshot data can be used by room, ledger, and inspection views.
3. Pass the snapshot’s `token` to `preview_action(action_id, token, recipient_ids)` or `commit_action(action_id, token, recipient_ids)`. Use the encounter’s authored choice IDs, `RunState.CONTINUE`, or `RunState.COMMIT_RATIONS`. Pass the chosen person IDs only for rations. Ration previews report projected rows and Food totals. The caller can keep those choices while moving between views.
4. After a successful commit, refresh the snapshot. Failure returns `ok = false`, a stable `code`, and a readable `reason`. Preview and rejected commits preserve the run. Tokens expire with each successful commit and belong to the run that issued them.

The seeded flow is encounter, reaction, rations, then turn close. The calendar contains T01–T08 and E01–E02 are authored. Turn 1 close advances to the Turn 2 room. Turn 2 close returns `content_unavailable` on Continue until E03 is authored.

## JSON version 1

| Record | Fields |
|---|---|
| Top level | `schema_version`, ordered `turns`, and `encounters`. E01 is required. Later encounters can be added as they are authored. |
| Turn | `id` T01–T08, `start_day`, `end_day`, ISO `start_date` and `end_date`, `date_label`, `title`, `opening_line`, `station_id`, `tint` resource path, `encounter_id`, and ordered `entry_ids` for scheduled effects. |
| Encounter | `id` E01–E08, `station_id`, `dialogue`, and ordered `actions`. E01 also has `portrait_id`, `cue` with `audio_id` and `caption`, `glossary`, and `evidence_ids`. Dialogue and reactions name a `speaker_id` and supply `text`. |
| Choice | `id` such as E01.A, `label`, `requires_flags`, `requires_stock`, `stock_costs`, `weariness_deltas`, `set_flags`, `preview`, and `reaction`. Stock maps use item IDs and positive integer amounts. Weariness maps use household IDs and signed integer amounts. |

`RunContent.validate()` checks the calendar, record IDs, encounter stations, dialogue speakers, choice flags, and integer effects before the watch starts. See the existing E01 record for an authoring example.
