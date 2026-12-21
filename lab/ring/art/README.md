# Hand Atelier metalwork

The [Atelier](../../../tools/hand_axes/README.md) previews 40 base rings and 40 base cuffs plus 40 legendary rings and 25 legendary cuffs. Both hands use the same inventory. Every piece retains its own stable ID. A base points to itself through `baseId`. Each legendary points to a base with the same band construction and carries a fixed finish and its own setting. Levels 1–100 describe the suggested progression in the preview.

## Source paintings

All seven ImageGen sheets are 1254 × 1254 RGBA. Count cells left to right, then top to bottom. The `head` index belongs to the piece family. The images contain settings only. The band, shadow, hand and sleeve remain separate.

| Indices | [Rings](rings.png) | [Cuffs](cuffs.png) |
| --- | --- | --- |
| 0–2 | rime, ivy, blooddrop | wolf, obsidian, bat |
| 3–5 | citrine, scarab, moonstone | serpent, cathedral, silkmoth |
| 6–8 | beholder, skull, ravenwing | reliquary, eclipse, dragons |

| Indices | [Additional rings](ringmore.png) | [Additional cuffs](cuffmore.png) |
| --- | --- | --- |
| 9–12 | hematite, amber, quartz, bloodstone | lock, boneclasp, cross, gaze |
| 13–16 | crown, seal, garnet, jade | jaw, gate, feathers, wings |
| 17–20 | mask, ransom, rift, saint | fingerbone, snakebite, mourner, gargoyle |
| 21–24 | blackwidow, cagedflame, corvid, redglass | censer, spiderqueen, blackheart, lantern |

| Indices | [Ring legend sheets](ring-legends.json) | [Cuff legend sheet](cuff-legends.json) |
| --- | --- | --- |
| 25–39 | [A](ringLegendA.png), skip cell 4 | [A](cuffLegendA.png), skip cell 4 |
| 40–54 | [B](ringLegendB.png), skip cell 6 | — |

The [ring](../../../tools/hand_axes/ring-legends.js) and [cuff](../../../tools/hand_axes/cuff-legends.js) lists map each setting to its parent profile. The skipped cell numbers start at zero. Append heads in sheet order after all images decode. Keep indices 0–24 intact. The browser's **New** filter groups this release with [the ten new robes](../../robes/wide/README.md).

[settings.js](../../../tools/hand_axes/settings.js) follows the measured gutters, then trims the transparent border at alpha 40. An even 4 × 4 split cuts through the lock plate. When replacing a painting, remeasure the gutters before changing any fit. Keep the pointed tips and inspect all four edges for fragments of neighboring settings.

For a new sheet, ask for a front elevation of individual gothic metal ornaments, true transparent background, generous empty gutters, one isolated piece per cell, consistent scale and upright axis. Use dark ink undercuts, chipped gouache facets, restrained edge highlights and a clear silhouette at the size of a finger. Leave bands, hands, labels, glow and cast shadows out of the art. Preserve the final prompt with each new source.

## Construction and checks

[metalwork.js](../../../tools/hand_axes/metalwork.js) defines the inventory, material ramps and profiles. A `head` of −1 selects band work alone. `half` measures half the band width and `span` limits the ornament’s width and height in local finger or wrist radii. The Citrine and Eclipse designs reuse just the central stone inside a new bezel. The original `domani`, `vesper`, `band` and `cuff` keep their dedicated renderer in [gear.js](../../../tools/hand_axes/gear.js).

Use the [fitting guide](../README.md) for placement. Check Rest and Clasp first on both hands, then Push, Channel and palm views. Inspect the middle finger behind the index and check the thumb independently. The face follows the projected tangent. When the setting rotates behind the finger, only the band remains. Verify both bare wrists and sleeves at play size with Retro off and on. A catalog preview does not approve any pose or change Godot's fittings.
