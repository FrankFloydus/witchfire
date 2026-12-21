# Legendary robe effects

In the [Hand Atelier](../tools/hand_axes/README.md), open Gear, select a robe and hide the jewelry with G. Use Ward on the left hand for a clear view of the wrist. Compare the original cloth, motion and motion with glow at the same pose. For a play-size check compare the same frame in Game with Retro off and on.

[Cloth motion](../tools/hand_axes/cloth-motion.js) draws transparent cels over each unrolled sleeve. Coordinates include the padding of the 707 × 927 painting. Each loop has 24 samples, with the first sample following the last. The [player](../tools/hand_axes/relics.js) applies the fit, roll and hand timing. For a custom Roll, `rolledOrnament` uses the [sleeve projection](../tools/hand_axes/sleeve-roll.js) row by row. Compare the pupil, tears and hourglass at −60°, 0° and +60°. A fitting can turn part of a motif out of view. Disabling glow removes the diffuse light while keeping the moving shapes. All 30 robes have independent glow values. With **+Glow**, adjust the sleeve from 0 to 100%, starting at 45%. A separate unlit cel keeps motion intact at zero. The game samples adjoining unlit and lit cels and blends their premultiplied colours. Only the lit overlay receives the emission treatment. Keep two clear texels around each cel.

**Tab → Wardrobe → Robe → Gothic** in the game and **5 → Collection → Gothic** on the web isolate the same ten paintings, vest136 through vest145. New also includes the previous ten.

Blood Reliquary uses a [shared shader](../game/characters/witch/atelier/paint/SHD_Blood.gdshaderinc) over a [registered glass mask](../tools/hand_axes/blood.js). Red and green store vessel coordinates before sleeve roll. Blue marks fixed reflections. Apply alpha coverage once after drawing the coordinates. The game computes local gravity from the wrist basis. A damped response to yaw and lateral velocity affects the meniscus only. Bubbles, waves and currents have a separate pause-aware clock. The web preview shows the resting fluid and follows the wrist angle. Browsers without WebGL2 retain the original glass and animated drips. Check a reversal during Ward and wait for the vessel to settle.

| Saved ID | Robe | What to watch |
| --- | --- | --- |
| ossuary | Ossuary | The largest skull opens its jaw and blue fire moves through six pairs of sockets. See [Ossuary](../tools/hand_axes/ossuary.js). |
| orrery | Orrery | Two luminous satellites cross on different axes beneath the sapphire. |
| vest118 | The Martyrs’ Window | Light climbs the two lancets in turn, then fills the quatrefoil. |
| vest119 | The Adder’s Vigil | The nine eyes scan and blink independently. See [Vigil](../tools/hand_axes/vigil.js). |
| vest120 | The Weeping Saint | Four blood drops accelerate down separate stains on the cheeks. |
| vest121 | Lunar Requiem | A moth lifts from the pendant and banks across the crescent. |
| vest122 | The Pale Rook | Blue flames catch in the sockets and a split feather drifts past the beak. |
| vest123 | Censer of Sighs | Two curls of incense climb inside the brass chambers. |
| vest124 | Heart of Thorns | A strong pulse and a weaker echo travel up the cross and light its arms. |
| vest125 | The Widow’s Loom | A spider descends on a swaying thread, working opposite pairs of legs. |
| vest126 | Winter’s Hunger | The wolf’s eyes flare as cold breath rolls off the fangs. |
| vest127 | The Furnace | Alternating vents throw flames over the ribs. Sparks lift above the arch. |
| vest128 | The Last Sheaf | Light sweeps the blade, followed by a spectral cut and staggered fires. |
| vest129 | Bell of the Drowned | Light runs down the bell of the jellyfish into its trailing filaments. |
| vest130 | Royal Geode | The crystal facets catch light in sequence along a central fracture. |
| vest131 | Taper of Vigils | Four flames bend over their wicks as wax runs in two streams. |
| vest132 | The Open Eye | The painted iris and slit move together, pause at different targets and blink. |
| vest133 | The Forbidden Psalter | A seal ignites on the pages and loose characters float up the spine. |
| vest134 | Midnight Rose | Petals twist free of the blossom with flecks of pollen. |
| vest135 | The Horned Moon | A moving shadow eclipses the crescent while points of light circle it. |
| vest136 | Gargoyle of the Belfry | Orange light spreads from the eyes through cracks in the stone. |
| vest137 | The Unpardoned | Fire spreads from the keyhole to the rivets, shackle and chain links. |
| vest138 | Vesper Bat | Four small bats fly up over the painted wings as the jaws draw in fire. |
| vest139 | The Final Hour | The upper chamber drains completely. The stream pauses before the lower chamber empties back into the top. |
| vest140 | Will-o’-the-Wisp | Two green spirits rise at different heights from the lantern. |
| vest141 | The Worm King | Five pairs of hooks flex in a wave down the carapace. |
| vest142 | Black Death | Two tendrils of muted vapour leave the beak. A reflection crosses the original dark lens. |
| vest143 | The Sacristan | Twin reflections race across the keys and light the cross above the knot. |
| vest144 | Blood Reliquary | The blood sloshes under camera turns and strafing. Bubbles rise independently. |
| vest145 | The Pale Gate | Twin lights climb behind the portcullis from the skull to the windows. |
