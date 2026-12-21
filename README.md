# Witchfire · The Hollow Choir

A dark fantasy FPS prototype built with **Godot 4.8 and Forward+**. Explore the catacombs, cast from either hand and find the **Emerald Gate**. Witchfire is a working title.

[Creative Bible](docs/creative/README.md) · [Watch the Play studies](docs/creative/gallery.md) · [Start a new chat](docs/creative/continuity.md)

![Warden and Cantor in the entrance vault with both wrists at Rest](docs/images/creative/015.png)

## Play

For uninterrupted DPS tests open [Training Ground](game/environments/training_ground/LVL_PracticeHall.tscn) in the 3D editor and press **F6**. Start at the center facing one target. Turn right a quarter turn at a time for two, three and five. **Backspace** resets the meter. Try Twin Push on 1/2, Grasp on 3, Seal on 4 and Level Push on 5/6. Hold 2 or 6 to charge. Tap **7** for Level Push with Rimebind’s freeze. Compare it to 5 against the five targets in Live. Try **U / I** for Alt Cast left / right, **8** for Double Crush and **9** for Stretch. Tap once per gesture. Press **Z** between gestures to compare Live, Hands only and Hands 40%. [Room layout and editing](docs/architecture.md#training-ground).

Import `project.godot` in Godot 4.8 and press **F5** after import. The local **Play.lnk** shortcut opens the same [main scene](game/environments/catacombs/LVL_Main.tscn). You start at seed 7649 with Quick Cast on both hands. For practice, face the target on your right before moving or casting. Turn back toward the corridor to wake the enemies. Elsewhere the first movement or cast wakes them. Reach the gate to escape. You can leave enemies alive.

Play captures the mouse automatically. Press **Esc** or **F** to pause and free the pointer. Press it again to resume. Combat input requires mouse capture.

| Control | Action |
| --- | --- |
| WASD, Shift | Walk, hold Shift to sprint |
| Space | Jump |
| Mouse or arrow keys | Look around |
| Left mouse | Cast with the right hand. Hold for repeated violet Void bolts with Quick Cast |
| Right mouse | Cast with the left hand. Hold for repeated green Witchfire bolts with Quick Cast |
| Hold C, then release | Charge and launch a combined spell. Holding both mouse buttons casts independently |
| Tab | Pause to choose spells and equipment for both hands |
| Q / E, X | Cycle the left / right spell, swap hands with X |
| Shift + wheel up / down | Next / previous robe, starting at Ragged Violet, level 1 |
| L / Shift + L | Jump to and cycle legendary robes / hide or restore the current robe |
| K | Browse 16 crosshairs, set Size (75–200%), equip or try a locked design for 15 seconds |
| R | Tune dual casting, wrist speeds, DPS meter, camera, hand position and Retro |
| Backspace | Clear the enabled DPS meter during play without interrupting casts |
| V, T, P | Toggle Retro, reduced textures and nearest filtering respectively |
| M | Pause and inspect the explored map |
| N | Start a new dungeon immediately |
| Enter | Replay the same layout after victory or defeat |

In **R → Camera Motion** select Quick Cast, Level Push (F6 keys 5 and 7) or Charged Push (F6 key 6). Tune shoulder motion, field of view, launch shake and impact response separately. Close R to try the selected settings. Set Global amount to zero to compare without these three profiles.

In **R**, use **Charged** for single and combined charges or **Grasp** for Grasp and Undertow. Each has its own field of view, camera shake and frequency. Preview the motion while the dungeon stays paused. Charged also controls finger movement. Crosshair size carries across designs and restarts. Editor adjustments autosave into [the project profile](data/tuning/TUN_Game.json). Exported builds keep player adjustments local.

Select **Rimebind** in Tab on the right wrist and tap LMB to freeze the approaching Warden. Choose the left wrist for RMB. See [spells and wardrobe](docs/hand-atelier.md) for dual casting, gloves and gear.

## Browser Hand Atelier

To review the [Blender-guided 2D paintings](lab/hand_library/README.md), [build and serve the browser Atelier](tools/hand_axes/README.md#build). Open the [24-animation grid](http://127.0.0.1:8731/) to inspect drawings and fit gear, or [Game](http://127.0.0.1:8731/#game/idle-both) to see both wrists in the dungeon framing. Keep the same browser and address for saved adjustments. Use **Export JSON** before moving a review or [applying fits in Godot](docs/hand-atelier.md#editing).

## Project guides

Start with the [documentation index](docs/index.md), [scene guide](docs/architecture.md) or [verification commands](docs/verification.md). For a new Codex session, open the repository root containing [AGENTS.md](AGENTS.md) and `project.godot`. See [automation](docs/automation.md) for documentation maintenance.

Git revision `0d917c1` preserves the former standalone trials, previews and their tests.
