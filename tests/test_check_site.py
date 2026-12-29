#!/usr/bin/env python3
"""Tests scripts/check-site.py on small sites with one mistake each."""
import importlib.util
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "scripts/check-site.py"


def errors(files: dict[str, str]) -> list[str]:
    spec = importlib.util.spec_from_file_location("check_site", SCRIPT)
    site = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(site)
    with tempfile.TemporaryDirectory() as folder:
        site.DOCS = Path(folder).resolve()
        site.ROOT = site.DOCS
        for name, text in files.items():
            path = site.DOCS / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8")
        found = [
            site.problem(page, attr, raw)
            for page in sorted(site.DOCS.rglob("*.html"))
            for attr, raw in site.parse(page).refs
        ]
    return [error for error in found if error]


class CheckSite(unittest.TestCase):
    def test_good_links(self):
        self.assertEqual(errors({
            "index.html": '<a href="a/#part">x</a><a href="https://example.com/no">x</a>',
            "a/index.html": '<h2 id="part"></h2><a href="#part">x</a><a href="../index.html">x</a>'
                            '<a href="https://www.ferrosa.ai/a/#part">x</a>',
        }), [])

    def test_missing_file(self):
        self.assertIn("missing href target 'b.html'", errors({"index.html": '<a href="b.html">x</a>'})[0])

    def test_missing_fragment(self):
        found = errors({"index.html": '<a href="b.html#gone">x</a>', "b.html": '<p id="here"></p>'})
        self.assertIn("has no id 'gone'", found[0])

    def test_missing_redirect_target(self):
        found = errors({"index.html": '<meta http-equiv="refresh" content="0; url=b.html#x">'})
        self.assertIn("missing redirect target", found[0])

    def test_missing_page_by_its_full_address(self):
        found = errors({"index.html": '<a href="https://www.ferrosa.ai/gone.html">x</a>'})
        self.assertIn("missing href target", found[0])

    def test_root_absolute(self):
        self.assertIn("root-absolute", errors({"index.html": '<a href="/a.html">x</a>'})[0])


if __name__ == "__main__":
    unittest.main()
