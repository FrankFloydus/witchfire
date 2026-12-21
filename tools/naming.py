"""Project file placement and naming. Works in a standalone checkout-index tree."""
from collections import defaultdict
from hashlib import sha256
import json
from pathlib import Path, PurePosixPath
import re
import subprocess

RULES = Path("tools/standards/naming.json")
BASELINE = Path("tools/standards/legacy_paths.txt")
CHECKPOINT = "5517e2738aab215a87380ad4899571cf62fbea04b09015e4339be824f1430bfd"
TABLE = Path("docs/generated/naming.md")
SNAKE = r"[a-z][a-z0-9]*(?:_[a-z0-9]+)*"
WORD = r"[A-Z][A-Za-z0-9]*"
# Static references only. Formatted paths, UIDs and scene-local names have separate owners.
REFERENCES = re.compile(
    r'''(?m)(?:^\s*\[ext_resource[^\n]*?\bpath=|^\s*(?:run/main_scene|config/icon)\s*=\s*'''
    r'''|^\s*(?:extends|#include)\s+|\b(?:preload|load)\s*\(\s*)["']\*?res://([^"'%\n]+)["']''')
CLASS = re.compile(r"(?m)^\s*class_name\s+(\w+)")
ID = re.compile(r'''(?m)^id\s*=\s*&?"([^"]*)"''')
TITLE = re.compile(r'''(?m)^title\s*=\s*"([^"]+)"''')


def load(root):
    policy = json.loads((root / RULES).read_text(encoding="utf-8"))
    if set(policy["game"]) & set(policy["data"]):
        raise ValueError("Duplicate prefix between game and data")
    return policy


def table(policy):
    rows = ["# Production prefixes", "", "Generated from [the rules](../../tools/standards/naming.json) by "
            "`python -B tools/wf.py sync`. See [placement and examples](../standards/naming.md).", "",
            "| Prefix | Purpose | Extensions | Folder |", "| --- | --- | --- | --- |"]
    for area in ("game", "data"):
        for prefix, (ext, label, *dest) in sorted(policy[area].items()):
            folder = dest[0] if dest else policy["game_paths"].get(prefix, "") + "<owner>"
            if prefix in ("LEG", "ITM"):
                folder += "/<slot>" if prefix == "LEG" else "[/<slot>]"
            rows.append(f"| `{prefix}_` | {label} | {ext.replace(',', ', ')} | `{area}/{folder}` |")
    return "\n".join(rows) + "\n"


def owner_ok(owner, policy):
    for template in policy["owners"]:
        pattern = template.replace("{name}", SNAKE).replace("{slot}", slot_pattern(policy))
        if re.fullmatch(pattern + "(?:/" + SNAKE + ")*", owner):
            return True
    return False


def slot_pattern(policy):
    return "(?:" + "|".join(slot.lower() + "s" for slot in policy["slots"]) + ")"


def placement(policy, prefix, subject, owner="", ext=""):
    """Return a project-relative suggestion. Never create or move content."""
    if prefix == "GD":
        if ext or not owner:
            raise ValueError("GD requires framework/<domain> or game/<owner> as the third argument")
        return f"{owner}/{subject}.gd"
    info = policy["data"].get(prefix) or policy["game"].get(prefix)
    if not info:
        raise ValueError(f"Unknown prefix {prefix}. See {TABLE}")
    extensions = info[0].split(",")
    if ext and ext not in extensions:
        raise ValueError(f"{prefix}_ expects {info[0]}")
    if prefix in policy["data"]:
        dest = "data/" + info[2]
        slot, _, item = subject.partition("_")
        if prefix in ("ITM", "LEG") and slot in policy["slots"]:
            if not item:
                raise ValueError(f"Missing item name after {slot}_")
            dest += "/" + slot.lower() + "s"
        elif prefix == "LEG":
            raise ValueError("LEG requires a registered slot such as Robe_ or Ring_")
        if owner and owner != dest:
            raise ValueError(f"{prefix}_ belongs in {dest}/")
    else:
        if not owner:
            raise ValueError(f"{prefix}_ needs a game owner. Choose " + ", ".join(policy["owners"]))
        required = policy["game_paths"].get(prefix, "")
        if not owner.startswith(required) or not owner_ok(owner, policy):
            raise ValueError(f"{prefix}_ expects game/{required}<owner>. See docs/standards/naming.md")
        dest = "game/" + owner
    return f"{dest}/{prefix}_{subject}.{ext or extensions[0]}"


def problem(path, policy):
    parts = path.split("/")
    filename = parts[-1]
    stem, _, ext = filename.rpartition(".")
    for folder in parts[:-1]:
        if not re.fullmatch(SNAKE, folder):
            return f"folder {folder!r} must use snake_case"
    if ext == "gd":
        if not re.fullmatch(SNAKE, stem):
            return "use snake_case.gd"
        if parts[0] == "framework" and len(parts) >= 3 and parts[1] in policy["framework"]:
            return ""
        if parts[0] == "game" and owner_ok("/".join(parts[1:-1]), policy):
            return ""
        return "use framework/<domain>/ for systems or game/<owner>/ for a local scene script"
    prefix, _, subject = stem.partition("_")
    if not ext:
        return "missing extension"
    if prefix not in policy["game"] and prefix not in policy["data"]:
        choices = [p for p, spec in {**policy["game"], **policy["data"]}.items()
                   if ext.lower() in spec[0].split(",")]
        return "expected PREFIX_Subject with lowercase extension. " + (
            "Allowed prefixes " + ", ".join(choices) if choices else f"Register this type in {RULES}")
    tokens = subject.split("_")
    if not re.fullmatch(WORD, tokens[0]):
        return "start the subject with PascalCase"
    if prefix == "TEX" and tokens[-1] in policy["maps"] and len(tokens) > 1:
        tokens.pop()
    if tokens[-1].isdigit() and re.fullmatch("[0-9]{2,}", tokens[-1]):
        tokens.pop()
    if len(tokens) > 1 and tokens[-1] in ("L", "R"):
        tokens.pop()
    for token in tokens:
        if token in ("L", "R") or not re.fullmatch(WORD, token):
            return "use PascalCase parts followed by optional _L or _R, _01 and texture map"
        if token in policy["reserved"] or re.fullmatch(r"(?:V|Copy|Final)[0-9]+", token, re.I):
            return f"remove production revision marker {token} or use lab/"
    owner = "/".join(parts[1:-1]) if parts[0] == "game" else ""
    try:
        expected = placement(policy, prefix, subject, owner, ext)
    except ValueError as exc:
        return str(exc)
    if path != expected:
        return f"expected {expected}"
    return ""


def compact(label):
    return re.sub("[^A-Za-z0-9]", "", label).casefold()


def suggest(root, args):
    policy = load(root)
    path = placement(policy, *args)
    issue = problem(path, policy)
    if issue:
        raise ValueError(issue)
    paths = files(root)
    if path in paths:
        return "Edit existing " + path
    for existing in sorted(paths):
        if args[0] == "AB" and existing.startswith(("spells/casting/", "data/abilities/")) and existing.endswith(".tres"):
            title = TITLE.search((root / existing).read_text(encoding="utf-8-sig"))
            if title and compact(title[1]) == compact(args[1]):
                return f"Edit existing {existing}\nMigration target only: {path}"
        if production(existing, policy) and existing != path:
            if PurePosixPath(existing).name.casefold() == PurePosixPath(path).name.casefold():
                raise ValueError(f"Name already in use at {existing}")
    return path


def files(root):
    if (root / ".git").exists():
        names = subprocess.check_output(["git", "ls-files", "-z", "--cached", "--others",
                                         "--exclude-standard"], cwd=root).decode("utf-8").split("\0")
        return {p for p in names if p and (root / p).is_file()}
    return {p.relative_to(root).as_posix() for p in root.rglob("*") if p.is_file()}


def production(path, policy):
    top = path.split("/")[0]
    return not top.startswith(".") and top not in policy["excluded_roots"]


def check(root, policy, paths, legacy):
    errors = []
    names = defaultdict(list)
    abilities = {}
    known = {p.casefold(): p for p in paths}
    canonical = {}
    for path in sorted(legacy - paths):
        errors.append(f"{path} retired. Mark its line with - in {BASELINE}")
    for path in sorted(paths):
        if not production(path, policy):
            continue
        file = PurePosixPath(path)
        for part in file.parents:
            key = str(part).casefold()
            if canonical.setdefault(key, part) != part:
                errors.append(f"{path} conflicts with folder case {canonical[key]}")
        if path != known[path.casefold()]:
            errors.append(f"Case collision {path} and {known[path.casefold()]}")
        if file.suffix in (".uid", ".import", ".bin"):
            parent = str(file.with_suffix(".gltf" if file.suffix == ".bin" else ""))
            if parent not in paths:
                errors.append(f"{path} missing companion source {parent}")
            continue
        if file.suffix in (".md", ".txt") or file.name.startswith("."):
            continue
        if path != "project.godot":
            names[file.name.casefold()].append(path)
            if path not in legacy:
                issue = problem(path, policy)
                if issue:
                    errors.append(f"{path} - {issue}")
        if file.suffix not in (".gd", ".tres", ".tscn", ".godot", ".gdshader", ".gdshaderinc"):
            continue
        source = (root / path).read_text(encoding="utf-8-sig")
        for match in REFERENCES.finditer(source):
            ref = match[1]
            if ref not in paths:
                target = known.get(ref.casefold())
                reason = "use " + target if target else "missing " + ref
                errors.append(f"{path} - res:// reference {reason}")
        if file.suffix == ".gd":
            for name in CLASS.findall(source):
                if not re.fullmatch(WORD, name):
                    errors.append(f"{path} - class_name must use PascalCase")
        if path.startswith(("data/", "spells/casting/")) and file.suffix == ".tres":
            resource = source.rsplit("[resource]", 1)[-1]
            for value in ID.findall(resource):
                if not re.fullmatch(SNAKE, value):
                    errors.append(f"{path} - keep stable snake_case IDs")
            title = TITLE.search(resource)
            if path.startswith("data/abilities/") or (path.startswith("spells/casting/") and title):
                key = ID.search(resource)
                if not title or not key:
                    errors.append(f"{path} - an ability requires id and title")
                    continue
                if path.startswith("data/") and compact(title[1]) != compact(file.stem[3:]):
                    errors.append(f"{path} - match the ability title {title[1]!r} and keep its ID")
                for field in ("id/" + key[1], "title/" + compact(title[1])):
                    if field in abilities:
                        errors.append(f"{path} - duplicate ability {field} in {abilities[field]}")
                    abilities[field] = path
            if path.startswith("data/") and re.search(r'^\[gd_resource type="(?:\w*Material\w*|\w*Texture\w*|Animation|ArrayMesh)"', source):
                errors.append(f"{path} - put art resources with their owner under game/")
    for group in names.values():
        if len(group) > 1 and any(p not in legacy for p in group):
            errors.append("Duplicate production filename " + ", ".join(group))
    return errors


def validate(root, report=False):
    policy = load(root)
    paths = files(root)
    lines = (root / BASELINE).read_text(encoding="utf-8").splitlines()
    # A migration may retire an exact path with a leading minus. No additions.
    original = "".join(line.removeprefix("-") + "\n" for line in lines)
    if sha256(original.encode()).hexdigest() != CHECKPOINT:
        raise ValueError(f"{BASELINE} must preserve the paths and order of 21a601f. Only prefix retired paths with -")
    legacy = {p for p in lines if not p.startswith("-")}
    if any(p.split("/")[0] not in policy["legacy_roots"] + ["game"] for p in legacy):
        raise ValueError("A legacy root still has active files")
    errors = check(root, policy, paths, legacy)
    if report:
        print(f"Naming checks / {len(errors)} issues / {len(legacy)} checkpoint paths ({sum(p.endswith('.gd') for p in legacy)} scripts)")
    return errors
