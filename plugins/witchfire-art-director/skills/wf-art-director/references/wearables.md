# Witchfire fitting recipe

Work under `lab/ring/` in the checkout. Use `wardrobe_trial.tscn` for the full set and `guide.tscn` for left middle calibration. Keep `player/hands/art/` untouched. The hand is painted in 2D. Each painted pose has a local approximation of the bone and skin surface. Clothing and ink go into that surface before the hand receives light.

## Establish a finger slot once

1. Inspect `docs/images/fitting.png` and `docs/images/kit-match.png`. Use `docs/images/ring-compare.png` to see the original emerald. The matching test uses six Domani stones. Identify the thumb first. The hand on the player's left has the green rim. X grows inward from each outer edge. Measure Y from each pose's top. See [the pose table](hands.md) for offsets. For Channel use the native 1672 × 941 pixels, never the displayed size.
2. Select `slots/left.tres` or `slots/right.tres`. The middle, index and thumb have independent fits. In the corresponding fit set `base` at the first knuckle and `tip` at the next joint on the same straight segment. A bent nail gives the wrong axis. Set `at` to slide from base to tip. Match band centre before sizing.
3. `wrap.x` is the radius in native pixels. `wrap.y` rolls the face around that axis, with zero looking at the camera. `wrap.z` tilts the cylinder in depth. Check which rim of the band shows and which side of the finger carries the setting. The thumb needs its own axis. Compare each hand separately. Draw the long axis of the face along the bone and foreshorten its width on the turn.
4. `middle_fit.gd` and `finger_projection.gdshaderinc` share this basis. Keep the centre plate rigid and let thin side ornamentation wrap. In Channel, draw the middle behind the near index, then the thumb. Inspect each `behind_*` mask. The source painting moves the stone to the index in this pose. Never follow it there.

## Make another design

Read a single prompt with `python tools/wf.py prompt vesper` or `prompt domani`. Inspect the corresponding face and receipt under `lab/ring/art/`. Generate a centred front elevation of the visible ornament on true alpha. Keep the shank separate. Change silhouette for a new family, for example a winged skull versus a faceted oval. Keep the artist's broad metal facets and contact shadow.

Duplicate `vesper.tres`. Set `face`, visible normalized `ink_extent`, `head_size` and `band_width` for a 37 px reference diameter. Set `rigid_fraction` near 1 for a jewel or lower for wings. For a plain band use `band.tres` with an empty face. Assign the design to a loadout slot. Its fit comes from that finger. A design should work without new coordinates in each pose.

## Cuffs

Each wrist currently switches between its original cuff and a painted sleeve. For another design, generate the same four registered wrist patches per side using the source poses, shank angle and sleeve lip as guides. Preserve the existing skin silhouette and relief. Keep the rear edge hidden behind the wrist and the lower rim partly under the folds. In `wardrobe.gdshaderinc`, `cloth()` reads `bare_sheet` and `bare_cupped` from the fabric paintings when the cuff is off. Leave `untattooed_sheet` and `untattooed_channel` for `clean_skin()` on the back of the hand. For a new cuff provide dedicated registered color and relief textures when `cuff_on` is true and blend only at the wrist before illumination. Check that removing it leaves continuous fabric with no bright fringe. New cuff designs still require these art patches and bindings.

## The left mark

`marks.tscn` shows 81 candidates. A6 is a study. Render `tests/skin_study.gd` and use the exact selected silhouette and dorsal crops for a painted skin edit. The usable source in `art/ink-a6.png` is Push, bottom left. Use this same painted region across all poses. In `wardrobe.gd` set each centre and extent, compress across the turning back of the hand and align the mark from wrist to middle knuckle with `ink_degrees`. Check the separate diamond and all three fangs. Only the left hand carries ink. See `docs/images/a6.png`.

## Evidence

Run `tests/fitting.gd`, `tests/wardrobe.gd` and `tests/ink.gd` as described in `docs/verification.md`. Review Rest and Clasp first at 1× and enlarged, then Push and Channel. Inspect the ring at the same light level with the slot on and off. Check isolation, foreshortening, contact, sleeve edges and Retro. Keep unapproved variants in the lab.
