# Forty Days · Gloomy gameplay assets

The files in this folder are runtime assets for manual assembly in Godot. The [game specification](../GAME_DESIGN_AND_DEVELOPMENT_SPEC.md) supplies dialogue, dates, stock values, and game rules. Make all player-facing text with native Godot controls.

## Godot setup

- Use a 1280 × 720 logical canvas. Place the 320 × 180 room art at the origin and scale its parent by 4. A 960 × 540 layout uses scale 3. Set the art parent’s **Texture Filter** to **Nearest** and use lossless texture import with mipmaps off.
- Put text, controls, pointer focus, and accessibility settings in a separate full-resolution Control layer. Assign [the theme](ui/ui01_forty_days_theme.tres) to the root Control. Use a 44 × 44 logical-pixel minimum for interactive controls.
- Use top-left positions for the table below. With `Sprite2D` or `AnimatedSprite2D`, set **Centered** off. If the parent is scaled, enter the coordinates in the **Art grid** column directly.

### Room layers and anchors

Stack `BG01`, the optional doorway patch, pantry and closed ledger, figures, the optional flame, and the current turn overlay in that order. Keep the ledger panel and other controls above the world.

| File | Native size | Art grid (x, y) | Logical (x, y) | Use |
|---|---:|---:|---:|---|
| [BG01 · Ward household](backgrounds/bg01_ward_household.png) | 320 × 180 | (0, 0) | (0, 0) | One opaque plate with furniture, shears, cloth, jug, bed, bowl, unlit lamp, and weak hearth |
| [UI08 · Pantry full](ui/ui08_pantry_full.png) or [low](ui/ui08_pantry_low.png) | 30 × 18 | (41, 82) | (164, 328) | Full at 6+ food, low at 1–5, hide both at zero |
| [UI06 · Closed ledger](ui/ui06_ledger_closed.png) | 32 × 20 | (145, 115) | (580, 460) | Place on tabletop and give it its own click target |
| [SPR01 · Margaret](characters/spr01_margaret_standing.png) | 30 × 55 | (106, 99) | (424, 396) | Standing by the worktable |
| [SPR02 · Thomas reclining](characters/spr02_thomas_reclining.png) or [SPR04 · Propped](characters/spr04_thomas_propped.png) | 44 × 28 | (213, 94) | (852, 376) | Same attachment point. Hide both when he is away or deceased. Keep the bed and bowl visible. |
| [SPR03 · Nell](characters/spr03_nell_seated.png) | 26 × 38 | (74, 114) | (296, 456) | Stool included |
| [SPR05 · Thomas at threshold](characters/spr05_thomas_threshold.png) | 30 × 55 | (268, 100) | (1072, 400) | Optional standing pose for *Enough to Begin*. Hide the bed sprite. |
| [AN01 · Hearth atlas](lighting/an01_hearth_flame.png) | 64 × 16 | (6, 130) | (24, 520) | Four 16 × 16 cells, left to right. Assign [SpriteFrames](lighting/an01_hearth_frames.tres) and play `low_flame` at 6 fps. |
| [BG03 · Lighting](lighting/) | 320 × 180 each | (0, 0) | (0, 0) | Eight optional turn textures `bg03_t01_*` through `bg03_t08_*`. Crossfade for 180 ms or swap immediately with Reduce Motion. |

The production plate’s furniture and floor sit slightly differently from the spec’s draft coordinates. Use the anchors above and these click regions as starting values for this plate. Rectangles are logical `(x, y, width, height)`.

| Station | Suggested click region |
|---|---:|
| Cupboard | (120, 220, 200, 392) |
| Window | (688, 116, 232, 196) |
| Bed | (788, 352, 280, 208) |
| Door | (1068, 184, 208, 412) |
| Ledger on the worktable | (580, 460, 128, 80) |

Keep person hotspots above overlapping station hotspots. Give Thomas a separate status/control near the bed when his sprite is hidden.

For END01–03, show [the open doorway patch](lighting/bg03_release_door.png) over the base and skip the late-turn tint so the dawn stays visible. For END04–05, use [the dark seam patch](lighting/bg03_clearance_held.png) and the T08 tint. These patches register to the same room origin.

## Menu, ledger, and interface

| Asset | Files and setup |
|---|---|
| BG02 | [Marked door](backgrounds/bg02_marked_door.png), 320 × 180 opaque. Put title and menu controls over the dark left side. The exterior mark is baked into the door. |
| POR01–05 | [Portraits](portraits/), 32 × 32 opaque. Margaret, Thomas, Nell, Pike, Joan. Use 128 × 128 at 4×, and provide names as labels. |
| UI01, UI03 | [Native theme](ui/ui01_forty_days_theme.tres) with dark panels and buttons, `PaperButton`, `PaperLabel`, `LedgerHeading`, `StationLabel`, `NextBadge`, `NeedsHelpBadge`, and `RationCheck` type variations. Use `CheckBox` with `RationCheck` for the ration selection. |
| UI02 | [Stock icons](ui/icons/), six separate 8 × 8 alpha PNGs. The 48 × 8 strip has 8 × 8 cells in this order: food, coin, lamp oil, vinegar, wool blanket, mending kit. Use a darker modulate for cream icons on paper. |
| UI04 | Adobe Source Sans 3 [Regular and Semibold](ui/fonts/) for dialogue and controls, plus EB Garamond [variable font and variations](ui/fonts/) for headings and title text. Both are under the SIL Open Font License ([Source Sans 3](ui/fonts/OFL.md), [EB Garamond](ui/fonts/OFL-EB-Garamond.txt)). Use 22 px body, 34 px headings, and 18 px station labels at 1280 × 720. The Large Text option can override body/buttons to 27 px and captions to 22 px. |
| UI05 | [Door icon PNG](ui/ui05_door.png), 64 × 64. The [ICO](ui/ui05_door.ico) includes 16, 24, 32, 48, and 64 px versions for Windows export. |
| UI07 | [Blank open ledger](ui/ui07_ledger_open.png), 211 × 152 transparent. Draw at logical `(48, 80, 844, 608)` with the stitch seam centered. Put the account leaf at x72–452 and the narrative leaf at x490–864. Keep buttons and scroll regions native. |
| DOC01, DOC02 | Apply the `DocumentPanel` or `NoticePanel` theme variation to a `PanelContainer`. Add typed figures, attribution, and notice text with `PaperLabel`. |

## Audio

Run cues on the **Effects** bus. Trigger them once and make captions independent of playback. WAVs are mono 48 kHz, signed 16-bit PCM. The two Ogg Vorbis files are stereo 48 kHz loops.

| Asset | Duration | Placement |
|---|---:|---|
| [SFX01 · Key turn](audio/effects/sfx01_key_turn.wav) | 1.08 s | E01 and E08 |
| [SFX02 · Two knocks](audio/effects/sfx02_two_knocks.wav) | 1.10 s | E03 and X06 |
| [SFX03 · Blanket shift](audio/effects/sfx03_blanket_shift.wav) | 0.96 s | E02 and E06 |
| [SFX04 · Passing cart](audio/effects/sfx04_passing_cart.wav) | 2.72 s | E05 |
| [SFX05 · Paper shift](audio/effects/sfx05_paper_shift.wav) | 0.82 s | First ledger opening per turn, including the E07 reading cue |
| [SFX06 · Door bolt](audio/effects/sfx06_door_bolt.wav) | 1.27 s | END01–03 |
| [SFX07 · Distant bell](audio/effects/sfx07_distant_bell.wav) | 3.27 s | T07 entry, optional |
| [SFX08 · Door touch](audio/effects/sfx08_door_touch.wav) | 0.39 s | First door interaction per turn when the Effects player is free |
| [SFX09 · Turn passage](audio/effects/sfx09_turn_passage.wav) | 0.72 s | Advancing the watch by five days |
| [AMB01 · Timber and wind](audio/amb01_timber_wind.ogg) | 30 s | Loop on Ambience in the house |
| [MUS01 · Lamplight](audio/mus01_lamplight.ogg) | 51.4 s | Continuous music from the main menu through the watch, mixed lower in the house |

The cues use synthesized Foley. Visual textures use the original project’s gloomy ImageGen concepts as references, with manual export at the native pixel grid. Turn tints and the closing seam patch are authored overlays. See [generation prompts and credits](generation-prompts.md).
