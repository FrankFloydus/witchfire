# Scene guide

[The main scene](../game/main.tscn) places Ambience, Dungeon, Witch and Spells under a pausable Stage. [The game controller](../game/game.gd) routes their signals, tracks discovered tiles and handles victory, defeat and replay. Opening the map or settings cancels a held cast, releases the pointer and pauses Stage. Replays retain the seed.

## Hand Atelier

**F5** starts with classic hands. **B** loads [Stage/Atelier](../player/atelier/atelier.tscn) on demand and toggles the two sets in place. The inherited [Atelier scene](../game/atelier.tscn) starts with Ward and Snap on **F6**. Both routes use the same Witch, camera, spellbook and dungeon. **Tab** pauses Stage to choose spells and gear for this run.

The [Blender source](../lab/hand_library/painted_rig/hand.blend) guides 15 left-hand paintings at 1254 × 1254. The [browser build](../tools/hand_axes/README.md#build) reads the [manifest](../lab/hand_library/painted_rig/poses.json) and [reflects each painting](../tools/hand_axes/pose-source.js) with a violet rim for the right hand. The 30 drawings have [120 provisional finger and wrist fits](../tools/hand_axes/pose-fits.json). Each side has its own rings and cuff. Both sleeves use the selected robe.

The grid has 24 clips with 1,722 samples. [Game](../tools/hand_axes/README.md#game-preview) shows 22 paired sequences with 2,764 frames over a dungeon still. [Playback in Godot](../player/atelier/motion.gd) reads the [exported clips](../player/atelier/motion.json) and runs each wrist independently. The combined cast shares one clock.

On the same browser origin, [review storage](../tools/hand_axes/README.md#keep-feedback) gives `painted-rig-v1` its own key. Compatible notes, fit edits and layer settings carry over. Finger traces move to the new axes. Previous votes stay with the earlier art. The fitting UI omits annotations. Drawings displays both wrists at once. The outfit stores each legendary effect mode by model. Tab-local jewelry visibility and in-game J overrides stay out of the export. Check each fit before [baking the wardrobe](../player/atelier/README.md#editing) for Godot.

## Tuning

[TuningStore](../game/tuning_store.gd) autosaves editor changes to [game/tuning.json](../game/tuning.json). **R → Hand position** adjusts height, angle and spacing for both hand sets. The browser Game preview reads these values and Retro from the project profile. Exported builds use that profile as their default and store player overrides in `user://tuning.json`. Test sessions use isolated data.

The [hand motion trial](../lab/fingers/motion/README.md) keeps playing behind its tuning panel and writes to the `channel` section. [Hold and release](../lab/fingers/undertow/README.md) shares finger settings and stores its three lens controls in `grasp_camera`. The render camera follows the stronger active cast so a simultaneous stream and lift leave the aiming ray unchanged.

## Dungeon

- Edit [the authored layout](../world/dungeon.tscn) for seed 7649 with `extra_routes` at 0.42. Changing either value triggers assembly from [the layout plan](../world/layout/plan.gd). Edit reusable pieces under `world/rooms/` and `world/tiles/`. Cells span four world units on X and Z.
- Each [architecture scene](../world/architecture/) inherits a glTF in `models/`. Edit external PBR materials in `materials/`, painted overrides in `materials/paint/` and shared PNGs in `textures/`. Rebuild collision shapes after geometry changes.
- Preview individual props with **F6** in [the showcase](../world/props/showcase.tscn). Check facing pivots from the side. Move lamp markers for placement and edit [Ambience](../world/lighting/ambience.tscn) for flicker, casting and event light.

## Movement and contact

Open [Witch](../player/witch.tscn) and select **Locomotion** to scrub [takeoff, airborne and land](../player/locomotion.tres). Space jumps from a grounded state. Set Jump Height, Gravity and Air Control on Witch. The flight time scales the first two clips. The collision with the floor starts the landing clip. The camera lives under Head. Classic hands inherit jump motion above the casting wrists. In Atelier, free hands follow the movement clip while casting wrists follow their spells. Either hand can release in flight.

Walk Step and Sprint Step specify metres per footfall. A full cycle is a left and a right step. Actual horizontal ground travel advances the phase. The lowest point of each camera dip, wrist motion and Step playback use the same phase. Takeoff and Landing have separate sounds. Releasing movement in flight preserves momentum.

## Combat

[The witch](../player/witch.gd) handles movement, charge and repeat fire. For classic hands, move the orange **Release** marker in a [hand animation](../player/hands/README.md) to change launch timing. Convergence owns the shared release. The [Atelier controller](../player/atelier/atelier.gd) handles its own gesture markers and projects [spell anchors](../player/atelier/paint/anchors.tscn) into the world.

[The spellbook](../spells/spellbook.gd) queues launches for the physics tick, checks cover and resolves impacts. Tune spell resources in `spells/` and preview [effects](../effects/README.md) with **F6** in `effects/preview.tscn`. The Warden and Cantor share [pursuit and visibility logic](../enemies/enemy.gd). Their attack clips use **Contact** for melee and **Release** for ranged attacks.

## Drawing order

Classic hands draw on layer 2 and Atelier hands on 3. Display applies Retro on 5, followed by the [HUD](../ui/README.md) on 10 and the [Atelier picker](../player/atelier/picker.tscn) on 12. The video profile overrides Display's startup flags. Edit the base finish in [retro.tres](../presentation/retro.tres) and shared controls in `ui/button.tscn`, `ui/slider.tscn` and `ui/choir.tres`.

[Sustained](../lab/fingers/sustained/README.md) and [Grasp](../lab/fingers/grasp/README.md) share a sight composited in Display. Their sight picker uses layer 13. Negative `sight_pitch` sets the native diameter. Positive values set pixel spacing for the sampled design. A zero `sight_pitch` leaves the world pass unchanged.
