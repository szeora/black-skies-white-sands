#!/bin/bash
# Runs the probe suite headless. Usage: tests/run.sh [probe ...]   (default: every probe)
# Each probe is named to the game through its environment (tests/hook.gd adds it beside the
# game) and given a scratch folder of its own to keep saves and settings in (core/user_data.gd),
# empty as a first launch finds it. Nothing of the player's is read or written and the project
# file is never edited, so a run can be cut short, overlap another, or go on while the game is
# played from the editor. Needs GODOT pointing at the engine binary (see CLAUDE.md).
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-/Users/grupotaak/Downloads/Jogos/Godot.app/Contents/MacOS/Godot}"
LOGS="${LOGS:-/tmp/bsws_probes}"
mkdir -p "$LOGS"
# The hook is what adds a probe to the game. Without its autoload line no probe would run, and
# the suite would pass by checking nothing. Refuse to.
if ! grep -q '^TestHook="\*res://tests/hook.gd"' project.godot; then
  echo "FAIL: project.godot does not register res://tests/hook.gd as the TestHook autoload" >&2
  exit 1
fi
if [ "$#" -eq 0 ]; then
  set -- $(ls tests/probes | sed -n 's/_probe\.gd$//p')
fi
"$GODOT" --headless --path . --log-file "$LOGS/import.log" --import >/dev/null 2>&1
failed=0
for probe in "$@"; do
  root="$(mktemp -d "${TMPDIR:-/tmp}/bsws_probe.XXXXXX")"
  # A probe quits itself; the watchdog only stops one that hangs. It counts seconds, not frames:
  # scenes load on a worker thread, and headless frames run so fast while one loads (about 5 us
  # each) that a frame limit would stop a probe mid-load.
  BSWS_USER_ROOT="$root" BSWS_TEST_SCRIPT="res://tests/probes/${probe}_probe.gd" \
      "$GODOT" --headless --path . --log-file "$root/godot.log" --fixed-fps 60 \
      > "$LOGS/$probe.log" 2>&1 &
  running=$!
  ticks=0
  while kill -0 "$running" 2>/dev/null; do
    if [ "$ticks" -ge $(( ${PROBE_SECONDS:-300} * 5 )) ]; then
      kill "$running" 2>/dev/null
      break
    fi
    sleep 0.2
    ticks=$((ticks + 1))
  done
  wait "$running" 2>/dev/null
  case "$root" in */bsws_probe.*) rm -rf "$root" ;; esac
  result="$(grep -E 'done fails=' "$LOGS/$probe.log" | tail -1)"
  errors="$(grep -c 'SCRIPT ERROR' "$LOGS/$probe.log")"
  if [ -z "$result" ] || ! echo "$result" | grep -q 'fails=0' || [ "$errors" != "0" ]; then
    failed=1
    echo "FAIL $probe: ${result:-no result} ($errors script errors) — $LOGS/$probe.log"
    grep -E '^FAIL' "$LOGS/$probe.log" | head -5
  else
    echo "ok   $probe: $(grep -c '^PASS' "$LOGS/$probe.log") checks"
  fi
done
exit $failed
