# CLAUDE.md

This repository is public. Everything in it is published, including `specs/`,
comments and commit messages.

## Name only public repositories

A page, script or comment may name only repositories that a reader can open.
Memory is `ferrosadb/ferrosa-memory`: link to it and download from it.
`scripts/guard-public-names.sh` holds the list and CI runs it. Add a repository
to the list when it becomes public, not before.

Do not write internal task ids, host names, home folders or credentials.

## Commands on a tutorial page are tested

The pages under `sources/*/tutorials/` are rendered to `docs/productdocs/`. A
command on such a page comes from `steps.sh`, and the output that it shows comes
from `expected/`. A job runs both in order on a clean machine.

- Do not edit the rendered page. Change the source, then run
  `python3 scripts/generate-product-docs.py` and `python3 scripts/build-docs-nav.py`.
- `sources/ferrosa`, `sources/ferrosa-memory` and `sources/forge` are copies.
  Change them in their own repository and run `scripts/sync-from-repo.sh`.
- When a command fails, fix the product or the page. Do not skip the command and
  do not loosen the output that the page shows.

README.md explains the layout, the checks and the deployment.
