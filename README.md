# Witchfire · The Hollow Choir

A dark fantasy FPS prototype built with **Godot 4.8 and Forward+**. Explore the catacombs, cast from either hand and find the **Emerald Gate**. Witchfire is a working title.

![Earlier hand artwork facing the Warden and Cantor in the entrance vault](docs/images/arrival.png)

## Play

Import `project.godot` in Godot 4.8 and press **F5** after import. The local **Play.lnk** shortcut opens the same [main scene](game/main.tscn). You start at seed 7649 with Quick Cast on both hands. Moving or casting wakes the enemies. Reach the gate to escape. You can leave enemies alive.

Play captures the mouse automatically. Press **Esc** or **F** to pause and free the pointer. Press it again to resume. Combat input requires mouse capture.

| Control | Action |
| --- | --- |
| WASD, Shift | Walk, hold Shift to sprint |
| Space | Jump |
| Mouse or arrow keys | Look around |
| Left mouse | Cast with the right hand. Hold for repeated violet Void bolts with Quick Cast |
| Right mouse | Cast with the left hand. Hold for repeated green Witchfire bolts with Quick Cast |
| Hold C, then release | Charge and launch a combined spell. With two Quick Casts, hold both mouse buttons and release either |
| Tab | Pause to choose spells and equipment for both hands |
| Q / E, X | Cycle the left / right spell, swap hands with X |
| Shift + wheel up / down | Next / previous robe, starting at Ragged Violet, level 1 |
| L / Shift + L | Jump to and cycle legendary robes / hide or restore the current robe |
| K | Browse 16 crosshairs, set Size (75–200%), equip or try a locked design for 15 seconds |
| R | Tune and preview casting, hand position and Retro |
| V, T, P | Toggle Retro, reduced textures and nearest filtering respectively |
| M | Pause and inspect the explored map |
| N | Start a new dungeon immediately |
| Enter | Replay the same layout after victory or defeat |

In **R**, use **Charged** for single and combined charges or **Grasp** for Grasp and Undertow. Each has its own field of view, camera shake and frequency. Preview the motion while the dungeon stays paused. Charged also controls finger movement. Crosshair size carries across designs and restarts. Editor adjustments autosave into [the project profile](game/tuning.json). Exported builds keep player adjustments local.

See [spells and wardrobe](player/atelier/README.md) for all eight gestures, gloves and gear. Try Ward on the left with Snap on the right, then hold right mouse while tapping left mouse.

## Browser Hand Atelier

To review the [Blender-guided 2D paintings](lab/hand_library/README.md), [build and serve the browser Atelier](tools/hand_axes/README.md#build). Open the [24-animation grid](http://127.0.0.1:8731/) to inspect drawings and fit gear, or [Game](http://127.0.0.1:8731/#game/idle-both) to see both wrists in the dungeon framing. Keep the same browser and address for saved adjustments. Use **Export JSON** before moving a review or [applying fits in Godot](player/atelier/README.md#editing).

## Project guides

Start with the [documentation index](docs/index.md), [scene guide](docs/architecture.md) or [verification commands](docs/verification.md). For a new Codex session, open the repository root containing [AGENTS.md](AGENTS.md) and `project.godot`. See [automation](docs/automation.md) for documentation maintenance.

Git revision `0d917c1` preserves the former standalone trials, previews and their tests.
