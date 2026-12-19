# Lessons from retired experiments

These are notes for future design work. The [current game](../decisions/history.md) uses real-time casting. The earlier prototypes remain useful for testing one idea at a time.

## If cards return

- Start with one hero and an encounter that can be replayed with the same seed. Compare a random hand, a deliberately played hand and a boss fight. A mechanic that only matters on a kill rarely helps against one durable enemy. A guaranteed opening combo hides weak draws.
- Keep decisions visible. Twin Nock let the player choose one creature twice or split the shots. Elemental fusion made combining two cards satisfying, but repeating it every turn removed the choice. Ace Up the Sleeve let Veyra set aside a card from the current hand once per fight. Its zero cost was a deliberate exception.
- Drop bets that require tracking the draw pile, repeated marks under different class names and another meter with another button. Poison overwhelmed the alternatives. Silver Guard offered too many variations on the same action. Test the cost of the strongest sequence before expanding the deck.
- Use plain English. Show one final damage number, colored green for an increase or red for a reduction. Explain the calculation on hover. Outline every target, keep status icons separate from intent and leave health unchanged until impact. Announce the enemy turn briefly, then give each attack time to read.

## If the grimoire or inventory returns

The grimoire should feel like a collectible album. Give each class alphabetical pages. Reveal only the names of missing cards and count spare copies after subtracting equipped copies. Drag in both directions between the pages and the deck fan. Show remaining slots. Draw and Discard should open readable grids.

Let players inspect individual drops on the floor. Keep chests scarce, face them toward accessible ground and check that every item can be reached. A reward popup erased the pleasure of collecting. Keep relevant health and equipment visible while assigning an item. The old refillable flask traded charge count against healing per use. That trade is worth revisiting.

## Visual failures to catch early

Check shoulders, elbows, dagger grips and planted feet through the entire motion. The 2D rogue's rear arm bent backwards. A frontal enemy walking toward the camera should stay frontal across frames. Check painted props from the side for vanishing planes and stretched textures. Keep projectile and impact colors consistent. Both hands push forward on release. Test the retro pass separately from texture resolution and point sampling. The reduced enemy size is 256 × 256 **per frame**.

## Active experiment kept outside gameplay

The first index fitting drifted and looked too small at rest. In [the fitting lab](../../lab/ring/README.md) the original emerald now anchors the left middle finger. Domani tests a different stone and Vesper a new silhouette. An eight-slot trial includes both wrists and three fingers per hand. During charge the nearest index hides most of the middle setting. Keep the main artwork independent. Flat stamps looked pasted on the heroine's hands. Use Push as the master painted skin for the A6 trial and project it in each pose.
