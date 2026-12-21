# Painted hands and spell effects

Use `game/environments/catacombs/LVL_Main.tscn` for Play. Its active wrists live in `game/characters/witch/atelier/SCN_Witch_Atelier.tscn`. The earlier hand rig remains an animation export source. Compare Rest and Charged in the [live gallery](../../../../../docs/creative/gallery.md) at 1280 Ã— 720. Use [animation direction](../../../../../docs/creative/animation-direction.md) for live timing. Earlier arrival and charge stills document composition only. The original Three.js calculations live in `atelier/catacombs/palms.js`, `bolt.js` and `shaders.js`. For rings and bracelets, follow [wearables.md](wearables.md).

For fingerless gloves run `python tools/wf.py brief gloves` and follow the [Godot overlay procedure](../../../../../docs/gloves.md) before changing any art.

## Judge an arm push

Compare the loaded arm, halfway extension and locked elbow at the same camera. Measure the forearm visible below the cuff as well as the hand's screen height. A hand that only opens and shrinks reads as finger motion. The original Level study failed this check. On the revised F6 trial (5 and 6), the cuff should continue advancing after the hand opens and stay in view at full extension. Keep the rising gesture on 1 and 2 separate. Review without effects at normal speed first.

## Review the Bare paintings

Use the [painted rig](../../../../../lab/hand_library/painted_rig/README.md) for Hand Atelier. Match the gray guide's framing, overlaps, fingertip positions and gaps. Use the [Idle master](../../../../../lab/hand_library/masters/rest_left.png) for angular highlights, soft mauve planes, plum claws and the thin mint edge. Keep skin free of sleeves, tattoos, gear and raised veins. Blender supplies pose references. Verify the project copy with [check_blender.py](../../../../../tools/hand_axes/check_blender.py) after a source change.

One painting supplies both wrists. [Orientation](../../../../../tools/hand_axes/pose-source.js) reflects the right once and changes its mint rim to violet. The [contour pass](../../../../../tools/hand_axes/shadow-ink.js) protects both lights. Keep the archived internal ink paths off these new silhouettes. Inspect both hands together in Drawings, then step through every affected Flipbook clip. Compare the same frame with **G** for gear and **V** for Retro. Use Game for paired motion and the dungeon for dynamic lighting. Earlier approvals apply to the archived paintings only.

- In [Ward](../../../../../lab/hand_library/README.md#ward), preserve the tall index and hooked middle finger at frame 10. Rotate the same sign at the wrist with Index locked on 46â€“52. Let Middle and Thumb relax independently. Check the nail and wrist silhouette as Rest returns at 53.
- For archive checks only, in [Snap](../../../../../lab/hand_library/README.md#snap), compare Press and Strike at a common wrist transform on 11â€“13. Check the thumb and nail profile, the gap under the index, the middle finger dropping behind the thumb and its disappearing ring.
- In [Invocation](../../../../../lab/hand_library/README.md#invocation), roll through Turn Edge in both directions. Use one Turn Palm for 8â€“45. Articulate only the four fingers beyond the rings. Compare 24â€“25 and 33â€“34 against a rigid stamp. The thumb and palm must retain their volume.
- In [Undertow](../../../../../lab/hand_library/README.md#undertow-revision), enter through Grasp Reach and Turn Edge. Keep Turn Palm rigid from Catch at 0.150 s until Palm Closing at 1.759 s and reuse it on return. Compare the projected thumb, palm heel and little fingernail with the [original hold](../../../../../docs/images/undertow-pose.png) at 1280 Ã— 720. Run [wrist playback](../../../../../tests/atelier_motion.gd) and check the middle finger, fittings and cuff underside in Retro.

The [24 timelines](../../../../../tools/hand_axes/animation_export.gd) and [22 paired clips](../../../../../tools/hand_axes/game_preview.gd) share the same 30 drawings. Verify both sides with [the browser tests](../../../../../tests/hand_atelier.py).

## Archived atlas at 0d917c1

The next three sections describe retired experiments. For live gesture timing continue at [source animation](#source-animation-for-the-exporter).

Keep the first-person view over the backs of the hands. Separate all five digits through silhouette and overlap. Preserve the asymmetry of the thumbs, angular mauve skin planes and plum claws. The old crescent marks belong to the legacy atlas only. Leave space around the reticle. At rest the fingers carry no floating lights.

Use `game/characters/witch/hands/art/TEX_LegacyHand_Art_Hands.png` at 1024 Ã— 1536. Each half is 512 pixels wide. Rest, Clasp and Push start at Y offsets 0, 500 and 1000. Their crop heights are 490, 490 and 530. Channel uses the separate 1672 Ã— 941 `TEX_LegacyHand_Art_Channel.png` and its [clean copy](../../../../../game/characters/witch/hands/art/bare/TEX_LegacyHand_Bare_Channel.png). Register both sheets in 512-unit hand space. Measure X inward from each outer edge and Y down from the pose top.

| Wrist pivot | Left | Right |
| --- | --- | --- |
| Rest | 175, 275 | 175, 275 |
| Clasp | 175, 268 | 179, 279 |
| Push | 175, 316 | 169, 332 |
| Channel | 130, 364 | 127, 381 |

When repainting, check `wrist()` and the five nail positions in `fingers()` inside `materials/SHD_LegacyHand_Materials_Hand.gdshader`. Keep each half-resolution relief map registered. Red and green encode surface slopes, blue modulates shading. Preserve premultiplied output, nearest magnification and trilinear minification. `set_lights()` transforms world lights into camera space. The shader uses slots 3â€“22 and adds spell light from the palm. Channel reduces fingertip flame intensity to 18% so the silhouette survives the glow.

### Historical 2D comparison

Use `lab/painted_casts/README.md` for Witchfire and the shared charge. Preserve the green rim, the dark ink between fingers and the exact first-person pose. The rendered hand lost these details in dark rooms. Reuse an existing painted pose across timelines when the shape is unchanged. Register a new drawing once per pose. Apply equipment before lighting, in the same UVs as the original. Run `tests/painted_casts.gd` and the Forward+ pixel comparison in `tests/painted_comparison.gd`. Check the same instant in a dark room and in Retro.

### Archived 3D fitting study

Only revisit the archived rig on explicit request. See `lab/hand_rig/README.md`. Inspect a real open bind from the palm, side and back before fitting the player camera. An approved silhouette alone gives no depth information. Verify hinges, finger webs and nail beds on the actual mesh. Keep the middle finger's ring on its proximal bone and allow a separate bezel offset. Do not bend the anatomy to fit the painted stone. Run `alignment.py` and the full `motion_check.py`, export the saved Blender file, rebake both sheets and compare `proof/hand-2d.png` with `proof/hand-2d-retro.png`. A successful contact test still needs a visual review.

For the two archived Actions use `lab/hand_rig/casts/README.md`. Export edits from `LeftCasts.blend` with `casts_export.py`. Compare the full proximal and middle segments of the index in Channel and the curled thumb in Clasp. Matching the nail tip alone can hide a kink. The cloth uses a compensating forearm bone. Keep the crescent in dorsal UVs and the glint on the posed outer edge. Let the index obscure the mounted emerald. Use the same wrist track once, then check a 40 ms tap, a sustained charge, release and repeated attacks in `tests/play_casts.gd`. Compare `proof/cast-push.png` and `proof/cast-retro.png` after running `tests/hand_casts.gd` in Forward+.

## Source animation for the exporter

Edit the AnimationPlayers in `SCN_LegacyHand_LeftHand.tscn` and `SCN_LegacyHand_RightHand.tscn`. Key wrist position, rotation and uniform scale, switch pose discretely and animate heat. Left click drives violet Void on the right. Right click drives green Witchfire on the left. Each independent cast lasts 0.30 s. Holding both gathers one mint and violet sphere over 0.83 s. Both arms thrust forward during the 0.35 s release.

Move the orange `Release` marker from its default 0.115 s to change launch timing alone. For combined fire, use `Convergence` and `game/characters/witch/hands/animation/ANL_LegacyHand_Animation_Orb.tres`. A missing marker or disabled `follow_release_marker` selects the method key. Read `get_launch_position(kind)` inside `fired(kind)` after the pose is applied. Check that the held orb disappears on that same frame.

## Play and camera

Check both Quick Cast hands in F5, then tap Tab to equip independent spells. Use R for the separate Charged and Grasp camera profiles and the motion settings. Keep aiming on Eye and the visible effect on CastCamera. K selects the crosshair. Check V with native and Retro rendering. Verify hand poses after leaving the paused preview, both input orders and cancellation with `tests/play_camera.gd`, `tests/play_input.gd` and `tests/atelier_game.gd`. Jump and landing use `game/characters/witch/ANL_Witch_Locomotion.tres`.

When fingers disappear behind the knuckles, commission separate poses. The [Grasp brief](../../../../../lab/fingers/grasp/hand/brief.md) registers four paintings at the cuff. Keep a single visible hand layer including on a reversed release. Compare finger overlap and sleeve edges at Reach, Curl, Squeeze, Crush and the return to Clasp. Move gameplay markers and drawing keys together. Test each hand independently and while the other is held.

For a palm-up lift use the [chosen full frame](../../../../../docs/images/undertow-pose.png) and the [wrist registration table](../../../../../lab/fingers/undertow/hand/brief.md). Keep the opposite hand in view. Aim the fingers toward the reticle from the outside shoulder, show the buckle under the cuff and extend the cloth beyond the viewport throughout the turn. Watch the silver bands through occlusion. In Hold and release, the left grip on the enemy stays green and the right stays violet after swapping.

## Shape the projectile and spell flipbooks

Keep flight and collision in `game/abilities/shared/spellbook.gd`. In each `effects` variant, point `VFX_<Variant>_Bolt.tscn` along local âˆ’Z. Keep `Plasma` local and `TrailingEmbers` in world space. A short fiery tail should leave the crosshair clear. Aim the impact's +Z along the surface normal. Use `rim_plane` to fold the flash around a second surface at corners.

- Keep `game/characters/witch/hands/art/TEX_LegacyHand_Art_Hellfire.png` and `game/abilities/shared/textures/TEX_Spell_Hellfire.png` aligned. Read left to right across a 4 Ã— 2 grid. Green supplies intensity and alpha supplies coverage. Fingers, crown and tail run at 15, 17 and 19 fps respectively.
- For impacts use all twelve cells of the 4 Ã— 3 `game/abilities/shared/textures/TEX_Spell_Surge.png` sheet. Read `docs/impact-prompts.md` before repainting it. Use broken, asymmetrical rolls of smoke with a bright core. Let the 4 Ã— 2 `TEX_Spell_Splinters.png` supply eight irregular flakes. Check the first flash, edge fold and cooling stain on the surface. The old radial eruption was rejected. Verify repeated hits with `tests/impacts.gd`.

## Example art prompt

> Paint eight monochrome flame silhouettes on transparent RGBA in four columns and two rows. Anchor each white root at the same bottom centre. Split the tapering tips, curl them sideways, then return smoothly to frame one. Keep the edges clear. Omit glow, lettering and borders.

## Verify without pointer capture

Run `godot --headless --path . --fixed-fps 60 --script res://tests/verify.gd -- --test-no-mouse-capture`. For rendered checks, use `tests/capture.gd` with Forward+, the same flag and fixed frame rate. Drive `player.trigger()` directly. Compare arrival, charge, release and impact at native and Retro settings. Check overlapping casts, cancellation, one combined projectile, wrist continuity and impacts on floors and walls.
