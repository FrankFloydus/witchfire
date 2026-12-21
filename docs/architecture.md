# Scene guide

**F5** and the local **Play.lnk** shortcut open [game/environments/catacombs/LVL_Main.tscn](../game/environments/catacombs/LVL_Main.tscn). Its pausable Stage contains Ambience, Dungeon, Witch, Spells and Atelier. [The game controller](../game/environments/catacombs/play.gd) routes signals, tracks discovered tiles and handles victory, defeat and replay. Replays retain the seed.

Play captures the mouse on start. **Esc** or **F** toggles pause and pointer capture. Opening the map, tuning, spellbook or crosshair collection cancels a held cast and pauses the dungeon. Losing focus also releases the mouse. Combat requires capture. The test guard `--test-no-mouse-capture` keeps the pointer free.

## Performance Lab

Open [performance_lab.tscn](../lab/performance/performance_lab.tscn) with F6 for rendering experiments. The lab assembles a [fixed stage](../lab/performance/stage.tscn), its own [hall](../lab/performance/hall.tscn), two Shatter pools, Display and a separate HUD. The Witch provides the camera and lantern with input disabled. The lab calls the Warden and Cantor freeze and lethal hit paths directly. Keep the four modes local to this scene. See [running and interpreting comparisons](../lab/performance/README.md).

## Training Ground

Open [game/environments/training_ground/LVL_PracticeHall.tscn](../game/environments/training_ground/LVL_PracticeHall.tscn) in the 3D editor and press **F6**. Keep the complete playable scene here. The [previous entry point](../game/environments/training_ground/LVL_TrainingGround.tscn) inherits it for scene references by UID. Make shared layout edits in LVL_PracticeHall.tscn. F5 still opens the dungeon. The separate [training controller](../game/environments/training_ground/training_ground.gd) extends Play with the same Witch, Atelier, spellbook, camera, tuning and meter. Training starts with the meter visible and preserves the saved Play preference on unrelated edits. Use R for manual changes and Backspace between samples. No encounters, gate, map or dungeon reroll are active here.

Training supplies nine paired actions through `Stage/Atelier.paired_slots` on 1 through 9, including the Frost comparison on 7. The optional `wrist_trial` on U and I runs the [independent throw](creative/animation-direction.md#reference-gesture-trials) without changing the mouse loadout. These shortcuts take priority in combat. Tab retains the gear slots. Z cycles the [comparison modes](creative/animation-direction.md#paired-gesture-studies) for the current run. Preview duplicates the definitions in the local catalog and suppresses emissions and camera cues. Live restores the original resources. Mouse spells and C stay live.

**F6 Live Â· 7** reuses the phases, emission timing, camera profile and pressure wave of 5 with the [Apply Frozen effect](../data/combat/effects/EFF_ApplyFrozen.tres) also used by Rimebind. Training enables `preview_statuses` on its own resolver. Each struck [practice target](../game/environments/training_ground/props/practice.gd) owns its [ice](../game/environments/training_ground/practice_ice.gd), timer and material overlay. The F5 practice post still measures damage alone.

The architecture is saved directly under **Stage â†’ Dungeon** alongside the four target stations under **Stage**. Its 49 paving sections and 49 vaults cover 28 Ã— 28 m. Two courses of entrance wall modules raise the center of the vault to 8.68 m. Edit the existing floor, ceiling, four walls, ornaments and lamp markers in the scene. The [room script](../game/environments/training_ground/practice_hall.gd) only reads saved floor positions and lamp metadata for Play. Keep all geometry in the editor. Shader lighting and Retro are evaluated in Play.

Each [practice target](../game/environments/training_ground/props/SCN_Prop_Practice.tscn) can receive unlimited hits. Move the stations or their individual targets in the **Stage** branch. From the central spawn, a quarter turn clockwise advances one station.

| Stage child | Targets | Center X, Z (m) |
| --- | ---: | --- |
| Practice | 1 | âˆ’9, âˆ’9 |
| Pair | 2 | 9, âˆ’9 |
| Trio | 3 | 9, 9 |
| Quintet | 5 | âˆ’9, 9 |

Keep the 1.26 m lateral spacing and slight depth offsets in mind when measuring future area damage. A target has multiple collision shapes. Count the body once per hit or tick. The meter aggregates damage across targets over its rolling window.

## Hand Atelier

[Stage/Atelier](../game/characters/witch/atelier/SCN_Witch_Atelier.tscn) owns the visible hands and gestures throughout Play. Both wrists start with Quick Cast. **Tab** opens [spells and equipment](hand-atelier.md) for this run. The older hand timelines remain available to the [animation exporter](../tools/hand_axes/animation_export.gd).

The [Blender source](../lab/hand_library/painted_rig/hand.blend) guides 15 left-hand paintings at 1254 Ã— 1254. The [browser build](../tools/hand_axes/README.md#build) reads the [manifest](../lab/hand_library/painted_rig/poses.json) and [reflects each painting](../tools/hand_axes/pose-source.js) with a violet rim for the right hand. The 30 drawings have [120 provisional finger and wrist fits](../tools/hand_axes/pose-fits.json). Each side has its own rings and cuff. Both sleeves use the selected robe.

The grid shows 22 clips with 1,678 samples. Drawings lists 26 active paintings. The archive retains Snap for saved fittings and old exports. [Game](../tools/hand_axes/README.md#game-preview) shows 20 paired sequences with 2,684 frames over a dungeon still. [Playback in Godot](../game/characters/witch/atelier/wrist_motion.gd) reads the [exported clips](../game/characters/witch/atelier/BAKE_WitchMotion.json) and runs each wrist independently. Paired casts use one clock. Training tracks are separate from the browser export.

On the same browser origin, [review storage](../tools/hand_axes/README.md#keep-feedback) gives `painted-rig-v1` its own key. Compatible notes, fit edits and layer settings carry over. Finger traces move to the new axes. Previous votes stay with the earlier art. The fitting UI omits annotations. Drawings displays both wrists at once. The outfit stores each legendary effect mode by model. Tab-local jewelry visibility and in-game J overrides stay out of the export. Check each fit before [baking the wardrobe](hand-atelier.md#editing) for Godot.

## Tuning

The [dual casting trial](cast-authoring.md#dual-casting-trial) persists mode, speeds and meter visibility in `casting`. Only C starts the combined orb. [Telemetry](../framework/combat/cast_telemetry.gd) follows the emitting wrist through projectile flight, grip damage and beam ticks.

[Practice](../game/environments/training_ground/props/SCN_Prop_Practice.tscn) is a stationary layer-2 target beside the entrance, outside the dungeon enemy list. It counts full damage and recoils without health, loot, lethal finish bonuses or kill events. The [visual scene](../game/environments/training_ground/props/SCN_Prop_TrainingDummy.tscn) faces local +Z. Rebuild its mesh with `godot --headless --path . --script res://game/environments/training_ground/props/bake_training_dummy.gd`. The first movement or cast while facing the post defers enemy wake until the player turns away, leaves the entrance or hits a monster. It never resets an active encounter.

[R â†’ Tuning](../game/ui/hud/cast_controls.gd) keeps separate FoV reduction, shake and frequency settings for **Charged** (single and combined casts, `channel`) and **Grasp** (Grasp and Undertow, `grasp_camera`). Charged also controls finger motion, speed and tremor. **Preview charge** and **Preview lift** run Atelier and [CastCamera](../game/characters/witch/camera/cast_camera.gd) while the dungeon stays paused. The camera takes the stronger reduction and shake independently, using the frequency of the stronger shake. The Witch's Eye keeps the aiming ray and launch direction stable.

**R → Camera Motion** edits [profiles](../game/characters/witch/camera/camera_profile.gd) in the flat `camera_motion` section. F5 and F6 share Quick Cast. F6 Live uses Quick Cast on U/I, Level Push on 5, 7, 8 and 9, and Charged Push on 6. The profile selection edits values only. Close R to cast. Kick controls shoulder yaw, pitch, forward travel and recovery. Lens controls draw and release FoV, plus tremor, frequency and full charge bonus on 6. Shake sets the release pulse and its envelope. Axes weights the three rotation axes. Hit sets contact strength and range. Reset profile keeps the global amount and other profiles intact. Global amount scales these three responses from 0 to 200%. The separate Charged and Grasp previews keep their existing controls.

[TuningStore](../framework/core/tuning_store.gd) autosaves editor changes to [data/tuning/TUN_Game.json](../data/tuning/TUN_Game.json). The browser Game preview reads height, angle, spacing and Retro from this profile. Exported builds use it as their default and store overrides in `user://tuning.json`. Tests use isolated data.

**K** opens [PlaySights](../game/ui/sights/play_sights.gd) for 16 crosshairs. Tuning stores `sights.id` and one shared `sights.size` multiplier (0.75â€“2, default 1). The K preview follows the playing diameter. The selection grid keeps fixed thumbnails. [Collection progress](../game/ui/sights/sight_collection.gd) persists separately in `user://sustained_sights.cfg`. A 15-second trial of a locked sight leaves the equipped ID intact.

## Dungeon

- Set Layout Seed and Extend Dungeon on [Dungeon](../game/environments/catacombs/SCN_Dungeon.tscn). [GEN_Dungeon](../data/encounters/generation/GEN_Dungeon.tres) controls extra routes, room proportions, pillar omissions, entrance enemies, Warden and pair chances and the guaranteed exit pair. Seed 7649 with stock values uses the authored rooms and lamp markers. Changing a rule or seed builds from [the plan](../framework/world/dungeon_plan.gd) on entry. Edit reusable pieces under `game/environments/catacombs/rooms/` and `game/environments/catacombs/tiles/`. Cells span four world units on X and Z.
- Each [architecture scene](../game/environments/catacombs/architecture/) inherits a glTF in `models/`. Edit external PBR materials in `materials/`, painted overrides in `materials/paint/` and shared PNGs in `textures/`. Rebuild collision shapes after geometry changes.
- Edit props such as the [barrel and jug](../game/environments/catacombs/props/SCN_Prop_BarrelAndJug.tscn) in their own scenes. Press **F5** to check placement and facing in the dungeon. Move lamp markers for placement and edit [Ambience](../game/environments/catacombs/lighting/SCN_Lighting_Ambience.tscn) for flicker, casting and event light.

## Movement and contact

Open [Witch](../game/characters/witch/SCN_Witch.tscn) and select **Locomotion** to scrub [takeoff, airborne and land](../game/characters/witch/ANL_Witch_Locomotion.tres). Space jumps from a grounded state. Set health in [CHR_Witch](../data/characters/player/CHR_Witch.tres). Open its [movement profile](../data/characters/movement/MOV_Witch.tres) for speeds, stride, Jump Height, Gravity, Air Control and bob. Mouse sensitivity stays on Witch. The flight time scales the first two clips. The collision with the floor starts the landing clip. The aiming camera lives under Head. Free hands follow the movement clip while casting wrists follow their spells. Either hand can release in flight.

Walk Step and Sprint Step specify metres per footfall. A full cycle is a left and a right step. Actual horizontal ground travel advances the phase. The lowest point of each camera dip, wrist motion and Step playback use the same phase. Takeoff and Landing have separate sounds. Releasing movement in flight preserves momentum.

## Combat

[The witch](../game/characters/witch/witch.gd) handles movement and routes mouse buttons to [Atelier](../game/characters/witch/atelier/atelier.gd). [Wrist playback](../game/characters/witch/atelier/wrist_motion.gd) handles repeat fire, holds and release timing. [Cast definitions](cast-authoring.md) supply the menu, rules, gesture and emissions. The [driver](../framework/abilities/casting/cast_driver.gd) routes actions to each wrist's Focus and publishes a context per action. Game queues projectile contexts in Spellbook. The launch signal remains available to observers. The driver projects [spell anchors](../game/characters/witch/atelier/paint/SCN_Witch_Anchors.tscn) into the world. [Rebuild the motion snapshot](hand-atelier.md#full-export) after editing source tracks.

[The spellbook](../game/abilities/shared/spellbook.gd) queues launches for the physics tick, checks cover and resolves impacts. Each profiled flight carries its own launch strength and camera generation. Only the first contact emits `camera_contact`. A miss produces no contact pulse and cancellation invalidates late feedback. Tune projectile and area profiles in `data/delivery/` and check [effects](effects.md) and [scorch marks](scorch.md) in Play. The Warden and Cantor share [pursuit and visibility logic](../game/characters/enemies/shared/enemy.gd). Edit health and the interruption threshold on [ENM_Warden](../data/characters/enemies/ENM_Warden.tres) or [ENM_Cantor](../data/characters/enemies/ENM_Cantor.tres). Follow Pursuit for distances and speed, Attack for range, timing and melee damage. The scene keeps attack type and marker mode. Clips still deliver **Contact** at 0.66 s or **Release** at 0.94 s. Actor settings copy on assignment, so restart the scene after edits.

[On-hit resources](cast-authoring.md#on-hit-effects) supply damage and status applications. Each emission resolves numeric values once and copies them per target or beam tick. [Frozen](../data/combat/statuses/STS_Frozen.tres) supplies the base duration. The receiver owns the active timer. The [damage calculator](../framework/combat/damage/damage_calculator.gd) applies the [delivery and charge profile](cast-authoring.md#delivery-and-charge) before any per-ability override.

[Phase 2A](ability-roadmap.md) shares one [resolver](../framework/combat/hits/hit_resolver.gd) per Spellbook across player shots, waves and both beam emitters. Delivery selects contacts. The resolver applies the existing target rules immediately, records outcomes and signals `resolved`. Existing damage signals still feed telemetry. Keep grip damage and attacks against the player on their own paths. See [runtime boundary](cast-authoring.md#runtime-boundary) for attribution and [hit checks](verification.md#hit-resolution) for tracing.

[Rimebind](creative/spell-design.md#rimebind) uses the Quick Cast motion with an independent, single-shot payload. The [enemy](../game/abilities/shared/frozen/frozen_receiver.gd) owns the freeze timer through wrist changes and grips. Game checks the victim synchronously on death so Spellbook can split its current painting before removal. Both death paths emit one kill.

## Drawing order

Atelier hands draw on layer 3. Display applies Retro on 5, followed by the [HUD](interface.md) on 10, the [Atelier picker](../game/characters/witch/atelier/SCN_Witch_Picker.tscn) on 12 and the [crosshair collection](../game/ui/sights/UI_Sight_PlaySights.tscn) on 13. The video profile overrides Display's startup flags. Edit the base finish in [MAT_Retro.tres](../game/ui/display/MAT_Retro.tres) and shared controls in `game/ui/hud/UI_Button.tscn`, `game/ui/hud/UI_Slider.tscn` and `game/ui/hud/UI_Choir.tres`.

Display composites the equipped crosshair. The HUD draws the charge ring. Negative `sight_pitch` sets the native diameter. Positive values set pixel spacing for the sampled design. A zero `sight_pitch` leaves the world pass unchanged.
