# Current handoff

The playable baseline is [game/main.tscn](../game/main.tscn) on Godot 4.8. It keeps both original illustrated hands, editable timelines, the generated crypt and separate Retro, texture-size and filtering switches. Preserve the inked dark fantasy look. Judge a change against [the reference room](images/arrival.png) and [the Retro pass](images/retro.png).

Movement now uses ground travel for both sound and hand sway. Jump with **Space**. Use the [locomotion and impact checks](verification.md) when changing cast timing or collision. The [finger animation](../lab/fingers/README.md) is a separate **K** comparison. Keep it separate from the main hands and fitting materials until reviewed. Impact art uses the [two new sheets](../effects/impact-prompts.md).

The [fitting lab](../lab/ring/README.md) tests six rings and two cuffs. Keep finger calibration independent of jewelry design. The index passes in front of the middle finger during Channel. Test Rest and Clasp first, then Push and Channel. In the [grid of 81 marks](images/marks.png) the owner chose [A6](images/a6.png) for a left-hand trial. Use the painted Push patch as its sole master and align it to each pose. The last fitting and tattoo previews still need artistic sign-off. The gameplay hands are unchanged. Inventory and loot are outside this trial.

Card art is available for future work. See the [earlier experiments](experiments/retired.md) before revisiting design decisions. For a new change run `python tools/wf.py begin`, then one art brief or the relevant verification command. Replace stale paragraphs here instead of appending a session diary.
