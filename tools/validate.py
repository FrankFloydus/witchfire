"""Read-only, offline checks for the project's documentation and Codex files."""

import json
import os
import re
from pathlib import Path
from urllib.parse import unquote

try:
    import tomllib
except ImportError:  # Python 3.10
    tomllib = None


_SKIP = {".git", ".godot", ".witchfire", "proof", ".cache", "cache", "__pycache__", ".venv", "node_modules"}
_FIELDS = ("name", "description", "developer_instructions")
_FENCE = re.compile(r"^ {0,3}(`{3,}|~{3,})")
_LINK = re.compile(
    r"(?:(?<!\\)\[[^\]]*\]\(\s*|^ {0,3}\[[^\]]+\]:\s*)"
    r"(?:<([^>]+)>|((?:\\.|[^\s()\\]|\([^()]*\))+))"
)


def _links(text):
    """Yield the line and relative destination of links, images and definitions."""
    fence = None
    for number, line in enumerate(text.splitlines(), 1):
        if fence:
            if fence.fullmatch(line):
                fence = None
            continue
        if match := _FENCE.match(line):
            marker = match[1]
            fence = re.compile(rf" {{0,3}}{marker[0]}{{{len(marker)},}}\s*")
            continue
        line = re.sub(r"(`+).*?\1", "", line)
        for match in _LINK.finditer(line):
            raw = match[1] or match[2]
            dest = unquote(re.split(r"[?#]", raw, maxsplit=1)[0])
            if dest and not re.match(r"^(?:[/\\]|[a-zA-Z][\w+.-]*:)", dest):
                yield number, re.sub(r"\\([() ])", r"\1", dest)


def _profile(text):
    if tomllib is not None:
        return tomllib.loads(text)

    # These profiles store their three top-level fields as JSON-quoted strings.
    result = {}
    for number, line in enumerate(text.splitlines(), 1):
        if line.lstrip().startswith("["):
            break
        key, _, value = line.partition("=")
        key = key.strip()
        if key not in _FIELDS:
            continue
        if key in result:
            raise ValueError(f"line {number} repeats {key}")
        value = value.strip()
        try:
            item, end = json.JSONDecoder().raw_decode(value)
        except ValueError as exc:
            raise ValueError(f"line {number} invalid value for {key}") from exc
        tail = value[end:].lstrip()
        if tail and not tail.startswith("#"):
            raise ValueError(f"line {number} unexpected text after {key}")
        result[key] = item
    return result


def _has_text(value):
    return isinstance(value, str) and bool(value.strip())


def _check_hooks(config, issues):
    events = config.get("hooks")
    if not isinstance(events, dict):
        issues.append(".codex/hooks.json: expected a hooks object")
        return
    for event, groups in events.items():
        label = f".codex/hooks.json: {event}"
        if not isinstance(groups, list):
            issues.append(f"{label} must be a list")
            continue
        for i, group in enumerate(groups):
            entries = group.get("hooks") if isinstance(group, dict) else None
            if not isinstance(entries, list):
                issues.append(f"{label}[{i}] needs a hooks list")
                continue
            for j, entry in enumerate(entries):
                key = f"{label}[{i}].hooks[{j}]"
                if not isinstance(entry, dict) or not _has_text(entry.get("type")):
                    issues.append(f"{key} missing hook type")
                elif entry["type"] == "command" and not _has_text(entry.get("command")):
                    issues.append(f"{key} missing command")


def validate(root: Path) -> list[str]:
    """Return repository-relative diagnostics without invoking any hooks."""
    root = root.resolve()
    issues = []

    def read(path, parse):
        try:
            return parse(path.read_text(encoding="utf-8-sig"))
        except (OSError, ValueError) as exc:
            reason = exc.strerror if isinstance(exc, OSError) else str(exc)
            issues.append(f"{path.relative_to(root).as_posix()}: {reason}")
            return None

    def config(path):
        def object_from_json(text):
            obj = json.loads(text)
            if not isinstance(obj, dict):
                raise ValueError("expected a JSON object")
            return obj

        return read(path, object_from_json)

    for directory, dirs, files in os.walk(root):
        folder = Path(directory)
        dirs[:] = sorted(d for d in dirs if d not in _SKIP and folder / d != root / "docs/private")
        for file in sorted(files):
            if not file.lower().endswith(".md"):
                continue
            path = folder / file
            for line, dest in read(path, _links) or ():
                if not (folder / dest).exists():
                    issues.append(f"{path.relative_to(root).as_posix()}:{line}: missing link {dest}")

    for path in sorted((root / ".codex/agents").glob("wf_*.toml")):
        profile = read(path, _profile)
        if profile is not None:
            for key in _FIELDS:
                if not _has_text(profile.get(key)):
                    issues.append(f".codex/agents/{path.name}: missing or empty {key}")

    index = ".agents/plugins/marketplace.json"
    marketplace = config(root / index)
    if marketplace is not None:
        if not _has_text(marketplace.get("name")):
            issues.append(f"{index}: missing name")
        plugins = marketplace.get("plugins")
        if not isinstance(plugins, list):
            issues.append(f"{index}: expected a plugins list")
            plugins = []
        for i, plugin in enumerate(plugins):
            label = f"{index}: plugins[{i}]"
            if not isinstance(plugin, dict) or not _has_text(plugin.get("name")):
                issues.append(f"{label} missing name")
                continue
            source = plugin.get("source")
            if not isinstance(source, dict) or not _has_text(source.get("source")):
                issues.append(f"{label} missing source")
                continue
            if source["source"] != "local":
                continue
            if not _has_text(source.get("path")):
                issues.append(f"{label} missing local path")
                continue
            try:
                folder = (root / source["path"]).resolve()
            except (ValueError, OSError, RuntimeError):
                issues.append(f"{label} invalid local path {source['path']}")
                continue
            if not folder.is_relative_to(root) or not folder.is_dir():
                issues.append(f"{label} invalid local path {source['path']}")
                continue
            manifests = [folder / "plugin.json", folder / ".codex-plugin/plugin.json"]
            if not any(path.is_file() for path in manifests):
                issues.append(f"{label} missing plugin manifest at {source['path']}")
            for path in manifests:
                if not path.is_file():
                    continue
                manifest = config(path)
                if manifest is None:
                    continue
                name = path.relative_to(root).as_posix()
                if manifest.get("name") != plugin["name"]:
                    issues.append(f"{name}: expected marketplace name {plugin['name']}")
                if "skills" in manifest:
                    skills = manifest["skills"]
                    if not _has_text(skills) or not (folder / skills).is_dir():
                        issues.append(f"{name}: invalid skills directory")

    hooks = config(root / ".codex/hooks.json")
    if hooks is not None:
        _check_hooks(hooks, issues)
    return issues
