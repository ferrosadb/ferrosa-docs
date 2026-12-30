# Ferrosa Docs

Website and documentation of Ferrosa Database, Ferrosa Memory and Forge.

This repository owns the standalone deployable static site under `docs/`.
It is intentionally separate from the Ferrosa engine repositories so website
updates are not blocked by unrelated storage, cluster, or CQL CI failures.

Our tests do not run the commands on this page.

Production URL: <https://www.ferrosa.ai/>

This repository owns the deployed site. The cutover from the legacy
`ferrosadb/ferrosa` Pages site is complete, and the custom domain moved from
`www.ferrosadb.com` to `www.ferrosa.ai` on 2026-08-24; `ferrosadb.com`
now 301-redirects here, preserving paths.

## QA URLs

- Home page: <https://ferrosadb.github.io/ferrosa-docs/>
- Set up everything: <https://ferrosadb.github.io/ferrosa-docs/productdocs/suite/walkthrough.html>
- Database docs: <https://ferrosadb.github.io/ferrosa-docs/productdocs/database/getting-started.html>
- Memory docs: <https://ferrosadb.github.io/ferrosa-docs/productdocs/memory/getting-started.html>
- Forge docs: <https://ferrosadb.github.io/ferrosa-docs/productdocs/forge/getting-started.html>
- Database examples: <https://ferrosadb.github.io/ferrosa-docs/database/examples/>

## Layout

```text
docs/                    Published static site and installer scripts
sources/<product>/tutorials  Tested AsciiDoc tutorials, copied from the product repository
sources/<product>/SOURCE     The commit they were copied from
sources/suite/tutorials  The walkthrough through all three products, which this repository owns
sources/ferrosa/examples  AsciiDoc example sources mirrored from ferrosadb/ferrosa
templates/               The page around a rendered tutorial, and a start for hand-written pages
theme/                   Stylesheet and docinfo for the generated examples (this repo owns it)
scripts/                 Local generation, validation, and sync helpers
scripts/docs/            The checker that runs the commands of a tutorial, the same file in every product repository
tests/                   Tests of the scripts
specs/                   Architecture notes for this docs repo
```

## Adding a docs page

Documentation lives under `docs/productdocs/<product>/`. Every page shares one
stylesheet, `docs/productdocs/docs.css` — pages carry no `<style>` block of their
own unless they genuinely need a rule the stylesheet does not provide.

There are two kinds of page. A page that tells a reader what to run is a tutorial.

### A tutorial

1. Write it in the repository of the product, under `docs/tutorials/NAME/`. The
   commands are in `steps.sh`, the output that the page shows is in `expected/`,
   and a CI job there runs them in order on a clean machine.
2. After it is merged, copy it here: `scripts/sync-from-repo.sh <product> --ref main`.
3. Add it to that product's `pages` array in `docs/productdocs/nav.json`.
4. Run `python3 scripts/generate-product-docs.py`, `python3 scripts/build-docs-nav.py`
   and `python3 scripts/check-site.py`.

The rendered page says in its first line where it comes from. Do not edit it.

The walkthrough in `sources/suite/tutorials/` is the only tutorial that belongs
to this repository. `suite-walkthrough.yml` runs it every day, and on each change
to it, on Linux and macOS, with the latest public releases. After an edit, run
`python3 scripts/docs/doc_blocks.py lock sources/suite/tutorials --docs README.md`.
`scripts/docs/README.md` describes the format.

### A hand-written page

1. Copy a hand-written page, such as `docs/productdocs/database/migration.html`, to
   `docs/productdocs/<product>/<name>.html`.
2. Replace the `<title>`, the `<meta name="description">` and the body. Leave the
   header, the footer and the `<!-- docs-* -->` marker comments exactly as they are.
3. If the page shows commands or queries, keep the sentence `Our tests do not run
   the commands on this page.` `check-site.py` asks for it.
4. Add one entry to that product's `pages` array in `docs/productdocs/nav.json`, in
   reading order. The label is a short form of the page's own `<h1>`.
5. Run `python3 scripts/build-docs-nav.py`. It writes the sidebar and the prev/next
   links into every page.
6. Run `python3 scripts/check-site.py` and confirm it prints `site check passed`.

Notes:

- Do not add colour literals to a page. Use the tokens in `docs.css`; they are the
  Ferrosa AI design system (see `docs/design-system.html`).
- **Everything between the `<!-- docs-sidebar:start/end -->` and
  `<!-- docs-prevnext:start/end -->` markers is generated.** Hand-edits there are
  overwritten on the next run, and CI regenerates and fails on drift. Change `nav.json` instead.
- The generator is idempotent, and it only walks `docs/productdocs/`. It skips
  any file there whose name starts with `_`.
- The sidebar lists the pages of the current product. The other products show
  their name only.
- The `index.html` in `docs/productdocs/` and in each product's folder is a
  meta-refresh stub onto the first page. They carry no markers and the generator skips them.
- Pages that moved out of `docs/database/` and `docs/ferrosa-memory/` left redirect stubs behind at their old
  URLs. Those stubs must stay: the generated Asciidoctor examples link to the old
  paths, and that HTML cannot be hand-edited.

## Local Checks

Install Asciidoctor to render the tutorials and the examples:

```bash
gem install asciidoctor -v 2.0.20 --no-document
```

Run the docs checks:

```bash
bash scripts/guard-public-names.sh
scripts/sync-from-repo.sh --check
python3 scripts/docs/test_doc_blocks.py
python3 scripts/docs/doc_blocks.py check sources/suite/tutorials --docs README.md
bash tests/test_guard_public_names.sh
bash tests/test_memory_installers.sh
python3 tests/test_check_site.py
scripts/generate-example-docs.sh
python3 scripts/generate-product-docs.py
python3 scripts/build-docs-nav.py
python3 scripts/check-site.py
node scripts/check-contrast.mjs design.config.json

# the two rendered-page gates need the site served and Chrome
(cd docs && python3 -m http.server 8779 &)
node scripts/measure-anatomy.mjs design.config.json
node scripts/find-empty-bands.mjs design.config.json

git diff --check
```

### Design gates

Three checks, all driven by `design.config.json`. They need Node 18+ and (for
the last two) Chrome — no npm install. Each exits non-zero on failure.

| Script | Asserts |
|---|---|
| `check-contrast.mjs` | Every foreground/background pair meets WCAG 2.1 AA, in **every theme block each source declares** — dark, explicit light, and `prefers-color-scheme` — across `docs/design-system.html`, `theme/examples.css` and `docs/site.css`, including syntax colours on the code background. Prints `183 combinations checked, 0 below AA.` |
| `measure-anatomy.mjs` | A shared component computes **identically** across the pages that share it, at desktop and phone widths. It measures computed style in a real browser, so it catches which rule *won* — a specificity tie, a ported bare-element selector — which no stylesheet audit can see. |
| `find-empty-bands.mjs` | No band of dead vertical space over 200px, found by sampling what actually paints rather than by measuring element boxes. |

`check-contrast.mjs` replaced `check-brand-contrast.mjs`, which located theme
blocks with `indexOf` against the raw file. `site.css` documents its three theme
selectors in its header comment, so those mentions were found first: the dark
block resolved to a zero-length slice and every dark pair was silently skipped,
while the third block ran to EOF and gave each token its last value anywhere in
the file. It reported 127 clean comparisons while checking none of the site's
default palette. Blocks are now located in a comment-stripped copy — 183 real
comparisons. (The Ferrosa Memory design system was retired along with its page,
and its `--fm-` checker went with it.)

`check-site.py` checks every link inside the site, the part after `#`, redirects,
and full addresses that start with `https://www.ferrosa.ai/`.

`scripts/generate-example-docs.sh` regenerates `docs/database/examples/*.html`
from `sources/ferrosa/examples/**/*.adoc`. CI fails if generated HTML drifts
from the checked-in source.

The examples' **content** comes from that synced tree; their **presentation**
comes from `theme/`, which this repo owns:

```text
theme/examples.css          palette, type and layout (Ferrosa AI design system)
theme/docinfo.html          -> <head>: stylesheet, favicon, pre-paint theme script
theme/docinfo-header.html   -> after <body>: site header lockup + theme toggle
theme/docinfo-footer.html   -> before </body>: site footer, theme toggle, copy buttons
```

Keeping the theme here rather than in `sources/ferrosa/examples/theme/` is
deliberate: `sync-from-ferrosa.sh` rsyncs that tree with `--delete`, so a theme
stored there is silently reverted on the next sync.

`scripts/build-docs-nav.py` regenerates the docs sidebar and the prev/next links
from `docs/productdocs/nav.json`. CI fails
the same way if `docs/productdocs/` drifts from `nav.json`.

## Sync From Product Repos

Each product repository owns and tests its tutorials. This repository holds a
copy, so that a page and the commit it was tested at can be reviewed together.

```bash
scripts/sync-from-repo.sh ferrosa --ref main
scripts/sync-from-repo.sh ferrosa-memory --ref main
scripts/sync-from-repo.sh forge --ref main
python3 scripts/generate-product-docs.py
python3 scripts/build-docs-nav.py
python3 scripts/check-site.py
```

`sync-from-repo.sh` writes the commit into `sources/<product>/SOURCE`. For the
database it also copies the installer to `docs/install.sh`.
`sync-from-repo.sh --check` fails when a recorded commit is not on the `main`
branch of the public repository, or when a copy differs from it. CI runs it, so a
copy of a branch cannot be published. Sync again from `main` after the merge.

The database examples have their own script:

```bash
scripts/sync-from-ferrosa.sh --ref main
scripts/generate-example-docs.sh
```

The `Sync Docs Sources` workflow does the same for one product and opens a pull
request.

## Deployment

GitHub Pages deploys the checked-in `docs/` directory on pushes to `main`, and
on a daily schedule.

`docs/install.sh` is a copy of the database installer, which its repository
tests. `docs/setup-memory.sh` and `docs/install-memory.sh` run the installer of
Ferrosa Memory; they stay because the addresses are in use. `docs/setup.sh`
belongs to this repository.

### Version numbers

No page carries a version literal. Every version on the site is resolved at
**deploy time** from the latest stable public release of each product, so a new
release reaches the site with no commit and no PR — the next scheduled deploy
picks it up.

`scripts/fetch-release-versions.sh` runs in the Pages workflow just before the
artifact is uploaded, and writes four **gitignored build artifacts** into `docs/`:

```text
versions.json    { products: { ferrosa | memory | forge: {tag, version, minor} } }
LATEST           v-prefixed ferrosa tag        — fetched by install.sh / setup.sh
LATEST-MEMORY    v-prefixed ferrosa-memory tag — fetched by old copies of setup-memory.sh
LATEST-FORGE     v-prefixed forge tag
```

Pages mark the spot with a placeholder and `docs/versions.js` fills it in:

```html
<span class="fv" data-fv="ferrosa" data-fv-suffix=" — " hidden></span>active development
```

- `data-fv` — `ferrosa` | `memory` | `forge`
- `data-fv-part` — `tag` (`v0.19.1`, default) | `version` (`0.19.1`) | `minor` (`0.19`)
- `data-fv-prefix` / `data-fv-suffix` — literal text written around the number

Placeholders ship `hidden` and are revealed only once a real number is in them,
so a failed fetch leaves the sentence reading correctly rather than showing a
stale number or a dangling separator. The failure is logged to the console and
stamped on `<html>` as `data-fv-state="error"`. If a release feed is unreachable
the script exits non-zero, which **fails the deploy** instead of publishing a
site with missing versions.

To see real numbers in a local preview, run the script first — it needs `gh`
authenticated, and writes into your working tree:

```bash
scripts/fetch-release-versions.sh
```

Release-note sections (`What's new in vX.Y.Z`) are deliberately **not** wired to
this. They describe one specific release, so filling them from "latest" would
put the wrong heading over the right content.

## Production

The site is live at <https://www.ferrosa.ai/>, deployed from this repository.

This repo uses a **GitHub Actions** Pages deployment (`upload-pages-artifact` +
`deploy-pages`), so `docs/CNAME` does NOT control the custom domain — that is a
repository setting. Changing the file alone has no effect; the domain must be
set in Settings → Pages (or via `PUT /repos/{owner}/{repo}/pages`), and a fresh
deployment run is needed before the new hostname serves.

`ferrosadb.com` and `www.ferrosadb.com` 301-redirect here via a Cloudflare
Redirect Rule that preserves the path. That matters beyond tidiness: this site
also serves the install and update endpoints (`/LATEST`, `/install.sh`,
`/install-memory.sh`, `/setup.sh`, `/setup-memory.sh`), which are compiled into
already-installed clients. Those clients fetch with `curl -fsSL` and follow the
redirect, so the old domain must keep resolving and redirecting indefinitely.

### Search tutorials

Ferrosa CI runs the curl requests in `examples/search` on a disposable
authenticated node and compares them with the Elasticsearch 8.19.0 recordings.
Keep the source revision in the **Fetch the Search guides tested by Ferrosa CI**
step in sync with those guides. The site check compares the synced AsciiDoc
with that revision and the rendered shell listings with the tested commands,
including the final newline in each bulk body.

After refreshing the guides from a tested Ferrosa checkout, run

```sh
scripts/generate-example-docs.sh
python3 scripts/check-search-examples.py ../ferrosa/examples/search
scripts/check-site.py
```
