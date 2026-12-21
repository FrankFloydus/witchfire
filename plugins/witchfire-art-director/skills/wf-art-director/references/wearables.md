# Witchfire fitting recipe

## Bare Atelier

Use [Drawings → Gear](../../../../../tools/hand_axes/README.md) to compare the mint left and violet right together. The [painted library](../../../../../lab/hand_library/painted_rig/README.md) reflects the artwork once. Fit each hand independently with the [120 anchors](../../../../../tools/hand_axes/pose-fits.json) across 30 drawings. Start with Domani for judging roll. A back-facing setting exposes its band, and an occluded finger can disappear behind the foreground. Preserve the owner’s corrections when exporting to the [Play](../../../../../docs/hand-atelier.md#editing). Check migrated traces and native pixel offsets on the current paintings.

During [Ward](../../../../../lab/hand_library/README.md#ward) the rings and cuff turn with the entire sign through frame 52. [Invocation](../../../../../lab/hand_library/README.md#invocation) reuses Turn Palm fittings throughout the lift. The archived Palm Spread axes belong to different fingers. Inspect both [Snap](../../../../../lab/hand_library/README.md#snap) paintings for cuff continuity, the middle ring behind the index on Press and its disappearance on Strike. Use each drawing's current thumb axis.

Start glove work with the [fingerless overlay procedure](../../../../../docs/gloves.md). For Kidskin, Mourning Lace, Serpent and Chapel, paint material inside the original hand alpha. Require zero alpha differences and identical sampled static nails. Inspect flexed nails in Play. Trace proximal finger openings in `game/characters/witch/atelier/gloves/glove_cuts.gd`. Preserve the original tips, folded fingers, nails and rim. Verify `tests/glove_overlay.gd` against bare before reviewing the paired Play shot. Linen Wraps remain unchanged.

Fit both sleeves in **Robe** (5). Keep the cloth independent of the cuffs. A silhouette must read from the wrist even with the jewelry hidden. Vary cut, flare, fabric weight and direction of the folds. A new emblem on a repeated flared sleeve is insufficient. Give each base its own native palette and a named detail near the upper seam. Keep custom dye reversible. Use ritual fabric with small dark iron accents instead of chain armor. Trace the front seam where needed in `tools/hand_axes/robe-seams.js`. A rear lip or hollow drawn across the arm is a perspective error. Inspect all worn pages without bracelets. Compare upper silhouettes with `tests/atelier_native_robes.py` and inspect the Rest and Ward samples from `tests/robe_bases.gd`. Give legendary designs a dedicated silhouette and fixed palette. Check Rest, Turn Edge, Turn Palm, Ward and a closed fist in native and Retro. Preserve mint on the left edge and violet on the right, clear gray matte and test every animated hem with `tests/atelier_hem.py`. Follow the [sleeve recipe](../../../../../lab/robes/wide/README.md) and [painted settings](../../../../../lab/ring/art/README.md). Use sleeve Roll to turn folds toward the thumb without changing the hem or the cuff. Each model has its own global adjustment plus individual drawing and slot corrections. Preserve both on re-export with `tests/atelier_equipment.py`.

Approval of the earlier Turn Edge and Turn Palm drawings belongs to the archive. The current paintings and fits await review. The [Undertow wrist tracks](../../../../../lab/hand_library/README.md#undertow-revision) move each painting and its gear together. Reuse each hand's Turn Palm fits throughout Hold and on return. Check middle-finger contact and cuff alignment. Keep fit corrections local to the piece.

## Animated Atelier gear

Read the [robe effects](../../../../../docs/robe-effects.md) or [jewelry effects](../../../../../docs/jewelry-effects.md). Put the readable event near the wrist. Verify with G in Idle and Ward before checking it with a cuff. A glow must be removable. Preserve the untouched painting and keep the effect preference independent of the fit. Use the same tangent and foreground clip as the setting. Use the full inverse sleeve profile for effects on cloth. An affine approximation lets details slide off at high roll. Check ±45° and ±60° in [the motion test](../../../../../tests/atelier_relics.py), then verify the game override with J and compare in Retro.

## Classic fitting lab

Use the archived [finger traces](../../../../../lab/ring/README.md#trace-the-finger-axes) only with the matching 19 views. All six mixed placements were rejected. A traced segment gives the projected direction only. Inspect band contact, depth, roll and occlusion independently, especially on the thumb. Wait for explicit owner review of a fresh sample before extending any fit.

Historical studies in this section and below refer to revision `0d917c1`. Use the web fitting workflow above for current gear. Use `bench/bench.tscn` for all six sockets and `wardrobe_trial.tscn` for the full set. See `lab/ring/README.md` for controls. Keep `game/characters/witch/hands/art/` untouched. The painted base includes the fixed violet sleeves and both unmarked hands. Each pose has a local approximation of the bone and skin surface. Apply jewelry before lighting.

For the original emerald use `lab/painted_casts/compare.tscn`. Skip the entire middle cleanup mask in Rest, Clasp and Push while equipped. Keep the overlap protection against adjacent patches. A smaller exclusion around the stone leaves a ring of altered skin along the silhouette. Use `tests/painted_comparison.gd` to compare against the original game shader. Inspect the visible part of the ring behind the index in Channel.

Rest defines the ring identities in the left full set. Fit the thumb on the straight segment under the band in every drawing, including Rest. Follow the pink Rest and orange Clasp annotations retained as THUMB_BONES in tests/painted_comparison.gd. Inspect proof/painted-thumb-axis*.png for band contact, foreshortening and occlusion. The fingertip turns independently. Reuse fits by drawing and side across clips. K sets `painted_set` with `show_original` off. Press K in the comparison to verify all four poses. The silver band must stay on the index, the emeralds on the middle and thumb. Clasp and Channel require replacing the raw index stone and matching the relief before lighting. Push has two surplus bands to remove. Inspect `proof/painted-set-channel.png` with flames off so green spell light cannot hide a stone swap.

## Establish a finger slot once

1. Inspect `docs/images/fitting.png` and `docs/images/kit-match.png`. Use `docs/images/ring-compare.png` to see the original emerald. The matching test uses six Domani stones. Identify the thumb first. The hand on the player's left has the green rim. X grows inward from each outer edge. Measure Y from each pose's top. See [the pose table](hands.md) for offsets. For Channel use the native 1672 × 941 pixels, never the displayed size.
2. Select `slots/left.tres` or `slots/right.tres`. The middle, index and thumb have independent fits. In the corresponding fit set `base` at the first knuckle and `tip` at the next joint on the same straight segment. A bent nail gives the wrong axis. Set `at` to slide from base to tip. Match band centre before sizing.
3. `wrap.x` is the radius in native pixels. `wrap.y` rolls the face around that axis, with zero looking at the camera. `wrap.z` tilts the cylinder in depth. Check which rim of the band shows and which side of the finger carries the setting. The thumb needs its own axis. Compare each hand separately. Draw the long axis of the face along the bone and foreshorten its width on the turn.
4. `middle_fit.gd` and `finger_projection.gdshaderinc` share this basis. Keep the centre plate rigid and let thin side ornamentation wrap. In Channel, draw the middle behind the near index, then the thumb. Inspect each `behind_*` mask. The source painting moves the stone to the index in this pose. Never follow it there.

## Check the projection

Use the 3D segment to adjust roll and depth. Its orthographic view normalizes the radius. Check band size on the painting. In **Trace axis** draw through the intended long axis of the ornament. The tool subtracts the projected seat offset to locate the band centre and keeps the existing radius, roll and tilt. Both stroke directions preserve the fingertip end. Verify the shank with Band and the silhouette with Vesper. Save approved calibration explicitly. A trace cannot infer roll or depth from a single drawing. Run `tests/ring_proxy.gd` and `tests/ring_bench.gd` after projection changes.

## Make another design

Read a single prompt with `python tools/wf.py prompt vesper` or `prompt domani`. Inspect the corresponding face and receipt under `lab/ring/art/`. Generate a centred front elevation of the visible ornament on true alpha. Keep the shank separate. Change silhouette for a new family, for example a winged skull versus a faceted oval. Keep the artist's broad metal facets and contact shadow.

Duplicate `vesper.tres`. Set `face`, visible normalized `ink_extent`, `head_size` and `band_width` for a 37 px reference diameter. Set `rigid_fraction` near 1 for a jewel or lower for wings. For a plain band use `band.tres` with an empty face. Assign the design to a loadout slot. Its fit comes from that finger. A design should work without new coordinates in each pose.

## Cuffs

Wardrobe starts from the same unmarked hands and violet sleeves as gameplay. In `wardrobe.gdshaderinc`, `wear_cuff()` samples the metal and its relief from the registered original sheets only under the cuff mask. With all eight pieces off, verify an exact match to the base in Native and Retro. The older `cloth()` path belongs to the historical studies.

For another design, provide four registered wrist patches per side with color and relief. Use the source poses and sleeve lip as guides. Keep the rear edge hidden behind the wrist and the lower rim partly under the folds. Check the original tattoo tips stay hidden, the sleeve stays aligned and no bright fringe appears.

## Archived left mark

Both base hands are unmarked. The [A6 trial](../../../../../docs/images/a6.png) and `marks.tscn` remain available for historical comparison.

## Evidence

Run `tests/atelier_game.gd`, `tests/hand_settings.gd` and `tests/robe_glow.gd` as described in `docs/verification.md`. Review the wrist fits and six visible settings in Play. Keep both base hands unmarked.
