# Forty Days acceptance checks

These checks verify the current Godot 4.7.2 build against [§16 of the design specification](GAME_DESIGN_AND_DEVELOPMENT_SPEC.md#16-testing-and-acceptance-criteria) and the later feature additions (opening scene, first-watch tutorial, continuous audio, parchment-map scavenging, six endings, and UI/dialogue refinement).

## Automated verification results

| Suite | Coverage | Result |
|---|---|---|
| `tests/acceptance.gd` | Starting stock and household order, transaction costs and gates, ration projections at 0/1/3 Food, eight dated watches (19 September–29 October), follow-ups (F05/F06), and endings (END01–END03). | Passed |
| `tests/acceptance_ui.gd` | Room routes, modal blocking, draft ration retention, scroll restoration, double-click and held-Enter single departure, pause clock stop, scarce-food Clear selection focus. Checked at 1280 × 720 (default text) and 960 × 540 (Large text). | Passed |
| `tests/opening_and_dialogue.gd` | Five-card skippable opening scene, speaker/role portrait headers, choice questions, pinned ration summary header, and stacked modal replacement. | Passed |
| `tests/scavenging.gd` | Five-district map validation, maze reachability and patrol bounds, keyboard stealth extraction, capture, dawn cutoff, fever herbs, exposure illness, all six endings (END01–END06), contrast, and layout checks at 1280 × 720 and 960 × 540 Large text. | Passed |
| `tests/tutorial_and_audio.gd` | First-watch tutorial tips (room, ledger, rations), click/keyboard dismissal, skip-tutorial and disk persistence (`-- verify-saved`), continuous Lamplight music and room ambience mix, door/paper/turn audio cues, mute caption preservation, and animated entrance responsiveness (`-- animated`). | Passed |
| `tests/refinement.gd` | Content validation mutations, Simple English pack validation (`GameText.validate`), source links (H01–H16), art fallbacks, hearth motion toggle, symmetric ledger bounds under Large text, animated Settings centering with `SaveStatus`, live Old English / Simple English switching, Turn 4 persistent-fever adaptation, E05.C with exhausted Nell, and Turn 8 clean vs breach dialogue. | Passed |

## Historical copy & consistency checks

- **Weekly Bill (E07 & Historical Notes):** The 19–26 September 1665 counts (`7,165` plague, `101` spotted fever) and London Museum item reference (`42.39/143a`) match the source record. Pike’s E07 line refers to the late-September bill rather than calling it “last week’s bill” during the 19–23 October watch.
- **Debrief & game-rule disclosure:** The closing notes separate the 1665 City orders from the 1666 Crown order, identify the Ward household, night routes, exposure, and herbs as fictional game rules, and list H01–H16 with clickable/copyable links.
- **Language & typography:** British English (`neighbour`, `labour`, `traveller`), typographic apostrophes (`’`), single-spaced middot separators, and uniform source citations are applied across dialogue, ledger entries, and UI panels.

## Refinement fixes verified

- **Old English / Simple English setting:** Added a persistent **Language** switch in **Settings** (`Old English` default, `Simple English` plain modern translation via `data/simple_english.json` and `game/game_text.gd`) that updates the open room, ledger, dialogue, rations, map, lanes, inspections, and closing notes live mid-run.
- **Ledger right-page overflow:** Previously, the right page’s `Footer` had a fixed top offset (`530`), causing Large-text buttons (`Begin the watch`, `Go to the choices`, `Serve no one this time`) to extend over the bottom leather border of the open book. `LedgerShell` now pins `Footer` symmetrically to the left page’s bottom margin (`570`) and dynamically resizes `Reading` above it (or expands `Reading` to the full page height on footer-less views such as `Past entries`).
- **Settings vertical mispositioning:** Previously, `_animate_panel_entrance` tweened `panel.global_position:y` inside `CenterContainer`, which could pin Settings to `y = 0` or push it out of alignment when layout or text size changed. Modal entrances now animate `Center` offsets and `modulate:a`, keeping Settings and every modal centered inside a 24 px viewport margin.
- **Main menu entrance responsiveness:** Clicking or pressing a key during the title fade now finishes the entrance immediately instead of dropping input.
- **Dialogue & state logic:** Turn 8 (`E08`) now preserves Pike’s and Thomas’s last-watch dialogue unless clearance was already held entering the watch; Turn 4 (`E04`) adapts Thomas’s line if his fever never eased; `E05.C` allows Margaret to comfort Nell even when Nell is exhausted at Weariness 8.

## Rerun the automated checks

Run from the repository root after Godot imports the project (`godot --headless --import --quit --path .`):

```bash
godot --headless --path . -s tests/acceptance.gd
godot --headless --path . -s tests/acceptance_ui.gd
godot --headless --path . -s tests/acceptance_ui.gd -- small large
godot --headless --path . -s tests/acceptance_ui.gd -- double-click short
godot --headless --path . -s tests/opening_and_dialogue.gd
godot --headless --path . -s tests/scavenging.gd
godot --headless --path . -s tests/scavenging.gd -- large
godot --headless --path . -s tests/refinement.gd
# Run tutorial_and_audio.gd with a clean user-data directory first, then verify persistence:
godot --headless --path . -s tests/tutorial_and_audio.gd
godot --headless --path . -s tests/tutorial_and_audio.gd -- verify-saved
godot --headless --path . -s tests/tutorial_and_audio.gd -- animated
```

## Remaining release & playtest items (not yet run)

| Item | Status | What remains |
|---|---|---|
| Audience playtest (§16.2) | Pending | Run unassisted sessions with 2–3 non-history students; record completion to debrief, stalls, ration/map comprehension, and answers to the three spec questions. |
| Windows EXE/PCK package (QA12) | Pending | Install matching Godot 4.7.2 Windows x86-64 export templates, export EXE + PCK, verify ≤5 s startup, ≥30 fps, icon display, and offline persistence on Windows. |
| Course report & contribution statements (QA13) | Pending | Finalise the written GEC2110 submission report, real playtest summary, and individual contributor statements. |
