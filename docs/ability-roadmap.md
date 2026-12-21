# Ability system roadmap

**Current checkpoint · 2B.2.1 integrated.** The F6 Level Push frost comparison is ready for owner play review. Try 5 and 7 from the same spot in Live. The [filesystem track](standards/naming.md#rollout) precedes 2B.3. The next ability change separates impact visuals, audio and surface marks from gameplay effects. Final damage formulas, schools, resistance and critical hit rules can wait for combat and gear experiments.

Use this page for phase status across sessions. Read [handoff](handoff.md) for what is currently playable and [cast authoring](../spells/casting/README.md) for implementation details. When an ability task changes behavior, scope or a decision, update this checkpoint, the relevant row, evidence and next open question together. Distinguish technical verification from owner approval. Leave examples and experiments marked as such.

| Phase | State | Deliverable and exit check |
| --- | --- | --- |
| 1 · Casting | Integrated, trials remain | [Definitions](../spells/casting/definition.gd), wrist eligibility, tap/repeat/hold/charge/channel, composable gestures, timed emissions, origins, cues, VFX and camera. Verify separate and combined casts, cancellation, timing and aim. |
| 2A · Hit context and resolution | Integrated | Route Quick Cast, Rimebind, Sustained ticks and Level Push through one damage boundary. Identify the source, ability, cast, wrist, target, contact time and result. Compare hits, damage, freeze, interruptions, kills and meter behavior. |
| 2B.1 · On-hit effects | Integrated | [Ability definitions](../spells/casting/README.md#on-hit-effects) list reusable damage and freeze resources. Compare Level Push and its F6-only Frost variant against Quintet. |
| 2B.2 · Prototype damage calculator | Integrated | [Calculator](../spells/combat/damage_calculator.gd) preserves payload amounts, beam tick tuning, rounded wave scaling and orb thresholds. Verify the baseline before changing formulas. |
| 2B.2.1 · Typed effects | Integrated | [Damage and status applications](../spells/casting/README.md#on-hit-effects) resolve once per emission. [Frozen](../spells/combat/frozen.tres) owns its 2.4 s default. Each contact receives independent values. The optional modifier callback is inactive in Play. |
| 2B.3 · Presentation at contact | Proposed next | Define independent choices for target impacts, surface VFX, sound and material decals. Compare ice and fire on targets and stone. Preserve the existing visual timing. |
| 2C.1 · Status effects | Proposed | Build shared per-target state management on top of [status definitions](../spells/combat/status_definition.gd). Retain interruption, thaw, refresh and shatter. |
| 2C.2 · Status lifetime | Proposed | Specify stacking, periodic ticks, movement, action limits, tags and apply, remove, expire and death behavior. |
| 2D · Conditions and interactions | Open decision | Decide whether simultaneous hits see prior state or earlier events in the tick. Test freeze then shatter, reversed order, ties and independent cast speeds. Decide whether alternate timing deserves an explicit reward. |
| 2E · Reactions and death | Proposed | Combine creature identity, killing hit, active states and gear with fallbacks. Compare a skeletal Warden and an ethereal Cantor. Keep one kill event per death. |
| 3 · Ability identity and loadout | Proposed | Reuse existing definitions for names, icons, school, tags, costs, cooldowns, requirements and progression. Separate learned abilities from bindings. Prototype a visually split action bar with compatible slots per wrist and a shared two-hand action. |
| 4 · Attributes and modifiers | Proposed | Decide damage types, scaling, rounding, defences and critical hits. Define order, scope and limits of modifiers. Test swapping gear between hands with single and paired abilities. |
| 5 · Items and affixes | Proposed | Define legal affix pools, item levels, rarity, weighting and unique interactions. Separate typical gear from extreme legal rolls. |
| 6 · Specializations and progression | Proposed | Compare archetypes, progression breakpoints, combat roles and encounter pacing at equal investment. |
| Across phases · Balance lab | Baseline measured | [Measured rhythms and staged simulation plan](balance-lab.md). Keep rules authoritative in Godot. Automate comparisons before adding a fast external model. |

## Decisions to preserve

- An ability chooses an eligible gesture. The gesture supplies its timing. Quick Cast and Rimebind already share a motion while their activation and payload differ. School and tags are metadata today. Mint left and violet right are current visual choices, not permanent school assignments.
- RMB controls the left wrist, LMB the right. C reserves the paired orb. [Training Ground](architecture.md#training-ground) uses 1–6 for gesture trials and 7 for the frost comparison. Preserve the approved 5/6 hand motion. Camera tuning and spell consequences are separate concerns.
- A cast may emit several projectiles. A beam can tick repeatedly. A wave can hit multiple bodies once each. Keep activation, contact, actual damage, reaction and presentation independently observable. Preserve the existing clocks and the meter's reset boundary.
- The current Tab selection and extended test library have different purposes. Keep archived gestures and experiments out of the player list unless explicitly promoted.

## Design proposals awaiting decisions

- A player could place offensive or supporting spells on either half of the bar, including the same beam twice. Slot counts, bindings, unlock rules and two-hand priority remain open.
- Three rings and a cuff per side could affect that wrist's abilities. Robes and later global slots could support both sides or defence. Whether a two-hand skill benefits from all eight hand slots at full strength needs a balance decision.
- Abilities apply Frozen explicitly through an on-hit status application. Whether cold damage should apply it automatically remains open. A conditional shatter is a future possibility. Effects such as poison, curses or burning require design. Creature-specific deaths should have fallbacks before multiplying the number of variants.
- A hypothetical +1 to a 1-damage bolt also crosses the existing enemy interruption threshold. Measure time to kill, attacks allowed, control uptime and player HP lost alongside DPS. Track differences between target dummies and actual enemies.

## Verification history

- Phase 1 established [marker timing](creative/spell-design.md#read-the-markers), [approved arm travel](creative/animation-direction.md#paired-gesture-studies), [render camera](verification.md#cast-camera-motion) and [input rhythm comparisons](balance-lab.md). The three start modes each measured 200 damage in 30 seconds for the matched two-wrist baseline.
- Phase 2A introduced the [shared contact path](../spells/casting/README.md#runtime-boundary) and [two regression checks](verification.md#hit-resolution). Before and after logs matched for `twin_push`, `training_ground`, `cast_meter`, `rime_enemy`, `rime_cast`, `right_sustain`, `camera_contacts`, `impacts` and `training_dummy --compare-rhythms` at fixed 60 Hz. Quick Cast kept 200 damage in 30 seconds in each mode. Level Push kept 3 hits for 6 total and the full hold 5 for 25 against Quintet. Sustained kept 4 damage on 4 ticks during the practice sample. Tests use the extended library for beams.
- Current boundary covers player projectile contacts including surfaces, pressure waves and beam damage ticks. Grips and hostile damage remain separate. Existing per-target rules run immediately in contact order. There is no new tie-break rule or alternate-casting bonus. History survives DPS reset and ends with the scene.
- Phase 2B.2.1 preserved 23 headless logs and the rendered Level Frost test log at 60 Hz. The [isolation test](../tests/effect_architecture.gd) temporarily changes left Rimebind to 3 damage and 4.8 s, keeps right at 1 and 2.4 s, then removes the callback and verifies the defaults. This test leaves gear rules, scaling and stacking open.
- Phase 2B.1–2B.2 preserved all eleven baseline test logs at 60 Hz. In [Practice Hall](../world/rooms/practice_hall.tscn) aim at the center of the five targets from spawn in Live. Tap 5, reset DPS with Backspace, then tap 7. Both hit the same three bodies once for 2 each. Only 7 adds the shared 2.4 s Frozen effect. A full hold on 6 still deals 25 across five. Resetting the meter does not thaw a target. Rimebind can also freeze practice targets in F6. F5 keeps a damage-only dummy and its regular Rimebind enemy reaction.
- The [modularity test](../tests/level_frost.gd) also swaps in a fixed 9 per target, shortens duration, edits the configuration during flight and tries freeze alone. The isolated Warden keeps 4 HP and loses its windup on a freeze-only wave. A damage-only Rimebind dart takes it to 3 HP without freezing. Those edits are isolated in memory. The gesture, camera, beam and projectile assets retain their existing tuning. No new damage bonuses or elemental rules.
