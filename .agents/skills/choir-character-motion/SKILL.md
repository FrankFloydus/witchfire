---
name: choir-character-motion
description: Direct and verify painted character gestures, enemy attacks and reactions to spells in The Hollow Choir. Use for first-person hand continuity, hit timing, lift, release, interruption and recovery in Godot.
---

# Character motion for The Hollow Choir

Use the checkout's [art direction](../../../docs/creative/art-direction.md) and compare the closest action in the [visual library](../../../docs/creative/gallery.md). Run `python -B tools/wf.py brief reactions` for the target, `brief sprites` for an enemy sheet or `brief hands` for a gesture.

- For an enemy, follow the [reaction recipe](../../../plugins/witchfire-art-director/skills/wf-art-director/references/reactions.md). Identify the interrupted action, who owns movement, the visible loss of balance and what restores the actor after an interruption. Verify floor contact and the damage marker independently.
- For a wrist, follow [animation direction](../../../docs/creative/animation-direction.md). Check the gesture in silhouette before changing paint. The pose guide and style master solve different problems. Check the thumb volume, hidden fingers, equipment roll and settling motion at a common wrist position.
- For first-person motion run the [framing check](../../../docs/verification.md#f6-paired-gestures). Compare average size with Idle and check center visibility at the peak. Keep brief charge accents. Verify paired finger contacts through the entire motion and check the outside fingers for overlap. For a cupped sign, block against a real sphere in Blender. Inspect reach from the side and hide the sphere for the first-person silhouette. Trace the projected axis through the middle of the forearm, wrist and back of the hand. A tapering forearm can have a level upper edge while its axis rises. Set wrist separation and roll before fitting the thumbs. When only claw tips meet, compare the full thumb line and the depth of the knuckles against the wrist before painting.
- Trace Play dependencies before using any lab scene. Step across the action on both sides. Inspect the full camera with and without Retro, including a miss or interruption. Use the relevant guarded [checks](../../../docs/verification.md).
