#!/usr/bin/env bash
# Copy the AsciiDoc sources of the database examples from ferrosadb/ferrosa.
# scripts/sync-from-repo.sh copies the tutorials of every product.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ferrosa_repo="${FERROSA_REPO_URL:-https://github.com/ferrosadb/ferrosa.git}"
ferrosa_ref="${FERROSA_REF:-main}"

usage() {
  cat <<'EOF'
Usage: scripts/sync-from-ferrosa.sh [options]

Options:
  --repo <url>        Ferrosa git remote. Default: https://github.com/ferrosadb/ferrosa.git
  --ref <ref>         Branch, tag, or SHA to sync. Default: main
  -h, --help          Show this help
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --repo) ferrosa_repo="$2"; shift 2 ;;
    --ref) ferrosa_ref="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown flag: $1" >&2; usage >&2; exit 2 ;;
  esac
done

tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT

git init --quiet "${tmp}/ferrosa"
git -C "${tmp}/ferrosa" fetch --quiet --depth 1 "${ferrosa_repo}" "${ferrosa_ref}"
git -C "${tmp}/ferrosa" checkout --quiet --detach FETCH_HEAD

mkdir -p "${repo_root}/sources/ferrosa"
rsync -a --delete \
  --exclude target \
  --exclude '*/target' \
  "${tmp}/ferrosa/examples/" \
  "${repo_root}/sources/ferrosa/examples/"

echo "synced ferrosa ${ferrosa_ref}"
