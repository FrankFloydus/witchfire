# Combat balance lab

**Research and proposed experiments.** The current game already answers one useful question. Changing the opening rhythm of two identical Quick Casts preserves sustained damage. The next question is whether it changes which enemy attacks get through. Start with that comparison before building an attribute system or a separate simulator.

## Reproduce the baseline today

From the project root after [import](verification.md#headless-checks), run the existing entrance test with Godot 4.8.

```sh
godot --headless --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/training_dummy.gd -- --test-no-mouse-capture --compare-rhythms
```

[The test](../tests/training_dummy.gd) uses the dungeon's entrance dummy and [extended test library](../tests/full_casts.tres). It holds left Quick Cast at tick 0 and right at tick 2, both at 100%. It takes the difference in cumulative damage from tick 60 to tick 1860. One second of startup and flight precedes 30 seconds of measurement.

| Start mode | Expected first two releases in ms from first press | Measured damage in 30 s | DPS |
| --- | --- | ---: | ---: |
| Independent | 115 and 148 | 200 | 6.67 |
| Alternating | 115 and 265 | 200 | 6.67 |
| Synchronized | 148 and 148 | 200 | 6.67 |

The release column is calculated from [motion](../game/characters/witch/atelier/wrist_motion.gd) and [clip times](../game/characters/witch/atelier/BAKE_WitchMotion.json), rounded before frame scheduling and flight. The damage column comes from a headless run. The opening pair can coordinate within 60 ms. Each wrist then repeats independently every 300 ms at this speed. Two 1-damage shots per cycle give `2 / 0.3` DPS with perfect hits. Unequal speeds drift.

The [meter](../framework/combat/cast_telemetry.gd) showed 68 damage over 10 seconds in the same run. A rolling window can contain 33 or 34 hits per wrist. It starts at the first event, excludes pause and divides by at least one second. Backspace clears the sample and excludes old flights while held casts continue. Use a separate input clock for startup. Count a volley as one activation, then count its individual damaging contacts.

## Next comparison in Play

1. Repeat the three starts against a Warden and a Cantor. Keep spawn, sight line, enemy, range and movement fixed. Test once before the windup and once late in it. Then swap the right opener for a Rimebind tap followed by left Quick Cast. Record input to first contact, time to kill, completed attacks, player HP lost and time frozen while alive. Inspect a recording when two hits land together.
2. [Rimebind](../data/abilities/AB_Rimebind.tres) fires once per press. Its dart travels at 19 m/s against Quick Cast's 29. Both deal 1. A surviving [enemy](../game/characters/enemies/shared/enemy.gd) loses its pending attack and [freezes](../game/abilities/shared/frozen/frozen_receiver.gd) for 2.4 s, refreshed by another ice hit. Ordinary 1-damage hits leave a committed windup intact. Check cancellation with [the enemy test](../tests/rime_enemy.gd), which injects hits directly and uses extra HP. Actual flight still needs Play.
3. Check area coverage separately in the [Training Ground](architecture.md#training-ground). Compare the same pressure wave against 1, 2, 3 and 5 posts. Report distinct bodies hit, damage to the central target where present and total damage. Count each body once per wave. Dummies accept full damage. Living targets contribute only HP removed to the meter. Keep overkill separate.

## What other teams and tools document

- Grinding Gear Games considered mobility and defence alongside damage for [handcasting](https://www.pathofexile.com/forum/view-thread/3228807). Its [3.17 patch](https://www.pathofexile.com/forum/view-thread/3229187) compensated for shared spell buffs in traps, mines, totems and triggers. Check every route to a shared payload here, including Quick Fist. GGG also published [Legion class usage by level and league](https://store.steampowered.com/news/posts/?appids=238960&enddate=1566513033&feed=steam_community_announcements). Popularity alone cannot establish power. These sources leave GGG's internal simulation tools unspecified.
- [Path of Building Community](https://github.com/PathOfBuildingCommunity/PathOfBuilding) is a community planner. Its damage estimates can include buffs and enemy resistances. Publish the assumptions alongside each comparison. [SimulationCraft](https://github.com/simulationcraft/simc/wiki/ActionLists) documents conditional action priorities and [combat length variation](https://github.com/simulationcraft/simc/wiki/Options). Test different rotations and fight lengths to expose cooldown boundaries.
- Blizzard documented [single and grouped Diablo IV dummies](https://news.blizzard.com/en-us/article/24092662/diablo-iv-patch-notes-1-0-1-2) and [retuning monsters after changing damage stacking](https://news.blizzard.com/en-us/article/24014289/master-your-power-in-season-of-blood). Recheck encounter pace whenever the damage formula changes.
- In Google's [Chimera card game prototype](https://research.google/blog/leveraging-machine-learning-for-game-development/), simulated games exposed a dominant creature. Changing it reduced its dominance while the deck split stayed 60/40. Individual match logs helped explain what remained. Keep the exact run behind each outlier.

## Proposed implementation order

| When | Smallest useful addition | Stop when |
| --- | --- | --- |
| One new balance question | Run existing headless checks and play the paired encounters. Record a small table locally. | A trace or replay explains the difference. |
| Repeating the comparison by hand | Add one isolated Godot test with scripted inputs, fixed clocks, a fresh world per case and explicit tuning. Batch cases per process. | The same case reproduces in a fresh process and after other cases. |
| Many loadouts or enemies | Let Godot export a versioned JSON snapshot. Let Python generate cases, launch batches and summarize JSON Lines results to CSV. | A local run covers the reference builds in an acceptable time. |
| Full scenes become the measured bottleneck | Reuse game rules in a scene-free Godot combat loop. If still too slow, screen simple candidates with Python arrays or an event model. | Replay finalists, oddities and a random control sample in full Godot scenes. |

Keep the [Play library](../data/catalogs/CAT_Play.tres), resolved resources, marker clocks, [spellbook](../game/abilities/shared/spellbook.gd) and enemy rules authoritative. Today the picker has Quick Cast, Rimebind and Quick Fist. C uses [Combined](../data/abilities/AB_Combined.tres) on both wrists. Tags and wardrobe visuals supply no attribute bonuses. Export effective values after defaults and overrides, including per-side payload, speed, reach, activation, release, recovery, charge thresholds, status rules and targets. Regenerate on changes. Never maintain a second editable table of spell numbers.

### Proposed data contract

Example case for the measured baseline. This format is illustrative. The existing test prints text.

```json
{"schema":1,"case":"entrance-independent","hz":60,"seed":17,"mode":"independent",
 "left":["cast",1.0],"right":["cast",1.0],"press_tick":{"left":0,"right":2},
 "sample_ticks":[60,1860],"target":"entrance_dummy","expected_damage":200}
```

Attach engine version, revision, content digest including local changes, tuning snapshot, scenario geometry and input policy to each batch. Store one summary per run. For failures retain ordered events with tick, within-tick sequence, session, cast instance, wrist, marker, payload, target, raw damage, HP before and after, status changes and death. Use [resolved contacts](cast-authoring.md#runtime-boundary) to link shots, waves and beam ticks to the original activation. The [trace](verification.md#hit-resolution) supplies the physics frame and monotonic sequence. Pair it with an input clock for elapsed simulation time. The existing meter signal still supplies damage separately. A batch exporter and events for natural thaw or completed attacks remain future work.

**Check parity before trusting a fast model.** Compare first divergence against the reference scene. Require identical event order, counts, integer damage, HP, kills and outcome for exact fixtures. Compare continuous release times separately from physics contacts. Test C just below, at and above powers 0.54 and 0.995 for damage steps 1 → 2 → 4. Include simultaneous hits on a nearly dead target, refresh just before thaw, pause, reset during flight and a wave crossing several shapes on one body. Fixed FPS alone cannot guarantee replay. Record random draws where generators differ. Label geometry shortcuts as estimates and exclude unsupported mechanics from rankings.

## When items and bosses exist

1. **Define legal builds first.** Specify the order of flat bonuses, additive pools, independent multipliers, limits and rounding in the game. A hypothetical +1 damage to Quick Cast doubles its hit and crosses the current windup interruption threshold. Test both effects. Validate slot, base, tier, level, affix family exclusions, roll bounds, unique limits and total investment. Deduplicate equivalent builds while preserving wrist order. Separate typical rolls sampled by drop weight from deliberately extreme legal rolls.
2. **Search in stages.** Keep starter, typical and optimized builds per budget. Enumerate small pools. For larger pools cover legal pairs, hand-picked trigger chains and values around breakpoints. Sample within each archetype, then swap one affix at a time around extremes. Bound recursive triggers and report a limit hit as an invalid run. Replay selected cases on fresh seeds.
3. **Compare like with like.** For each budget, scenario and input policy report sample size, median, 95th percentile and maximum DPS across distinct builds. List individual results for small groups. Separate variation across seeds within one build. Pair seeds before and after a change. Flag a build that wins on damage, survival and control together, or a single swap that skips a boss phase. Remove the suspect bonus and rerun. Keep failures, deaths and timeouts visible alongside kill times.
4. **Tune the encounter.** For a hypothetical 20 s boss with 5 s untargetable and 6 effective DPS during vulnerable time, start at 90 HP. Replay the actual burst windows. Track telegraphs seen, attacks survived, dodges required, longest uninterrupted freeze and time without a meaningful action. Adjust one of HP, windup, recovery or attack damage per pass. Check a missed dodge and imperfect aim. Ask in Play whether the threat was legible and whether switching wrists mattered.

Postpone a public planner, learned agents, distributed jobs and automatic tuning. A useful report ends with a reproducible case, a suspected cause and one change to try in Play.
