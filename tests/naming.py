"""Naming, placement, documentation routing and checkpoint regressions."""
from pathlib import Path
import posixpath
import tempfile
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import guide_review
import naming
import navigation
from validate import _markdown


class Naming(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.rules = naming.load(ROOT)
        self.write(naming.RULES, (ROOT / naming.RULES).read_text(encoding="utf-8"))

    def write(self, name, text=""):
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")

    def test_round_trip(self):
        for area in ("game", "data"):
            for prefix, (exts, *_) in self.rules[area].items():
                owner = self.rules["game_paths"].get(prefix, "abilities/") + "sample" if area == "game" else ""
                subject = "Robe_Sample" if prefix == "LEG" else "Sample"
                for ext in exts.split(","):
                    path = naming.placement(self.rules, prefix, subject, owner, ext)
                    self.assertEqual(naming.problem(path, self.rules), "", path)
        for args, result in [
            (["TEX", "HandCast_Halo", "abilities/shared/hand_cast", "tres"], "game/abilities/shared/hand_cast/TEX_HandCast_Halo.tres"),
            (["GD", "cast_resolver", "framework/combat"], "framework/combat/cast_resolver.gd"),
            (["TEX", "FrostNova_L_01_BC", "abilities/frost_nova"], "game/abilities/frost_nova/TEX_FrostNova_L_01_BC.png"),
            (["LEG", "Robe_TheFinalHour"], "data/items/legendaries/robes/LEG_Robe_TheFinalHour.tres"),
            (["ITM", "Ring_Iron"], "data/items/bases/rings/ITM_Ring_Iron.tres"),
            (["HFX", "Rimebind"], "data/presentation/hand_effects/HFX_Rimebind.tres"),
            (["AB", "FrostNova"], "data/abilities/AB_FrostNova.tres"),
        ]:
            self.assertEqual(naming.suggest(self.root, args), result)

    def test_wrong_place_and_name(self):
        for name in [
            "data/abilities/STS_Frozen.tres", "data/abilities/AB_FrostNova.TRES",
            "game/abilities/rime/AB_Rime.tres", "game/characters/warden/SCN_Warden.tscn",
            "game/random/TEX_Test.png", "framework/abilities/Ice.gd", "framework/random/ice.gd",
            "framework/abilities/AB_Ice.tres", "spells/casting/AB_Ice.tres", "extra/AB_Ice.tres",
            "data/abilities/AB_frost.tres", "data/abilities/AB_Frost_Final.tres",
            "data/abilities/AB_Frost_V2.tres", "data/abilities/AB_Frost_1.tres",
            "game/shared/TEX_Blood-L.png", "game/shared/TEX_Ice_01_L.png",
            "game/shared/TEX_Ice.wav", "game/shared/UNKNOWN_Fire.png", "game/Foo/TEX_Ice.png",
            "game/abilities/fire/UI_Fire.tscn", "game/shared/TEX_.png",
        ]:
            self.assertTrue(naming.problem(name, self.rules), name)
        for args in [["GD", "foo", "../framework"], ["TEX", "Ice", "shared/../oops"], ["AB", "Frost", "game"]]:
            with self.assertRaises(ValueError):
                naming.suggest(self.root, args)

    def test_migrated_lookup(self):
        path = "data/abilities/AB_Rimebind.tres"
        self.write(path, '[resource]\nid = "rime"\ntitle = "Rimebind"')
        self.write("tests/rime_cast.gd")
        self.assertIn("tests/rime_cast.gd", navigation.lookup(self.root, "Rimebind"))
        self.assertEqual("Edit existing " + path, naming.suggest(self.root, ["AB", "Rimebind"]))

    def test_legacy_and_conflicts(self):
        old = "spells/casting/rime.tres"
        source = '[resource]\nid = "rime"\ntitle = "Rimebind"'
        self.write(old, source)
        self.assertIn(old, navigation.lookup(self.root, "Rimebind"))
        for i in range(12):
            self.write(f"game/shared/TEX_Rime_{i:02}.png")
        self.assertEqual(navigation.lookup(self.root, "rime").splitlines()[0], old)
        alt = naming.suggest(self.root, ["AB", "FrostNova_Alt"])
        self.write(alt, '[resource]\nid = "frost_nova_alt"\ntitle = "Frost Nova Alt"')
        self.assertFalse(naming.check(self.root, self.rules, naming.files(self.root), {old}))
        self.assertIn("Edit existing " + old, naming.suggest(self.root, ["AB", "Rimebind"]))
        self.write("data/abilities/AB_Rimebind.tres", source)
        self.write("data/abilities/AB_Mist.tres", '[resource]\nid = "Ice"\ntitle = "Fog"')
        self.write("data/characters/enemies/ENM_Mist.tres", '[gd_resource type="ShaderMaterial"]')
        texture = "data/presentation/hand_effects/HFX_Halo.tres"
        self.write(texture, '[gd_resource type="GradientTexture2D"]')
        problems = naming.check(self.root, self.rules, naming.files(self.root), {old})
        self.assertTrue(any(texture in issue and "art resources" in issue for issue in problems))
        for word in ("duplicate ability id", "ability title", "snake_case IDs", "art resources"):
            self.assertTrue(any(word in issue for issue in problems), problems)

    def test_path_case_sidecars_and_duplicates(self):
        self.write("game/abilities/frost/TEX_Frost.png")
        self.write("game/shared/TEX_Frost.png")
        self.write("game/shared/TEX_Missing.png.import")
        self.write("game/shared/SCN_Frost.tscn", '[ext_resource path="res://game/shared/TEX_frost.png"]')
        self.write("framework/core/test.gd", 'class_name bad_name\nconst X = preload("res://missing.tres")')
        errors = naming.check(self.root, self.rules, naming.files(self.root), set())
        for word in ("Duplicate", "use game/shared/TEX_Frost.png", "companion", "missing.tres", "class_name"):
            self.assertTrue(any(word in e for e in errors), errors)
        with self.assertRaises(ValueError):
            naming.suggest(self.root, ["TEX", "Frost", "abilities/fire"])

    def test_checkpoint_cannot_grow(self):
        self.write(naming.BASELINE, "game/bad.png\n")
        with self.assertRaisesRegex(ValueError, "21a601f"):
            naming.validate(self.root)
        self.assertTrue(naming.check(self.root, self.rules, set(), {"spells/casting/old.tres"}))

    def test_short_document_routes(self):
        # Keep the existing Markdown graph navigable without a second index.
        guides = {}
        for file in (ROOT / "docs").rglob("*.md"):
            path = file.relative_to(ROOT).as_posix()
            if path.startswith("docs/private/"):
                continue
            links = _markdown(file.read_text(encoding="utf-8"))[1]
            guides[path] = {posixpath.normpath(posixpath.join(posixpath.dirname(path), ref.split("#")[0]))
                            for _, ref in links if ".md" in ref}
        seen = {"docs/index.md"}
        for _ in range(2):
            seen.update(set().union(*(guides.get(path, set()) for path in seen)))
        self.assertFalse(guides.keys() - seen, sorted(guides.keys() - seen))

    def test_routes_and_sections(self):
        self.write("test.md", "# Intro\n## Test\n```\n## Ignore\n```\n### Child\ncontent\n## Next\nother")
        self.assertIn("content", navigation.read(self.root, "test.md#test"))
        self.assertNotIn("other", navigation.read(self.root, "test.md#test"))
        self.assertNotIn("#ignore", navigation.read(self.root, "test.md"))
        self.assertIn("spells", guide_review.groups(["data/abilities/AB_Bolt.tres"]))
        self.assertIn("enemies", guide_review.groups(["game/characters/enemies/cantor/SCN_Cantor.tscn"]))
        self.assertIn("gear", guide_review.groups(["data/items/legendaries/robes/LEG_Robe_Veil.tres"]))
        self.assertIn("hands", guide_review.groups(["data/gestures/GST_Cast.tres"]))
        self.assertIn("gloves", guide_review.groups(["game/characters/witch/atelier/gloves/glove_cuts.gd"]))
        self.assertIn("gear", guide_review.groups(["game/characters/witch/atelier/paint/SHD_Wardrobe.gdshader"]))
        self.assertIn("play", guide_review.groups(["game/environments/catacombs/LVL_Main.tscn"]))
        self.assertIn("hands", guide_review.groups(["game/abilities/shared/twin_push/BAKE_TwinPush_Hold.json"]))
        self.assertIn("spells", guide_review.groups(["data/catalogs/CAT_Play.tres"]))
        self.assertEqual(set(guide_review.groups(["game/ui/meter/SFX_Meter_Tick.wav"])), {"ui", "audio"})
        for profile in (ROOT / ".codex/agents").glob("*.toml"):
            content = profile.read_text(encoding="utf-8")
            self.assertIn("wf.py naming", content, profile)
            if profile.stem != "wf_review":
                self.assertIn("wf.py where", content, profile)
        self.assertLessEqual(len((ROOT / "docs/handoff.md").read_text(encoding="utf-8")), 1600)


if __name__ == "__main__":
    unittest.main()
