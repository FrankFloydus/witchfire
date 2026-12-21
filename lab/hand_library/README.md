# Bare painted hands

[Current paintings and Blender guides](painted_rig/README.md) · [Manifest](painted_rig/poses.json) · [Hand Atelier](../../tools/hand_axes/README.md) · [Playable Atelier](../../docs/hand-atelier.md)

The Atelier uses `painted-rig-v1`. Fifteen painted left hands supply 30 drawings. The [right hand](../../tools/hand_axes/pose-source.js) reflects the left once and turns its mint edge violet. The two sides retain separate motion and gear fits. Check them together in Drawings and in the paired Game preview. Classic gameplay keeps its [asymmetric hands and fixed violet sleeves](../../game/characters/witch/hands/art/bare/TEX_LegacyHand_Bare_Hands.png).

## Build and check

Follow the [Atelier build](../../tools/hand_axes/README.md#build). The [motion exporter](../../tools/hand_axes/animation_export.gd) checks that the 24 timelines cover all 30 drawings. The [Game sampler](../../tools/hand_axes/game_preview.gd) records both wrists for 22 clips, omitting the two isolated Idle views. The [packager](../../tools/hand_axes/atelier.mjs) checks the paintings and [120 jewelry anchors](../../tools/hand_axes/pose-fits.json). After a track edit, refresh the [playable snapshot](../../docs/hand-atelier.md#editing) and resample Game from the updated motion.

Keep skin free of gear, fabric and tattoos. Use the gray guide for anatomy and the [original Idle](masters/rest_left.png) for paint and lighting. Preserve nail tips, finger gaps and overlaid shadows. The [contour pass](../../tools/hand_axes/shadow-ink.js) protects the colored rims. The old internal ink paths follow different silhouettes. Check each affected clip in Bare, with gear (**G**) and in Retro (**V**). The new paintings, movement and fits await review.

The numbers below refer to Flipbook frames. Blender frames identify individual source poses.

## Training gesture trials

Run these in order after changing the [paired gestures](../../docs/creative/animation-direction.md#paired-gesture-studies) or re-exporting the source wrist clips.

```sh
python -B lab/hand_library/twin_push/bake.py
python -B lab/hand_library/twin_push/level.py
python -B lab/hand_library/twin_push/mixes.py
python -B lab/hand_library/twin_push/drive.py
```

The first two bake the rising stroke and Seal's original short exit under [twin_push](../../game/abilities/shared/twin_push/). The third reads `game/characters/witch/atelier/BAKE_WitchMotion.json` and the release entries to finish Grasp and Seal on their exact brace poses. The last bakes the independent `BAKE_TwinPush_Drive*.json` tracks shared by 5, 6 and 7. Keep `BAKE_TwinPush_LevelRelease.json` and `BAKE_TwinPush_LevelRecovery.json` on 4. Recheck source keys after any changes to Grasp, Invocation or Ward. These tracks are independent of the web clip count. Curl uses distal joints from `hand_paint.gd` only on keys with finger rotations. Original rigid Grasp keys retain their painting. Check [the F6 comparison](../../docs/verification.md#f6-paired-gestures) before changing any shared phase.

The independent F6 tap trials use the same wrist coordinates. Run `python -B lab/hand_library/twin_push/arc_triangle.py` for Alt Cast and `python -B lab/hand_library/twin_push/crush_stretch.py` for Double Crush and Stretch. They write three full tracks directly under [shared](../../game/abilities/shared/). Run [gesture_trials](../../tests/gesture_trials.gd) after either bake. Keep the timing markers with their visible poses.

Double Crush and Stretch center at 300. Existing combined tracks keep 360. Use the [framing report](../../docs/verification.md#f6-paired-gestures) before changing a wrist scale.

## Ward

The [left](ward/left.tres) and [right](ward/right.tres) tracks each run for 1.86 s over 57 samples. Raise at 0.10 s takes Rest into the sign. Ward at frame 10 (0.30 s) uses the intact painting. Hold at 0.43 s and Lower at 1.43 s share a wrist transform and finger angles. Index, middle and thumb move on separate curves in that loop. A final reach at 45 leads into a fast pull. Frames 46–52 rotate the whole sign and its fittings around the wrist with the Palm track. Keep Index at zero while Middle and Thumb relax. Recover at 53 (1.70 s) returns to Rest.

Use [Ward Seal](painted_rig/15_Ward_Seal_L.png) throughout the gesture. A separate painted return introduced a kink in the index. Compare frames 46–53 on both sides with `check_ward` in [the browser tests](../../tests/hand_atelier.py).

## Snap

Retired from active selection. These records are for existing saves and regression checks only.

The archived tracks are the [left](snap/left.tres) and [right](snap/right.tres) tracks independently. In each 0.66 s cycle Rest frames 1–3 lead into Press at 4 and Tension at 9. On frame 12 (0.335 s) the middle finger drops past the thumb. Keep the index extended and key **Snap** to that first strike drawing. Recoil follows at 14 and Rest returns at 18. The two original Idle endpoints match.

[Press](painted_rig/13_Snap_Press_L.png) and [Strike](painted_rig/14_Snap_Strike_L.png) are complete paintings. Compare frames 11–13 at the same wrist scale. Check the gap between the index and thumb, the bent middle finger behind them, its hidden ring and the cuff position with `check_snap`.

## Invocation

The editable [left](invocation/left.tres) and [right](invocation/right.tres) tracks run for 1.68 s each. Grasp Reach added a second gesture, and a closing fist made the summon read like Undertow. Start the turn from Rest on frame 4. Use only a brief profile on frames 6–7 and 46–47. Settle directly into Rest from frame 48. Keep Turn Palm open during the dip, lift on **Invoke** at 0.485 s, open the four fingers over frames 22–39 with **Spread** at frame 27 (0.785 s) and settle by frame 40. Keep the thumb clear of the lower edge.

Frames 8–45 share the same [Turn Palm](painted_rig/10_Turn_Palm_L.png) drawing on each side. The [renderer](../../tools/hand_axes/painting.js) rotates four rigid finger segments beyond the rings around their registered joints using the sampled Godot angles. Keep the thumb, palm, wrist and forearm fixed in local coordinates. Check frames 24–25 and 33–34 against a rigid stamp with [the browser test](../../tests/hand_atelier.py). The archived [Palm Spread pair](invocation/spread.json) changed thumb volume even with a matching forearm. Keep it out of playback and Drawings.

## Single charged cast

Edit the [left](single_charge/left.tres) and [right](single_charge/right.tres) Godot animations separately. Each uses its own Rest → Clasp → Channel → Push → Clasp → Rest drawings and gear anchors. Keeping the active wrist on its own side leaves the other side free for a second spell. Each hand uses its own timing for the small finger movements during Channel.

Both tracks run for 2.42 s. Gather starts at 0.17 s, Charged at 1.00 s and Windup at 1.77 s. The hand opens at 1.88 s, reaches Release at 1.94 s and recovers from 2.04 s. Check the return through Clasp at 2.17 s for a sudden wrist drop before Rest at 2.29 s.

## Undertow revision

The [left](corrections/undertow_left.tres) and [right](corrections/undertow_right.tres) tracks independently key absolute wrist position, rotation, uniform scale and pose. Go from Rest through Grasp Reach and [Turn Edge](painted_rig/09_Turn_Edge_L.png) to [Turn Palm](painted_rig/10_Turn_Palm_L.png). Keep that painting rigid from Catch at 0.150 s until Palm Closing begins at 1.759 s. Only the wrist moves during Hold. Palm Closed lands on Crush at 1.820 s. Return through Palm Closing, the same Turn Palm, Turn Edge and Grasp Reach to Rest.

Compare the projected hold in [the original dungeon trial](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/fingers/undertow/play.tscn) at 1280 × 720. The [wrist check](../../tests/atelier_motion.gd) measures each side inward from its outer edge. At the default framing, aim for a thumb near (327, 403), a palm heel near (335, 593) and a thumb-to-little-nail line sloping 26.7° down toward the center. Check the whole loop with tremor and the transition to Crush. The [chosen right palm](../../docs/images/undertow-pose.png) remains the gesture reference.

## Earlier paintings and registration

[Rest pair](masters/rest_pair.png) · [Left](masters/rest_left.png) · [Right](masters/rest_right.png) · [Earlier manifest](poses.json)

These files document the previous asymmetric library. The owner accepted the forearm treatment and the four [Turn Edge and Turn Palm drawings](corrections/turn.json) in that set. The scripts below reproduce the archive only. Keep the old [Snap](snap/snap.json) and [Ward](ward/ward.json) records for timeline compatibility. See the [Snap source](snap/source/prompt.md) and [Ward source](ward/source/prompt.md) for the earlier selection process.

The library build pins the 1812 × 868 [Rest painting](source/rest.png) by digest. The [skin swatch](source/forearms.png) came from two forearm crops and the full reference in ImageGen. Separate wrist masks retained 20% of the central strokes to soften raised veins while preserving opacity, outer lights and hand pixels. To reproduce this set, run at the repo root with Godot 4.8.

```sh
godot --headless --path . --script res://lab/hand_library/build.gd -- --test-no-mouse-capture
godot --headless --path . --script res://lab/hand_library/captions.gd -- --test-no-mouse-capture
```

Open `proof/hand_library/forearms.png` for the before/after comparison and `proof/hand_library/poses.png` for all pairs. The build reopens every individual PNG, checks every alpha value and every pixel on the hand side of the cut line, and records the output hashes. Check wrist transitions at full size. Keep the review status scoped to this treatment only.

| Source sheet | First row | Second row |
| --- | --- | --- |
| rest | Rest | |
| cast | Clasp | Push |
| channel | Channel | |
| grasp0 | Grasp Reach | Grasp Curl |
| grasp1 | Grasp Squeeze | Grasp Crush |
| turn0 | Turn Back (retired) | Turn Edge |
| turn1 | Turn Palm | Reference only |
| palm0 | Palm Open (retired) | Palm Curl (retired) |
| palm1 | Palm Closing | Palm Closed |

Each row reads left then right. Rectangles in the manifest use the native sheet coordinate system. Bottom gutters were trimmed per drawing. The preliminary Rest registration script only writes the historical pose reference to the ignored proof folder. See [the prompts](prompts.json) for the generation record.

The [earlier revision](undertow_v2/revision.json) records 12 drawings and their base hashes. The [open-palm generation record](undertow_v2/prompts-right.json) uses the [reference crop](undertow_v2/pose_reference.gd) and Rest lighting. The [other generation records](undertow_v2/prompts-other.json) preserve the earlier fingertip trials.

To reproduce the earlier registration, run these after the base build.

```sh
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://lab/hand_library/undertow_v2/register.gd -- --test-no-mouse-capture
godot --headless --path . --script res://lab/hand_library/corrections/register_turn.gd -- --test-no-mouse-capture
```

The first script compares each protected palm and forearm with the base PNG. Inspect `proof/hand_axes/undertow-registration.png` and `proof/hand_axes/undertow-fingers.png`. The second checks the Rest source, earlier turn digests and protected wrist pixels before blending the overlap.
