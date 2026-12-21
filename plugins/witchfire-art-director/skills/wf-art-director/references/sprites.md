# Animated enemies and combat effects

Witchfire draws one complete pose per enemy on a camera-facing quad. Open `game/characters/enemies/warden/SCN_Warden.tscn` and `game/characters/enemies/cantor/SCN_Cantor.tscn` in Godot 4.8. Compare `docs/images/arrival.png` and `docs/images/pursuit.png` at 1280 × 720. Look for the Warden's low mace and red buckler, and the Cantor's split mitre, hanging cloth and turquoise light.

## Establish one identity

Generate one frontal master in ImageGen. Attach the approved image to each subsequent pose request and enable transparent output. Keep the approved master, prompt, source PNGs and a numbered contact sheet outside the runtime atlas. Describe handedness from the viewer's position. Request a separate sheet for any missing stride or attack.

**Example prompt**

> Paint the same original crypt guard in eight complete front views. Use four equal columns and two rows on a transparent landscape PNG. Keep the dented kettle helmet, amber eyes, torn crimson cloth, iron mail and broad boots. Light chipped edges from upper left. Keep a short mace hanging on image left and a small spiked red buckler on image right. Across row one show left boot planted, passing, right boot planted, passing. Across row two show wide guard, knees bent with shield drawn back, short shield bash below the skull, recoil. Match scale and ground line. Leave clear space around every silhouette. Omit labels, floor shadows, scenery and glow.

Inspect on black and ivory. Reject repeated leading legs, cut weapons, changing shield diameters and missing fingers. The discarded articulated arm exposed seams and swept the mace across the face. The accepted bash keeps the mace down. An oversized shield close-up also failed.

## Register and pack

The Three.js sources live separately under `atelier/catacombs/`. Read `sources/prompts.md`, `march.mjs`, `warden.js` and `combat.js`. In a working copy, run `node march.mjs` before `node relief.mjs`. Remeasure source bounds and pivots for replacement art. The packer combines `walking.png` and `buckler.png`, registers boots at (128, 244) and averages nine alpha-weighted samples per pixel. It mirrors only the masked legs below the belt for the opposite stride.

- **Warden** uses `TEX_Warden_BC.png`, 1024 × 512 at 112 pixels per metre. Cells 0–3 cover 1.38 m. Guard, anticipation, bash and hurt occupy 4–7.
- **Cantor** keeps its native 1774 × 887 sheet. Preserve the fractional column spacing and row crops in `game/characters/enemies/shared/SHD_Enemy_Painting.gdshader`. Hover cycles through 0, 1, 0, 2, 3, 2. Charge, release and recoil use 4, 5 and 6.

Copy colour and matching `-relief.png` into the enemy folder. Keep alpha in colour and inspect edges at the shader's 0.36 cutoff. Relief stores tangent XY in red and green and cavity in blue. Disable normal-map conversion. Assign `atlas` and `detail` in `MAT_<Enemy>_Painting.tres`. Set the same colour sheet on the 4 × 2 `Sprite3D` in `choir_lit` and `enemy_sprites`.

## Connect contact and effects

Keep the `CharacterBody3D` in `enemies` on layer 2, mask 7. The first step or spell sets `active`. Preserve discrete frame tracks in external animations. Move `Contact` (0.66 s) or `Release` (0.94 s) in `AN_<Enemy>_Attack.tres` to change gameplay timing independently. Removing the marker or disabling **Follow Attack Marker** selects the method key.

Keep `Gaze`, `Aura` and `CastLight` separate. The Cantor emits `shoot(origin, direction)` from the moving cast point. Preview impacts in Play. For replacement flames, preserve the 4 × 2 layout of `TEX_Spell_Hellfire.png` and its green intensity channel. The 4 × 3 `TEX_Spell_Eruption.png` impact skips cells 5–7. Check bolt travel along local −Z and impact +Z against the surface normal. Lethal hits hide the sprite immediately and emit `died(at)` once. Let `game/characters/enemies/shared/death/VFX_Death_Death.tscn` supply debris.

## Verify in the port

From the project root, rebuild variants after source changes and run the gameplay checks.

```sh
godot --headless --path . --script res://game/ui/display/bake_variants.gd
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script res://tests/verify.gd -- --test-no-mouse-capture
```

Run `tests/capture.gd` with Forward+ at 60 fps in a graphical session. Inspect `proof/` for silhouette bleed, floating boots and lingering corpses. Approach to 1.89 m. Toggle texture size (T), nearest sampling (P) and Retro (V) independently. Move each marker before and after its method key and onto the last frame. Confirm exactly one event per attack. During windup, `take_hit(1, point)` should flash the sprite while `take_hit(2, point)` should interrupt the attack. Verify a wall blocks melee damage.
