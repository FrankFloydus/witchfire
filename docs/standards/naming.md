# Naming and placement

## First file

Run from the Godot root. Search before creation. Edit an existing asset in place until its migration. `where` prints a destination without creating a file. Use the path of any existing match. `refs` lists direct users and dependencies before a move.

```sh
python -B tools/wf.py lookup Rimebind
python -B tools/wf.py refs data/abilities/AB_Rimebind.tres
python -B tools/wf.py where AB FrostNova
python -B tools/wf.py where HFX Rimebind
python -B tools/wf.py where TEX Warden_Armor_BC characters/enemies/warden/textures png
python -B tools/wf.py where GD cast_resolver framework/combat
python -B tools/wf.py naming
```

`where PREFIX Subject [owner] [extension]` uses the first registered extension by default. Omit the underscore after the prefix. For data the folder is automatic. For art, pass the owner relative to `game/`. For scripts, `GD` selects a snake_case name and takes a full project-relative folder. [All prefixes and destinations](../generated/naming.md) come from [one policy](../../tools/standards/naming.json).

## Ownership

| Intent | Destination or example |
| --- | --- |
| Reusable rules and resource classes | `framework/combat/damage/damage_calculator.gd`. Domains are core, abilities, combat, delivery, characters, items, presentation and world. Inject content through resources. |
| Designer values | `data/abilities/AB_FrostNova.tres` or `data/combat/statuses/STS_Frozen.tres`. Use an inline subresource for private values and a reference for shared definitions. |
| One character | `game/characters/witch/` or `game/characters/enemies/warden/`. Keep scene, animation, textures, materials, audio and bespoke visuals together. |
| Spell art | [Right impact](../../game/abilities/rimebind/impact/VFX_Rimebind_Impact_R.tscn). Reusable ice goes under `game/abilities/shared/frozen/`. |
| Wearable | `game/equipment/robes/blood_reliquary/` for visuals and local scripts. `LEG Robe_BloodReliquary` routes to `data/items/legendaries/robes/`. `ITM Ring_Iron` routes to `data/items/bases/rings/`. Keep item level and rolled rarity out of the filename. |
| Room, UI, common asset | `game/environments/catacombs/`, `game/ui/hud/` or the nearest shared folder. Reserve `game/shared/` for cross-domain reuse. |
| Other work | Editor addons in `addons/`, isolated trials in `lab/`, fixtures in `tests/`, pipeline in `tools/`, English guides in `docs/` and local output in ignored `proof/`. Check [existing lab dependencies](inventory.md) before retiring any trial. |

Keep the shared spell library in [CAT_Play](../../data/catalogs/CAT_Play.tres). Use `HFX` for hand effect profiles. A gradient texture belongs with the visual that uses it. [Gesture resources](../../data/gestures/phases/) reference [baked tracks](../../game/abilities/shared/twin_push/) generated from the [motion sources](../../lab/hand_library/README.md#training-gesture-trials).

## Syntax

- English. Use lowercase `snake_case` for folders, GDScript filenames, methods, signals, variables and persistent IDs. Use `PascalCase` for nodes and classes, `SCREAMING_SNAKE_CASE` for constants. Preserve stable IDs and UIDs on rename. Rimebind retains ID `rime`.
- Assets follow `PREFIX_Subject[_Descriptor][_Variant][_L|_R][_01][_Map].ext`. Use PascalCase words, uppercase registered prefixes and lowercase extensions. Write `TEX_Icon_Rimebind.png`, `SFX_Warden_Attack_01.wav` and `TEX_Witch_Idle_L_02_BC.png`. Keep texture images under TEX, including icons. Use at least two digits for numeric variants. Avoid spaces, punctuation, revision labels and disposable names. Git keeps history.
- Texture maps use BC for base color, N normal, R roughness, M metallic, AO occlusion, E emission, H height and ORM packed occlusion, roughness and metallic. Mask, Opacity, Noise and Flow are descriptive alternatives. A final R on TEX can mean right or roughness. Use a descriptive part such as `Idle` or `Armor` for context.
- Full production filenames must be unique ignoring case. Include the subject even in a dedicated folder. Respect exact reference case on Windows. Keep Godot companions next to their source. Keep model buffers with their glTF.

## Enforcement and migration

The gate checks new production paths, names, registered types and extensions, owner roots, duplicate filenames, folder case, orphan sidecars, GDScript class names, explicit resource IDs in data and ability title/ID conflicts. It checks direct literal Godot resource paths even in grandfathered files. Dynamic references, intent, semantic ownership, node and member names, exact texture meaning and generated outputs require review. [R0](inventory.md) lists the manual checks.

The [checkpoint list](../../tools/standards/legacy_paths.txt) pins exact paths from `21a601f`. Never add an exception to fit new work. During an authorized move, prefix the retired line with `-`, keep the rest identical and update references, exporters and guides. Check affected scenes and tests. Preserve importer products, script UIDs and stored tuning. A case-only rename needs a distinct temporary path on Windows.

For a new category update the policy, tests and this guide in the same change. Run `python -B tools/wf.py sync` to regenerate the table. [The coordinator](../automation.md#guide-review) records the affected reviews and runs `finish`.

## Rollout

| Phase | Status | Exit |
| --- | --- | --- |
| R0 | Complete | [Inventory](inventory.md) lists references, outputs and manual review areas against the pre-migration checkpoint. |
| R1 | Complete | Agents query paths before creation. Checks run locally and in CI. |
| R2 | Complete | [Rimebind and Frozen](../cast-authoring.md#rimebind) moved with their scenes, scripts, shaders and audio. Run the [migration test](../verification.md#rimebind) after path changes. |
| R3 | Complete | [Spells](../cast-authoring.md) and remaining production domains moved. Play and Training have no static dependencies under lab. See [migration checks](../verification.md#project-structure). |
| R4 | Planned | Extract confirmed designer controls without changing balance. |
| R5 | Planned | Verify references, generated data, catalogs, exports and gameplay against the checkpoint. |
| R6 | Planned | Retire obsolete routes, migration exceptions and old documentation after consumer checks. |

## R3 ownership map

| Domain | Edit here |
| --- | --- |
| 3.1 · Abilities | [Data](../../data/abilities/), [reusable rules](../../framework/abilities/) and [spell art](../../game/abilities/) |
| 3.2 · Effects | [Shared spell visuals](../../game/abilities/shared/) and [death effects](../../game/characters/enemies/shared/death/). Grasp and Sustained own the effects used by their studies. |
| 3.3 · Audio | [Shared sounds](../../game/shared/audio/) or the owning ability's folder. Keep [rebuild scripts](../creative/audio-direction.md) with their output recipes. |
| 3.4 · Enemies | [Warden, Cantor and shared behavior](../../game/characters/enemies/) |
| 3.5 · Witch | [Player](../../game/characters/witch/) and [cast camera](../../game/characters/witch/camera/) |
| 3.6 · Hands and equipment | [Atelier](../hand-atelier.md), [gloves](../gloves.md) and [earlier rig](../legacy-hands.md). Regenerate atlas pages with the exporter. |
| 3.7 · Interface | [HUD](../interface.md), [crosshairs](../../game/ui/sights/) and [display](../../game/ui/display/) |
| 3.8 · World | [Catacombs](../../game/environments/catacombs/), [practice assets](../../game/environments/training_ground/) and [layout rules](../../framework/world/) |
| 3.9 · Entry points and settings | [Play and Training](../architecture.md), [settings](../../data/tuning/) and [storage](../../framework/core/tuning_store.gd) |
