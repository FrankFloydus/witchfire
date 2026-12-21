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

The static paths from [Play](../../game/environments/catacombs/LVL_Main.tscn) reached 520 files including the entry scene. [Training](../../game/environments/training_ground/LVL_PracticeHall.tscn) reached 498 and [Performance Lab](../../lab/performance/performance_lab.tscn) reached 196. These sets overlap. At R0, Play and Training each reached 17 files in `lab/`. After R3 the same sets of 520, 498 and 196 still resolve. Play and Training now reach zero files under lab. [Atelier](../../game/characters/witch/atelier/SCN_Witch_Atelier.tscn) loads the Undertow palette and [Focus](../../game/characters/witch/atelier/SCN_Witch_Focus.tscn) uses the beam, captive, veil and sounds. The [grasp](../../game/abilities/grasp/) and [sustained](../../game/abilities/sustained/) studies now consume production assets.

Inspect Play's current lab paths and case warnings in PowerShell.

```powershell
$report = python -B tools/project_inventory.py --json | ConvertFrom-Json
$report.entry_points.'game/environments/catacombs/LVL_Main.tscn' | Where-Object { $_ -like 'lab/*' }
$report.manual | Where-Object { $_.reason -eq 'case' }
```

- `files` records type, origin, known generator, companion owner and visibility under dot folders or `.gdignore`. Review hidden inputs such as the [painted rig](../../lab/hand_library/painted_rig/README.md) with their build tools.
- `references` gives source, line, kind and target. Filter by target for callers or by source for dependencies. `entry_points` follows literal Godot paths, resolvable UIDs and glTF links. A paired resource path takes precedence over its UID in this scan. Verify both in Godot after a move.
- Paths in tools, JSON and documentation include examples and possible outputs. The scanner recognizes simple directory bindings and tries enclosing folders for unqualified strings. Inspect ambiguous or unresolved names in context. The [Atelier template](../../tools/hand_axes/atelier.html) produces `proof/hand_axes/Atelier.html`. Preserve the two spellings.
- `case_collisions` groups paths with identical case-folded names. `manual` also flags computed paths, user storage, opaque binaries, synthetic test trees and generated outputs. Inspect [glove filenames](../../game/characters/witch/atelier/paint/hand_paint.gd), [texture variants](../../game/ui/display/display.gd) and [room assembly](../../game/environments/catacombs/dungeon.gd) in Play. Static reachability alone cannot establish that an asset is unused.

## Designer data

The checkpoint's 50 `designer_candidates` include 43 spell resources, five casting blends, [tuning](../../data/tuning/TUN_Game.json) and [hand framing transitions](../../data/tuning/TUN_HandStance.json). R2 and the spell stage of R3 moved all 48 spell resources and blends to `data/`. R3.6 and R3.9 moved both JSON files under [tuning](../../data/tuning/). [Apply Frozen](../../data/combat/effects/EFF_ApplyFrozen.tres) is shared by [Rimebind](../../data/abilities/AB_Rimebind.tres), [Level Push Frost](../../data/abilities/AB_LevelPushFrost.tres) and the [spellbook](../../game/abilities/shared/spellbook.gd). Preserve IDs and test all three callers.

Follow [the spell migration checks](../verification.md#cast-definitions), [Rimebind](../cast-authoring.md#rimebind) for the owners and [audio](../creative/audio-direction.md) for the five generated sounds. Compare the three entry points above and run [the ice checks](../verification.md#rimebind) after moves, including a clean import to catch stale paths masked by the UID cache.

Change [paired motion sources](../../lab/hand_library/twin_push/) and the [Atelier exporter](../../tools/hand_axes/export_game.py) alongside their destinations. Keep local saves, credentials, private notes, editor caches and proof renders outside the inventory. The scanner includes the proof folder’s `.gdignore` marker.

## Extraction backlog

These design candidates are still mixed with scene or script logic. The list records decisions for later review. R0 through R3 leave their values and behavior intact.

| Review first | Present owner | Proposed boundary |
| --- | --- | --- |
| Projectile damage, speed and range | [Left](../../data/delivery/projectiles/PRJ_Rimebind_L.tres) and [right](../../data/delivery/projectiles/PRJ_Rimebind_R.tres) | Share delivery defaults. Keep per-wrist visuals and intentional overrides. |
| Charge thresholds and response | [Spellbook](../../game/abilities/shared/spellbook.gd) and [calculator](../../framework/combat/damage/damage_calculator.gd) | Put tuning on a profile. Preserve rounding and live beam ticks. |
| Impact sound, wall marks, death | [Spellbook](../../game/abilities/shared/spellbook.gd) | Move payload exceptions into contact profiles in 2B.3. Preserve existing shatter rules until creature reactions are defined. |
| Interrupt threshold, pursuit and attacks | [Enemy](../../game/characters/enemies/shared/enemy.gd) and [Cantor](../../game/characters/enemies/cantor/SCN_Cantor.tscn) | Review the 2 damage interruption threshold, HP, distance and attack profiles. Keep contact timing on animation markers. |
| Movement and HP | [Witch](../../game/characters/witch/witch.gd) | Player movement profile and base stats. Retain player preference storage. |
| Wearables and presentation | [Glove names](../../game/characters/witch/atelier/atelier.gd) and [tuning store](../../framework/core/tuning_store.gd) | Separate item identity, generated art and per-model fits. Preserve editor autosave and exported settings. |
| Rooms and spawns | [Plan](../../framework/world/dungeon_plan.gd) and [dungeon](../../game/environments/catacombs/dungeon.gd) | Expose encounter composition and layout knobs. Preserve seed consumption order. |
