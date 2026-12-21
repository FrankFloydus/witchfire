# Finger motion study

> Archived study at `0d917c1`. For current gameplay open [Play](../../game/environments/catacombs/LVL_Main.tscn) with F5. The instructions below document the old study.

Open [Hand motion](motion/README.md) to test the orb, walking, sprinting, jumping and landing. Use [Idle](idle/README.md) for the fixed-wrist comparison. The older experiment below applies fingertip motion across the casting poses.

Open [fingers.tscn](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/fingers/fingers.tscn) in Godot 4.8 and press **F6**. The scene inherits the playable room. **K** toggles finger motion while playing. Compare a few breaths at rest, cast separately with each mouse button, then hold both and release. **V** still toggles Retro. This study leaves the main game and the ring fitting lab independent.

## Tune the movement

Select **Fingers** and adjust **Strength**. The default 1.0 allows up to 5.6 units of travel in the 512-unit painted hand frame. Watch the upper claw and thumb gap while resting. Clasp briefly tightens, Push fans the tips with staggered starts and Channel draws them inward before settling. The two sides use different phases.

[Articulation](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/fingers/articulation.tscn) applies [the study shader](hand.gdshader) to the hand scene's local materials. Timelines still own pose, wrist, heat and release markers. The [joint include](joints.gdshaderinc) rotates only exposed finger ends in the illustration plane. The same coordinates sample paint, relief and fingertip flames. The original drawing supplies all hidden overlaps. Rest and Clasp have three free tips per hand, Push and Channel have five. Avoid moving the hidden tips independently without additional paintings.

In [fingers.gd](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/fingers/fingers.gd), each pair of BONES rows describes left then right. Each entry gives the joint and painted tip measured from the outer edge and pose top. WIDTH bounds the strip around the segment. ARC controls signed travel. Keep the bend beyond the last ring. Retune these coordinates if the source illustration changes. The test checks that the trial shader differs from the original only by its include and one coordinate lookup.

## Verification

Run from the project root.

```sh
godot --headless --path . --fixed-fps 60 --script res://tests/fingers.gd -- --test-no-mouse-capture
```

Append `--isolated` to check only the hand rig against a plain backdrop. The test samples all four poses on both sides, checks pivots and segment lengths, toggles the effect, compares marker positions, counts both single releases and the combined release, and cancels a charge. Its scope ends at the fired signal. Projectiles and audio remain connected in the playable scene.

With a hidden Forward+ display at 1280 × 720, the same test writes `proof/fingers-compare.png`. See [the captured comparison](../../docs/images/fingers-compare.png). Read the original on the left and the study on the right. From top to bottom the rows show Rest, Clasp, Push and Channel. The full room uses Retro on the final row. World particles can advance between samples. Use the isolated run to check the hand silhouettes alone.
