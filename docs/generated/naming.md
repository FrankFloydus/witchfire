# Production prefixes

Generated from [the rules](../../tools/standards/naming.json) by `python -B tools/wf.py sync`. See [placement and examples](../standards/naming.md).

| Prefix | Purpose | Extensions | Folder |
| --- | --- | --- | --- |
| `AMB_` | Ambience | wav, ogg, mp3 | `game/<owner>` |
| `AN_` | Animation | tres, res | `game/<owner>` |
| `ANL_` | Animation library | tres, res | `game/<owner>` |
| `ATL_` | Atlas resource | tres, res | `game/<owner>` |
| `BAKE_` | Generated presentation data | json, res, tres | `game/<owner>` |
| `ENV_` | Environment | tres, res | `game/<owner>` |
| `FNT_` | Font | ttf, otf, woff, woff2, tres | `game/<owner>` |
| `LVL_` | Playable level | tscn, scn | `game/environments/<owner>` |
| `MAT_` | Material | tres, res | `game/<owner>` |
| `MDL_` | Imported model | glb, gltf, blend, obj, fbx | `game/<owner>` |
| `MSH_` | Mesh | tres, res | `game/<owner>` |
| `MUS_` | Music | wav, ogg, mp3 | `game/<owner>` |
| `RM_` | Modular room | tscn, scn | `game/environments/<owner>` |
| `SCN_` | Scene | tscn, scn | `game/<owner>` |
| `SFX_` | Sound effect | wav, ogg, mp3 | `game/<owner>` |
| `SHD_` | Shader or include | gdshader, gdshaderinc | `game/<owner>` |
| `SPR_` | Sprite frames | tres, res | `game/<owner>` |
| `TEX_` | Texture, gradient or icon | png, webp, jpg, jpeg, svg, tga, exr, hdr, dds, bmp, ktx, tres | `game/<owner>` |
| `UI_` | Interface scene or theme | tscn, scn, tres | `game/ui/<owner>` |
| `VFX_` | Visual effect scene | tscn, scn | `game/<owner>` |
| `VO_` | Voice | wav, ogg, mp3 | `game/<owner>` |
| `AB_` | Ability | tres | `data/abilities` |
| `AFX_` | Affix | tres | `data/items/affixes` |
| `AI_` | AI profile | tres | `data/characters/enemies/ai_profiles` |
| `AOE_` | Area profile | tres | `data/delivery/areas` |
| `ATK_` | Attack | tres | `data/characters/attacks` |
| `AUD_` | Audio profile | tres | `data/presentation/audio` |
| `BM_` | Beam profile | tres | `data/delivery/beams` |
| `BOSS_` | Boss | tres | `data/characters/enemies/bosses` |
| `CAM_` | Camera profile | tres | `data/presentation/camera` |
| `CAT_` | Catalog | tres | `data/catalogs` |
| `CFG_` | Configuration | tres, json | `data/rules` |
| `CHR_` | Character | tres | `data/characters/player` |
| `CRV_` | Curve | tres | `data/curves` |
| `DEC_` | Decal profile | tres | `data/presentation/decals` |
| `DMG_` | Damage profile | tres | `data/combat/damage` |
| `DTH_` | Death profile | tres | `data/characters/deaths` |
| `EFF_` | Gameplay effect | tres | `data/combat/effects` |
| `ENM_` | Enemy | tres | `data/characters/enemies` |
| `GEN_` | Generation profile | tres | `data/encounters/generation` |
| `GST_` | Gesture | tres | `data/gestures` |
| `HFX_` | Hand effect profile | tres | `data/presentation/hand_effects` |
| `IMP_` | Impact profile | tres | `data/presentation/impacts` |
| `IMPL_` | Implicit | tres | `data/items/implicits` |
| `ITM_` | Item or equipment base | tres | `data/items/bases[/<slot>]` |
| `LEG_` | Legendary item | tres | `data/items/legendaries/<slot>` |
| `LOOT_` | Loot table | tres | `data/items/loot_tables` |
| `MOV_` | Movement | tres | `data/characters/movement` |
| `PAL_` | Palette | tres | `data/presentation/palettes` |
| `PAS_` | Passive | tres | `data/progression/passives` |
| `PHS_` | Gesture phase | tres | `data/gestures/phases` |
| `PRJ_` | Projectile profile | tres | `data/delivery/projectiles` |
| `SCH_` | School | tres | `data/progression/schools` |
| `SPW_` | Spawn table | tres | `data/encounters/spawn_tables` |
| `STS_` | Status | tres | `data/combat/statuses` |
| `TUN_` | Tuning defaults | json, tres | `data/tuning` |
