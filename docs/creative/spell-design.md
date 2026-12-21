# Designing a spell in The Hollow Choir

Start with what the player should feel in the wrist and recognize at the target. In [Play](../../game/environments/catacombs/LVL_Main.tscn) the gesture determines **when** something happens. The wrist determines **whose magic** it is. The [spellbook](../../game/abilities/shared/spellbook.gd) resolves flying bolts. A [Focus](../../game/characters/witch/atelier/SCN_Witch_Focus.tscn) on each wrist handles streams, guards and captives. The values below describe the current playable trials. Balance and final abilities remain open.

## Design a new spell

Use the [cast authoring guide](../cast-authoring.md) to connect those decisions to Play. A single gesture can drive several spells. Quick Cast repeats while Rimebind uses the same gesture once per press.

1. **Write a short promise.** What does a tap do, what changes while held, and what can interrupt it? Pick one readable motion. Compare the lift of Invocation, the weight carried by an upturned Undertow palm and the rigid index of Ward.
2. **Choose the [decisive drawing](animation-direction.md#read-the-silhouettes).** Put the gameplay marker there. Describe the cue before it, the event itself and the return to Rest. Try it without particles. If the gesture fails in silhouette, extra light will obscure the same overlap.
3. **Choose the world response.** A simple bolt needs flight and a single contact. A channel needs a continuously updated endpoint. A grip needs one target and a way to lose it. Decide where a miss ends and what the opposite hand may still do.
4. **Give the spell a visual signature.** Sketch the direction and rhythm of the main shape, then assign a secondary cue to each useful change of state. For a held spell, save some contrast for release. Keep room for the enemy and the sight. See [VFX direction](vfx-direction.md).
5. **Prototype in isolation.** Reuse the closest gesture and effect. Change one aspect, compare identical moments in both video modes and record what improved or failed. A useful note names the gesture, side, marker, camera, changed resource and visible result. Keep owner approval separate.

**Gesture choice.** Snap is retired. Keep it in the compatibility fixture only. Use Quick Cast for the [ice trial](#rimebind).

## Read the markers

Use the exported [clips](../../game/characters/witch/atelier/BAKE_WitchMotion.json), [playback](../../game/characters/witch/atelier/wrist_motion.gd) and [event handlers](../../framework/abilities/casting/cast_driver.gd) together. Times below are seconds from clip start unless marked as offsets. Held intervals repeat the drawing samples. Each marker fires once per activation, except when Quick Cast starts a new cycle. Releasing a hold schedules its exit after the minimum preparation. For example, Sustained has different authored Release times on the left (1.872) and right (2.102). Both stop emitting on button-up after Emit.

| Gesture | Current cue and result |
| --- | --- |
| Quick Cast `cast` | Open 0.076 → Release on Push 0.115 → Recover 0.165. Repeat every 0.300 while held. |
| Charged Cast `single` | Gather 0.170 → Charged 1.000. Exit at Windup, then launch 0.170 later. Each wrist can charge separately. |
| Combined `charge` | Gather 0 → Channel 0.270 → Charged 0.830. One clock, one launch 0.115 after entering Windup. |
| Invocation | Invoke 0.485. One standard bolt per tap in the extended fixture. |
| Rimebind | Quick Cast's Push at 0.115. One ice dart per press, even on a hold. |
| Sustained | Push 0.120 → Emit 0.150. Earlier button-up cancels the stream. Release stops emission. |
| Ward | Ward 0.300 starts blocking. Hold 0.430 is the earliest exit. Lower ends protection. A blocked hit adds a flare and hit sound. |
| Grasp | Catch 0.180 → Curl 0.430 → Squeeze 0.680 → Crush 0.855. A tap plays through, dealing 4 on a valid crush. |
| Undertow | Catch 0.150 → Hold 0.460. Exit at Release, then Crush 0.160 later on the first closed fist. A retained victim takes its remaining HP. |

For instance, a single charge released after 0.350 s carries 35% power and launches near 0.520 s. Its authored Windup and Release are 1.770 and 1.940 s. The difference survives the shortened hold. Sample the wrist at release to blend into the exit. Drive the hit from the marker even if the frame rate changes.

## Trace a cast

**Witchfire and Void.** Right mouse drives the green left hand. Left mouse drives the violet right. Swapping gestures with X keeps these colors. At Release, [the cast driver](../../framework/abilities/casting/cast_driver.gd) projects Push through the Witch's Eye at 0.78 m. Invocation uses its own [anchor](../../game/characters/witch/atelier/paint/SCN_Witch_Anchors.tscn). The shot sound and kick start here. [Game](../../game/environments/catacombs/play.gd) passes the eye position to Spellbook. On the physics tick, the eye ray selects the aim point. A blocked origin or target closer than 1.1 m moves launch to the eye. Each flight tests its travelled segment. A hit spawns contact, a range miss expires quietly.

**Charge.** C works with any loadout. Only C triggers combined charge. The two mouse buttons always drive the separate wrists. See [dual casting](../cast-authoring.md#dual-casting-trial) for first-release timing. The sphere gathers between the two Convergence anchors. Its launch point is at 50% width and 67% height. A single sphere uses Charge on its own wrist. Power freezes on button-up and reaches 1 at Charged. The launch signal has a 0.09 floor.

| Current [spell resources](../../game/abilities/shared/SCN_Spellbook.tscn) | Speed in m/s | Damage per hit (default reach 26 m) |
| --- | ---: | --- |
| Witchfire / Void | 29 | 1, including a full single charge |
| Combined | 25 | 1 below 0.54 power, 2 from 0.54, 4 from 0.995 |
| Cantor `enemy` | 5.45 | 12 |
| Rimebind `rime_left` / `rime_right` | 19 | 1 plus a 2.4 s freeze on a survivor |

Tune [shared defaults, per-wrist exceptions and charge curves](../cast-authoring.md#delivery-and-charge) on the payload. Among the orb shots only combined damage scales with charge. The larger sphere, camera response and audio signal preparation. A stronger single shot would require a gameplay decision.

**Sustained.** [Flame](../../game/abilities/sustained/sustained_flame.gd) casts from Eye to 7.5 m, projects Beam at up to 0.74 m depth and checks cover again from the palm. The active camera aligns the visible jet to the painting during shake or zoom. Damage waits for 0.085 s of ignition. Each wrist deals 1 per 0.34 s tick, counting a given enemy once across the center and four side rays. Side spread grows to 0.42 m. On release the painted tail can finish without dealing another tick.

**[Grasp and Undertow](enemy-direction.md#how-the-grip-works-in-play).** [Captive](../../game/abilities/grasp/binding/grasp_captive.gd) catches within 10 m. [Focus](../../game/characters/witch/atelier/cast_focus.gd) raises the body up to 0.60 m over 0.31 s, limited by overhead collision. The cords follow Chest. Losing sight, range or aim releases the victim. The other hand cannot take it during the fall. Only a successful crush triggers the collapsing knot.

## Training pressure wave

Use [the first six F6 gestures](animation-direction.md#paired-gesture-studies) to compare preparation at constant payload. Impact emits once between the two Push anchors. Twin reaches full charge at 0.760 s and Level at 0.850 s. The [pressure wave](../../data/delivery/areas/AOE_PressureWave.tres) travels at 29 m/s for up to 18 m. Its swept box grows over the first 4 m. Charge widens the front and scales trial damage from 2 to 5 per target. Scenery stops the center ray. Side contacts need a clear eye-to-target ray. One cast can hit many targets but each body counts once. Compare three hits and five at full charge from the central spawn facing Quintet.

The [reference gestures](animation-direction.md#reference-gesture-trials) use the existing straight shot at Cast and a shared wave at Impact for timing. No ballistic trajectory, grab or pull is implied by these trial payloads.

**Level Push Frost · F6 trial.** Tap 7 in Live. Reuse 5's Thrust, Impact, pressure wave and camera. At contact the [same Apply Frozen effect](../../data/combat/effects/EFF_ApplyFrozen.tres) as Rimebind coats each struck dummy. Keep raw damage and travel the same as 5. The [comparison](../verification.md#level-push-frost) isolates the gameplay effect from the visual identity of the projectile.

## Rimebind

This [Play choice](../hand-atelier.md) is a trial. The owner chose Quick Cast over the first Invocation study. Reuse its drawing, Push anchor and equipment fits. Keep the one-shot behavior separate from ordinary Quick Cast's repeat. Changing spells before Push clears the gathered ice and its sound. Once a projectile leaves, changing hands has no effect on its flight or on a frozen enemy.

The first tilted model appeared to slide sideways. The tip now sits on the flight ray at the collision point. Grow the shaft backward and twist only about the velocity axis. A short glint and 0.02 kick scaled by the player's setting leave the aim point readable. [Aim checks](../../tests/rime_aim.gd) measure the underlying collision separately from the forward bias of the painted hit. Aim is fixed at launch. Lead moving targets.

An enemy advancing between physics ticks can cover a segment's start. Flight rays accept this overlap and use the incoming direction for the normal if necessary. Keep this check separate from aim and cover probes. [The cast regression](../../tests/rime_cast.gd) follows a right-hand shot into the approaching Warden at the entrance. A wall gets [ice fragments](../effects.md#rimebind) without soot. A surviving actor owns the [freeze and thaw](enemy-direction.md#rimebind) independently of both wrists.

Each surviving ice hit restarts the 2.4 s countdown. Any lethal hit on an already frozen actor triggers [shatter](../effects.md#rimebind). A first lethal hit on a warm target and kills after recovery keep the ordinary death.

## Integrate and verify

- For a visual change use [Presentation → Blend](vfx-direction.md#light-the-painted-hand) or the existing effect scene. For an additional projectile register its [resource](../../framework/delivery/projectiles/projectile_profile.gd) in Spellbook and route the correct ID at launch. Check audio lookup by ID and add the variant to [impact coverage](../../tests/impacts.gd).
- For a new cast add a [definition](../cast-authoring.md) and test its allowed wrists, markers, emission origins and cancellation. Change source tracks in the [hand library](../../lab/hand_library/README.md) and [rebuild](../hand-atelier.md#full-export) if drawings or timing change.
- Run the guarded [playable checks](../verification.md#playable-hand-atelier) and [visual comparisons](vfx-direction.md#review-in-play). Try short and long presses, both input orders, mixed wrists, a missed catch and close cover. Q or E should leave the opposite independent cast intact. X, opening the book or starting a combined cast interrupts both. Check for stale light, a stranded enemy, looping audio or an extra launch. R preview may light the hands but must never seize or fire.
