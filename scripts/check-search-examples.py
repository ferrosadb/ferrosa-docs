#!/usr/bin/env python3
# Copyright (C) 2026, Ferrosa, Inc.
# SPDX-License-Identifier: Apache-2.0

"""Verify the text users copy from the Search guides, including NDJSON newlines."""

from html.parser import HTMLParser
from pathlib import Path
import re
import sys


class Listings(HTMLParser):
    def __init__(self):
        super().__init__()
        self.blocks = []
        self.active = False

    def handle_starttag(self, tag, attrs):
        if tag == "code" and dict(attrs).get("data-lang") == "bash":
            self.blocks.append("")
            self.active = True

    def handle_endtag(self, tag):
        if tag == "code":
            self.active = False

    def handle_data(self, data):
        if self.active:
            self.blocks[-1] += data


def check(tested):
    site = Path(__file__).resolve().parents[1]
    sources = site / "sources/ferrosa/examples/search"
    docs = site / "docs/database/examples"
    names = {p.name for p in tested.glob("*.adoc")}
    if not names or names != {p.name for p in sources.glob("*.adoc")}:
        sys.exit("Search guide inventory differs from the pinned Ferrosa revision")
    index = (docs / "index.html").read_text()
    sidebar = (
        (site / "docs/productdocs/database/getting-started.html")
        .read_text()
        .split("<!-- docs-sidebar:end -->")[0]
    )
    for name in names:
        if f'href="../../database/examples/{Path(name).stem}.html"' not in sidebar:
            sys.exit(f"{name} is missing from the docs sidebar")
        link = f'<dt class="hdlist1"><a href="{Path(name).stem}.html"><strong>'
        if index.count(link) != 1:
            sys.exit(f"{name} needs its own tutorial entry on the examples index")
    count = 0
    for name in sorted(names):
        src = (tested / name).read_text()
        if (sources / name).read_text() != src:
            sys.exit(f"{name} differs from the tested Ferrosa source")
        expected = re.findall(r"^\[source,bash\]\n----\n(.*?)\n----$", src, re.M | re.S)
        parsed = Listings()
        parsed.feed((docs / Path(name).with_suffix(".html")).read_text())
        parsed.close()
        if not expected or parsed.blocks != expected:
            sys.exit(f"{name} has missing or altered shell commands in the HTML")
        count += sum(cmd.startswith("curl ") for cmd in expected)
    if count != 124:
        sys.exit(f"Expected 124 Search requests, found {count}")
    print(f"All {count} published curl commands match the Ferrosa CI sources.")


if __name__ == "__main__":
    check(Path(sys.argv[1]))
