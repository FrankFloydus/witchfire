# The Emerald in motion archive

> Archived study at `0d917c1`. For current gameplay open [Play](../../../game/environments/catacombs/LVL_Main.tscn) with F5. The instructions below document the old study.

The owner chose [painted 2D hands](../../painted_casts/README.md) after comparing pose and contrast in a dark room. The old [gameplay link](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/hand_rig/casts/play.tscn) now opens the painted version. Use the scenes below only for the archived study. The game continues to open its original hands. This experiment changes the visible left hand and keeps the existing right hand, player, encounter and projectile code.

## Play the dungeon

Open [rig_play.tscn](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/hand_rig/casts/rig_play.tscn) and press F6. Right mouse casts green Witchfire. Hold both mouse buttons, then release to cast the combined spell. **K** swaps the left hand between the two-layer sprites and the original drawing at the current animation time. **E** toggles the emerald on the experimental hand. **V** toggles Retro. **R** opens the normal Retro settings. The map and new dungeon commands still work.

## Compare the two performances

Run [compare.tscn](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/hand_rig/casts/compare.tscn) with F6. The left pane uses [the original player hands](../../../game/characters/witch/hands/SCN_LegacyHand_Hands.tscn). The right pane attaches [arm.tscn](arm.tscn) under the left wrist. Both panes sample the actual wrist tracks, the same time and the same lighting reference. The small outgoing orb previews handoff at the gameplay marker. Use the dungeon for projectile flight, partial charge and collision.

| Control | Effect in the comparison |
| --- | --- |
| 1 or 2 | Restart Witchfire or the full charged cast |
| Space or timeline | Pause, play or scrub |
| Left and right | Step one rendered pose, 20 ms |
| S | Quarter speed |
| M | Seek the gameplay Release marker |
| Home or End | First or final pose |
| F | Toggle flames, spell light and orb |
| E | Toggle the baked ring layer |
| V | Switch between the left-hand crop and both wrists |
| R | Toggle Retro across both panes |

## Edit and export

Open [LeftCasts.blend](../source/LeftCasts.blend) in Blender 4.2. Select **Sorceress** in Pose Mode and choose the Action in the Action Editor. Frame 1 corresponds to time zero at 100 fps. Stay in camera view to judge the silhouette and rotate out to check the finger webs. The camera covers 288 mm at 576 pixels. The single rigid jewel belongs to `Middle.01.L`. `Bracer.L` keeps the forearm, sleeve and cuff steady while the hand rolls. The raised index occludes the middle finger during Channel. Leave that overlap intact.

| Action | Blender keys | Timing in Godot |
| --- | --- | --- |
| Witchfire | Rest 1, Clasp 5, Release 12.5, Recover 18, Catch 26, Rest 31 | 0.30 s, launched at 0.115 s |
| Charged | Rest 1, Channel 25, Draw 50, Suspension 72, Charged 84, Windup 87, Release 95.5, Recover 101, Rest 119 | 0.83 s charge and 0.35 s push, launched at 0.945 s on full charge |

The Actions articulate the fingers and turn the palm. Godot retains the wrist travel, scale, roll, aim and gameplay launch timing. The Blender pose markers label whole frames. Subframe keys specify the push apex. Gameplay reads the [Release markers](../../../docs/legacy-hands.md) independently. If you retime these clips, update the sample layout in [sprites.gd](sprites.gd) and the phase boundaries in [arm.gd](arm.gd).

Save the edited Blender file and run these commands from the project root. Preview the final lighting with the Godot [skin](skin.tres) and [emerald](../materials/emerald.tres) materials. The material assigned in Blender is an authoring guide. [casts_export.py](../source/casts_export.py) reads the saved Actions without resaving your file. [casts.py](../source/casts.py) rebuilds the study from the idle master and overwrites both spell Actions. Reserve that script for deliberate reconstruction.

```sh
blender -b lab/hand_rig/source/LeftCasts.blend --python-exit-code 1 -P lab/hand_rig/source/casts_export.py
blender -b lab/hand_rig/source/LeftCasts.blend --python-exit-code 1 -P lab/hand_rig/source/casts_check.py
godot --headless --path . --import
godot --path . --rendering-method forward_plus --resolution 1280x720 --fixed-fps 60 --script res://lab/hand_rig/casts/bake.gd -- --test-no-mouse-capture
godot --headless --path . --import
```

[bake.gd](bake.gd) takes 16 Witchfire and 60 Charged samples at 50 fps. The latter use two pages. Each hand tile is 576 × 576 with the original wrist at (207, 331). A second pass isolates a depth-tested ring in a 96 × 96 tile. Its integer origin and the five projected nails travel in [anchors.tres](sheets/anchors.tres). The shared [sprite scene](sprites.tscn) reads one index for both layers. The [arm](arm.gd) attaches the original flame atlas at the projected nail tips. Game lighting scales the baked key using the nearby lamps and a reference normal. It approximates the painted relief on the original hand.

## Review

Follow [verification](../../../docs/verification.md) for the automated checks. Compare at full speed before stepping through the wrist, proximal joints, thumb contour and nail tips. Inspect the dry cast with F and the silhouette at full power in both display modes. The painted reference switches drawings abruptly and changes ring placement. The new hand articulates between poses and wears just the middle ring. The lost ink contrast and altered silhouette ruled this study out for gameplay.
