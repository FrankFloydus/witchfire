"""Route local working changes to guide owners. Only a coordinating agent records a review."""
from hashlib import sha256
import json
from pathlib import Path
import subprocess

# First matching prefix wins. Cross-domain files can ask for more than one guide.
AREAS = {
    "gear": ("docs/creative/equipment-direction.md", "docs/hand-atelier.md", "tools/hand_axes/README.md"),
    "gloves": ("docs/gloves.md", "docs/creative/equipment-direction.md"),
    "hands": ("docs/creative/animation-direction.md", "lab/hand_library/README.md"),
    "spells": ("docs/creative/spell-design.md", "docs/creative/combat-feeling.md"),
    "vfx": ("docs/creative/vfx-direction.md", "docs/effects.md", "docs/creative/gallery.md"),
    "enemies": ("docs/creative/enemy-direction.md", "docs/creative/animation-direction.md"),
    "world": ("docs/creative/art-direction.md", "docs/architecture.md"),
    "audio": ("docs/creative/audio-direction.md", "docs/creative/combat-feeling.md"),
    "ui": ("docs/creative/ui-direction.md", "docs/interface.md"),
    "play": ("docs/architecture.md", "docs/creative/combat-feeling.md", "README.md"),
    "atelier": ("tools/hand_axes/README.md", "docs/hand-atelier.md"),
    "tests": ("docs/verification.md",),
    "tools": ("docs/automation.md", "AGENTS.md"),
    "guides": ("docs/index.md", "docs/handoff.md", "docs/creative/README.md"),
    "project": ("docs/index.md", "docs/architecture.md"),
}

WITCH = "game/characters/witch/"
ATELIER = WITCH + "atelier/"
PAINT = ATELIER + "paint/"
RULES = (
    ((ATELIER + "gloves/", PAINT + "SHD_Gloves."), "gloves"),
    ((PAINT + "wardrobe.", PAINT + "SHD_Wardrobe.", PAINT + "SHD_Blood.",
      PAINT + "TEX_Wardrobe_", PAINT + "BAKE_Wardrobe", ATELIER + "SCN_Witch_WardrobeHand."), "gear"),
    ((PAINT + "hand_paint.", PAINT + "SHD_Paint.", PAINT + "SCN_Witch_Paint."), "hands gloves gear"),
    ((ATELIER + "cast_focus.", ATELIER + "SCN_Witch_Focus.", "game/abilities/grasp/binding/"), "spells enemies vfx"),
    ((ATELIER + "atelier.", ATELIER + "SCN_Witch_Atelier."), "spells hands gear"),
    ((ATELIER + "equipment_picker.", ATELIER + "SCN_Witch_Picker."), "ui gear"),
    ((ATELIER + "wrist_motion.", ATELIER + "BAKE_WitchMotion."), "hands spells"),
    ((ATELIER, WITCH + "hands/", "data/tuning/TUN_HandStance."), "hands"),
    ((WITCH + "camera/", "framework/combat/cast_telemetry."), "play spells"),
    ((WITCH,), "play audio"),
    (("game/characters/enemies/shared/death/",), "enemies vfx"),
    (("game/environments/catacombs/play.", "game/environments/catacombs/LVL_Main.",
      "game/environments/training_ground/"), "world play"),
    (("data/gestures/", "framework/abilities/gestures/", "game/abilities/shared/twin_push/"), "hands spells vfx"),
    (("data/catalogs/CAT_Play.tres",), "spells play"),
    (("data/abilities/", "data/combat/", "data/delivery/", "data/progression/",
      "framework/abilities/", "framework/combat/", "framework/delivery/", "game/abilities/"), "spells vfx"),
    (("data/items/", "framework/items/", "game/equipment/"), "gear"),
    (("data/characters/enemies/", "game/characters/enemies/", "data/characters/ai_profiles/",
      "data/characters/attacks/", "data/characters/deaths/", "framework/characters/ai/"), "enemies"),
    (("framework/characters/", "data/characters/", "game/characters/"), "play"),
    (("data/encounters/", "game/environments/", "framework/world/"), "world"),
    (("data/presentation/audio/", "game/shared/audio/", "framework/presentation/audio/"), "audio"),
    (("data/presentation/", "framework/presentation/", "game/shared/vfx/"), "vfx"),
    (("game/ui/",), "ui"),
    (("data/", "framework/"), "play"),
    (("player/atelier/gloves/", "player/atelier/paint/gloves."), "gloves"),
    (("player/atelier/paint/wardrobe", "player/atelier/paint/blood.", "lab/robes/", "lab/ring/"), "gear"),
    (("player/atelier/paint/paint.",), "hands gloves gear"),
    (("player/atelier/focus.", "lab/fingers/grasp/binding/"), "spells enemies vfx"),
    (("player/atelier/atelier.",), "spells hands gear"),
    (("player/atelier/picker.",), "ui gear"),
    (("player/atelier/motion.",), "hands spells"),
    (("lab/fingers/sustained/", "lab/fingers/grasp/veil/", "effects/"), "vfx"),
    (("player/atelier/", "player/hands/", "lab/hand", "lab/fingers/"), "hands"),
    (("player/witch.", "player/locomotion."), "play audio"),
    (("game/cast_camera.",), "play spells"),
    (("game/", "player/", "project.godot"), "play"),
    (("spells/",), "spells vfx"),
    (("enemies/",), "enemies"),
    (("world/", "branding/"), "world"),
    (("ui/", "presentation/"), "ui"),
    (("audio/",), "audio"),
    (("tools/hand_axes/",), "atelier"),
    (("tests/",), "tests"),
    (("tools/", "plugins/", ".agents/", ".codex/", ".github/", ".githooks/", "AGENTS.md"), "tools"),
    (("docs/", "README.md"), "guides"),
)
DERIVED = {"docs/generated/naming.md", "docs/generated/catalog.md", "plugins/witchfire-art-director/.codex-plugin/plugin.json",
           "plugins/witchfire-art-director/plugin.json"}
STATE = Path(".witchfire/guide-reviews")


def groups(paths):
    result = {}
    for path in sorted(set(paths) - DERIVED):
        topics = next((names for prefixes, names in RULES if path.startswith(prefixes)), "project")
        if path.startswith("game/") and path.rsplit("/", 1)[-1].startswith(("SFX_", "MUS_", "AMB_", "VO_")):
            topics += " audio"
        for topic in dict.fromkeys(topics.split()):
            result.setdefault(topic, []).append(path)
    return result


def signatures(paths):
    """Fingerprint actual edits including additions, renames and removed files."""
    digests = {}
    result = {}
    scoped = groups(paths)
    if not scoped:
        return result
    head = b""
    if Path(".git").exists():
        head = subprocess.run(["git", "rev-parse", "--verify", "--quiet", "HEAD"],
                              stdout=subprocess.PIPE).stdout.strip()
    for topic, files in scoped.items():
        signature = sha256(head + b"\0")
        # A partial revert can orphan an otherwise unchanged guide.
        if topic == "guides":
            for name in sorted(set(paths) - DERIVED):
                signature.update(name.encode() + b"\0")
        for name in files:
            if name not in digests:
                path = Path(name)
                if path.is_symlink():
                    content = b"link:" + str(path.readlink()).encode()
                elif path.is_file():
                    h = sha256()
                    with path.open("rb") as stream:
                        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
                            h.update(chunk)
                    content = h.digest()
                else:
                    content = b"removed"
                digests[name] = content
            signature.update(name.encode() + b"\0" + digests[name])
        result[topic] = signature.hexdigest()
    return result


def pending(paths):
    due = []
    for topic, signature in signatures(paths).items():
        record = STATE / (topic + ".json")
        try:
            data = json.loads(record.read_text(encoding="utf-8"))
            if data.get("snapshot") != signature:
                due.append(topic)
                continue
            guide = data.get("guide")
            if guide == "unchanged" or (isinstance(guide, str) and guide in paths and guide_signature(guide) == data.get("guide_hash")):
                continue
        except (FileNotFoundError, ValueError, AttributeError):
            pass
        due.append(topic)
    return due


def explain(paths):
    for topic in pending(paths):
        print(f"Review {topic} ({len(groups(paths)[topic])} files) ->", ", ".join(AREAS[topic]))


def guide_signature(guide):
    path = Path(guide)
    if path.is_symlink():
        return str(path.readlink())
    return sha256(path.read_bytes()).hexdigest() if path.is_file() else "retired"


def record(paths, args):
    if len(args) < 3 or not " ".join(args[2:]).strip():
        raise ValueError('Use review area[,area] changed-guide.md|unchanged "evidence or reason"')
    topics = args[0].split(",")
    guide = args[1]
    snapshots = signatures(paths)
    if any(t not in snapshots for t in topics):
        raise ValueError("Choose affected areas from impact: " + ", ".join(sorted(snapshots)))
    if guide != "unchanged" and (guide not in paths or not guide.lower().endswith(".md")):
        raise ValueError("Name an edited or retired Markdown guide relative to the project root")
    STATE.mkdir(parents=True, exist_ok=True)
    for topic in topics:
        data = {"snapshot": snapshots[topic], "guide": guide, "reason": " ".join(args[2:]).strip()}
        if guide != "unchanged":
            data["guide_hash"] = guide_signature(guide)
        (STATE / (topic + ".json")).write_text(json.dumps(data, ensure_ascii=False) + "\n", encoding="utf-8")
    print("Guide review recorded locally for", ", ".join(topics))
