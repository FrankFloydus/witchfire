# The Emerald archive

> Archived study at `0d917c1`. For current gameplay open [Play](../../game/environments/catacombs/LVL_Main.tscn) with F5. The instructions below document the old study.

Use [Painted casts](../painted_casts/README.md) for current gameplay work. The owner rejected the visible 3D hand because of the change in pose and contrast. The [two-spell study](casts/README.md), [rig dungeon](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/hand_rig/casts/rig_play.tscn) and [comparison](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/hand_rig/casts/compare.tscn) remain available for reference. [LeftCasts.blend](source/LeftCasts.blend) contains the two editable Actions described in that guide.

## Idle study

Open [study.tscn](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/hand_rig/study.tscn) in Godot 4.8 and press F6. This scene compares an unchanged left-hand illustration with a separate rig and its two baked layers. The left panel is a still Rest reference. Only the right panel animates. The game still uses the original hands.

| Key | Effect |
| --- | --- |
| Space, Home, arrows | Pause or play, go to Rest, step the current view |
| E | Toggle the single emerald on the left middle finger |
| B | Inspect the open bind. Drag to turn it. Right click resets the view |
| C | Inspect the posed anatomy without the sleeve and cuff |
| S | Switch between the imported rig and two real Sprite2D layers |
| R | Apply the game's Retro pass to both panels |

## Edit a pose

Open [LeftHand.blend](source/LeftHand.blend). The authoring file lives behind a `.gdignore` so Godot uses [the explicit GLB export](model/left.glb). Select `Sorceress` in the Outliner and enter Pose Mode. Inspect the 16 bones in Rest Position, then return to Pose Position and the `Gather` action. Frame 1 is the illustrated hold. Toggle camera Background Images to inspect the optional painting guide. The camera is orthographic with a 256 mm field across 512 reference pixels. Use the same camera for all comparisons. The Blender preview material is a painting guide. The [Godot shader](materials/paint.gdshader) supplies final lighting.

Use local X for the two finger hinges. Keep the thumb's rotated base. Check the near and far silhouettes during the curl, especially the gap between the thumb and index and the fold between middle and ring fingers. An emerald is one rigid mesh bound to `Middle.01.L`. Its band stays around the proximal phalanx while the bezel extends towards the wrist. The original drawing includes two other small rings that this single-slot test intentionally omits.

For another pose, key the existing bones. Keep the UVs, bone lengths and mounting transform. The open-hand UV chart supplies coverage and the second chart carries details from the Rest painting. The back of the hand is the intended view. Palm-facing art and extreme poses still need an art pass. A UV from one silhouette is insufficient to specify joint depth.

## Export and verify

Run these commands from the project root using Blender 4.2 and Godot 4.8. Save your edited `.blend` first. The last two graphical commands use a rendering device and never capture the pointer.

```sh
blender -b lab/hand_rig/source/LeftHand.blend --python-exit-code 1 -P lab/hand_rig/source/alignment.py
blender -b lab/hand_rig/source/LeftHand.blend --python-exit-code 1 -P lab/hand_rig/source/motion_check.py -- --full
blender -b lab/hand_rig/source/LeftHand.blend --python-exit-code 1 -P lab/hand_rig/source/export.py
godot --headless --path . --import
godot --path . --rendering-method forward_plus --resolution 1280x720 --fixed-fps 60 --script res://lab/hand_rig/bake.gd -- --test-no-mouse-capture
godot --headless --path . --import
godot --path . --rendering-method forward_plus --resolution 1280x720 --fixed-fps 60 --script res://tests/hand_rig.gd -- --test-no-mouse-capture
```

Alignment measures four visible nail tips against hand-picked Rest coordinates and checks 45 internal axis samples. The little fingernail is hidden in the reference. The full motion check covers the open bind and 181 samples of the 30 fps gesture. Neither test establishes an artistic match. Compare native and Retro results at the intended size.

[export.py](source/export.py) uses the saved model. [build.py](source/build.py) reconstructs the original study from [hand_base.blend](source/hand_base.blend), scripted weights and angles. It overwrites the editable study and its GLB. Use it only to reproduce the starting point in a separate worktree.

## How the 2D layers work

[bake.gd](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/hand_rig/bake.gd) samples the imported Blender action in Godot using the study camera. It renders bare, equipped and a depth-aware jewelry mask. The finger hides the rear of the band. The two lossless 6 Ã— 6 sheets use 600 Ã— 478 cells over three seconds at 12 fps. Every frame has the same origin. The final repeated pose is excluded. [sprites.tscn](sprites.tscn) plays [the hand](sheets/palm.png) and [the ring](sheets/emerald.png) without a 3D scene. Each new clip still needs a bake. Future equipment that overlaps other pieces will need a shared occlusion rule. The idle study is independent of casting and inventory.

The scan is Dan Ulrich's `Hand  - Realistic` from [Blender Studio Human Base Meshes 1.2.0](https://download.blender.org/demo/asset-bundles/human-base-meshes/), identified as [CC0](https://creativecommons.org/publicdomain/zero/1.0/) in Blender asset metadata. Only the hand is included. The illustration, wearables, controls, weights, UVs and action belong to the study.
