---
name: choir-spell-vfx
description: Design, implement or review a playable spell, first-person magic or impact effect in The Hollow Choir Godot checkout. Covers timing, simultaneous casts and visual response in Play.
---

# Spell direction for The Hollow Choir

From the checkout run `python -B tools/wf.py brief spells` for behavior or `brief vfx` for effects. Follow the [project art recipe](../../../plugins/witchfire-art-director/skills/wf-art-director/references/vfx.md). Inspect the nearest [recorded example](../../../docs/creative/gallery.md) before choosing the cue.

- Derive the marker and cancellation path from [spell design](../../../docs/creative/spell-design.md) and live Play. Keep a second wrist available unless the cast consumes both. Use the existing gesture when the experiment changes the payload alone.
- Give the magic one readable change of shape at release and a response attached to its destination. Use [the effect layers](../../../docs/creative/vfx-direction.md) as a starting point. Check the silhouette with extra light removed. A new element needs a way to identify its casting wrist.
- If an effect changes a creature, check [who controls its movement and how it recovers](../../../docs/creative/enemy-direction.md). Do not infer implemented status mechanics from concept art.
- Use the relevant [checks](../../../docs/verification.md) with the capture guard. Compare the same gesture at speed in both display modes, then inspect the decisive frames. Report timing, interruptions and visible evidence separately.
