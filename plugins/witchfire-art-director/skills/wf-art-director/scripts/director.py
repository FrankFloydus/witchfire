"""Small, offline art reference selector. No file writes or API calls."""
from pathlib import Path
import json
import sys

SKILL = Path(__file__).resolve().parents[1]
GUIDES = SKILL / "references"
SAMPLES = "plugins/witchfire-art-director/skills/wf-art-director/assets/"

# guide, specialist, example prompt, editable target, one or two visual anchors
ROUTES = {
    "icons": ("cards", "art", "cards", "game/ui/icons", SAMPLES+"devices.png", SAMPLES+"draw-preview.png"),
    "cards": ("cards", "art", "cards", SAMPLES+"cards.png", SAMPLES+"card-preview.png", SAMPLES+"blades.png"),
    "grimoire": ("cards", "ui", "cards", "game/ui/hud/UI_Frame.tscn", SAMPLES+"draw-preview.png", "docs/images/settings.png"),
    "ui": ("cards", "ui", None, "game/ui/hud/UI_Choir.tres", "docs/images/settings.png"),
    "world": ("world", "world", "masonry", "game/environments/catacombs/architecture/SCN_Architecture_Ashlar.tscn", "game/environments/catacombs/architecture/textures/TEX_Architecture_Masonry_BC.png", "docs/images/arrival.png"),
    "props": ("world", "world", "ornaments", "game/environments/catacombs/props/SCN_Prop_BarrelAndJug.tscn", "game/environments/catacombs/props/maps/TEX_Prop_Ornaments_BC.png", "docs/images/props-side.png"),
    "sprites": ("sprites", "sprites", "walking", "game/characters/enemies/warden/SCN_Warden.tscn", "game/characters/enemies/warden/TEX_Warden_BC.png", "game/characters/enemies/cantor/TEX_Cantor_BC.png"),
    "spells": ("spells", "gameplay", None, "game/characters/witch/atelier/atelier.gd", "docs/images/creative/194.png", "docs/images/creative/286.png"),
    "reactions": ("reactions", "sprites", None, "game/characters/witch/atelier/cast_focus.gd", "docs/images/creative/376.png", "docs/images/creative/489-native.png"),
    "vfx": ("vfx", "vfx", "surge", "game/abilities/witchfire/VFX_Witchfire_Impact.tscn", "game/abilities/shared/textures/TEX_Spell_Surge.png", "docs/images/impacts.png"),
    "hands": ("hands", "hands", "channel", "game/characters/witch/atelier/SCN_Witch_Atelier.tscn", "lab/hand_library/masters/rest_left.png", "docs/images/creative/015.png"),
    "gloves": ("wearables", "hands", None, "game/characters/witch/atelier/gloves/glove_cuts.gd", "game/characters/witch/atelier/art/TEX_Witch_Rest_L.png", "docs/images/glove-overlay.png"),
    "rings": ("wearables", "jewelry", "vesper", "game/characters/witch/atelier/paint/SCN_Witch_Wardrobe.tscn", "docs/images/ring-bench.png", "docs/images/vesper-compare.png"),
    "cuffs": ("wearables", "jewelry", None, "game/characters/witch/atelier/SCN_Witch_WardrobeHand.tscn", "docs/images/kit-rest.png", "docs/images/kit-channel.png"),
    "marks": ("wearables", "jewelry", None, "game/characters/witch/atelier/paint/SCN_Witch_Paint.tscn", "docs/images/marks.png", "docs/images/a6.png")
}

def prompts():
    return json.loads((GUIDES/"prompts.json").read_text(encoding="utf-8"))

def brief(topic):
    if topic not in ROUTES:
        raise SystemExit("Select " + ", ".join(ROUTES))
    guide, role, example, target, *samples = ROUTES[topic]
    print(f"wf_{role}  |  {topic}  |  start at {target}")
    print("Guide", (GUIDES/(guide+".md")).as_posix())
    for path in samples:
        if path.startswith(SAMPLES) and not Path(path).exists():
            path = SKILL/"assets"/Path(path).name
        print("View", path)
    if example:
        print("Historical prompt   python tools/wf.py prompt", example)
    notes = Path("docs/lessons")/(topic+".md")
    if notes.exists():
        print(*[s for s in notes.read_text(encoding="utf-8").splitlines() if s.startswith("- ")][-2:], sep="\n")

def run(command, key):
    if command == "brief":
        return brief(key)
    bank = prompts()
    if command != "prompt" or key not in bank:
        raise SystemExit("Choose a prompt from " + ", ".join(bank))
    print(bank[key])

if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit("director.py brief TOPIC | prompt NAME")
    run(*sys.argv[1:])
