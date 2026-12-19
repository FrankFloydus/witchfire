# Scene guide

[The main scene](../game/main.tscn) places Ambience, Dungeon, Witch and Spells under a pausable Stage. [The game controller](../game/game.gd) routes their signals, tracks discovered tiles and handles victory, defeat and replay. Opening the map or settings cancels a held cast, releases the pointer and pauses Stage. Replays retain the seed and video settings for this session.

## Dungeon

- Edit [the authored layout](../world/dungeon.tscn) for seed 7649 with `extra_routes` at 0.42. Changing either value triggers assembly from [the layout plan](../world/layout/plan.gd). Edit reusable pieces under `world/rooms/` and `world/tiles/`. Cells span four world units on X and Z.
- Each [architecture scene](../world/architecture/) inherits a glTF in `models/`. Edit external PBR materials in `materials/`, painted overrides in `materials/paint/` and shared PNGs in `textures/`. Rebuild collision shapes after geometry changes.
- Preview individual props with **F6** in [the showcase](../world/props/showcase.tscn). Check facing pivots from the side. Move lamp markers for placement and edit [Ambience](../world/lighting/ambience.tscn) for flicker, casting and event light.

## Movement and contact

Open [Witch](../player/witch.tscn) and select **Locomotion** to scrub [takeoff, airborne and land](../player/locomotion.tres). Space jumps from a grounded state. Set Jump Height, Gravity and Air Control on Witch. The flight time scales the first two clips. The collision with the floor starts the landing clip. The camera lives under Head. The hands receive jump motion above their casting wrists so that either hand can release in flight.

Walk Step and Sprint Step specify metres per footfall. A full cycle is a left and a right step. Actual horizontal ground travel advances the phase. The lowest point of each camera dip, wrist motion and Step playback use the same phase. Takeoff and Landing have separate sounds. Releasing movement in flight preserves momentum.

## Combat

[The witch](../player/witch.gd) handles movement, charge and repeat fire. Move the orange **Release** marker in a [hand animation](../player/hands/README.md) to change launch timing. Convergence owns the shared release. The player projects the animated hand position into the world.

[The spellbook](../spells/spellbook.gd) queues launches for the physics tick, checks cover and resolves impacts. Tune spell resources in `spells/` and preview [effects](../effects/README.md) with **F6** in `effects/preview.tscn`. The Warden and Cantor share [pursuit and visibility logic](../enemies/enemy.gd). Their attack clips use **Contact** for melee and **Release** for ranged attacks.

## Drawing order

The hands draw on layer 2, Display on 5 and the [HUD](../ui/README.md) on 10. Set startup toggles on Display in the main scene and adjust the finish in `presentation/retro.tres`. Change shared controls in `ui/button.tscn`, `ui/slider.tscn` and `ui/choir.tres`.
