# Witchfire working agreement

The active game is The Hollow Choir, a Godot 4.8 FPS. Work in the checkout containing `project.godot`. Speak Italian with the owner, write game UI and project documents in English. A question calls for an answer. Examples are not constraints. Keep experiments isolated until promoted.

## Open only what matters

Run `python tools/wf.py begin`. Read [handoff](docs/handoff.md) and one page from [the index](docs/index.md) when needed. Use `git diff` and file-scoped history instead of loading transcripts or all assets. Preserve local changes. Never capture the owner's mouse in tests. Follow [verification](docs/verification.md).

## Assign work

For nontrivial implementation, delegate the affected domain to the matching specialist in `.codex/agents/`. Use one writer per file and at most two concurrent specialists by default. Give each a file boundary, the desired result and a test. Use `wf_gameplay` for rules and casts, `wf_godot` for integration, `wf_docs` for tooling. For visual work the assigned specialist invokes `$wf-art-director` first. If it is unavailable, read [the checked-in skill](plugins/witchfire-art-director/skills/wf-art-director/SKILL.md) and run `python tools/wf.py brief TOPIC`. This also names the matching artist. In hosts without custom roles give a subagent the matching profile's instructions.

Before delivering substantive changes, ask `wf_review` for an independent read-only review of the diff and relevant rendered proof or tests. Resolve specific findings and repeat affected checks. Summarize evidence rather than replaying logs.

## Close without a reminder

Always run `python tools/wf.py impact` after edits. Update the nearest affected guide, the single current handoff for changed direction, and the decision or trial note for a non-obvious choice. For a recurring fault, fix the specialist instructions and director recipe together with a test or reference. Use `python tools/wf.py learn TOPIC "lesson"` to retain concise observations. Never label an unreviewed variant approved. Keep prompts, preview and working asset paths portable.

Run `python tools/wf.py finish` before delivery and after any review correction. See [automation](docs/automation.md). Do not publish, stage someone else's changes or alter trust settings automatically. Keep private studies, transcripts, credentials and machine paths out of Git.
