# UI direction

**Keep the enemy visible between the hands.** In [Play](../../game/environments/catacombs/LVL_Main.tscn), place each cue where the player is already looking. A change of aim belongs on the sight. A new grip belongs in the pose. A collection goal can wait until the player opens **K**.

## What stays on screen

- **Center.** The sight pin turns orange over a target, even before firing. [Contact effects](vfx-direction.md) confirm the hit. The charge ring shows the strongest active charge. Leave room to see the Warden brace for a shield bash.
- **Edges.** Match the upper shortcuts to the physical wrists. Witchfire is green on the left (**RMB**), Void violet on the right (**LMB**). Keep the health bar and number low between them. The opening objective and hints disappear when the player wakes the dungeon. The header hides during mouse capture.
- **Panels.** Use the [shared theme](../../game/ui/hud/UI_Choir.tres) and [button, slider and frame scenes](../interface.md). Set short English labels in ivory Cinzel on charcoal, with thin brass borders, a gold focus outline and mint for active controls. Pair color with a symbol or word. Keep text, values, shortcut badges and unlock notices sharp above Retro.

The [Training legend](../../game/ui/hud/UI_GestureTrial.tscn) stays below the wrist hints after the welcome text fades. Hide the meter during the two gesture-only comparisons and restore its current preference in Live. Pause hides the legend. See [controls](../architecture.md#training-ground).

In the separate [Performance Lab](../../lab/performance/README.md), keep the center clear for the crowd. Put setup on the left, live counters above the stage and the trace and results below it. Draw the results table only after measurement so that additional rows cannot inflate later draw counts.

## Give each choice a home

In [Play](../../game/environments/catacombs/play.gd), **Esc** or **F** frees the pointer and pauses the dungeon. Press again to resume. Opening a panel cancels a held cast and frees the pointer. Closing it restores the prior state. A menu click must never launch a spell.

| Key | Current interaction |
| --- | --- |
| **Tab** | Choose spells and gear. The order follows the current spell library. Longer lists scroll per wrist. Dim entries restricted to the opposite wrist. Keep the two help lines and Resume below the choices. In the equipment catalog, Esc backs out to the wardrobe first. |
| **M** | Show discovered tiles. The map stays fixed while the pointer turns. Reveal the gate only once its tile is known. |
| **R** | Tune Dual casting, hand placement, Charged, Grasp, Camera Motion and Retro. The optional DPS meter occupies the upper left during play and hides in menus. Backspace and Reset DPS meter clear the sample without changing either speed. Reset timing restores the defaults for both wrists. Grasp also covers Undertow. Preview charge and lift while enemies stay paused. Camera Motion ends preview. Choose a response profile and close R to test it in Live mode. |
| **K** | Compare 16 [crosshairs](../../game/ui/sights/UI_Sight_Sights.tscn). Hover or focus a tile to see its name, goal and action. **V** switches Retro here and in play. |

**Example.** With C2 New Moon equipped and B2 Evil Eye locked, inspect B2. The lock and Cantor count explain how to earn it. Select B2 for a 15-second trial. Pausing stops the clock. C2 returns when time expires. [Slaying one Cantor](../../game/ui/sights/sight_rewards.gd) unlocks B2. Equipping it is a separate choice. C2 is the fallback for an invalid saved ID.

## Draw a sight that survives Retro

Start with [B2](../../game/ui/sights/art/TEX_Sight_B2.svg). Its paired brass eyelids and violet drop leave room for a pale pin and dark outline. Keep the ID stable, use a transparent 512 × 512 SVG with mipmaps and match the silhouette’s symmetry in [PixelArt](../../game/ui/sights/pixel_art.gd). If the lids close up at play size, widen the gap before brightening the whole eye.

The [room shader](../../game/ui/display/SHD_Retro.gdshader) draws the sight once at output resolution. Native uses the master. Retro samples stroke coverage on a separate grid so larger dungeon pixels cannot move the pin. The [engraving](../../game/ui/display/SHD_Sight.gdshaderinc) takes color from the room and recedes in shadow. Protect the point and its outline in both modes. The HUD still draws the charge ring.

At **100%**, match the same footprint in both modes, 24 px at 720p and 32 px at 1080p. **Size** spans 75–200% in 25-point steps across all designs. Compare the life-size preview beside the slider with the dungeon. Grid swatches stay fixed for comparison.

## What survives a restart

**Godot.** Editor play autosaves tuning, including the equipped ID and shared size, to [data/tuning/TUN_Game.json](../../data/tuning/TUN_Game.json). [Exported builds](../../framework/core/tuning_store.gd) start from authored values and save changes to `user://tuning.json`. [Cosmetic progress](../../game/ui/sights/sight_collection.gd) lives separately in `user://sustained_sights.cfg`. A profile can carry an equipped sight without adding kills.

**Browser Atelier.** Fit gear in Drawings → Gear. Check both wrists in [Game preview](../../tools/hand_axes/README.md#game-preview). The **Godot** indicator means the preview reads live framing and Retro settings. It still uses a static background. Keep one browser address and [export JSON](../../tools/hand_axes/README.md#keep-feedback) before switching addresses or [baking gear](../hand-atelier.md#editing). Verify moving light, sight contrast and spell contact in F5. Browser palettes are authoring tools. A playable dye item remains a proposal.

## Review a change

1. Follow the [guarded input checks](../verification.md#playable-hand-atelier). Open a menu mid-charge, click, press C, close it and interrupt a hold by losing focus. Reject any stray shot. Use disposable profiles for [trial, reload and unlock checks](../verification.md#headless-checks).
2. At 1280 × 720 and 1024 × 768, check keyboard navigation, focus, normal, hover, pressed, hover-pressed and disabled states. Try long labels and watch for clipped text in both modes.
3. Use the [Forward+ comparisons](../verification.md#rendered-checks) at 720p and 1080p. Hold size and framing constant. Compare B2 over a dark corridor, Warden armor and bright Witchfire with Retro off and at 2, 4 and 8 px. Reject a wandering point, a lost outline or ornament that glows in darkness. Aim A1 Pinprick at the Cantor to verify target feedback even on the plain dot.
