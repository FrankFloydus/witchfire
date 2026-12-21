# The Hollow Choir HUD

Open `res://ui/hud.tscn` to see the in-game layout. Open an individual scene to edit a window that starts hidden. All windows and interactive controls are scene instances. Game events change the values on those instances.

Training adds the [paired gesture legend](gesture_trial.tscn) under HUD. Adjust slot names with the practice hall's `paired_slots` array. Z cycles comparisons between gestures. A new session starts in Live.

| Edit | Resource |
| --- | --- |
| R → Dual casting and live meter | [Cast timing](cast_timing.tscn) and [Cast meter](cast_meter.tscn) |
| Every button, including the close icon and retry actions | `button.tscn` |
| Normal, hover, pressed, hover-pressed, disabled and focus styles | `choir.tres` → Button |
| Shortcut badge and smaller preset buttons | `choir.tres` → Keycap and Preset |
| Slider caption, value readout and track | `slider.tscn` and `choir.tres` → HSlider |
| Crosshair Size, preview and collection | [sights.tscn](sights/sights.tscn) and [PlaySights](sights/play_sights.gd) |
| Hand height, inward angle, spacing, reset and save status | [hand_settings.tscn](hand_settings.tscn) |
| Panel border and inset brass rule | `frame.tscn`, inherited by `map.tscn` and `settings.tscn` |
| Header and keyboard hints | `header.tscn` and `hints.tscn` |
| Health gradient and reticle | `health.tscn` and `reticle.tscn` |
| Victory and defeat layout | `outcome.tscn` |

On a button instance, set **Text**, **Icon**, **Key Text**, **Key On Right** and **Toggle Mode** in the Inspector. An empty **Key Text** hides the shortcut badge. For a toggle, enable **Button Pressed** to preview its active style. Sliders expose their range, step, default value, caption and suffix. The dither slider stores a fraction and displays a percentage.

The HUD sits on CanvasLayer 10. Only buttons and sliders receive pointer input. Open the HUD root Inspector to edit sight colors and result titles. The map uses X and Z grid coordinates, with negative Z at the top. Only discovered squares are painted and the exit stays hidden until its tile is known.

**R → Camera Motion** opens the [profile panel](camera_motion_page.tscn) for Quick Cast, Level Push and Charged Push. Switch profiles under Hand position. Kick, Lens, Shake, Axes and Hit edit the selected response. Global amount applies to all three. Reset profile preserves that amount. Opening the page ends the old lens preview. Close R and cast to try the changes. See [field meanings and storage](../docs/architecture.md#tuning).

**R → Hand position** shares height, angle and spacing across the classic and Atelier wrists. F5 and F6 save edits to [the project profile](../game/tuning.json). The [Game preview](../tools/hand_axes/README.md#game-preview) reads these settings even while playback is paused. Use Expressive idle to see the complete adjustment.

The bundled Cinzel SemiBold font uses the SIL Open Font License in `fonts/Cinzel-OFL.txt`.
