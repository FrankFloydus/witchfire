# Painted hands and spell effects

Use `player/hands/hands.tscn` as the playable reference. Match `docs/images/arrival.png` and `docs/images/charge.png` at 1280 × 720 before changing the artwork. The original Three.js calculations live in `atelier/catacombs/palms.js`, `bolt.js` and `shaders.js`. For rings and bracelets, follow [wearables.md](wearables.md).

## Paint and register each pose

Keep the first-person view over the backs of the hands. Separate all five digits through silhouette and overlap. Preserve the asymmetry of the thumbs, angular mauve skin planes, black crescent marks, plum claws and torn violet sleeves. Leave space around the reticle. At rest the fingers carry no floating lights.

Use `player/hands/art/hands.png` at 1024 × 1536. Each half is 512 pixels wide. Rest, Clasp and Push start at Y offsets 0, 500 and 1000. Their crop heights are 490, 490 and 530. Channel uses the separate 1672 × 941 `channel.png`. Register both sheets in 512-unit hand space. Measure X inward from each outer edge and Y down from the pose top.

| Wrist pivot | Left | Right |
| --- | --- | --- |
| Rest | 175, 275 | 175, 275 |
| Clasp | 175, 268 | 179, 279 |
| Push | 175, 316 | 169, 332 |
| Channel | 130, 364 | 127, 381 |

When repainting, check `wrist()` and the five nail positions in `fingers()` inside `materials/hand.gdshader`. Keep each half-resolution relief map registered. Red and green encode surface slopes, blue modulates shading. Preserve premultiplied output, nearest magnification and trilinear minification. `set_lights()` transforms world lights into camera space. The shader uses slots 3–22 and adds spell light from the palm. Channel reduces fingertip flame intensity to 18% so the silhouette survives the glow.

## Animate the handoff

Edit the AnimationPlayers in `left_hand.tscn` and `right_hand.tscn`. Key wrist position, rotation and uniform scale, switch pose discretely and animate heat. Left click drives violet Void on the right. Right click drives green Witchfire on the left. Each independent cast lasts 0.30 s. Holding both gathers one mint and violet sphere over 0.83 s. Both arms thrust forward during the 0.35 s release.

Move the orange `Release` marker from its default 0.115 s to change launch timing alone. For combined fire, use `Convergence` and `animation/orb.tres`. A missing marker or disabled `follow_release_marker` selects the method key. Read `get_launch_position(kind)` inside `fired(kind)` after the pose is applied. Check that the held orb disappears on that same frame.

## Finger study and jumps

Keep the trial under `lab/fingers/`. Use **K** to switch in the same scene. Only exposed tips have calibrated distal joints. Preserve nail length, gaps, palm and jewelry. Check `tests/fingers.gd` with Retro and normal sampling. Jump anticipation, suspension and landing use the separate `player/locomotion.tres`. Adjust the Head and the hand rig there. Use the wrist tracks for actual casting. Ground contact controls playback of the landing sound.

## Shape the projectile and spell flipbooks

Keep flight and collision in `spells/spellbook.gd`. In each `effects` variant, point `bolt.tscn` along local −Z. Keep `Plasma` local and `TrailingEmbers` in world space. A short fiery tail should leave the crosshair clear. Aim the impact's +Z along the surface normal. Use `rim_plane` to fold the flash around a second surface at corners.

- Keep the `hellfire.png` copies in `player/hands/art` and `effects/textures` aligned. Read left to right across a 4 × 2 grid. Green supplies intensity and alpha supplies coverage. Fingers, crown and tail run at 15, 17 and 19 fps respectively.
- For impacts use all twelve cells of the 4 × 3 `effects/textures/surge.png` sheet. Read `effects/impact-prompts.md` before repainting it. Use broken, asymmetrical rolls of smoke with a bright core. Let the 4 × 2 `splinters.png` supply eight irregular flakes. Check the first flash, edge fold and cooling stain on the surface. The old radial eruption was rejected. Verify repeated hits with `tests/impacts.gd`.

## Example art prompt

> Paint eight monochrome flame silhouettes on transparent RGBA in four columns and two rows. Anchor each white root at the same bottom centre. Split the tapering tips, curl them sideways, then return smoothly to frame one. Keep the edges clear. Omit glow, lettering and borders.

## Verify without pointer capture

Run `godot --headless --path . --fixed-fps 60 --script res://tests/verify.gd -- --test-no-mouse-capture`. For rendered checks, use `tests/capture.gd` with Forward+, the same flag and fixed frame rate. Drive `player.trigger()` directly. Compare arrival, charge, release and impact at native and Retro settings. Check overlapping casts, cancellation, one combined projectile, wrist continuity and impacts on floors and walls.
