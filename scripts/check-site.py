#!/usr/bin/env python3
"""Check every link between the pages of the site.

A link must lead to a file, and its #fragment to an id on that page. Redirect
pages and absolute links to https://www.ferrosa.ai are checked the same way.
"""
from __future__ import annotations

import html.parser
import re
import sys
import urllib.parse
from functools import cache
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs"
SITE = "https://www.ferrosa.ai"
# scripts/fetch-release-versions.sh writes these when the site is deployed.
DEPLOYED = {DOCS / name for name in ("LATEST", "LATEST-MEMORY", "LATEST-FORGE", "versions.json")}
REFRESH = re.compile(r"^\s*\d+\s*;\s*url=(.+)$", re.IGNORECASE)


class SiteParser(html.parser.HTMLParser):
    def __init__(self) -> None:
        super().__init__()
        self.refs: list[tuple[str, str]] = []
        self.ids: set[str] = set()

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        values = {key: value for key, value in attrs if value is not None}
        self.ids.update(values[key] for key in ("id", "name") if key in values)
        self.refs += [(key, values[key]) for key in ("href", "src") if key in values]
        if tag == "meta" and values.get("http-equiv", "").lower() == "refresh":
            redirect = REFRESH.match(values.get("content", ""))
            if redirect:
                self.refs.append(("redirect", redirect[1].strip("'\"")))


@cache
def parse(path: Path) -> SiteParser:
    parser = SiteParser()
    parser.feed(path.read_text(encoding="utf-8"))
    parser.close()
    return parser


def local_target(source: Path, raw: str) -> tuple[Path, str] | None:
    """The file and the fragment that a link leads to, or None for another site."""
    if raw == SITE or raw.startswith(SITE + "/"):
        source, raw = DOCS / "index.html", raw[len(SITE):].lstrip("/") or "index.html"
    parsed = urllib.parse.urlparse(raw)
    if parsed.scheme or parsed.netloc:
        return None
    path = urllib.parse.unquote(parsed.path)
    base = DOCS if path.startswith("/") else source.parent
    target = (base / path.lstrip("/")).resolve() if path else source
    if target.is_dir():
        target = target / "index.html"
    return target, urllib.parse.unquote(parsed.fragment)


def problem(source: Path, attr: str, raw: str) -> str | None:
    if raw.startswith("/") and not raw.startswith("//"):
        return f"root-absolute {attr} target {raw!r} breaks GitHub Pages project staging"
    found = local_target(source, raw)
    if found is None or found[0] in DEPLOYED:
        return None
    target, fragment = found
    if not target.is_file():
        return f"missing {attr} target {raw!r}"
    if fragment and target.suffix == ".html" and fragment not in parse(target).ids:
        return f"{attr} {raw!r}: {target.relative_to(ROOT)} has no id {fragment!r}"
    return None


def main() -> int:
    errors: list[str] = []
    for path in sorted(DOCS.rglob("*.html")):
        for attr, raw in parse(path).refs:
            error = problem(path, attr, raw)
            if error:
                errors.append(f"{path.relative_to(ROOT)}: {error}")
    if errors:
        print("\n".join(errors), file=sys.stderr)
        return 1
    print("site check passed")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
