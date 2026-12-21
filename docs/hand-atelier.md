# Playable Hand Atelier

Press **F5** or use the local **Play.lnk** shortcut. The [main dungeon](../game/environments/catacombs/LVL_Main.tscn) always runs [Stage/Atelier](../game/characters/witch/atelier/SCN_Witch_Atelier.tscn). Each run starts with Ragged Violet (level 1), Quick Cast on both hands, no jewelry and no gloves. Loadouts last for this dungeon. Play captures the mouse automatically. Combat requires capture.

| Control | Action |
| --- | --- |
| Right mouse | Left hand, green Witchfire |
| Left mouse | Right hand, violet Void |
| Esc or F | Pause and release the pointer, then press again to resume |
| Tab | Pause and choose spells and gear. Click a name to browse by level or Legendary. Esc leaves the catalog. Tab resumes play. |
| G | Toggle equipped jewelry |
| Shift + wheel up / down | Next / previous robe. Browse 124 bases by level (1–100), then 30 legendaries by level. The lower right shows name and level, with legendary robes highlighted in orange. |
| L / Shift + L | Jump to the first legendary and cycle that group / hide or restore the robe |
| H / Y | Hide or restore the last pair of gloves / cycle five glove studies |
| J | Cycle the temporary legendary effect override on both hands |
| 1–4 / 5–8 | Left / right index, middle, thumb and cuff |
| Shift + 1–8 | Equip the next design on that finger or wrist |
| Q / E | Change the left / right spell. Hold Shift to step backwards. |
| X | Swap the two spells |
| C | Hold to gather both hands, release to fire |
| K | Pause to browse 16 crosshairs. Size previews and saves one scale for all designs, from 75% to 200% in 25% steps. Equip an unlocked design or try a locked one for 15 seconds. |
| V / R | Toggle Retro / open Tuning |

In the [F6 practice hall](architecture.md#training-ground), unmodified 1–7 during combat select the [paired trials](creative/animation-direction.md#paired-gesture-studies) and Frost comparison. U/I and 8/9 run the [reference gestures](creative/animation-direction.md#reference-gesture-trials). Use Tab for numbered gear controls. The F6 studies live in Godot only. Check ring placement on the articulated Push and through the Alt Cast wrist bend.

With Quick Cast on both wrists, hold both mouse buttons to repeat each side. Release one and the other keeps firing. Only **C** gathers the combined orb. The [full regression loadout](../tests/full_casts.tres) also pairs Ward with Rimebind and tests two streams. Each wrist has its own clock, beam and target. A target can have only one grip owner. Changing one spell keeps the opposite wrist active. Switching hands with X, opening the book or starting a combined cast interrupts both.

**Rimebind trial.** In Tab choose Rimebind on either wrist. The current short list places it one step after Quick Cast with **Q** on the left (RMB) or **E** on the right (LMB). Aim at the Warden's chest and tap. Ice uses the Quick Cast drawing, its [Push anchor](../game/characters/witch/atelier/paint/SCN_Witch_Anchors.tscn) and a separate [blend](../data/presentation/hand_effects/HFX_Rimebind.tres). Leave Quick Cast on the other wrist and hold it for three hits to shatter the frozen Warden. To see the thaw, let him live.

## Tuning

Press **R** to pause the dungeon. In [Dual casting](cast-authoring.md#dual-casting-trial) choose the initial rhythm, change each wrist speed and show the DPS meter after resuming. **Charged** controls single and combined charges. **Grasp** covers Grasp and Undertow. Each profile has separate **FoV reduction**, **Camera shake** and **Shake frequency** sliders. Select **Preview charge** or **Preview lift** to see changes live while enemies stay paused. Switching profiles changes the rehearsal. Closing Tuning ends the preview without firing a shot or seizing a target.

Under **Charged**, cycle **Fingers** through Original, Subtle and Expressive. Adjust **Finger speed** and **Finger tremor** during the hold. **Retro** opens the filter controls. Editor changes autosave to the [project profile](../data/tuning/TUN_Game.json).

**Hand position** adjusts both wrists. Positive height raises the hands, positive angle turns them toward the center and positive spacing moves each wrist closer by the indicated amount at 1280 × 720. **Reset hands** restores the original pose and leaves Retro unchanged. Bare hands and all garments share the same framing. [Fade times](../data/tuning/TUN_HandStance.json) bring each casting wrist back to its authored spell anchors and restore the adjustment during recovery. The lower sleeve and forearm have extra coverage for high wrist settings.

The [web Atelier](../tools/hand_axes/README.md#game-preview) reads project framing and Retro automatically in Game and the Drawings preview. Use **Export JSON** there and [bake the review](#editing) to transfer browser fit edits into the game. Each wrist checks its own bracelet and robe. A matching pair rule on that drawing wins, followed by the shared pair rule, the drawing's robe rule and the shared robe default. Otherwise the bracelet sits above the sleeve. Vigil eyes always follow their own cloth layer.

## Glove and casting trials

Use **Tab → Wardrobe** for Linen Wraps, Kidskin Gloves, Mourning Lace, Serpent Gloves or Chapel Gloves. Press H during a charge to compare with the same rings, cuffs and sleeves. The pair is temporary and independent of the 299 wardrobe designs, web fits and loot.

Read the [glove guide](gloves.md) before editing the artwork, [cuts](../game/characters/witch/atelier/gloves/glove_cuts.gd) or [shader](../game/characters/witch/atelier/paint/SHD_Gloves.gdshaderinc). The four fitted designs share the moving hand's silhouette and exposed fingers. Linen Wraps retain their original paintings and action sheet.

In Play, the [hand shader](../game/characters/witch/atelier/paint/SHD_Paint.gdshader) samples the fitted sleeve alpha for a short contact shadow at the wrist. The shadow has no silhouette of its own. Set `sleeve_shadow_strength` to zero on the skin material to compare. Browser drawings present the unlit fit.

Follow the [cast authoring guide](cast-authoring.md). Edit **Presentation → Blend** on a spell in the [Play catalog](../data/catalogs/CAT_Play.tres) to assign shared resources from [hand effect profiles](../data/presentation/hand_effects/). Gather serves both charges. Kindle serves Quick Cast and Invocation. HFX_Rimebind serves Rimebind. Veil serves Ward, Grasp and Undertow. Stream serves Sustained. Duplicate a resource before tuning a single slot. Flames, bloom, reflected light, motes, burst and sustain are independent. The same [aura](../game/abilities/shared/hand_cast/VFX_HandCast_Aura.tscn) runs per wrist behind the painting. Each wrist supplies its own palette, markers and power. Edit ROOTS in the aura script if the nails move. Hold C, release, then check [wall marks](scorch.md) with Sustained.

## Legendary effects

Open **Tab → Wardrobe** and click an item name to browse. The 299 designs include 40 base rings, 40 base cuffs and 124 base robes. All 95 legendary pieces have animation, including [40 rings and 25 cuffs](jewelry-effects.md) and [30 robes](robe-effects.md). Choose **Gothic** to see just the latest ten. They run from Gargoyle of the Belfry (`vest136`) to The Pale Gate (`vest145`). Levels and parent links are for visual review.

Press **J** during Play or in the paused spellbook. The Wardrobe label shows the current mode. Resume play to see the motion.

| Mode | Result |
| --- | --- |
| Per item | Each design uses its baked choice or the library default. |
| Original | All pieces show their static painting. |
| Animated | Each legendary plays its own effect. |
| Animated + glow | All 30 sleeves use their own light setting. Ring and cuff effects keep their own variants. |

Use **Robe glow** in Tab or **+ / −** during play to tune the current legendary robe in five-point key steps. Zero retains movement. Original and Animated disable the brightness control. The editor saves each override in the existing project tuning section `robe_glow`. Exported builds use player settings. The order of precedence is the local game override, then the baked `palette.robeGlow` value, then 45%. Browser choices are independent until baked.

Another press returns to **Per item**. This override lasts for the current run and leaves the saved choices intact. To set individual pieces, use [Legendary effects in Gear](../tools/hand_axes/README.md#legendary-effects), export the browser JSON and [bake it](#editing). Equip the desired pieces in Play to inspect them.

## Timing under review

| Gesture | Test behavior |
| --- | --- |
| Quick Cast | Hold to repeat the standard bolt at Release. |
| Charged Cast | Hold, then release one wrist. The shot carries charge power. |
| Invocation | Tap to launch the existing bolt at Invoke. Final effects are open. |
| Ward | Hold to block incoming damage from Ward until Lower. |
| Sustained | The stream starts at Emit. Each hand traces cover and applies damage independently. |
| Grasp | Tap to seize a target and deal damage on Crush. |
| Undertow | Hold to lift, then release to kill the held target on Crush. |
| Rimebind | One ice lance per press, including a hold. Push launches at 0.115 s within the 0.300 s clip. A surviving enemy freezes for 2.4 s. |

Effects and balance are provisional. The six settings, cuffs and sleeves are independent visual layers. Adjust their provisional fits in the [browser Atelier](../tools/hand_axes/README.md). A hidden gemstone on a palm-facing finger can be checked by turning Roll in the browser.

## Editing

Run commands from the project root with Godot 4.8, Node.js, Python Playwright and Chromium. Set `CHROMIUM` to a local browser executable if needed. [Build the browser package](../tools/hand_axes/README.md#build) first. Use **Export JSON** in your editing browser for a complete file containing all 30 drawings. Substitute its path below.

```sh
python -B tools/hand_axes/export_game.py --gear-only --review "path/to/HollowChoir-Hands.json"
godot --headless --path . --import --audio-driver Dummy -- --test-no-mouse-capture
```

Play shows the [native base robes](../lab/robes/wide/README.md#color-and-fit) unless the gear bake includes explicit dye choices. In the web Atelier use **Base paint** to preview a model without its dye or **Reset dye** to clear that model’s choice.

The [exporter](../tools/hand_axes/export_game.py) uses a fresh browser. An explicit file replaces previous overrides, so keep a copy of the complete settings before baking. Without `--review` it reuses compatible baked corrections and palette choices. A gear-only export requires matching pose registration. For new hand paintings, joint changes or motion, use the [full export](#full-export). The game runs offline and reads the last bake.

The [atlas builder](../tools/hand_axes/gear-atlas.js) transfers `equipment.relicModes` into `palette.relicModes` in [BAKE_Wardrobe.json](../game/characters/witch/atelier/paint/BAKE_Wardrobe.json). The file also records axes, model and pose overrides, dye selections, draw order and sleeve transforms. Notes, effect pause state and browser loadout selection stay outside the game. The [wardrobe](../game/characters/witch/atelier/paint/SCN_Witch_Wardrobe.tscn) shares [texture pages](../game/characters/witch/atelier/paint/BAKE_WardrobePages.tres) across both hands. Each distinct sleeve roll is baked once per side and model. Poses with a nonzero roll select this tile via `sleeveTiles`. The fifth field of a tile rectangle selects a zero-based page. Keep all generated pages in the scene dependencies. For a rolled effect, `rolledRelics` shares a projected animation per distinct model and roll across wrists. Both variants use one common crop across all phases. The exporter folds the crop offset into the placements.

## Motion layers

The [sampler](../tools/hand_axes/relics.js) gives 28 robes, 40 rings and 25 cuffs two sets of 24 transparent cels each, one for `motion` and one for `glow`. The [runtime](../game/characters/witch/atelier/paint/wardrobe.gd) uses each design’s period and samples the right hand three eighths of a cycle ahead. Motion attaches to the painted setting or sleeve. A foreground finger must hide light and metal together. Check both cuff orders, especially when the animated detail runs along the hem. The two longer tracks below use their own timings.

The Adder’s Vigil (`vest119`) adds a layer between cloth and jewelry. Edit [the sockets and timings](../tools/hand_axes/vigil.js) against the [painted eye](../lab/robes/wide/adder-eye.png) and repackage before exporting. The exporter maps the eye placements to each wrist before rescaling packed cloth tiles. The `vigil` table shares 19 eye frames across nine 24 fps tracks. The `vigil` array in each pose contains a transform per track for a unit square. Both wrists use one pause-aware clock. The right side samples 137 ticks later. A pose or gear change keeps the current phase.

[Ossuary](../tools/hand_axes/ossuary.js) uses the same clock and layer order. Six 24 fps tracks share 41 small cels, including a transparent rest frame. The right wrist samples 173 ticks ahead on the 22 second loop. Changing the pose retains the current phase. The exported transforms include sleeve Roll and both wrist-relative scale factors. Re-export the browser review and bake gear after fitting. Apply the final matrix once to the cloth and its moving details. The detail layer shares the adjustable illumination and Retro pass.

## Full export

Edit the default spell pair on Stage/Atelier in [the main scene](../game/environments/catacombs/LVL_Main.tscn). Edit [spell anchors](../game/characters/witch/atelier/paint/SCN_Witch_Anchors.tscn), [paint](../game/characters/witch/atelier/paint/SCN_Witch_Paint.tscn), [per-hand effects](../game/characters/witch/atelier/SCN_Witch_Focus.tscn) and [the spellbook](../game/characters/witch/atelier/SCN_Witch_Picker.tscn) separately. The [painted rig](../lab/hand_library/painted_rig/README.md) supplies 15 left poses. The browser produces the violet right drawings by reflection and rim recoloring. Lighting is evaluated per wrist. The dungeon post pass applies Retro once.

Edit motion in the [source library](../lab/hand_library/README.md). [Playback](../game/characters/witch/atelier/wrist_motion.gd) follows the exported poses and markers, looping only the held interval. The paired idle and movement clips drive free hands. Two independent Sustained tracks allow the player to start and stop each side separately. The combined cast shares one clock.

After changing a drawing, contour, registration or track, [rebuild the browser package](../tools/hand_axes/README.md#build) including the Godot motion export. Then run the full export. Add `--review "path/to/HollowChoir-Hands.json"` to the Python command to replace the saved settings at the same time.

```sh
python -B tools/hand_axes/export_game.py
godot --headless --path . --import --audio-driver Dummy -- --test-no-mouse-capture
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tools/hand_axes/game_preview.gd -- --test-no-mouse-capture
node tools/hand_axes/atelier.mjs
```

The exporter checks the packaged clips against the sampled tracks and writes the 30 drawings, [motion snapshot](../game/characters/witch/atelier/BAKE_WitchMotion.json), [joint data](../game/characters/witch/atelier/paint/pose_data.gd) and [shader outlines](../game/characters/witch/atelier/paint/SHD_PoseData.gdshaderinc). Edit the landmarks in [painting.js](../tools/hand_axes/painting.js) to keep both renderers aligned. The last two commands refresh the 22 paired web tracks from the updated playable snapshot. Game lists 20, with both Snap tracks kept for compatibility only. Run the [game checks](verification.md#playable-hand-atelier) after rebuilding.
