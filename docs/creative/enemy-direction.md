# Enemy poses and spell reactions

Start with the [current entrance](../images/creative/015.png) and [live grip](../images/creative/489.png). Use the earlier [pursuit](../images/pursuit.png) and [lift study](../images/undertow-pose.png) for staging. Read the silhouettes at combat distance. The Warden plants heavy boots and guards the corridor. The Cantor hangs behind him, gathering light between long fingers. The same interruption should feel different on plate and cloth.

## Current actors

Edit [health, interruption, pursuit and attack settings](../architecture.md#combat) through the actor profiles. Keep the attack clip markers on the scenes.

Each [enemy](../../game/characters/enemies/shared/enemy.gd) is a solid CharacterBody3D with one painted, upright camera-facing Sprite3D. A discrete frame key changes the whole pose. The [shader](../../game/characters/enemies/shared/SHD_Enemy_Painting.gdshader) lights matching color and relief crops. Preserve the 4 × 2 layout, 0.36 alpha cut and Cantor's fractional crops. Use the [sprite recipe](../../plugins/witchfire-art-director/skills/wf-art-director/references/sprites.md) for registration and packing. Cell numbers start at zero.

- [Warden](../../game/characters/enemies/warden/SCN_Warden.tscn) · [sheet](../../game/characters/enemies/warden/TEX_Warden_BC.png) · 4 HP. Keep the mace low on viewer left and the red buckler on viewer right. An articulated swing exposed seams and crossed the face. The short shield bash leaves the skull readable. [Walk](../../game/characters/enemies/warden/AN_Warden_Walk.tres) alternates planted and passing boots in 0–3 over 1.38 m, scaled to actual pace. [Attack](../../game/characters/enemies/warden/AN_Warden_Attack.tres) goes from guard 4 to brace 5, bash 6 at Contact (0.66 s), then 5 and 4. Check reach and clear sight at contact.
- [Cantor](../../game/characters/enemies/cantor/SCN_Cantor.tscn) · [sheet](../../game/characters/enemies/cantor/TEX_Cantor_BC.png) · 3 HP. Preserve the split mitre, beak, trailing hem and turquoise gaze. Cloth cycles 0, 1, 0, 2, 3, 2 across idle and pursuit without resetting phase. [Attack](../../game/characters/enemies/cantor/AN_Cantor_Attack.tres) gathers in 4, then opens and lunges in 5 at Release (0.94 s). AttackOrigin follows the floating sprite. The bolt aims at the position committed during windup, so a sidestep works.

The named marker controls the hit after the pose is applied. The method key supplies fallback timing if the marker is absent or disabled. Keep one event even on the last frame. Check the drawing, light and sound separately after retiming.

## How the grip works in Play

[Wrist timing](animation-direction.md#read-the-silhouettes) → [Atelier markers](../../game/characters/witch/atelier/atelier.gd) → one [Focus](../../game/characters/witch/atelier/cast_focus.gd) per wrist → [Captive](../../game/abilities/grasp/binding/grasp_captive.gd) and [Veil](../../game/abilities/grasp/veil/grasp_veil.gd). These lab components run in [Play](../../game/environments/catacombs/LVL_Main.tscn).

1. At **Catch**, trace 10 m from Eye against world and enemies (mask 3). Only one wrist can own the victim, even during descent. Save starting Y, shadow offset and physics state. Stop pursuit, zero velocity, disarm the attack and stop Tell. Collision, damage, flash and Cantor drift remain live.
2. Show lost balance with the **0.17 s hurt clip**. In [cell 7](../../game/characters/enemies/warden/AN_Warden_Hurt.tres) the Warden throws his head back and lets the mace hang. In [cell 6](../../game/characters/enemies/cantor/AN_Cantor_Hurt.tres) the Cantor opens both arms, loses the gaze and extinguishes CastLight. With pursuit suspended, the final painting stays visible without a separate hanging cycle.
3. **Lift the body** by up to 0.60 m over 0.31 s using smoothstep. Sweep its shape upward under vaults. Subtract the actual rise from ContactShadow's local Y to keep the shadow grounded. [Opposing ribbons](../../game/abilities/grasp/veil/SHD_Grasp_Cords.gdshader) follow Chest, passing behind opaque paint. Feed 0.8 times lift progress to leave room for the collapse.
4. **Grasp** plays through mouse-up and deals 4 at Crush. **Undertow** loops Hold to Release (0.460–1.660 s). Mouse-up exits no earlier than Hold. The fist closes 160 ms after exit, at 0.620 s for a tap. Crush consumes remaining HP. These are provisional [spell values](spell-design.md).
5. At **Crush**, save the chest position, recheck connection and clear the grip before applying damage because death signals fire immediately. On HP loss the veil collapses there over 185 ms. A survivor accelerates downward at 36 m/s² to its saved Y and regains its prior physics state.
6. **Escape** on cover, chest distance over 11 m or a forward dot product below 0.8 causes a fall without damage or retargeting. Cancel or pause restores a living target immediately. Death or tree exit clears ownership. A missed cast can still play the fist and crack.

## Rimebind

Compare the [two frozen silhouettes](../images/rimebind.png) with the [playable trial](spell-design.md#rimebind). A surviving ice hit cancels windup, Tell and pursuit. A bolt already released stays in flight. The victim's [ice clock](../../game/abilities/shared/frozen/frozen_receiver.gd) runs for the duration supplied by [Apply Frozen](../../data/combat/effects/EFF_ApplyFrozen.tres). [Frozen](../../data/combat/statuses/STS_Frozen.tres) defaults to 2.4 s including recovery. Shorter durations compress the response and longer ones extend the hold. A standalone freeze interrupts without HP loss. When combined with damage, only survivors receive fresh ice. A new surviving ice hit renews it. A grip still controls height and descent. Pausing the stage stops the clock.

Watch frost spread from the strike over 0.39 s, leaving the face and both silhouettes distinct. Seams open at 1.70 s. At 1.98 s the shell starts to shed. The Warden plants his boots in hurt cell 7, then braces behind the shield in 5. The Cantor loses light and buoyancy in cell 6, dips and rises back into 0. If held aloft, keep the captive pose. A recovered enemy has to telegraph a new attack.

If any damage kills during that window, [split the last painting](../effects.md#rimebind) at the actual height. The chest flash, falling ice and crack replace ordinary remains and their sound. Emit one kill. See the [recovery](../../tests/rime_enemy.gd) and [death](../../tests/rime_shatter.gd) checks.

## Hit and death in Play

On an unfrozen enemy an ordinary nonlethal hit starts a warm shader flash and [impact light](../../game/characters/enemies/shared/AN_Enemy_Flash.tres). During windup 1 damage leaves the attack running. A hit for 2 or more interrupts. Outside windup even 1 plays hurt. A lethal hit skips hurt, hides the actor, stops physics, emits `died` once with the chest position and queues removal. Cantor cell 7 is unused here.

[Game](../../game/environments/catacombs/play.gd) connects death to [Spellbook](../../game/abilities/shared/spellbook.gd). For an unfrozen kill it places [remains](../../game/characters/enemies/shared/death/VFX_Death_Death.tscn) at world Y 1.0 even for a lifted kill, emits one kill and schedules cleanup after 5.35 s. This explains why debris can start below the chest knot. The [separate burst study](../../lab/fingers/undertow/burst/burst.gd) starts at the lifted chest, bridges the first 90 ms with paint and probes the floor per kill. Its [test](../../tests/undertow_burst.gd) covers the study only.

## Possible reactions to prototype

These are proposals for isolated trials. No new status, timing, damage or approval is implied.

| Spell | Current contact | Possible experiment |
| --- | --- | --- |
| Quick Cast | 1 damage per bolt | Short stagger with one yielding shoulder and a planted boot. Preserve the light-hit windup rule. |
| Charged Cast | Single bolts still deal 1. Combined deals 1, 2 or 4 by power. | Push a survivor along impact direction with collision checks. For knockdown paint buckle, ground contact and rise. Test with extra HP. |
| Ward | Blocks incoming damage | Try a close deflection on blocked contact. Keep a distant caster separate from its intercepted bolt. |
| Sustained | 1 damage per 0.34 s tick after ignition | Let a sustained lean carry across ticks. Avoid restarting a full stagger every tick. |
| Grasp | Fixed damage at Crush | Try a short pull toward the caster. Sweep the body and find the floor again after lateral displacement. |
| Undertow | Lethal Crush | Compare the airborne burst with a dissolve that erodes the silhouette inward. Give the visual its own lifetime after death. Keep one kill. |

For a new body or gear family see the [Enemy Atelier proposal](../experiments/enemy-atelier.md). Its modular outfits remain exploratory.

## Check the result

Follow [verification](../verification.md) with `-- --test-no-mouse-capture`. [Motion](../../tests/atelier_motion.gd) checks fist timing and loops. [Atelier Game](../../tests/atelier_game.gd) checks both wrists, cancellation, ownership and survival. Compare its Forward+ `lift`, `lift-right`, native pairs and `lift-crush`. [Verify](../../tests/verify.gd) checks defeat and kill count.

Also try both actors under a low vault, behind cover and just before attack contact. In separate casts, break the grip and kill a captive with the other wrist. Look for an orphaned light, floating shadow, late hit, stuck pursuit or duplicate kill. Compare silhouettes in native and Retro at the same distance.
