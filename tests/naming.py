"""Naming, placement and documentation routing regressions."""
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

    def test_ability_lookup(self):
        path = "data/abilities/AB_Rimebind.tres"
        self.write(path, '[resource]\nid = "rime"\ntitle = "Rimebind"')
        self.write("tests/rime_cast.gd")
        self.assertIn("tests/rime_cast.gd", navigation.lookup(self.root, "Rimebind"))
        self.assertEqual("Edit existing " + path, naming.suggest(self.root, ["AB", "Rimebind"]))
        self.assertEqual("Edit existing " + path, naming.suggest(self.root, ["AB", "Rime_Bind"]))
        for i in range(12):
            self.write(f"game/shared/TEX_Rime_{i:02}.png")
        self.assertEqual(navigation.lookup(self.root, "rime").splitlines()[0], path)

    def test_ability_and_data_conflicts(self):
        alt = naming.suggest(self.root, ["AB", "FrostNova_Alt"])
        self.write(alt, '[resource]\nid = "frost_nova_alt"\ntitle = "Frost Nova Alt"')
        self.assertEqual(naming.validate(self.root), [])
        self.write("data/abilities/AB_Frost_NovaAlt.tres", '[resource]\nid = "frost_nova_alt"\ntitle = "Frost NovaAlt"')
        self.write("data/abilities/AB_Mist.tres", '[resource]\nid = "Ice"\ntitle = "Fog"')
        self.write("data/characters/enemies/ENM_Mist.tres", '[gd_resource type="ShaderMaterial"]')
        texture = "data/presentation/hand_effects/HFX_Halo.tres"
        self.write(texture, '[gd_resource type="GradientTexture2D"]')
        problems = naming.validate(self.root)
        self.assertTrue(any(texture in issue and "art resources" in issue for issue in problems))
        for word in ("duplicate ability id", "duplicate ability title", "match the ability title", "snake_case IDs", "art resources"):
            self.assertTrue(any(word in issue for issue in problems), problems)

    def test_catalog_entry_ids(self):
        catalog = "data/catalogs/CAT_Gloves.tres"
        fixture = '[sub_resource type="Resource" id="Linen"]\nid = "Bad_ID"\n[resource]\n'
        self.write(catalog, fixture)
        self.assertTrue(any("snake_case IDs" in msg for msg in naming.validate(self.root)))
        self.write(catalog, fixture.replace("Bad_ID", "linen").replace("[resource]", 'title = "Linen Wraps"\n[resource]'))
        self.assertFalse(naming.validate(self.root))
        self.assertIn(catalog, navigation.lookup(self.root, "LinenWraps"))
        self.assertIn(catalog, navigation.lookup(self.root, "linen"))

    def test_path_case_sidecars_and_duplicates(self):
        self.write("game/abilities/frost/TEX_Frost.png")
        self.write("game/shared/TEX_Frost.png")
        self.write("game/shared/TEX_Missing.png.import")
        self.write("game/shared/SCN_Frost.tscn", '[ext_resource path="res://game/shared/TEX_frost.png"]')
        self.write("framework/core/test.gd", 'class_name bad_name\nconst X = preload("res://missing.tres")')
        errors = naming.validate(self.root)
        for word in ("Duplicate", "use game/shared/TEX_Frost.png", "companion", "missing.tres", "class_name"):
            self.assertTrue(any(word in e for e in errors), errors)
        with self.assertRaises(ValueError):
            naming.suggest(self.root, ["TEX", "Frost", "abilities/fire"])

    def test_retired_paths_are_checked(self):
        old = "spells/casting/rime.tres"
        self.write(old, '[resource]\nid = "rime"\ntitle = "Rimebind"')
        self.assertEqual(naming.suggest(self.root, ["AB", "Rimebind"]), "data/abilities/AB_Rimebind.tres")
        self.write("game/cast_camera.gd", 'const MAIN = preload("res://missing.tscn")')
        self.write("enemies/cantor/alert.wav")
        self.write("enemies/warden/alert.wav")
        errors = naming.validate(self.root)
        for path in (old, "game/cast_camera.gd", "enemies/cantor/alert.wav", "enemies/warden/alert.wav"):
            self.assertTrue(any(e.startswith(path + " - ") and "reference" not in e for e in errors), errors)
        self.assertIn("game/cast_camera.gd - res:// reference missing missing.tscn", errors)
        self.assertIn("Duplicate production filename enemies/cantor/alert.wav, enemies/warden/alert.wav", errors)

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
