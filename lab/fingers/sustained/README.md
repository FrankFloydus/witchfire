# Sustained Witchfire

> Archived study at `0d917c1`. For current gameplay open [Play](../../../game/environments/catacombs/LVL_Main.tscn) with F5. The instructions below document the old study.

Open [play.tscn](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/fingers/sustained/play.tscn) in Godot 4.8 and press **F6**. This trial uses the painted hands, the crypt and the [Motion controls](../motion/README.md). The main scene and Motion still use the combined sphere.

| Control | Action |
| --- | --- |
| Hold right mouse | Extend the left hand and sustain green fire. Release to stop. |
| Left mouse | Shoot a right-hand Void bolt. Hold for repeated shots, even during the stream. |
| C or Crosshair | Pause and inspect the collection. Click to equip an unlocked sight or try a locked one for 15 seconds of play. Escape or C resumes. |
| F | Toggle mouse look. After using a menu, press F to resume it. |
| R | Tune motion and Retro while the dungeon runs. Preview flame rehearses the animation without damage. Enemies already awake remain active. |
| V, P, T | Toggle Retro, nearest filtering and 256 textures respectively. V also works in the sight picker. |
| 1, 2, 3 | Original, Subtle, Expressive finger animation. |
| K, E | Compare painted ring sets as in the [painted study](../../painted_casts/README.md). |

Try sweeping from the Warden to the caster, then release either button while holding the other. Compare the stream against the wall to your left. Check both palms during a jump and with maximum FoV reduction.

## Editing the gesture

- Open [preview.tscn](hand/preview.tscn) and scrub `sustain/press`. The left wrist moves through Rest, Clasp and Push. Move the `Emit` marker to adjust ignition (0.15 s). The input drives the same 0.26 s clip in reverse on release. A tap before Emit produces no flame. The right wrist uses its own `Release` marker.
- Open [push.tscn](hand/push.tscn) for the `pressure` loop. [Grip](hand/grip.gd) blends in staggered tremors. Preserve the joint anchors at the jewelry. [bind.gd](hand/bind.gd) is an offline authoring helper for the saved mesh. Running it rewrites the painting geometry.
- [GreenFlame](../../../game/abilities/sustained/VFX_Sustained_Flame.tscn) owns the contact and light settings. Initial test values are 7.5 m reach, 0.42 m maximum edge offset and 1 damage every 0.34 s per enemy. Four peripheral probes check the edges. Each probe stops at cover. Releasing stops damage immediately. A short visible tail remains. Edit [Jet](../../../game/abilities/sustained/jet/VFX_Sustained_Jet.tscn) for fire, contact sprites and sparks. The three sound layers come from [bake.py](sound/bake.py) using NumPy and SciPy. Keep the roar loop on Forward.

## Crosshairs

C2 New Moon is the starting sight and the fallback for a retired or locked ID. In the [picker](../../../game/ui/sights/UI_Sight_Sights.tscn), hover or focus to see the goal. The marked tile stays equipped during a trial. Clicking it ends the preview early. Pausing the dungeon suspends the timer. Unlocking a sight during a trial lets you equip it from the collection.

| Cumulative goal | Sights in threshold order |
| --- | --- |
| Slay 1, 3, 7, 12 enemies | A1 Pinprick, A2 Crosscut, A3 Cat's Claw, C4 Blood Rite |
| Slay 1, 3 Cantors | B2 Evil Eye, D2 Black Lace |
| Slay 2, 4 Wardens | F4 Ward, E2 Thornbind |
| Burn 3, 7 enemies | A4 Witchlight, F3 Witchfire |
| Hit 3, 7 enemies with Void | F1 Void Rift, F2 Starfall |
| Hit 2, 5 enemies with both spells | E1 Twinflame, E4 Sunder |
| Escape once | E3 Eclipse |

[Rewards](../../../game/ui/sights/sight_rewards.gd) counts a target once per goal in each dungeon. Both spell orders work. The [collection](../../../game/ui/sights/sight_collection.gd) saves progress to `user://sustained_sights.cfg`. Only the equipped `sights.id` goes into Copy tuning and the tuning profile. Editor playtests write [data/tuning/TUN_Game.json](../../../data/tuning/TUN_Game.json) and exported games use `user://tuning.json`.

Edit the [SVG masters](../../../game/ui/sights/art/) and keep their IDs in [sight_marks.gd](../../../game/ui/sights/sight_marks.gd). The shared tile, frame and button use the game theme. In the dungeon the sight occupies a square of 24 px at 720p or 32 px at 1080p in both modes. The [world finish](../../../game/ui/display/SHD_Retro.gdshader) samples the 512 px master at native resolution or the coverage-based [pixel art](../../../game/ui/sights/pixel_art.gd) in Retro. Side accents pick up the room light. A dark rim preserves the center over Witchfire. The point turns amber over a target. At coarse world settings the sight keeps its own finer pixel grid. The picker and labels stay outside the world pass. [Grasp](../grasp/README.md) shares this collection.

See the [verification guide](../../../docs/verification.md) for the automated checks.
