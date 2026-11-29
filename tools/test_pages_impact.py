import unittest
from pages_impact import affects_pages

class PagesImpactTest(unittest.TestCase):
    def test_non_runtime(self):
        for p in ("docs/a.md", "packages/fmds/test/a.dart",
                  "apps/render_lab/test/goldens/a.png", "README.md",
                  "tools/preflight.sh"):
            self.assertFalse(affects_pages(p), p)

    def test_runtime_and_unknown(self):
        for p in ("packages/fmds/lib/a.dart", "packages/fmds/shaders/a.frag",
                  "apps/render_lab/web/index.html", "apps/render_lab/pubspec.yaml",
                  "packages/fmds/pubspec.lock", ".github/workflows/web.yml",
                  "new_directory/a"):
            self.assertTrue(affects_pages(p), p)

if __name__ == "__main__":
    unittest.main()
