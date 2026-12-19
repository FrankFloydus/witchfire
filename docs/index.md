# Witchfire field guide

Read the [current handoff](handoff.md) first. Pick a line by task.

| Work | Open |
| --- | --- |
| Entry scene, world, player, casting and display | [Architecture](architecture.md) |
| Godot, reproducible captures, visual checks | [Verification](verification.md) |
| Hand animation and casting markers | [Hands](../player/hands/README.md) and [finger study](../lab/fingers/README.md) |
| Spell travel, contact and death | [Effects](../effects/README.md) |
| Buttons, controls and themes | [UI](../ui/README.md) |
| Finger sockets, cuff art and the heroine's mark | [Fitting lab](../lab/ring/README.md) |
| Paint, animation, cards and reusable recipes | [Art Director](../plugins/witchfire-art-director/skills/wf-art-director/SKILL.md) |
| Why the design changed | [History](decisions/history.md) and [discarded attempts](experiments/retired.md) |
| Codex, automation and versioning | [Working agreement](../AGENTS.md) and [maintenance](automation.md) |
| Specialist profiles, routes, tuning, markers, scenes and source sizes | [Generated catalog](generated/catalog.md) |

Use `git log -5 -- path/to/file` for a narrow chronology. Use `python tools/wf.py prompt NAME` to recover one generation brief. Old Three.js paths refer to a separate design archive. The Godot project, visual anchors and prompt library work without that checkout.
