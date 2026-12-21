# How The Hollow Choir became a first-person spellcaster

## Independent mouse buttons

The two-button charge shortcut prevented measuring simultaneous Quick Casts. Reserve paired charge for C. The [timing trial](../../spells/casting/README.md#dual-casting-trial) coordinates the first two releases only so a faster wrist keeps its own sustained rate.

## Gesture reuse in Play

Quick Cast and Rimebind share a release pose but differ in repetition, audio and payload. The [cast library](../../spells/casting/README.md) keeps these choices on the spell. Playback can also sample a short sequence of existing markers without triggering the original grip. Keep independent actions on each wrist and give a paired action its own entry. The current projectile and enemy systems still resolve contact.

## Creative continuity

Long studies of the hands mixed three generations of pose sources. A fresh chat needs to distinguish an old composition study from the current input, clock and painting. Use the [Creative Bible](../creative/README.md) and [live visual library](../creative/gallery.md) with the matching domain guide. These describe a prototype. When a later pass changes the direction, replace the working example, retire conflicting advice and keep a short reason here when it helps prevent a repeated mistake. [Guide review](../automation.md#guide-review) applies across the project.

## Fitted glove material

Swapping in entire glove paintings shifted the wrist and changed the exposed fingers. The [fitted glove method](../../player/atelier/gloves/README.md) keeps the same source sample and alpha through finger articulation. [Glove cuts](../../player/atelier/gloves/cuts.gd) define the fabric coverage and the back panel in each pose. Linen Wraps remain the original comparison by request.

## Original sleeve paint and optional dye

The wrist is inside the sleeve. A painted rear rim drawn over the arm reads as an empty tube. Clip the opening along its front lip before dye and roll, then judge it on a bare wrist. The nine Mail IDs now carry ritual fabrics with small dark iron fasteners to fit the witch. Existing placements and legendary references keep their IDs.

The shared violet ramp and repeated collars hid most of the differences between bases in first person. Keep a distinct wrist detail on each [base painting](../../lab/robes/wide/sheets/native/briefs.json). Retain IDs and owner corrections when changing the registration. The legacy violet swatch with `custom: false` means no tint. An explicit violet remains a dye. The original source stays separate from the temporary fabric tile. Test both looks at the same pose and framing. See [robe checks](../../lab/robes/wide/README.md#verification).

## One Play scene

The experimental hands, crosshairs and camera previously lived in different playable scenes. F5 could read a profile without applying its lens. Keep the equipped wrists, sight collection and render-only lens together in `game/main.tscn`. The unshaken Eye owns aiming. Rehearsals in R advance the wrists and camera while combat stays paused. A visible pointer cannot cast. Preserve the browser fitting workflow and the editable assets used to export motion. Historical trial instructions below refer to revision `0d917c1` or earlier.

## Legendary sleeve light and liquid

The owner found the first glows too dim, then the stronger pass overwhelmed the painted details. Give every legendary robe its own continuous light control. Keep the unlit motion and static painting available. Avoid symbols floating over the design. Animate its existing metalwork and fabric. Blood Reliquary originally sampled tilt and bubbles from one frame index, so reversing direction made the blood read as rigid. Use independent time and gravity in the shared fluid shader. Verify with the [robe guide](../robe-effects.md) and `tests/robe_glow.gd`.

## Glove readability trial

Compare five pairs with jewelry, robes and a held charge before deciding whether gloves belong in the permanent wardrobe. The first draft stopped at the knuckles and the owner rejected the imitation bone splints. Keep the linen wraps. Other cuts need separate finger tubes over the proximal phalanx, including the thumb. Keep the purple nails visible. Use the same finger positions for the brown leather, lace, serpent and chapel designs. Cast flames sit behind the fingers because additive light above the hand erased nail detail. Test the reflected light separately.

The current game is a real-time dark fantasy FPS in Godot 4.8. Witchfire remains a working title. The central test is whether walking into a crypt, raising a hand and landing a spell feels convincing. Grid inventory and collecting dropped items remain design interests. Cards may return. These possibilities carry no commitment to ship the old combat or progression systems.

## The first dungeon

The Three.js prototype paired grid exploration with a solo deck. An adjacent enemy stopped movement, kept the first-person view and opened a fan of cards. Dragging a card directly onto a creature connected combat to the dungeon. Finding cards in chests and after fights gave exploration a purpose. Repeated damage and block plays soon made different hands feel interchangeable.

## Expedition and Descent

Expedition tried a four-person party in real time. Switching the active hero, using an ally's ability and interrupting a cast competed for attention. Short fights ended before those choices mattered. A turn-based experiment added reactions during enemy attacks. Predictable timing made defense too easy, while identical cooldowns encouraged the same sequence every turn.

Party cards returned alongside reinforcements and larger rooms. Grimoire · The Descent moved travel onto a branching chart with limited visibility. From the Sanctuary, players could choose an entrance, descend for harder fights or travel sideways for a useful reward. Individual encounters still took place in 3D. Four decks demanded too much upkeep, and random plays could still win fights.

## Veyra and the painted Atelier

The Atelier isolated one hero and one repeatable encounter. Veyra, the rogue, tested paired daggers, poison and saving a card for later. The painted 2D trial drew five cards and made the saved card visible. It also clarified the preferred art direction. The card illustrations worked. A brighter, playful treatment weakened the setting, and a highly realistic repaint lost the original drawing. Ink contours, broad shadows, restrained color and moving candlelight carried the scene.

## From Witchfire to the Catacombs

Further card concepts still needed too much explanation. The recurring interests were dark fantasy exploration, casting, collecting loot and arranging gear in a grid. The Midnight Atelier isolated the simplest action. The illustrated witch hands casting a spell immediately worked. The Hollow Choir then brought those hands into navigable 3D catacombs with painted surfaces, sprite effects and dynamic light.

## Why Godot

The Three.js Catacombs remain the visual reference. The port gives the designer direct control over each room, prop, effect and reusable UI component. Keep inherited model scenes, external materials and textures, and editable [hand animation markers](../../player/hands/README.md). Procedural assembly can reuse those pieces. Compare matching views before changing brightness, texture sampling or silhouettes.

The [ring fitting trial](../../lab/ring/README.md) is separate from the main hands. See [retired experiments](../experiments/retired.md) for what to keep if equipment or cards return.

## Hand calibration

Screen-space rotation alone left the same face on top of differently tilted fingers. [Ring Atelier](https://github.com/FrankFloydus/witchfire/blob/0d917c1b9268d403e712f676869023070ed01228/lab/ring/bench/bench.tscn) uses a 3D finger segment for orientation and the wardrobe shader for the actual illustrated result. A stroke on the artwork places the stone using its projected centre. The rig stays in the calibration scene. The lab stores a reusable fit for each of the 24 finger and pose combinations.

The first [left-hand study](../../lab/hand_rig/README.md) shaped the anatomy from a single painted outline. It looked plausible from one angle and failed from the side. The replacement uses the open anatomical mesh as the bind and fits the drawing by posing the joints. Bake the hand and occluded ring separately so toggling equipment needs no extra animation. The rig remains available as a study.

The [first spell bake](../../lab/hand_rig/casts/README.md) separates finger articulation from the gameplay wrist. Applying travel twice would change aim and speed. A compensating forearm bone keeps the cuff in place as the palm rolls. The painted green contour stretched across the open hand, so the spell material derives its edge highlight from the posed normal. Keep the stone on the middle finger when the index passes in front of it. The comparison and playable dungeon both use the same two sprite layers. Neither replaces the main scene.

The owner rejected the visible 3D hand after testing it in the crypt. It changed the finger pose, reduced contrast between the digits and weakened the thin green edge. The [painted comparison](../../lab/painted_casts/README.md) preserves the gameplay illustrations and edits jewelry in their native coordinates. Preserve the whole middle-finger patch when wearing the original emerald. Subtracting a smaller stone mask from a larger cleanup patch left a band of repainted skin. During Channel, only part of the band shows behind the index. The earlier Blender files remain isolated for reference.

The full-set K toggle previously selected the raw atlas. In Clasp and Channel that atlas moves the emerald to the index. Use the Rest jewelry layout for the whole cast and fit the same silver band and thumb stone to each drawing. The left pane of the comparison desk retains the raw source for diagnosis. The painted Rest thumb stone sat above the finger axis. In Clasp the distal bend also skewed the original estimate. Use separate guides through the proximal segment for these two drawings and keep the original band relief under the setting.

The [idle trial](../../lab/fingers/idle/README.md) keys two joints on each exposed long finger and one on the thumb. The right crop has its own mesh and timing. Separate lead fingers, pauses and loop lengths keep both hands independent even after a combined cast. Keep the same painted UVs at the base of each finger. Moving the first thumb weights beyond the bezel eliminated a two-pixel change at its edge. The secondary bend uses the same mesh and ring fits. The hidden fingers would need additional artwork for independent motion.

The [motion trial](../../lab/fingers/motion/README.md) reuses the Rest painting for footsteps and flight. Channel needs its own joints because the index crosses over the middle finger. Keep the flame margin in the mesh and fade weights past each nail to avoid folding its transparent triangles. The full charge clip ends while the player can still be holding both buttons, so the two grip loops have independent clocks. Integrate changes to grip speed and shake frequency to keep the current phase. During preview, keep the same cast running and consume mouse releases so dragging a slider cannot launch it. A separate render camera follows the witch's Eye so the tremor leaves gameplay rays stable.

The main game and the motion trial share video preferences. The trial adds its own camera and finger settings. Save changed sections independently so one open window can tune motion without reverting video settings saved by another. Copy describes the visible values in the current window. Keep transient actions and gameplay progress out of the profile.

The [Sustained trial](../../lab/fingers/sustained/README.md) assigns each mouse button to a separate hand. This lets a held flame coexist with a timed projectile. The combined sphere belongs to the preceding study. Anchor both effects to the visible lens during zoom and use the witch's Eye for the aim ray. Keep the eight returning sight IDs stable alongside E1–E4 and F1–F4. Direct point sampling of a vector reticle can skip the center or sever a crescent. The Sustained collection preserves one vector master per design and derives its pixel silhouette from stroke coverage. Resolve the sight inside the world pass before the final palette and dither. Let the sight use a finer grid at extreme block sizes to keep the center visible. Oversized opaque gold shapes read like a second HUD over the dark room. Use the same footprint and local lighting in both views. Reserve the strongest contrast for the center.

[Grasp](../../lab/fingers/grasp/README.md) needs a closed fist viewed over the knuckles. This changes which digits are visible. Four registered paintings handle the overlap. Each wrist owns a timeline with Catch and Crush markers. The left reuses the four silhouettes with cuff registration and mirrored light normals. Witchfire uses each hand’s original Push drawing. The button belongs to the wrist. The palm marker, light color and impact belong to the equipped spell. Cancel both inputs before exchanging them. An early release reverses the hand and restores movement when the enemy lands. Rehearsal skips targeting.

The owner asked to keep that gesture and try a [palm-up hold](../../lab/fingers/undertow/README.md) alongside it. A shallow view across the palm reads as lifting a weight. Register both sheets on the cuff and carry the wrist transform from any point in the held interval into the squeeze. One target stays bound until release or a broken grip. The first closed drawing triggers a lethal hit in this study. A painted splatter covers the first frame while particles start. Measure the floor below each lifted chest for debris and the pool.

The [first Bare library](../../lab/hand_library/README.md) separates skin from future wearable layers. Repainting an entire hand to soften a vein on the arm erased the brushwork the owner wanted. Register the skin sample below the wrist and check exact pixel equality on the hand. The owner accepted this forearm treatment on the painted set. The earlier tattoo studies are archived.

The owner rejected all six placements in the mixed ring preview. The [Hand Atelier trial](../../tools/hand_axes/README.md) keeps the old traces with their source sheets and gives each new drawing its own provisional fits. A single painting can recur at several points in a cast. Check the painting and each item once per pose and side, then inspect timing at the specific frame. The owner requested this comparison across all poses. Promotion to the game remains a separate decision.

The [Ward trial](../../lab/hand_library/README.md#ward) shared an open silhouette with Sustained. The owner chose a straight index and hooked middle finger. A separate return drawing changed the index shape mid-snap. One painting per side now carries the whole gesture until Rest. Wrist rotation and finger timing remain editable in the two tracks.

The [playable Atelier](../../player/atelier/README.md) samples the same Bare paintings and tracks as the browser. Each wrist follows the exported event times. Player input controls hold duration, so either hand can sustain while the other recovers. B isolates the trial within the current dungeon for direct comparison with classic controls. Gear review stays in the browser.

The owner found that Undertow exposed too much forearm in combat. Lowering the wrist alone left the wrong roll. The [revised reach](../../lab/hand_library/README.md#undertow-revision) uses the thumb, palm heel and finger line from the original sleeved trial to set the placement, angle and uniform scale of the Bare drawings. The animated wrist and timing remain shared by both viewers.

The owner needs a visible setting to calibrate roll on each of six fingers. Both wrists therefore start the Gear fitting view with three Domani rings. The browser and the playable preview share one position per drawing and slot across all ring designs. Skin, cloth and cuffs remain separate so each can be judged against the others. Violet and crimson sleeves each have a native cuff reference and their own adjustment per side and pose. Future robes with the same cut can share a wrist registration. Review a new silhouette at Rest, Turn Edge, Turn Palm and fist closure before producing more. The owner's review JSON takes precedence over provisional placements.

The [wide sleeve studies](../../lab/robes/wide/README.md) use neutral painted cloth to compare dyes on the same folds. Night Moth's worn rim lost contrast under a single violet multiply. A three-stop ramp restored it. Compare all four cuts with Ragged Violet and keep owner adjustments to each new cut independent. The fitted crimson cut remains available for earlier reviews.

## Blender guides for the painted Atelier

The [current library](../../lab/hand_library/painted_rig/README.md) uses Blender for silhouette and occlusion. The gray guide establishes crop and finger placement. The original painted Idle supplies the brushwork and edge light. Preserve the editable scene and 15 guides with the paintings in local Git. Frame 16 holds Originale for reference. Godot retains control of the wrists, free fingers and spell markers.

A shared left painting keeps each gesture consistent across hands. [Orientation](../../tools/hand_axes/pose-source.js) reflects the right once and changes its mint rim to violet. The 30 drawings keep independent fits and the two wrists can cast separately. The [24 timelines](../../lab/hand_library/README.md) preserve event and drawing identities. The [22 paired clips](../../tools/hand_axes/game_preview.gd) also show what the passive wrist does. Inspect both hands together for a jump in scale, wrist height or equipment placement.

Changing the silhouettes invalidated old judgments. The [migration](../../tools/hand_axes/reviews.js) clears votes from the previous art revision while keeping compatible notes and equipment adjustments in the saved data. Finger traces need a new origin, angle and length, so map their endpoints once from the former axes into the new finger coordinates. Keep the owner’s `dx` and `dy` corrections in native pixels. Check the migrated fit on each drawing. The [migration test](../../tests/hand_reviews.mjs) covers both the initial conversion and reopening the result.

## Equipment identity and the wrist

The first repeated flared cut made different robes look alike in first person. Compare every new family on the same wrist with the bracelet removed. Keep broad cuts, fitted wraps, puffed linen, fur, ritual cloth and articulated leather distinct under a single dye. Legendary garments need their own structure, colors and shape at the wrist. The [full collection](../../tools/hand_axes/README.md) uses 40 ring bases, 40 wrist bases and 124 robe bases, with 40 legendary rings, 25 legendary cuffs and 30 legendary robes. The [PoE body armour list](https://poedb.tw/us/Body_Armours) informed the count alone. Magic and rare versions may retain a base visual. Legendary entries link back through `baseId`. The item levels are design placeholders.

Corrections now belong to the model. A shared adjustment follows it across poses, and a local adjustment follows one model, slot and drawing. Old shared slot values are fallback data. The [bake](../../tools/hand_axes/export_game.py) includes selected base dyes and geometry on separate texture pages. The trial uses all pieces without changing classic hands or assigning item stats. Sleeve Roll projects the visible front over the arm without moving its outline or rotating the cuff. The game bakes a distinct tile for each adjusted roll so different poses can still share one design.

Keep new legendary paintings in separate sheets. Append their settings after the existing head indices so the browser and game agree on older designs. **New** filters the collection without changing the saved grade. Keep each legendary sleeve’s moving details attached to its own painted folds through wrist motion and roll. Only reuse a storage revision after checking that prior IDs, positions, matrices and the local undo history survive an upgrade. For large wardrobes, keep each jewelry tile as a cropped pixel patch and transfer each finished atlas page separately.

## The Adder’s Vigil

The tiny iris of the painted serpent was hard to read at gameplay size. The [trial](../../tools/hand_axes/vigil.js) enlarges it and distributes eight smaller and larger eyes along each sleeve. Their lids close over the pupils at uneven intervals. The 24-second sequence is repeatable for comparisons. Nineteen shared drawings fit on the existing four atlas pages. The [source and prompt](../../lab/robes/wide/adder-eye.md) stay with the cloth. Roll projects each eye with the same cross-section as the scales. Jewelry can cover it. Other models, hand poses and saved placement coordinates are unchanged.

## Hand framing and portable tuning

Keep the 24 review timelines stable for existing annotations. Sample paired gameplay from Motion separately and project the wrists with the current settings only at display time. Both web players use the same frame and outfit. A passive wrist can be edited while the opposite hand casts. The native painting editor remains independent of the screen framing.

A sleeve cut sets the usual bracelet order. Two bracelets can fit that same hem differently, so store sparse exceptions by robe and cuff model. The exact pair wins over a general sleeve choice even if the sleeve choice targets a single pose. Within either rule the current drawing wins over All poses. A change in layer order alone preserves the art and anchors, so it can retain the existing review key. A local placement paste subtracts the receiving model's global offsets and divides by its global scale. This preserves the visible adjustment while leaving other drawings alone.

Mirror stores ordinary local fits for the source design on the corresponding opposite slot. Reflect the placement relative to the two calibrated bone axes and radii. Keep tilt, reverse metal roll and preserve cloth roll because the sleeve art already flips. The two sides remain independently editable. The private undo stack shares a single storage write with the review so a failed mirror cannot leave a partial pose. Export only the resulting corrections.

Ring propagation uses the source correction in coordinates along and across the finger, scaled by the ratio of the two calibrated radii. Keep the destination painting's base angles. Store one editable local fit per target and keep shared model adjustments intact. Propagate and Mirror share the same ordered undo stack. Many rings can receive identical corrections, so store each distinct transform once per propagation group in the private history.

A dedicated raised pose made The Adder’s Vigil move differently from other robes. Every outfit now uses the same wrist controls. Keep the original framing at zero, blend back to authored spell markers, and leave the garment fits in their own coordinates.

Ossuary keeps the static sleeve and its owner adjustments. The large skull has painted teeth, while the smaller skulls terminate at the metal ribs. Animate only the wrist jaw and send the light through all six skulls. Append the motion frames after the existing atlas shelves to keep prior tile coordinates and pixels intact. The browser and Godot share the same tracks and fitted transforms. Wide skulls exposed excessive compression near the center at strong roll. Limit that compression to 18% and let the artist adjust width and length independently around the same wrist anchor. Preserve existing numeric fits and use unit scale for older reviews.

An editor playtest is part of authoring. Changes made with F5 or F6 belong in [game/tuning.json](../../game/tuning.json) so the project can move between machines. Exported games take this as a starting point and save each player's preferences separately. Browser gear adjustments still require Export JSON and a wardrobe bake.

## Per-item motion and paired fittings

A shared canvas makes asymmetry visible while each hand retains its own fit. The selected model owns the effect preference across poses. The wearer can suppress a glow without changing the painted setting. Keep animated details on the upper sleeve where a player can see them and assess silhouettes without cuffs. Bake small transparent patches with the same transforms and occlusion as the artwork. Use one crop for both variants across all phases so motion never changes the origin. Sleeve projection follows the full rolled surface. The two long sequences for eyes and skulls retain their own clocks. Godot can override the preview temporarily. Browser exports remain the handoff for authored fits.
