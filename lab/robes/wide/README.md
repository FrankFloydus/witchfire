# Hand Atelier robes

Open [Rest Left in Gear](http://127.0.0.1:8731/?robe=ragged#gear/rest-left). Choose **5 · Robe** and **Collection**. Search by name, ID, base design or level. **R** cycles the wardrobe, including bare arms. **G** lets you inspect the wrist without jewelry. **V** switches Retro on and off.

## Color and fit

The [catalog](../../../tools/hand_axes/vestments.js) contains 124 dyeable bases and 30 legendary paintings with fixed palettes. Levels 1–100 are suggestions for comparing designs in the Atelier. A legendary entry names a base through `baseId` and uses its own artwork.

- **Painted** shades the folds, pigment and worn highlights separately. **Multiply** darkens the pigment directly. **Original** shows the source colors, including undyed gray on neutral paintings.
- Each base stores its own color. Older shared colors remain the fallback. **Default colors** restores the selected model’s original palette. Neutral bases default to violet.
- To correct a single wrist, drag the sleeve in **This pose**. **All poses** adjusts a model across both hands. The sleeve uses the bare wrist axis so moving the metal cuff leaves the cloth in place. Check the fit with the bracelet both shown and hidden.
- [Roll](../../../tools/hand_axes/sleeve-roll.js) projects the front painting across the width of the forearm before applying the colored outer rim. It keeps the alpha mask still. The center retains at least 82% of its local width at full roll. Apply the same projection to the jaw, sockets and pupils. Width and Length act on the rolled result about the wrist in local sleeve coordinates. Positive angles travel toward the thumb on each hand. Each scope allows ±45° with a combined cap of ±60°. For an unseen back panel, supply new art. Keep **Angle** for the direction of the whole sleeve on screen.

## Paintings and registration

| Source | Catalog entries | Registration |
| --- | --- | --- |
| [Original Rest tiles](../art/) | Ragged Violet and Crimson Vespers | [sleeves.js](../../../tools/hand_axes/sleeves.js) isolates the stitching in each 320 × 290 tile. |
| Individual 1254 × 1254 paintings in this folder | Five bases | [wide-cloth.js](../../../tools/hand_axes/wide-cloth.js) stores the wrist center, radius and axial scale of each painting. |
| [Thirteen base sheets](sheets/) | `vest1`–`vest117` | Each family contributes nine paintings in reading order. |
| [Legend A](sheets/legendA.png), [Legend B](sheets/legendB.png), [Legend C](sheets/legendC.png) | `vest118`–`vest125`, Ossuary and Orrery | Use all four paintings on A and B, then the upper pair on C. Keep their painted colors. |
| [Legend D](sheets/legendD.png), [Legend E](sheets/legendE.png), [Legend F](sheets/legendF.png) | `vest126`–`vest135` | Read D and E in full, then the upper pair on F. Use a 41 px wrist radius in the 418 px reference frame. See the [expansion briefs](sheets/legends-expansion.json). |
| [Legend G](sheets/legendG.png), [Legend H](sheets/legendH.png), [Legend I](sheets/legendI.png) | `vest136`–`vest145` | Read G and H in full and the top row of I. [Source record](sheets/legends-gothic.json). |

Search **gothic** in Collection for this set. [Motion notes](../../../docs/robe-effects.md) describe all 30 sleeves. For the 28 shared-loop designs, [the overlay](../../../tools/hand_axes/cloth-motion.js) uses the padded sleeve before roll. Project the entire overlay through the inverse profile when roll changes. A single tangent can pull an eye or flame outside a narrow fold. Check both wrists without cuffs in Idle and Ward.

Keep sheet order stable when adding designs. Existing review data refers to these IDs. The sheet reader finds the transparent gutters and centers the wrist in a 418 × 418 tile for bases or 627 × 627 for legendary designs. Each family has a measured radius in the 418 px reference frame. The adder's projecting horn needs a separate center. Inspect Mail on a dark background with the bracelet hidden to catch any pale backing between the chain links. Consult the [generation record](sheets/prompts.json), [alternate cuts](sheets/cuts.json) and [legendary briefs](sheets/legends.json) before commissioning another sheet.

[The finishing pass](../../../tools/hand_axes/sleeve-finish.js) extends the lower folds and lights the outer fibers green on the left and violet on the right. Mirror only the cloth, then place the bracelet over it. The renderer keeps four finished wide sleeves in memory. Use `gear.thumbnail(id)` for the gallery and `gear.cloth(pose, id, true)` for placement and padded dimensions without allocating a sleeve.

## Ossuary

The [Ossuary motion](../../../tools/hand_axes/ossuary.js) uses the unrolled top left cell of [legendC](sheets/legendC.png) in its padded 707 × 927 frame. Measure the two orbits on each rib independently. Only the skull at the wrist has a lower jaw. Its teeth travel together from the original painting. The five smaller skulls rest directly on the ribs and only catch light. Keep the wave off the skin and inside the carved bone.

Fit the effect with the same wrist matrix and surface roll as the robe. Project both orbits and sample the slope toward the jaw for each local transform. Check the [Ward drawing](http://127.0.0.1:8731/?robe=ossuary#gear/ward_seal-left) with and without jewelry. A cuff above the robe may obscure the large skull. Preserve the owner's order for the pair.

## Verification

Build a private preview from the project root and run the [sleeve check](../../../tests/atelier_hem.py).

```sh
node tools/hand_axes/atelier.mjs --preview
python -B tests/atelier_hem.py --preview
```

The check compares thumbnails before and after a dye change, validates exported transforms against the rendered poses and checks both wrist openings, colored edges and lower hems throughout playback. It uses the larger **Wrists** view at default fit. The [full Atelier test](../../../tests/hand_atelier.py) also checks for exposed forearms below the cuff on every wide cut. Check manual edits in **16:9** as well. Compare Rest, raised Invocation, Ward withdrawal and a closed fist with Retro off and on. Record any overlap or exposed arm on the affected design and pose in **Export JSON**.
