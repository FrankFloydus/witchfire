# Cards, ability icons and grimoires

## Start with the action

Use [the small cards](../assets/draw-preview.png) to judge recognition and [the enlarged Decoy](../assets/card-preview.png) to judge finish. In Decoy the arrow catches an empty cloak. The black opening under the hood tells the story even when the title is hidden. Give each new ability one equally clear gesture. Change the silhouette and direction before changing the color.

The user preferred broad painted shadows and ink contours over the detailed realism study. Keep the angular shapes, matte gouache and broken dry brush edges. Use [the figure board](../assets/rig-board.png) for Veyra’s silhouette, wine scarf, charcoal gloves and weapon grip. Ignore the joint markers. For an icon, simplify the gesture to three values and one bright point of contact.

These sheets document the visual style of an earlier card trial. Dice, coins and old captions do not authorize betting or draw manipulation. The user rejected player Block, kill triggers and repetitive damage choices with conditional bonuses. Discuss new mechanics separately. Use the approved ability description when commissioning a painting.

## Paint and crop

Start with a dark field of indigo, petrol blue or burgundy. Reserve ivory for the cutting edge, honey gold for sparks and acid green for venom. Use violet for Void and emerald for Witchfire when painting the current spells. Keep one dominant accent per image.

**Example prompt**

> Paint one original square ability illustration. A black leather glove snaps a silver thread across a brass bell. The severed strand curls into a bright hook against midnight teal. A single amber spark marks the break. Use three angular planes of light, bold ink silhouettes, opaque gouache and sparse screenprint grain. Keep the glove, bell lip and break in the middle 60 percent of the image height. Paint to every edge. Omit lettering, digits, borders, interface elements, glossy gradients and realistic rendering.

For a batch, list each subject in reading order. Specify equal square tiles touching edge to edge. [Cards](../assets/cards.png) uses three columns and three rows of 418 px. [Blades](../assets/blades.png) and [Devices](../assets/devices.png) each use four columns and three rows of 362 px. Inspect seams before assigning regions.

## Build a reusable face

The project excludes `plugins/` from Godot imports. To reproduce the example on a clean clone, copy the bundled project painting `../assets/devices.png` into an imported art folder under `ui/`. Open `project.godot` in Godot 4.8 and create one editable card scene. For Decoy, assign that PNG to an `AtlasTexture` with region `Rect2(1086, 362, 362, 362)`. Enable `filter_clip`. Put it in a `TextureRect` with **Ignore Size** and **Keep Aspect Covered**. Reuse the square region for the ability icon. The enlarged reference has a 360 × 532 face and a centered 328 × 215 painting.

Use dark mottled leather, two fine brass rules and small lower corner diamonds. Keep the top-left emerald cost medallion, title and short rules in separate controls. Use Cinzel SemiBold for headings and a legible serif for prose. Set ivory text `#F4DFBB` against charcoal and use `#EDCA89` for gold accents. Keep type and numbers sharp above the retro pass.

## Lay out the grimoire

Scale a 1472 × 872 composition as a unit. Place an original 1330 × 738 leather binding behind two 587 × 600 parchment pages. Anchor both to the center fold. Arrange five rows of five mounts on the left and a large inspection area on the right. Use brown ink `#321E12`, wine tabs `#601913` and a shallow fan below. Lift the hovered face while its hit area stays fixed. The optional private `docs/private/album.jpg` is for local comparison only. Never copy or distribute third-party artwork. The dimensions and bundled examples suffice on a clean clone.

## Draw a sight for Sustained and Grasp

Use one transparent 512 × 512 SVG in [art](../../../../../lab/fingers/sustained/sights/art/) per design, with mipmaps. Keep a clean center, dark keyline and separated ivory, brass, jade or violet shapes. Keep collection IDs stable. Match the physical footprint in both modes at 24 px for 720p and 32 px for 1080p. Let the ornament pick up ambient light in the world pass. Use B2 Evil Eye to check that the outline and saturated accents recede on a dark wall. [PixelArt](../../../../../lab/fingers/sustained/sights/pixel_art.gd) derives 24 and 32 px versions from stroke coverage. Set the appropriate silhouette symmetry there and preserve the center and its outline. Compare the same design with V from the picker and in play. Inspect the center against the Warden, a dim wall and Witchfire with 2, 4 and 8 px world blocks. Aiming at the Cantor must change even the plain dot. Run the [sight checks](../../../../../docs/verification.md).

## Verify in context

Follow the [HUD guide](../../../../../ui/README.md). Instance `button.tscn` and `slider.tscn`. Inherit `frame.tscn` for panels. Edit shared states in `choir.tres`. Check the icon at 48 px, the card in a crowded hand and the enlarged view. Test focus, hover, pressed and disabled states, longer labels and retro on and off at 1280 × 720 and 1024 × 768. Reject clipped text, neighboring pixels and indistinguishable silhouettes.
