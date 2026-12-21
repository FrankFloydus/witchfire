"""Small, offline art reference selector. No file writes or API calls."""
from pathlib import Path
import json
import sys

SKILL = Path(__file__).resolve().parents[1]
GUIDES = SKILL / "references"
SAMPLES = "plugins/witchfire-art-director/skills/wf-art-director/assets/"

# guide, specialist, example prompt, editable target, one or two visual anchors
ROUTES = {
    "icons": ("cards", "art", "cards", "ui", SAMPLES+"devices.png", SAMPLES+"draw-preview.png"),
    "cards": ("cards", "art", "cards", SAMPLES+"cards.png", SAMPLES+"card-preview.png", SAMPLES+"blades.png"),
    "grimoire": ("cards", "ui", "cards", "ui/frame.tscn", SAMPLES+"draw-preview.png", "docs/images/settings.png"),
    "ui": ("cards", "ui", None, "ui/choir.tres", "docs/images/settings.png"),
    "world": ("world", "world", "masonry", "world/architecture/ashlar.tscn", "world/architecture/textures/masonry.png", "docs/images/arrival.png"),
    "props": ("world", "world", "ornaments", "world/props/barrel_and_jug.tscn", "world/props/maps/ornaments.png", "docs/images/props-side.png"),
    "sprites": ("sprites", "sprites", "walking", "enemies/warden/warden.tscn", "enemies/warden/sentinel.png", "enemies/cantor/cantor.png"),
    "spells": ("spells", "gameplay", None, "player/atelier/atelier.gd", "docs/images/creative/194.png", "docs/images/creative/286.png"),
    "reactions": ("reactions", "sprites", None, "player/atelier/focus.gd", "docs/images/creative/376.png", "docs/images/creative/489-native.png"),
    "vfx": ("vfx", "vfx", "surge", "effects/witchfire/impact.tscn", "effects/textures/surge.png", "docs/images/impacts.png"),
    "hands": ("hands", "hands", "channel", "player/atelier/atelier.tscn", "lab/hand_library/masters/rest_left.png", "docs/images/creative/015.png"),
    "gloves": ("wearables", "hands", None, "player/atelier/gloves/cuts.gd", "player/atelier/art/rest-left.png", "docs/images/glove-overlay.png"),
    "rings": ("wearables", "jewelry", "vesper", "player/atelier/paint/wardrobe.tscn", "docs/images/ring-bench.png", "docs/images/vesper-compare.png"),
    "cuffs": ("wearables", "jewelry", None, "player/atelier/wardrobe_hand.tscn", "docs/images/kit-rest.png", "docs/images/kit-channel.png"),
    "marks": ("wearables", "jewelry", None, "player/atelier/paint/paint.tscn", "docs/images/marks.png", "docs/images/a6.png")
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
