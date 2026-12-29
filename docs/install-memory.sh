#!/usr/bin/env bash
# Installs Ferrosa Memory. This address is kept for old links; it runs the
# installer of the ferrosa-memory repository:
#
#   curl -fsSL https://raw.githubusercontent.com/ferrosadb/ferrosa-memory/main/scripts/install.sh | bash
#
# Ferrosa Memory needs a running Ferrosa database. Install that first:
#
#   curl -fsSL https://www.ferrosa.ai/install.sh | bash
set -euo pipefail

INSTALLER="https://raw.githubusercontent.com/ferrosadb/ferrosa-memory/main/scripts/install.sh"
GUIDE="https://www.ferrosa.ai/productdocs/memory/"

die() { printf 'install-memory: %s\n' "$*" >&2; exit 2; }
value() { [ $# -ge 2 ] || die "$1 needs a value"; }

while [ $# -gt 0 ]; do
  case "$1" in
    --version)
      value "$@"; export FERROSA_MEMORY_VERSION="$2"; shift 2 ;;
    --channel)
      value "$@"
      [ "$2" = stable ] || die "there is no $2 channel any more; name a release with --version"
      shift 2 ;;
    --force|--no-service) shift ;;   # the installer always replaces, and sets up no service
    --service) die "--service is gone: your agent starts the server. $GUIDE has other ways to run it" ;;
    --tarball) die "--tarball is gone: set FERROSA_MEMORY_BASE_URL to a folder of releases instead" ;;
    -h|--help)
      echo "usage: install-memory.sh [--version TAG]"
      echo "Runs $INSTALLER"
      exit 0 ;;
    *) die "unknown option: $1" ;;
  esac
done

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl -fsSL -o "$tmp/install.sh" "$INSTALLER"
bash "$tmp/install.sh"
