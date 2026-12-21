# Witchfire working agreement

The active game is The Hollow Choir, a Godot 4.8 FPS. Work in the checkout containing `project.godot`. Speak Italian with the owner, write game UI and project documents in English. A question calls for an answer. Examples are not constraints. Keep experiments isolated until promoted.

## Start small

Run `python -B tools/wf.py begin`. Read [handoff](docs/handoff.md) and one relevant section via [index](docs/index.md). Use `wf.py read docs/verification.md#hit-resolution` for a section. Preserve local changes. Never capture the owner's mouse in tests. Follow [verification](docs/verification.md).

## Before adding or moving production files

Every writer checks `wf.py lookup Subject`, then `wf.py where PREFIX Subject [owner]`. Follow [placement](docs/standards/naming.md). Edit existing paths in place. Preserve IDs and UIDs. Every production file must pass the same checks. Keep review routes in tools/guide_review.py current when ownership changes. Run `wf.py naming` before handoff. Give delegates exact paths, one section and a test.

## Creative continuity

For creative work read the [Creative Bible index](docs/creative/README.md) and just the relevant chapter. Start from the matching [Play example](docs/creative/gallery.md) and the live scene. For new spells or effects use [choir-spell-vfx](.agents/skills/choir-spell-vfx/SKILL.md). For character gestures or reactions use [choir-character-motion](.agents/skills/choir-character-motion/SKILL.md). Read their checked-in files directly if discovery is unavailable. Use [director preferences](docs/creative/director-preferences.md) for review. Name trials explicitly. Keep old studies separate from current F5 behavior. Update the relevant source after a decision changes.

## Assign work

For nontrivial implementation, delegate the affected domain to the matching specialist in `.codex/agents/`. Use one writer per file and at most two concurrent specialists by default. Give each a file boundary, the desired result and a test. Use `wf_gameplay` for rules and casts, `wf_godot` for integration, `wf_docs` for tooling. For visual work the assigned specialist invokes `$wf-art-director` first. If it is unavailable, read [the checked-in skill](plugins/witchfire-art-director/skills/wf-art-director/SKILL.md) and run `python tools/wf.py brief TOPIC`. This also names the matching artist. In hosts without custom roles give a subagent the matching profile's instructions.

Before delivering substantive changes, ask `wf_review` for an independent read-only review of the diff and relevant rendered proof or tests. Resolve specific findings and repeat affected checks. Summarize evidence rather than replaying logs.

## Close without a reminder

Run `python -B tools/wf.py impact`. Own [guide review](docs/automation.md#guide-review) across domains. Reconcile accepted, rejected and superseded decisions even without a code diff. Replace stale instructions and proof. Update handoff for changed direction and record non-obvious decisions. For recurring issues update the specialist and recipe with evidence. Avoid churn on pure questions. Specialists report deltas. Only the coordinator records every pending area with `wf.py review AREA GUIDE "evidence"` or a reasoned `unchanged` and runs `python -B tools/wf.py finish` after the last edit.

Do not publish, stage someone else's changes or alter trust settings automatically. Keep private studies, transcripts, credentials and machine paths out of Git.
