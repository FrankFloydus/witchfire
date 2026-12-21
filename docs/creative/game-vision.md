# Game vision

**A witch in a crypt should feel a spell take shape in her fingers, see it disturb the room, then recognize what it did to the creature ahead.** That short sequence is our most useful test of a new feature.

## Play today

[The Hollow Choir](../../README.md) is a real-time first-person dark fantasy game in Godot 4.8. Witchfire remains a working title and the name of the green force. The player explores stone catacombs, encounters a Warden and a Cantor and can reach the Emerald Gate without clearing the floor. Try the authored entrance first. Variation comes from [layout generation](../../framework/world/dungeon_plan.gd). A shuffled room still needs sightlines, room to dodge and a recognizable way through.

- **Two hands give the player choices.** Keeping a stream on one target while tapping the opposite wrist should be legible. Two matching gestures are valid. A joint cast is a visible commitment by both hands.
- **The room participates.** A passing bolt lights masonry. A hit leaves debris and a cooling surface. A lifted enemy loses its footing while the shadow stays below. Choose the smallest consequence that makes the action believable.
- **Loot belongs in the view.** The player sees the wrist more often than an inventory icon. A different cut, a moving relic or a distinct stone can make a drop memorable even before a tooltip appears.
- **The mood comes through contrast.** Warm candles reveal cold stone. Bright magic briefly changes that relationship. Use the pace and menace of classic fantasy shooters such as Heretic and Hexen as a tonal reference. Keep designs, art, levels and sounds original.

## Where the owner wants room to grow

Long procedural runs, loot progression, collectible dyes and event-driven legendary properties are directions to explore. The current selectors let us compare art and gestures. Their existence does not establish a final economy, endless mode, rarity curve or spell balance. The [Enemy Atelier](../experiments/enemy-atelier.md) is a proposal. Old party, deck and card-drag trials belong to [history](../decisions/history.md). Confirm lore from project sources before naming a hero, faction or ritual.

When pitching a feature, describe the player's choice, the visible consequence and what the opposite hand can do. Demonstrate one convincing encounter in the actual dungeon before multiplying variants.
