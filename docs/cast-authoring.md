# Author a cast for Play

Open [CAT_Play.tres](../data/catalogs/CAT_Play.tres) in Godot. This is the **Spell Library** on [Atelier](../game/characters/witch/atelier/atelier.gd) in the F5 dungeon. Its list orders the Tab columns. The current shortlist contains Quick Cast, [Rimebind](#rimebind) and Quick Fist. Keep the order editable. [Full regression library](../tests/full_casts.tres) supplies all nine original wrist definitions and the paired charge for tests. `starting_spell` selects the initial wrist choice, `combined` drives C and the charge preview, and `grip_preview` drives the Grasp camera preview.

Use [abilities](../data/abilities/) to edit actions and [delivery](../data/delivery/) for projectile and wave values. [Spellbook](../game/abilities/shared/SCN_Spellbook.tscn) registers the payloads. [Phases](../data/gestures/phases/) select baked tracks, [hand effects](../data/presentation/hand_effects/) control the casting look and [combat](../data/combat/) owns shared on-hit resources. The spell ID remains stable across title and file changes.

## Dual casting trial

Use **R → Dual Casting**. RMB drives the left wrist, LMB the right. Only **C** starts the combined orb. Training maps the number row to its own paired gestures outside Tab. The paired charge and lift preview can use fallback definitions when absent from the editable list. Never append them to Tab as a side effect.

[Playback](../game/characters/witch/atelier/wrist_motion.gd) multiplies the authored gesture speed of each wrist by 50–200% in 5% steps. The paired clip is unchanged. With two repeat spells equipped, press both buttons within 60 ms to compare starts.

- **Independent** starts immediately on each press. This is the default.
- **Alternating** starts the first hand immediately and delays the other toward half of the first cycle, accounting for the two release markers.
- **Synchronized** reserves up to 60 ms for the other press, including on a solo tap. It aligns the first projectile markers when both join.

After the opening pair, each wrist repeats at its own rate. Unequal speeds drift. A late press joins independently. Taps cannot bypass recovery. Reset timing restores Independent and both speeds to 100% and preserves meter visibility. Save the settings through the regular `casting` tuning section.

**DPS meter** shows the last ten seconds of unpaused play, warming up from the first event with a minimum divisor of one second. Traces show two seconds of activations. A volley or stream counts once per cycle. Actual HP loss counts at contact, including ticks, without overkill. The practice target instead counts full damage. Both is the paired spell. Total includes all three rows. Press **Backspace** during play or choose **Reset DPS meter** in R to clear the sample without editing the timing profile. Holding both buttons through Backspace keeps casting. A manual reset or profile change starts a fresh measurement and excludes projectiles already in flight.

Aim right at the entrance target before moving or casting to defer the first enemy wake. Turning toward the corridor or engaging a monster starts combat. N opens a new dungeon. Test repeats on the post and kill reactions on monsters.

## Make a variant

1. Follow [placement](standards/naming.md#first-file) and duplicate [AB_QuickCast.tres](../data/abilities/AB_QuickCast.tres) as `data/abilities/AB_<Title>.tres`. Set a unique identifier, title and short hint. Keep existing IDs stable. School and tags are metadata for later rules. No attributes or elemental multipliers are inferred.
2. In [Rules](../framework/abilities/casting/cast_rules.gd) choose `either`, `left`, `right` or `both`. Use `tap` for one activation per press or `repeat` for successive cycles. The mouse never combines spells, even on legacy definitions with `combine_into`. Use `hold`, `charge` or `channel` for a sustained interval. Charge requires a positive power marker. Interruptible controls voluntary changes. Menus, focus loss and reset must always release live effects.
3. In [Gesture](../framework/abilities/gestures/gesture_definition.gd) choose phases or a clip from [BAKE_WitchMotion.json](../game/characters/witch/atelier/BAKE_WitchMotion.json). A wrist clip uses the stem without `-left` or `-right`. A paired clip uses its full ID. Set speed and, for held gestures, loop markers and an optional minimum. Test early release and sustained input separately. Keep marker times in clip seconds. Speed affects both pose and event timing.
4. Add [emissions](../framework/abilities/casting/cast_emission.gd) for actions at named markers. Delay is relative to that marker. Use an existing [Spellbook](../game/abilities/shared/spellbook.gd) payload for a projectile and optionally override it on the right. Choose a fixed power or use charge. Multiple emissions can share a marker. A looping drawing does not repeat the action on each pass.
5. For projectiles, waves and beams set [On Hit](#on-hit-effects). Empty means no damage or freeze.
6. Assign [Presentation](../framework/abilities/casting/cast_presentation.gd) and an origin as described below. Save the resource and drag it into the Spells array in the desired position. Restart Play. Check the output for rejected definitions, try each allowed wrist in Tab and verify that the opposite hand remains usable. Check [verification](verification.md#cast-definitions) before promoting a variant.

## Delivery and charge

Open the payload on [Spellbook](../game/abilities/shared/SCN_Spellbook.tscn). [Quick Cast defaults](../data/delivery/projectiles/PRJ_QuickCast_Defaults.tres) serve Void and Witchfire wherever they fire. [Rimebind defaults](../data/delivery/projectiles/PRJ_Rimebind_Defaults.tres) serve both ice darts. Set Speed, Damage or Reach Override on one payload for an exception. Zero inherits. The two visuals and impact scenes remain independent.

Leave Charge empty for flat damage. [Combined](../data/combat/damage/DMG_Combined.tres) steps from 1 to 2 at 0.54 and inherits 4 at 0.995. [Pressure Wave](../data/combat/damage/DMG_PressureWave.tres) rounds the linear interpolation from 2 to 5. Zero on a damage endpoint inherits the base amount. Keep Half Power below Full Power for a middle step. Reach controls the wave's collision limit, crest fade and lights. A flight keeps the values it launched with. Beams still read damage per tick.

## On-hit effects

Edit **On Hit** on the ability in the Inspector. Every projectile and stream uses this list. Each [EffectDefinition](../framework/combat/effects/effect_definition.gd) describes one operation. An empty list delivers no gameplay effect. The driver rejects missing entries, invalid values, duplicate damage and repeated status IDs.

- **DamageEffect** · Drag [Delivery Damage](../data/combat/effects/EFF_Damage.tres) into the list. `Fixed Damage` of 0 uses the projectile or live beam amount. A positive override replaces that amount, including charge scaling. The [calculator](../framework/combat/damage/damage_calculator.gd) preserves rounded linear wave damage, combined orb thresholds and existing flat values.
- **ApplyStatusEffect** · Drag [Apply Frozen](../data/combat/effects/EFF_ApplyFrozen.tres) into the list. Its `Status` points to [Frozen](../data/combat/statuses/STS_Frozen.tres), which defines the ID, default duration of 2.4 s and [receiver behavior](../framework/combat/statuses/frozen.gd). `Duration Override` of 0 inherits that default. To give just one ability a 1.25 s freeze, choose **Make Unique** on its application entry and set `Duration Override` to 1.25. Leave the status shared. Omit damage for a standalone freeze.

Changes to shared resources affect every user. The two existing effect paths are stable. For an older inline resource referencing the former concrete `effect.gd`, recreate its entry with the corresponding type and transfer any override.

At emission [CastContext](../framework/abilities/casting/cast_context.gd) creates fresh [resolved effects](../framework/combat/effects/resolved_effect.gd). The optional `casts.modify_effect(cast, resolved)` callback runs once per effect before dispatch. It is unset in Play. Use the cast's side, ability and charge to adjust only the resolved numbers. Keep shared definitions read-only. Each [contact](../framework/combat/hits/hit_context.gd) copies these numbers independently. A beam keeps the opening choices while its inherited damage follows live tick tuning. See [the two-wrist test](../tests/effect_architecture.gd).

Damage resolves first regardless of list order. A receiver can handle damage and a status together to avoid a second hit reaction. Only survivors receive fresh ice, and each target owns its timer. An already frozen victim can still shatter. Direct raw projectiles retain legacy payload behavior. Grip, guard and hostile actions have separate rules.

To test a new combination, duplicate [Level Push](../data/abilities/AB_LevelPush.tres), change its ID and append Apply Frozen. Slot 7 in the Training Ground contains this experiment. Compare it to slot 5 at Quintet using [the F6 check](verification.md#level-push-frost). The same `pressure_wave` carries both configurations.

## Reuse a gesture

Choose one mode in Gesture. The original `clip` field selects a library entry. Optional `key_markers` and `key_times` select keys for tap and repeat. For a composed gesture leave those fields empty and list [Phase resources](../framework/abilities/gestures/gesture_phase.gd) in playback order. Each phase selects exactly one source, a JSON frame array in local seconds or an existing clip ID. An optional slice includes `start_marker` and excludes `end_marker`. Each frame must have the correct wrists in order. Durations must be positive, timestamps contiguous and named markers unique on the assembled clock. Test both sides and inspect the visual join.

[Twin Push](../data/abilities/AB_TwinPush.tres) orders contract, release and recovery. [Hold Push](../data/abilities/AB_TwinPushCharged.tres) inserts a loop between Hold and Thrust. Power freezes on release. The minimum defaults to Hold, so an early release still finishes preparation unless `cancel_before_minimum` is enabled. Presentation can disable `show_orb` while keeping a gather cue. [Grasp](../data/abilities/AB_GraspPush.tres) and [Seal](../data/abilities/AB_SealPush.tres) use authored bridges to the same entry poses as their respective releases. Keep the source artwork separate from the phase timing. See [baking](../lab/hand_library/README.md#training-gesture-trials).

The practice hall binds nine paired slots in `Stage/Atelier.paired_slots` (1–9). Each key releases only its own gesture. Update the HUD legend with the scene. The optional `wrist_trial` binds a single tap definition to U and I without replacing the mouse loadout. F5 uses the normal play library.

[Alt Cast](../data/abilities/AB_AltCast.tres) uses `extract_wrist` on a JSON phase. Supply ordered left and right samples at every key. The phase validates both wrists and passes only the requested one to its clock. A paired action or a library clip rejects this option. Use a hand socket at release. The underhand motion currently sends a regular bolt with straight flight.

Paired emissions currently accept `between` or `screen` origins. Launching from each individual wrist socket within a single paired activation would require explicit wrist selection in [Origin](../framework/abilities/casting/cast_origin.gd).

[Quick Cast](../data/abilities/AB_QuickCast.tres) and [Rimebind](../data/abilities/AB_Rimebind.tres) both use `cast`. Quick Cast repeats while held. Rimebind fires once per press with its own preparation, sound, kick and payload.

[Quick Fist](../data/abilities/AB_QuickFist.tres) is a tap variant in the current shortlist. It selects Curl, Squeeze, Crush, Squeeze and Curl from Grasp with increasing key times between the original first and last samples. The gesture lasts 0.32 s and fires once at closure (0.14 s). There is no catch action. Returning through a marker does not fire it again. Use optional key sequences only for tap and repeat. Author a new [source clip](../lab/hand_library/README.md) if the required pose does not exist.

Pair persistent actions with their exit events. Gather ends with a projectile, guard with lower, stream with stop_stream and catch with crush. For held casts, start by the earliest allowed release and put the exit marker at or after the loop end. [Ward](../data/abilities/AB_Ward.tres), [Sustained](../data/abilities/AB_Sustained.tres) and [Undertow](../data/abilities/AB_Undertow.tres) illustrate these patterns. Paired casts support gather, projectile and flash.

## Place a shot and choose its cues

- `socket` follows a painted [anchor](../game/characters/witch/atelier/paint/SCN_Witch_Anchors.tscn) at the event. Offset uses local painting pixels, including rotation and mirroring. Add `right_adjustment` for an asymmetric correction. Rimebind projects Push at 0.78 m with kick 0.02. Sustained follows Beam at 0.74 m while active.
- `between` samples the midpoint of the two named anchors. The combined orb follows Convergence. `screen` uses viewport UVs. The combined shot uses (0.5, 0.67) at 0.78 m. Offsets in these two spaces scale from 1280 × 720. Keep the eye ray for aim and retain the existing obstruction fallback.
- **Presentation → Blend** chooses shared [hand effects](../data/presentation/hand_effects/). Duplicate a blend before editing one variant. A preparation name such as `Rime` resolves LeftRime and RightRime under Atelier/View, with drive and clear methods and a socket projectile. Use the existing charge or grip lens with its markers to retain camera tuning. Legacy kick and shock belong to the launch.
- **Presentation → Motion Profile** selects a reusable camera response for projectile spells. `legacy` preserves the old path. `quick` follows the throwing shoulder. `push` and `charged` use `thrust_marker = "Thrust"` on the Level definitions. The marker must be positive and precede the first shot. Leave it empty for a shoulder cast. With a profiled hold, use the profile's pull and tremor and leave the legacy lens off to avoid adding two responses. A new profile needs defaults in [camera_profile.gd](../game/characters/witch/camera/camera_profile.gd) and an entry in the presentation enum.
- [Camera motion](../game/characters/witch/camera/camera_motion.gd) follows the active wrist clock into release. The emitted projectile starts the launch impulse. Charge bonus uses the fraction before the projectile minimum. `Impact` on a Level clip means the hands have reached full extension. Physical contact occurs separately, once per flight, with distance falloff. The render camera applies the response. Eye still supplies the origin and aim. Check [camera tests](verification.md#cast-camera-motion) when changing profiles.
- Sound cues name players under Witch/Audio. Right falls back to the main cue. Per-wrist focus sounds use `focus/Seize` or `focus/Crack`. Keep projectile flight, impact and enemy reactions with their existing owners.

## Runtime boundary

[Motion](../game/characters/witch/atelier/wrist_motion.gd) owns playback state per activation. The [driver](../framework/abilities/casting/cast_driver.gd) validates scene dependencies, routes emissions to Focus or the existing launch signal and emits `casts.executed` with a [context](../framework/abilities/casting/cast_context.gd) per action. Events in one cycle share an instance ID. Projectile context records the requested world origin and eye direction before collision correction. Other actions default to the eye in the snapshot. A stream keeps its opening context while recomputing direction from the live palm for each ray. Each wrist resolves a body at most once per damage tick. Beam wall samples remain a separate scorch path.

[Spellbook](../game/abilities/shared/spellbook.gd) passes the original emission through flight. At contact, use a [HitContext](../framework/combat/hits/hit_context.gd) per body with the actual world point, normal and incoming direction. Keep `spell_id` distinct from `payload`. Quick Fist and Quick Cast can deliver the same projectile. A wave resolves each visible body once and can also hit scenery. Only the first contact drives camera feedback. Range expiry creates no hit.

Call [combat.resolve](../framework/combat/hits/hit_resolver.gd) once per contact. It returns and emits a [HitResult](../framework/combat/hits/hit_result.gd) synchronously. Treat the emission and result as read-only. Distinguish attempted damage from HP removed. Practice awards the authored amount. Scenery awards zero. The resolver records Frozen before and after the hit and treats a cancelled windup on a surviving enemy as an interruption. Death is counted only on crossing zero HP. Existing enemy code owns ice, hurt and death. Keep the immediate processing order until the [interaction rules](ability-roadmap.md) are decided.

Use `game.spells.combat.snapshot()` for the latest 128 contact summaries in resolution order. They contain session-local IDs and values, so freed targets are safe to inspect. Use `resolved` for contact geometry while the target exists. A projectile's meter session is captured at launch. A beam feeds the live meter at each tick. Backspace resets the meter independently of this diagnostic history. [Run the checks](verification.md#hit-resolution) before changing this boundary.

Keep shared resources read-only during play. The catalog does not implement damage, status stacking, surface decals or death selection. Preserve [Rimebind's existing reactions](creative/spell-design.md#rimebind) when adjusting the cast.

## Rimebind

In Godot search for `AB_Rimebind`. The [ability](../data/abilities/AB_Rimebind.tres) keeps ID `rime`. Its emission selects [left](../data/delivery/projectiles/PRJ_Rimebind_L.tres) or [right](../data/delivery/projectiles/PRJ_Rimebind_R.tres) by payload ID through the [Spellbook](../game/abilities/shared/SCN_Spellbook.tscn). Tune preparation in [HFX_Rimebind](../data/presentation/hand_effects/HFX_Rimebind.tres). Find wrist-specific [visuals](effects.md#rimebind) and [sounds](creative/audio-direction.md) under `game/abilities/rimebind/`.

[Apply Frozen](../data/combat/effects/EFF_ApplyFrozen.tres) also serves Training slot 7. Edit [STS_Frozen](../data/combat/statuses/STS_Frozen.tres) for shared defaults. Its [rule](../framework/combat/statuses/frozen.gd) delegates to the target. Enemy ice and shatter live under `game/abilities/shared/frozen/`. [Training ice](../game/environments/training_ground/VFX_Frozen_TrainingDummy.tscn) belongs to the dummy. Run [both wrist and training checks](verification.md#rimebind) before changing these bindings.
