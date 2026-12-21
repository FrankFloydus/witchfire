# Verification

Run from the repository root with the Godot 4.8 editor executable available as `godot`. Start with [import and gameplay checks](#headless-checks). Keep project arguments after the standalone `--`. Use `--test-no-mouse-capture` for every gameplay test to keep the pointer free and isolate saved settings.

Run rendered Play and Training tests one at a time. Focus loss pauses gameplay and cancels held input, which can invalidate mode switches and contact assertions. If a capture is interrupted, repeat the complete take in isolation at the same fixed rate. Investigate any repeatable failure and compare with headless results.

## Project structure

After a domain move, run a clean import in a separate copy without the editor cache. Use `godot --headless --editor --import --path . -- --test-no-mouse-capture`. Check for regenerated paths and UID changes before running the scene suite. Compare the [three inventory sets](standards/inventory.md#dependency-checks) by mapping each old path to its new owner. Equal counts alone can hide a missing asset. The inventory test checks both entry points against the real tree, including their catalog, Atelier, lab isolation and unresolved production references. For glTF, check buffer and image URIs, material names and the importer's extraction paths. Rebuild generated outputs in isolation. Compare tuning and track bytes and check both render modes. Run atelier_retro and glove_overlay with Forward+.

Run `python -B tests/naming.py` and `python -B tests/project_inventory.py` for [placement](standards/naming.md), lookup, graph coverage and [inventory](standards/inventory.md). Run `python -B tests/guide_review.py` and `python -B tests/guide_links.py` for review receipts and links. Use `python -B tools/wf.py check` for the working tree and `python -B tools/wf.py check --staged` for a prepared index. Each public Markdown page under docs should be reachable in at most two links from the [index](index.md). Keep the handoff within 1,600 characters.

### Designer profile checks

Run the following scripts with the same guarded 60 Hz headless command as the Play checks. Use Forward+ for the crest and equipment comparisons.

- [Cast profiles](../tests/cast_profiles.gd) checks shared projectile defaults, local overrides, both power curves and wave reach at 9, 18 and 36 m. Follow with Level Frost and beam resolution.
- [Character profiles](../tests/character_profiles.gd) checks movement, health, interruption, per-spawn isolation and both attack markers.
- [Glove profiles](../tests/glove_profiles.gd) checks order, titles and empty selection. Follow with the glove selector and overlay checks.
- [Dungeon profiles](../tests/dungeon_profiles.gd) checks the authored layout and seed, spawn and layout overrides. Follow with the full gameplay cycle.

R5 compared a clean copy before extraction with the result. The same 48 checks returned identical logs, with four new profile tests. All 128 seed snapshots matched, including ordered room and decoration data. The seven payloads matched at 1,003 launch powers in both scenes. Compare regenerated hand data, motion, audio and derived textures by content, normalizing text line endings. For the two cutouts and the dummy, Godot can regenerate internal names. Compare surface arrays, format, bounds and names after loading the meshes.

For a distribution smoke test use a disposable Windows Desktop preset with all resources, include `data/*.json,game/*.json` and exclude `lab/*,tests/*,tools/*,plugins/*,docs/*,proof/*`. Run `godot --headless --path . --export-pack Pack ../play.zip -- --test-no-mouse-capture` with that preset named Pack. Check archive entries for development files. Boot it with `godot --headless --main-pack ../play.zip --quit-after 65 -- --test-no-mouse-capture`. Repeat with the Practice Hall scene before the guard. This tests resource packaging and startup. Building a standalone executable requires matching export templates.

## Creative references

Use the [visual library](creative/gallery.md) for paired casts and reactions in the live dungeon. Its capture script is a study with a fixed input schedule. Run the tests relevant to the specific behavior as well. If the owner accepts a new direction, follow [guide review](automation.md#guide-review) to replace the superseded example and test the updated brief.

## Playable Hand Atelier

**F5** and the local **Play.lnk** shortcut use [game/environments/catacombs/LVL_Main.tscn](../game/environments/catacombs/LVL_Main.tscn). Run the [input](../tests/play_input.gd), [camera](../tests/play_camera.gd), [wrist](../tests/atelier_motion.gd) and [dungeon](../tests/atelier_game.gd) checks. The final command captures the dungeon in Forward+ under `proof/hand_axes/game/`.

```sh
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/play_input.gd -- --test-no-mouse-capture
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/play_camera.gd -- --test-no-mouse-capture
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/atelier_motion.gd -- --test-no-mouse-capture
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/atelier_game.gd -- --test-no-mouse-capture
godot --minimized --rendering-method forward_plus --resolution 1280x720 --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/atelier_game.gd -- --test-no-mouse-capture
```

The input test records requested capture without moving the desktop pointer. Check that Play requests capture and starts with Quick Cast on both wrists. **Esc** and **F** toggle pause. Opening R, M, Tab or K releases the pointer. Closing the panel restores the previous state. Verify that clicks, mouse motion and C leave the player idle with a free pointer and that losing focus cancels a held cast.

In **R**, check **Preview charge** and **Preview lift** while the player and enemies stay paused. Adjust FoV reduction, shake and frequency separately on Charged and Grasp. Verify single and combined charges, Grasp and Undertow, recovery and simultaneous effects with a fixed aiming ray. Changing Charged finger speed, tremor or motion should preserve the wrist transform.

Inspect `geared.png`, `geared-native.png`, `crimson.png` and `spells.png`. Verify left and right selection separately and switch robes with jewelry hidden. Compare Ward on release with Retro on and off, pair Invocation with a charged hand and try Sustained on both sides. Check that Q leaves a right-hand charge or stream active. Compare `lift.png` and `lift-right.png` against their `-native` captures. Check the palm heel above the bottom edge through Hold and inspect `lift-crush.png` for the fist at impact.

Run these scripts with the same Godot flags. Use Forward+ for visual checks.

- [Hand position](../tests/hand_settings.gd) checks bare and dressed wrists, changing robes, extreme height and spacing, and reset with Retro disabled. Compare `hands-panel.png`, `hands-neutral.png`, `hands-tuned.png`, `hands-native.png` and the `hands-*-in.png` and `hands-*-out.png` corners.
- [Robe cycle](../tests/robe_cycle.gd) covers the initial level 1 robe, both wheel directions, legendary jump, hidden state, menus and HUD. Compare `proof/hand_axes/game/robe-hud-*.png` at 1280 × 720 and 1024 × 768 with Retro on and off.
- [Base colors and seams](../tests/atelier_native_robes.py) checks 124 bases and dye migration. Compare the shadow before and after at the same time in the four shadow sheets under `proof/robe_bases/`. Inspect catalog and worn pages, then [render Rest and Ward](../tests/robe_bases.gd) for both wrists including the nine Ritual replacements. Follow [the robe checks](../lab/robes/wide/README.md#verification).
- Follow the [glove guide](gloves.md) for the [overlay test](../tests/glove_overlay.gd) in minimized Forward+ with the capture guard. Compare each model sheet with `proof/glove_overlay/bare.png` and review the labeled crops in `comparison.png`. Require zero alpha differences across 120 static and 40 flexed drawings and unchanged nail samples on the static drawings. Linen Wraps stay outside this test.
- [Glove selector](../tests/atelier_gloves.gd) uses the [full test catalog](../tests/full_casts.tres) to check H, Y, Tab, simultaneous equipment and Ward. Keep the smaller Play catalog intact. [Gothic robes](../tests/gothic_picker.gd) and [robe glow](../tests/robe_glow.gd) cover the catalog and per-robe settings.
- The [hand effects test](../tests/hand_cast_fx.gd) checks holds, gestures, cancellation and five glove sets. Compare `single-held`, `both`, `both-bare`, `both-alt` and `release` in `proof/hand_axes/glove-study/game/`.
- [Scorch](../tests/scorch.gd) checks projectile contact, beam path, release between damage ticks, two wrists, recycling and fade. See [visual checks](scorch.md).

## Cast definitions

Run [ability_migration](../tests/ability_migration.gd) headless at 60 Hz with `-- --test-no-mouse-capture`. It checks the Play catalog UID, spell order, defaults, wrist payloads, both levels and the original seven paired slots against `c90d2d9`, including assembled sample counts, impact times and durations. Rebuild [the tracks](../lab/hand_library/README.md#training-gesture-trials) in a disposable copy and compare the 14 Twin files and the three independent trial files. Verify [browser samples](../tools/hand_axes/README.md#game-preview) when IDs or filenames change.

Run the [foundation check](../tests/cast_foundation.gd) and [picker check](../tests/cast_picker.gd) with the Play checks above. Expect zero errors. The isolated loadout fires on Grasp closure without a captive, checks delayed emissions and wrist restrictions and rejects unsafe early exits. Keep the editable [catalog](../data/catalogs/CAT_Play.tres) separate from the [regression library](../tests/full_casts.tres) with nine wrist spells and paired charge. Check Rimebind below when changing any shared marker or origin.

```sh
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/cast_foundation.gd -- --test-no-mouse-capture
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/cast_picker.gd -- --test-no-mouse-capture
```

## Hit resolution

Run these at 60 Hz with the guard. Use `--trace-hits` after the guard on a gameplay test to print one JSON line prefixed `HIT` for every resolved contact. Leave the flag out for normal play. The physics frame identifies the tick. Sequence records actual processing order per resolver. Play shares one resolver across player shots, waves and beams. The isolated Warden probe in the hit test starts its own sequence at 1. The IDs are local to the run. HP is −1 on scenery and dummies. A session of −1 means there is no launch-session filter.

```sh
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/hit_resolution.gd -- --test-no-mouse-capture
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/beam_resolution.gd -- --test-no-mouse-capture
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/twin_push.gd -- --test-no-mouse-capture --trace-hits
```

[Hit resolution](../tests/hit_resolution.gd) checks F6 identity across shared payloads, a reset during flight, scenery, wave attribution and an isolated Warden probe for interruption, refresh, lethal overkill, duplicate kill suppression and bounded history. [Beam resolution](../tests/beam_resolution.gd) checks separate wrists, per-tick deduplication, reset and lethal HP accounting against a Warden. Compare with [dual casting](#dual-casting-trial), [the calibration run](balance-lab.md) and [the roadmap](ability-roadmap.md) before changing damage rules.

## Dual casting trial

Use [these controls](cast-authoring.md#dual-casting-trial) in Play. Face the practice target on the right before moving. Compare DPS with both wrists held through at least ten seconds. At 100% Quick Cast expect about 33–34 hits per hand per ten seconds. Check the first two markers for each start mode. Use Backspace during sustained firing, then Reset DPS meter in R. Both should clear samples without changing the profile. Change speed and confirm a fresh measurement with no delayed damage from the previous profile. Verify that only C charges both hands. Turn back to the corridor for combat. Repeat with V.

Run [cadence](../tests/cadence.gd), [DPS attribution](../tests/cast_meter.gd), [entrance practice](../tests/training_dummy.gd), [tuning layout](../tests/casting_ui.gd) and [persistence](../tests/tuning_persistence.gd) using the command above with the respective script path. For rendered evidence, omit `--headless` and use `--minimized --resolution 1280x720` with the guard. For a sustained comparison, add `--compare-rhythms` after the guard on the practice check and allow at least 10,000 frames. It measures 30 seconds per mode after a one-second warm-up with a two-tick input offset at 60 Hz. The practice check writes entrance, settings, target, native and live frames under `proof/dummy-*.png`.

## Performance Lab

Use [the F6 scene](../lab/performance/performance_lab.tscn) for the [Shatter comparison](../lab/performance/README.md). Check 20 mixed enemies, both display modes and three waves per mode. Expect 12 measured rows in the CSV, 20 reused effects in Pool and Both, 5,000 particles in Budget and Both, and 40 idle effects at the end. Clicking each row selects the last trace for that mode. Try Esc mid-wave and Reset before a cold run.

```sh
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/shatter_bank.gd -- --test-no-mouse-capture
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/performance_lab.gd -- --test-no-mouse-capture --repeat
godot --minimized --rendering-method forward_plus --resolution 1920x1080 --path . --audio-driver Dummy --script res://tests/performance_lab.gd -- --test-no-mouse-capture --measure --repeat
```

Run the last command again with `--native` after the guard. Use real elapsed time for measurements. Each run writes a CSV and final screenshot in `proof/lab-*-timed.*`. For visual checks replace `--measure --repeat` with no extra arguments and add `--fixed-fps 60` before `--script`. This captures freeze and debris during warm-up. Ignore the timings from fixed-step runs.

## Training Ground

Open [LVL_PracticeHall.tscn](../game/environments/training_ground/LVL_PracticeHall.tscn) in the Godot 3D editor before F6. Check Practice, Pair, Trio and Quintet under Stage. Expand Stage → Dungeon to inspect Floor, Vaults, walls and Lamps. Check the center sightline to each station with and without Retro. For a fresh measurement use Backspace.

```sh
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/training_ground.gd -- --test-no-mouse-capture
godot --minimized --rendering-method forward_plus --resolution 1280x720 --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/training_ground.gd -- --test-no-mouse-capture
```

The [test](../tests/training_ground.gd) inspects saved architecture, player and target meshes before tree entry in both paths. It plays LVL_PracticeHall.tscn by default. Append `--legacy-path` after the guard to exercise the inherited LVL_TrainingGround.tscn too. It checks clear sightlines and uses a 3.5 m sphere at each station to find 1, 2, 3 and 5 distinct targets. This probe deals no damage. The headless pass shoots every target, checks DPS attribution, reset and tuning isolation. Forward+ captures the stations, ceiling, wall and live meter under `proof/training-*.png`. Run the [F5 entrance regression](../tests/training_dummy.gd) alongside it.

### Cast camera motion

Run [camera_motion.gd](../tests/camera_motion.gd) and [camera_contacts.gd](../tests/camera_contacts.gd) with the headless flags below. Check mirrored yaw, simultaneous cancellation, aim stability, charge, release, loss of focus via play_input, muted profiles, live versus Hands only, one physical contact per flight and a miss. Repeat [tuning persistence](../tests/tuning_persistence.gd) in two processes with `--save-pass=ID` and `--load-pass=ID` after the guard. Use a fresh numeric ID. Verify all three profiles and global strength survive.

```sh
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/camera_motion.gd -- --test-no-mouse-capture
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/camera_contacts.gd -- --test-no-mouse-capture
godot --minimized --rendering-method forward_plus --path . --fixed-fps 60 --audio-driver Dummy --write-movie res://proof/camera-motion.avi --script res://tests/camera_motion.gd -- --test-no-mouse-capture --reel
```

Use a different output path and add `--native` for a second reel. Watch the reticle during right, left, simultaneous, 5 and fully charged 6. In R check all five Camera Motion groups at 1280 × 720 and 1024 × 768. Reset one profile and verify the others survive. Keep the approved wrist sources unchanged.

### Level Push Frost

```sh
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/status_definition.gd -- --test-no-mouse-capture
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/effect_architecture.gd -- --test-no-mouse-capture
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/level_frost.gd -- --test-no-mouse-capture
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/freeze_effect.gd -- --test-no-mouse-capture
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/practice_ice.gd -- --test-no-mouse-capture
godot --minimized --rendering-method forward_plus --resolution 1280x720 --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/level_frost.gd -- --test-no-mouse-capture
```

The [status definition test](../tests/status_definition.gd) checks validation and receiver compatibility. [Effect architecture](../tests/effect_architecture.gd) fires Rimebind from both wrists in Practice Hall. Verify that a temporary left-only adjustment survives dispatch, leaves the right wrist and the shared status untouched and clears on the next unmodified left cast. Contact edits must stay local. Raw deliveries must retain their own damage even when the shared damage resource has an override.

[Level Frost](../tests/level_frost.gd) compares live slot 5 to 7 at Quintet from spawn. Both emit once at Impact and hit three identical targets for 6 total. The two outside targets stay warm. Check the release, control, frozen and thawed frames in `proof/level-frost-*.png` for both Retro and native rendering. For a comparison reel insert `--write-movie res://proof/level-frost.avi` before `--script` on the rendered command.

The headless run also checks a fixed override, mutation after launch, freeze without damage on a Warden and dummies, a damage-only ice dart and Hands only suppression. [Enemy timing](../tests/freeze_effect.gd) checks short and long freezes and refresh. [Practice ice](../tests/practice_ice.gd) isolates per-target overlays, pause, recoil, renewal and cleanup. Rerun the hit, beam, Rimebind and paired checks when changing the calculator.

### F6 paired gestures

[Framing](../tests/gesture_framing.gd) samples one authored cycle per ability and allowed side, plus idle and movement, at roughly 60 Hz. It includes archived Snap. Inspect `proof/gesture-framing.csv` for time-averaged active wrist scale, exact key scale peaks and sampled coverage by both hands with Ragged Violet and saved hand tuning. The center is the middle 30% of width and one third of height. Focus covers a smaller window measuring 10% of width and 11% of height. Reticle frames count samples with an opaque pixel at the exact center of the 640 × 360 pass. This isolates the hands and sleeves from HUD and VFX. A blocked reticle fails the three new gesture checks with the current framing. Review large charge peaks in context.

[Reference trials](../tests/gesture_trials.gd) check both throwing wrists, synchronized fist closure, tear displacement, the unused 0 key, actual launch count, slow playback and interruption. Use the same fixed clock for normal and rendered runs. Append `--write-movie res://proof/gestures.avi` before `--script` and `--reel` after the guard on the rendered run for a 60 Hz comparison. The reel skips slow and interruption tests. Inspect `proof/gestures/` for bare native and equipped Retro frames.

```sh
godot --minimized --rendering-method forward_plus --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/gesture_framing.gd -- --test-no-mouse-capture
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/gesture_trials.gd -- --test-no-mouse-capture
godot --minimized --rendering-method forward_plus --resolution 1280x720 --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/gesture_trials.gd -- --test-no-mouse-capture
```

```sh
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/gesture_phases.gd -- --test-no-mouse-capture
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/twin_push.gd -- --test-no-mouse-capture
godot --minimized --rendering-method forward_plus --resolution 1280x720 --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/twin_push.gd -- --test-no-mouse-capture
```

[Phase tests](../tests/gesture_phases.gd) exercise slices, ordering and invalid inputs. [The room test](../tests/twin_push.gd) checks the nine paired slots, per-key release, early and full charge, preview isolation, mixed brace joins, Seal wrist drift, Level knuckle height, wrist travel and lock timing, live hits, a miss and cancellation. The rendered run saves `proof/push-*.png`. Compare `level-ready` with `level-front` and inspect `seal-sign` beside `native-seal`. For a silent motion reel add `--write-movie res://proof/push-compare.avi` before `--script` and append `--reel` after the guard. Its order is 5, 6, 4, 3, 1, 2. Add `--drive` after `--reel` to record only 5 and 6, first hands alone and then live. For a fixed-time comparison substitute `res://lab/hand_library/twin_push/drive_proof.gd` for the rendered test above. Inspect `proof/drive/after` at 0, 70, 100, 170 and 340 ms after Thrust with sleeves and bare arms in native and Retro.

## Rimebind

Open [Play](../game/environments/catacombs/LVL_Main.tscn) with F5. From two Quick Casts equip Rimebind on the right in Tab, tap LMB on the Warden and hold RMB until the third hit. Look for a single frozen kill. In a separate run equip Rimebind on the left as well, aim the left wrist at the Cantor and let both thaw. V switches Retro. Check the [dart](images/rime-flight.png), [paired freeze](images/rimebind.png) and [shatter](images/rime-shatter.png).

Run the following scripts with the same guard as the [Atelier checks](#playable-hand-atelier).

| Headless test at 60 Hz | Watch for |
| --- | --- |
| [rime_migration](../tests/rime_migration.gd) | Stable ID and UID, serialized library paths, both projectile profiles and wrist scenes, Play and Training spellbooks and shared Frozen in slot 7. |
| [rime_cast](../tests/rime_cast.gd) | Picker, Push marker, mixed hold and tap, cancellation, cover, expiry, pursuit and a segment starting inside a target. |
| [rime_aim](../tests/rime_aim.gd) | Both wrists on a slanted plane at 0.75, 1.3, 3.5, 9 and 24 m. Ten shots isolate fixed aim and recoil. Ten more measure drift at contact with idle breathing active. Repeat in Forward+ at 1280 × 720 for the Play aspect ratio. |
| [rime_enemy](../tests/rime_enemy.gd) | Attack cancellation, reapplication, grip, pause and fresh windup after thaw. |
| [rime_shatter](../tests/rime_shatter.gd) | Paired deaths, lifted height, duplicate damage, ordinary first lethal ice hit, recovery and cleanup. |
| [impacts](../tests/impacts.gd) | Visible tip alignment and surface contacts. Repeat in Forward+ for the [surface sheets](effects.md#verification). |

[Record](../tools/rime_reel.gd) one take at a time. Omit `--native` for Retro. Replace `--pair` with `--shatter` for a mixed kill, `--cantor` for the left hand alone or `--menu` to inspect the right-hand choice and single cast. For sound, replace `--audio-driver Dummy` with `--write-movie proof/rime/pair-native.avi` after creating the output directory. Give each take a separate movie path.

```sh
godot --minimized --rendering-method forward_plus --resolution 1280x720 --path . --fixed-fps 60 --audio-driver Dummy --script res://tools/rime_reel.gd -- --test-no-mouse-capture --pair --native
```

In `proof/rime/{native,retro}/Pair` compare frames 019 and 080 for direction, 030 for the first contact, 129 for both frozen enemies and 165 for the Warden returning to guard. In `Shatter` compare frames 117, 129 and 165 for separation, spread and fall. The script drives the entrance at fixed times with the pointer free. Repeat an interrupted take after a window focus change.

## Hand Atelier

Regenerate the paired samples after changing Motion or the runtime library. Run the transform check from the project root.

```sh
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tools/hand_axes/game_preview.gd -- --test-no-mouse-capture
node tools/hand_axes/atelier.mjs
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/game_preview.gd -- --test-no-mouse-capture
python -B tests/game_preview.py
```

With the local server running, pass `http://127.0.0.1:8731/` to the Python check. For a live file-tab check set `ATELIER_LIVE=1` and omit the URL. Expect 20 visible sequences and 26 active drawings. The archive still stores 22 clips, 30 drawings and 5,528 wrist transforms within 0.01 px of Godot at the four artwork corners. Compare the gesture when toggling Game and Drawings, including Rest R during Ward L. Check live updates while paused, offline file loading, repeated paste across all three gear types and both layer scopes. Keep the owner's review and project profile untouched.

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

Run `python -B tests/atelier_palettes.py` against the built Atelier. Check free HEX, picker and preset changes in the rendered art, palette management, reload, legacy data, canceled import and a confirmed JSON merge. The equipment round trip checks saved palettes in the game manifest.

In Collection, **New** shows 30 rings, 15 bracelets or 20 robes. [The legendary gallery test](../tests/atelier_legends.py) captures all three galleries and compares the same Ward frame with two profiles loaded through Game. Check `proof/hand_axes/legends-native.png` and `legends-retro.png`. Game uses its own profile, independent of the Drawings Retro switch.

Open [Hand Atelier](http://127.0.0.1:8731/) or `proof/hand_axes/Atelier.html`. Expect 22 visible animations, 1,678 samples and 26 active Bare drawings. The [archive](../lab/hand_library/poses.json) retains all 30 sources. Turn Back, Palm Open and Palm Curl should be absent from playback, Drawings and active fits on both sides.

Check the 152 wide cuts against all 30 bare forearms, plus all 154 hemlines through every clip and both rims. Test painted, original and multiply, fixed legendary palettes, per-model finishes, local and shared adjustments, copying, reset and migration. Check the [sleeves on Ward](http://127.0.0.1:8731/?robe=vest118#gear/ward_seal-left) and the opposite Turn Palm with V and G toggled. Inspect both slim and flared shapes for matte rectangles and bottom cuts. Run the equipment round trip with multiple texture pages. Check 13,182 default tiles including 19 eye frames and 41 Ossuary frames and compare Godot captures `orrery-native.png`, `orrery-retro.png`, `robe-levels.png` and `robe-legendaries.png`. Try positive and negative sleeve Roll in both scopes on each side. Compare the same bracelet, the silhouette and the exact reset. Use `--robe-proof` after the no-capture switch on the GPU test for thirty Ward crops in `legendary-game-native.png` and `legendary-game-retro.png`.

For [The Adder’s Vigil](http://127.0.0.1:8731/?robe=vest119#gear/rest-left), check the nine sockets at every integer Roll from −60° through +60°, including the first eyelid against the horn. The [browser test](../tests/atelier_vigil.py) checks motion, pause and the silhouette. Use `--robe-proof` to compare `vigil-start` and `vigil-motion` with both `-native.png` and `-retro.png` suffixes. Verify that eye motion pauses with the game and survives a pose change. Check another robe for stray eyes.

For [Ossuary](http://127.0.0.1:8731/?robe=ossuary#gear/ward_seal-left), the [browser test](../tests/atelier_ossuary.py) checks six pairs of orbits through 121 rolls, jaw travel, loop closure and independent pause. Check the Godot Ward captures `ossuary-native.png` and `ossuary-retro.png` at one second with jewelry hidden. The large left skull opens its mouth first in these shots. Try both cuff orders, then switch to Vigil to check for stray light. Compare 0° and ±45° at neutral scale and with Width 86% and Length 114%. Check wrist anchoring, jaw registration, Mirror and undo, then verify the exported matrices and an older review without scale fields.

Check both [Ward tracks](../lab/hand_library/README.md#ward) against Sustained in Bare, Gear and Retro. Frame 10 keeps the original sign. Hold and Lower match and all three free fingers move during the loop. Compare each silhouette at 46–52 with the rotated contact painting, allowing the hook and thumb to relax. Check the index nail, forearm, cuff, clear aim and return to Rest at 53. Import the earlier Push trial and verify that only Ward clip and frame votes reset, with notes intact.

Snap is retired from the active workspace. Check that Grid, Flipbook, Game, Drawings and direct links never select either side of Snap. Preserve archived Press and Strike registration and all prior fits across import and export. The extended Godot fixture can still load Snap for regression tests.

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

After replacing architecture, prop or enemy textures, regenerate the derived `small/` and `point/` folders with `godot --headless --path . --script res://game/ui/display/bake_variants.gd`. Repeat import and verification. Reduced enemy frames are 256 × 256 each within a 1024 × 512 atlas.

Use the same headless flags with the following scripts.

- [Locomotion](../tests/locomotion.gd) checks floor seams, footfalls, jumping, a wall, a low ceiling and casting in flight. Allow at least 1,400 ticks.
- The [impact test](../tests/impacts.gd) checks flight, wall, floor and corner contact, impact orientation and cleanup. [Undertow burst](../tests/undertow_burst.gd) checks burst placement and simultaneous kills.
- [Tuning persistence](../tests/tuning_persistence.gd) checks autosave, independent profiles, concurrent edits, copy, reset and recovery. To check a process restart with this script or `tests/hand_settings.gd`, append `--save-pass=ID` after the capture guard and rerun with `--load-pass=ID`. Use a fresh numeric ID for each pair. The two passes use a disposable profile. Verify that [data/tuning/TUN_Game.json](../data/tuning/TUN_Game.json) stays unchanged.
- [Crosshair size](../tests/sight_size.gd) checks K, the six scale steps, preview, timed trial and reload. For a disk round trip append `--save-pass=12345` after the no-capture flag, then `--load-pass=12345` in a fresh process. Choose an unused numeric ID. Inspect `proof/play-sight-size-*.png` in native and Retro.
- The [crosshair test](../tests/sustained_sights.gd) exercises K, all 16 designs, C2 fallback, the timed trial, V, mixed hits, victory and reload. The [reward test](../tests/sight_rewards.gd) checks the 15 unlocks and duplicate hit prevention. The [storage test](../tests/sight_storage.gd) checks interleaved writes to a disposable profile.

Git revision `0d917c1` preserves the old standalone trials and their test commands.

## Rendered checks

Run one test at a time with a Forward+ display. These commands write local PNGs under `proof/`. Use the same flags for `tests/hand_settings.gd`, `tests/tuning_persistence.gd` and `tests/sustained_sights.gd`. Check the panels and crosshair at 1024 × 768 and 1920 × 1080 as well.

```sh
godot --path . --rendering-method forward_plus --resolution 1280x720 --fixed-fps 60 --audio-driver Dummy --script res://tests/capture.gd -- --test-no-mouse-capture
godot --path . --rendering-method forward_plus --resolution 1280x720 --fixed-fps 60 --audio-driver Dummy --script res://tests/impacts.gd -- --test-no-mouse-capture
```

Compare `startup.png`, `arrival.png` and `retro.png`. Inspect `settings.png` and `map.png` and confirm that the charged hit defeats the Warden. Check `impacts.png` and `impacts-surfaces.png` against the [impact sequences](images/impacts.png) and [surface references](images/impacts-surfaces.png). To review a prop such as the [barrel and jug](../game/environments/catacombs/props/SCN_Prop_BarrelAndJug.tscn) in context, use **F5** and inspect its placement in the dungeon.

For tuning and sights, compare `tuning-camera-1280.png`, `play-sight-grid-retro-1280.png` and the native and Retro trial captures. Check the center, outline and accents against the Warden and green flame with 2, 4 and 8 px Retro blocks. Confirm the equipped design returns when a locked preview ends.
