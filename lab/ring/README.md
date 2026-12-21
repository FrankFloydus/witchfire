# Hand fitting lab

> Archived study at `0d917c1`. For current gameplay open [Play](../../game/environments/catacombs/LVL_Main.tscn) with F5. The instructions below document the old study.

## Review the Bare paintings

Open [Hand Atelier](../../tools/hand_axes/README.md) and compare the two hands in **Drawings → Gear**. Each of the [15 paintings](../hand_library/painted_rig/README.md) supplies a mint left and a mirrored violet right. The [120 anchors](../../tools/hand_axes/pose-fits.json) cover index, middle, thumb and cuff on all 30 drawings, including hidden pieces. The two sides can be adjusted independently.

Start with Domani to judge roll. Press **G** to toggle jewelry, **R** to compare robes and **5** for sleeve placement. Check the fit in motion on both wrists in Game and step through the relevant Flipbook clips. Each [Undertow track](../hand_library/README.md#undertow-revision) reuses the same Turn Palm fits during Hold and on return. Inspect the middle finger, band contact, moving hem and cuff alignment. The current paintings and fits await review.

Export the JSON before changing browser origins or baking the [playable Atelier](../../docs/hand-atelier.md#editing). The [migration](../../tools/hand_axes/reviews.js) keeps compatible notes and equipment edits and clears earlier votes on replaced paintings and motion. [Finger traces](../../tools/hand_axes/pose-source.js) move from the previous axes to the new ones. Fit offsets `dx` and `dy` retain their native pixel values. Recheck adjusted designs on the new hand before baking. The Godot lab sockets below remain separate.

## Godot trials with fixed violet sleeves

Open [Wardrobe](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/ring/wardrobe_trial.tscn) with **F6** to try all eight pieces on the clean gameplay hands. Use **I** to see the base and check that the cloth stays in place. The main game's four paintings keep their violet sleeves and stay free of ink. The original cuff and its relief are sampled only at the wrist. The A6 study remains separate.

Originals and the Idle → Clasp test remain separate from the active page. Originals showed the seven pieces painted in Idle. The eighth slot, the right index, is a fitting trial. All new placements remain provisional.

## Trace the finger axes

The owner rejected every placement in the mixed preview. Keep its temporary values out of the calibration resources. The [archive checks](../../docs/verification.md#annotating-hands) cover the standalone tracing kit from five unequipped sheets. In that historical tool, Index, Middle and Thumb used a line from the base knuckle to the next joint. Occluded marked a hidden segment. Keep the owner's exported JSON private.

Each `axes` entry in `HandAxes.json` holds `from` and `to` in continuous native pixels from the top left of the **full cell**, or `occluded` or null for a pending annotation. For a marked 3× PNG convert a point with `cell = crop.xy + pixel / scale`. The browser already performs that mapping. Add `rect.xy` once for atlas coordinates. For the 11 shared right-hand drawings reflect X with `rect.width - x` to get the left view. Rest, Clasp, Push and Channel have two independent drawings each. Check the source hash before reusing a trace.

Use these archived segments only on the matching original cells. They give projected direction. Check depth, roll, band contact and finger overlap separately.

## Existing trials

Press **F6** in any of these scenes.

| Scene | Controls and scope |
| --- | --- |
| [Ring Atelier](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/ring/bench/bench.tscn) | Fit all six fingers. Drag to move, use the 3D model to turn the ring, or draw the long axis of the stone. |
| [Wardrobe](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/ring/wardrobe_trial.tscn) | **1–4** left, **5–8** right. In each group the order is index, middle, thumb, cuff. **I** clears or restores the set. Edit [left](slots/left.tres) and [right](slots/right.tres) to swap designs. |
| [Finger guide](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/ring/guide.tscn) | Left middle finger. **1** Vesper, **2** Domani, **3** band. **G** shows the local bone, band and projected seat. |
| [Vesper](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/ring/vesper_trial.tscn), [Domani](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/ring/domani_trial.tscn) or [silver band](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/ring/band_trial.tscn) | Equip with **I**. Test a new silhouette, cut stone or shank alone. |
| [Mark book](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/ring/marks.tscn) | 81 glyphs. Inspect a candidate before painting it. |
| [A6](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/ring/a6.tscn) | [Left-hand study](../../docs/images/a6.png) under a fixed light, with close-ups. The artist's usable master is the bottom-left Push region in [the ink sheet](art/ink-a6.md). |

Use the [fitting recipe](../../plugins/witchfire-art-director/skills/wf-art-director/references/wearables.md) to add a model. Compare [the guide](../../docs/images/fitting.png), [one stone on six fingers](../../docs/images/kit-match.png), [left attack](../../docs/images/kit-left.png) and [Channel](../../docs/images/kit-channel.png). Run the [rendered checks](../../docs/verification.md) after changing a fit.

## Fitting in the atelier

Open the [workbench](../../docs/images/ring-bench.png) and choose a hand, a finger and a pose. Start with Domani for its clear long axis. Switch to Vesper to see which way the skull faces, or Band to check how the metal wraps. The four images stay at the same light level. Full set includes the other two pieces on that hand. Choosing a design here only changes the preview.

1. Drag on the large painting to slide the band. Scroll to zoom. Guides shows the axis, band edges and projected ornament centre.
2. Drag sideways on the 3D finger to roll the setting around the bone. Drag up or down to change the tilt in depth. Right-drag on the drawing does both. The 3D view stays centred on the band and scales to the finger.
3. Pick **Trace axis** or hold **Shift** and draw across the length of the stone where it should sit. Mark its two ends in either order. The midpoint sets the centre on the painted hand. The length of the stroke leaves the size unchanged. For a plain band, draw along the finger through the middle of the visible band. Adjust Band radius if needed. Press **Esc** to cancel a trace.
4. Hold **Space** to compare the original sheet. The original switches fingers in Channel. Keep the equipped piece on the same anatomical finger even when the index overlaps it.
5. Check every pose independently. **Ctrl+Z** and **Ctrl+Y** undo and redo across poses. **Reset pose** restores the fit from when the scene opened. **Save fits** or **Ctrl+S** writes changed lab sockets. Other designs inherit the same calibration. The atelier keeps copies of the previous files in `user://ring_backups/` for every save. If a file changed on disk, reopen the atelier before editing it. Launch Wardrobe again to inspect the result during casts.

## Original emerald

For active encounters use [Painted casts](../painted_casts/README.md). K switches between the single left middle emerald and the corrected full set. E toggles the single emerald. Keep the silver index band and both stones in their Rest slots throughout the full cast. Leave the entire middle patch intact when equipped in Rest, Clasp and Push. Check the thin band behind the index in Channel.

Open `ring_trial.tscn` with F6. Use **Equip emerald** or **I** to put on or remove the left middle finger ring. Cast with the right mouse button and hold both buttons to see it during the shared charge. Enemies stay idle by default for inspection. Disable **Practice** on the root of `fitting.tscn` to restore encounters.

The trial inherits `res://game/environments/catacombs/LVL_Main.tscn`. Its local hand materials use `hand.gdshader` and `middle.gdshaderinc` to switch just the jewellery regions before normal lighting and retro grading. Rest, clasp and push reveal the artist's original emerald and band at the exact painted UVs. In the cupped pose the original drawing places a gem on the nearer index finger. The trial keeps that finger clear and shows a partial band behind it, on the middle finger. Both cuffs stay on. The illustration has no inventory or pickup dependency.

The separate shader in this folder follows the base hand shader. Keep the two in sync if the main project changes its pose numbers or light calculations. The source hands remain in `res://game/characters/witch/hands/art/`. To add a ring of a different shape, assign its drawing to a calibrated finger slot and test occlusion in each pose. Breathing, walking and the in-between wrist transforms already move the ornament with the hand.

## Captures

Open `res://proof/ring-compare.png` after running `res://tests/ring.gd` at 1280 × 720 with the Forward+ renderer. Each column holds one animation pose. From top to bottom the rows show the original drawing, the hands with bare fingers and the equipped emerald. Only the diagnostic script exposes the original row.

## Art sources

Built-in ImageGen produced the two bare-finger variations below, using the corresponding original sheets from the project. The relief data in `art/hands-relief.png` and `art/channel-relief.png` follows the same relief workflow as the original prototype. The equipped emerald is sampled from the original artwork.

### art/hands.png

Precise object removal for a production fantasy game sprite. Edit ONLY the rings and jewelry located on individual fingers and thumbs, replacing every bit of these finger rings and finger jewels with continuous natural knuckle skin in the exact existing painterly ink style and lavender skin tone. Bare fingers and bare thumbs on ALL hands. KEEP the large elaborate silver jeweled WRIST CUFF bracelets and purple fabric sleeves EXACTLY untouched. Preserve all moon star tattoos, painted fingernails, joints, anatomy and rim lighting. Keep EXACTLY the original sheet arrangement, all original poses, position, relative sizes, framing and spacing. Portrait 2:3 transparent atlas containing 3 stacked rows, a left and right hand per row, SIX hands total. First row relaxed, second clawed, bottom open spread. Exactly the same rows and alignment, no cropping or rescaling the hands. Transparent background, no drop shadows or glow, no text. Do not modify the wrists, do not add items, remove ALL finger jewelry.

### art/channel.png

Precise object removal for a production fantasy game sprite. Edit ONLY the rings and jewelry located on individual fingers and thumbs, replacing every bit of these finger rings and finger jewels with continuous natural knuckle skin in the exact existing painterly ink style and lavender skin tone. Bare fingers and bare thumbs on ALL hands. KEEP the large elaborate silver jeweled WRIST CUFF bracelets and purple fabric sleeves EXACTLY untouched. Preserve all moon star tattoos, painted fingernails, joints, anatomy and rim lighting. Keep EXACTLY the original sheet arrangement, all original poses, position, relative sizes, framing and spacing. Widescreen transparent atlas containing exactly two cupped hands, wide open space between them. Preserve the 5 fingers of each. Transparent background, no drop shadows or glow, no text. Do not modify the wrists, do not add items, remove ALL finger jewelry.
