"""Small project memory tools. Requires Python 3.10+ and Git."""
import argparse
from datetime import date
import json
import os
from pathlib import Path
import re
import shutil
import struct
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
os.chdir(ROOT)
PLUGIN = Path("plugins/witchfire-art-director")
SKILL = PLUGIN/"skills/wf-art-director"
MANIFEST = PLUGIN/"plugin.json"
MIRROR = PLUGIN/".codex-plugin/plugin.json"
CATALOG = Path("docs/generated/catalog.md")
ROLES = Path(".codex/agents")
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT/SKILL/"scripts"))
import director
import guide_review
import naming
from validate import validate, _profile


def git(*args):
    out = subprocess.run(["git", *args], stdout=subprocess.PIPE,
                         stderr=subprocess.PIPE, encoding="utf-8")
    if out.returncode:
        raise ValueError(out.stderr.strip()[:300] or "Git returned an error")
    return out.stdout.strip("\n")


def changed():
    if not (ROOT/".git").exists():
        return []
    names = git("status", "--porcelain=v1", "--no-renames", "-z", "-uall")
    return [s[3:] for s in names.split("\0") if s]


def impact(paths):
    areas = {}
    for path in paths:
        area = path.split("/")[0]
        if area.startswith(".") or area in ("tools", "plugins"):
            area = "tooling"
        areas[area] = areas.get(area, 0) + 1
    print("Working changes", ", ".join(f"{n} {a}" for a,n in sorted(areas.items())) or "none")
    guide_review.explain(paths)


def dimensions(path):
    with path.open("rb") as f:
        header = f.read(24)
    if not header.startswith(b"\x89PNG\r\n\x1a\n"):
        raise ValueError(f"{path} is not a PNG image")
    w,h = struct.unpack(">II", header[16:24])
    return f"{w} x {h}"


def version(manifest, files):
    ver = manifest["version"]
    if not re.fullmatch(r"\d+\.\d+\.\d+", ver):
        raise ValueError("Use a three-part director version")
    if not any(f.startswith(PLUGIN.as_posix()+"/") and f != MIRROR.as_posix() for f in files):
        return ver
    if not git("rev-list","--all","--max-count=1"):
        return ver
    if not git("ls-tree","--name-only","HEAD","--",MANIFEST.as_posix()):
        return ver
    prev = json.loads(git("show", "HEAD:"+MANIFEST.as_posix()))["version"]
    old = tuple(map(int, prev.split(".")))
    if tuple(map(int, ver.split("."))) > old:
        return ver
    return f"{old[0]}.{old[1]}.{old[2]+1}"


def tuning_rows(group, script, profile=None):
    """Resolve numeric fields including values omitted by Godot when equal to their script defaults."""
    overrides = {}
    if profile:
        body = Path(profile).read_text(encoding="utf-8").split("[resource]", 1)[1]
        overrides = dict(re.findall(r"^(\w+) = ([-+\d.eE]+)$", body, re.M))
    for line in Path(script).read_text(encoding="utf-8").splitlines():
        if match := re.match(r'^@export_group\("([^"]+)"', line):
            group = match[1]
        elif match := re.match(r"^@export.*?\bvar (\w+) := ([-+\d.eE]+)\s*$", line):
            value = overrides.get(match[1], match[2])
            yield f"| {group} | `{match[1]}` | {value} |"


def player_reference():
    """Extract editable gameplay defaults and named clip events in reading order."""
    lines = ["", "## Player tuning", "",
             "Defaults from [CHR_Witch](../../data/characters/player/CHR_Witch.tres), "
             "[MOV_Witch](../../data/characters/movement/MOV_Witch.tres) and "
             "[Witch](../../game/characters/witch/witch.gd). Scene overrides take precedence.",
             "", "| Group | Setting | Default |", "| --- | --- | --- |"]
    lines.extend(tuning_rows("Player", "framework/characters/player_profile.gd",
                             "data/characters/player/CHR_Witch.tres"))
    lines.extend(tuning_rows("Movement", "framework/characters/movement_profile.gd",
                             "data/characters/movement/MOV_Witch.tres"))
    lines.extend(tuning_rows("Input", "game/characters/witch/witch.gd"))

    lines.extend(["", "## Player animation markers", "",
                  "Source times in seconds before playback speed adjustment.", "",
                  "| Library | Clip | Length | Markers |", "| --- | --- | --- |"])
    for path in sorted(Path("game/characters/witch").rglob("*.tres"), key=path_order):
        text = path.read_text(encoding="utf-8")
        if '[gd_resource type="AnimationLibrary"' not in text:
            continue
        for part in text.split('[sub_resource type="Animation"')[1:]:
            name = re.search(r'^resource_name = "([^"]+)"',part,re.M)
            length = re.search(r"^length = ([\d.]+)",part,re.M)
            if not name or name[1] == "RESET":
                continue
            markers = re.findall(r'"name": &"([^"]+)",\s*"time": ([\d.]+)',part)
            events = ", ".join(f"{n} {t}" for n,t in markers)
            lines.append(f"| [{path.stem}](../../{path.as_posix()}) | {name[1]} | {length[1] if length else 'default'} | {events} |")
    return lines


def path_order(path):
    # Match the Windows authoring order also in Linux CI.
    return tuple(part.casefold() for part in path.parts), path.parts


def catalog(ver):
    lines = ["# Project catalog", "", "Generated by `python tools/wf.py sync`. Edit the sources instead.",
             "", "## Witchfire Art Director " + ver, "",
             "| Brief | Role | Guide | Editable source |", "| --- | --- | --- | --- |"]
    prompts = director.prompts()
    roles = {}
    for path in sorted(ROLES.glob("wf_*.toml"), key=path_order):
        data = _profile(path.read_text(encoding="utf-8"))
        roles[path.stem] = data["description"]
    for topic, (guide, role, example, target, *samples) in director.ROUTES.items():
        ref = SKILL / "references"/(guide+".md")
        if "wf_"+role not in roles or example and example not in prompts:
            raise ValueError("Missing profile or prompt for "+topic)
        for link in [ref,target,*samples]:
            if not Path(link).exists():
                raise ValueError(f"{topic} missing {link}")
        lines.append(f"| {topic} | wf_{role} | [{guide}](../../{ref.as_posix()}) | [{Path(target).name}](../../{target}) |")
    lines.extend(["","Historical prompts available with `python tools/wf.py prompt NAME` include " +
                  ", ".join(sorted(prompts))+".","","## Specialists",""])
    for role, description in roles.items():
        lines.append(f"- [{role}](../../.codex/agents/{role}.toml)  {description}")
    lines.extend(["", "## Editable scenes", ""])
    for directory in sorted((p for p in ROOT.iterdir() if p.is_dir() and not p.name.startswith(".")), key=path_order):
        if directory.name in ("docs","tools","plugins","proof","builds","exports","node_modules"):
            continue
        scenes = sorted(directory.rglob("*.tscn"), key=path_order)
        if scenes:
            lines.append(f"- [{directory.name}](../../{directory.name})  {len(scenes)} scenes")
    lines.extend(player_reference())
    lines.extend(["","## Source illustrations","","Source PNG dimensions exclude derived runtime variants and packed maps.",""])
    for d in ("game","lab",SKILL.as_posix()+"/assets"):
        for p in sorted(Path(d).rglob("*.png"), key=path_order):
            if {"small","point"} & set(p.parts) or p.stem.endswith(("-normal","-relief","-orm","_N","_ORM","Relief")):
                continue
            lines.append(f"- [{p.as_posix()}](../../{p.as_posix()})  {dimensions(p)}")
    lines += ["", "## Guide review by area", "", "Starting points for documentation maintenance. See [the workflow](../automation.md#guide-review).", ""]
    for area, guides in guide_review.AREAS.items():
        lines.append("- **" + area + "** Â· " + " Â· ".join(f"[{g}](../../{g})" for g in guides))
    notes = sorted(Path("docs/lessons").glob("*.md"), key=path_order)
    if notes:
        lines.extend(["","## Scoped notes",""]+[f"- [{p.stem}](../lessons/{p.name})" for p in notes])
    return "\n".join(lines)+"\n"


def refresh(write, paths):
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    manifest["version"] = version(manifest, paths)
    mirror = {k:manifest[k] for k in ("name","version","description")}
    mirror.update(skills="./skills/",interface=manifest["extensions"]["com.openai"]["interface"])
    targets = {p:json.dumps(d,ensure_ascii=False,indent=2)+"\n" for p,d in
               [(MANIFEST,manifest),(MIRROR,mirror)]}
    targets[CATALOG] = catalog(manifest["version"])
    targets[naming.TABLE] = naming.table(naming.load(ROOT))
    errors = []
    for path, content in targets.items():
        if path.exists() and path.read_text(encoding="utf-8")==content:
            continue
        if not write:
            errors.append(f"{path} is stale. Run python tools/wf.py finish")
            continue
        path.parent.mkdir(parents=True,exist_ok=True)
        path.write_text(content,encoding="utf-8",newline="\n")
    return errors


def staged():
    # A working file can hide an unstaged correction. Verify the index in isolation.
    with tempfile.TemporaryDirectory(prefix="wf-index-") as temp:
        git("checkout-index", "--all", "--prefix="+Path(temp).as_posix()+"/")
        child = subprocess.run([sys.executable, "-B", "tools/wf.py", "check"], cwd=temp)
        if child.returncode:
            raise ValueError("Staged tree failed. Stage only the intended corrections.")
        files = git("diff","--cached","--name-only","--no-renames").splitlines()
        manifest = json.loads(git("show",":"+MANIFEST.as_posix()))
        if manifest["version"] != version(manifest, files):
            raise ValueError("Update the staged director version with python tools/wf.py finish")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command",choices="begin impact review brief prompt naming where inventory read lookup refs sync check finish doctor learn hook".split())
    parser.add_argument("args",nargs="*")
    parser.add_argument("--staged",action="store_true")
    args = parser.parse_args()
    cmd = args.command
    if args.staged:
        if cmd!="check": parser.error("--staged requires check")
        return staged()
    if cmd in ("read", "lookup", "refs"):
        if len(args.args) != 1:
            parser.error(f"{cmd} requires one query")
        import navigation
        print(getattr(navigation, cmd)(ROOT, args.args[0]))
        return
    if cmd == "where":
        if not 2 <= len(args.args) <= 4:
            parser.error("where PREFIX Subject [owner] [extension] or where GD script_name framework/domain")
        print(naming.suggest(ROOT, args.args))
        return
    if cmd == "naming":
        if args.args:
            parser.error("Use naming for the full check or where to plan a new path")
        issues = naming.validate(ROOT, report=True)
        if issues:
            raise ValueError("\n".join(issues[:20]))
        return
    if cmd == "inventory":
        if args.args not in ([], ["json"]):
            parser.error("inventory [json]")
        from project_inventory import inventory, summary
        report = inventory(ROOT)
        print(json.dumps(report, indent=2) if args.args else summary(report))
        return
    if cmd in ("brief","prompt"):
        if len(args.args)!=1: parser.error("Pass one topic or name")
        return director.run(cmd,args.args[0])
    if cmd=="doctor":
        print("Python",sys.version.split()[0], "Git",shutil.which("git"),"Codex",shutil.which("codex"))
        print("Director", json.loads(MANIFEST.read_text(encoding="utf-8"))["version"])
        if (ROOT/".git").exists():
            print("Local Git guard",bool(git("config","--local","--list").find("core.hookspath=.githooks")>=0))
        return
    paths = changed()
    if cmd in ("begin","impact"):
        impact(paths)
        if cmd=="begin":
            print("Open docs/handoff.md. Before adding files use wf.py where PREFIX Subject [owner] and docs/standards/naming.md.")
            if args.args: director.brief(args.args[0])
        return
    if cmd=="review":
        return guide_review.record(paths, args.args)
    if cmd=="learn":
        if len(args.args)<2 or args.args[0] not in director.ROUTES:
            parser.error("Use an existing art topic and one short lesson")
        topic = args.args[0]
        lesson = " ".join(" ".join(args.args[1:]).split())
        if not 0 < len(lesson)<=380: parser.error("Keep the observation below 381 characters")
        file = Path("docs/lessons")/(topic+".md")
        file.parent.mkdir(parents=True,exist_ok=True)
        prior = file.read_text(encoding="utf-8") if file.exists() else f"# {topic.title()}\n\n"
        if not any(row.endswith("  "+lesson) for row in prior.splitlines()):
            file.write_text(prior+f"- {date.today()}  {lesson}\n",encoding="utf-8",newline="\n")
    if cmd=="hook" and not paths:
        return
    failures = refresh(cmd in ("sync","finish","hook","learn"), paths)
    if cmd!="sync":
        failures.extend(naming.validate(ROOT))
        failures.extend(validate(ROOT))
    if cmd in ("finish", "hook"):
        due = guide_review.pending(paths)
        if due:
            failures.append("Agent guide review pending for " + ", ".join(due) +
                            ". Run python tools/wf.py impact. Follow docs/automation.md Guide review, "
                            "update or retire stale guidance, record evidence with wf.py review, then finish. "
                            "Do not ask the owner to do this.")
    if failures:
        raise ValueError("\n".join(failures[:12]))
    if cmd!="hook": print("Witchfire",cmd,"OK")


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.stderr.reconfigure(encoding="utf-8")
    hook = sys.argv[1:2]==["hook"]
    data = {}
    try:
        if hook:
            data = json.load(sys.stdin)
        main()
    except (ValueError, KeyError, OSError, TypeError) as exc:
        if not hook:
            sys.exit(str(exc))
        if not data.get("stop_hook_active",False):
            print(json.dumps({"decision":"block","reason":"Witchfire project check failed. "+str(exc)[:700]}))
            sys.exit(0)
    if hook: print("{}")
