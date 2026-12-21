"""Local guide review behavior in a disposable directory. No real review is recorded."""
from contextlib import redirect_stdout
import io
import os
import subprocess
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import guide_review as review


class GuideReview(unittest.TestCase):
    def setUp(self):
        old = Path.cwd()
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.addCleanup(os.chdir, old)
        os.chdir(temp.name)
        self.fx = Path("data/presentation/hand_effects/HFX_Charged.tres")
        self.guide = Path("docs/creative/vfx-direction.md")
        for path in (self.fx, self.guide):
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text("first iteration", encoding="utf-8")
        self.paths = [self.fx.as_posix(), self.guide.as_posix()]

    def record(self, areas, guide):
        with redirect_stdout(io.StringIO()):
            review.record(self.paths, [areas, guide, "Checked the change against the hold and release"])

    def test_refine_charged_twice(self):
        self.assertEqual(set(review.pending(self.paths)), {"vfx", "guides"})
        self.record("vfx,guides", self.guide.as_posix())
        self.assertEqual(review.pending(self.paths), [])
        self.fx.write_text("more finger light", encoding="utf-8")
        self.assertEqual(review.pending(self.paths), ["vfx"])
        self.record("vfx", self.guide.as_posix())
        self.guide.write_text("new capture", encoding="utf-8")
        self.assertEqual(set(review.pending(self.paths)), {"vfx", "guides"})

    def test_retirement_and_reverted_guide(self):
        self.record("vfx,guides", self.guide.as_posix())
        self.assertEqual(review.pending(self.paths[:1]), ["vfx"])
        self.fx.unlink()
        self.guide.unlink()
        self.assertEqual(set(review.pending(self.paths)), {"vfx", "guides"})
        self.record("vfx,guides", self.guide.as_posix())
        self.assertEqual(review.pending(self.paths), [])
        self.fx.write_text("reintroduced", encoding="utf-8")
        self.assertEqual(review.pending(self.paths), ["vfx"])

    def test_scope_and_no_change(self):
        with self.assertRaises(ValueError):
            self.record("vfx", "docs/unrelated.md")
        with self.assertRaises(ValueError):
            self.record("unknown", "unchanged")
        with self.assertRaises(ValueError):
            review.record(self.paths, ["vfx", "unchanged", " "])
        self.record("vfx", "unchanged")
        self.assertEqual(review.pending(self.paths), ["guides"])
        self.assertEqual(review.pending(["docs/generated/catalog.md"]), [])
        self.assertEqual(review.pending([]), [])

    def test_partial_revert_orphans_guide(self):
        self.record("vfx,guides", self.guide.as_posix())
        self.fx.unlink()
        self.assertEqual(review.pending(self.paths[1:]), ["guides"])

    def test_second_retirement_after_new_baseline(self):
        clean = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
        sandbox = patch.dict(os.environ, clean, clear=True)
        sandbox.start()
        self.addCleanup(sandbox.stop)

        def git(*args):
            subprocess.run(["git", "-c", "user.name=Test", "-c", "user.email=test@example.invalid",
                            "-c", "commit.gpgsign=false", "-c", "core.hooksPath=.no-hooks", *args],
                           check=True, stdout=subprocess.DEVNULL)
        git("init", "--quiet")
        git("add", "docs")
        git("commit", "-m", "original guide")
        self.guide.unlink()
        self.record("guides", self.guide.as_posix())
        self.assertEqual(review.pending(self.paths), ["vfx"])
        self.guide.write_text("replacement", encoding="utf-8")
        git("commit", "-am", "another guide at the same path")
        self.guide.unlink()
        self.assertEqual(set(review.pending(self.paths)), {"vfx", "guides"})

    def test_shared_and_new_domains(self):
        self.assertEqual(set(review.groups(["game/characters/witch/atelier/cast_focus.gd"])), {"spells","enemies","vfx"})
        self.assertEqual(set(review.groups(["game/characters/witch/atelier/paint/SHD_Paint.gdshader"])), {"gear","gloves","hands"})
        self.assertEqual(set(review.groups(["future-loot/table.json"])), {"project"})
        self.assertEqual(set(review.groups(["data/catalogs/CAT_Gloves.tres"])), {"gear", "gloves"})
        self.assertEqual(set(review.groups(["data/characters/movement/MOV_Witch.tres"])), {"play", "audio"})
        self.assertEqual(set(review.groups(["framework/characters/pursuit_profile.gd"])), {"enemies"})
        self.assertEqual(set(review.groups(["lab/fingers/grasp/sound/bake.py", "tools/rime_audio.py"])), {"audio"})
        self.assertEqual(set(review.groups(["game/abilities/shared/BAKE_Stretch.json"])), {"hands", "spells", "vfx"})
        for prefixes, topics in review.RULES:
            self.assertTrue(set(topics.split()).issubset(review.AREAS))
            for prefix in prefixes:
                self.assertEqual(set(review.groups([prefix + "example"])), set(topics.split()))


if __name__ == "__main__":
    unittest.main()
