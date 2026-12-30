#!/usr/bin/env python3
"""Render the tested tutorials of every product into docs/productdocs/.

  sources/<repository>/tutorials/<page>/<page>.adoc
      -> docs/productdocs/<product>/<page>.html

The tutorials of ferrosa, ferrosa-memory and forge are copies that
scripts/sync-from-repo.sh made; their own CI runs every command in them.
sources/suite/tutorials belongs to this repository.

Every page gets the shell in templates/docs-page.html. The navigation between
the markers is written by scripts/build-docs-nav.py, so run that afterwards:

  scripts/generate-product-docs.py && scripts/build-docs-nav.py

Needs asciidoctor 2.0.20, the version CI installs, because another version can
write other HTML. ASCIIDOCTOR names another command to run it.
"""
from __future__ import annotations

import html
import os
import re
import shlex
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TEMPLATE = ROOT / "templates/docs-page.html"
PRODUCTDOCS = ROOT / "docs/productdocs"
ASCIIDOCTOR_VERSION = "2.0.20"

# folder in sources/ -> folder in docs/productdocs/, name in the page title
PRODUCTS = {
    "suite": ("suite", "Ferrosa"),
    "ferrosa": ("database", "Ferrosa Database"),
    "ferrosa-memory": ("memory", "Ferrosa Memory"),
    "forge": ("forge", "Ferrosa Forge"),
}

TAGS = re.compile(r"<[^>]+>")
H1 = re.compile(r"<h1>(.*?)</h1>\n", re.DOTALL)
PREAMBLE = re.compile(
    r'<div id="preamble">\n<div class="sectionbody">\n'
    r'<div class="paragraph">\n<p>(.*?)</p>\n</div>\n',
    re.DOTALL,
)
# Asciidoctor writes a cross-reference to another page as ../page/page.html.
PAGE_LINK = re.compile(r'href="\.\./([a-z0-9-]+)/\1\.html')
# A page lies in docs/tutorials/<page>/, so this is a file elsewhere in docs/ of its
# repository. The link works here too if the site has the same file.
REPOSITORY_LINK = re.compile(r'href="\.\./\.\./([A-Za-z0-9][\w./-]*)"')


def asciidoctor_command() -> list[str]:
    command = shlex.split(os.environ.get("ASCIIDOCTOR", "asciidoctor"))
    found = subprocess.run([*command, "--version"], capture_output=True, text=True, check=True)
    if not found.stdout.startswith(f"Asciidoctor {ASCIIDOCTOR_VERSION} "):
        first = found.stdout.partition("\n")[0]
        sys.exit(f"need asciidoctor {ASCIIDOCTOR_VERSION}, found: {first}")
    return command


def convert(command: list[str], source: Path) -> str:
    """The page as embedded HTML. Any warning of Asciidoctor is an error."""
    done = subprocess.run(
        [*command, "--failure-level=WARN", "--embedded", "-a", "showtitle",
         "-a", "reproducible", "-a", "source-highlighter!", "-o", "-", str(source)],
        capture_output=True, text=True,
    )
    if done.returncode != 0 or done.stderr:
        sys.exit(f"{source}: {done.stderr.strip()}")
    return done.stdout


def plain(fragment: str) -> str:
    return " ".join(html.unescape(TAGS.sub("", fragment)).split())


def heading(title: str) -> str:
    """The <h1> of the docs pages: the last word stands in the accent colour."""
    first, _, last = title.rpartition(" ")
    return f"<h1>{first} <span>{last}</span></h1>" if first else f"<h1>{last}</h1>"


def repository_link(link: re.Match[str], folder: str) -> str:
    """The link unchanged if the site has the file, else to the file on GitHub."""
    if (ROOT / "docs" / link[1]).is_file():
        return link[0]
    return f'href="https://github.com/ferrosadb/{folder}/blob/main/docs/{link[1]}"'


def page(body: str, source: Path, folder: str, product: str, label: str) -> str:
    title = H1.search(body)
    if not title:
        sys.exit(f"{source}: no title")
    body = PAGE_LINK.sub(r'href="\1.html', H1.sub("", body, count=1))
    body = REPOSITORY_LINK.sub(lambda link: repository_link(link, folder), body)
    intro = PREAMBLE.search(body)
    if not intro:
        sys.exit(f"{source}: the page must open with a paragraph that says what it is about")
    # The first paragraph is the subtitle; the rest of the preamble stays.
    body = body[:intro.start()] + '<div id="preamble">\n<div class="sectionbody">\n' + body[intro.end():]
    values = {
        "SOURCE": source.relative_to(ROOT).as_posix(),
        "TITLE": html.escape(f"{label} - {plain(title[1])}"),
        "DESCRIPTION": html.escape(plain(intro[1])),
        "PATH": f"productdocs/{product}/{source.stem}.html",
        "BODY": f'{heading(title[1])}\n<p class="subtitle">{intro[1]}</p>\n\n{body.strip()}',
    }
    return re.sub(r"\{\{(\w+)\}\}", lambda m: values[m[1]], TEMPLATE.read_text(encoding="utf-8"))


def main() -> int:
    command = asciidoctor_command()
    written = 0
    for folder, (product, label) in PRODUCTS.items():
        pages = sorted((ROOT / "sources" / folder / "tutorials").glob("*/*.adoc"))
        if not pages:
            sys.exit(f"sources/{folder}/tutorials holds no page")
        (PRODUCTDOCS / product).mkdir(exist_ok=True)
        for source in pages:
            text = page(convert(command, source), source, folder, product, label)
            (PRODUCTDOCS / product / f"{source.stem}.html").write_text(text, encoding="utf-8")
            written += 1
    print(f"product docs rendered: {written} pages")
    return 0


if __name__ == "__main__":
    sys.exit(main())
