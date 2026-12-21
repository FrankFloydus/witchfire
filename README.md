# Witchfire · The Hollow Choir

A dark fantasy FPS prototype built with **Godot 4.8 and Forward+**. Explore the catacombs, cast from either hand and find the **Emerald Gate**. Witchfire is a working title.

![Illustrated witch hands facing the Warden and Cantor in a torchlit stone vault](docs/images/arrival.png)

## Play

Import `project.godot` in Godot 4.8. Wait for the assets to import and press **F5**. [The main scene](game/main.tscn) starts with classic hands at seed 7649. Moving or casting wakes the enemies. Reach the gate to escape. You can leave enemies alive.

| Control | Action |
| --- | --- |
| WASD, Shift | Walk, hold Shift to sprint |
| Space | Jump |
| Arrow keys or middle mouse drag | Look around |
| F, Esc | Toggle mouse capture, release the pointer or close a panel |
| Left mouse | Cast with the right hand. Hold for violet Void bolts in classic mode |
| Right mouse | Cast with the left hand. Hold for green Witchfire bolts in classic mode |
| Hold both, release either | Charge and launch a combined spell in classic mode |
| B | Switch to the [playable Hand Atelier](player/atelier/README.md) or back to classic hands |
| Tab in Atelier | Pause to choose spells and equipment for both hands |
| M | Pause and inspect the explored map |
| N | Start a new dungeon immediately |
| Enter | Replay the same layout after victory or defeat |

The screenshot shows source textures. By default the game enables reduced textures (**T**), nearest filtering (**P**) and the retro finish (**V**). Toggle each off to match the image. **R** pauses play and opens Tuning for hand height, angle, spacing and Retro. Changes made from the editor autosave into [the project profile](game/tuning.json). Exported builds keep player adjustments local.

## Hand Atelier

Press **B** during play or run [the Atelier scene](game/atelier.tscn) with **F6**. Hold right mouse for Ward on the left and tap left mouse for Snap on the right. **Q** and **E** cycle eight spells independently, **X** swaps them and **C** charges both hands. Release **C** to fire. **G** toggles jewelry and **L** cycles robes. See the [full controls](player/atelier/README.md).

To review the [Blender-guided 2D paintings](lab/hand_library/README.md), [build and serve the browser Atelier](tools/hand_axes/README.md#build). Open the [24-animation grid](http://127.0.0.1:8731/) to inspect drawings and fit gear, or [Game](http://127.0.0.1:8731/#game/idle-both) to see both wrists in the dungeon framing. Keep the same browser and address for notes. Use **Export JSON** before moving a review or [applying fits in Godot](player/atelier/README.md#editing).

## Separate art trials

Open [the finger study](lab/fingers/fingers.tscn) with **F6**. **K** switches between the original hands and the animated fingertips. Try a single cast, a charged release and a running jump. [Tune the motion](lab/fingers/README.md) with the Strength control.

Run [the effects preview](effects/preview.tscn) with **F6** to compare spell colors and timing. See [the four impact sequences](docs/images/impacts.png) and [the wall, floor and corner checks](docs/images/impacts-surfaces.png).

Open a scene in [the fitting lab](lab/ring/README.md) and press **F6**. Choose `ring_trial.tscn` for the original emerald, `domani_trial.tscn` for a new stone or `vesper_trial.tscn` for a different setting. Press **I** or use the equip button. Inspect the left middle finger while casting and charging. Enemies stay idle by default. These trials leave the main game's hands unchanged.

The [fixed-sleeve Wardrobe trial](lab/ring/wardrobe_trial.tscn) has six rings and two cuffs. Keys **1–4** control the left hand and **5–8** the right. **I** clears or restores the set. Compare the [A6 ink study](docs/images/a6.png) across idle, left attack and charge.

## Project guides

Start with the [documentation index](docs/index.md), [scene guide](docs/architecture.md) or [verification commands](docs/verification.md). For a new Codex session, open the repository root containing [AGENTS.md](AGENTS.md) and `project.godot`. See [automation](docs/automation.md) for documentation maintenance.
