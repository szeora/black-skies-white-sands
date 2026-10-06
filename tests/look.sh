#!/bin/bash
# Takes screenshots in a window. Usage: tests/look.sh [script] — a script under tests/looks/
# (default: shot), registered as the last autoload, run windowed at SHOT_SIZE (1600x900) and
# unregistered; project.godot and the player's settings and saves are restored even when a run
# fails, as tests/run.sh does. The script saves its pictures under SHOTS (default /tmp/bsws_shots)
# and is told what to shoot through SHOT_* environment variables (tests/looks/shot.gd says which).
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-/Users/grupotaak/Downloads/Jogos/Godot.app/Contents/MacOS/Godot}"
export SHOTS="${SHOTS:-/tmp/bsws_shots}"
mkdir -p "$SHOTS"
script="${1:-shot}"
USERDATA="$HOME/Library/Application Support/Godot/app_userdata/Black Skies White Sands"
KEEP="$USERDATA/.look_backup"
restore() {
  [ -d "$KEEP" ] || return
  [ -f "$KEEP/project.godot" ] && cp "$KEEP/project.godot" project.godot
  for kept in settings.json settings.json.bak; do
    rm -f "$USERDATA/$kept"
    [ -f "$KEEP/$kept" ] && cp "$KEEP/$kept" "$USERDATA/"
  done
  if [ -d "$KEEP/saves" ]; then
    rm -rf "$USERDATA/saves" && cp -R "$KEEP/saves" "$USERDATA/"
  fi
  rm -rf "$KEEP"
}
[ -d "$KEEP" ] && restore
mkdir -p "$KEEP"
cp project.godot "$KEEP/project.godot"
for kept in settings.json settings.json.bak; do
  [ -f "$USERDATA/$kept" ] && cp "$USERDATA/$kept" "$KEEP/"
done
[ -d "$USERDATA/saves" ] && cp -R "$USERDATA/saves" "$KEEP/"
trap restore EXIT
sed -i '' -e "s#^PauseMenu=\"\*res://interface/pause/pause.tscn\"#&\\
LookShot=\"*res://tests/looks/${script}.gd\"#" project.godot
if ! grep -q '^LookShot=' project.godot; then
  echo "the autoload anchor in tests/look.sh no longer matches project.godot" >&2
  exit 1
fi
perl -e 'alarm shift; exec @ARGV' "${SHOT_SECONDS:-240}" "$GODOT" --path . \
    --resolution "${SHOT_SIZE:-1600x900}" > "$SHOTS/look.log" 2>&1
grep -E 'SCRIPT ERROR|ERROR: .*shader|SHADER ERROR|Shader compilation|SHOT ' "$SHOTS/look.log" \
    | head -40
