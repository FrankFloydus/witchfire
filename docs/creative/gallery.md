# Visual library · The Hollow Choir

**[Open the local reference player](reel.html)** · [Retro video](../images/creative/retro.mp4) · [Native video](../images/creative/native.mp4)

In a local checkout, open `docs/creative/reel.html` in a browser with H.264 support. No server or Atelier build is required. Choose a study, press Space, step with ← or → and press V to switch recordings at the same time. Slow playback to ¼× to study a grip. Frames are zero-based at 60 fps. Two separate renders share an input schedule. Particle patterns and torch flicker can vary. Use PNGs for edges and the movies for timing.

These are observed examples from the playable dungeon at revision `6200da4` with the project tuning at capture. Each entry identifies one property worth preserving. The examples include unfinished art and test abilities. They confer no blanket approval.

**Separate playable trial** · Rimebind uses the Quick Cast drawing. Check [tip and wake](../images/rime-flight.png), [both frozen silhouettes](../images/rimebind.png) and [shatter in Retro](../images/rime-shatter.png). Follow the [Rimebind recording steps](../verification.md#rimebind) to compare the same moments. The earlier reference movies predate this trial.

| Frames and still | What to borrow | What to check | Source |
| --- | --- | --- | --- |
| 0–22 · [Entrance](../images/creative/015.png) | The arch frames two different silhouettes above the moving wrists. | Keep an open aiming corridor between both hands. Check cold rim light against torchlight. | [Dungeon](../../game/environments/catacombs/SCN_Dungeon.tscn) and [hands](../../game/characters/witch/atelier/paint/SHD_Paint.gdshader) |
| 23–69 · [Witchfire](../images/creative/041.png) | The fingers spread as the green core leaves. The trailing fragments separate from the moving light. | Check the first flash at the wall and the residual surface. Watch for washed-out fingers. | [Bolt](../../game/abilities/witchfire/VFX_Witchfire_Bolt.tscn) · [material layers](vfx-direction.md) |
| 70–119 · [Void](../images/creative/083.png) | A violet launch reads against warm stone. | Compare the flash and fading debris with green at the same angle. The [surface study](../images/impacts-surfaces.png) isolates corners. | [Void impact](../../game/abilities/void/VFX_Void_Impact.tscn) · [surface response](../scorch.md) |
| 120–252 · [Charged](../images/creative/194.png) | One shared volume, two colored edges. Tension continues after the power cap. | Step over release at 200 and watch both palms open. Reserve a peak for launch. | [Wrist playback](../../game/characters/witch/atelier/wrist_motion.gd) · [cast camera](../../game/characters/witch/camera/cast_camera.gd) |
| 253–339 · [Sustained](../images/creative/286.png) | A short pulse becomes a directional stream with a persistent endpoint. | Separate the moving muzzle, world-space jet and stationary impact. Check cleanup at 310. | [Focus](../../game/characters/witch/atelier/cast_focus.gd) · [markers](spell-design.md#read-the-markers) |
| 340–429 · [Grasp](../images/creative/376.png) | A tap on the right winds violet bonds around a recoiling Warden. | Track the feet, the ground shadow and the closing fist separately. | [Reaction](enemy-direction.md#how-the-grip-works-in-play) |
| 430–549 · [Undertow](../images/creative/489.png) · [native](../images/creative/489-native.png) · [crush](../images/creative/515.png) | Palm up holds the weight. Release at 505 leads into closure. | Step 513–518. Check the chest burst against the fist. The generic death debris has a separate lower origin. | [Captive](../../game/abilities/grasp/binding/grasp_captive.gd) · [hand motion](animation-direction.md) |
| 550–669 · [Ossuary](../images/creative/595.png) | Raising Ward exposes more of the skull detail. | Identify the relic before judging socket light. Compare against the idle right wrist. | [Ossuary](../../tools/hand_axes/ossuary.js) |
| 670–789 · [The Adder’s Vigil](../images/creative/715.png) | Same sign and camera, different cloth, amber focal points and staggered eye behavior. | Note the lower crop. Inspect a longer loop in F5 for occasional blinks. | [Vigil](../../tools/hand_axes/vigil.js) · [legendary controls](../robe-effects.md) |

Use the [glove comparison](../images/glove-overlay.png) when checking anatomy. Treat historical stills such as the [earlier charge](../images/charge.png) as evidence of lighting and composition only.

## Reproduce the sequence

The [capture script](../../tools/creative_reel.gd) starts Play with a memory copy of [project tuning](../../data/tuning/TUN_Game.json), the no-capture guard and encounter wake disabled for repeatable staging. It restarts the entrance for each grip and the clothing comparison. The script drives the real wrist handlers directly. This isolates animation and effects from pursuit and manual input. The test guard keeps the pointer free, so the top controls remain visible here. [The HUD](../../game/ui/hud/hud.gd) hides them during captured aim in F5. The recording cannot certify aiming under pressure, AI behavior or audio.

After [import](../verification.md#headless-checks), set `$env:GODOT` to the Godot 4.8 console executable in PowerShell at the repo root. For a light check, run the first command inside the loop with only `--test-no-mouse-capture` after `--`. This writes selected PNGs under `proof/creative/retro/`. Add `--native` for the other pass. For both full movies allow about 2 GB of temporary space and install FFmpeg with libx264.

```powershell
foreach ($mode in 'retro','native') {
    $flags = @('--test-no-mouse-capture','--movie')
    if ($mode -eq 'native') { $flags += '--native' }
    & $env:GODOT --minimized --rendering-method forward_plus --resolution 1280x720 --path . --fixed-fps 60 --audio-driver Dummy --script res://tools/creative_reel.gd -- @flags
    if ($LASTEXITCODE) {throw 'capture'}
    ffmpeg -v error -y -framerate 60 -start_number 0 -i "proof/creative/$mode/%03d.png" -frames:v 790 -c:v libx264 -pix_fmt yuv420p -g 30 -crf 21 -movflags +faststart "proof/creative/$mode.mp4"
    if ($LASTEXITCODE) {throw 'encode'}
}
```

Verify 790 frames in each movie and compare the selected stills before promoting anything. The script writes only to ignored proof files. To refresh this library deliberately, copy the reviewed videos and selected Retro PNGs to `docs/images/creative/`, copy native frame 489 as `489-native.png` and update the revision and frame observations here. If the timeline changes, update the chapter offsets in the player and frame count in the encoder together. Preserve earlier evidence until the change has been reviewed.
