# Hand motion in the dungeon

> Archived study at `0d917c1`. For current gameplay open [Play](../../../game/environments/catacombs/LVL_Main.tscn) with F5. The instructions below document the old study.

Open [play.tscn](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/fingers/motion/play.tscn) in Godot 4.8 and press **F6**. This standalone trial defaults to Expressive, remembers the selected motion mode and inherits the [painted casts](../../painted_casts/README.md) dungeon. The main game and [idle desk](../idle/README.md) are separate.

- Hold both mouse buttons for five seconds. Watch the grip pass from left to right, then release. Try a short charge as well.
- Walk with **WASD**, hold **Shift** to run and press **Space** to jump. The fingers extend near the apex and curl on contact. When carrying the orb, both hands keep shaping it. A single cast leaves the free hand following the movement.
- Compare **1** Original, **2** Subtle and **3** Expressive at the same instant, including mid-charge. **V** toggles Retro. **K** and **E** keep the left ring controls from the painted trial.

## Tune a charge while playing

Press **R** or click **Tuning**. The dungeon stays live, including any enemies already awake. Press R during a two-button charge to continue that grip while freeing the mouse for the sliders. Alternatively, open the panel at rest and click **Preview charge**. This starts the same gesture without waking enemies. Preview consumes mouse attacks. Closing it clears the charge without firing. Press **F** to resume mouse look.

| Camera page | Default | Effect |
| --- | --- | --- |
| FoV reduction | 5° | The lens eases from 67° to 62° over the actual charge time, then recovers in 0.20 s. |
| Camera shake | 26% | Pitch, yaw and roll increase as the orb gathers. Set to zero for a steady view. |
| Shake frequency | 11 Hz | Changes the underlying rate while retaining the current phase. |
| Finger speed | 165% | Changes the speed of the two hold clips. |
| Finger tremor | 60% | Adds short, staggered movements across each grip. |

Switch to **Retro** during preview for the original filter, pixel size, color levels, dithering and presets. **Reset** on Camera restores the five settings above. For the earlier keyed grip, use 100% speed and 0% finger tremor before starting a new charge. Turn both lens effects down to zero to compare with the original camera.

### Save and share

Both pages show **Autosave**. Changes are saved after a brief pause in editing and on a normal exit. **Saved** confirms the write. **Save failed** means the current values are still available to copy. **Copy tuning** on either tab copies the entire visible setup as JSON, including the current 1–3 motion mode and video options. Paste that text into the project chat to propose a new default. The project defaults stay editable in their original scenes.

Editor playtests store the profile in [data/tuning/TUN_Game.json](../../../data/tuning/TUN_Game.json). Exported builds use `user://tuning.json`. Retro, texture resolution and filtering also apply to [the main dungeon](../../../game/environments/catacombs/LVL_Main.tscn). Finger motion and the channel camera remain specific to this trial. Preview, cursor capture, equipment and the current encounter are transient.

Edit the [Camera3D controller](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/fingers/motion/tuning/channel_camera.tscn) for the lens defaults and recovery, and the [panel](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/fingers/motion/tuning/controls.tscn) for the controls. The [trial session](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/fingers/motion/tuning/session.gd) connects the existing HUD and both hands. The player's Eye remains the source of aim and projectile rays.

## Edit in AnimationPlayer

| Movement | Left | Right | What to edit |
| --- | --- | --- | --- |
| Channel | [Rig](channel/left.tscn) | [Rig](channel/right.tscn) | Scrub `gather` and `hold` in AnimationPlayer. The exposed index and middle fingers each have a second joint. Thumb and ring finger each have one. The little finger stays behind the hand. |
| Movement | [Rig](gait/left.tscn) | [Rig](gait/right.tscn) | Scrub `walk`, `run`, `takeoff`, `airborne` and `land` in Gait. The two foot contacts sit at 0 and 0.5 of the stride. Flex/AnimationPlayer retains the separate resting gesture. |

The wrist clip drives `gather`. The left and right hold clips last 3.64 s and 4.41 s at 100% speed, or about 2.21 s and 2.67 s at the new default. At release, [hand_motion.gd](hand_motion.gd) eases the last grip back to neutral by the existing Open marker. The wrist tracks and Convergence still own the thrust and the launch. Adjust **Orb Response** on MotionTrial to tune the visible core's roll and compression. Set it to zero to inspect only the fingers.

The [movement driver](gait/gait.gd) reads ground distance and pace from the controller. An airborne hand follows the actual Locomotion clip and waits for floor contact to settle. Changing the movement speed or jump height needs no retiming of the fingers.

## Painting and equipment

The Channel rigs use their own preview materials with pose 3. In play, both meshes share their wrist's live material. Keep the sleeve, finger bases and ring seats fixed to Palm. The right drawing has its own joints and UVs. Both meshes include the transparent margin for the flame shader.

Edit timing and rotation keys directly. Only rebuild the two Channel polygons when changing the weight rules in [channel/bind.gd](channel/bind.gd). Preserve any manual weight edits first. Run `godot --headless --path . --script res://lab/fingers/motion/channel/bind.gd` from the project root. See [verification](../../../docs/verification.md) for rig and gameplay checks.
