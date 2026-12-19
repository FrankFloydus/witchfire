# Verification

Run from the repository root with the Godot 4.8 editor executable available as `godot`. Keep project arguments after the standalone `--`. The capture guard prevents the game from locking the pointer.

## Headless checks

```sh
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script res://tests/verify.gd -- --test-no-mouse-capture
```

[The suite](../tests/verify.gd) audits scenes, inherited models, collisions and external maps. It checks paths across 16 generated seeds, then exercises the HUD, jumping with focus on the texture toggle, texture switches, movement, casts, damage, defeat, replay, victory and regeneration. Expect exit code zero and `Gameplay tests complete. Errors 0`.

After replacing architecture, prop or enemy textures, regenerate the derived `small/` and `point/` folders with `godot --headless --path . --script res://presentation/bake_variants.gd`. Repeat import and verification. Reduced enemy frames are 256 × 256 each within a 1024 × 512 atlas.

For jump, steps, fingers and surface contacts use the same headless command with `tests/locomotion.gd`, `tests/fingers.gd` and `tests/impacts.gd` in place of `tests/verify.gd`. Allow at least 1,400 ticks for the locomotion test. It checks floor seams, contact timing, a wall, flight, casting and a low ceiling.

## Rendered checks

These commands open a rendering window and write local PNGs under `proof/`. They need a Forward+ display. Use the fixed resolution and frame rate for repeatable pose crops.

```sh
godot --path . --rendering-method forward_plus --resolution 1280x720 --fixed-fps 60 --script res://tests/capture.gd -- --test-no-mouse-capture
godot --path . --rendering-method forward_plus --resolution 1280x720 --fixed-fps 60 --script res://tests/props.gd -- --test-no-mouse-capture
godot --path . --rendering-method forward_plus --resolution 1280x720 --fixed-fps 60 --script res://tests/ring.gd -- --test-no-mouse-capture
```

Run the last command three more times, appending `--domani`, `--vesper` and `--band` separately. The default tests the emerald. In each `*-compare.png`, read the rows as original, bare and equipped. Check alignment through rest, clasp, push and channel.

Use the same rendering flags with `tests/fitting.gd` for the left middle finger projections, `tests/wardrobe.gd` for eight isolated slot toggles and casts, and `tests/ink.gd` for the A6 study. Use `tests/marks.gd` at 1500 × 1500 for the complete 9 × 9 book. Compare the bare and equipped wrists and the ink at both full size and gameplay scale.

For the animated tips and impact sheets run `tests/fingers.gd` and `tests/impacts.gd` in Forward+. Check `proof/fingers-compare.png`, `proof/impacts.png` and `proof/impacts-surfaces.png`. For a repeatable recording of a running jump, wall and floor shots, and charged release, use the following command. This test uses the finger lab and leaves the enemies still to make comparison easier. Append `--native` to compare unfiltered artwork.

```sh
godot --path . --rendering-method forward_plus --fixed-fps 60 --write-movie proof/take.avi --script res://tests/showcase.gd -- --test-no-mouse-capture
```

Review logs and images even after a clean exit. Compare `startup.png`, `arrival.png` and `retro.png`, inspect `props-side.png` and confirm the charged hit defeats the Warden. The earlier WebGL prototype lives separately. Sampling, glow, frame timing and font rendering can differ.
