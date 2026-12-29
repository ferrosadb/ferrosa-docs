#!/usr/bin/env bash
# Installs the Ferrosa database and Ferrosa Memory, one after the other. This
# address is kept for old links; it runs the two installers:
#
#   curl -fsSL https://www.ferrosa.ai/install.sh | bash
#   curl -fsSL https://raw.githubusercontent.com/ferrosadb/ferrosa-memory/main/scripts/install.sh | bash
#
# The database installer asks whether to start the database as a service. Say
# yes, or start it yourself before you use Ferrosa Memory.
set -euo pipefail

DATABASE_INSTALLER="https://www.ferrosa.ai/install.sh"
MEMORY_INSTALLER="https://raw.githubusercontent.com/ferrosadb/ferrosa-memory/main/scripts/install.sh"
GUIDE="https://www.ferrosa.ai/productdocs/memory/"

die() { printf 'setup-memory: %s\n' "$*" >&2; exit 2; }
value() { [ $# -ge 2 ] || die "$1 needs a value"; }

database_options=()
while [ $# -gt 0 ]; do
  case "$1" in
    --version)
      value "$@"; database_options+=(--version "$2"); shift 2 ;;
    --memory-version)
      value "$@"; export FERROSA_MEMORY_VERSION="$2"; shift 2 ;;
    --service|--no-service|--password|--no-password)
      database_options+=("$1"); shift ;;
    --no-clone|--no-nomic|--no-hooks|--no-hermes) shift ;;   # none of these happens here any more
    --clone|--nomic|--hooks|--hermes|--harness|--mcp-url)
      die "$1 is gone. Install first, then run 'fmem harness setup' to connect your agent. See $GUIDE" ;;
    -h|--help)
      echo "usage: setup-memory.sh [--version DATABASE_TAG] [--memory-version TAG]"
      echo "                       [--service|--no-service] [--password|--no-password]"
      echo "Runs $DATABASE_INSTALLER"
      echo "and  $MEMORY_INSTALLER"
      exit 0 ;;
    *) die "unknown option: $1" ;;
  esac
done

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl -fsSL -o "$tmp/database.sh" "$DATABASE_INSTALLER"
curl -fsSL -o "$tmp/memory.sh" "$MEMORY_INSTALLER"
# bash 3.2 on macOS calls an empty array unset, so expand it only if it is not.
bash "$tmp/database.sh" ${database_options[@]+"${database_options[@]}"}
bash "$tmp/memory.sh"
