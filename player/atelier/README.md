# Playable Hand Atelier

Run [game/atelier.tscn](../../game/atelier.tscn) with F6 for Ward on the left and Snap on the right. The scene inherits the main dungeon, including live enemies, camera, HUD and video options. In [the normal game](../../game/main.tscn), press **B** to load the same [Atelier scene](atelier.tscn) during play. B switches between classic and trial hands in place. A fresh main scene starts with classic hands. Loadouts last for this dungeon.

| Control | Action |
| --- | --- |
| Right mouse | Left hand, green Witchfire |
| Left mouse | Right hand, violet Void |
| Tab | Pause and choose spells and gear. Click a name to browse by level or Legendary. Esc leaves the catalog. Tab resumes play. |
| G / L | Toggle equipped jewelry / cycle all robe designs and no robe |
| H / Y | Hide or restore the last pair of gloves / cycle five glove studies |
| J | Cycle the temporary legendary effect override on both hands |
| 1–4 / 5–8 | Left / right index, middle, thumb and cuff |
| Shift + 1–8 | Equip the next design on that finger or wrist |
| Q / E | Change the left / right spell. Hold Shift to step backwards. |
| X | Swap the two spells |
| C | Hold to gather both hands, release to fire |
| F / V / R | Mouse look / Retro / Tuning |

**R → Hand position** adjusts both wrists in a paused preview. Positive height raises the hands, positive angle turns them toward the center and positive spacing moves each wrist closer by the indicated amount at 1280 × 720. **Reset hands** restores the original pose and leaves Retro unchanged. F5 and F6 autosave the [project profile](../../game/tuning.json). The same framing applies to classic hands, Bare and all garments, including The Adder’s Vigil. [Fade times](paint/stance.json) bring each casting wrist back to its authored spell anchors and restore the adjustment during recovery. The lower sleeve and forearm have extra coverage for high wrist settings.

The [web Atelier](../../tools/hand_axes/README.md#game-preview) reads project framing and Retro automatically in Game and the Drawings preview. Use **Export JSON** there and [bake the review](#editing) to transfer browser fit edits into the game. Each wrist checks its own bracelet and robe. A matching pair rule on that drawing wins, followed by the shared pair rule, the drawing's robe rule and the shared robe default. Otherwise the bracelet sits above the sleeve. Vigil eyes always follow their own cloth layer.

Try Ward while tapping Snap, then select Sustained on both hands and release each separately. Each wrist has its own clock, beam and target. A target can have only one owner. Changing one spell keeps the opposite wrist active. Switching hands with X, opening the book or starting a combined cast interrupts both. When both slots are Quick Cast, both mouse buttons also start the combined cast.

## Glove and casting trials

Use **Tab → Wardrobe** for Linen Wraps, Kidskin Gloves, Mourning Lace, Serpent Gloves or Chapel Gloves. Start bare. Press H during a charge to compare with the same rings, cuffs and sleeves. The pair is temporary and independent of the 299 wardrobe designs, web fits and loot. The fingerless gloves cover the first phalanx with separate finger openings. Linen Wraps keep exposed fingers. The mock bone design was discarded.

Each pair uses [five individual paintings and a 3 × 4 action sheet](gloves/) mirrored for the right hand. The first ten cells follow ACTIONS in [Paint](paint/paint.gd). The last two are unused references. Keep the 1254 px local coordinate system for motion and gear. The trial uses lower resolution painted hand variants and may shift exposed finger details, especially on the smaller action cells. Keep the bare drawings intact.

Edit **Casting Effects → Cast Blends** on the root of [the scene](atelier.tscn) to assign shared resources from [hand_cast](../../effects/hand_cast/). Gather serves both charges. Kindle serves bolts, Snap and Invocation. Veil serves Ward, Grasp and Undertow. Stream serves Sustained. Duplicate a resource before tuning a single slot. Flames, bloom, reflected light, motes, burst and sustain are independent. The same [aura](../../effects/hand_cast/aura.tscn) runs per wrist behind the painting. Each wrist supplies its own palette, markers and power. Edit ROOTS in the aura script if the nails move. Hold C, release, then check [wall marks](../../docs/scorch.md) with Sustained.

## Legendary effects

Open **Tab → Wardrobe** and click an item name to browse. The 299 designs include 40 base rings, 40 base cuffs and 124 base robes. All 95 legendary pieces have animation, including [40 rings and 25 cuffs](../../docs/jewelry-effects.md) and [30 robes](../../docs/robe-effects.md). Choose **Gothic** to see just the latest ten. They run from Gargoyle of the Belfry (`vest136`) to The Pale Gate (`vest145`). Levels and parent links are for visual review.

Press **J** in the Atelier or its paused spellbook. The Wardrobe label shows the current mode. Resume play to see the motion.

| Mode | Result |
| --- | --- |
| Per item | Each design uses its baked choice or the library default. |
| Original | All pieces show their static painting. |
| Animated | Each legendary plays its own effect. |
| Animated + glow | All 30 sleeves use their own light setting. Ring and cuff effects keep their own variants. |

Use **Robe glow** in Tab or **+ / −** during play to tune the current legendary robe in five-point key steps. Zero retains movement. Original and Animated disable the brightness control. The editor saves each override in the existing project tuning section `robe_glow`. Exported builds use player settings. The order of precedence is the local game override, then the baked `palette.robeGlow` value, then 45%. Browser choices are independent until baked.

Another press returns to **Per item**. This override lasts for the trial and leaves the saved choices intact. To set individual pieces, use [Legendary effects in Gear](../../tools/hand_axes/README.md#legendary-effects), export the browser JSON and [bake it](#editing). The trial still starts bare. Equip the desired pieces to inspect them.

## Timing under review

| Gesture | Test behavior |
| --- | --- |
| Quick Cast | Hold to repeat the standard bolt at Release. |
| Charged Cast | Hold, then release one wrist. The shot carries charge power. |
| Invocation / Snap | Tap to launch the existing bolt at Invoke / Snap. Final effects are open. |
| Ward | Hold to block incoming damage from Ward until Lower. |
| Sustained | The stream starts at Emit. Each hand traces cover and applies damage independently. |
| Grasp | Tap to seize a target and deal damage on Crush. |
| Undertow | Hold to lift, then release to kill the held target on Crush. |

Effects and balance are provisional. The trial starts bare. The six settings, cuffs and sleeves are independent visual layers. Adjust their provisional fits in the [browser Atelier](../../tools/hand_axes/README.md). A hidden gemstone on a palm-facing finger can be checked by turning Roll in the browser.

## Editing

Run commands from the project root with Godot 4.8, Node.js, Python Playwright and Chromium. Set `CHROMIUM` to a local browser executable if needed. [Build the browser package](../../tools/hand_axes/README.md#build) first. Use **Export JSON** in your editing browser for a complete file containing all 30 drawings. Substitute its path below.

```sh
python -B tools/hand_axes/export_game.py --gear-only --review "path/to/HollowChoir-Hands.json"
godot --headless --path . --import --audio-driver Dummy -- --test-no-mouse-capture
```

The [exporter](../../tools/hand_axes/export_game.py) uses a fresh browser. An explicit file replaces previous overrides, so keep a copy of the complete settings before baking. Without `--review` it reuses compatible baked corrections and palette choices. A gear-only export requires matching pose registration. For new hand paintings, joint changes or motion, use the [full export](#full-export). The game runs offline and reads the last bake.

The [atlas builder](../../tools/hand_axes/gear-atlas.js) transfers `equipment.relicModes` into `palette.relicModes` in [wardrobe.json](paint/wardrobe.json). The file also records axes, model and pose overrides, dye selections, draw order and sleeve transforms. Notes, effect pause state and browser loadout selection stay outside the game. The [wardrobe](paint/wardrobe.tscn) shares [texture pages](paint/pages.tres) across both hands. Each distinct sleeve roll is baked once per side and model. Poses with a nonzero roll select this tile via `sleeveTiles`. The fifth field of a tile rectangle selects a zero-based page. Keep all generated pages in the scene dependencies. For a rolled effect, `rolledRelics` shares a projected animation per distinct model and roll across wrists. Both variants use one common crop across all phases. The exporter folds the crop offset into the placements.

## Motion layers

The [sampler](../../tools/hand_axes/relics.js) gives 28 robes, 40 rings and 25 cuffs two sets of 24 transparent cels each, one for `motion` and one for `glow`. The [runtime](paint/wardrobe.gd) uses each design’s period and samples the right hand three eighths of a cycle ahead. Motion attaches to the painted setting or sleeve. A foreground finger must hide light and metal together. Check both cuff orders, especially when the animated detail runs along the hem. The two longer tracks below use their own timings.

The Adder’s Vigil (`vest119`) adds a layer between cloth and jewelry. Edit [the sockets and timings](../../tools/hand_axes/vigil.js) against the [painted eye](../../lab/robes/wide/adder-eye.png) and repackage before exporting. The exporter maps the eye placements to each wrist before rescaling packed cloth tiles. The `vigil` table shares 19 eye frames across nine 24 fps tracks. The `vigil` array in each pose contains a transform per track for a unit square. Both wrists use one pause-aware clock. The right side samples 137 ticks later. A pose or gear change keeps the current phase.

[Ossuary](../../tools/hand_axes/ossuary.js) uses the same clock and layer order. Six 24 fps tracks share 41 small cels, including a transparent rest frame. The right wrist samples 173 ticks ahead on the 22 second loop. Changing the pose retains the current phase. The exported transforms include sleeve Roll and both wrist-relative scale factors. Re-export the browser review and bake gear after fitting. Apply the final matrix once to the cloth and its moving details. The detail layer shares the adjustable illumination and Retro pass.

## Full export

Edit the default spell pair on Stage/Atelier in the inherited scene. Edit [spell anchors](paint/anchors.tscn), [paint](paint/paint.tscn), [per-hand effects](focus.tscn) and [the spellbook](picker.tscn) separately. The [painted rig](../../lab/hand_library/painted_rig/README.md) supplies 15 left poses. The browser produces the violet right drawings by reflection and rim recoloring. Lighting is evaluated per wrist. The dungeon post pass applies Retro once.

Edit motion in the [source library](../../lab/hand_library/README.md). [Playback](motion.gd) follows the exported poses and markers, looping only the held interval. The paired idle and movement clips drive free hands. Two independent Sustained tracks allow the player to start and stop each side separately. The combined cast shares one clock.

After changing a drawing, contour, registration or track, [rebuild the browser package](../../tools/hand_axes/README.md#build) including the Godot motion export. Then run the full export. Add `--review "path/to/HollowChoir-Hands.json"` to the Python command to replace the saved settings at the same time.

```sh
python -B tools/hand_axes/export_game.py
godot --headless --path . --import --audio-driver Dummy -- --test-no-mouse-capture
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tools/hand_axes/game_preview.gd -- --test-no-mouse-capture
node tools/hand_axes/atelier.mjs
```

The exporter checks the packaged clips against the sampled tracks and writes the 30 drawings, [motion snapshot](motion.json), [joint data](paint/pose_data.gd) and [shader outlines](paint/pose_data.gdshaderinc). Edit the landmarks in [painting.js](../../tools/hand_axes/painting.js) to keep both renderers aligned. The last two commands refresh the 22 paired web previews from the updated playable snapshot. Run the [game checks](../../docs/verification.md#playable-hand-atelier) after rebuilding.
