# Painted casts

> Archived study at `0d917c1`. For current gameplay open [Play](../../game/environments/catacombs/LVL_Main.tscn) with F5. The instructions below document the old study.

This historical trial studies the left-hand emerald. [The main game](../../game/environments/catacombs/LVL_Main.tscn) now uses unmarked hands with fixed violet sleeves. Use [Wardrobe](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/ring/wardrobe_trial.tscn) for the eight independent gear slots. The two panes of [compare.tscn](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/painted_casts/compare.tscn) load the original painted atlases locally to keep the stone visible as a reference.

Open [play.tscn](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/painted_casts/play.tscn) in Godot 4.8 and press **F6**. It shares the gameplay wrist tracks, light field and Release markers.

| In the dungeon | Action |
| --- | --- |
| Right mouse | Cast green Witchfire with the left hand |
| Left mouse | Cast violet Void with the right hand |
| Hold both, then release | Charge and launch the combined spell |
| K | Switch between the single emerald and the full three-ring set at the current animation time |
| E | Remove or equip the single emerald. Switching to the full set preserves this choice |
| V | Switch Retro on or off |

## Inspect the same instant

Open [compare.tscn](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/painted_casts/compare.tscn) with **F6**. The left pane shows the raw source, including its misplaced index stone. The right uses the playable binding. Press **K** or click **Full set** for all three rings. Both players sample one clock. The outgoing light marks the launch. The dungeon runs the actual projectile.

Select **1** for Witchfire or **2** for Charged. Pause with **Space**, scrub the bar or use **← / →** for 1/60 s steps. **M** jumps to the Release marker, **S** selects quarter speed and **Home** returns to the first pose. **E** toggles the stone in single-ring mode. **F** hides the effects. Use **V** for both hands, **R** for Retro and **L** for a warm key over the dark ambient light.

## Full set

Rest defines which ring belongs on each finger. Fit the small emerald to each thumb separately, including Rest. Keep the centre on the proximal phalanx where it crosses the band. In Clasp the bent tip points away from the segment that carries the ring. Keep the engraved silver band on the index, the large emerald on the middle finger and the small emerald on the thumb. In Clasp and Channel the source artwork places a stone on the index. The shader removes the misplaced stone, fits the Rest band and its surface relief to the index and seats the thumb emerald on the existing shank. In Push the two extra bands on the little and ring fingers disappear. The full set uses `painted_set` and keeps `show_original` off. Only the comparison reference should show the old inconsistency.

## Gesture library study

The current [hand clips](../../docs/legacy-hands.md) reuse four drawings per side. The two sides have different silhouettes. Fit the index, middle, thumb and cuff once per drawing. This gives 32 placements across eight paintings. Each fit needs its own band, setting angle and visible overlap. A bracelet uses the wrist and the sleeve edge. The current K trial covers the left rings only.

| Gesture | Drawings | Timing and ownership |
| --- | --- | --- |
| Idle | Rest | Movement, jump and landing offset the wrist rig. |
| Quick cast | Rest → Clasp → Push → Clasp → Rest | Either hand uses its own Release marker. |
| Combined cast | Channel → Push → Rest | Both hands gather. One shared marker launches one spell. |
| [Sustained cast, playable trial](../fingers/sustained/README.md) | Rest → Clasp → Push held → Clasp → Rest | Hold left Witchfire with RMB and fire right Void with LMB. |
| [Grasp, playable trial](../fingers/grasp/README.md) | Rest → Clasp → Reach → Curl → Squeeze → Crush → Clasp → Rest | LMB controls the right wrist. RMB controls the left. X swaps Grasp and Witchfire. |
| [Grasp on release](../fingers/undertow/README.md) | Rest → Turn → Lift → Hold → Close → Turn → Rest | Keep the open palm up until button release. Crush and the first visible burst share the first closed fist. |

Reuse drawings until a gesture changes finger overlap. Grasp adds four right-hand paintings because the fingertips disappear behind the knuckles. They share the same wrist as Rest and Clasp. Check cuff registration and the switch back to the original hand with Retro on and off.

## Keep the ink

The [scene binding](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/painted_casts/play.gd) preserves the left material instance used by the animation tracks. The [fitting shader](../ring/hand.gdshader) replaces just the other jewelry and matching relief in the source UVs. In Rest, Clasp and Push preserve the original middle finger including the stone, band and contour. During Channel the index passes in front. The [occlusion mask](../ring/middle.gdshaderinc) removes the original misplaced index stone and reveals the small visible part of the middle ring behind it. The right material and both cuffs stay intact.

Edit movement on the [existing hands](../../docs/legacy-hands.md). Every new drawing needs a fit in its own coordinates. Multiple clips can reuse a pose. Check the original and the equipped render with [the pixel comparison](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/tests/painted_comparison.gd) and the [gameplay test](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/tests/painted_casts.gd). See [verification](../../docs/verification.md) for run flags. The older [mesh experiment](../hand_rig/casts/README.md) is archived.
