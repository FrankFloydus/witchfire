# Grasp

> Archived study at `0d917c1`. For current gameplay open [Play](../../../game/environments/catacombs/LVL_Main.tscn) with F5. The instructions below document the old study.

Run [play.tscn](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/fingers/grasp/play.tscn) with **F6** in Godot 4.8. The mouse buttons stay attached to the wrists. Press **X** or click **Swap spells** to exchange Grasp and [Sustained Witchfire](../sustained/README.md). The main game retains the combined spell.

| Assignment | Right hand · LMB | Left hand · RMB |
| --- | --- | --- |
| Default | Grasp | Witchfire |
| Swapped | Witchfire | Grasp |

* Aim at the Warden and hold the **Grasp** button. Try letting go as he lifts. Repeat and wait for the fist to close. A held press fires once. A fresh press during the return waits for the wrist to reopen, provided the button stays down.
* Hold **Witchfire** for the green jet. Either spell can start first. Aim at the other enemy while holding one to test the limits of the grip.
* Swapping interrupts both spells immediately. Press again to fire. The assignment survives a new dungeon and a retry until the game closes. Set `left_grasp` on GraspTrial to change the starting side.
* Press **R** and choose **Preview grasp** to loop the wrist in the dungeon. Opening R during a grab starts the rehearsal automatically and drops the victim. Use **X** in the rehearsal to change hands. The rehearsal deals no damage. Already awake enemies keep moving.
* **C** opens the shared sight collection. A successful crush contributes to the same right-hand and two-spell goals as Void in Sustained. **V** toggles Retro. **F** toggles mouse look.

## Edit the action

Scrub `grasp/crush` in AnimationPlayer. Press **F6** in either Grasp preview to loop the wrist. The gameplay bindings use those same libraries.

| Action | Right hand | Left hand |
| --- | --- | --- |
| Grasp | [Preview](hand/preview.tscn) · [Wrist](hand/wrist.tres) | [Preview](hand/left_preview.tscn) · [Wrist](hand/left_wrist.tres) |
| Witchfire | [Wrist and Emit](right_sustain/preview.tscn) · [Fingers](right_sustain/push.tscn) | [Wrist and Emit](../sustained/hand/preview.tscn) · [Fingers](../sustained/hand/push.tscn) |

The two Grasp wrists share [four paintings](hand/gauntlet.png) with fixed jewelry. The left flips the drawing around the cuff, adjusts the wrist arc and restores emerald settings in [the shader](hand/ink.gdshader). Each wrist has its own Rest and Clasp. K changes the original left-hand paintings. The four closing frames still have fixed rings.

Sustained uses a separate Push painting and finger mesh per side. Place the jet on each wrist's ReleasePoint. Its Emit marker opens the stream at 0.15 s. Both spell lights move with their respective hands.

| Time | Marker | What to check |
| --- | --- | --- |
| 0.115 s | Reach | Fingers spread and the wrist extends toward the aim point. |
| 0.180 s | Catch | Acquire one visible enemy, interrupt its attack and start the lift. |
| 0.430 s | Curl | Ring and little fingers fold first. The grip tightens around the target. |
| 0.680 s | Squeeze | Wrist draws back, index closes and the pressure peaks. |
| 0.855 s | Crush | The fist shuts. Damage, recoil, sound and the implosion share the hit. |
| 1.010 s | Recover | Fingers begin to reopen. Return to rest at 1.28 s. |

Catch and Crush drive gameplay. When retiming them, also move their matching drawing and power keys. The other markers are editing landmarks. [Grasp](grasp.tscn) exposes playback speed, return speed, tension and both audio nodes. [Captive](../../../game/abilities/grasp/binding/VFX_Grasp_Captive.tscn) owns the provisional 10 m reach, 0.60 m lift and 4 damage. The grip breaks on cover, excessive range or turning away. The contact shadow stays on the floor. An early release drops the target without damage. [Veil](../../../game/abilities/grasp/veil/VFX_Grasp_Veil.tscn) owns the ribbons and the 185 ms collapse.

See the [art brief](hand/brief.md), [sound source](sound/bake.py) and [verification guide](../../../docs/verification.md). The WAVs are ready to use. Rebuilding the sounds offline requires NumPy and SciPy.
