# The Hollow Choir · Creative Bible

Start with the [live handoff](../handoff.md). Pick **one** row below and compare the linked moment in the [visual library](gallery.md). For a new spell, start with the wrist cue and finish at the hit. For a small fix, go directly to the affected layer.

| Task | Read | Compare |
| --- | --- | --- |
| First visit or change of direction | [Game vision](game-vision.md) · [Director preferences](director-preferences.md) | Entrance, first cast |
| Painting, props or light | [Art direction](art-direction.md) | Idle, stone beside a torch |
| Weight, controls or hit feedback | [Combat feel](combat-feeling.md) | Gather, release and recovery |
| New ability | [Spell design](spell-design.md) | Quick Cast beside Sustained |
| Magic, shaders or particle systems | [VFX](vfx-direction.md) | Two impacts and the combined hold |
| Hand gesture or player motion | [Animation](animation-direction.md) | Index under strain, wrist recovery |
| Bestiary, attacks or a status response | [Enemies](enemy-direction.md) | Grasp and Undertow |
| Visible loot or fitting | [Equipment](equipment-direction.md) | Ossuary and Adder’s Vigil |
| Sound or music | [Audio](audio-direction.md) | Step, gather, launch and silence |
| HUD or fitting tools | [UI](ui-direction.md) | Reticle over armor, gear at play size |
| Switching conversations | [Working across chats](continuity.md) | [Independent trial](trial.md) |

Use `python -B tools/wf.py brief vfx` for effects, `brief reactions` for a creature response, `brief spells` for spell logic and `brief hands` for painted gestures. Each route gives a specialist, source and visual anchors. The [full index](../index.md) leads to implementation details.

**Reading order when sources disagree.** Follow the owner's current request. For what actually runs, inspect [Play](../../game/environments/catacombs/LVL_Main.tscn) and its live dependencies. For intent, use the handoff and relevant chapter. The [decision history](../decisions/history.md) explains changes. Rejected experiments and old screenshots can explain a failure without becoming a new target. Label proposals and unfinished trials explicitly. A passing test does not imply owner approval.
