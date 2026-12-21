# Scorch trial

In [Play](../game/environments/catacombs/LVL_Main.tscn), shoot a wall with Snap. Select Sustained on either wrist and drag the aim across the stone. The newest marks keep a brief tint from the impact before they cool. The trial awaits owner feedback.

[Spellbook](../game/abilities/shared/spellbook.gd) stamps the static collision point. [Sustained](../game/abilities/sustained/sustained_flame.gd) samples the central contact as it moves, then paints the samples on the existing damage tick. This follows bends and raised torch brackets without drawing a straight line through cover. Losing contact or releasing stamps the remaining samples without adding a damage tick. Side rays remain damage-only. The effect grants no hit credit.

The [decal shader](../game/abilities/shared/scorch/SHD_Scorch_Soot.gdshader) projects two cells of the existing painted surge onto opaque scene depth. The 16 cm box around each hit limits transfer to nearby geometry. The [pool](../game/abilities/shared/scorch/scorches.gd) shares 96 marks across both wrists and all bolts. Nearby hits with matching normals refresh one mark. At capacity the oldest mark is reused. Embers cool over 1.75 seconds. Soot fades from 13 to 16 seconds of play.

Run [the test](../tests/scorch.gd) at 60 fps. Compare `proof/scorch-bolt.png`, `scorch-stream.png`, `scorch-wall.png` and `scorch-pair.png` against their `-retro` captures. Check the diagonal below the torch across mortar joints and the separate violet hit above it. Repeat with [impacts](../tests/impacts.gd) for wall, floor and corner alignment and [both wrists](../tests/atelier_game.gd) for simultaneous beams.

```sh
godot --minimized --rendering-method forward_plus --resolution 1280x720 --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/scorch.gd -- --test-no-mouse-capture
```
