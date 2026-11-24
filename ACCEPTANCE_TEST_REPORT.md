# Forty Days acceptance checks

Task 11 checks follow [§16 of the design specification](GAME_DESIGN_AND_DEVELOPMENT_SPEC.md#16-testing-and-acceptance-criteria). The runs used Godot 4.7.2 on Windows.

## Results

| Check | Result |
|---|---|
| QA01–QA04 | Passed. Fixed starting stock and household order, transaction costs and gates, and dated progression from 19 September to 29 October. X06 was the only Food increase and added exactly three portions on a provisions return. |
| QA05–QA06 | Passed. Tested rations at 0, 1 and 3 Food, simultaneous Weariness changes, absence and death exclusions, and first-help records through repeated exhaustion and recovery. |
| QA07–QA08 | Passed. All nine traces matched their expected stock, Weariness and ending IDs. X06 preceded F06, and dated trip and follow-up effects applied once. |
| QA09, QA14 | Passed. All eight roll boundaries matched their bands. Double-click and held Enter produced one draw and one departure. Stay used no draw. Pause and redraw preserved the decision, and both illness paths showed the same observations through 19 October. The release bolt stayed silent on the held routes. |
| QA10, QA15–QA16 | Passed the exercised UI checks. Keyboard-only and muted mouse runs reached the debrief. Checked both text sizes at 960 × 540 and 1280 × 720, including the Weekly Bill, room entry points, modal input blocking, draft rations, trip scroll, and Thomas’s empty bed. |
| QA11 | Passed the historical copy check. The two Weekly Bill counts and date match the museum record. The debrief distinguishes the 1665 City watch from the later Crown order and identifies the household, trip and odds as reconstruction. [London Museum](https://www.londonmuseum.org.uk/collections/v/object-119092/londons-dreadful-visitation/) [1665 City orders reprinted in Defoe](https://pressbooks.library.torontomu.ca/plagueyear/chapter/a-journal-of-the-plague-year/) [1666 Crown order, The National Archives](https://www.nationalarchives.gov.uk/image/486b4cd2-ea78-48e5-a210-6f7f56a43d71/) |
| QA12 | Partial. A clean PCK booted with the portable engine and passed all five ending views and full keyboard and muted mouse runs. The settings save, overwrite and reset checks passed across separate launches with an isolated settings file. The Windows preset could not produce an EXE because the matching 4.7.2 Windows templates are missing. The exact EXE/PCK package and its startup and frame-rate targets still need Task 12 verification. |
| QA13 | Partial. The game lists H01–H16, the design reference and media credits. The course report, approved submission scope and four named contributions remain unverified. |

Some fast headless ending runs printed resource cleanup warnings on shutdown after all assertions passed. The four full runs from the packed resources exited cleanly.

## Fix verified

**Clear selection** previously left keyboard focus on the same button after disabling it. Focus now goes to **Serve everyone here** when enough food is available and to the first eligible ration checkbox during a shortage. The regression check verifies both cases and confirms that clearing a draft spends no food.

## Rerun the automated checks

Run these from the project directory after Godot imports the project. Add `-- double-click` to exercise the mouse repeat case and `short` after `--` to exercise the scarce-ration case. Without `small`, the UI suite uses 1280 × 720. Without `large`, it uses default text.

```powershell
godot --headless --path . --script res://tests/acceptance.gd
godot --headless --path . --script res://tests/acceptance_ui.gd -- small large
godot --headless --path . --script res://tests/acceptance_ui.gd -- double-click short
```

## Audience playtest

Pending. The scripted runs provide no participant observations. Use [§16.2](GAME_DESIGN_AND_DEVELOPMENT_SPEC.md#162-audience-and-release-check) with two or three non-history students. Record independent completion to the debrief, where each player stalled, any misunderstood ration rule or disabled choice, and whether the trip odds and clearance delay were clear. Ask the three questions in the spec and record how many each participant answered accurately. The target is independent completion and at least two accurate answers per participant.
