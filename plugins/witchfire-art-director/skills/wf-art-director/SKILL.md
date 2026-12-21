---
name: wf-art-director
description: Create or review Witchfire art in its Godot project. Use for inventory and ability icons, cards, grimoire, HUD, textures and props, enemy sprite sheets, hand animations, VFX and fingerless gloves, painted rings, cuffs or hand tattoos. Skip unrelated projects.
---

# Witchfire Art Director

Use the current Witchfire checkout. The shipped skill and its references live at `plugins/witchfire-art-director/skills/wf-art-director/`. If installed files differ, prefer the checkout. User directions take precedence over past experiments. Keep the game UI in English.

1. Choose one row. Run `python tools/wf.py brief TOPIC` at the project root and open its one guide and one or two relevant images with the image viewer. A cached plugin uses the worktree for live game art. With only this bundle, use the matching cards or guide and request missing game references if needed.
2. Start from the approved original art and its real frame, crop, viewing distance and target size. For an edit, feed the inspected original to ImageGen and specify what stays fixed. Use genuine alpha for cutouts, opaque edge-to-edge paint for tileables. Never bake HUD words, lighting, post effects or price into art. Use the actual image generation capability and keep the prompt with the source. When unavailable, state what could be verified.
3. Keep the ink contours, broad gouache shadows, faceted chips and restrained highlights. Reject glossy plastic, bright mobile badges and airbrushed realism. The old card paintings have larger, simpler shapes than the FPS. Reuse an existing scene, external material and timeline. Keep approved masters intact in trials.
4. Inspect the integrated output at play size with Retro off and on. Record one accepted comparison, or a specific failed criterion. End with the relevant checks in `docs/verification.md`. Keep owner approval separate from visual evidence.

| Topic | Read only this guide |
| --- | --- |
| icons, cards, grimoire, ui | [Illustration and UI](references/cards.md) |
| world, props | [Stone, props, texture and UV](references/world.md) |
| sprites | [Enemies and animation](references/sprites.md) |
| hands | [Painted gestures](references/hands.md) |
| spells | [Ability and marker design](references/spells.md) |
| vfx | [Cast and impact effects](references/vfx.md) |
| reactions | [Enemy response and recovery](references/reactions.md) |
| gloves | [Fingerless overlay workflow and checks](../../../../player/atelier/gloves/README.md) |
| rings, cuffs, marks | [Finger and wrist equipment](references/wearables.md) |

Use `python tools/wf.py prompt NAME` for one historical prompt from [the prompt library](references/prompts.json), or consult [the original blade and device briefs](references/card-source.md). Old prompts describe raw generations. Where those disagree with the final scene, follow the final scene and the recorded failure. Never import another game's assets.
