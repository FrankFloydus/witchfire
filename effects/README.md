# Spell effects in The Hollow Choir

Each spell has an editable `bolt.tscn` and `impact.tscn`. Use [Play](../game/main.tscn) and open Tab to switch spells. Check repeated impacts with [the surface test](../tests/impacts.gd). Scrub a spell’s own `AnimationPlayer` to inspect its light and painted frames.

| Folder | Caster | Color |
| --- | --- | --- |
| `witchfire/` | Left hand | Green and mint |
| `void/` | Right hand | Deep violet and magenta |
| `combined/` | Both hands | Mint on the left, violet on the right |
| `enemy/` | Cantor | Turquoise and sea green |

## From flight to contact

Point the bolt’s local −Z down its trajectory. `Plasma` follows the bolt. Its **Draw Pass 1 → Material** controls the radius, colors, rotation and flame length. `TrailingEmbers` has a separate process material and stays in world space.

The [spellbook](../spells/spellbook.gd) owns flight, hit detection, placement and cleanup. An impact’s local +Z follows the outward surface normal. The default clearance is 0.027 m. At a corner, the spellbook passes a second world plane to the local material on `Bloom`. Its `rim_plane` holds the unit normal followed by the negative dot product of that normal with a point on the plane. A zero vector disables folding.

[impact.gd](impact.gd) copies this plane to `Afterfire` after placement. Every new instance changes the angle and reflection of the painted folds. The spell colors, collision normal and particle axis stay fixed. Local materials let simultaneous impacts advance independently.

| Layer | Where to edit | Timing |
| --- | --- | --- |
| `Bloom` | `impact_draw.tres` sets the colors and curl. Animate `cell` and `fade` on the impact timeline. | Twelve irregularly spaced keys. The first three frames pass in 34 ms. The plume disappears by 0.47 s. |
| `Afterfire` | Its **Material Override** paints a broken pressure wave on the struck face. The mesh folds along a second face at corners. | A short flare leaves an imprint that clears by 0.565 s. |
| `Spray` | The method track restarts a one-shot burst using [spray_process.tres](spray_process.tres). | Fast chips live up to 0.265 s. |
| `Sparks` | Each variant’s `spark_process.tres` sets speed, damping, gravity and spread. | Heavier fragments fall for up to 0.57 s. |
| `Radiance` | Key energy and range separately. | The light peaks at 16 ms and extinguishes at 0.44 s. |

The impact clip lasts 0.65 s. The default spell lifetime for this scene is 0.69 s. Keep both long enough to finish the last particle.

## Source artwork

The [ImageGen prompts](impact-prompts.md) document both original transparent sheets. Read cells left to right, then down. The shaders use the painted alpha and tint the luminance at runtime.

- [surge.png](textures/surge.png) is a 1448 × 1086 flipbook with four columns and three rows. Anchor the bright root to the collision as the cloud rolls upward. [impact.gdshader](shaders/impact.gdshader) blends adjacent frames with premultiplied intensity. The earlier radial `eruption.png` is retained for reference.
- [splinters.png](textures/splinters.png) is a 1774 × 887 sheet of eight independent fragments in two rows of four. Each particle keeps one shape for its lifetime.
- `textures/hellfire.png` comes from `atelier/catacombs/actors/hellfire.png`. Its eight frames supply the crown at 17 fps and the tail at 19 fps.

## Remains

Place `death/death.tscn` upright at unit scale, one meter above the floor. `FlyingRemains` exposes impulse, gravity, bounce and sliding through its process material. Its second draw pass adds contact shadows and blood. The four-by-four sheet `textures/remains.png` comes from `atelier/catacombs/actors/remains.png`. The first two rows contain bone, armor and cloth. The remaining rows contain sprays and stains. Fragments assume a level floor and do not query nearby walls. The pool fades by 5.2 s. Allow at least 5.3 s before cleanup.

## Verification

Run the following commands at the project root. The second requires a Forward+ display. Neither test sends mouse input.

```sh
godot --headless --path . --fixed-fps 60 --script res://tests/impacts.gd -- --test-no-mouse-capture
godot --path . --rendering-method forward_plus --resolution 1280x720 --fixed-fps 60 --script res://tests/impacts.gd -- --test-no-mouse-capture
```

[The test](../tests/impacts.gd) fires real projectiles in the starting chamber. Read `proof/impacts.png` from left to right through the hit. Rows follow the spell table above. In `proof/impacts-surfaces.png`, compare wall, floor and corner from top to bottom. The left pair uses native rendering. The right pair uses Retro. Check that the hot patch stays at the reticle, the smoke clears the surface and the fragments separate from each other.
