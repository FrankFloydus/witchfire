# Painted hands and spell effects

Use `player/hands/hands.tscn` as the playable reference. Match `docs/images/arrival.png` and `docs/images/charge.png` at 1280 × 720 before changing the artwork. The original Three.js calculations live in `atelier/catacombs/palms.js`, `bolt.js` and `shaders.js`. For rings and bracelets, follow [wearables.md](wearables.md).

## Review the Bare paintings

Use the [painted rig](../../../../../lab/hand_library/painted_rig/README.md) for Hand Atelier. Match the gray guide's framing, overlaps, fingertip positions and gaps. Use the [Idle master](../../../../../lab/hand_library/masters/rest_left.png) for angular highlights, soft mauve planes, plum claws and the thin mint edge. Keep skin free of sleeves, tattoos, gear and raised veins. Blender supplies pose references. Verify the project copy with [check_blender.py](../../../../../tools/hand_axes/check_blender.py) after a source change.

One painting supplies both wrists. [Orientation](../../../../../tools/hand_axes/pose-source.js) reflects the right once and changes its mint rim to violet. The [contour pass](../../../../../tools/hand_axes/shadow-ink.js) protects both lights. Keep the archived internal ink paths off these new silhouettes. Inspect both hands together in Drawings, then step through every affected Flipbook clip. Compare the same frame with **G** for gear and **V** for Retro. Use Game for paired motion and the dungeon for dynamic lighting. Earlier approvals apply to the archived paintings only.

- In [Ward](../../../../../lab/hand_library/README.md#ward), preserve the tall index and hooked middle finger at frame 10. Rotate the same sign at the wrist with Index locked on 46–52. Let Middle and Thumb relax independently. Check the nail and wrist silhouette as Rest returns at 53.
- In [Snap](../../../../../lab/hand_library/README.md#snap), compare Press and Strike at a common wrist transform on 11–13. Check the thumb and nail profile, the gap under the index, the middle finger dropping behind the thumb and its disappearing ring.
- In [Invocation](../../../../../lab/hand_library/README.md#invocation), roll through Turn Edge in both directions. Use one Turn Palm for 8–45. Articulate only the four fingers beyond the rings. Compare 24–25 and 33–34 against a rigid stamp. The thumb and palm must retain their volume.
- In [Undertow](../../../../../lab/hand_library/README.md#undertow-revision), enter through Grasp Reach and Turn Edge. Keep Turn Palm rigid from Catch at 0.150 s until Palm Closing at 1.759 s and reuse it on return. Compare the projected thumb, palm heel and little fingernail with the [original hold](../../../../../lab/fingers/undertow/play.tscn) at 1280 × 720. Run [wrist playback](../../../../../tests/atelier_motion.gd) and check the middle finger, fittings and cuff underside in Retro.

The [24 timelines](../../../../../tools/hand_axes/animation_export.gd) and [22 paired clips](../../../../../tools/hand_axes/game_preview.gd) share the same 30 drawings. Verify both sides with [the browser tests](../../../../../tests/hand_atelier.py). Keep the [classic gameplay hands](../../../../../player/hands/art/bare/hands.png) asymmetric with fixed violet sleeves. The [two-robe trial](../../../../../lab/robes/README.md) remains archived.

## Existing gameplay atlas

Keep the first-person view over the backs of the hands. Separate all five digits through silhouette and overlap. Preserve the asymmetry of the thumbs, angular mauve skin planes and plum claws. The old crescent marks belong to the legacy atlas only. Leave space around the reticle. At rest the fingers carry no floating lights.

Use `player/hands/art/hands.png` at 1024 × 1536. Each half is 512 pixels wide. Rest, Clasp and Push start at Y offsets 0, 500 and 1000. Their crop heights are 490, 490 and 530. Channel uses the separate 1672 × 941 `channel.png` and its [clean copy](../../../../../player/hands/art/bare/channel.png). Register both sheets in 512-unit hand space. Measure X inward from each outer edge and Y down from the pose top.

| Wrist pivot | Left | Right |
| --- | --- | --- |
| Rest | 175, 275 | 175, 275 |
| Clasp | 175, 268 | 179, 279 |
| Push | 175, 316 | 169, 332 |
| Channel | 130, 364 | 127, 381 |

When repainting, check `wrist()` and the five nail positions in `fingers()` inside `materials/hand.gdshader`. Keep each half-resolution relief map registered. Red and green encode surface slopes, blue modulates shading. Preserve premultiplied output, nearest magnification and trilinear minification. `set_lights()` transforms world lights into camera space. The shader uses slots 3–22 and adds spell light from the palm. Channel reduces fingertip flame intensity to 18% so the silhouette survives the glow.

## Keep visible hands painted in 2D

Use `lab/painted_casts/README.md` for Witchfire and the shared charge. Preserve the green rim, the dark ink between fingers and the exact first-person pose. The rendered hand lost these details in dark rooms. Reuse an existing painted pose across timelines when the shape is unchanged. Register a new drawing once per pose. Apply equipment before lighting, in the same UVs as the original. Run `tests/painted_casts.gd` and the Forward+ pixel comparison in `tests/painted_comparison.gd`. Check the same instant in a dark room and in Retro.

## Archived 3D fitting study

Only revisit the archived rig on explicit request. See `lab/hand_rig/README.md`. Inspect a real open bind from the palm, side and back before fitting the player camera. An approved silhouette alone gives no depth information. Verify hinges, finger webs and nail beds on the actual mesh. Keep the middle finger's ring on its proximal bone and allow a separate bezel offset. Do not bend the anatomy to fit the painted stone. Run `alignment.py` and the full `motion_check.py`, export the saved Blender file, rebake both sheets and compare `proof/hand-2d.png` with `proof/hand-2d-retro.png`. A successful contact test still needs a visual review.

For the two archived Actions use `lab/hand_rig/casts/README.md`. Export edits from `LeftCasts.blend` with `casts_export.py`. Compare the full proximal and middle segments of the index in Channel and the curled thumb in Clasp. Matching the nail tip alone can hide a kink. The cloth uses a compensating forearm bone. Keep the crescent in dorsal UVs and the glint on the posed outer edge. Let the index obscure the mounted emerald. Use the same wrist track once, then check a 40 ms tap, a sustained charge, release and repeated attacks in `tests/play_casts.gd`. Compare `proof/cast-push.png` and `proof/cast-retro.png` after running `tests/hand_casts.gd` in Forward+.

## Animate the handoff

Edit the AnimationPlayers in `left_hand.tscn` and `right_hand.tscn`. Key wrist position, rotation and uniform scale, switch pose discretely and animate heat. Left click drives violet Void on the right. Right click drives green Witchfire on the left. Each independent cast lasts 0.30 s. Holding both gathers one mint and violet sphere over 0.83 s. Both arms thrust forward during the 0.35 s release.

Move the orange `Release` marker from its default 0.115 s to change launch timing alone. For combined fire, use `Convergence` and `animation/orb.tres`. A missing marker or disabled `follow_release_marker` selects the method key. Read `get_launch_position(kind)` inside `fired(kind)` after the pose is applied. Check that the held orb disappears on that same frame.

## Finger study and jumps

For the keyed Rest trial, edit `lab/fingers/idle/bones.tscn` and `right_bones.tscn` on their own painted crops. Keep ring seats weighted to Palm. Vary the leading finger and pauses as well as loop length. Compare 1.63 s and 3.17 s in `compare.tscn`, then check each cast leaves the other idle running in `play.tscn`. Run `tests/idle_fingers.gd` and `tests/idle_play.gd`. See `lab/fingers/idle/README.md` for the different equipment controls in the desk and dungeon.

For charge and movement use `lab/fingers/motion/README.md`. Preserve the two separate Channel drawings and their flame margins. Fade weights beyond each claw and keep the settings fixed to Palm. Follow the keyed gather, then alternate pressure on independent loops until release. Fade the grip by Open. Sample the walking and running fingers from actual ground travel. Follow Locomotion for lift, flight and contact. Check `tests/motion_mesh.gd` and `tests/hand_motion.gd`. In the motion dungeon press R for Preview charge. Compare the keyed grip at 100% speed and 0% tremor with the live default of 165% and 60%. Keep jewelry stationary and verify the release with `tests/channel_tuning.gd`.

Keep the older fingertip trial under `lab/fingers/`. Use **K** to switch in the same scene. Only exposed tips have calibrated distal joints. Preserve nail length, gaps, palm and jewelry. Check `tests/fingers.gd` with Retro and normal sampling. Jump anticipation, suspension and landing use the separate `player/locomotion.tres`. Adjust the Head and the hand rig there. Use the wrist tracks for actual casting. Ground contact controls playback of the landing sound.

For independent casts, use `lab/fingers/sustained/hand/preview.tscn` and the Push pressure loop. Keep the left Emit and right Release markers independent. Reproject both palms through the visible camera even under a 15° FoV pull. Aim from Eye. Verify both input orders in `tests/sustained.gd`.

When fingers disappear behind the knuckles, commission separate poses. The [Grasp brief](../../../../../lab/fingers/grasp/hand/brief.md) registers four paintings at the cuff. Keep a single visible hand layer including on a reversed release. Compare finger overlap and sleeve edges at Reach, Curl, Squeeze, Crush and the return to Clasp. Move gameplay markers and drawing keys together. Test each hand independently and while the other is held.

For a palm-up lift use the [chosen full frame](../../../../../docs/images/undertow-pose.png) and the [wrist registration table](../../../../../lab/fingers/undertow/hand/brief.md). Keep the opposite hand in view. Aim the fingers toward the reticle from the outside shoulder, show the buckle under the cuff and extend the cloth beyond the viewport throughout the turn. Watch the silver bands through occlusion. In Hold and release, the left grip on the enemy stays green and the right stays violet after swapping.

## Shape the projectile and spell flipbooks

Keep flight and collision in `spells/spellbook.gd`. In each `effects` variant, point `bolt.tscn` along local −Z. Keep `Plasma` local and `TrailingEmbers` in world space. A short fiery tail should leave the crosshair clear. Aim the impact's +Z along the surface normal. Use `rim_plane` to fold the flash around a second surface at corners.

- Keep the `hellfire.png` copies in `player/hands/art` and `effects/textures` aligned. Read left to right across a 4 × 2 grid. Green supplies intensity and alpha supplies coverage. Fingers, crown and tail run at 15, 17 and 19 fps respectively.
- For impacts use all twelve cells of the 4 × 3 `effects/textures/surge.png` sheet. Read `effects/impact-prompts.md` before repainting it. Use broken, asymmetrical rolls of smoke with a bright core. Let the 4 × 2 `splinters.png` supply eight irregular flakes. Check the first flash, edge fold and cooling stain on the surface. The old radial eruption was rejected. Verify repeated hits with `tests/impacts.gd`.

## Example art prompt

> Paint eight monochrome flame silhouettes on transparent RGBA in four columns and two rows. Anchor each white root at the same bottom centre. Split the tapering tips, curl them sideways, then return smoothly to frame one. Keep the edges clear. Omit glow, lettering and borders.

## Verify without pointer capture

Run `godot --headless --path . --fixed-fps 60 --script res://tests/verify.gd -- --test-no-mouse-capture`. For rendered checks, use `tests/capture.gd` with Forward+, the same flag and fixed frame rate. Drive `player.trigger()` directly. Compare arrival, charge, release and impact at native and Retro settings. Check overlapping casts, cancellation, one combined projectile, wrist continuity and impacts on floors and walls.
