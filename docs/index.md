# Witchfire field guide

Read the [current handoff](handoff.md) first. Pick a line by task.

| Work | Open |
| --- | --- |
| Glove trials, hand flames, wall marks | [Gloves and casting](../player/atelier/README.md#glove-and-casting-trials) and [scorch](scorch.md) |
| Entry scene, world, player, casting and display | [Architecture](architecture.md) |
| Godot, reproducible captures, visual checks | [Verification](verification.md) |
| F5 classic hands and casting markers | [Hands](../player/hands/README.md) and [combat](architecture.md#combat) |
| B or F6 in the dungeon, spell selection and equipment | [Playable Hand Atelier](../player/atelier/README.md), [baking changes](../player/atelier/README.md#editing) and [checks](verification.md#playable-hand-atelier) |
| Paired drawings, Flipbook, Game preview and fitting JSON | [Hand Atelier](../tools/hand_axes/README.md), [review storage](../tools/hand_axes/README.md#keep-feedback) and [checks](verification.md#hand-atelier) |
| 15 Blender-guided paintings, 30 Bare drawings and wrist motion | [Hand library](../lab/hand_library/README.md), [Blender source](../lab/hand_library/painted_rig/hand.blend) and [pose manifest](../lab/hand_library/painted_rig/poses.json) |
| Jewelry, robes and per-pose adjustments | [Fitting lab](../lab/ring/README.md), [rings and cuffs](../lab/ring/art/README.md) and [sleeves](../lab/robes/wide/README.md) |
| Separate motion trials | [Finger study](../lab/fingers/README.md), [Idle](../lab/fingers/idle/README.md), [hand motion](../lab/fingers/motion/README.md), [Grasp](../lab/fingers/grasp/README.md), [Grasp on release](../lab/fingers/undertow/README.md) and [Sustained and crosshairs](../lab/fingers/sustained/README.md) |
| Archived left forearm and two-robe Idle comparison | [Robe study](../lab/robes/README.md) and [sources](../lab/robes/source/README.md) |
| Archived Blender study, middle finger, sprite export | [The Emerald](../lab/hand_rig/README.md) and [cast comparison](../lab/hand_rig/casts/README.md) |
| Painted 2D hands, left attack, charge and equipped middle ring | [Painted casts](../lab/painted_casts/README.md) |
| Spell travel, contact and death | [Effects](../effects/README.md) |
| Legendary gear and wrist effects | [Robes](robe-effects.md) and [rings and bracelets](jewelry-effects.md) |
| Future bestiary, modular humanoids, equipment variants and visible loot | [Enemy Atelier proposal](experiments/enemy-atelier.md) |
| Buttons, controls and themes | [UI](../ui/README.md) |
| Paint, animation, cards and reusable recipes | [Art Director](../plugins/witchfire-art-director/skills/wf-art-director/SKILL.md) |
| Why the design changed | [History](decisions/history.md) and [discarded attempts](experiments/retired.md) |
| Codex, automation and versioning | [Working agreement](../AGENTS.md) and [maintenance](automation.md) |
| Specialist profiles, routes, tuning, markers, scenes and source sizes | [Generated catalog](generated/catalog.md) |

Use `git log -5 -- path/to/file` for a narrow chronology. Use `python tools/wf.py prompt NAME` to recover one generation brief. Old Three.js paths refer to a separate design archive. The Godot project, visual anchors and prompt library work without that checkout.
