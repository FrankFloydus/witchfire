# World art for The Hollow Choir

Use project-relative paths below. Keep the Three.js source checkout separate from the Godot project. Start with seed 7649 and compare the room at walking height. Read the arch silhouette first, then the iron and carved bands, then the pitted stone. Reserve the strongest green for the exit. Keep enough contrast behind the Warden to see its shoulders.

## Build the room

Work in metres on a 4 m grid with +Y up and local +Z facing into the room. Assemble paving, ashlar, threshold, arch, pier, vault, cage, ossuary, reliquary and sconce from `game/environments/catacombs/architecture/`. Pair adjacent bays before detailing a new module. Check the doorway width, shared spring line and floor contact from both sides.

In the Three.js checkout, edit `atelier/catacombs/kit.js` for geometry shared by runtime and export. Run `node atelier/catacombs/bake.mjs` from that checkout's root. Inspect the regenerated kit before transferring changed files. Keep each static glTF beside its binary buffer under `game/environments/catacombs/architecture/models/`. Resolve image URIs to `../textures/`. Follow `SCN_Architecture_Ashlar.tscn` for collision and per-surface overrides from `materials/paint/`. Preserve surface order and vertex colours. The stone shader reads red as pigment.

## Paint and unwrap

Inspect `game/environments/catacombs/architecture/textures/TEX_Architecture_Masonry_BC.png`, `TEX_Architecture_Carved_BC.png` and `TEX_Architecture_Paving_BC.png` at native size. Generate original square albedo art. Example prompt for a new masonry source follows.

> Orthographic square of damp crypt masonry, seamless on all four edges. Show two metres of staggered ash-grey blocks with cold violet pits, deep irregular mortar, sparse ochre mineral streaks and chipped chalk edges. Group the chips into bold hand-painted shapes. Flat diffuse illumination, no cast shadows, perspective, symbols, props or border.

Test a 3 × 3 repeat before saving the source PNG under `atelier/catacombs/sources/`. The bake derives tangent normals from wrapped height samples. Keep colour, `-normal.png` and `-orm.png` registered. Treat normal and ORM as data. Pack occlusion in red, roughness in green and metallic in blue. Check that grazing torchlight catches protruding edges.

Target 256 texels per metre along both principal directions. Masonry uses 512 pixels over 2 m and paving uses 1024 over 4 m. Carved, ossuary and iron maps are 512, 1024 and 128 pixels square respectively. Allocate padded trim rows by physical height. Unroll vault arcs and measure tapered faces by chord and slant height.

## Place props and lights

For a new cutout, request a complete painted silhouette on transparent PNG with a level baseline, clear contact edge and no ground shadow. Compare `game/environments/catacombs/props/maps/TEX_Prop_Ornaments_BC.png` and `TEX_Prop_Votives_BC.png`. Match the atlas region and physical span in the external material. Follow `SCN_Prop_BarrelAndJug.tscn` for a floor pivot and fixed collider. Rotate only the drawing using `facing.gd`. Keep banners and chains wall-aligned, runners flat and the effigy fixed on its perch.

Match `framework/world/dungeon_plan.gd` lamp ranges and RGB intensities. Torches use 6.7 m (5.6, 2.22, 0.63), candle groups share 3.6 m (2.13, 0.77, 0.24), and the gate uses 6.2 m (0.16, 6.6, 5.2). Register lamps through the layout so stone and cutouts share lighting. Preserve flame phase with `fire_seed`.

## Verify

Run `node atelier/catacombs/verify.mjs` in the Three.js checkout. Both triangle density extrema must stay within 0.03 of 256. Compare Godot root references `docs/images/arrival.png` for framing and light pools, `docs/images/props-side.png` for sliding feet and cutout halos, and `docs/images/retro.png` for silhouette loss. Check native first, then 256 × 256 textures, Nearest and Retro independently.