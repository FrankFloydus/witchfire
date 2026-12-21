# Audio direction

Sound makes the instant of contact legible even when the screen is busy. Compare a lone step, a single bolt and a combined cast from the same listening position. Keep a gap in the mix for a threat outside the player's view.

## Current cues

| Event | Listen for | Source |
| --- | --- | --- |
| Walk, sprint, stop | Each audible footfall lands on the dip. Sprint adds 2 dB and a 1.04 pitch multiplier over the small pitch variation. Pushing a wall should quiet the stride. | [Witch](../../game/characters/witch/witch.gd), [Step](../../game/shared/audio/SFX_Choir_Step.wav) |
| Air and ground | Distinct start and landing transients with no walking cadence in flight | [Takeoff](../../game/shared/audio/SFX_Choir_Takeoff.wav) and [Landing](../../game/shared/audio/SFX_Choir_Landing.wav) in [Witch](../../game/characters/witch/SCN_Witch.tscn) |
| Charge | The first Gather starts Summon. Releasing one wrist preserves another charging wrist. Cancellation clears it. | [Atelier](../../game/characters/witch/atelier/atelier.gd), [Summon](../../game/shared/audio/SFX_Choir_Summon.wav) |
| Launch | Green and violet have individual voices. A joint cast has its own sound. Repeated launches can overlap. | [Witchfire](../../game/shared/audio/SFX_Choir_Witchfire.wav), [Void](../../game/shared/audio/SFX_Choir_Void.wav), [Combined](../../game/shared/audio/SFX_Choir_Combined.wav), [soundscape](../../game/shared/audio/SCN_Soundscape.tscn) |
| Rimebind | The short draw meets Push. The right wrist sounds lower. Follow the spatial crack to the target, then listen for a lighter release on thaw or a heavy break on a frozen kill. | [Draw](../../game/abilities/rimebind/audio/SFX_Rimebind_Draw.wav), [cast](../../game/abilities/rimebind/audio/SFX_Rimebind_Cast.wav), [impact](../../game/abilities/rimebind/audio/SFX_Rimebind_Impact.wav), [thaw](../../game/abilities/shared/frozen/audio/SFX_Frozen_Thaw.wav), [shatter](../../game/abilities/shared/frozen/audio/SFX_Frozen_Death.wav) |
| Grab and defense | Listen for Seize, Crack and a blocked hit. A miss and a kill can share a wrist cue. Check the target separately. | [Focus](../../game/characters/witch/atelier/cast_focus.gd) and [enemy](../../game/characters/enemies/shared/enemy.gd) |
| Room | The [drone](../../game/shared/audio/AMB_Choir_Drone.wav) leaves space for cues to rise and fall | [Game startup](../../game/environments/catacombs/play.gd) |

Rebuild the five 24 kHz ice cues with `python -B tools/rime_audio.py` using NumPy and SciPy, then reimport. Compare both [recorded sequences](../verification.md#rimebind) using Godot movie audio. Listen for a double impact, an orphaned draw after a swap or a thaw after death.

## For new sounds

As a starting point, give a new cast a short preparation, a sustained texture only if the action stays active, then a recognizable release. Add a separate material tail where it says something about the surface. Keep misses lighter than direct hits. Try two simultaneous casts before making a single sound louder. Stop the loop on swap, interruption and defeat. Check the last tail after unpausing.

For a future combat score, try a dark modal phrase against low percussion and distant voices, with space around the enemy windup. Let the rhythm survive a long fight without competing with rapid clicks. Treat that as a direction for an original score. No final battle track is assumed here.

Use [locomotion checks](../../tests/locomotion.gd) for cadence and [wrist playback](../../tests/atelier_motion.gd) for timing. Listen in F5 for clipping, masking, audible loops and mismatched distance. The reference movies are silent and Dummy audio tests cannot judge the mix.

## Rebuilding study sounds

The [Grasp recipe](../../lab/fingers/grasp/sound/bake.py) writes Crack and Seize to [Grasp](../../game/abilities/grasp/sound/). The [Sustained recipe](../../lab/fingers/sustained/sound/bake.py) writes Ignite, Roar and Snuff to [Sustained](../../game/abilities/sustained/sound/). Both overwrite production WAVs. Rebuild in a scratch copy first, compare bytes and keep the import settings including the Roar loop.
