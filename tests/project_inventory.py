"""Run with python -B tests/project_inventory.py. Fixtures never open Godot."""

import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from tools.project_inventory import inventory, summary


class ProjectInventory(unittest.TestCase):
    def setUp(self):
        tree = tempfile.TemporaryDirectory()
        self.addCleanup(tree.cleanup)
        self.root = Path(tree.name)
        self.put("project.godot", 'run/main_scene="res://game/main.tscn"')
        self.put("game/main.tscn", '[ext_resource path="res://game/run.gd" id="1"]\n'
                  '[editable path="Stage/Witch"]')

    def put(self, name, text=""):
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")

    def test_static_paths_uids_and_cycles(self):
        self.put("game/run.gd", 'const A = preload("res://spells/ice.tres")\n'
                  'const B = preload("uid://sprite")\nconst C = load("../lab/vfx.gdshader")')
        self.put("game/run.gd.uid", "uid://runner")
        self.put("lab/vfx.gdshader", '#include "common.gdshaderinc"')
        self.put("lab/common.gdshaderinc")
        self.put("spells/ice.tres", '[gd_resource type="Resource" format=3]\n'
                  '[ext_resource uid="uid://runner" path="res://game/run.gd" id="1"]')
        self.put("art/ice.png")
        self.put("art/ice.png.import", 'uid="uid://sprite"\nsource_file="res://art/ice.png"\n'
                  'dest_files=["res://.godot/imported/ice.ctex"]')
        report = inventory(self.root)
        self.assertEqual(report["manual"], [])
        self.assertEqual(report["designer_candidates"], ["spells/ice.tres"])
        self.assertEqual(report["counts"]["by_origin"]["sidecar"], 2)
        self.assertEqual(report["files"]["game/run.gd.uid"]["owner"], "game/run.gd")
        self.assertCountEqual(report["entry_points"]["game/main.tscn"], [
            "game/main.tscn", "game/run.gd", "spells/ice.tres", "lab/vfx.gdshader",
            "lab/common.gdshaderinc", "art/ice.png"])

    def test_review_paths_case_and_generated_data(self):
        self.put("game/run.gd", 'load("res://art/Ice.png")\nload("res://art/%s.png" % name)\n'
                  'load(path)\nconst SLOT = "user://progress.json"\npreload("uid://lost")')
        self.put("art/ice.png")
        self.put("world/mesh.res")
        self.put("player/atelier/motion.json", "[]")
        self.put("spells/casting/twin_push/level_hold.json", "[]")
        self.put("docs/generated/naming.md")
        report = inventory(self.root)
        self.assertEqual(report["counts"]["by_origin"]["generated"], 3)
        self.assertEqual(report["designer_candidates"], [])
        self.assertEqual(report["counts"]["manual"], {
            "case": 1, "dynamic": 2, "user": 1, "opaque": 1, "uid": 1})
        issue = next(e for e in report["manual"] if e["reason"] == "case")
        self.assertEqual((issue["line"], issue["candidates"]), (1, ["art/ice.png"]))

    def test_support_files_and_hidden_sources(self):
        self.put("game/run.gd")
        self.put("lab/art/.gdignore")
        self.put("lab/art/ink.png")
        self.put("lab/art/list.json", '{"file":"ink.png"}')
        self.put("docs/guide.md", "[manifest](../lab/art/list.json#ink)")
        self.put("art/mesh.gltf", '{"images":[{"uri":"../lab/art/ink.png"}]}')
        self.put("tools/atelier.html")
        self.put("tests/read.py", 'target = "Atelier-preview.html" if preview else "Atelier.html"')
        self.put("tools/export.mjs", "const lib = path.join(root, 'lab/art');\n"
                  "const out = path.join(root, 'proof/hand_axes');\n"
                  "read(path.join(lib,'list.json'));\nwrite(path.join(out,'Atelier.html'));")
        report = inventory(self.root)
        self.assertEqual(report["files"]["lab/art/ink.png"]["hidden_by"], "lab/art/.gdignore")
        refs = {(r["kind"], r["target"]) for r in report["references"]}
        self.assertTrue({("json", "lab/art/ink.png"), ("link", "lab/art/list.json"),
                         ("gltf", "lab/art/ink.png"), ("tool", "lab/art/list.json")} <= refs)
        self.assertNotIn("case", report["counts"]["manual"])
        self.assertIn("proof/hand_axes/Atelier.html", [m.get("target") for m in report["manual"]])
        self.assertEqual([m["reason"] for m in report["manual"] if m["source"] == "tests/read.py"],
                         ["output", "output"])

    def test_portable_read_only_cli(self):
        self.put("game/run.gd")
        expected = inventory(self.root)
        for path in (".git", ".godot/scan", "docs/private/log.md", "proof/out.png",
                     ".codex/local/settings.json", "art/backup.blend1", ".env", "Play.lnk"):
            self.put(path, "unused")
        before = {p: p.stat().st_mtime_ns for p in self.root.rglob("*")}
        command = [sys.executable, "-B", str(ROOT / "tools/project_inventory.py"), "--root", str(self.root)]
        self.assertEqual(json.loads(subprocess.check_output(command + ["--json"])), expected)
        self.assertEqual(subprocess.check_output(command, text=True).strip(), summary(expected))
        self.assertEqual(before, {p: p.stat().st_mtime_ns for p in self.root.rglob("*")})
        self.assertNotIn(str(self.root), json.dumps(expected))


if __name__ == "__main__":
    unittest.main()
