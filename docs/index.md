# Witchfire field guide

Read the [current handoff](handoff.md) first. Pick a line by task.

| Work | Open |
| --- | --- |
| Creative direction and new chats | [Creative Bible](creative/README.md), [workflow](creative/continuity.md) and [director preferences](creative/director-preferences.md) |
| Live examples and slow playback | [Visual library](creative/gallery.md) and [reference player](creative/reel.html) |
| Ability phases, decisions and next step | [Ability system roadmap](ability-roadmap.md) |
| DPS experiments, build comparisons and encounter tuning | [Combat balance lab](balance-lab.md) |
| F6 frame times, Shatter, effect reuse and particle limits | [Performance Lab](../lab/performance/README.md) |
| Spell timing, effects and reactions | [Cast authoring](../spells/casting/README.md), [Spell design](creative/spell-design.md), [VFX](creative/vfx-direction.md), [enemy response](creative/enemy-direction.md) |
| Play with F5 or Play.lnk | [Controls](../README.md#play), [main scene](../game/main.tscn) and [game checks](verification.md#playable-hand-atelier) |
| Spell selection, gestures and equipment | [Playable Hand Atelier](../player/atelier/README.md), [combat](architecture.md#combat) and [baking changes](../player/atelier/README.md#editing) |
| R camera and hand tuning, K crosshairs | [Tuning](architecture.md#tuning), [cast controls](../ui/cast_controls.gd) and [crosshair collection](../ui/sights/play_sights.tscn) |
| Glove cuts, materials and fitting | Read the [glove guide](../player/atelier/gloves/README.md) before editing |
| Hand flames and wall marks | [Casting effects](../player/atelier/README.md#glove-and-casting-trials) and [scorch](scorch.md) |
| Entry scene, world, player, casting and display | [Architecture](architecture.md) |
| Godot, reproducible captures, visual checks | [Verification](verification.md) |
| Paired drawings, Flipbook, Game preview and fitting JSON | [Browser Hand Atelier](../tools/hand_axes/README.md), [review storage](../tools/hand_axes/README.md#keep-feedback) and [checks](verification.md#hand-atelier) |
| 15 Blender-guided paintings, 30 Bare drawings and wrist motion | [Hand library](../lab/hand_library/README.md), [Blender source](../lab/hand_library/painted_rig/hand.blend) and [pose manifest](../lab/hand_library/painted_rig/poses.json) |
| Jewelry, robes and per-pose adjustments | [Fit both hands](../tools/hand_axes/README.md#fit-both-hands), [rings and cuffs](../lab/ring/art/README.md) and [sleeves](../lab/robes/wide/README.md) |
| Spell travel, contact and death | [Effects](../effects/README.md) |
| Legendary gear and wrist effects | [Robes](robe-effects.md) and [rings and bracelets](jewelry-effects.md) |
| Future bestiary, modular humanoids, equipment variants and visible loot | [Enemy Atelier proposal](experiments/enemy-atelier.md) |
| Buttons, controls and themes | [UI](../ui/README.md) |
| Paint, animation, cards and reusable recipes | [Art Director](../plugins/witchfire-art-director/skills/wf-art-director/SKILL.md) |
| Why the design changed | [History](decisions/history.md) and [discarded attempts](experiments/retired.md) |
| Codex, automation and versioning | [Working agreement](../AGENTS.md) and [maintenance](automation.md) |
| Specialist profiles, routes, tuning, markers, scenes and source sizes | [Generated catalog](generated/catalog.md) |

Git revision `0d917c1` preserves the old hand, gear, prop and effect scenes and their tests. Use `git log -5 -- path/to/file` for a narrow chronology. Use `python tools/wf.py prompt NAME` to recover one generation brief. Old Three.js paths refer to a separate design archive. The Godot project, visual anchors and prompt library work without that checkout.
