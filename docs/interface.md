# The Hollow Choir HUD

Open `res://game/ui/hud/UI_Hud.tscn` to see the in-game layout. Open an individual scene to edit a window that starts hidden. All windows and interactive controls are scene instances. Game events change the values on those instances.

Training adds the [paired gesture legend](../game/ui/hud/UI_GestureTrial.tscn) under HUD. Adjust slot names with the practice hall's `paired_slots` array. Z cycles comparisons between gestures. A new session starts in Live.

| Edit | Resource |
| --- | --- |
| R → Dual casting and live meter | [Cast timing](../game/ui/hud/UI_CastTiming.tscn) and [Cast meter](../game/ui/hud/UI_CastMeter.tscn) |
| Every button, including the close icon and retry actions | `UI_Button.tscn` |
| Normal, hover, pressed, hover-pressed, disabled and focus styles | `UI_Choir.tres` → Button |
| Shortcut badge and smaller preset buttons | `UI_Choir.tres` → Keycap and Preset |
| Slider caption, value readout and track | `UI_Slider.tscn` and `UI_Choir.tres` → HSlider |
| Crosshair Size, preview and collection | [UI_Sight_Sights.tscn](../game/ui/sights/UI_Sight_Sights.tscn) and [PlaySights](../game/ui/sights/play_sights.gd) |
| Hand height, inward angle, spacing, reset and save status | [UI_HandSettings.tscn](../game/ui/hud/UI_HandSettings.tscn) |
| Panel border and inset brass rule | `UI_Frame.tscn`, inherited by `UI_Map.tscn` and `UI_Settings.tscn` |
| Header and keyboard hints | `UI_Header.tscn` and `UI_Hints.tscn` |
| Health gradient and reticle | `UI_Health.tscn` and `UI_Reticle.tscn` |
| Victory and defeat layout | `UI_Outcome.tscn` |

On a button instance, set **Text**, **Icon**, **Key Text**, **Key On Right** and **Toggle Mode** in the Inspector. An empty **Key Text** hides the shortcut badge. For a toggle, enable **Button Pressed** to preview its active style. Sliders expose their range, step, default value, caption and suffix. The dither slider stores a fraction and displays a percentage.

The HUD sits on CanvasLayer 10. Only buttons and sliders receive pointer input. Open the HUD root Inspector to edit sight colors and result titles. The map uses X and Z grid coordinates, with negative Z at the top. Only discovered squares are painted and the exit stays hidden until its tile is known.

**R → Camera Motion** opens the [profile panel](../game/ui/hud/UI_CameraMotionPage.tscn) for Quick Cast, Level Push and Charged Push. Switch profiles under Hand position. Kick, Lens, Shake, Axes and Hit edit the selected response. Global amount applies to all three. Reset profile preserves that amount. Opening the page ends the old lens preview. Close R and cast to try the changes. See [field meanings and storage](architecture.md#tuning).

In the [F6 Training Ground](play-review.md#training) keep the gesture legend clear of the DPS meter. Z cycles Live, Hands only and Hands 40%. The gear book keeps its own number shortcuts.

**R → Hand position** shares height, angle and spacing across the classic and Atelier wrists. F5 and F6 save edits to [the project profile](../data/tuning/TUN_Game.json). The [Game preview](../tools/hand_axes/README.md#game-preview) reads these settings even while playback is paused. Use Expressive idle to see the complete adjustment.

The bundled Cinzel SemiBold font uses the SIL Open Font License in `fonts/Cinzel-OFL.txt`.
