# Working across conversations

Open the folder containing [project.godot](../../project.godot) and [AGENTS.md](../../AGENTS.md) as the project. A chat opened in an unrelated folder can miss these instructions. No previous chat or personal memory is required for the project brief. The checked-in files take precedence over a stale installed copy of the art guide.

## First minute

1. Read the owner's latest request, run `python -B tools/wf.py begin`, check the branch and inspect [current handoff](../handoff.md). A new chat may share the same working tree and unsaved browser work as the previous one.
2. Select a row in the [Creative Bible](README.md) and run one matching brief. For example, `python -B tools/wf.py brief reactions` gives the role, source and two stills. Use one relevant moment in the [reel](gallery.md). For an opinion, answer the question. For implementation, locate the live node and closest check before editing.
3. Establish what exists, what is a trial and what the owner wants to change. Check source and F5 if a historical note disagrees. Pick an observable outcome. Keep unrelated choices intact.

## Suggested focus for longer work

Start a new thread when the deliverable changes. Use as few active threads as needed. These are suggested scopes, not required windows.

| Focus | Starting point | Useful handoff |
| --- | --- | --- |
| Creative direction | [Vision](game-vision.md) | Decision, rationale and open choice |
| Combat and spells | [Spell design](spell-design.md) | Marker, state changes, payload and cancellation |
| VFX and magic | [VFX](vfx-direction.md) | Scene and a pair of launch or impact frames |
| Enemies and animation | [Reactions](enemy-direction.md) | Pose, interrupt, recovery and contact frame |
| Gear and Atelier | [Equipment](equipment-direction.md) | Stable IDs, changed fits, saved export, visibility |
| Dungeon | [Environment](art-direction.md) | Seed, route, collision and lighting |
| Lore and narrative | [Handoff](../handoff.md) and [portrait](../../game/ui/branding/TEX_Witchfire.png) | Confirmed facts separate from draft fiction |
| UI and UX | [Controls](ui-direction.md) | Input ownership, focus, display mode and storage |

The same checkout exposes edits immediately. Agree on file ownership when working in parallel. Keep a single writer for a shared scene, atlas or generated file. Use separate worktrees for incompatible experiments. Local browser state, saved unlocks, ignored captures and edits held only in an open editor do not travel through Git. Preserve the active browser origin and export the fitting review before changing a bake.

## Close a change

- Replace stale direction in [handoff](../handoff.md). Keep a short record of why a significant decision changed in [history](../decisions/history.md). Update just the affected chapter and link the actual source.
- Save a targeted observation with `python -B tools/wf.py learn TOPIC "lesson"`. A good lesson names a visible symptom, cause and check. For recurring issues adjust the matching recipe, profile and reference or test. Retain the owner's approval status accurately.
- After [verification](../verification.md), follow [guide review](../automation.md#guide-review) from `python -B tools/wf.py impact` through `python -B tools/wf.py finish`. Review generated changes. A successful check alone cannot certify visual taste. Keep raw renders local. Promote a few reviewed frames when a new reference replaces an old one.
- Suggested handoff sentence — “In [entry scene], use [input] on [target]. At [marker] look for [result]. [Checks] passed. [Specific issue] still needs review. Preserve [asset or settings].”

See [the transfer trial](trial.md) to check whether a fresh session can recover the same intent. A reusable brief can improve consistency across sessions, while creative judgment still needs comparison in Play.
