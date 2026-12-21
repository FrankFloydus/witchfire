# Combat feel

A good test is to start a left stream, keep walking and tap a right spell. Watch the grip, reticle, target and end of the stream. If the second cast cancels the first, the player loses a meaningful choice. If both effects cover the reticle, the choice is hard to use.

## Timing the player's decision

| Moment | What should read | Where to inspect |
| --- | --- | --- |
| Tap | Wrist leads, fingers establish the shape, then one decisive event lands | [Motion markers](spell-design.md#read-the-markers) and [Atelier](../../game/characters/witch/atelier/atelier.gd) |
| Hold | Tension continues at full power. Small independent finger movements keep the energy alive. | [Motion](../../game/characters/witch/atelier/wrist_motion.gd) and the [charge loop](gallery.md) |
| Release | The peak leaves the hand. Allow a short recovery with visible fingers. | Release or Crush, [camera](../../game/characters/witch/camera/cast_camera.gd), [audio](audio-direction.md) |
| Consequence | Something changes where the player aimed. Compare an enemy, stone, an edge and a miss. | [Spellbook](../../game/abilities/shared/spellbook.gd), [scorch](../scorch.md) and [reactions](enemy-direction.md) |
| Interruption | Free the target, stop held sound and light and ease back to the normal view. Preserve any unrelated wrist. | [Play checks](../verification.md#playable-hand-atelier) |

**Camera.** The player’s Eye is the aiming reference. CastCamera changes the view. A gentle lens pull over time and continuous tremor suggest resistance. A launch kick should be short enough that the next target remains readable. In R, compare the charge preview and lift preview before testing moving targets. The two profiles share the stronger response per component when they overlap. Verify aim stays fixed against a narrow edge.

**Shoulder and thrust trial.** Compare Quick Cast from the right and left, then together. The right shoulder leads with a slight turn to the left. Equal opposite releases cancel that turn. For the approved 5/6 stroke keep the hands fixed to the authored tracks. Judge the view as the sleeves enter, the field widens and the wave departs. A nearby contact can add a softer impulse. Use [Camera Motion](../architecture.md#tuning) at zero for comparison and test a miss. The [balance study](../balance-lab.md) distinguishes steady DPS from opening timing and interruption.

At the first library capture, [project tuning](../../data/tuning/TUN_Game.json) used charge pull 5, shake 0.26 and rate 11, with lift pull 3, shake 0.14 and rate 11. The file is authoritative for subsequent captures. Compare the same action once with shake at zero to see whether the drawing and hit already carry the weight. Restore the owner's values after experiments using an isolated test profile.

**Movement.** Drive walk cadence from distance traveled. Align the dip with ground contact. Jump preserves momentum and lets a spell leave either wrist. Watch the landing at full speed. A step, landing, camera kick and hit on the same beat can mask one another. Separate the cues before increasing the amplitudes.

**Failure checks.** Start Quick Cast on both wrists, hold both buttons for separate shots and release one wrist. Compare the three [first-shot rhythms](../cast-authoring.md#dual-casting-trial). Hold C for the paired charge. With the full test loadout, then swap to two streams. Cancel in a menu, lose focus, release early, switch one wrist and return to Quick Cast. Verify **left mouse → right wrist** and **right mouse → left wrist**. A free cursor belongs to menus. The [input](../../tests/play_input.gd), [camera](../../tests/play_camera.gd), [dungeon](../../tests/atelier_game.gd) and [locomotion](../../tests/locomotion.gd) checks exercise different parts of this path.
