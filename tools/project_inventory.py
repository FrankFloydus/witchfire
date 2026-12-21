"""Read the project tree and report migration dependencies without invoking Git or Godot."""

import argparse
from collections import Counter, defaultdict
from fnmatch import fnmatchcase
import json
import os
from pathlib import Path, PurePosixPath
import posixpath
import re
from urllib.parse import unquote

if __package__:
    from .validate import _markdown, _reel_links
else:
    from validate import _markdown, _reel_links


# Include sources hidden from Godot. Never descend into private or generated workspaces.
SKIP_DIRS = {".git", ".godot", ".import", ".witchfire", ".mono", ".cache", "__pycache__",
             "node_modules", ".venv", ".idea", ".vscode", ".pytest_cache"}
SKIP_PATHS = {"docs/private", ".codex/local", "builds", "exports", "android/build", "ios/build"}
SKIP_FILES = ("*.lnk", "*.tmp", "*.tmp.*", "*.bak", "*.blend[0-9]*", "*.log", "*.pck", "*.translation",
              "*.pyc", ".env*", "*.key", "*.pem", "*.pfx", "*.keystore", "*.jks", ".DS_Store",
              "Thumbs.db", "desktop.ini", "export_credentials.cfg", "config.local.toml")
KINDS = {
    "scene": ".tscn .scn",
    "resource": ".tres .res",
    "script": ".gd .cs .py .js .mjs .sh .ps1",
    "shader": ".gdshader .gdshaderinc",
    "asset": ".png .svg .webp .jpg .jpeg .mp4 .wav .ogg .mp3 .ttf .otf .gltf .glb .bin .blend",
    "data": ".json .csv",
    "guide": ".md .html .txt .css",
    "config": ".godot .cfg .toml .yml .yaml",
    "sidecar": ".uid .import",
}
EXTENSIONS = {ext: group for group, values in KINDS.items() for ext in values.split()}
GODOT = {".tscn", ".tres", ".gd", ".gdshader", ".gdshaderinc", ".godot"}
TOOL_CODE = {".mjs", ".js", ".py"}
F6_SCENES = ("game/environments/training_ground/LVL_PracticeHall.tscn", "lab/performance/performance_lab.tscn")
PROOF_PAGES = {"Atelier.html", "Atelier-preview.html", "HandAxes.html"}

# Explicit recipes only. An unrecognized file is kept as source pending owner review.
RECIPES = {
    "tools/hand_axes/export_game.py": (
        "game/characters/witch/atelier/art/TEX_Witch_*.png", "game/characters/witch/atelier/BAKE_WitchMotion.json",
        "game/characters/witch/atelier/paint/pose_data.gd", "game/characters/witch/atelier/paint/SHD_PoseData.gdshaderinc", "game/characters/witch/atelier/paint/BAKE_WardrobePages.tres",
        "game/characters/witch/atelier/paint/TEX_Wardrobe_*.png", "game/characters/witch/atelier/paint/BAKE_Wardrobe.json"),
    "lab/hand_library/twin_push/": ("game/abilities/shared/twin_push/BAKE_TwinPush_*.json",),
    "lab/hand_library/twin_push/arc_triangle.py": (
        "game/abilities/shared/BAKE_AltCast.json",),
    "lab/hand_library/twin_push/crush_stretch.py": (
        "game/abilities/shared/BAKE_DoubleCrush.json", "game/abilities/shared/BAKE_Stretch.json"),
    "game/ui/display/bake_variants.gd": ("game/environments/catacombs/*/small/TEX_Small_*.png", "game/environments/catacombs/*/point/TEX_Point_*.png",
                                      "game/characters/enemies/*/small/TEX_Small_*.png", "game/characters/enemies/*/point/TEX_Point_*.png"),
    "game/environments/training_ground/props/bake_training_dummy.gd": ("game/environments/training_ground/props/meshes/MSH_Prop_TrainingDummy.res",),
    "game/environments/catacombs/props/bake_cutouts.gd": ("game/environments/catacombs/props/meshes/MSH_Prop_*Sprite.res",),
    "lab/fingers/grasp/sound/bake.py": ("game/abilities/grasp/sound/SFX_Grasp_*.wav",),
    "lab/fingers/sustained/sound/bake.py": ("game/abilities/sustained/sound/SFX_Sustained_*.wav",),
    "tools/rime_audio.py": (
        "game/abilities/rimebind/audio/SFX_Rimebind_Draw.wav",
        "game/abilities/rimebind/audio/SFX_Rimebind_Cast.wav",
        "game/abilities/rimebind/audio/SFX_Rimebind_Impact.wav",
        "game/abilities/shared/frozen/audio/SFX_Frozen_Thaw.wav",
        "game/abilities/shared/frozen/audio/SFX_Frozen_Death.wav"),
    "tools/wf.py": ("docs/generated/*.md", "plugins/*/.codex-plugin/plugin.json"),
}
QUOTED = re.compile(r"""(["'\x60])([^"'\x60\r\n]{1,260})\1""")
COMMAND = re.compile(r"(?<![\w./:(-])(?:res://)?(?:[\w.-]+/)+[\w.-]+\.(?:gd|tscn|m?js|py|json|tres)\b")
COMPUTED = re.compile(r"""\b(?:load|preload|load_threaded_request|FileAccess\.open)\((?!\s*["'])""")
RELATIVE = re.compile(r"(?:\b(?:load|preload)\(|^\[ext_resource .*?\bpath\s*=|#include|extends)\s*$")
UID = re.compile(r"\buid://[a-z0-9]+")
# Recognize the simple ROOT / "folder" and path.join(root, "folder") bindings in exporters.
BIND = re.compile(r"""(?m)^\s*(?:const )?(\w+)\s*=\s*(?:ROOT\s*/|path\.join\(root,)\s*['"]([\w./-]+)['"]""")
JOIN = re.compile(r"""(?:path\.join\((\w+),|\b(\w+)\s*/\s*$)""")


def _paths(root):
    for directory, dirs, names in os.walk(root):
        folder = Path(directory)
        base = folder.relative_to(root)
        if base.as_posix() == "proof":
            dirs.clear()
            names = [".gdignore"] if ".gdignore" in names else []
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS and (base / d).as_posix() not in SKIP_PATHS
                   and not (folder / d).is_symlink()]
        for name in names:
            if name == ".git" or any(fnmatchcase(name, mask) for mask in SKIP_FILES):
                continue
            if not (folder / name).is_symlink():
                yield (base / name).as_posix()


def _describe(name, markers):
    path = PurePosixPath(name)
    default = "script" if name.startswith(".githooks/") else "config" if path.name.startswith(".") else "other"
    kind = EXTENSIONS.get(path.suffix.lower(), default)
    info = {"kind": kind, "origin": "source"}
    if kind == "sidecar":
        info.update(origin="sidecar", owner=path.with_suffix("").as_posix())
    else:
        for recipe, patterns in RECIPES.items():
            if any(fnmatchcase(name, pattern) for pattern in patterns):
                info.update(origin="generated", recipe=recipe)
                break
    for parent in path.parents:
        marker = (parent / ".gdignore").as_posix()
        if marker in markers or parent.name.startswith("."):
            info["hidden_by"] = marker if marker in markers else parent.as_posix()
            break
    return info


def _literals(ext, text):
    """Emit path tokens and line numbers only. Never copy surrounding source text."""
    if ext == ".md":
        for line, raw in _markdown(text)[1]:
            yield line, "link", raw
    if ext == ".html":
        for line, raw in _reel_links(text):
            yield line, "link", raw
    bases = dict(BIND.findall(text)) if ext in TOOL_CODE else {}
    for number, line in enumerate(text.splitlines(), 1):
        if ext == ".gd" and line.lstrip().startswith("#"):
            continue
        if ext in {".tscn", ".tres"} and line.startswith("[gd_"):
            continue
        if ext == ".import" and not line.startswith("source_file="):
            continue
        if ext == ".gd" and COMPUTED.search(line):
            yield number, "computed", ""
        if ext in {".md", ".yml", ".sh", ".toml", ""}:
            for raw in COMMAND.findall(line):
                yield number, "example", raw
        if "." not in line and "/" not in line:
            continue
        for match in QUOTED.finditer(line):
            raw = match[2].removeprefix("*") if ext == ".godot" else match[2]
            if raw in {"res://", "uid://", "user://"} or raw in SKIP_FILES or re.match(r"^\.\w+ \.", raw):
                continue
            if raw.startswith(("res://", "user://", "uid://")):
                if raw.startswith("uid://") and "path=" in line:
                    continue  # ext_resource already spells out its target
                style = "godot" if ext in GODOT else "sidecar" if ext == ".import" else "literal"
                yield number, style, raw
            elif ext in GODOT:
                if RELATIVE.search(line[:match.start()]):
                    yield number, "godot", raw
            elif ext not in {".md", ".html"}:
                join = JOIN.search(line[:match.start()]) if ext in TOOL_CODE else None
                if posixpath.splitext(raw)[1].lower() not in EXTENSIONS and not (join and "/" in raw):
                    continue
                if ext == ".json" and (len(raw.split()) > 4 or " via " in raw):
                    continue  # Descriptive fields in prompt archives can end in a filename.
                if join and (base := bases.get(join[1] or join[2])):
                    raw = "res://" + base + "/" + raw
                yield number, {".gltf": "gltf", ".json": "json"}.get(ext, "tool"), raw


def _area(name):
    return name.split("/", 1)[0] if "/" in name else "(root)"


def _closure(start, graph):
    seen, pending = set(), [start]
    while pending:
        path = pending.pop()
        if path not in seen:
            seen.add(path)
            pending.extend(graph.get(path, ()))
    return sorted(seen)


def inventory(root: Path) -> dict:
    """Return a portable, deterministic snapshot of the unpacked working tree."""
    root = Path(root)
    if not (root / "project.godot").is_file():
        raise ValueError("Expected project.godot in the project root")
    names = sorted(_paths(root))
    markers = {name for name in names if name.endswith("/.gdignore") or name == ".gdignore"}
    files = {path: _describe(path, markers) for path in names}
    folders = {str(parent) for path in files for parent in PurePosixPath(path).parents}
    folded = defaultdict(list)
    for name in sorted(folders.union(files)):
        folded[name.casefold()].append(name)

    uids = defaultdict(list)
    tokens, manual, references = [], [], []
    start_line, main_scene = None, None
    for path, info in files.items():
        ext = posixpath.splitext(path)[1].lower()
        if ext in {".res", ".scn", ".glb", ".blend"}:
            manual.append({"source": path, "reason": "opaque"})
            continue
        if (info["kind"] == "asset" and ext != ".gltf") or info["kind"] == "other":
            continue
        try:
            text = (root / path).read_text(encoding="utf-8-sig")
        except (OSError, UnicodeError):
            manual.append({"source": path, "reason": "unreadable"})
            continue
        if path == "project.godot":
            start_line = next((n for n, line in enumerate(text.splitlines(), 1)
                               if re.match(r"^\s*run/main_scene\s*=", line)), None)
        if path.startswith("tests/") and "unittest.TestCase" in text and "TemporaryDirectory" in text:
            # These unit tests build synthetic project trees with deliberate broken paths.
            manual.append({"source": path, "reason": "fixture"})
            continue
        if ext in {".uid", ".import", ".tscn", ".tres"}:
            header = text if ext == ".import" else text.partition("\n")[0]
            if uid := UID.search(header):
                uids[uid[0]].append(info.get("owner", path))
        if ext == ".uid":
            tokens.append((path, 1, "sidecar", "res://" + info["owner"]))
            continue
        if ext == ".tres" and text.startswith('[gd_resource type="Resource"'):
            info["typed_resource"] = True
        if ext == ".gd" and re.search(r"^extends Resource\b", text, re.M):
            info["resource_script"] = True
        for line, kind, value in _literals(ext, text):
            tokens.append((path, line, kind, value))

    graph = defaultdict(set)
    for source, line, kind, raw in tokens:
        ref = {"source": source, "line": line, "kind": kind}
        if kind == "computed":
            manual.append(dict(ref, reason="dynamic"))
            continue
        if raw.startswith("uid://"):
            candidates = uids.get(raw, [])
            if len(candidates) != 1:
                manual.append(dict(ref, reason="uid", target=raw, candidates=candidates))
                continue
            raw = "res://" + candidates[0]
            ref["kind"] = "uid"
        if raw.startswith("user://"):
            manual.append(dict(ref, reason="user", target=raw))
            continue
        local = raw.startswith("res://")
        # Some browser tests select a page by name before joining the proof directory.
        if kind == "tool" and raw in PROOF_PAGES and source.startswith(("tests/", "tools/hand_axes/")):
            local, raw = True, "proof/hand_axes/" + raw
        raw = raw.removeprefix("res://")
        if kind == "link":
            raw = unquote(re.split("[?#]", raw, maxsplit=1)[0])
        if not raw or re.match(r"^(?:[/\\]|[\w+.-]+:)", raw):
            continue
        if any(c in raw for c in "%$*{[") or (raw.endswith("/") and kind != "link"):
            manual.append(dict(ref, reason="dynamic", target=raw))
            continue
        # Markdown, glTF and relative Godot paths have a fixed base. String
        # fragments in tools and JSON can also be relative to a project folder.
        parents = PurePosixPath(source).parents
        bases = parents[:1] if kind in {"link", "gltf", "godot"} else parents
        if local:
            bases = ["."]
        options = [posixpath.normpath(posixpath.join(str(base), raw)) for base in bases]
        options = [p for p in options if not p.startswith("../")]
        if not options:
            manual.append(dict(ref, reason="outside"))
            continue
        matches = [p for p in options if p.casefold() in folded]
        if len(matches) > 1:
            manual.append(dict(ref, reason="ambiguous", candidates=matches))
            continue
        target = matches[0] if matches else options[-1]
        ref["target"] = target
        if target in files:
            references.append(ref)
            if source == "project.godot" and line == start_line:
                main_scene = target
            if ref["kind"] in {"godot", "uid", "gltf"}:
                graph[source].add(target)
        elif target in folders:
            manual.append(dict(ref, reason="directory"))
        elif target.casefold() in folded:
            manual.append(dict(ref, reason="case", candidates=folded[target.casefold()]))
        elif target.startswith(("proof/", ".godot/")):
            manual.append(dict(ref, reason="output"))
        else:
            manual.append(dict(ref, reason="unresolved"))

    candidates = [p for p, info in files.items() if info["origin"] == "source" and (
        (info.get("typed_resource") and not p.startswith(("lab/", "tests/"))) or
        p in {"data/tuning/TUN_Game.json", "data/tuning/TUN_HandStance.json"})]
    return {
        "version": 1,
        "counts": {
            "files": len(files), "by_folder": dict(Counter(map(_area, files))),
            "by_kind": dict(Counter(item["kind"] for item in files.values())),
            "by_origin": dict(Counter(item["origin"] for item in files.values())),
            "by_extension": dict(Counter(posixpath.splitext(p)[1].lower() for p in files)),
            "hidden": sum("hidden_by" in f for f in files.values()),
            "references": dict(Counter(r["kind"] for r in references)),
            "manual": dict(Counter(r["reason"] for r in manual)),
        },
        "entry_points": {p: _closure(p, graph) for p in (main_scene, *F6_SCENES) if p in files},
        "designer_candidates": candidates,
        "case_collisions": [v for v in folded.values() if len(v) > 1],
        "files": files, "references": references, "manual": manual,
    }


def summary(report: dict) -> str:
    counts = report["counts"]
    lines = [f"Project inventory   {counts['files']} files   {counts['hidden']} hidden from Godot"]
    for key in ("by_kind", "by_origin", "references", "manual"):
        values = "  ".join(f"{name} {n}" for name, n in sorted(counts[key].items()))
        lines.append(f"{key.replace('_', ' ').capitalize()}   {values}")
    lines.append(f"Designer candidates   {len(report['designer_candidates'])}    Case collisions   {len(report['case_collisions'])}")
    for root, paths in report["entry_points"].items():
        lines.append(f"{root}   {len(paths)} files via static references   {sum(p.startswith('lab/') for p in paths)} under lab/")
    risks = [m for m in report["manual"] if m["reason"] == "case"]
    for item in risks[:5]:
        lines.append(f"Case   {item['source']}:{item['line']}   {item['target']} -> {', '.join(item['candidates'])}")
    lines.append("See docs/standards/inventory.md for the JSON report and manual checks.")
    return "\n".join(lines)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument("--json", action="store_true", help="Write the complete portable report to stdout")
    args = parser.parse_args()
    try:
        report = inventory(args.root)
    except ValueError as exc:
        parser.error(str(exc))
    print(json.dumps(report, sort_keys=True, indent=2) if args.json else summary(report))


if __name__ == "__main__":
    main()
