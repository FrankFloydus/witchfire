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
| `impact` | Group staged, unstaged and untracked work by area |
| `learn rings "..."` | Add one concise reusable observation for the next brief |
| `sync` | Refresh the catalog and plugin manifests deterministically |
| `check` | Check links, profiles, references and generated drift without writes |
| `finish` | Sync and validate before returning work |
| `doctor` | Check local Git and Codex availability |

The Stop hook watches relevant working changes. It never saves conversations, stages files or pushes. It updates derived records and can return a failed check once for correction. The pre-commit guard validates a temporary copy of the exact staged tree. CI runs the same read-only check after checkout.

The catalog inventories controller defaults, animation markers, source dimensions, editable scene counts, specialist roles and per-topic art routes. A changed director package advances its patch version once relative to HEAD unless its author already advanced it. After changing a recipe, use `codex plugin add witchfire-art-director@witchfire-local` to refresh an installed bundle if needed. The director always prefers the repository version. Hooks do not install software.

## What requires judgment

Codex records why a result worked or failed while the task is fresh. Keep observations short and tie each rule to a test or image. When an error repeats, update the affected profile and skill guide directly. Update the existing decision instead of keeping duplicate diaries. A file scanner can verify references and detect drift. Only a human or reviewing agent can judge the art. Use the smaller of one relevant screenshot or one compact contact sheet. Keep generated proof local unless deliberately selected for `docs/images/`.
