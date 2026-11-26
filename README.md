<p align="center">
  <img src="docs/ui-dialogue-opening/images/cuhksz_logo.png" alt="The Chinese University of Hong Kong, Shenzhen" height="64">
  &nbsp;&nbsp;&nbsp;
  <img src="docs/ui-dialogue-opening/images/gec2110_badge.svg" alt="GEC2110" height="64">
</p>

<h1 align="center">Forty Days · UI, dialogue and opening scene update</h1>

<p align="center">TODO items 1–3 · Godot 4.7.2 · All pictures are screenshots from the real game</p>

---

## Summary

| TODO item | What changed | "Done when" check |
|---|---|---|
| **1. Tidy and standardize the UI** | One set of text styles, the same pop-up layout everywhere, a fixed ledger header, a cleaner rations page | Checked at 1280 × 720 and at 960 × 540 with Large text, with mouse and keyboard |
| **2. Clarify the dialogue and choices** | Plain-English rewrite, speaker name and role on each line, a question before every set of choices, a "What changed" list after each choice | A new player can see who speaks, what happened and what they are deciding |
| **3. Add a short opening scene** | Five skippable cards after **Start Game**, leading into the existing supplies page | The premise is clear before the first decision |

## Before and after

The first ledger page of the game, at the same size and moment.

<img src="docs/ui-dialogue-opening/images/before_after_ledger.png" alt="Before and after: the first ledger page of the game">

| Before | After |
|---|---|
| Large portraits squeeze the words into a narrow column. | A small portrait with the name and role ("Pike · the watchman"). |
| "Pike:" is glued to the start of the text. | The words run across the full page width. |
| Old, formal wording ("I keep the day"). | Plain wording ("I guard the door by day"). |

---

## 1 · Opening scene (new)

After **Start Game**, five short cards set up the story. Then the player sees the starting-supplies page.

| Card | Picture | Text |
|---|---|---|
| 1 | Street | London, September 1665. Plague is spreading. |
| 2 | Street | A suspected house is shut. A red cross marks the door and a watchman guards it. |
| 3 | Room | You are Margaret, a mender, with your husband Thomas and your daughter Nell. |
| 4 | Room | Thomas has a fever. Pike the watchman has locked the door. |
| 5 | Room | Forty days: every five days something happens, then you decide who eats. |

<img src="docs/ui-dialogue-opening/images/opening_1_london.png" width="49%"> <img src="docs/ui-dialogue-opening/images/opening_3_household.png" width="49%">

- **Controls:** Next, Skip, click the picture, Enter or Space. Escape goes back to the main menu.
- **Reduce motion:** the text fade-in is turned off.
- **Supplies page:** rewritten as a short "how a turn works" guide.

<img src="docs/ui-dialogue-opening/images/opening_5_forty_days.png" width="49%"> <img src="docs/ui-dialogue-opening/images/starting_supplies.png" width="49%">

## 2 · Clearer dialogue and choices

| Change | Example |
|---|---|
| Speaker name and role on their first line | "Nell · your daughter", "Joan · a neighbour" |
| A question before the choices | "Who should Pike take your message to?" |
| Choice labels say the action only, not the outcome | "Let him sleep and save your strength" |
| Locked choices say why, on the page | "You didn't ask the baker to keep work for you." |
| Results list what changed | "Margaret · Weariness +1", "Thomas's fever eased." |
| Zero changes are hidden | No more "Margaret +0 Weariness" |

<img src="docs/ui-dialogue-opening/images/choices_with_question.png" width="49%"> <img src="docs/ui-dialogue-opening/images/result_what_changed.png" width="49%">

**Wording examples**

| Before | After |
|---|---|
| If we go short, whom shall I ask? | And if we run short of food, who do we ask? |
| Ask for a parish follow-up | Ask the parish to check on us |
| How could they know which it was? | How do they know what killed them? |
| Caught and brought home empty-handed | He is caught and brought home with nothing |
| Turn complete | Five days pass |
| Historical basis · H01 | Sources: H01 (see Sources and Credits) |

<img src="docs/ui-dialogue-opening/images/locked_choice_reason.png" width="49%">

## 3 · Tidier, consistent UI

| Area | Change |
|---|---|
| Text styles | New shared styles: page sub-heading, speaker name, pop-up heading and sub-heading |
| Ledger left page | Date and food are a fixed header. The ration count replaces the food line instead of sitting above the date. |
| Rations page | The rules move to the right page. The left page keeps only the controls. The button now says what it does ("Serve 3 portions", "Serve no one this time"). |
| Pop-ups | Settings and Sources use the same padding, heading and equal-width buttons as the other pop-ups |
| Stacked pop-ups | A pop-up opened from another one (Pause → Confirm) replaces it on screen instead of overlapping |
| Cupboard | The panel fits its contents (no large empty area) |
| Ending page | Supplies left use the same icon rows as the rest of the game |
| Main menu | The door notice wraps as two even lines |

<img src="docs/ui-dialogue-opening/images/after_rations.png" width="49%"> <img src="docs/ui-dialogue-opening/images/confirm_single_panel.png" width="49%">
<img src="docs/ui-dialogue-opening/images/settings.png" width="49%"> <img src="docs/ui-dialogue-opening/images/cupboard.png" width="49%">

---

## How it was checked

| Check | Result |
|---|---|
| New test `tests/opening_and_dialogue.gd` | ✅ Passes: opening cards, Skip, Escape, speaker labels, questions, ration header, stacked pop-ups |
| Old UI test `tests/acceptance_ui.gd` | Runs to the end (it used to stop halfway). 2 checks fail on older game rules, not on these changes. |
| Visual check | Screenshots of every screen at 1280 × 720, and at 960 × 540 with Large text |
| Content check | `watch.json` passes the game's own content check |

**Already failing before this update (not caused by it):**
- `tests/acceptance.gd` and parts of `tests/refinement.gd` expect the rules from before the "death and endings" update.
- They belong to TODO item 6 ("Bring the report up to date").

**Screenshot tool for the team:**
```
godot --path . --script res://tests/ui_screenshots.gd -- out=<folder> size=1280x720 [large]
```
It walks every screen and saves one PNG per screen. It needs a real window, so leave out `--headless`.

## Files

| Kind | Files |
|---|---|
| New scene | `scenes/opening/opening.gd`, `scenes/opening/opening.tscn` |
| Game content | `data/watch.json` (dialogue, prompts, labels), `data/reflection.json` (one ending line) |
| UI | `scenes/ledger/*`, `scenes/house/modal_panel.gd`, `scenes/house/inspection_page.gd`, `scenes/settings/*`, `scenes/credits/*`, `scenes/main_menu/main_menu.tscn`, `scenes/intro/intro.gd`, `scenes/app/app_root.gd` |
| Theme | `assets/ui/ui01_forty_days_theme.tres` |
| Rules text | `game/run_state.gd` (clearer locked-choice reasons), `game/run_content.gd` (checks the new `prompt` field) |
| Tests and tools | `tests/opening_and_dialogue.gd` (new), `tests/ui_screenshots.gd` (new), `tests/acceptance_ui.gd` and `tests/refinement.gd` (updated labels and paths) |

<sub>The CUHK-Shenzhen logo is from cuhk.edu.cn. The GEC2110 badge is a plain text badge made for this README.</sub>
