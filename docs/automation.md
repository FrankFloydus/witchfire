# Keeping a checkout useful

Open the folder that contains `project.godot` as a Codex workspace. The [root instructions](../AGENTS.md) assign a specialist, require a scoped review and close the documentation task without waiting for a user prompt. The working tree holds the source of truth. No conversation archive or model call is needed for routine discovery.

## Local setup

Use Python 3.10+ and Git. A new clone can run the director directly. To register the local bundle with Codex, run these from the root.

```sh
codex plugin marketplace add .
codex plugin add witchfire-art-director@witchfire-local
git config --local core.hooksPath .githooks
```

Start a fresh session in this project. The installed skill is `witchfire-art-director:wf-art-director`. Its project source is [here](../plugins/witchfire-art-director/skills/wf-art-director/SKILL.md). The root project config enables the plugin in trusted checkouts. Codex may keep a user-wide plugin entry. The skill is explicitly scoped to Witchfire requests.

Review the repository Stop hook in `/hooks` before trusting it. Project and hook trust belong to the user. The Git guard is local to this checkout and the CI check is independent. A new clone needs its own local registration. The checked-in guide remains usable without any installation.

## Normal work

| Command after `python tools/wf.py` | Purpose |
| --- | --- |
| `begin` or `begin rings` | Show the current scope and optionally one art brief |
| `brief cards` or `prompt vesper` | Retrieve just the matching references or original brief |
| `where PREFIX Subject [owner]` or `naming` | [Plan production paths or check the whole production tree](standards/naming.md) |
| `lookup NAME` or `refs PATH` | Find subjects by filename, ID or title, including catalog entries such as "Mourning Lace", or follow direct references |
| `read PATH.md[#heading]` | Show a heading list or extract one section, including its subsections |
| `inventory` or `inventory json` | [R0 summary and reference graph](standards/inventory.md) |
| `impact` | Group staged, unstaged and untracked work by area |
| `review AREA GUIDE "evidence"` | Coordinator records a local review for the current edit after updating the affected guidance |
| `learn rings "..."` | Add one concise reusable observation for the next brief |
| `sync` | Refresh the catalog and plugin manifests deterministically |
| `check` | Check links, profiles, references and generated drift without writes |
| `finish` | Sync and validate before returning work |
| `doctor` | Check local Git and Codex availability |

The Stop hook watches relevant working changes. It never saves conversations, stages files or pushes. It updates derived records and can return a failed check once for correction. The pre-commit guard validates a temporary copy of the exact staged tree. CI runs the same read-only check after checkout.

Use [one route](index.md). Keep [handoff](handoff.md) under 1,600 characters and put detailed owner checks in the linked domain pages. Consult large guides by section. The [catalog](generated/catalog.md) gathers animation markers under the Witch and source illustrations from game and lab. Keep the director routes and inventory recipes aligned when moving assets. The [prefix table](generated/naming.md) regenerates on sync. Naming checks run in `check`, `finish`, the Stop hook on changes, the registered pre-commit guard and CI. The same [rules](../tools/guide_review.py) route impact and guide review. Changes to sound generators alone also trigger audio review.

The catalog reads health and movement from CHR_Witch and MOV_Witch, falling back to numeric script defaults for omitted values. Keep those sources aligned in `player_reference()` when changing player profiles. It also inventories controller defaults, animation markers, source dimensions, editable scene counts, specialist roles and per-topic art routes. A changed director package advances its patch version once relative to HEAD unless its author already advanced it. After changing a recipe, use `codex plugin add witchfire-art-director@witchfire-local` to refresh an installed bundle if needed. The director always prefers the repository version. Hooks do not install software.

## Guide review

**The agents own this work in every domain.** Do it as part of the task. The owner never needs to request a documentation pass or run these commands. This also applies when feedback arrives in another conversation, on a later day, or changes the direction without editing code.

1. **Find what readers depend on.** Run `python -B tools/wf.py impact`. Inspect the diff, the nearest guide and any matching recipe, profile, lesson, named test, screenshot, command or UI hint. Search for the old name, path, setting and behavior. Include downstream consumers. A hand shader can affect gear and gloves. New domains use the project fallback until added to [the routing table](../tools/guide_review.py).
2. **Choose the smallest durable update.** Add a missing procedure where the next author will look. Replace advice when the implementation changes. Remove incompatible steps, retired links, lesson bullets, stale prompt examples and navigation to superseded proof. Archive only a reason or deliberately labeled study when useful. Preserve original art, user exports and unrelated work. For a new topic, link its guide from [the index](index.md). Avoid copying the same parameters into multiple places.
3. **During iteration**, describe the live result accurately and mark what is a trial. A negative comment retires that candidate as a target. If the owner accepts an improvement, update the current example, its reason and checks on that turn. Scope acceptance to what was judged. A request to move on, a successful test or silence does not approve the whole design. A pure discussion without a decision needs no records.
4. **Verify the replacement.** Run the relevant tests and brief. Refresh affected visual evidence with the real scene when the look or timing changes. Use [the reel procedure](creative/gallery.md#reproduce-the-sequence) for a changed featured study. If capture is impossible, remove the obsolete target from active guidance, mark the gap and record what remains to check. Update the [handoff](handoff.md) for active decisions. Keep old rationale in [history](decisions/history.md) only if it still explains a choice.
5. **Account for every pending area.** Each specialist updates assigned documentation or sends the precise old and new behavior, evidence, file paths and proposed retirements to the coordinator. Keep one writer per file. The coordinator resolves overlaps and records the review after all writers finish, then runs `python -B tools/wf.py finish`. If something changes afterwards, review just the affected areas again. Independent review checks both the change and its guidance.

For example, after a Charged refinement the coordinator compares the release and hold with the previous capture, verifies the current trigger and actual settings, updates the relevant paragraphs and removes the old visual target. Use the actual pending area names and actual changed paths. These are command examples.

```sh
python -B tools/wf.py impact
python -B tools/wf.py review vfx docs/creative/vfx-direction.md "Replaced the outdated charge buildup and checked both display modes"
python -B tools/wf.py review guides docs/creative/gallery.md "Replaced both recordings and verified the charge frames"
python -B tools/wf.py review tests unchanged "Renamed a local fixture variable, commands and assertions unchanged"
python -B tools/wf.py finish
```

Multiple areas can share a comma-separated argument when the same evidence applies. A guide path must be changed, new or retired. Use `unchanged` with a specific reason for changes that leave existing guidance accurate, including an unrelated pre-existing edit verified outside the task. Never accept or rewrite someone else's changes merely to clear the check.

**What runs automatically.** `begin` and `impact` route the working diff including deletions and untracked files. `finish` and the trusted local Stop hook surface areas without a review. The hook can request a correction once per turn. The per-area receipts in ignored `.witchfire/guide-reviews/` track the actual changed contents. Changing HEAD resets the baseline for any remaining edits. Adding or removing work paths reopens the guides check so a partial revert cannot leave instructions for a withdrawn change. Recheck the surviving guidance and remove any orphan steps. The receipts are local and regenerated as needed. Generated catalog and synchronized plugin manifests are excluded. `sync` updates derived files only. `check`, the pre-commit guard and CI check the portable files independently of these local receipts.

The checker can detect a changed snapshot or a broken reference. The agent must interpret feedback, judge the result and edit the prose. A fresh clone or a machine without trusted hooks still uses [AGENTS.md](../AGENTS.md) and `finish`. No background session watches an idle editor. The next agent sees outstanding working changes. CI runs the [four regression suites](verification.md#project-structure).

## What requires judgment

Codex records why a result worked or failed while the task is fresh. Keep observations short and tie each rule to a test or image. When an error repeats, update the affected profile and skill guide directly. Update the existing decision instead of keeping duplicate diaries. A file scanner can verify references and detect drift. Only a human or reviewing agent can judge the art. Use the smaller of one relevant screenshot or one compact contact sheet. Keep generated proof local unless deliberately selected for `docs/images/`.
