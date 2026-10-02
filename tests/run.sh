#!/bin/bash
# Runs the probe suite headless. Usage: tests/run.sh [probe ...]   (default: every probe)
# Each probe is registered as the last autoload, run, and unregistered; project.godot is restored
# even when a run fails. Needs GODOT pointing at the engine binary (see CLAUDE.md).
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-/Users/grupotaak/Downloads/Jogos/Godot.app/Contents/MacOS/Godot}"
LOGS="${LOGS:-/tmp/bsws_probes}"
mkdir -p "$LOGS"
# The probes change settings and save into the slots as they test the menus; the player's own
# settings file and saves are kept aside and put back, so a run never leaves anything behind.
# They are kept beside the player's data and not under /tmp, which a restart empties: a run cut
# short (a crash, a power cut) leaves its copies there, and the next run puts them back before
# it does anything else, rather than taking the probe's leftovers for the player's own.
USERDATA="$HOME/Library/Application Support/Godot/app_userdata/Black Skies White Sands"
KEEP="$USERDATA/.probe_backup"
restore() {
  [ -d "$KEEP" ] || return
  if [ -f "$KEEP/project.godot" ] && { [ "$1" != "leftover" ] \
      || grep -q 'res://tests/probes/' project.godot; }; then
    cp "$KEEP/project.godot" project.godot
  fi
  for kept in settings.json settings.json.bak; do
    rm -f "$USERDATA/$kept"
    [ -f "$KEEP/$kept" ] && cp "$KEEP/$kept" "$USERDATA/"
  done
  if [ -d "$KEEP/saves" ]; then
    rm -rf "$USERDATA/saves" && cp -R "$KEEP/saves" "$USERDATA/"
  fi
  rm -rf "$KEEP"
}
if [ -d "$KEEP" ]; then
  echo "an earlier run was cut short: putting the player's settings and saves back first" >&2
  restore leftover
fi
mkdir -p "$KEEP"
cp project.godot "$KEEP/project.godot"
for kept in settings.json settings.json.bak; do
  [ -f "$USERDATA/$kept" ] && cp "$USERDATA/$kept" "$KEEP/"
done
[ -d "$USERDATA/saves" ] && cp -R "$USERDATA/saves" "$KEEP/"
trap restore EXIT
if [ "$#" -eq 0 ]; then
  set -- $(ls tests/probes | sed -n 's/_probe\.gd$//p')
fi
"$GODOT" --headless --path . --import >/dev/null 2>&1
failed=0
for probe in "$@"; do
  cp "$KEEP/project.godot" project.godot
  name="$(echo "${probe:0:1}" | tr '[:lower:]' '[:upper:]')${probe:1}Probe"
  sed -i '' -e "s#^PauseMenu=\"\*res://interface/pause/pause.tscn\"#&\\
${name}=\"*res://tests/probes/${probe}_probe.gd\"#" project.godot
  # The sed above is anchored on a literal autoload line. If that line ever moves, the anchor
  # stops matching, no probe is registered, and the suite passes by running nothing. Refuse to.
  if ! grep -q "^${name}=" project.godot; then
    echo "FAIL $probe: the autoload anchor in tests/run.sh no longer matches project.godot" >&2
    exit 1
  fi
  # A probe quits itself; the watchdog only stops one that hangs. It counts seconds, not frames:
  # scenes load on a worker thread, and headless frames run so fast while one loads (about 5 us
  # each) that a frame limit would stop a probe mid-load.
  "$GODOT" --headless --path . --fixed-fps 60 > "$LOGS/$probe.log" 2>&1 &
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
