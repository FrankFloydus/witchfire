# Left Idle dressing study

> Archived study at `0d917c1`. For current gameplay open [Play](../../game/environments/catacombs/LVL_Main.tscn) with F5. The instructions below document the old study.

Open [play.tscn](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/robes/play.tscn) in Godot 4.8 and press F6. This scene alone fits the left Expressive Idle. It opens in Crimson Vespers with the jewelry off. The outfit lasts for this play session. During a cast the game uses the regular cast painting, then restores the selected outfit at Idle. The right hand keeps its game material.

| Input | Result |
| --- | --- |
| Q | Switch between the two sleeves without restarting Idle |
| 0, 1, 2 | Bare forearm, Ragged Violet, Crimson Vespers |
| B, K | Toggle the silver bracelet or the set of rings |
| 3, 4, 5 | Toggle index, middle or thumb independently |
| C | Pause the dungeon and compare the original painting on the left with the new loadout on the right. C or Escape returns to play |
| Space in comparison | Freeze both poses at one instant for outfit changes |
| V | Switch the game Retro pass |
| H during play | Hide or restore the lab controls when the cursor is free |

## Registration

The owner selected **forearm 1**. The second version made the lower arm too wide. Keep the approved outline and treat the narrow mint edge as a continuous line. The issue at the wrist came from mixing the forearm, the hand and a separate version of the exposed skin from the red painting.

[register.gd](register.gd) aligns the first forearm at the heel of the palm, replaces the whole lower silhouette including stray threads, and builds the three painted variants from the same skin. Both sleeve seams are registered in native Rest pixels. [fit.gd](fit.gd) defines the atlas areas. The original bracelet and its painted contact shadow are restored together over Violet. Other combinations use the isolated silver cuff. The artist inputs and prompts are in [source](source/README.md).

Use the inspector in [wardrobe.tscn](wardrobe.tscn) to adjust the initial selection or start with comparison open. Edit [ragged.tres](ragged.tres) and [vespers.tres](vespers.tres) to change the two sleeve definitions. [layers.gd](layers.gd) updates the color and relief textures on a change of equipment. Both outfits share the same rig, native wrist coordinates, finger phase and lighting.

## Rebuild and check

Run at the repository root with Godot 4.8. The first command rebuilds the lab textures from the recorded inputs. Skip it for a normal playtest.

```sh
godot --headless --path . --script res://lab/robes/register.gd -- --test-no-mouse-capture
godot --headless --path . --import
godot --headless --fixed-fps 60 --path . --script res://tests/robe_fit.gd -- --test-no-mouse-capture
godot --headless --fixed-fps 60 --path . --script res://tests/robes.gd -- --test-no-mouse-capture
```

Compare 0, 1 and 2 at a frozen pose with B and K off. The exposed wrist must stay fixed all the way to the hem. Check the right of the bare arm for floating threads. Then switch to 1 with B and K on and compare the restored outfit against the original. Repeat with Retro on.
