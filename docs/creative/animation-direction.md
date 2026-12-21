# Character animation in first person

Read the action from the hands and the victim together. In the [sleeved Undertow study](../images/undertow-pose.png) the shallow palm seems to carry the Warden. The boots clear the floor, the arms drop and the chest arches back. A hand held high and flat toward the camera would read as a stop sign. Compare the [enemy response](enemy-direction.md#how-the-grip-works-in-play) before changing the gesture.

## What moves

- **Weight** comes from travel. In [Witch](../../game/characters/witch/witch.gd), resolved ground distance drives the stride. Camera dip, step sound and free wrists meet at contact. Standing against a wall should quiet the gait. [Takeoff and airborne](../../game/characters/witch/ANL_Witch_Locomotion.tres) scale with flight time. Landing begins on collision. A casting hand continues its own action through a jump.
- **Anatomy** comes from the [painted rig](../../lab/hand_library/painted_rig/README.md). Blender establishes silhouette and overlap. Match Idle for brushwork, shadow and nail highlights. The right side reflects the left once with a violet rim in place of mint. Preserve each wrist's own motion, anchors and fittings.
- **Pose changes** describe new overlaps. Use a fresh registered painting when fingers hide one another in a fist. For smaller movement keep the palm stable and articulate only the visible joints. [Motion](../../game/characters/witch/atelier/wrist_motion.gd) interpolates wrist matrices between samples and finger angles within a drawing. It holds the drawing until its next key.
- **Timing** belongs to each wrist. Combined and the Training Ground paired trials each share a clock across the wrists. Loop the held interval, emit each action marker once and blend out from the sampled wrist on release. [Atelier](../../game/characters/witch/atelier/atelier.gd) connects those events to spells. Keep the center clear. The [cast camera](../../game/characters/witch/camera/cast_camera.gd) adds tension while Eye still aims.

## Read the silhouettes

Numbers are one-based Flipbook samples and seconds on the [baked tracks](../../game/characters/witch/atelier/BAKE_WitchMotion.json). Hold length in Play depends on input.

| Gesture | Visible beat and reason |
| --- | --- |
| Quick Cast and Charged | Open out of Clasp or Channel and push forward. Quick Cast releases at 0.115. The [single charge](../../lab/hand_library/README.md#single-charged-cast) gathers on its own side, leaving the other wrist free. Combined brings both hands to one launch. |
| Sustained and [Ward](../../lab/hand_library/README.md#ward) | Push keeps the stream aimed from Emit. Ward needs a distinct straight index and hooked middle finger. Rotate the same sign through frames 46–52, relaxing hook and thumb. The separate return drawing kinked the index. |
| [Snap](../../lab/hand_library/README.md#snap) | Retired from Play and active Atelier views. Retain the source tracks, frame 12 (0.335) and the ring occlusion for archive compatibility only. |
| [Rimebind](spell-design.md#rimebind) | Quick Cast on either wrist. Gather a sliver at Push as the fingers open. Fire once at 0.115, then recover within the 0.300 clip. Hold for the same single launch. |
| [Invocation](../../lab/hand_library/README.md#invocation) | Dip and lift an open palm at Invoke (0.485). Spread four fingers on frames 22–39. A second painting changed thumb volume and a fist suggested Undertow. |
| Grasp | Reach over the knuckles at 0.115, Catch at 0.180, Curl at 0.430, Squeeze at 0.680. The first closed fist lands on Crush at frame 29 (0.855). Reopen through Squeeze and Curl. A tap plays through. |
| [Undertow](../../lab/hand_library/README.md#undertow-revision) | Reach → Turn Edge → Turn Palm. Hold the same painting from Catch at frame 7 (0.150) through Release. Only the wrist moves. Palm Closing starts at 57 (1.759), Palm Closed at Crush, 59 (1.820). Reopen through the same palm, edge and reach. |

## Paired gesture studies

F6 in [the practice hall](../../game/environments/training_ground/LVL_PracticeHall.tscn) keeps the rising Twin stroke separate from the owner-approved forward drive on 5 and 6. Preserve the draw, opening and lock timing when tuning the camera. The mixtures on 3 and 4 await review. Press Z between casts for hands alone, then for 40% speed. See [baking and tests](../../lab/hand_library/README.md#training-gesture-trials).

| Keys | Preparation | Release |
| --- | --- | --- |
| 1 tap, 2 hold | Twin Push. Retract in Grasp Curl. Fingertips tremble during the optional hold. | Rise through Reach to Push. Impact at +110 ms. |
| 3 tap | Grasp Push. Reach, squeeze, close and reopen to the exact Twin brace. | Twin release and recovery |
| 4 tap | Seal Push. Left palm rolls up during the lift while the right index signs Ward. Fold the grip only after the palm turns away. | Original short Level exit (+96 ms), isolated from 5/6 |
| 5 tap, 6 hold | Level Push. Gather, then pull the curled hands back to the edges over 250 ms. | Open at +83–100 ms, reach Impact at +167 ms and sustain contact for 203 ms. |

Use the owner's first-person example for timing and travel. Keep the Witch's painted proportions. At 30 fps the drive takes five frame intervals. Track the cuff as it enters from the bottom corners and continues forward after the fingers open. The earlier study pinned the hand center and moved the wrists only 23 pixels vertically. The approved drive exposes about 157 more pixels below each wrist on a 720p canvas while the fingertips stay near the same height. Review in motion with sleeves and bare arms.

Keep depth and height independent. Track a point on the back of each hand as the wrist rolls and scale decreases. A fixed wrist pivot alone lets the center climb. For Seal, keep the wrist over the elbow, avoid an inward slide and hold one apparent scale while the palm is visible. The full standalone Invocation remains separate. Turn Edge belongs to the brief roll through profile, never to the push itself.

Each mixture has an authored bridge into a compatible brace. Compare the join, nail direction, apparent volume, sleeves and idle recovery at normal speed and slowed down. [Phase composition](../cast-authoring.md#reuse-a-gesture) joins tracks on a clock. It cannot infer missing anatomical poses.

## Reference gesture trials

In F6 compare the three tap trials at normal speed before using Z for slow review. Times are milliseconds at default speed. Use the slow reference takes for finger order and the quick ones for acceleration. Keep the 5/6 drive independent.

| Key | Motion and action marker | Return to Idle |
| --- | --- | --- |
| U / I · Alt Cast | Take one wrist low, cup the weight and open on the rising arc. Cast at 395 during Turn Palm, keep rising palm up to 462, roll over the top through Edge at 490 and let the fingers drop after the wrist. | 914 |
| 8 · Double Crush | Use Grasp Curl from 119 through 420, including the drive at 360. Channel makes a false triangle here. Pass through Squeeze into both fists on Impact at 450. Keep the squeeze until 700. | 980 |
| 9 · Stretch | Clench at the center, test the resistance, take up slack. Pull at 455 and break at 522. Bring the wrists together at idle scale, then carry them to the edges before opening. | 960 |

Live uses existing bolts and a pressure wave to show timing. These trials add no gravity, target binding or dismemberment rules. [Rebuild the three clips](../../lab/hand_library/README.md#training-gesture-trials) and check [the rendered trials](../verification.md#f6-paired-gestures).

## Revise and review

1. Edit Grasp [left](../../lab/fingers/grasp/hand/left_wrist.tres) or [right](../../lab/fingers/grasp/hand/wrist.tres), Undertow [left](../../lab/hand_library/corrections/undertow_left.tres) or [right](../../lab/hand_library/corrections/undertow_right.tres). Move a contact drawing with its marker. Follow the [full export](../hand-atelier.md#full-export) through paired preview regeneration. The [exporter](../../tools/hand_axes/animation_export.gd) still samples some study scenes. Their old input rules are historical.
2. Scrub before, on and after contact in Bare, Gear and Game. Compare both hands at 1280 × 720, with jewelry and Retro toggled separately. For Undertow, lowering the arm alone left the wrong roll. Measure inward from each outer edge at default framing. Aim for thumb (327, 403), palm heel (335, 593) and a 26.7° inward downward slope to the little nail. Check cuff contact, nail gaps, the passive wrist and the bottom crop throughout the loop.
3. Follow [verification](../verification.md#playable-hand-atelier) for locomotion, motion, camera, inputs and Play. R rehearses the lens and hands with combat paused. Verify the actual hit in the dungeon. Keep the [owner's notes and fits](../../tools/hand_axes/README.md#keep-feedback) across revisions. Earlier drawing approvals do not establish approval of new movement or equipment.

## Pose regression details

Compare mean wrist scale and actual field coverage with the [framing check](../verification.md#f6-paired-gestures). A charge can come close if it leaves the target visible. For a tear, build force from wrist displacement and timing. Enlarging the fists by 26% made Stretch crowd the camera.

The [Tri Push study](../../lab/hand_library/painted_rig/README.md#tri-push-study) was retired after gameplay review. Keep it outside the playable set.

In the [painted rig](../../lab/hand_library/painted_rig/README.md), follow the 15 gray guides for framing and overlap. Use `masters/rest_left.png` for paint. Reflect once in `pose-source.js` with violet right light. Protect both rims in `shadow-ink.js`. Preserve independent timings and `pose-fits.json`. Check the rig with `tools/hand_axes/check_blender.py`. Compare both drawings, affected clips and paired playback with G and V.

Keep Ward's sign on frames 10–52. Check the locked index and nail on 46–52. For archive Snap only, compare Press and Strike on frames 11–13 at the same wrist. Check thumb, bent middle and hidden ring. Invocation turns from Rest via Turn Edge and Turn Palm and back. Compare thumb, palm and wrist on 24–25 and 33–34. In Undertow compare the projected thumb, palm heel and finger line with the original sleeved hold at 1280 × 720. Run [motion](../../tests/atelier_motion.gd) and [Atelier](../../tests/hand_atelier.py) including `check_ward`, `check_snap` and `check_turn`.
