# Hand Atelier

Open [Hand Atelier](http://127.0.0.1:8731/) at your usual browser address. If needed, [build and serve it](#build) from the project root. Use **Grid** to compare 22 clips, **Flipbook** to step through a gesture and **Game** to see both wrists in 20 playable sequences. **G** toggles jewelry, **R** cycles robes and bare arms, and **V** toggles Retro. To check the same gestures in combat, open [the playable Atelier](../../docs/hand-atelier.md).

## Fit both hands

Open [Drawings → Gear on Rest](http://127.0.0.1:8731/#gear/rest-left). Both hands stay visible. Choose **Left** or **Right** under **Editing**, or drag a visible piece on either hand to adjust it there. The hand where you start a drag keeps the edit. The wheel and **− / +** zoom from 10% to 800%. Click the percentage to fit both hands at 100%. Hold **Space** and drag to pan. Zoom out to reach cloth beyond the crop.

Press **1–5** for index, middle, thumb, cuff or robe. Open **Collection** to browse the 299 designs. Filter by **Bases**, **Legendary** or **New**, or search by name, parent or level. **New** includes two batches of ten robes. Choose **Gothic** or type **gothic** in the collection search to isolate the newest ten. Try [Gargoyle of the Belfry](http://127.0.0.1:8731/?robe=vest136#gear/rest-left) through The Pale Gate (`vest136`–`vest145`) for the latest ten. Levels and parent bases describe visual progression.

| Slot | Bases | Legendary | Included in New |
| --- | ---: | ---: | ---: |
| [Rings](../../lab/ring/art/README.md) | 40 | 40 | 30 |
| [Cuffs](../../lab/ring/art/README.md) | 40 | 25 | 15 |
| [Robes](../../lab/robes/wide/README.md) | 124 | 30 | 20 |

Ritual textiles with small dark iron details use the former Mail slots (`vest82`–`vest90`). Check the wrist without a cuff before adjusting Roll. [Front seams](robe-seams.js) clip the hollow behind the wrist in both the collection and the fitted view.

### Custom colors and palettes

In **Drawings → Gear**, choose a base robe, ring or cuff. Click the color field or type six HEX digits and press Enter. **Metal** and **Stone** apply separately where available. Named jewelry presets still work. Legendary palettes stay fixed.

Use **Palette → New**, give it a name and choose **Save**. Use **+ Add color** to store the current swatch and click a swatch to apply it to the active channel. **Remove** forgets a swatch. **Rename** and **Delete** manage the collection. Deleting a palette leaves equipped colors intact.

The same browser address saves the outfit automatically. **Export JSON** includes an ordered `equipment.palettes` list of `{name, colors}` entries with six-digit HEX strings. Confirming an import replaces matching palette names, ignoring case, and keeps other local palettes. Older reviews without palettes leave the library intact. The game export carries the library in `palette.palettes` for future use and bakes applied colors into the artwork. Dye consumables are still a design proposal.

Select a metal and, where available, a stone tint for base jewelry. Base robes remember their own dye. **Base paint** shows the native model and remembers the last custom swatch. **Reset dye** clears the tint for this model alone. **Multiply** darkens cloth from its tonal values and **Painted** preserves highlights and deep folds. **All poses** adjusts the same model on every hand and slot. **This pose** applies an extra offset to one drawing and slot. Position and angles add, scales multiply. Dragging edits the local fit. **Copy fit** copies a local adjustment across poses on that side. **Reset fit** clears only the selected scope.

## Legendary effects

Each of the 95 legendary designs has a fixed palette and its own motion. Select the piece in Gear and use the **Legendary** menu. This choice follows the design across both hands, every pose and every slot, regardless of fit scope.

| Menu | Saved value | Result |
| --- | --- | --- |
| Original | `original` | Static painting |
| Animated | `motion` | Moving details |
| +Glow | `glow` | Same action with added light |

Use **Robe glow** in +Glow to adjust only the selected legendary robe. It starts at 45%. Zero keeps the motion. The browser remembers the setting locally and includes it in `equipment.robeGlow` on export. A game-side override takes priority after baking. See [Robe effects](../../docs/robe-effects.md) for all 30 designs and the live fluid preview.

**Pause** freezes the 93 short effects together for fitting. **Play** resumes them. [The Adder’s Vigil](http://127.0.0.1:8731/?robe=vest119#gear/rest-left) and [Ossuary](http://127.0.0.1:8731/?robe=ossuary#gear/ward_seal-left) use their own longer tracks. The same three modes apply to these two. Use **Pause eyes** or **Pause skulls** independently. Reduced motion starts playback paused. Pausing affects the preview only.

[The sampler](relics.js) renders 24 cels per loop for each short effect. The right side starts three eighths of a cycle ahead. Check the [jewelry effects](../../docs/jewelry-effects.md) at the finger edges and the [robe effects](../../docs/robe-effects.md) beneath a bracelet. Use Original to compare the painted silhouette, then enable animation and check the same pose with Retro.

The browser saves explicit choices under `equipment.relicModes` in **Export JSON**. [Bake this file](../../docs/hand-atelier.md#editing) to transfer them into Godot. In the dungeon, **J** cycles temporary effect overrides. Return to **Per item** to see the baked choices.

## Gesture checks

Open Ward [Left](http://127.0.0.1:8731/#flip/ward-left) or [Right](http://127.0.0.1:8731/#flip/ward-right). Select **Ward** for contact at frame 10. Compare **Hold** at 14 and **Lower** at 44 to check the loop. Advance through **46–52** to inspect the index during the wrist snap and **53** for the return to Rest. The hook and thumb continue to move.

Snap is retired. Grid, Flipbook, Game, Drawings, Mirror and propagation exclude its two clips and four drawings. The package retains all 24 clips and 30 drawing IDs to preserve prior fittings and JSON imports. The 26 active drawings remain editable.

Open Invocation [Left](http://127.0.0.1:8731/#flip/invocation-left) or [Right](http://127.0.0.1:8731/#flip/invocation-right) after Undertow in the grid. Step through frames 1–8 and 45–50 with the arrow keys to inspect the roll from Rest through Turn Edge into Turn Palm and back. In each 55-frame clip, use **Dip** to check the open hand lowering, **Invoke** for the start of the lift at frame 17, and **Spread** for the high point at frame 27. The [finger tracks](../../lab/hand_library/README.md#invocation) open four fingers during frames 22–39. Check the thumb and cuff at 24–25 and 33–34. They keep the same Turn Palm painting throughout the lift.

Try **Single charged cast** after the quick casts in the grid, or open [Left](http://127.0.0.1:8731/#flip/single-left) or [Right](http://127.0.0.1:8731/#flip/single-right) directly. Each 2.42 s clip has 76 frames. Select **Release** to jump to frame 62 and check the thrust. Both [tracks](../../lab/hand_library/README.md#single-charged-cast) reuse the current drawings and gear.

Open [Undertow Left](http://127.0.0.1:8731/#flip/undertow-left) or [Right](http://127.0.0.1:8731/#flip/undertow-right). Inspect the turn through Grasp Reach and Turn Edge into Turn Palm. Hold keeps the painting rigid. Compare the projected thumb, heel and nail line with the [calibrated reach](../../lab/hand_library/README.md#undertow-revision), then check the cuff through Crush and the return. Playback starts automatically unless the browser requests reduced motion.

## Game preview

Open [Game](http://127.0.0.1:8731/#game/idle-both) for 20 gameplay clips. Both wrists move even when only one casts. Left and Right identify the casting hand. Use Space to play, arrows to step or select another clip, and F for fullscreen. **Drawing** pauses at the visible frame. In **Drawings** the small player lists animations using the selected painting. Expand it with **Game** to keep the same frame and equipment. Collapse the preview to stop its work while editing.

Play the dungeon with F5 or the Play shortcut. **R → Hand position** saves height, inward angle and spacing to [data/tuning/TUN_Game.json](../../data/tuning/TUN_Game.json). With the server running, the small and large Game previews poll `/preview.json` about once a second. **Godot** means live settings. **Sync with Godot** forces a refresh. Check Expressive idle to see the full change. A casting hand eases out of the offset to reach its spell anchor. The large editing canvas keeps its native drawing coordinates.

**Load TUN_Game.json** uses a private file snapshot until the next sync or reload. If the server is offline, the packaged page retains its last available settings. A local HTML tab can read the same seven preview fields from the loopback server where browser policy allows. Browser storage remains separate for file tabs, localhost and 127.0.0.1. Use one address and export before switching. The preview has no write access to Godot.

The paired renderer uses the in-game wrist samples, a 1920 × 1080 entrance capture, ambient hand shading and the saved Retro pass. The dungeon is a still. Check dynamic lights, FOV changes, camera shake, other aspect ratios, moving targets, spell effects and HUD in Godot. Browser rasterization and atlas downsampling can change individual pixels.

## Propagate ring positions

In **Drawings → Gear**, adjust an index, middle or thumb ring, then click **Propagate** on that hand. **All rings · All poses** fills available placements for all 80 models across the 13 active poses on that finger. **This ring · All poses** limits the batch to the selected model. **All rings · This pose** applies the fit to other models in the current drawing.

The selector changes the preview only. Compare the source with a destination using **Ring detail**, or clear it for the full hand. Read the total on **Apply** before committing. The source ring, other fingers, opposite hand and equipped designs stay unchanged. An occluded slot is skipped. Existing placements, slots with earlier feedback, shared corrections and traced axes are protected by default. Overwriting them requires a separate confirmation.

**Undo propagation** or **Ctrl+Z** in Gear reverts the entire batch except subsequent manual fits. Propagate and Mirror share one chronological history of 12 batches at this address. An exported review contains the individual placements, so each model can still be fine-tuned separately.

## Mirror positions

In **Drawings → Gear**, open **Mirror to right** or **Mirror to left** on the hand you have adjusted. Compare the original with the proposed result. **This piece** transfers the active design on that finger or wrist. **Entire pose** considers the three rings, cuff and current robe. **All poses** checks that model on the same finger or wrist across the 15 paired drawings. Select any row to inspect that pose before committing.

The preview shows the source models on both hands. The actual loadout stays unchanged. Equip the same design on the other hand to see its fit there. **Apply mirror** only saves placement corrections. Colors, effect modes, axes, shared fits and layer rules stay separate. Occluded slots, unchanged positions and drawings with no source edit are skipped.

Saved placements, shared fits, traced axes and reviewed items on the destination are protected by default. **Overwrite** requires explicit confirmation and resets on opening or changing scope. A replacement stores a local correction for this model only. When Mirror is the most recent batch, **Undo mirror** or **Ctrl+Z** in Gear restores it and keeps subsequent manual edits. The last 12 groups survive reload at the same browser address. This history stays out of review exports and clears on successful import. In Drawing, Ctrl+Z still undoes axis traces.

## Copy and layer gear

Under **Drawings → Gear**, choose **This pose** or **All poses**, then **Copy position**. Pick a different model of the same type and use **Paste position** as often as needed. The clipboard lasts for this tab. The local scope preserves the combined adjustment by compensating for the destination model's shared fit. All poses transfers the shared adjustment and leaves local corrections in place. Effect modes and colors stay with their own models. **Copy fit** remains available for copying one local correction across poses.

With a robe equipped, open **Cuff** or **Robe** in Gear. Pick **This pose** for the current drawing on this hand or **All poses** for both hands. The first row names the cuff and robe. **+1 Above** puts this bracelet over the sleeve and **−1 Below** tucks it under. **Auto** clears only this pair in the selected scope. The status shows the effective order and which rule wins. Use **Robe default** for bracelets without an exception. **Reset** on that row clears only the robe rule in that scope. Copying a robe carries its default and leaves pair exceptions untouched.

The order of precedence is pair on this drawing, pair across all poses, robe on this drawing, robe across all poses, then Above. A model change selects its own rules. A color change keeps the same model. **Export JSON** includes only the populated maps. Shared `modelCuffPairs` and per-drawing `cuffPairs` use `robeId@cuffId`. Previous `modelCuffLayers` and `cuffLayers` keep their meaning. Keep one editing tab open per address. Reload older tabs before editing to avoid overwriting newer adjustments.

## Retro preview

[Open Undertow Left with the game profile](http://127.0.0.1:8731/?preview=game#flip/undertow-left) for a one-time 16:9 comparison. The link leaves the last saved Atelier settings intact until you change a control.

Retro starts off on the first visit. Press **V** or select **Retro** in Grid, Drawings, Flipbook or Fullscreen. Open **Retro settings** beside the toggle to adjust **Pixel size**, **Color levels** and **Dithering**. [Godot's controls](../../game/ui/hud/UI_Settings.tscn) define the slider ranges and the **Fine**, **Classic** and **Coarse** presets. **Defaults** restores the [material values](../../game/ui/display/MAT_Retro.tres). Adjusting a value enables the preview.

In Flipbook or Fullscreen, select **Dungeon · 16:9** in the panel to see the hands over a still of the dungeon entrance. Choose **1920 × 1080** or **1280 × 720**. The filter runs at that resolution before zoom and pan. Without the optional capture, **Game view · 16:9** uses a plain background.

**Game settings** reloads only `video.pixels`, `video.levels` and `video.dither` through the local server's `/retro.json`. The server and offline packager read the Godot editor's [data/tuning/TUN_Game.json](../../data/tuning/TUN_Game.json) in this checkout. The separate `HollowChoir_HandAxes` server reads `../HollowChoir_Godot/data/tuning/TUN_Game.json`. After updating a standalone copy, restart the server on the same host and port to reload the module. Check `/preview.json` against the editor profile. Both use `TUN_Game.json.bak` only if the main file is missing and never read player saves. Opening the HTML directly or through an older server uses the build snapshot. In that case **Load TUN_Game.json** reads a newer file locally. If no profile exists the button leaves the current controls alone. Missing fields use the material defaults. Preview changes stay in this browser's `localStorage`, separate from review JSON and game settings.

The WebGL2 preview derives from [the game shader](../../game/ui/display/SHD_Retro.gdshader). It omits the reticle, damage effects and dynamic lighting on the hands. The software fallback approximates mip level 2. See [Retro checks](../../docs/verification.md#atelier-retro-preview) for the renderer comparison.

## Finger overlaps

The [painted rig](../../lab/hand_library/painted_rig/README.md) provides 15 transparent left hands at 1254 × 1254. [Orientation](pose-source.js) reflects each right hand once and shifts the mint light to violet. The paintings supply internal lines and shadow. [Shadow ink](shadow-ink.js) traces the shaded outline and finger gaps of the 28 non-Idle drawings, protecting both colored rims. Leave the old `ink-*.json` paths in the archive. They follow different silhouettes.

Compare Rest → Grasp Reach → Turn Edge → Turn Palm at play size. [Registration and joints](painting.js) control both hands. The two sides retain their own [fits](pose-fits.json) and wrist timing. The package records an `inkRevision` from the source hashes, orientation code and contour pass.

## Build

Run from the project root with Godot 4.8 and Node.js. On a fresh checkout import once with `godot --headless --path . --import`. To include the optional [entrance still](dungeon.gd), run this Forward+ capture before packaging. It writes `proof/hand_axes/retro/dungeon.png`.

```sh
godot --path . --rendering-method forward_plus --fixed-fps 60 --audio-driver Dummy --script res://tools/hand_axes/dungeon.gd -- --test-no-mouse-capture
```

Run both Godot samplers when data is missing or motion changes. Run the Node.js command after any viewer, artwork, effect or settings change.

```sh
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tools/hand_axes/animation_export.gd -- --test-no-mouse-capture
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tools/hand_axes/game_preview.gd -- --test-no-mouse-capture
node tools/hand_axes/atelier.mjs
```

The [Godot exporter](animation_export.gd) records 1,722 samples in `proof/hand_axes/clips.json`. Undertow uses independent [left](../../lab/hand_library/corrections/undertow_left.tres) and [right](../../lab/hand_library/corrections/undertow_right.tres) tracks for absolute wrist position, rotation, uniform scale and pose. Each hand keeps the same Turn Palm drawing from 0.150 s until Palm Closing at 1.759 s. Only the wrist moves during Hold. Palm Closed lands at Crush, 1.820 s.

The [packager](atelier.mjs) validates the [15 painted sources](../../lab/hand_library/painted_rig/poses.json), 30 drawings and 120 anchors and writes `proof/hand_axes/Atelier.html`. The [paired sampler](game_preview.gd) reads the playable motion snapshot. For studies outside the Play shortlist it looks up the stable spell ID in [ability resources](../../data/abilities/). Keep IDs stable when renaming an ability. After a motion change, [refresh that snapshot](../../docs/hand-atelier.md#editing), then run the paired sampler and Node.js command again so Game uses the new tracks. The [Blender check](../../lab/hand_library/painted_rig/README.md#check-the-project-copy) verifies the authoring files separately.

For a stable local address, run `node tools/hand_axes/serve.mjs` and open [Hand Atelier](http://127.0.0.1:8731/). Keep [game-video.mjs](game-video.mjs) beside [serve.mjs](serve.mjs) for the read-only settings endpoint. To include the original tracing archive at `#legacy`, [build HandAxes](../../docs/verification.md#annotating-hands) before running `atelier.mjs`.

## Review

* **Grid** filters clips by hand. Use Pause all and the speed selector to compare silhouettes.
* **Flipbook** opens a clip. Press **Space** to play or pause, **← / →** to step, **↑ / ↓** to change clips and **F** for fullscreen. Jump to a phase using the marker menu. **Wrists** shows cuffs outside the usual camera crop. Select **16:9** for game framing. Open the source drawing beneath the player to check a fit.
* **Drawings → Drawing** (`#drawings`) shows both hands. Trace a finger from the base knuckle to the first bend to replace its default ring axis. **Occluded** hides that ring in this pose. **Clear** restores the default axis. **Ctrl+Z** undoes a trace. Use ↑ / ↓ for the previous or next pose on the same side.
* **Drawings → Gear** (`#gear`, or [Turn Palm](http://127.0.0.1:8731/#gear/turn_palm-right) for the Undertow hold) edits each piece separately. **Show six gems & both cuffs** restores the Domani rings and both cuffs while retaining fit edits. **Across** and **Down** adjust `dx` and `dy` in native pixels. **Angle**, **Roll** and **Tilt** use degrees. **Size** adjusts the scale. Hiding a jewelry slot affects every pose on that hand. Choose a clip under **Used in** to check the fit in motion.
* **5 · Robe** selects a sleeve. Drag the cloth. Use **Angle** to rotate the entire cut on screen, **Size** for uniform scale and **Roll** to turn the painting around the forearm. **Width** scales across the wrist and **Length** along the arm, even after rotation. Both range from 60% to 150% per scope. The factors multiply with Size and across scopes. Set them to 100% in both scopes for the original proportions. Positive roll moves detail towards the thumb on either hand. Each scope allows ±45°, combined up to ±60°. The 2D preview preserves the edge and has no hidden reverse side. Fit each cut independently for each drawing. The cuff stays fixed. Switch back to **4 · Cuff** to adjust the bracelet against the hem. A sleeve uses the original wrist axis as its starting point. Check the palm, closed fist and the transition through Turn Edge. **R** and **G** work in animation playback too.
* [The Adder’s Vigil](http://127.0.0.1:8731/?robe=vest119#gear/rest-left) has nine eyes per sleeve. In Robe, use **Pause eyes** or **Animate eyes** when checking the fit. The control affects this session only. A reduced-motion browser starts with the eyes paused. The drawing and the large player can show movement while the gesture is still. The grid respects Pause all. The filmstrip and collection use still previews. Toggle **G** to check the eyelids beneath the bracelet, then **V** to judge pupil visibility at game resolution.

* [Ossuary](http://127.0.0.1:8731/?robe=ossuary#gear/ward_seal-left) opens the jaw on the large skull. Cold light travels between the six pairs of sockets on each sleeve. To try a narrower skull, set Width to 86%, Length to 114% and Roll to +30° on a neutral fit. Use **Pause skulls** or **Animate skulls** in Robe. Reduced motion starts paused. A bracelet can cover the mouth. Press **G** to hide jewelry temporarily and **V** to check Retro. The sleeve motion continues in Game, Mirror and the large player. The gallery stays still.

## Keep feedback

Use the same browser and address to retain your local work. The outfit, including per-design effects, is stored separately from the fits. **Export JSON** combines both in a dated `HollowChoir-Hands-…json` file. Export before switching addresses, changing builds, importing or baking for Godot, and whenever the page says **Export to save**. Keep the file private.

**Import JSON** validates files up to 16 MB and asks before merging. Matching entries can be replaced. Empty fit records leave local adjustments intact. An incoming `equipment.relicModes` map replaces the saved choices. Designs without a choice use the library default. Successful import clears batch undo history. Outfit and effect changes sync between tabs at the same address. G only changes visibility in the active tab. Finish a drag before starting another edit in a different tab.

The [storage code](reviews.js) keeps the existing timeline `version` and identifies the new art as `painted-rig-v1`. Grid, Flipbook and Drawings have no voting or note controls. Compatible earlier notes remain in the data. Decisions from the old paintings reset to pending. Retired drawings remain in their original snapshots. Check imported gear on both wrists before baking.

[Trace migration](pose-source.js) maps each compatible endpoint once from the [previous axes](prior-fits.json) to the current finger. Occluded and empty traces keep their states. Native `dx` and `dy` offsets keep their values. The [migration test](../../tests/hand_reviews.mjs) covers notes, axes, settings and local undo.

The `the-hollow-choir/animation-reviews-v1` file keeps `motionRevision`, traced axes and local `gear` entries by slot and model or robe ID. Shared adjustments use `modelFits`. Optional robe factors `scaleX` and `scaleY` default to 1. Equipment includes the current outfit, finishes, `clothDyes`, `relicModes`, 120 jewelry anchors and 4,620 sleeve transforms across `sleeves` and `wideTrials` with corresponding `sleeveRoll` values. [Godot](../../docs/hand-atelier.md#editing) bakes the settings and leaves private notes outside the game.

The [original 19 views](../../lab/ring/README.md#trace-the-finger-axes) use separate coordinates and their own JSON. Export those traces in the archive. Keep all review files private.
