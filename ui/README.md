# The Hollow Choir HUD

Open `res://ui/hud.tscn` to see the in-game layout. Open an individual scene to edit a window that starts hidden. All windows and interactive controls are scene instances. Game events change the values on those instances.

| Edit | Resource |
| --- | --- |
| Every button, including the close icon and retry actions | `button.tscn` |
| Normal, hover, pressed, hover-pressed, disabled and focus styles | `choir.tres` → Button |
| Shortcut badge and smaller preset buttons | `choir.tres` → Keycap and Preset |
| Slider caption, value readout and track | `slider.tscn` and `choir.tres` → HSlider |
| Panel border and inset brass rule | `frame.tscn`, inherited by `map.tscn` and `settings.tscn` |
| Header and keyboard hints | `header.tscn` and `hints.tscn` |
| Health gradient and reticle | `health.tscn` and `reticle.tscn` |
| Victory and defeat layout | `outcome.tscn` |

On a button instance, set **Text**, **Icon**, **Key Text**, **Key On Right** and **Toggle Mode** in the Inspector. An empty **Key Text** hides the shortcut badge. For a toggle, enable **Button Pressed** to preview its active style. Sliders expose their range, step, default value, caption and suffix. The dither slider stores a fraction and displays a percentage.

The HUD sits on CanvasLayer 10. Only buttons and sliders receive pointer input. Open the HUD root Inspector to edit sight colors and result titles. The map uses X and Z grid coordinates, with negative Z at the top. Only discovered squares are painted and the exit stays hidden until its tile is known.

The bundled Cinzel SemiBold font uses the SIL Open Font License in `fonts/Cinzel-OFL.txt`.
