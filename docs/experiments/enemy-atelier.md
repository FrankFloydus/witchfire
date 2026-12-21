# Enemy Atelier — modular painted enemies

**Status — concept for a future prototype.** The idea is to paint one unarmored humanoid through a complete set of poses, then dress that same actor in interchangeable gear. The test is whether ten variants in one dungeon room look individually painted while moving. The current Warden and Cantor remain unchanged.

## First experiment

Start with one body, one melee moveset and eight unique drawings. The [Warden](../../game/characters/enemies/warden/SCN_Warden.tscn) and [Cantor](../../game/characters/enemies/cantor/SCN_Cantor.tscn) already use 4 × 2 sprite sheets on camera-facing Sprite3D nodes. The Warden is a useful timing reference. Its [walk](../../game/characters/enemies/warden/AN_Warden_Walk.tres) uses cells 0–3, [idle](../../game/characters/enemies/warden/AN_Warden_Idle.tres) uses 4, [attack](../../game/characters/enemies/warden/AN_Warden_Attack.tres) reuses 4 → 5 → 6 → 5 → 4, and [hurt](../../game/characters/enemies/warden/AN_Warden_Hurt.tres) uses 7. Fit each drawing once, wherever it appears in the timeline.

1. Paint the eight body drawings in the game's dark fantasy style. Keep scale, lighting and anatomy consistent. Start by testing the raised weapon and contact poses, where overlaps are hardest.
2. Try three heads, three helmets, three chest pieces, three compatible weapons, two shields, two shoulder sets and one corruption effect. These counts define a small trial and can change.
3. Assemble ten intentional outfits. Review them side by side, step through the attack, then spawn them together in an isolated Godot scene at normal combat distance.
4. Check silhouettes, hand contact with weapon grips, moving seams and light response with Retro on and off. Ask the owner to judge whether each role reads quickly and the gear belongs to the figure before expanding the catalog.

## How to fit the gear

Reuse the [Hand Atelier](../../tools/hand_axes/README.md) workflow. Offer a drawing grid, full-screen view, flipbook, in-game preview, individual gear controls and JSON review export. Keep the master painting editable and store placements separately by body family, drawing, slot and model.

Mark each drawing with a simple 2D skeleton. Use head, neck, chest and pelvis anchors, plus shoulder, elbow, wrist, hip, knee and foot on each side. Record local axes, width, tilt, roll, depth order and masks where body parts overlap. Propagate a fit through compatible poses. Protect manual corrections, preview the batch and provide Undo. Allow per-pose and per-combination layering exceptions.

For a sword swing, draw the cape behind the body. Let the forearm cross the breastplate, keep the gauntlet over the grip and rotate the blade around the wrist. Split a piece into front and back layers where a single depth order fails. Paint extra views for newly exposed armor surfaces, long robes and swinging cloth. Use separate motion families for a spear thrust, a bow draw and a spell cast. Preserve gameplay timing through the existing **Contact** and **Release** markers.

## Variants with an identity

Choose compatible pieces by faction, role and rarity. Reserve distinct silhouettes for special enemies. A few possible combinations follow.

| Variant | Recognition cues |
| --- | --- |
| Forsaken Militia | Torn tunic, bare head, rusted sword |
| Penitent | Hood, chains, iron mace |
| Gravekeeper | Iron mask, leather apron, lantern |
| Choir Knight | Gothic helm, blackened plate, greatsword |
| Blood Deacon | Crimson vestments, gold mask, grimoire |
| Ashen Templar | Burnt cuirass, bone pauldrons, glowing eyes |
| The Bell Bearer | Ritual bell on the back, candles, chains and hammer |

Later families could include emaciated, brute, skeletal, caster, hunched and spectral bodies. Give each its own proportions and movement library. Share gear where it fits. Additional slots could cover faces, sleeves, bracers, belts, legs, back pieces and magical effects.

## Godot integration to evaluate

Keep an editable scene per body family and a resource per variant. Export separate body and gear atlases with matching relief data for the [enemy lighting shader](../../game/characters/enemies/shared/SHD_Enemy_Painting.gdshader). Drive all layers from one animation clock. Compare live composition with caching only the outfits selected for a dungeon. Measure draw calls, frame time, texture memory and first-spawn cost. Eyes, flames and animated runes can stay independent.

**Possible loot connection.** A recognizable legendary bracelet could telegraph an enemy ability or resistance and enter that enemy's drop pool. The enemy sprite and first-person wrist could share an item ID with separate painted views. Drop rules, balance and the rendering strategy remain open.
