#!/bin/sh
# Follow the home's canonical calendar: read it again, write the changed event files, then run the privacy check.
# Used by .github/workflows/follow.yml; runs the same way on a Mac for a test.
#
#   CALENDAR_SYNC_LOCAL="$(cat sync.local.toml)" sh scripts/follow.sh [--dry]      (as Actions does, from a secret)
#   CALENDAR_SYNC_LOCAL_FILE=/path/to/sync.local.toml sh scripts/follow.sh [--dry]  (a local test)
#
# The addresses come only from that secret or file: written to a private temporary file, masked in Actions' logs,
# never printed, never committed. Exit 0 with "followed: N file(s)" or "nothing to follow"; exit 1 when the check
# fails, and then nothing is committed or published.
set -eu
cd "$(dirname "$0")/.."
write="--write"; [ "${1:-}" = "--dry" ] && write=""
src="${CALENDAR_SYNC_LOCAL_FILE:-}"
if [ -z "$src" ]; then
  if [ -z "${CALENDAR_SYNC_LOCAL:-}" ]; then
    echo "::notice::No CALENDAR_SYNC_LOCAL secret: this calendar does not follow a canonical calendar yet. Nothing done."
    exit 0
  fi
  umask 077
  src="$(mktemp "${RUNNER_TEMP:-${TMPDIR:-/tmp}}/sync-local.XXXXXX")"
  printf '%s\n' "$CALENDAR_SYNC_LOCAL" > "$src"
  trap 'mv "$src" "$src.done" 2>/dev/null || true' EXIT
fi
python3 -I scripts/mask-addresses.py "$src"
# Only the counts and the held-back reasons are shown; the event files' own diff stays out of the log.
python3 -I scripts/sync.py --local "$src" $write | grep -vE '^(\+|-|@@| |\\)' || true
if ! python3 -I tools/calgen.py check; then
  echo "::error::The privacy check failed: nothing is committed or published. The lines above name each file and the kind of thing found (cut short)."
  exit 1
fi
echo "followed: $(git status --porcelain -- events | wc -l | tr -d ' ') file(s) changed"
