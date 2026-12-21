"""Small, read-only views over the same files, heading parser and review routes."""
from pathlib import Path
import re

import guide_review
import naming
from validate import _markdown


def read(root, query):
    name, _, anchor = query.partition("#")
    path = (root / name).resolve()
    if not path.is_relative_to(root.resolve()) or path.suffix != ".md" or not path.is_file():
        raise ValueError("Choose a project Markdown file and optional #heading")
    text = path.read_text(encoding="utf-8-sig")
    sections = {}
    _markdown(text, sections)
    if not anchor:
        return "\n".join(f"{line+1} #{slug}" for slug, (line, _) in sections.items())
    if anchor not in sections:
        raise ValueError(f"No #{anchor}. Use wf.py read {name} to list headings.")
    start, level = sections[anchor]
    lines = text.splitlines()
    end = next((i for i, depth in sections.values() if i > start and depth <= level), len(lines))
    return "\n".join(lines[start:end]).strip()


def refs(root, query):
    from project_inventory import inventory
    report = inventory(root)
    path = query.removeprefix("res://")
    if path not in report["files"]:
        raise ValueError("Use an exact project path. Try wf.py lookup first.")
    lines = [path]
    for key, label, peer in (("target", "In", "source"), ("source", "Out", "target")):
        matches = sorted({(r[peer], r["line"], r["kind"]) for r in report["references"] if r[key] == path})
        matches.sort(key=lambda row: row[2] not in ("godot", "uid", "gltf"))
        lines.append(f"{label} ({len(matches)})")
        lines.extend(f"  {other}  ({kind}, source line {line})" for other, line, kind in matches[:15])
        if len(matches) > 15:
            lines.append("  More in wf.py inventory json")
    notes = [r for r in report["manual"] if path in (r["source"], r.get("target"))]
    lines.extend(f"Manual {r['reason']} at {r['source']} {r.get('line', '')}" for r in notes[:5])
    return "\n".join(lines)


def lookup(root, query):
    policy = naming.load(root)
    paths = naming.files(root)
    term = re.sub("[^a-z0-9]", "", query.lower())
    if not term:
        raise ValueError("Supply a content name")
    matches = {}
    exact_ids = set()
    for path in sorted(paths):
        file = Path(path)
        if not naming.production(path, policy) or file.suffix in (".uid", ".import", ".md"):
            continue
        stem = naming.compact(file.stem)
        rank = 1 if term == stem else 2 if term in stem else 4
        if file.suffix == ".tres":
            source = (root / path).read_text(encoding="utf-8-sig")
            # A title in a catalog should find that entry's ID, not every sibling.
            for entry in re.split(r"(?m)^\[(?:sub_resource\b|resource\])", source):
                ids = naming.ID.findall(entry)
                labels = [naming.compact(label) for label in naming.TITLE.findall(entry) + ids]
                if term in labels:
                    rank = 0
                    exact_ids.update(ids)
                elif any(term in label for label in labels):
                    rank = min(rank, 2)
        if rank < 4:
            matches[path] = rank
    if not matches:
        return "No production filename or resource title found"
    # Tests may still use the stable ID after an asset rename.
    lines = sorted(matches, key=lambda p: (matches[p], p))[:10]
    keys = {p.split("/")[-1].split(".")[0] for p in lines} | {term} | exact_ids
    if len(matches) > 10:
        lines.append(f"Showing 10 of {len(matches)} matches")
    for topic in guide_review.groups(matches):
        lines.append(f"{topic} -> " + ", ".join(guide_review.AREAS[topic][:2]))
    tests = [p for p in sorted(paths) if p.startswith("tests/") and p.endswith((".gd", ".py"))
             and any(key in Path(p).stem for key in keys)]
    if tests:
        lines.append("Related tests by name -> " + ", ".join(tests[:5]))
    return "\n".join(lines)
