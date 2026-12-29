#!/usr/bin/env bash
# Tests docs/install-memory.sh and docs/setup-memory.sh with a curl that serves
# two small stand-ins for the real installers.
set -uo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT
mkdir "${tmp}/bin"
cat > "${tmp}/bin/curl" <<'STUB'
#!/usr/bin/env bash
# curl -fsSL -o FILE URL
[[ "${FAIL_DOWNLOAD:-}" != yes ]] || exit 22
case "$4" in
  https://www.ferrosa.ai/install.sh) echo 'echo "database $*"; exit ${DATABASE_EXIT:-0}' > "$3" ;;
  https://raw.githubusercontent.com/ferrosadb/ferrosa-memory/main/scripts/install.sh)
    echo 'echo "memory ${FERROSA_MEMORY_VERSION:-latest}"' > "$3" ;;
  *) echo "unexpected address: $4" >&2; exit 22 ;;
esac
STUB
chmod +x "${tmp}/bin/curl"

failures=0
expect() { # <exit code> <text in the output> <script> [options]
  local code="$1" text="$2" script="$3" out got
  shift 3
  out="$(PATH="${tmp}/bin:${PATH}" bash "${root}/docs/${script}" "$@" 2>&1)"
  got=$?
  if [[ "${got}" == "${code}" && "${out}" == *"${text}"* ]]; then
    echo "ok   ${script} $*"
  else
    echo "FAIL ${script} $*: exit ${got}, not ${code}; output: ${out}"
    failures=$((failures + 1))
  fi
}

expect 0 "memory latest" install-memory.sh
expect 0 "memory v1.2.3" install-memory.sh --version v1.2.3 --no-service --force
expect 0 "memory latest" install-memory.sh --channel stable
expect 2 "no nightly channel" install-memory.sh --channel nightly
expect 2 "--service is gone" install-memory.sh --service
expect 2 "needs a value" install-memory.sh --version
expect 2 "unknown option: --what" install-memory.sh --what

expect 0 $'database \nmemory latest' setup-memory.sh
expect 0 $'database --version v9 --service --no-password\nmemory v1' \
  setup-memory.sh --version v9 --memory-version v1 --service --no-password --no-clone --no-nomic
expect 2 "fmem harness setup" setup-memory.sh --harness codex
expect 2 "unknown option" setup-memory.sh --what
export DATABASE_EXIT=7
expect 7 "database" setup-memory.sh
unset DATABASE_EXIT
export FAIL_DOWNLOAD=yes
expect 22 "" install-memory.sh
expect 22 "" setup-memory.sh

[[ "${failures}" == 0 ]] || { echo "${failures} failed"; exit 1; }
