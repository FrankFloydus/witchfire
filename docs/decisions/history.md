# How The Hollow Choir became a first-person spellcaster

The current game is a real-time dark fantasy FPS in Godot 4.8. Witchfire remains a working title. The central test is whether walking into a crypt, raising a hand and landing a spell feels convincing. Grid inventory and collecting dropped items remain design interests. Cards may return. These possibilities carry no commitment to ship the old combat or progression systems.

## The first dungeon

The Three.js prototype paired grid exploration with a solo deck. An adjacent enemy stopped movement, kept the first-person view and opened a fan of cards. Dragging a card directly onto a creature connected combat to the dungeon. Finding cards in chests and after fights gave exploration a purpose. Repeated damage and block plays soon made different hands feel interchangeable.

## Expedition and Descent

Expedition tried a four-person party in real time. Switching the active hero, using an ally’s ability and interrupting a cast competed for attention. Short fights ended before those choices mattered. A turn-based experiment added reactions during enemy attacks. Predictable timing made defense too easy, while identical cooldowns encouraged the same sequence every turn.

Party cards returned alongside reinforcements and larger rooms. Grimoire · The Descent moved travel onto a branching chart with limited visibility. From the Sanctuary, players could choose an entrance, descend for harder fights or travel sideways for a useful reward. Individual encounters still took place in 3D. Four decks demanded too much upkeep, and random plays could still win fights.

## Veyra and the painted Atelier

The Atelier isolated one hero and one repeatable encounter. Veyra, the rogue, tested paired daggers, poison and saving a card for later. The painted 2D trial drew five cards and made the saved card visible. It also clarified the preferred art direction. The card illustrations worked. A brighter, playful treatment weakened the setting, and a highly realistic repaint lost the original drawing. Ink contours, broad shadows, restrained color and moving candlelight carried the scene.

## From Witchfire to the Catacombs

Further card concepts still needed too much explanation. The recurring interests were dark fantasy exploration, casting, collecting loot and arranging gear in a grid. The Midnight Atelier isolated the simplest action. The illustrated witch hands casting a spell immediately worked. The Hollow Choir then brought those hands into navigable 3D catacombs with painted surfaces, sprite effects and dynamic light.

## Why Godot

The Three.js Catacombs remain the visual reference. The port gives the designer direct control over each room, prop, effect and reusable UI component. Keep inherited model scenes, external materials and textures, and editable [hand animation markers](../../player/hands/README.md). Procedural assembly can reuse those pieces. Compare matching views before changing brightness, texture sampling or silhouettes.

The [ring fitting trial](../../lab/ring/README.md) is separate from the main hands. See [retired experiments](../experiments/retired.md) for what to keep if equipment or cards return.
