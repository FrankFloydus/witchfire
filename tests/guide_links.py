"""Run with python -B tests/guide_links.py from the project root."""

import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
from validate import validate


class GuideLinks(unittest.TestCase):
    def setUp(self):
        project = tempfile.TemporaryDirectory()
        self.addCleanup(project.cleanup)
        self.root = Path(project.name)
        self.write(".agents/plugins/marketplace.json", '{"name":"test","plugins":[]}')
        self.write(".codex/hooks.json", '{"hooks":{}}')

    def write(self, name, text):
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")
        return path

    def test_skill_and_chapter_sections(self):
        self.write(".agents/skills/spell/SKILL.md", "[Play](../../../docs/creative/vfx.md#review-in-play)")
        self.write("docs/creative/vfx.md", "## Review in Play\n[checks](../verification.md#rendered-checks)\n"
                  "[effects]: ../../effects/README.md#flight")
        self.write("docs/verification.md", "## Rendered checks")
        self.write("effects/README.md", "## Flight")
        self.assertEqual(validate(self.root), [])
        self.write("docs/creative/vfx.md", "## Review\n[checks](../verification.md#rendered-checks)\n"
                  "[effects]: ../../effects/README.md#flight")
        self.write("docs/verification.md", "## Checks")
        self.write("effects/README.md", "## Contact")
        self.assertCountEqual(validate(self.root), [
            ".agents/skills/spell/SKILL.md:1: missing section ../../../docs/creative/vfx.md#review-in-play",
            "docs/creative/vfx.md:2: missing section ../verification.md#rendered-checks",
            "docs/creative/vfx.md:3: missing section ../../effects/README.md#flight",
        ])

    def test_same_file_and_code_examples(self):
        self.write("docs/creative/README.md", """## **Play**: Étude ###
## Play: Étude
[first](#play-%C3%A9tude) [second](#play-étude-1)
`[example](#missing)` [external](https://example.org/#missing)
~~~
# Example
[example](missing.md)
~~~
[broken](#example)
""")
        self.assertEqual(validate(self.root), ["docs/creative/README.md:9: missing section #example"])

    def test_explicit_and_underlined_sections(self):
        self.write("docs/gear.md", """First look
=====
New gear
-----
<a name="legacy"></a> <span id='current'></span>
[1](#first-look) [2](#new-gear) [3](#legacy) [4](#current)
`<a name="hidden"></a>` [broken](#hidden)
""")
        self.assertEqual(validate(self.root), ["docs/gear.md:7: missing section #hidden"])

    def test_reel_media(self):
        self.write("docs/creative/reel.html", """<video src="../images/retro.mp4?v=2#t=4"></video>
<a href='../images/Play%20Native.mp4'>Native</a>
<script>const text = '<img src="example.png">'</script>
<!-- <a href="missing.mp4"> -->
<a href="https://example.org/"></a><img src="//example.org/a.png">
""")
        retro = self.write("docs/images/retro.mp4", "")
        native = self.write("docs/images/Play Native.mp4", "")
        self.assertEqual(validate(self.root), [])
        retro.unlink()
        native.unlink()
        self.assertCountEqual(validate(self.root), [
            "docs/creative/reel.html:1: missing link ../images/retro.mp4",
            "docs/creative/reel.html:2: missing link ../images/Play Native.mp4",
        ])


if __name__ == "__main__":
    unittest.main()
