# Scene guide

**F5** and the local **Play.lnk** shortcut open [game/main.tscn](../game/main.tscn). Its pausable Stage contains Ambience, Dungeon, Witch, Spells and Atelier. [The game controller](../game/game.gd) routes signals, tracks discovered tiles and handles victory, defeat and replay. Replays retain the seed.

Play captures the mouse on start. **Esc** or **F** toggles pause and pointer capture. Opening the map, tuning, spellbook or crosshair collection cancels a held cast and pauses the dungeon. Losing focus also releases the mouse. Combat requires capture. The test guard `--test-no-mouse-capture` keeps the pointer free.

## Hand Atelier

[Stage/Atelier](../player/atelier/atelier.tscn) owns the visible hands and gestures throughout Play. Both wrists start with Quick Cast. **Tab** opens [spells and equipment](../player/atelier/README.md) for this run. The older hand timelines remain available to the [animation exporter](../tools/hand_axes/animation_export.gd).

The [Blender source](../lab/hand_library/painted_rig/hand.blend) guides 15 left-hand paintings at 1254 × 1254. The [browser build](../tools/hand_axes/README.md#build) reads the [manifest](../lab/hand_library/painted_rig/poses.json) and [reflects each painting](../tools/hand_axes/pose-source.js) with a violet rim for the right hand. The 30 drawings have [120 provisional finger and wrist fits](../tools/hand_axes/pose-fits.json). Each side has its own rings and cuff. Both sleeves use the selected robe.

The grid has 24 clips with 1,722 samples. [Game](../tools/hand_axes/README.md#game-preview) shows 22 paired sequences with 2,764 frames over a dungeon still. [Playback in Godot](../player/atelier/motion.gd) reads the [exported clips](../player/atelier/motion.json) and runs each wrist independently. The combined cast shares one clock.

On the same browser origin, [review storage](../tools/hand_axes/README.md#keep-feedback) gives `painted-rig-v1` its own key. Compatible notes, fit edits and layer settings carry over. Finger traces move to the new axes. Previous votes stay with the earlier art. The fitting UI omits annotations. Drawings displays both wrists at once. The outfit stores each legendary effect mode by model. Tab-local jewelry visibility and in-game J overrides stay out of the export. Check each fit before [baking the wardrobe](../player/atelier/README.md#editing) for Godot.

## Tuning

[R → Tuning](../ui/cast_controls.gd) keeps separate FoV reduction, shake and frequency settings for **Charged** (single and combined casts, `channel`) and **Grasp** (Grasp and Undertow, `grasp_camera`). Charged also controls finger motion, speed and tremor. **Preview charge** and **Preview lift** run Atelier and [CastCamera](../game/cast_camera.gd) while the dungeon stays paused. The camera takes the stronger reduction and shake independently, using the frequency of the stronger shake. The Witch's Eye keeps the aiming ray and launch direction stable.

[TuningStore](../game/tuning_store.gd) autosaves editor changes to [game/tuning.json](../game/tuning.json). The browser Game preview reads height, angle, spacing and Retro from this profile. Exported builds use it as their default and store overrides in `user://tuning.json`. Tests use isolated data.

**K** opens [PlaySights](../ui/sights/play_sights.gd) for 16 crosshairs. Tuning stores `sights.id` and one shared `sights.size` multiplier (0.75–2, default 1). The K preview follows the playing diameter. The selection grid keeps fixed thumbnails. [Collection progress](../ui/sights/collection.gd) persists separately in `user://sustained_sights.cfg`. A 15-second trial of a locked sight leaves the equipped ID intact.

## Dungeon

- Edit [the authored layout](../world/dungeon.tscn) for seed 7649 with `extra_routes` at 0.42. Changing either value triggers assembly from [the layout plan](../world/layout/plan.gd). Edit reusable pieces under `world/rooms/` and `world/tiles/`. Cells span four world units on X and Z.
- Each [architecture scene](../world/architecture/) inherits a glTF in `models/`. Edit external PBR materials in `materials/`, painted overrides in `materials/paint/` and shared PNGs in `textures/`. Rebuild collision shapes after geometry changes.
- Edit props such as the [barrel and jug](../world/props/barrel_and_jug.tscn) in their own scenes. Press **F5** to check placement and facing in the dungeon. Move lamp markers for placement and edit [Ambience](../world/lighting/ambience.tscn) for flicker, casting and event light.

## Movement and contact

Open [Witch](../player/witch.tscn) and select **Locomotion** to scrub [takeoff, airborne and land](../player/locomotion.tres). Space jumps from a grounded state. Set Jump Height, Gravity and Air Control on Witch. The flight time scales the first two clips. The collision with the floor starts the landing clip. The aiming camera lives under Head. Free hands follow the movement clip while casting wrists follow their spells. Either hand can release in flight.

Walk Step and Sprint Step specify metres per footfall. A full cycle is a left and a right step. Actual horizontal ground travel advances the phase. The lowest point of each camera dip, wrist motion and Step playback use the same phase. Takeoff and Landing have separate sounds. Releasing movement in flight preserves momentum.

## Combat

[The witch](../player/witch.gd) handles movement and routes mouse buttons to [Atelier](../player/atelier/atelier.gd). [Wrist playback](../player/atelier/motion.gd) handles repeat fire, holds and release timing. Atelier responds to gesture markers and projects [spell anchors](../player/atelier/paint/anchors.tscn) into the world. [Rebuild the motion snapshot](../player/atelier/README.md#full-export) after editing source tracks.

[The spellbook](../spells/spellbook.gd) queues launches for the physics tick, checks cover and resolves impacts. Tune spell resources in `spells/` and check [effects](../effects/README.md) and [scorch marks](scorch.md) in Play. The Warden and Cantor share [pursuit and visibility logic](../enemies/enemy.gd). Their attack clips use **Contact** for melee and **Release** for ranged attacks.

## Drawing order

Atelier hands draw on layer 3. Display applies Retro on 5, followed by the [HUD](../ui/README.md) on 10, the [Atelier picker](../player/atelier/picker.tscn) on 12 and the [crosshair collection](../ui/sights/play_sights.tscn) on 13. The video profile overrides Display's startup flags. Edit the base finish in [retro.tres](../presentation/retro.tres) and shared controls in `ui/button.tscn`, `ui/slider.tscn` and `ui/choir.tres`.

Display composites the equipped crosshair. The HUD draws the charge ring. Negative `sight_pitch` sets the native diameter. Positive values set pixel spacing for the sampled design. A zero `sight_pitch` leaves the world pass unchanged.
