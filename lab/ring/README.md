# Hand fitting lab

Press **F6** in any of these scenes.

| Scene | Controls and scope |
| --- | --- |
| [Wardrobe](wardrobe_trial.tscn) | **1–4** left, **5–8** right. In each group the order is index, middle, thumb, cuff. **I** clears or restores the set. Edit [left](slots/left.tres) and [right](slots/right.tres) to swap designs. |
| [Finger guide](guide.tscn) | Left middle finger. **1** Vesper, **2** Domani, **3** band. **G** shows the local bone, band and projected seat. |
| [Vesper](vesper_trial.tscn), [Domani](domani_trial.tscn) or [silver band](band_trial.tscn) | Equip with **I**. Test a new silhouette, cut stone or shank alone. |
| [Mark book](marks.tscn) | 81 glyphs. Inspect a candidate before painting it. |
| [A6](a6.tscn) | [Left-hand study](../../docs/images/a6.png) under a fixed light, with close-ups. The artist's usable master is the bottom-left Push region in [the ink sheet](art/ink-a6.md). |

Use the [fitting recipe](../../plugins/witchfire-art-director/skills/wf-art-director/references/wearables.md) to add a model. Compare [the guide](../../docs/images/fitting.png), [one stone on six fingers](../../docs/images/kit-match.png), [left attack](../../docs/images/kit-left.png) and [Channel](../../docs/images/kit-channel.png). Run the [rendered checks](../../docs/verification.md) after changing a fit.

## Original emerald

Open `ring_trial.tscn` with F6. Use **Equip emerald** or **I** to put on or remove the left middle finger ring. Cast with the right mouse button and hold both buttons to see it during the shared charge. Enemies stay idle by default for inspection. Disable **Practice** on the root of `fitting.tscn` to restore encounters.

The trial inherits `res://game/main.tscn`. Its local hand materials use `hand.gdshader` and `middle.gdshaderinc` to switch just the jewellery regions before normal lighting and retro grading. Rest, clasp and push reveal the artist's original emerald and band at the exact painted UVs. In the cupped pose the original drawing places a gem on the nearer index finger. The trial keeps that finger clear and shows a partial band behind it, on the middle finger. Both cuffs stay on. The illustration has no inventory or pickup dependency.

The separate shader in this folder follows the base hand shader. Keep the two in sync if the main project changes its pose numbers or light calculations. The source hands remain in `res://player/hands/art/`. To add a ring of a different shape, assign its drawing to a calibrated finger slot and test occlusion in each pose. Breathing, walking and the in-between wrist transforms already move the ornament with the hand.

## Captures

Open `res://proof/ring-compare.png` after running `res://tests/ring.gd` at 1280 × 720 with the Forward+ renderer. Each column holds one animation pose. From top to bottom the rows show the original drawing, the hands with bare fingers and the equipped emerald. Only the diagnostic script exposes the original row.

## Art sources

Built-in ImageGen produced the two bare-finger variations below, using the corresponding original sheets from the project. The relief data in `art/hands-relief.png` and `art/channel-relief.png` follows the same relief workflow as the original prototype. The equipped emerald is sampled from the original artwork.

### art/hands.png

Precise object removal for a production fantasy game sprite. Edit ONLY the rings and jewelry located on individual fingers and thumbs, replacing every bit of these finger rings and finger jewels with continuous natural knuckle skin in the exact existing painterly ink style and lavender skin tone. Bare fingers and bare thumbs on ALL hands. KEEP the large elaborate silver jeweled WRIST CUFF bracelets and purple fabric sleeves EXACTLY untouched. Preserve all moon star tattoos, painted fingernails, joints, anatomy and rim lighting. Keep EXACTLY the original sheet arrangement, all original poses, position, relative sizes, framing and spacing. Portrait 2:3 transparent atlas containing 3 stacked rows, a left and right hand per row, SIX hands total. First row relaxed, second clawed, bottom open spread. Exactly the same rows and alignment, no cropping or rescaling the hands. Transparent background, no drop shadows or glow, no text. Do not modify the wrists, do not add items, remove ALL finger jewelry.

### art/channel.png

Precise object removal for a production fantasy game sprite. Edit ONLY the rings and jewelry located on individual fingers and thumbs, replacing every bit of these finger rings and finger jewels with continuous natural knuckle skin in the exact existing painterly ink style and lavender skin tone. Bare fingers and bare thumbs on ALL hands. KEEP the large elaborate silver jeweled WRIST CUFF bracelets and purple fabric sleeves EXACTLY untouched. Preserve all moon star tattoos, painted fingernails, joints, anatomy and rim lighting. Keep EXACTLY the original sheet arrangement, all original poses, position, relative sizes, framing and spacing. Widescreen transparent atlas containing exactly two cupped hands, wide open space between them. Preserve the 5 fingers of each. Transparent background, no drop shadows or glow, no text. Do not modify the wrists, do not add items, remove ALL finger jewelry.
