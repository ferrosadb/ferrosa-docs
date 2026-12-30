#!/usr/bin/env bash
# Copy the tested tutorials of a product repository into sources/<product>/.
#
#   scripts/sync-from-repo.sh ferrosa --ref v0.48.0
#   scripts/sync-from-repo.sh --check
#
# A tutorial is written and tested in the repository of its product. This site
# only renders it. Do not edit a file under sources/<product>/tutorials here:
# change it in the product repository, let its CI run it, then sync again.
#
# What is copied:
#   docs/tutorials/                   -> sources/<product>/tutorials/
#   scripts/docs/doc_blocks.sha256    -> sources/<product>/doc_blocks.sha256
#   install/install.sh (ferrosa only) -> docs/install.sh
#
# sources/<product>/SOURCE records the repository, the ref and the commit.
#
# --check copies nothing. For every product it fetches the recorded commit and
# fails if that commit is not on the main branch of the public repository, or if
# a file here differs from it. CI runs it, so a page cannot be published before
# its tested source is.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
products="ferrosa ferrosa-memory forge"

usage() {
  echo "usage: scripts/sync-from-repo.sh PRODUCT --ref REF [--repo URL_OR_FOLDER]"
  echo "       scripts/sync-from-repo.sh --check"
  echo "PRODUCT is one of: ${products}"
}
die() { echo "sync-from-repo: $*" >&2; exit 1; }

tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT

# Every file that comes from a checkout of a product, as "from<TAB>to" lines.
copies() { # <product>
  printf '%s\t%s\n' docs/tutorials "sources/$1/tutorials"
  printf '%s\t%s\n' scripts/docs/doc_blocks.sha256 "sources/$1/doc_blocks.sha256"
  if [[ "$1" == ferrosa ]]; then
    printf '%s\t%s\n' install/install.sh docs/install.sh
  fi
}

sync_product() { # <product> <ref> <repo>
  local product="$1" ref="$2" repo="$3" checkout="${tmp}/$1" commit
  git init --quiet "${checkout}"
  git -C "${checkout}" fetch --quiet --depth 1 "${repo}" "${ref}" || die "cannot fetch ${ref} from ${repo}"
  git -C "${checkout}" checkout --quiet --detach FETCH_HEAD
  commit="$(git -C "${checkout}" rev-parse HEAD)"
  [[ -d "${checkout}/docs/tutorials" ]] || die "${product} ${ref} has no docs/tutorials"

  mkdir -p "${root}/sources/${product}"
  local from to
  while IFS=$'\t' read -r from to; do
    if [[ -d "${checkout}/${from}" ]]; then
      rsync -a --delete "${checkout}/${from}/" "${root}/${to}/"
    else
      cp "${checkout}/${from}" "${root}/${to}"
    fi
  done < <(copies "${product}")

  {
    echo "repository: ferrosadb/${product}"
    echo "ref: ${ref}"
    echo "commit: ${commit}"
  } > "${root}/sources/${product}/SOURCE"
  echo "synced ${product} ${ref} (${commit})"
}

recorded() { # <product> <key>
  sed -n "s/^$2: //p" "${root}/sources/$1/SOURCE"
}

check_product() { # <product>
  local product="$1" checkout="${tmp}/$1" commit problems=0 from to
  commit="$(recorded "${product}" commit)"
  [[ "${commit}" =~ ^[0-9a-f]{40}$ ]] || die "sources/${product}/SOURCE names no commit"
  git clone --quiet --filter=blob:none --no-checkout \
    "https://github.com/ferrosadb/${product}.git" "${checkout}" || die "cannot clone ${product}"
  if ! git -C "${checkout}" merge-base --is-ancestor "${commit}" origin/main 2>/dev/null; then
    echo "::error::${product}: ${commit} is not on the main branch of ferrosadb/${product}. Merge the tutorials there, then run: scripts/sync-from-repo.sh ${product} --ref main" >&2
    return 1
  fi
  git -C "${checkout}" checkout --quiet --detach "${commit}"
  while IFS=$'\t' read -r from to; do
    if ! diff -r "${checkout}/${from}" "${root}/${to}" >&2; then
      echo "::error::${to} differs from ${from} of ferrosadb/${product} at ${commit}" >&2
      problems=1
    fi
  done < <(copies "${product}")
  [[ "${problems}" == 0 ]] || return 1
  echo "${product}: same as ferrosadb/${product} at ${commit}"
}

if [[ "${1:-}" == --check ]]; then
  [[ $# == 1 ]] || { usage >&2; exit 2; }
  failed=0
  found=0
  for product in ${products}; do
    [[ -d "${root}/sources/${product}/tutorials" ]] || continue
    found=$((found + 1))
    check_product "${product}" || failed=1
  done
  [[ "${found}" -gt 0 ]] || die "sources/ holds no tutorials"
  exit "${failed}"
fi

product=""
ref=""
repo=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --ref) ref="${2:?--ref needs a value}"; shift 2 ;;
    --repo) repo="${2:?--repo needs a value}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    -*) usage >&2; exit 2 ;;
    *) [[ -z "${product}" ]] || { usage >&2; exit 2; }; product="$1"; shift ;;
  esac
done
[[ " ${products} " == *" ${product} "* && -n "${product}" && -n "${ref}" ]] || { usage >&2; exit 2; }
sync_product "${product}" "${ref}" "${repo:-https://github.com/ferrosadb/${product}.git}"
