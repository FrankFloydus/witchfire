# Grasp · Hold and release

> Archived study at `0d917c1`. For current gameplay open [Play](../../../game/environments/catacombs/LVL_Main.tscn) with F5. The instructions below document the old study.

Play [the dungeon](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/fingers/undertow/play.tscn) with **F6** in Godot 4.8. This is a separate timing study. [Original Grasp](../grasp/README.md) still closes automatically, with an early release to drop.

| Input | Result |
| --- | --- |
| Hold LMB while aiming at a creature | Turn the right palm up and lift one creature. Keep it suspended as long as the grip holds. |
| Release LMB | Curl the fingers and crush that creature as the fist shuts. A tap completes a single short lift first. |
| Hold RMB | Use the green stream independently. Try aiming at the Cantor with the Warden in the air. |
| X or Swap spells | Drop the victim safely and trade spells. Now hold RMB for green Grasp on the left and LMB for the violet stream on the right. |
| R during a lift or hold | Keep the captive in the air and tune the active spell. The dungeon keeps running. |
| R → Camera | Adjust FoV reduction, Camera shake and Shake frequency live. The initial values are 3°, 14% and 11 Hz. |
| R → Preview grasp from rest | Rehearse one lift, a full hold loop and the squeeze repeatedly without a victim. |
| R → Camera → Finger tremor | Set the strength of the grip. The slider also affects the two-hand charge in Motion and saves with tuning. |
| 1 / 2 / 3 | Original, Subtle or Expressive. Original disables the added tremor. |
| V | Switch Retro on or off. |

Each wrist keeps its color through a swap. In [play.tscn](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/fingers/undertow/play.tscn), edit Left Magic (green) and Right Magic (violet) on the root. The [palette](../../../game/abilities/undertow/undertow_palette.gd) follows each hand through the light, bindings on the captive, jet, contact and final magical flash. Blood stays red. A jet that kills the captive first earns one kill and its own flash.

The grip breaks behind cover, outside reach or when turning away. It never acquires a second creature mid-cast. Only a fresh press can catch a new victim. A successful crush consumes the target's remaining HP for this experiment. Keep that prototype rule separate from damage balance in the main game.

## Tune a live grip

Once the hand catches a creature, press **R**. You can release the mouse to move the sliders. Closing the panel then drops the captive unharmed. Keep the original mouse button down through closing if you want to finish the cast with a normal release. Opening the panel before Catch starts a harmless rehearsal.

The [camera](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/fingers/motion/tuning/channel_camera.gd) tightens during the lift and keeps a continuous rhythm across Hold loops. The other wrist can fire without doubling the effect. On release the shake fades over 75 ms and the field of view returns over 200 ms. The player's aiming ray stays fixed. Set either effect to zero to disable it.

The three camera settings save separately from Charged under `grasp_camera` in [data/tuning/TUN_Game.json](../../../data/tuning/TUN_Game.json) during editor playtests and in `user://tuning.json` in exported games. Both wrists use that profile. Finger controls and motion level remain shared.

## Edit the gesture

Open the [right](hand/preview.tscn) or [left](hand/left_preview.tscn) preview to scrub `grasp/crush` in AnimationPlayer. The [right wrist](hand/wrist.tres) and [left wrist](hand/left_wrist.tres) have independent position and rotation curves. Both use the same [turn](hand/turn.png) and [palm](hand/palm.png) drawings. Jewelry in these new poses is fixed. The [painting brief](hand/brief.md) records registration and prompt details.

| Marker | Seconds on the clip | Event |
| --- | --- | --- |
| Turn | 0.065 | Change from the original hand to the first of three rotation drawings. |
| Catch | 0.150 | Raycast once and begin lifting. |
| Hold | 0.460 | Start the open-palm loop. The fingertips flex on their own clock. |
| Release | 1.660 | End the repeating interval. On button up, join the closing gesture from the current wrist transform. |
| Crush | 1.820 | First fully closed painting. Trigger the kill, rupture sound, veil collapse and recoil. |
| Recover | 1.970 | Unfold, roll back and return to idle at 2.220 seconds. |

The [painted hand](hand/tremor.gd) follows the [same grip rhythm as Charged](../motion/hand_motion.gd). A slow squeeze and faster contractions move the cuff, index and thumb together. The clock runs continuously across Hold loops. Finger tremor affects only the active wrist. The camera has its own controls. Edit the `effort` track in each wrist clip. Raise it as the palm turns up, keep it at 1 through Hold and Release, and return it to 0 before Crush. Play either hand preview with F6 to see the motion at the default 60%. Use the dungeon for live tuning.

The held interval lasts 1.20 seconds per loop. Release skips its unused portion. At normal speed the fingers take 160 ms to close after a sustained lift. A quick tap reaches Crush in 620 ms. When several physics ticks precede one draw, the fist and first burst stay visible together for that draw. To retime the impact, move the **Crush** marker and the first frame 3 key on the palm sheet together. Use floating-point values for the first heat and power keys so light can interpolate.

[Hold](hold.gd) controls the clock. [Captive](../../../game/abilities/grasp/binding/VFX_Grasp_Captive.tscn) and [Veil](../../../game/abilities/grasp/veil/VFX_Grasp_Veil.tscn) supply contact and the bindings on the victim. Adjust the quiet loop under Grasp → Strain in [the spell scene](hold.tscn). Its [source](sound/bake.py) synthesizes four seconds of periodic audio. The [burst](burst/burst.tscn) belongs to this trial and starts at the chest in midair.

See [verification](../../../docs/verification.md) for timeline, input and rendering checks.
