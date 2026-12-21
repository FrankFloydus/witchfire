# Earlier Witch hands

Use this [rig](../game/characters/witch/hands/) for the legacy studies. For Play see [Atelier](hand-atelier.md).

Instance `SCN_LegacyHand_Hands.tscn` under a CanvasLayer. The full-rect Control ignores mouse events. The game supplies input and owns projectiles. Connect the `fired(kind)` signal and read `get_launch_position(kind)` in that callback for the launch point in canvas coordinates.

## Editing the gesture

| Gesture | Scene and player | Library | Clip | Length |
| --- | --- | --- | --- | --- |
| Left hand, green Witchfire | `SCN_LegacyHand_LeftHand.tscn` â†’ AnimationPlayer | `game/characters/witch/hands/animation/ANL_LegacyHand_Animation_Left.tres` | `cast` | 0.30 s |
| Right hand, violet Void | `SCN_LegacyHand_RightHand.tscn` â†’ AnimationPlayer | `game/characters/witch/hands/animation/ANL_LegacyHand_Animation_Right.tres` | `cast` | 0.30 s |
| Form the sphere | Both hand players and `SCN_LegacyHand_Hands.tscn` â†’ Convergence | Both hand libraries and `game/characters/witch/hands/animation/ANL_LegacyHand_Animation_Orb.tres` | `charge` | 0.83 s |
| Two-handed thrust | Both hand players and Convergence | All three libraries | `release` | 0.35 s |

Open a hand scene, select AnimationPlayer, choose a clip and scrub the timeline. Wrist tracks control rotation, position and uniform scale. The discrete Paint material track switches between Rest, Clasp, Push and Channel. The heat track controls fire and reflected light. The reach track removes walking sway and screen-width compensation at full extension. Move the ReleasePoint child under Wrist to adjust where that hand launches.

The orange **Release** marker defaults to 0.115 s. Each individual cast has its own marker and method track. Convergence controls the shared event for the combined spell, so the two hands fire one shot together. The player emits the event after Godot applies the current pose. A shot moved into the recovery phase leaves from the hand's position at that time.

Move the orange marker to change launch timing on the next play. The arm movement and clip length stay fixed. For a combined release, use the marker on Convergence. The sphere stays in view until that event. If you remove the marker or turn off **Follow Release Marker**, the method key sets the time. The visibility key in the sphere clip gives a preview of the default launch in the editor.

## Runtime controls

- `play_cast(&"void")` and `play_cast(&"witchfire")` can overlap. A hand can queue one repeat while waiting for its own release, even if the marker is on the last frame.
- `begin_charge()` gathers both hands. `release_charge()` preserves the partial or full sphere size until launch. `play_cast(&"combined")` launches a full sphere directly.
- `cancel_charge()` clears pending gestures and restores idle. `set_motion(amount)` accepts zero to one.

The hand sheets, relief maps and eight-frame flame atlas are in `art/`. Each hand has its own editable material in `materials/`. The channel sheet and the three ordinary poses share a 512-unit wrist coordinate system in `SHD_LegacyHand_Materials_Hand.gdshader`. The held sphere has its own `MAT_LegacyHand_Materials_Plasma.tres` material.
