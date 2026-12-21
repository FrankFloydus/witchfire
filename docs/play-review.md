# Play review

## Controls

Start [Play](../game/environments/catacombs/LVL_Main.tscn) with F5. The same dungeon opens from the Play shortcut. Run with a captured mouse and Quick Cast on both wrists. Hold both buttons for two separate attacks. Only C charges both hands together. Try [Dual Casting](cast-authoring.md#dual-casting-trial) in R with the DPS meter enabled. Backspace clears measurements without changing the rhythm or stopping held casts. Face the practice target on the right before the first movement or cast. Turning back toward the corridor wakes the enemies. Esc or F releases the pointer and pauses play. Clicks in menus never cast. Tab opens the [spell and gear picker](hand-atelier.md). Play starts in Ragged Violet. Shift + wheel up advances through bases and then legendaries. Shift + wheel down reverses. L cycles legendaries. Shift + L hides or restores the robe. K opens 16 sights with a shared, autosaved Size slider. V switches Retro. R opens Dual Casting, Charged, Grasp, Retro and hand position. Use Preview to adjust the active camera while enemies remain paused. Grasp also covers Undertow. Preserve [project tuning](../data/tuning/TUN_Game.json) and local unlocks.

The web Atelier remains the fitting and export tool. The in-game wrist component is always in Play. The old B switch and separate play scenes were retired after revision `0d917c1`. Run [the input checks](../tests/play_input.gd), [cast camera checks](../tests/play_camera.gd) and [gameplay checks](verification.md) with the capture guard.

## Training

**Training Ground** opens directly in [LVL_PracticeHall.tscn](../game/environments/training_ground/LVL_PracticeHall.tscn). Edit this scene and use F6. It contains the hall, player and 11 practice targets before Play. The old LVL_TrainingGround.tscn link inherits this scene. Keep the four stations editable. Use Backspace between DPS samples. In Live compare 5 to [7 · Level Push Frost](../data/abilities/AB_LevelPushFrost.tres). The shared pressure wave hits each body once. The new trial adds Rimebind's 2.4 s freeze through [On Hit](cast-authoring.md#on-hit-effects). Check the same three frozen targets at Quintet. F5 has no new binding. Ordinary bolts retain direct hits. See [room and controls](architecture.md#training-ground) and [checks](verification.md#training-ground).

**Reference gestures · F6 only.** Tap U or I for an underhand throw, 8 for Double Crush and 9 for Stretch. Start with Z to isolate the wrists. Compare the [key beats](creative/animation-direction.md#reference-gesture-trials) with sleeves, including at the limits of extension. The Live payloads are timing references. These trials await owner review.

**Paired gesture trial · F6 only.** Keep Twin Push and Hold Push (1 and 2) with the rising stroke. The owner approved Level Push (5 tap, 6 hold) with a 250 ms draw, a 167 ms arm drive and 203 ms at full reach. Preserve the hand tracks when testing camera feedback. Camera motion is a separate trial. Grasp Push (3) joins a fist to Twin. Seal Push (4) combines a quick vertical left palm turn and right Ward with its original short exit. Z cycles Live, Hands only and Hands 40% between gestures. C still charges the orb. The decision on a modular library awaits owner review. See [motion direction](creative/animation-direction.md#paired-gesture-studies).

## Camera

**Cast camera trial.** In R select Camera Motion, then Quick Cast, Level Push or Charged Push. Close R and test either wrist in Play or 5 and 6 in F6 Live. The same [profiles](architecture.md#tuning) persist across scenes. Preserve both the independent aim and the approved 5/6 wrist tracks. Review camera strength separately. [Combat balance lab](balance-lab.md) records measured Quick Cast results and a plan for testing build and encounter changes. Mass simulation remains a proposal.

## Casting

**Casting phase 1 · integrated in Play.** Edit the [ordered library](../data/catalogs/CAT_Play.tres) and [per-spell resources](cast-authoring.md) for wrist rules, gestures, markers, origins, hand effects, camera and cues. The [Quick Fist trial](../data/abilities/AB_QuickFist.tres) reuses Grasp poses without a grab. Preserve the current three-entry list. The [full regression library](../tests/full_casts.tres) covers the longer catalog separately. [Shared hit resolution](architecture.md#combat) now traces player projectiles, waves and sustained ticks. [Check both contact tests](verification.md#hit-resolution). Apply Frozen inherits the shared status duration unless overridden. The victim owns its timer. Existing interruption and death rules remain.

## Rimebind

**Rimebind · playable trial, awaiting owner review.** Start F5 with both Quick Casts. Use Tab to select Rimebind. With the current shortlist, E then left click fires right-hand ice, Q then right click fires left-hand ice. The owner chose the Quick Cast animation. Push releases one dart per press. Watch the tip converge on the sight, then let the Warden and Cantor thaw or finish a frozen target with the other wrist to see it shatter. Compare both modes with V. See [spell design](creative/spell-design.md#rimebind) and [checks](verification.md#rimebind). Snap is retired. Keep its source poses, fittings and legacy tests for archive compatibility.
