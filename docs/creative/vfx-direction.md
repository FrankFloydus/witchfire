# Spell VFX direction

Look at [the painted surge](../../game/abilities/shared/textures/TEX_Spell_Surge.png) beside [the four hits on stone](../images/impacts.png). The bright root stays under the sight as the top curls away. Deep pockets divide the folds. A few chips travel farther than the smoke. By the last column the mortar is visible again. This is the visual rhythm to borrow. The numbers below are working examples from Play. See [spell design](spell-design.md) for intent, markers and gameplay.

## Frozen practice targets

In [Training Ground](../architecture.md#training-ground), compare 5 and 7 from spawn against Quintet. The same wave should pass through the same three bodies. Look for an icy center group against two warm outer targets. The [overlay](../../game/environments/training_ground/SHD_Frozen_TrainingDummy.gdshader) spreads from contact across the weave and keeps the target rings legible. [Fourteen shards](../../game/environments/training_ground/practice_ice.gd) follow each effigy through recoil. The default 2.4 s effect starts shedding at 1.98 s and clears the overlay on expiry. Rimebind uses the same receiver on one target. Check [both display modes](../verification.md#level-push-frost).

## Light the painted hand

For effects on existing gestures, work directly in Godot. No Blender pass or hand repaint is needed. In [Atelier](../../game/characters/witch/atelier/SCN_Witch_Atelier.tscn) each wrist has an additive [Aura](../../game/abilities/shared/hand_cast/hand_aura.gd) behind Paint. The [skin shader](../../game/characters/witch/atelier/paint/SHD_Paint.gdshader) receives reflected light. The charging sphere draws above Paint. Leave idle fingertips unlit and keep gaps between the fingers readable with gloves and jewelry.

`ROOTS` are nail positions in the original 1254 px painting. Aura applies finger articulation, reflects the right side once and follows the painted transform. If a flame slides, check the pose entry and joint order. If a beam or bolt leaves from the wrong place, check [Anchors](../../game/characters/witch/atelier/paint/SCN_Witch_Anchors.tscn) instead.

In the [cast definition](../cast-authoring.md) under **Presentation → Blend**, duplicate a shared [resource](../../data/presentation/hand_effects/) before changing just one gesture.

| Blend | Gestures | Flames | Bloom | Reflected light | Motes | Burst | Sustain |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Kindle | Quick Cast, Invocation | 0.65 | 0.78 | 0.85 | 9 | 1 | 0.53 |
| [Rime](../../data/presentation/hand_effects/HFX_Rimebind.tres) | Rimebind | 0 | 0.63 | 0.88 | 4 | 0.80 | 0.49 |
| Gather | Single and combined charges | 1 | 1 | 1 | 15 | 1 | 0.28 |
| Stream | Sustained | 0.75 | 0.65 | 0.76 | 9 | 0.60 | 0.81 |
| Veil | Ward, Grasp, Undertow | 0.27 | 0.66 | 0.68 | 13 | 0.63 | 0.54 |

Gather starts low and rises with power. The sphere's radius parameter grows from 14 to 52 on one wrist or 76 between two. Stream keeps steady pressure with a smaller burst. Veil leaves the hand sign exposed. [Marker flashes](../../game/characters/witch/atelier/atelier.gd) decay from full in 0.20 s. Try lowering bloom first if adjacent fingers merge. If the gesture still looks pasted onto the screen, check reflected light and the moving roots before adding more particles.

## Follow one bolt

Use [Witchfire](../../game/abilities/witchfire/VFX_Witchfire_Bolt.tscn) and [Void](../../game/abilities/void/VFX_Void_Bolt.tscn) as a matched pair. The two shots travel at the same speed. Look for differences in color and the tilt of the smoke at contact.

| Caster | Draw material | `cold` → `hot` in shader RGB | Radius | Impact curl |
| --- | --- | --- | ---: | ---: |
| Left | [Witchfire](../../game/abilities/witchfire/MAT_Witchfire_BoltDraw.tres) | (0.018, 0.85, 0.39) → (0.23, 1, 0.49) | 0.093 | −0.16 |
| Right | [Void](../../game/abilities/void/MAT_Void_BoltDraw.tres) | (0.44, 0.033, 0.98) → (0.81, 0.106, 1) | 0.093 | +0.18 |
| Both | [Combined](../../game/abilities/combined/MAT_Combined_BoltDraw.tres) | (0.035, 1, 0.555) → (0.52, 0.105, 1) | 0.145 | +0.075 |

- Keep local −Z on the flight path. One local Plasma particle carries the [orb shader](../../game/abilities/shared/shaders/SHD_Spell_Orb.gdshader). It turns at `turn_rate` 2.35. Projecting the rear axis into view shortens the tail when looking down the trajectory. The player bolts use `plume_length` 3.8. The 14 world-space TrailingEmbers live up to 0.148 s. Radiance pulses over a 0.32 s loop.
- The [hellfire sheet](../../game/abilities/shared/textures/TEX_Spell_Hellfire.png) has eight cells in 4 × 2, read across then down. Green carries intensity and alpha carries coverage. Keep the [hand copy](../../game/characters/witch/hands/art/TEX_LegacyHand_Art_Hellfire.png) aligned. The 15 fps fingers, 17 fps crown and 19 fps wake help break synchronized repetition.
- Carry `cold/hot` through `ember/edge` on the trail and `primary/secondary` on Bloom, Afterfire and chips. Inspect light colors separately. [Focus](../../game/characters/witch/atelier/cast_focus.gd) tints streams and grips per wrist, while the held spheres have separate uniforms. Preserve the two colors of the [combined hit](../../game/abilities/combined/VFX_Combined_Impact.tscn) across a broken transition. The [Cantor](../../game/abilities/enemy/MAT_Enemy_BoltDraw.tres) reads turquoise to sea green.

## Training pressure wave

The [split crest](../../game/abilities/pressure_wave/VFX_PressureWave_Front.tscn) follows the physics front, with mint and violet light on the two sides. The center dips below the sight. Follow the [wave profile](../../data/delivery/areas/AOE_PressureWave.tres) for reach. At the stock 18 m, crest opacity fades from 14 m and light from 15 m. Both fade spans scale with launch range. At full hold the hands glow independently without the combined sphere. Check both hues near launch, the seam on the violet roll, the far fade and the individual hit flashes on Quintet in Retro and native. The wave reuses Combined impact art, sounds once across targets and leaves no burn mark. Z isolates the gesture between casts.

## Rimebind

Compare the [dart at Push](../images/rime-flight.png) with the [frozen actors](../images/rimebind.png) and the [Retro break](../images/rime-shatter.png). A white tip leads a darker blue shaft with trapped air and frost. Let the snow fall away from the back. Maintain a straight line from the wrist through the tip to the sight. Turning the model off its travel axis makes the shot look inaccurate. Preserve the mint or violet vein when adding light.

The [ice impact](../effects.md#rimebind) folds around corners and throws slivers without a scorch. Let the [shell](enemy-direction.md#rimebind) grow and fall in distinct clusters on a survivor. Save the full silhouette breaking into plates for a kill while frozen.

## Build the impact

Scrub [Witchfire Impact](../../game/abilities/witchfire/VFX_Witchfire_Impact.tscn) from zero. The first instant identifies the hit. Stagger the end of each response so the player sees its direction and the struck material.

| Layer | Job and timing |
| --- | --- |
| Bloom | Two offset rolls of the same 4 × 3 surge. Cells 0, 1, 2 at 0, 16, 34 ms. Longer intervals carry the torn smoke to cell 11 and zero fade at 470 ms. |
| Radiance | Peak energy 2.802 at 16 ms. Range peaks at 4.15 m at 35 ms. Out by 440 ms. |
| Spray | Restart at 2 ms. 29 small chips fly at 4.4–10.3 m/s for up to 265 ms. |
| Sparks | 22 heavier fragments at 1.45–5.4 m/s fall for up to 570 ms. |
| Afterfire | A broken pressure mark hugs the face. Age reaches 1 at 565 ms. The impact clip ends at 650 ms and Spellbook frees the scene at 690 ms. |

**Paint.** Use the [source briefs](../impact-prompts.md). Give one side a high curl and let the other skid low. Paint monochrome white ridges, charcoal cavities and transparent holes. The [impact shader](../../game/abilities/shared/shaders/SHD_Spell_Impact.gdshader) pins the bright root, premultiplies value by coverage before interpolation and trims the edges. Recheck the root coordinates after replacing a sheet. The eight [splinters](../../game/abilities/shared/textures/TEX_Spell_Splinters.png) in 4 × 2 are separate hooked stamps. Each chip keeps one shape and tint as it tumbles. Reject the old radial starburst, visible cell seams and stray colors.

**Placement.** [Spellbook](../../game/abilities/shared/spellbook.gd) offsets the flash 0.027 m along the outward normal and faces local +Z along it. Four tangent probes up to 0.65 m find a second face. `rim_plane` holds the world normal and negative dot product with the plane point. Zero disables folding. [Impact](../../game/abilities/shared/spell_impact.gd) shares that plane and brush across Bloom and Afterfire. Each hit varies reflection and adds a twist in the range ±0.34 rad without rotating the collision or spray. Keep both animated materials local to each scene instance.

**Aftermath.** The longer [scorch trial](../scorch.md) stamps the static fire hit itself. Both wrists share 96 marks, cooling over 1.75 s and fading at 13–16 s. Unfrozen enemy death separately triggers [remains](../effects.md#remains) at world Y = 1 with cleanup at 5.35 s. This assumes a level floor. The [Undertow burst test](../../tests/undertow_burst.gd) exercises a separate floor-aware study.

## Adapt the layers to a hold

- **Sustained.** The [stream shader](../../game/abilities/sustained/jet/SHD_Sustained_Stream.gdshader) distributes three animated licks along a projected ribbon so they stay visible near the reticle. Material spread 0.48 changes the picture. Gameplay spread lives in Flame. [Jet](../../game/abilities/sustained/jet/sustained_jet.gd) advances the front over 85 ms, starts contact at 90% of the front animation on a surface and draws a 145 ms cut on release. The contact rolls around surge cell 3.65, then cools toward 10. Only the center ray leaves soot. Flush remaining samples on release or lost contact. Hard cancellation clears pending samples, jet, lights and audio.
- **Grasp and Undertow.** Two opposing [cords](../../game/abilities/grasp/veil/VFX_Grasp_Veil.tscn) follow the chest. On a successful crush the knot contracts from scale 0.92 to 0.23 in 185 ms as its light falls away. A broken grip clears the veil. Check that the enemy's shadow stays on the floor.

## Review in Play

Use [the guarded checks](../verification.md) from the project root. For a contact change run both passes, one at a time.

```sh
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/impacts.gd -- --test-no-mouse-capture
godot --minimized --rendering-method forward_plus --resolution 1280x720 --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/impacts.gd -- --test-no-mouse-capture
```

1. Compare `proof/impacts.png` with [the sequence](../images/impacts.png). Rows are Witchfire, Void, combined and Cantor. Columns sample frames 2, 6, 12 and 19. Verify the reticle, split hues, chips and reopening view.
2. Compare `proof/impacts-surfaces.png` against [wall, floor and corner](../images/impacts-surfaces.png). The combined shot appears native on the left and Retro on the right. Look for a sliding root, a straight cut through smoke or a floating stain. Repeat shots at the same point should vary without changing aim.
3. Substitute [hand_cast_fx.gd](../../tests/hand_cast_fx.gd), [atelier_game.gd](../../tests/atelier_game.gd) or [scorch.gd](../../tests/scorch.gd) as appropriate. Compare `single-held`, `both`, `both-bare`, `both-alt` and `release` in `proof/hand_axes/glove-study/game/`. Check two simultaneous beams, a sweep over mortar and release between damage ticks. A passing headless run leaves brightness, occlusion and Retro readability for visual review.
