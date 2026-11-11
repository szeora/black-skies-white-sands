#!/bin/bash
# Takes screenshots in a window. Usage: tests/look.sh [script] — a script under tests/looks/
# (default: shot), named to the game through its environment (tests/hook.gd adds it beside the
# game) and run windowed at SHOT_SIZE (1600x900), with a scratch folder of its own to keep saves
# and settings in (core/user_data.gd): empty as a first launch finds it, or begun as a copy of
# the player's own with SHOT_PLAYER=1 (to see the game as they have it). Nothing of the player's
# is written and the project file is never edited, as with tests/run.sh. The script saves its
# pictures under SHOTS (default /tmp/bsws_shots) and is told what to shoot through SHOT_*
# environment variables (tests/looks/shot.gd says which).
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-/Users/grupotaak/Downloads/Jogos/Godot.app/Contents/MacOS/Godot}"
export SHOTS="${SHOTS:-/tmp/bsws_shots}"
mkdir -p "$SHOTS"
script="${1:-shot}"
if ! grep -q '^TestHook="\*res://tests/hook.gd"' project.godot; then
  echo "project.godot does not register res://tests/hook.gd as the TestHook autoload" >&2
  exit 1
fi
if [ ! -f "tests/looks/${script}.gd" ]; then
  echo "no look is called '${script}' (tests/looks/ holds them)" >&2
  exit 1
fi
root="$(mktemp -d "${TMPDIR:-/tmp}/bsws_look.XXXXXX")"
tidy() {
  case "$root" in */bsws_look.*) rm -rf "$root" ;; esac
}
trap tidy EXIT
if [ "${SHOT_PLAYER:-0}" = "1" ]; then
  PLAYER="$HOME/Library/Application Support/Godot/app_userdata/Black Skies White Sands"
  for kept in settings.json settings.json.bak; do
    [ -f "$PLAYER/$kept" ] && cp "$PLAYER/$kept" "$root/"
  done
  [ -d "$PLAYER/saves" ] && cp -R "$PLAYER/saves" "$root/"
fi
BSWS_USER_ROOT="$root" BSWS_TEST_SCRIPT="res://tests/looks/${script}.gd" \
    perl -e 'alarm shift; exec @ARGV' "${SHOT_SECONDS:-240}" "$GODOT" --path . \
    --log-file "$root/godot.log" --resolution "${SHOT_SIZE:-1600x900}" \
    > "$SHOTS/look.log" 2>&1
grep -E 'SCRIPT ERROR|ERROR: .*shader|SHADER ERROR|Shader compilation|SHOT ' "$SHOTS/look.log" \
    | head -40
