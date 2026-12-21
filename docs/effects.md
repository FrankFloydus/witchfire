# Spell effects in The Hollow Choir

The fire spells below have an editable `VFX_<Variant>_Bolt.tscn` and `VFX_<Variant>_Impact.tscn`. See [Rimebind](#rimebind) for the ice variants. Use [Play](../game/environments/catacombs/LVL_Main.tscn) and open Tab to switch spells. Check repeated impacts with [the surface test](../tests/impacts.gd). Scrub a spell’s own `AnimationPlayer` to inspect its light and painted frames.

| Folder | Caster | Color |
| --- | --- | --- |
| `witchfire/` | Left hand | Green and mint |
| `void/` | Right hand | Deep violet and magenta |
| `combined/` | Both hands | Mint on the left, violet on the right |
| `enemy/` | Cantor | Turquoise and sea green |

## From flight to contact

Point the bolt’s local −Z down its trajectory. `Plasma` follows the bolt. Its **Draw Pass 1 → Material** controls the radius, colors, rotation and flame length. `TrailingEmbers` has a separate process material and stays in world space.

The [spellbook](../game/abilities/shared/spellbook.gd) owns flight, hit detection, placement and cleanup. An impact’s local +Z follows the outward surface normal. The default clearance is 0.027 m. At a corner, the spellbook passes a second world plane to the local material on `Bloom`. Its `rim_plane` holds the unit normal followed by the negative dot product of that normal with a point on the plane. A zero vector disables folding.

[spell_impact.gd](../game/abilities/shared/spell_impact.gd) copies this plane to `Afterfire` after placement. Every new instance changes the angle and reflection of the painted folds. The spell colors, collision normal and particle axis stay fixed. Local materials let simultaneous impacts advance independently.

| Layer | Where to edit | Timing |
| --- | --- | --- |
| `Bloom` | `MAT_<Variant>_ImpactDraw.tres` sets the colors and curl. Animate `cell` and `fade` on the impact timeline. | Twelve irregularly spaced keys. The first three frames pass in 34 ms. The plume disappears by 0.47 s. |
| `Afterfire` | Its **Material Override** paints a broken pressure wave on the struck face. The mesh folds along a second face at corners. | A short flare leaves an imprint that clears by 0.565 s. |
| `Spray` | The method track restarts a one-shot burst using [MAT_Death_SprayProcess.tres](../game/abilities/shared/MAT_Spell_SprayProcess.tres). | Fast chips live up to 0.265 s. |
| `Sparks` | Each variant’s `MAT_<Variant>_SparkProcess.tres` sets speed, damping, gravity and spread. | Heavier fragments fall for up to 0.57 s. |
| `Radiance` | Key energy and range separately. | The light peaks at 16 ms and extinguishes at 0.44 s. |

The impact clip lasts 0.65 s. The default spell lifetime for this scene is 0.69 s. Keep both long enough to finish the last particle.

## Source artwork

The [ImageGen prompts](impact-prompts.md) document both original transparent sheets. Read cells left to right, then down. The shaders use the painted alpha and tint the luminance at runtime.

- [TEX_Spell_Surge.png](../game/abilities/shared/textures/TEX_Spell_Surge.png) is a 1448 × 1086 flipbook with four columns and three rows. Anchor the bright root to the collision as the cloud rolls upward. [SHD_Spell_Impact.gdshader](../game/abilities/shared/shaders/SHD_Spell_Impact.gdshader) blends adjacent frames with premultiplied intensity. The earlier radial `TEX_Spell_Eruption.png` is retained for reference.
- [TEX_Spell_Splinters.png](../game/abilities/shared/textures/TEX_Spell_Splinters.png) is a 1774 × 887 sheet of eight independent fragments in two rows of four. Each particle keeps one shape for its lifetime.
- `game/abilities/shared/textures/TEX_Spell_Hellfire.png` comes from `atelier/catacombs/actors/hellfire.png`. Its eight frames supply the crown at 17 fps and the tail at 19 fps.

## Rimebind

The [left](../data/delivery/projectiles/PRJ_Rimebind_L.tres) and [right](../data/delivery/projectiles/PRJ_Rimebind_R.tres) resources select paired scenes in [rime](../game/abilities/rimebind/). The [dart](../game/abilities/rimebind/projectile/rimebind_projectile.gd) points local −Z along velocity. Place the [icicle](../game/abilities/rimebind/projectile/rimebind_icicle.gd) apex at the projectile origin before scaling. The shaft grows backward for 100 ms. Keep twist axial. The [surface shader](../game/abilities/rimebind/projectile/SHD_Rimebind_Icicle.gdshader) and [snow trail](../game/abilities/rimebind/projectile/SHD_Rimebind_Wake.gdshader) separate the tip, frozen bubbles and darker heel. Keep the vein color local to each wrist.

The [ice hit](../game/abilities/rimebind/impact/rimebind_impact.gd) uses the folding surge, colored chips and a spatial crack. Sixteen slivers fall at 13.8 m/s², bounce on architecture and melt by 0.93 s. Cleanup runs at 1.15 s. Skip hot soot. Compare [freeze and thaw](creative/enemy-direction.md#rimebind) on the two actors.

On a frozen kill the [burst](../game/abilities/shared/frozen/shatter/frozen_shatter.gd) takes the last sprite crop before removal and splits it along a shared triangulation. The [plate shader](../game/abilities/shared/frozen/shatter/SHD_Frozen_Plates.gdshader) preserves the painted silhouette, frosts the exposed edges and bounces the pieces against a floor height probed below the actual chest. Two particle sprays add slivers and powder. Keep one flash and one spatial crack at the lifted height. The burst clears after 3.2 s.

Use the [Performance Lab](../lab/performance/README.md) for simultaneous frozen deaths. Its local pooling and particle limits preserve the painted plates. Check the [reuse test](../tests/shatter_bank.gd) when changing the scene, emitters, audio or shader state. Play retains its existing allocation and cleanup.

## Remains

Place [the death scene](../game/characters/enemies/shared/death/VFX_Death_Death.tscn) upright at unit scale, one meter above the floor. `FlyingRemains` exposes impulse, gravity, bounce and sliding through its process material. Its second draw pass adds contact shadows and blood. The four-by-four sheet `game/abilities/shared/textures/TEX_Spell_Remains.png` comes from `atelier/catacombs/actors/remains.png`. The first two rows contain bone, armor and cloth. The remaining rows contain sprays and stains. Fragments assume a level floor and do not query nearby walls. The pool fades by 5.2 s. Allow at least 5.3 s before cleanup.

## Verification

Run the following commands at the project root. The second requires a Forward+ display. Neither test sends mouse input.

```sh
godot --headless --path . --fixed-fps 60 --script res://tests/impacts.gd -- --test-no-mouse-capture
godot --path . --rendering-method forward_plus --resolution 1280x720 --fixed-fps 60 --script res://tests/impacts.gd -- --test-no-mouse-capture
```

[The test](../tests/impacts.gd) fires real projectiles in the starting chamber. Read `proof/impacts.png` from left to right through the hit. Rows follow the spell table above. In `proof/impacts-surfaces.png`, compare wall, floor and corner from top to bottom. The left pair uses native rendering. The right pair uses Retro. Check that the hot patch stays at the reticle, the smoke clears the surface and the fragments separate from each other.

In `proof/rime-impacts.png` read wall, floor and corner for the left wrist, then the right wrist. Each row samples frames 6 and 19 in native and Retro. The test checks the actual tip and axis in flight. See the [Play comparisons](verification.md#rimebind) for aiming, thaw and shatter.
