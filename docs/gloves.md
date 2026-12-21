# Fingerless gloves in Play

Use this procedure for Kidskin Gloves (`kid`), Mourning Lace (`lace`), Serpent Gloves (`scale`), Chapel Gloves (`chapel`) and future fingerless models. Start with `python -B tools/wf.py brief gloves` from the repository root. The [game](../game/environments/catacombs/LVL_Main.tscn) uses the [Godot Atelier](../game/characters/witch/atelier/SCN_Witch_Atelier.tscn). Glove fitting lives in its paint pass.

**The bare painting owns the anatomy.** Earlier full-hand glove paintings could move the wrist or introduce a second set of fingers, especially on Mourning Lace. A glove changes RGB inside the moving hand. Preserve its alpha, pose, finger gaps, exposed tips, plum claws, paint and mint left or violet right rim. Cover the proximal phalanx of each visible finger. Check folded fingertips wherever they overlap the fabric.

**Keep Linen Wraps (`linen`) intact.** The 15 original poses use five paintings and an actions atlas through `GLOVE_FRAMES` and `ACTIONS`. It participates in equipment tests and needs a visual check. The overlay pixel tests cover only the four models above. Never use Linen's sheets as a template for a new model.

[Rendered comparison of the four overlays](images/glove-overlay.png) · Rest, Push and Turn Palm on the left hand. This is a technical reference for placement. Artistic approval is separate.

## Add a model with the existing cut

1. Choose a stable lowercase ID. Add `TEX_Glove_<PascalCaseId>_Idle.png` under [gloves](../game/characters/witch/atelier/gloves/) and import it in Godot. Use [Mourning Lace](../game/characters/witch/atelier/gloves/TEX_Glove_Lace_Idle.png) for registration. Supply just the textile or embroidery on transparency in the same square frame. Keep skin, nails, outline and colored rim out of the motif. Existing non-Linen files such as `TEX_Glove_Lace_Actions.png` are legacy assets. The runtime samples only the Idle motif for these models.
2. Place the dorsal detail at (249, 351) in 627 × 627 coordinates. The across axis is (0.816, 0.578) and the wrist-to-knuckle axis is (0.578, −0.816). Keep identifying details within ±41 across and ±70 along. The panel fades out at ±59 and ±94 respectively. If the source is twice that size, double the pixel measurements.
3. Add the ID and `[fabric, thread]` colors to `MATERIALS` in [hand_paint.gd](../game/characters/witch/atelier/paint/hand_paint.gd). For example, Lace uses `[Color("57243d"), Color("d6b68e")]`. Fabric covers the whole cut, including palms. The motif covers only the center of the back of the hand.
4. Register the stable ID and display title in Models on [CAT_Gloves](../data/catalogs/CAT_Gloves.tres). Order controls **Y** cycling and the initial **H** choice. Paint and per-pose fits stay separate. [setup_gloves](../game/characters/witch/atelier/equipment_picker.gd) builds the buttons. Verify the [grid](../game/characters/witch/atelier/SCN_Witch_Picker.tscn) still fits at 1280 × 720.
5. Add the ID to `GLOVES` in [glove_overlay.gd](../tests/glove_overlay.gd) and update `IDS` and `TITLES` in [atelier_gloves.gd](../tests/atelier_gloves.gd). Update the comparison row allocation (currently four), counts and any last-item or wraparound expectations. The selector test currently assumes Chapel comes last and checks `TEX_Glove_Chapel_Idle.png` during Ward. Preserve a specific Ward cut and motif check even if the order changes.

## Fit a pose or repair an opening

1. Find the exact pose ID in [pose_data.gd](../game/characters/witch/atelier/paint/pose_data.gd) under `ART`. Trace the left bare painting, for example [Rest](../game/characters/witch/atelier/art/TEX_Witch_Rest_L.png). Divide native 1254 × 1254 pixel positions by two. The 627 × 627 frame starts at top left with X right and Y down. Ignore camera crop, wrist offsets, zoom and equipment. Both hands use this one drawing.
2. In [glove_cuts.gd](../game/characters/witch/atelier/gloves/glove_cuts.gd), each `CUTS[pose]` holds an SVG path and `Vector4(wrist_x, wrist_y, knuckle_x, knuckle_y)`. Trace the openings across the first finger segments. Route the seam behind curled tips. Leave it open so `WRIST` can append the common wrist edge and close the shape. The hand alpha supplies the outer contour.
3. Keep the path in global drawing coordinates inside `viewBox="90 104 424 424"`. The [shader](../game/characters/witch/atelier/paint/SHD_Gloves.gdshaderinc) subtracts (90, 104) and divides by 424. Mask alpha controls coverage. Red selects fabric, green binding, blue stitches and black the dark seam. Allow room for the 9-unit outer stroke.
4. Mark the wrist and knuckles down the center of the dorsal panel. Rest uses `Vector4(190,445,302,281)`. The shader maps that span to 184 units. Use `Vector4.ZERO` to hide the ornament when the back faces away, as in `turn_edge`, `turn_palm`, `palm_closing` and `palm_closed`.
5. Restart Play after edits. `mask_for` caches one raster per pose. A shared cut affects **all four materials**. For a future model-specific cut, key both the lookup and cache by model and pose and retain the shared fallback.
6. When adding a pose, register visible claw centers in `NAILS` on the bare 627-unit tile. Update the pose-count guard, atlas capacity, flexed list and expected totals in the pixel test. The last of the 16 atlas cells currently holds right Rest. Validate each new sample on bare before judging a glove.

## Diagnose a mismatch

[hand_paint.gd](../game/characters/witch/atelier/paint/hand_paint.gd) loads the motif once on equip. `_fit_glove` binds the pose mask, panel axis and colors on both equip and pose changes. In [SHD_Paint.gdshader](../game/characters/witch/atelier/paint/SHD_Paint.gdshader), `read_skin` receives coordinates already resolved for handedness and motion. Keep `ink.rgb = fingerless(ink.rgb, p * .5)` there. [fingerless](../game/characters/witch/atelier/paint/SHD_Gloves.gdshaderinc) uses the original skin brightness for relief and protects the rim.

| Symptom | First check |
| --- | --- |
| Shifted hand, new outline, filled gaps or duplicate finger | Check `wraps`, alpha writes and full-hand texture sampling. Compare the same bare frame before touching any wrist or gear offsets. |
| Seam slides during a cast or only the right side fails | Check the moving local coordinates. Apply the right-hand reflection only once. |
| A folded tip or claw is covered | Inspect the pose path and stroke width with the bare tile beside it. Preserve valid nail samples. |
| Embroidery drifts or appears on the palm | Check the panel endpoints, zero case and Rest motif registration. |
| A single fabric is blank | Check the ID, import, motif alpha and colors. Verify the mask on a second model. |

## Run the checks

Use PowerShell at the repository root with `$env:GODOT` pointing to the Godot 4.8 console executable. Complete the [project import](verification.md#headless-checks) first. Use a graphical session for the checks below. Headless rendering cannot validate these pixels.

```powershell
$checks = 'glove_overlay', 'atelier_gloves', 'atelier_motion', 'hand_cast_fx'
foreach ($check in $checks) {
    & $env:GODOT --minimized --rendering-method forward_plus --resolution 1280x720 --path . --fixed-fps 60 --audio-driver Dummy --script "res://tests/$check.gd" -- --test-no-mouse-capture
    if ($LASTEXITCODE -ne 0) { throw "Failed $check" }
}
```

- **[glove_overlay](../tests/glove_overlay.gd)** renders both hands through Paint in a transparent viewport at half drawing resolution. Each glove is compared to bare at identical motion. Require zero alpha-byte differences at every pixel. The current matrix has 15 poses × 2 hands × 4 models = 120 static views. Rest, Channel, Turn Palm, Push and Ward Seal add 40 samples with fixed finger flexion and Paint Retro enabled.
- **F6 gesture checks** include the closed triangle on 0 and the follow-through on U/I. Sample the glove in the same source coordinates as each articulated finger. Check ring and cuff motion independently. The static matrix above does not cover these stretches.
- **Static claws** must match bare in all RGBA channels. The 58 visible centers and their reflections each cover 3 × 3 pixels. That gives 1,044 sampled pixels per model. The bare check requires opaque dark plum pixels. The flexed pass skips nail comparisons even when its log prints zero.
- **Visible fabric** requires more than 1,000 candidate pixels per hand and a change on more than 10% of them. Candidates have `y < 425`, alpha 255 and red at least 85. A change means the sum of absolute RGB byte differences is at least 18. This catches an invisible overlay.
- **[atelier_gloves](../tests/atelier_gloves.gd)** checks cycling, menu layout and equip state on both hands. **[atelier_motion](../tests/atelier_motion.gd)** checks wrist playback and timing. **[hand_cast_fx](../tests/hand_cast_fx.gd)** checks glove texture binding and spell effects. Require zero errors in all four tests.

The recorded Godot 4.8 Forward+ run on 2026-12-21 passed all four checks with zero silhouette and sampled nail differences. The smallest measured skin change was 32.9%. This observation can vary by material and renderer. The test threshold remains 10%.

## Review before delivery

For in-game evidence, inspect `proof/hand_axes/glove-study/game/` from `hand_cast_fx`. The ID files show all five pairs at rest with jewelry. Compare `both.png`, `both-bare.png` and `both-alt.png` for the held charge with the last model, gloves off and the opposite Retro setting. These captures are taken at different times in the loop. Use the matched viewport renders for exact pixel comparisons.

1. Inspect `proof/glove_overlay/bare.png` alongside `kid.png`, `lace.png`, `scale.png` and `chapel.png` in that folder. Each sheet shows 15 left poses in `ART` order and right Rest at bottom right. Inspect `comparison.png` for the three representative crops. Reruns replace proof files. Keep the linked reference separate and update it only after reviewing the differences.
2. In **F5**, use **Tab** for Wardrobe, **Y** to cycle and **H** to compare bare with the last pair. A fresh game starts with jewelry hidden and the robe visible. Press **Shift+L** once for the isolated comparison. Then press **G** and **Shift+L** to repeat with both visible. Compare both wrists at normal scale with **V** toggling Retro. Include Linen in this visual pass.
3. Watch Grasp Curl and Crush for covered tips, Turn Edge through Palm Closed for seams across the palm, Snap for thumb and middle-finger separation, Ward on return and **C** during charge for sliding fabric. Check moving nails, rim light and gaps in both directions. The pixel test samples fixed poses without the game camera or final post-processing.
4. Record the model, side, pose or clip and frame, Retro state and paired bare/equipped evidence for failures. Fix the responsible layer, rerun the matrix and repeat the failing transition. Keep artistic judgments separate from passing geometry checks.
