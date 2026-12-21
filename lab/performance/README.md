# Performance Lab

Open [performance_lab.tscn](performance_lab.tscn) in Godot and press **F6**. The first experiment measures simultaneous Shatter deaths in a fixed hall. The initial formation has ten Wardens and ten Cantors. The pointer stays free. F5 and Training keep their own controls, tuning and effect lifetimes.

## Run a comparison

1. Set **Enemies** (1–50), enemy type, camera distance and **Waves per mode** (1–5). Keep the window size and rendering options fixed. **V** toggles the Retro post-process. Lights and SFX switch the death flashes and spatial cracks independently. Sound starts off. Enabling SFX plays all voices with each one's gain divided by the number of simultaneous deaths.
2. Press **C** for **Compare 4 Modes**. The lab discards existing pools, runs one preparation wave per particle density, then records Base, Pool, Budget and Both. The next repetition reverses the order. The two preparation waves never enter the results. Allow about 29 seconds for one pass or 67 seconds for three.
3. Click a result row to inspect that mode's latest wave. **Export CSV** saves one row per completed measurement under `user://` and reveals the file in the system file manager. Preview changes preserve the last exportable dataset and its settings. Starting another run replaces it.
4. For a first-use check, press **Reset**, set **Object Pooling** and **Dynamic Budget** as desired and press **R**. Run uses only those settings and skips preparation. Try two waves to see creation and reuse in the CSV. Reset releases retained effects and clears samples. Restart the scene for a fresh process, since Reset keeps loaded resources.
5. **Esc** stops the series, drops its unfinished wave and releases the pools. Resizing during a run also stops it. Completed rows remain exportable. The lab requests uncapped rendering and disables VSync during a series, then restores the previous settings.

## What changes

| Mode | Death instances | Slivers and powder for 20 enemies |
| --- | --- | --- |
| Base | Create and free | 20,000 |
| Pool | Reuse | 20,000 |
| Budget | Create and free | 5,000 |
| Both | Reuse | 5,000 |

The [Shatter experiment](shatter_bank.gd) runs the existing [frozen death scene](../../game/abilities/shared/frozen/shatter/VFX_Frozen_Shatter.tscn). Each batch shares at most 5,000 particles when budgeting is on. Each victim gets the smaller of 1,000 and the whole part of 5,000 divided by the victim count. Large slivers thin out more slowly than powder. For 20 deaths, each burst changes from 104 slivers and 896 powder particles to 52 and 198. Body plates, camera, formation, flash and audio settings stay the same. Seeds follow victim order.

**Trial decision.** Test reuse and particle density independently before changing Play. The cap responds to simultaneous deaths, without using previous frame times. Two local pools keep different emitter buffer sizes separate. Each retains up to 50 instances. A comparison with 20 enemies ends with 40 idle effects. Unpooled waves bypass both pools. No enemy pooling, global warm-up, sound manager or shared light budget is involved.

## Read the measurements

The [stage](stage.tscn) rebuilds the same actors without pursuit. It settles for 0.45 s, applies the enemies' freeze for a fixed 2.4 s and waits 0.90 s. The fixed hold keeps future spell tuning from shifting the thaw into this test. Lethal hits then fire in one frame through the enemies' death signals. The [runner](lab.gd) observes 3.2 s of debris and another 0.20 s for cleanup. The report excludes staging, freezing, result formatting and group respawn.

- **Kill ms** measures the wall-clock interval from the frame issuing all lethal hits to the next process callback. The CSV separates synchronous hit dispatch from the full frame and records the median frozen frame as a reference.
- **P95 ms** is the 95th percentile of subsequent frame times through cleanup. **Peak ms** is the slowest frame including the kill. The table shows medians of these values across completed waves. Reused is the count for the last wave. The graph preserves the largest sample per pixel, with guides for 60 and 120 Hz.
- **Live counters** above the scene show recent FPS and frame time, viewport GPU time, draw calls, Godot static memory in MiB, active effects and retained effects. The top strip returns to the preview after a run. Memory covers the process and excludes dedicated VRAM.
- [CSV details](measurements.gd) include cleanup peak, intervals exceeding 16.67 ms, renderer CPU and GPU P95 when available, maximum draw calls, display settings, resolution, device and engine version. Renderer counters can lag the event. Compare like-for-like runs on the same machine and inspect individual peaks before drawing conclusions.

See [verification](../../docs/verification.md#performance-lab) for functional checks and real-time capture. These trials isolate the burst. A full encounter also pays for AI, attacks, hit resolution and other scene activity.
