# Painted idle hands

> Archived study at `0d917c1`. For current gameplay open [Play](../../../game/environments/catacombs/LVL_Main.tscn) with F5. The instructions below document the old study.

Open [compare.tscn](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/fingers/idle/compare.tscn) in Godot 4.8 and press **F6**. Both hands start in Expressive with fixed wrists. The left index leads a six-second cycle. The right middle finger leads a separate 7.37-second cycle with three uneven bends. Watch the left index at 1.63 s and the right at 3.17 s. The timeline moves to a new 15-second window without restarting either gesture.

| Desk | Control |
| --- | --- |
| Compare motion | **1** Original holds Rest. **2** Subtle and **3** Expressive use different travel. |
| Compare the left hand | **C** shows all three versions. Click one to focus. **B** returns to both hands. |
| Inspect the tips | **Z** or click the pair for detail. **E** switches rings on both hands. The cuffs stay on. |
| Inspect lighting | **L** switches the lamp. **R** switches Retro. |
| Check timing | **Space** pauses. **S** selects quarter speed. Drag the timeline or step with **Left** and **Right**. **Home** rewinds. |

Open [play.tscn](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/fingers/idle/play.tscn) with **F6** for the dungeon. Use **1**, **2** or **3** as above. **K** toggles the left set from [Painted casts](../../painted_casts/README.md) and single-emerald mode. **E** equips or removes the emerald in that mode. The right hand keeps its original amethyst layout. **V** switches Retro. Each hand returns to its own idle after casting. A single cast leaves the other gesture running. The original wrist sway, spell markers and combat remain active.

## Edit the gestures

Open a rig and scrub `subtle` or `expressive` in AnimationPlayer.

| Hand | Rig | Tracks | Polygon2D | Rest wrist pivot |
| --- | --- | --- | --- | --- |
| Left | [bones.tscn](bones.tscn) | [gestures.tres](gestures.tres) | [paint.tscn](paint.tscn) | (175, 275) |
| Right | [right_bones.tscn](right_bones.tscn) | [right_gestures.tres](right_gestures.tres) | [right_paint.tscn](right_paint.tscn) | (337, 275) |

Middle and Index each have two moving joints. Thumb has one. The two rear digits overlap in the painting and have no independent tracks. Keep the keys at both ends neutral. The tip bones lag the first bend by about 0.1 s.

Each mesh shares its hand's live material and uses the original Rest UVs. Enable **Editable Children** on Paint in the rig to inspect its mesh alongside Skeleton2D. Keep the ring settings, wrist and palm weighted to Palm. Local bone rotation acts only on exposed segments. The two motion levels share one mesh per hand and require no extra ring poses.

[bind.gd](bind.gd) is an offline authoring tool. Running `godot --headless --path . --script res://lab/fingers/idle/bind.gd` overwrites `paint.tscn` from the saved weight rules. Append `-- --right` to rebuild only `right_paint.tscn`. Preserve manual weight edits before rebuilding. Animation key edits need no rebuild.

## Verify

See [verification](../../../docs/verification.md) for the idle desk and gameplay tests. Keep this study separate until reviewed. The [older tip study](../README.md) still uses a different technique and controls.
