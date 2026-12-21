# R0 · Project inventory

Run the [scanner](../../tools/project_inventory.py) before moving a file. It reads the working tree, including new files, and writes only to stdout. It needs Python 3.10+ and works without Git, Godot or an import cache.

```sh
python -B tools/project_inventory.py
python -B tools/project_inventory.py --json
python -B tools/wf.py refs data/combat/effects/EFF_ApplyFrozen.tres
python -B tests/project_inventory.py
```

Use `--root PATH` on the scanner to inspect an unpacked tree. The shortcuts `python -B tools/wf.py inventory` and `python -B tools/wf.py inventory json` inspect this checkout. See [R1](naming.md) for placement and checks.

## Checkpoint

Git revision `21a601f` contained 2,100 files. Rerun the scanner for current totals. The groups below count files once.

| Group | Files | Breakdown |
| --- | ---: | --- |
| Scenes and resources | 424 | 171 scenes, 232 text resources and 21 binary resources |
| Scripts and shaders | 354 | 213 GDScripts, 84 other scripts and 57 shaders or includes |
| Assets | 494 | Images, audio, video, fonts, models and buffers |
| JSON | 51 | Includes settings, manifests and generated tracks |
| Godot companions | 647 | 264 UID files and 383 import settings |
| Guides and configuration | 130 | Includes tooling and project metadata |

The scanner identifies 117 known generated files at this checkpoint. The remaining 1,336 files are treated as source until their production method is confirmed. Keep the 647 companions with their owners.

## Dependency checks

The static paths from [Play](../../game/main.tscn) reached 520 files including the entry scene. [Training](../../world/rooms/practice_hall.tscn) reached 498 and [Performance Lab](../../lab/performance/performance_lab.tscn) reached 196. These sets overlap. Play and Training each reached 17 files in `lab/`. [Atelier](../../player/atelier/atelier.tscn) loads the Undertow palette and [Focus](../../player/atelier/focus.tscn) uses the beam, captive, veil and sounds. Keep these live dependencies when retiring studies.

Inspect Play's current lab paths and case warnings in PowerShell.

```powershell
$report = python -B tools/project_inventory.py --json | ConvertFrom-Json
$report.entry_points.'game/main.tscn' | Where-Object { $_ -like 'lab/*' }
$report.manual | Where-Object { $_.reason -eq 'case' }
```

- `files` records type, origin, known generator, companion owner and visibility under dot folders or `.gdignore`. Review hidden inputs such as the [painted rig](../../lab/hand_library/painted_rig/README.md) with their build tools.
- `references` gives source, line, kind and target. Filter by target for callers or by source for dependencies. `entry_points` follows literal Godot paths, resolvable UIDs and glTF links. A paired resource path takes precedence over its UID in this scan. Verify both in Godot after a move.
- Paths in tools, JSON and documentation include examples and possible outputs. The scanner recognizes simple directory bindings and tries enclosing folders for unqualified strings. Inspect ambiguous or unresolved names in context. The [Atelier template](../../tools/hand_axes/atelier.html) produces `proof/hand_axes/Atelier.html`. Preserve the two spellings.
- `case_collisions` groups paths with identical case-folded names. `manual` also flags computed paths, user storage, opaque binaries, synthetic test trees and generated outputs. Inspect [glove filenames](../../player/atelier/paint/paint.gd), [texture variants](../../presentation/display.gd) and [room assembly](../../world/dungeon.gd) in Play. Static reachability alone cannot establish that an asset is unused.

## Designer data

The checkpoint's 50 `designer_candidates` include 43 spell resources, five casting blends, [tuning](../../game/tuning.json) and [hand framing transitions](../../player/atelier/paint/stance.json). Review these for `data/`, their reusable resource classes for `framework/` and their scene and art owners for `game/`. [Apply Frozen](../../data/combat/effects/EFF_ApplyFrozen.tres) is shared by [Rimebind](../../data/abilities/AB_Rimebind.tres), [Level Push Frost](../../spells/casting/twin_push/level_frost.tres) and the [spellbook](../../spells/spellbook.gd). Preserve IDs and test all three callers.

R2 moved six of these resources to `data/`. Follow [Rimebind](../../spells/casting/README.md#rimebind) for the owners and [audio](../creative/audio-direction.md) for the five generated sounds. Compare the three entry points above and run [the ice checks](../verification.md#rimebind) after moves, including a clean import to catch stale paths masked by the UID cache.

Change [paired motion sources](../../lab/hand_library/twin_push/) and the [Atelier exporter](../../tools/hand_axes/export_game.py) alongside their destinations. Keep local saves, credentials, private notes, editor caches and proof renders outside the inventory. The scanner includes the proof folder’s `.gdignore` marker.

## Extraction backlog

These design candidates are still mixed with scene or script logic. The list records decisions for later review. R0 through R2 leave their values and behavior intact.

| Review first | Present owner | Proposed boundary |
| --- | --- | --- |
| Projectile damage, speed and range | [Left](../../data/delivery/projectiles/PRJ_Rimebind_L.tres) and [right](../../data/delivery/projectiles/PRJ_Rimebind_R.tres) | Share delivery defaults. Keep per-wrist visuals and intentional overrides. |
| Charge thresholds and response | [Spellbook](../../spells/spellbook.gd) and [calculator](../../spells/combat/damage_calculator.gd) | Put tuning on a profile. Preserve rounding and live beam ticks. |
| Impact sound, wall marks, death | [Spellbook](../../spells/spellbook.gd) | Move payload exceptions into contact profiles in 2B.3. Preserve existing shatter rules until creature reactions are defined. |
| Interrupt threshold, pursuit and attacks | [Enemy](../../enemies/enemy.gd) and [Cantor](../../enemies/cantor/cantor.tscn) | Review the 2 damage interruption threshold, HP, distance and attack profiles. Keep contact timing on animation markers. |
| Movement and HP | [Witch](../../player/witch.gd) | Player movement profile and base stats. Retain player preference storage. |
| Wearables and presentation | [Glove names](../../player/atelier/atelier.gd) and [tuning store](../../game/tuning_store.gd) | Separate item identity, generated art and per-model fits. Preserve editor autosave and exported settings. |
| Rooms and spawns | [Plan](../../world/layout/plan.gd) and [dungeon](../../world/dungeon.gd) | Expose encounter composition and layout knobs. Preserve seed consumption order. |
