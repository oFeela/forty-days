# Generation prompts and credits

Asset production used the built-in ImageGen tool on 23 November 2026. The supplied [gloomy concepts](../concept-art-gloomy/generation-prompts.md) and earlier outputs from this project served as visual references. [The manifest](README.md) maps the IDs below to runtime filenames. Review the finished clothing, period objects, architecture, contrast, and game import before release.

- The ImageGen artwork was cropped, registered, resampled to the native pixel grid, and alpha-cleaned. The six item glyphs and four flame frames were extracted to fixed-size atlas cells.
- BG03 turn tints and the darkened threshold seam were authored using simple art-grid shapes and room pixels. The open door was generated as an edit to the room plate and exported as a registered overlay.
- SFX01–07 and AMB01 are original synthesized audio. WAV exports use 16-bit PCM. AMB01 uses cyclic noise and was encoded with FFmpeg's Vorbis encoder.
- MUS01, Lamplight, is an original 6/8 score with synthesized soft piano, lute-like plucks, and quiet bowed tones. Note tails and room reflections wrap across the loop. The stereo export is Ogg Vorbis at 48 kHz.
- UI01, UI03, DOC01, and DOC02 use original Godot style resources. UI04 uses [Adobe Source Sans 3, version 3.052R](https://github.com/adobe-fonts/source-sans/releases/tag/3.052R) for dialogue and controls, and the [EB Garamond variable font](https://github.com/octaviopardo/EBGaramond12) for headings and title text. Both fonts are under the SIL Open Font License; local copies are in `ui/fonts/OFL.md` and `ui/fonts/OFL-EB-Garamond.txt`.

## BG01

Production art for the same original 1665 London plague game. Output ONE opaque full-bleed 16:9 clean gameplay background, only the empty Ward room, with crisp deliberately chunky 320×180 pixel art and the cold navy-black palette of the reference. This is a layered game background plate. Erase the three people together with their shadows, Nell’s stool, the book, all food and painted writing, and every UI element. Reconstruct the backdrop naturally. Keep the room composition recognizable, but space and scale stations precisely on the 320×180 grid: hearth x0–21, cupboard x21–69 y55–124, leaded window x175–212 y23–58, worktable x149–204 y110–149, wooden bed x216–268 y81–138, and far-right interior door x275–313 y46–146. Mattress top should be empty and visible at x220–264 y96–124; plain taut canvas and no pillow or blanket on the mattress, these are separate with the reclining person. Include bedside stool and bowl just below the mattress without occupying its top. The tabletop is a mostly clean plane around x156–194 y112–132, with mending cloth and shears close to its right side. Upper-middle cupboard shelf is EMPTY and clear around x30–60 y84–102, with a stoppered jug lower and unlit plain lamp elsewhere. Open floor for a small standing woman at x113 y76–131 and seated child at x73 y108–146. Hard dark shadows #11171D charcoal and slate with muted umber, narrow cold edge light, weak embers, straight-on view. Plank door shut with delicate seam, plain inside face and iron latch, no colored cross. No UI, letters, figures, books, bread, extra panels, or black bars. It must be the usable production art plate for the attached style reference.

## BG02

Generate one opaque 16:9 independent pixel-art background with no text from the TOP LEFT panel of the reference. This is a production background plate of the exact title exterior scene, not a grid. Original pre-Fire London 1665 dark narrow empty lane with distant chimneys and steep gables, final scale 320x180 nearest-neighbour: chunky slate-blue square pixel clusters, deep ink shadows, old damp lime plaster and timbers. On the right is a tall visibly locked plank street door with forged latch and muted rust red painted cross, leave undecorated space above cross for a notice. Faint warm lantern, wet cobbles. Preserve low-detail dark negative space across entire left half for future title and menu. Simple block shadows and quiet low color. No figures, letters, title, buttons, menus, framing, dome or modern props.

## UI07 · Balanced open ledger

Use case precise-object-edit. Regenerate this EXACT type of standalone blank paper ledger sprite for original gloomy cartoon pixel art game Forty Days (1665). Change the proportions to a balanced symmetrical two-leaf spread with the slim stitched spine in the exact geometric middle at x=50%, two equal usable page widths, equal page heights. Same muted warm beige matte rag paper close to #E8D5B0, dark russet-brown clothbound cover, square low-resolution pixel edges, restrained stitched binding, small step at outer corners. One front-facing flat, nearly rectangular object, no perspective tilt, ratio width:height 211:152, production export native 211x152. Use maximum paper surface and minimal framing, both leaves flat with a very calm even value and equal ample blank reading areas from top to bottom. No rules through text area. Entire book inside image at tight framing with tiny transparent edge outside its silhouette. True transparency around the book. No lettering, title, figures, UI, arrows, page curl, ribbons, seals, desk, floor, tabs, hard texture, or drop shadow. Preserve visual kinship with supplied source. Center the spine exactly in the output so the equal two leaf widths are obvious at a glance.

### Earlier draft

Isolate the original blank mending ledger backing from this mood reference as a new standalone game UI texture. Single object, genuine transparent background. The book is a flat straight-on unequal two-leaf account book in 1665, silhouette width to height precisely 211:152, with near-rectangular straight bounds, small restrained 1–3 pixel stepped imperfections, slim dark muted cloth-and-leather outer boards, a stitched vertical gutter EXACTLY 29 percent from the left. Narrow left leaf mostly clean warm pale beige with very faint ruling by margin only, wide right page large completely blank clean matte rag paper area for independent native text. Use an even pale #E8D5B0 across reading surfaces, low contrast edge wear, pixels consistent with 211×152 final. Remove every word, button, divider through text area, portrait, date or line of interface. No room, no ground shadow, no ribbon, no page curl. Tiny transparent breathing room around cloth edges, book nearly fills canvas.

## SPR01

Single isolated production game sprite for Forty Days, matching the supplied gloomy screenshot solely for the named person's design. True transparent alpha surround and blank space around every edge. Hand-placed chunky low-resolution cartoon pixel art, few flat shades with clean stair-step contours, dark ink outline, cold slate rim light to make the silhouette legible in dim blue-charcoal room; retain muted face/clothing local color; strongly readable at native sprite size. Original late 1665 working household, subtly enlarged head and tired expressiveness. Do not include any scene backdrop, interface, text, floor, cast shadow, border, other person, or decorative prop. No soft glowing alpha. Create ONLY Margaret, adult wife and mender at center of ref, standing FULL BODY including feet in same slight right-facing front three-quarter pose, worried eyes turned toward door on her right. Plain undyed linen coif, muted russet bodice, faded indigo skirt, old patched ivory apron. Her hands gather a little cloth at waist. 30x55 approximate sprite aspect (portrait 6:11). Fill height, compact silhouette. Head, elbows, skirt and shoes entirely visible.

## SPR02

Single isolated production game sprite for Forty Days, matching the supplied gloomy screenshot solely for the named person's design. True transparent alpha surround and blank space around every edge. Hand-placed chunky low-resolution cartoon pixel art, few flat shades with clean stair-step contours, dark ink outline, cold slate rim light to make the silhouette legible in dim blue-charcoal room; retain muted face/clothing local color; strongly readable at native sprite size. Original late 1665 working household, subtly enlarged head and tired expressiveness. Do not include any scene backdrop, interface, text, floor, cast shadow, border, other person, or decorative prop. No soft glowing alpha. Create ONLY Thomas's reclining cutout, no bed. Wide horizontal 44:28 silhouette. Tired dark-haired bearded man in plain cream linen shirt with his head on a small linen pillow at right, blanket over chest-to-legs stretching down and left, subdued wool brown/grey. Same position as on reference right. Include entire bunched blanket with flat continuous underside so sprite sits on an independent mattress. Right elbow at bed level. Omit bed, mattress, bowl, and distant background. Avoid upright pose.

## SPR03

Single isolated production game sprite for Forty Days, matching the supplied gloomy screenshot solely for the named person's design. True transparent alpha surround and blank space around every edge. Hand-placed chunky low-resolution cartoon pixel art, few flat shades with clean stair-step contours, dark ink outline, cold slate rim light to make the silhouette legible in dim blue-charcoal room; retain muted face/clothing local color; strongly readable at native sprite size. Original late 1665 working household, subtly enlarged head and tired expressiveness. Do not include any scene backdrop, interface, text, floor, cast shadow, border, other person, or decorative prop. No soft glowing alpha. Create ONLY Nell, the young daughter from left of reference, seated on a simple narrow dark oak stool with legs visible. 26:38 silhouette. Olive dress, washed linen coif, patched apron, both feet low, hands holding folded scrap on her lap. Worried alert gaze to her right. Include just figure and stool. Slight front three-quarter view, full stool and both feet inside frame.

## SPR04

Edit this exact transparent 44:28 Thomas sprite for recovery. The dark-haired man is now quietly propped a little higher, less fearful, having survived the first fever. Preserve 44:28 horizontal game cutout, bottom baseline and blanket footprint, right-side pillow and person likeness, same dull cold rim light, clothes and colors. Raise the shoulders subtly without adding a new bed. Keep original perspective. Transparent alpha all around and no ground shadow or objects. Chunky low-resolution clean pixel contours.

## POR04

The ONLY output is a 1:1 square portrait asset of watchman Elias Pike, the felt-hatted bearded middle-aged man in the small inset in the reference ledger. Head and shoulders, slate-brown plain wool coat, battered brimmed felt hat, short cropped beard, tired serious gaze, clean profile three quarters. Low-resolution 32×32 cartoon pixel art for a game with strong large clusters, clean dark edges, thin cool window rim light and muted warm face. Opaque nearly flat smokey blue-charcoal plaster behind him. Centered with 12 percent safe space. No lettering, border or other features.

## POR05

The ONLY output is a 1:1 square portrait asset of Joan Bell, 38, the working laundress in the TOP RIGHT small dialogue portrait in the reference. Head and shoulders, faded ochre shawl and plain softly lit linen cap, hesitant expression, simple working dress. 1665. Low-resolution 32×32 cartoon pixel art for a game with strong clusters, clear dark edges, thin cool rim light and muted flesh. Opaque nearly flat smokey blue-charcoal plaster background. Centered, with 12 percent safe margin. No lettering, border or other subjects.

## UI06

Isolate and reproduce as a standalone real-alpha game sprite the small CLOSED plain mending ledger on the table in this scene. One compact worn dark russet-brown cloth-and-leather account book, seen in the same shallow overhead view, horizontal 32:20 art footprint, plain stitch binding at left, visible warm dull pages at front edge, cold slate light. Crisp coarse pixel art suitable for final 32×20. Only closed ledger, no table, no shears, no wood, no ground shadow, text, ribbon or other items. Tight with breathing space and all corners visible.

## POR01

Square 1:1 head and shoulders ONLY of Margaret, exact likeness and linen coif/russet bodice of reference, holds worried direct gaze right. 32×32 game portrait artwork, chunky pure pixel clusters, slate night rim light, muted skin warm against cool shadows, opaque dark smoked-plaster background solid midtone #252b34, no framing/text, head fully inside at 12% margin and fills upper two thirds.

## POR02

Square 1:1 head and shoulders portrait ONLY of this Thomas, exact likeness, dark short hair and stubble, plain linen shirt, subtle pillow just visible, worried and tired gaze. 32×32 game portrait artwork, chunky pure pixel clusters, slate night rim light, muted skin warm against cool shadows, opaque dark smoked-plaster backdrop #252b34, no framing or text, head fully inside at 12% margin.

## POR03

Square 1:1 head and shoulders ONLY of Nell, exact likeness of watchful young girl from target sprite. Patched faded olive wool and linen cap, eyes glancing up and right, quiet expression. Low resolution 32×32 game portrait artwork, chunky pure pixel clusters, slate night rim light, muted skin warm against cool shadows, opaque dark smoked-plaster backdrop #252b34, no framing/text, full head inside 12% safe margin.

## UI08_FULL

Make a single 30:18 pixel art game cutout of a modest group of wrapped coarse brown bread portions beside a small dull canvas sack. The food is for the almost empty wooden cupboard inside a London home in autumn 1665, use the attached game room only for style. A little worn cream linen wrapping on one loaf. Soft muted linen and cool slate shadows, few colors, coarse pixel clusters and original sprite silhouette, no glow. Single object cluster all visible, horizontal flat contact edge suitable for alignment on a shelf. True alpha transparency. No shelf, nothing in background, no writing, no labels or border.

## BG03_RELEASE

Edit only the far-right door and floor in front of it on this exact 16:9 production pixel art plate. Lock original camera, proportions, every other asset and pixel. The interior plank door is now cracked open about one quarter after quarantine; its inner face still plain with same latch. A narrow, pale old-straw dawn band enters and falls across the right-side boards toward the lower-left, sharply stepped on the pixel grid. The room is still cool and poor; brightness is restrained to the doorway and floor. Keep the frame and hardware registered to original door edges. No people, captions, words, objects, decorations, cross, or other changes.

## SPR05

Same original 1665 London character Thomas, same likeness and clean coarse pixel art of supplied individual. SINGLE full body pose top of head to shoes, standing cautiously upright facing slightly left, in his plain linen shirt from reference, desaturated brown knee breeches, old stockings, plain shoes and no hat. Feet flat, one arm bent subtly toward latch height as he stands at cleared threshold. Grey cool shadow with pin-thin pale straw dawn highlight, muted clothes. Intended 30×55 sprite. Real alpha everywhere around. Isolated person, no door, objects, blanket, text, floor, or cast shadow.

## UI05

Single original recognizable game executable app icon for Forty Days, use reference's marked EXTERIOR door in upper left panel only for style. Clean head-on timber house door in 1665 with matte old plum brown panels, muted rust-red plague cross centered, pale cool ivory-grey stepped outer frame silhouette and small iron latch. Flat chunky pixel art targeted to 64×64 and legible at 16×16. Near-square centered art with a little margin, actual alpha beyond the exterior shape. No text, perspective, building, rounded rectangle background, shadow, or embellishment.

## UI02

One HORIZONTAL strip of EXACTLY six minimalist monochrome warm-cream pixel glyph silhouettes, one in each of six identical square cells equally spaced. Transparent overall. This is a 48×8 game sprite strip designed on an exact grid of 6 cells × 8×8 coarsely drawn pixels. Left to right: 1 bread portion torn from small round loaf with two diagonal scoring holes, 2 round coin, 3 small oil lamp bowl with flame and little loop handle, 4 narrow stoppered vinegar bottle, 5 folded wool blanket with two layer edges, 6 small sewing kit with a spool and diagonal needle. Silhouette and cutouts only. No shades, words, borders, texture or backgrounds.

## UI08_LOW

Edit this exact side-on shelf sprite to a scarce state with ONLY the leftmost couple of items: one tiny leftover wrapped bread portion (roughly half the small loaf) and the same original sack folded down low and partly collapsed. Remove all other food. Keep the foreground cutout confined to the left to middle of the former group, and preserve matching straight contact baseline, cold color, shading, transparency, no ground or text. Low-res hand-placed pixel clusters, intended to occupy 19 pixels across in the same 30×18 sprite cell.

## AN01

Isolate the idea of ONLY the tiny low ember flame seen far left in this game background and produce one 4-frame true-alpha sprite sheet. Four equal cells side by side, one small isolated flame per cell (no other objects, no text or grid marks). Exactly the same base location in each, its base should occupy only the middle five pixels, and squat flame maximum 7 pixels tall out of a 16×16 cell. Each cell can have a few underlying dark red ember pixels. From left: short, leans slightly left, slightly taller, leans slightly right. Flat chunky rusty copper and tiny dull old ochre core, few colors. Strict low resolution pixel clusters. No shadows, fireplace, logs, flare, sparks or smoothing.
