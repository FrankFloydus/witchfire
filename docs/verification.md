# Verification

Run from the repository root with the Godot 4.8 editor executable available as `godot`. Keep project arguments after the standalone `--`. The capture guard prevents the game from locking the pointer.

## Playable Hand Atelier

Run the following checks with the same flags as the dungeon test below. Use Forward+ for visual proof.

- [Glove selector](../tests/atelier_gloves.gd) checks F5/B, F6, H, Y, tab selection, simultaneous equipment and Ward.
- [Hand effects](../tests/hand_cast_fx.gd) checks held single and combined casts, all gestures, cancellation and five model sets. Compare single-held, both, both-bare, both-alt and release under proof/hand_axes/glove-study/game/.
- [Scorch](../tests/scorch.gd) checks projectile contact, beam path, release between damage ticks, two wrists, recycling and fade. See [visual checks](scorch.md).

Run the [wrist test](../tests/atelier_motion.gd), then the [dungeon test](../tests/atelier_game.gd). Use the third command for Forward+ screenshots in `proof/hand_axes/game/`. The test keeps the pointer free and the entrance enemies stationary for repeatable aiming.

```sh
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/atelier_motion.gd -- --test-no-mouse-capture
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/atelier_game.gd -- --test-no-mouse-capture
godot --minimized --resolution 1280x720 --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/atelier_game.gd -- --test-no-mouse-capture
```

In [the trial](../game/atelier.tscn), check `geared.png`, `geared-native.png`, `crimson.png` and `spells.png`. Verify left and right selection separately and switch robes with jewelry hidden. Compare Ward on release with Retro on and off, pair Invocation with a charged hand, and try Sustained on both sides. Check that Q leaves a right-hand charge or stream active. B should restore the original controls in the same room. Compare `lift.png` and `lift-right.png` against their `-native` captures. Check the palm heel above the bottom edge through Hold and inspect `lift-crush.png` for the fist at impact.

Run `tests/hand_settings.gd` with the same launch flags. Inspect `hands-panel.png`, `hands-neutral.png`, `hands-tuned.png` and `hands-native.png`. Check the corners in the `hands-*-in.png` and `hands-*-out.png` captures at maximum height and spacing. Compare both wrists before and after B, changing a robe, and resetting with Retro disabled. For a fresh process, run with `--save-pass=ID` then `--load-pass=ID` using one fresh numeric ID after the capture guard. The two passes use a disposable profile. Check that the normal editor writes [game/tuning.json](../game/tuning.json) and that tests leave this file untouched.

## Hand Atelier

Regenerate the paired samples after changing Motion or the runtime library. Run the transform check from the project root.

```sh
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tools/hand_axes/game_preview.gd -- --test-no-mouse-capture
node tools/hand_axes/atelier.mjs
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/game_preview.gd -- --test-no-mouse-capture
python -B tests/game_preview.py
```

With the local server running, pass `http://127.0.0.1:8731/` to the Python check. For a live file-tab check set `ATELIER_LIVE=1` and omit the URL. Expect 22 clips, 30 drawings and 5,528 wrist transforms within 0.01 px of Godot at the four artwork corners. Compare the gesture when toggling Game and Drawings, including Rest R during Ward L. Check live updates while paused, offline file loading, repeated paste across all three gear types and both layer scopes. Keep the owner's review and project profile untouched.

Check two cuffs against one sleeve and one cuff against two sleeves. Compare **Above** and **Below** in the large drawing, its preview and Game. Set one pair below for All poses and above on Rest L. Verify Rest R still uses Below when wearing that same pair. Reload and clear each scope with **Auto**. Confirm that the previous robe choices return. In an isolated browser, compare a pre-update review export before and after the round trip, including notes, fit values and equipment. Verify that copying a position preserves the receiving pair. The equipment bake test covers pair data in a new atlas and a subsequent bake.

Use [the mirror test](../tests/hand_mirror.py) on the packaged file and the loopback address in disposable contexts. Check both directions, including clipped rings and a Raven Mantle with 30 px offset and 130% scale. Compare the destination with its preview, cancel and confirm overwrite separately, reload and verify that Undo restores the previous export. Check a later manual fit survives a batch undo.

Run [ring propagation](../tests/hand_propagate.py) against both builds in fresh contexts. Compare the source and preview in detail and full hand views. Verify that changing preview pose leaves the batch size intact. Inspect the 80-model sweep for hidden and protected targets. Check right thumb isolation, cancellation, reload and mixed undo with Mirror.

Follow the [Atelier build instructions](../tools/hand_axes/README.md#build). After editing either [Undertow wrist track](../lab/hand_library/README.md#undertow-revision), rerun the Godot export before packaging. The browser test uses Python Playwright and Chromium.

```sh
node tools/hand_axes/atelier.mjs
node --test tests/hand_reviews.mjs
python -B tests/hand_mirror.py
python -B tests/hand_propagate.py
python tests/hand_atelier.py
python -B tests/atelier_equipment.py
python -B tests/atelier_vigil.py
python -B tests/atelier_ossuary.py
python -B tests/atelier_hem.py
python -B tests/atelier_legends.py
python -B tests/paired_drawings.py
python -B tests/atelier_relics.py
```

Use [paired drawings](../tests/paired_drawings.py) to drag, zoom and switch wrists. Verify the small preview and undo. In [the motion test](../tests/atelier_relics.py), check both browser tabs after pressing G, then export and inspect per-design preferences. Expect 186 loops and 112 roll checks. The equipment round trip checks a shared projected sleeve and the default and custom palettes. In Godot, J cycles the effect override while keeping the loadout. Verify the original, animated and luminous drawings in the Forward+ capture and check pause/resume.

In Collection, **New** shows 30 rings, 15 bracelets or 20 robes. [The legendary gallery test](../tests/atelier_legends.py) captures all three galleries and compares the same Ward frame with two profiles loaded through Game. Check `proof/hand_axes/legends-native.png` and `legends-retro.png`. Game uses its own profile, independent of the Drawings Retro switch.

Open [Hand Atelier](http://127.0.0.1:8731/) or `proof/hand_axes/Atelier.html`. Expect 24 animations, 1,722 samples and 30 active Bare drawings. The [archive](../lab/hand_library/poses.json) retains all 30 sources. Turn Back, Palm Open and Palm Curl should be absent from playback, Drawings and active fits on both sides.

Check the 152 wide cuts against all 30 bare forearms, plus all 154 hemlines through every clip and both rims. Test painted, original and multiply, fixed legendary palettes, per-model finishes, local and shared adjustments, copying, reset and migration. Check the [sleeves on Ward](http://127.0.0.1:8731/?robe=vest118#gear/ward_seal-left) and the opposite Turn Palm with V and G toggled. Inspect both slim and flared shapes for matte rectangles and bottom cuts. Run the equipment round trip with multiple texture pages. Check 13,182 default tiles including 19 eye frames and 41 Ossuary frames and compare Godot captures `orrery-native.png`, `orrery-retro.png`, `robe-levels.png` and `robe-legendaries.png`. Try positive and negative sleeve Roll in both scopes on each side. Compare the same bracelet, the silhouette and the exact reset. Use `--robe-proof` after the no-capture switch on the GPU test for thirty Ward crops in `legendary-game-native.png` and `legendary-game-retro.png`.

For [The Adder’s Vigil](http://127.0.0.1:8731/?robe=vest119#gear/rest-left), check the nine sockets at every integer Roll from −60° through +60°, including the first eyelid against the horn. The [browser test](../tests/atelier_vigil.py) checks motion, pause and the silhouette. Use `--robe-proof` to compare `vigil-start` and `vigil-motion` with both `-native.png` and `-retro.png` suffixes. Verify that eye motion pauses with the game and survives a pose change. Check another robe for stray eyes.

For [Ossuary](http://127.0.0.1:8731/?robe=ossuary#gear/ward_seal-left), the [browser test](../tests/atelier_ossuary.py) checks six pairs of orbits through 121 rolls, jaw travel, loop closure and independent pause. Check the Godot Ward captures `ossuary-native.png` and `ossuary-retro.png` at one second with jewelry hidden. The large left skull opens its mouth first in these shots. Try both cuff orders, then switch to Vigil to check for stray light. Compare 0° and ±45° at neutral scale and with Width 86% and Length 114%. Check wrist anchoring, jaw registration, Mirror and undo, then verify the exported matrices and an older review without scale fields.

Check both [Ward tracks](../lab/hand_library/README.md#ward) against Sustained in Bare, Gear and Retro. Frame 10 keeps the original sign. Hold and Lower match and all three free fingers move during the loop. Compare each silhouette at 46–52 with the rotated contact painting, allowing the hook and thumb to relax. Check the index nail, forearm, cuff, clear aim and return to Rest at 53. Import the earlier Push trial and verify that only Ward clip and frame votes reset, with notes intact.

Check `#flip/snap-left` and `#flip/snap-right` with G and V. Each [Snap](../lab/hand_library/README.md#snap) has 22 frames. Compare 11–13. The middle finger drops at 12 and its ring disappears. `check_snap` registers both hands to the same wrist, measures the pad and nail against the 12° release, checks for one connected middle knuckle with clear space above it and a single highlight and requires identical local art at 12 and 13. Confirm that prior Snap notes survive and the changed Strike votes return to pending. Keep wrist travel below two pixels at the strike in the 1280 × 720 camera. Check the first and last Rest transforms match, and retain every vote and note from the previous 20-clip release.

Check `#flip/invocation-left` and `#flip/invocation-right` in Bare, with gear, and with `?preview=game` before the hash. Both have 55 samples. Expect Rest at 1–5 and 48–55, Turn Edge at 6–7 and 46–47, and Turn Palm for frames 8–45, with motion only on the four free fingers at 22–39. Check 24–25 and 33–34 in both directions. The pixel test compares both hands against a rigid stamp at the same wrist transform. Require zero changes outside the fingers, including the thumb and forearm. Check the thumb on return (48–49), cuff alignment and clear aim. Notes from all three earlier Invocation versions should transfer by frame number without their old votes. Retired Palm Spread gear stays in its original review. Earlier 16- and 18-clip reviews retain their annotations.

Check `#flip/single-left` and `#flip/single-right` in Bare, with gear, and with `?preview=game` before the hash. Each clip has 76 samples. Only the active hand should appear. Its fingers move during Channel, Release lands on Push at frame 62 (1.94 s), and the forearm reaches the bottom edge through recovery in 16:9.

Open [Undertow Left](http://127.0.0.1:8731/#flip/undertow-left) and [Undertow Right](http://127.0.0.1:8731/#flip/undertow-right). Check autoplay and a paused start with reduced motion. In `clips.json` and Flipbook, verify 75 samples per side. Step through frames 7–56 with ← / →. From Catch at 0.150 s through Hold and Release, the same Turn Palm painting moves with the wrist. Look for a jump or a bent middle finger. Palm Closing starts at 1.759 s. Palm Closed first appears at Crush, frame 59 at 1.820 s. Check the return through Palm Closing, Turn Palm, Turn Edge and Grasp Reach to Rest.

Press G to check contact, occlusion and cuff alignment. In a fresh profile, migrate a compatible earlier review. Both Undertow clips and replaced frames should retain their text and return to pending. Verify unaffected decisions and intact older storage keys. Round-trip the JSON and check the new `artRevision`, `motionRevision` and 120 placements.

Compare [shaded contours and finger overlaps](../tools/hand_axes/README.md#finger-overlaps) at full size and in motion on both sides. The browser test checks all 30 native sources for unchanged coverage, protected rim colors, unchanged Idle and limited local edits. All 28 other poses must darken along the silhouette, independently of any internal contact accents. Check the exported `inkRevision` independently of motion and gear.

## Atelier Retro preview

[Package the viewer](../tools/hand_axes/README.md#build) after the optional entrance capture. Run the browser check from the project root with Python Playwright. Set `CHROMIUM` to a browser executable if needed. Set `GODOT` to the Godot editor executable to include the Forward+ comparison. The script creates its own probe and invokes [the Godot reference render](../tests/atelier_retro.gd) for that comparison.

```sh
python -B tests/hand_retro.py
```

Start with a fresh browser profile. Confirm [Retro](../tools/hand_axes/README.md#retro-preview) starts off. Toggle V in Grid, Drawings, Flipbook and Fullscreen. On a paused frame, compare the presets, sliders and Defaults. In **Dungeon · 16:9**, check both resolutions and zoom in on the ink, fingertip gaps and colored rims. The dither should stay aligned with the shot.

Check **Game settings** on the local server and the packaged HTML. Verify that `/retro.json` exposes only the three Retro values and that the file uses its build snapshot. Reload after a preview adjustment. Review notes and game tuning must stay intact. Check lighting, reticle and damage in the game itself.

## Annotating hands

These checks belong to the standalone historical 19-view tracing archive. Run them after import only when maintaining that archive.

```sh
godot --headless --path . --script res://tools/hand_axes/export.gd -- --test-no-mouse-capture
godot --headless --path . --fixed-fps 60 --script res://tests/axis_views.gd -- --test-no-mouse-capture
node tools/hand_axes/package.mjs
```

Inspect `proof/hand_axes/overview.png` for clean fingers and wrists. The test scrubs both wrists and checks all 19 PNGs against the painted cells, including the 11 shared drawings. In [the offline study](../lab/ring/README.md#trace-the-finger-axes) test drawing before and after zooming, Occluded, Undo, reload and a JSON round trip in a fresh browser profile. Confirm that another sheet's annotations cannot overwrite the current study.

## Headless checks

```sh
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script res://tests/verify.gd -- --test-no-mouse-capture
```

[The suite](../tests/verify.gd) audits scenes, inherited models, collisions and external maps. It checks paths across 16 generated seeds, then exercises the HUD, jumping with focus on the texture toggle, texture switches, movement, casts, damage, defeat, replay, victory and regeneration. Expect exit code zero and `Gameplay tests complete. Errors 0`.

After replacing architecture, prop or enemy textures, regenerate the derived `small/` and `point/` folders with `godot --headless --path . --script res://presentation/bake_variants.gd`. Repeat import and verification. Reduced enemy frames are 256 × 256 each within a 1024 × 512 atlas.

For jump, steps, fingers and surface contacts use the same headless command with `tests/locomotion.gd`, `tests/fingers.gd` and `tests/impacts.gd` in place of `tests/verify.gd`. Allow at least 1,400 ticks for the locomotion test. It checks floor seams, contact timing, a wall, flight, casting and a low ceiling.

For [hand motion](../lab/fingers/motion/README.md) run `tests/motion_mesh.gd` to check both palms, ring seats, seams and triangle winding. Run `tests/hand_motion.gd` at 60 fps, headless and in Forward+, with the capture guard. It checks walk and sprint phase, takeoff, apex, impact, switching modes during a charge, holding through movement, release in the air, early release, cancellation and single casts. The test selects 100% finger speed and 0% tremor for the authored timing checks.

For [Grasp](../lab/fingers/grasp/README.md) run `tests/grasp_captive.gd` and `tests/grasp.gd` at 60 fps with the capture guard. Repeat the latter in Forward+ at 1280 × 720, 1024 × 768 and 1920 × 1080. Check the four paintings and cuff position in both modes. Release before Crush, press again during the return, try the preview, move Crush, cancel into the collection, alternate the hands and let the flame kill a bound target. Confirm one hand layer per frame, no stranded effect and one credit per hit.

Run `tests/right_sustain.gd` for the right Push mesh and `tests/grasp_swap.gd` for the playable pair. Repeat the latter at the same three Forward+ sizes. Check X and the header button, remapping under pressure, dropping the victim, resuming the rehearsal, recovery of ReleasePoint and alignment of the visible jet with both palms at maximum zoom.

For [Grasp on release](../lab/fingers/undertow/README.md) run `tests/undertow_pose.gd` to scrub both F6 previews at one millisecond intervals. Check the three rotation and four squeeze paintings, the full sleeve margin, lighting and Hold to Release continuity. Run `tests/undertow.gd` at 8, 12, 30, 60 and 144 fps headless and at 60 fps in the three Forward+ sizes above. Hold through three loops, tap, cancel, swap and fire the other hand. Check the first closed fist against the single death on Crush. Run `tests/undertow_burst.gd` for the first visible splatter, two simultaneous bursts and the contact heights. Use `tests/undertow_color.gd` to check both wrist palettes after swapping, including the bindings, jet and lethal hit.

Run `tests/undertow_tremor.gd` at 60 fps for a three-loop lift on each wrist. Check sleeve motion, a steady 3° FoV reduction, continuous lens shake with a fixed aiming ray, finger tremor at zero and back to 60%, and a steady fist at impact. With `--video` the test records both wrists at their default intensity without the slider check. Run `tests/hand_motion.gd` and `tests/channel_tuning.gd` if changing the shared grip waveform.

Run `tests/undertow_camera.gd` at 60 fps with the capture guard. It opens R on a live lift, drags the FoV slider, isolates both camera effects and checks safe release, rehearsal, defeat and separate saved settings for Charged. Forward+ writes `proof/channel-grasp-<width>.png`. Check the live captive and Camera tab together.

Run rendered trials one at a time. Focus changes can interrupt a held input. The following replay writes full gameplay frames under `proof/`. Check 151 → 152 and 280 → 281 for the first closed fist and the onset of the burst together. Check 93 for the open palm and 251 for the opposite wrist firing at the same time. Retro starts on the right. Native starts on the left.

```sh
godot --path . --rendering-method forward_plus --fixed-fps 60 --script res://tests/undertow_reel.gd -- --test-no-mouse-capture
```

For a movie, add `--write-movie proof/undertow.avi` before `--script` and `--video` after the capture guard.

For [Sustained](../lab/fingers/sustained/README.md) run `tests/sustained.gd` and `tests/sustained_sights.gd` at 60 fps with the capture guard. Repeat in Forward+ at 1280 × 720 and 1024 × 768. Check both input orders, both marker positions including maximum FoV reduction, early release, damage, cover and safe preview. The sight check exercises all 16 masters, both pixel sizes, C2 fallback, the preview timer, the V key and button, resume, real mixed damage, victory and reload. Also run that test at 1920 × 1080 in Forward+. It measures A1 against a real target in both modes and renders `proof/fire-picker-WIDTH.png`. Check the center, outline and accents against the Warden and green flame with 2, 4 and 8 px Retro blocks. Compare B2 in the dark hallway in both modes. Its footprint must stay at 24 px at 720p or 32 px at 1080p when toggling V.

Use the same headless command for `tests/sight_rewards.gd` and `tests/sight_storage.gd`. These check all 15 unlocks, duplicate hit prevention, both spell orders and interleaved writes to a disposable profile.

Run `tests/channel_tuning.gd` with the same 60 fps flags, headless and in Forward+. It checks the live grip defaults, half and full zoom with a longer cast, continuous shake, unchanged aim, dragging beyond the panel, Retro presets, quick recasting, movement, normal fire, safe cancellation and the settings retained after a retry or new dungeon. Compare `proof/channel-camera-1280.png` and `proof/channel-retro-1024.png` after rendering at 1280 × 720 and 1024 × 768.

Run `tests/tuning_persistence.gd` with the same flags to verify autosave, the shared video options, separate camera controls, two open windows, copied JSON, reset and recovery from invalid input. To test a full shutdown, append `--save-pass=ID` after the capture guard and rerun with `--load-pass=ID`. Use the same fresh numeric ID for both. The test only uses a disposable `user://tuning-test-ID.json` and substitutes a recording function for the operating system clipboard. With the capture guard, ordinary tests use memory only.

For the [left Idle robe study](../lab/robes/README.md), run `tests/robe_fit.gd` and `tests/robes.gd` at 60 fps with the capture guard. The first checks the shared wrist, mint edge, loose threads and full Violet outfit against the painted Rest. The second checks live swaps, frozen comparison, Retro and recovery from a cast. Render the latter with Forward+ to compare `proof/robes-skin-1280.png`, `proof/robes-violet-1280.png` and `proof/robes-crimson-1280.png` at one instant.

For the [painted idle study](../lab/fingers/idle/README.md) run `tests/idle_fingers.gd` and `tests/idle_play.gd` headless at 60 fps. Allow 1,500 ticks for the dungeon test. The desk checks both meshes, travel, triangle winding, loop seams and continuous playback across the timeline boundary. The dungeon checks independent phase, equipment and return from single, combined and cancelled casts. Repeat `tests/idle_fingers.gd` with Forward+ at 1280 × 720. Compare `proof/idle-pair-left.png`, `proof/idle-pair-right.png` and `proof/idle-pair-right-retro.png`. Keep both cuffs and ring settings still at peak curl.

Run `tests/ring_proxy.gd`, `tests/ring_session.gd` and `tests/ring_bench.gd` with the headless flags above for the ring workbench. Check mirrored rotation, depth, reversible edits and the projected tip-to-tip trace in all 24 cases. Save tests must use temporary fits. With the rendering flags below, the bench test also captures the main view and a right-hand Channel view under `proof/`.

For [painted hands](../lab/painted_casts/README.md), run `tests/painted_casts.gd` headless to check both hands, K and E during casts, both single casts, full charge and early release. Run `tests/painted_comparison.gd` with Forward+ at 1280 × 720, 60 fps and the capture guard. Compare the original in-game material and the trial in a fixed viewport at 11 frozen instants and light settings. Expect zero changed pixels outside the jewelry and its glow, and zero inside the sampled stone in the nine unobstructed views. Inspect the partial band behind the index in `proof/painted-channel.png` and `proof/painted-channel-retro.png`. The two casts must use the same wrist motion, pose, release time and lighting in both panes. For the eight full-set captures, turn spell light off before sampling the index band and thumb gem. Before bloom, Rest must match the original outside the thumb patch. Check the rendered emerald centre within 1.5 screen pixels of each local guide. Compare `proof/painted-thumb-axis.png` and its `-clasp`, `-push` and `-channel` views. Rest and Clasp trace the two owner annotations. Push and Channel still use provisional axes. A passing test confirms registration against a guide, which still needs a visual check. Inspect `proof/painted-set-channel.png` and `proof/painted-set-channel-retro.png` for the index overlap. The original source stays visible on the left.

For [the archived Blender hand study](../lab/hand_rig/README.md), follow the export and bake steps in that guide. Run `tests/hand_rig.gd` both headless and with Forward+. Compare the still drawing with the rig and the two-layer playback. Review the open palm and the view from the side before approving a pose. Append `--video` after the no-capture flag to record 180 comparison frames under `proof/left-frames/`.

For [the archived cast Actions](../lab/hand_rig/casts/README.md), run `tests/play_casts.gd`, `tests/hand_casts.gd` and `tests/cast_bake.gd` using the headless flags above. Use Forward+ for the last two to compare both panels, ring occlusion, all 76 reloaded frames and all 380 nail anchors against the skinned mesh. Append `--video` after the safety argument on `tests/hand_casts.gd` for a 60 fps review sequence under `proof/cast-frames/`. The sequence includes regular and quarter-speed playback, spell light off and on, native and Retro. The ring may be partially hidden by the index during Channel. Check the transition to early release while playing.

## Rendered checks

These commands open a rendering window and write local PNGs under `proof/`. They need a Forward+ display. Use the fixed resolution and frame rate for repeatable pose crops.

```sh
godot --path . --rendering-method forward_plus --resolution 1280x720 --fixed-fps 60 --script res://tests/capture.gd -- --test-no-mouse-capture
godot --path . --rendering-method forward_plus --resolution 1280x720 --fixed-fps 60 --script res://tests/props.gd -- --test-no-mouse-capture
godot --path . --rendering-method forward_plus --resolution 1280x720 --fixed-fps 60 --script res://tests/ring.gd -- --test-no-mouse-capture
```

Run the last command three more times, appending `--domani`, `--vesper` and `--band` separately. The default tests the emerald. In each `*-compare.png`, read the rows as original, bare and equipped. Check alignment through rest, clasp, push and channel.

For the separate fitting lab, use the same rendering flags with `tests/fitting.gd` for the left middle finger projections, `tests/wardrobe.gd` for eight isolated slot toggles and casts, and `tests/ink.gd` for the A6 study. In Wardrobe the empty set must match the clean gameplay hands pixel for pixel in all four poses in Native and Retro. Use `tests/marks.gd` at 1500 × 1500 for the complete 9 × 9 book. Compare the bare and equipped wrists and the ink at both full size and gameplay scale.

For the animated tips and impact sheets run `tests/fingers.gd` and `tests/impacts.gd` in Forward+. Check `proof/fingers-compare.png`, `proof/impacts.png` and `proof/impacts-surfaces.png`. For a repeatable recording of a running jump, wall and floor shots, and charged release, use the following command. This test uses the finger lab and leaves the enemies still to make comparison easier. Append `--native` to compare unfiltered artwork.

```sh
godot --path . --rendering-method forward_plus --fixed-fps 60 --write-movie proof/take.avi --script res://tests/showcase.gd -- --test-no-mouse-capture
```

Review logs and images even after a clean exit. Compare `startup.png`, `arrival.png` and `retro.png`, inspect `props-side.png` and confirm the charged hit defeats the Warden. The earlier WebGL prototype lives separately. Sampling, glow, frame timing and font rendering can differ.
