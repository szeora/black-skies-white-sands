#!/bin/bash
# What differs between the machines the game is tested on, sourced by tests/run.sh and
# tests/look.sh: where the engine is (GODOT, unless the caller names one), a scratch folder the
# engine can be handed as it is (SCRATCH: Git Bash's /tmp means nothing to a Windows program, so
# there it is written the way Windows writes it), and where the player's own files are kept
# (PLAYER, read only by a look asked to begin from a copy of them).
GAME="Black Skies White Sands"
case "$(uname -s)" in
  Darwin)
    GODOT="${GODOT:-/Users/grupotaak/Downloads/Jogos/Godot.app/Contents/MacOS/Godot}"
    SCRATCH="${TMPDIR:-/tmp}"
    PLAYER="$HOME/Library/Application Support/Godot/app_userdata/$GAME"
    ;;
  MINGW*|MSYS*|CYGWIN*)
    GODOT="${GODOT:-C:/Users/rseaz/Downloads/Games/Godot/Godot_v4.8-beta1_win64_console.exe}"
    SCRATCH="$(cygpath -m "${TMPDIR:-/tmp}")"
    PLAYER="$(cygpath -m "$APPDATA")/Godot/app_userdata/$GAME"
    ;;
  *)
    GODOT="${GODOT:-godot}"
    SCRATCH="${TMPDIR:-/tmp}"
    PLAYER="${XDG_DATA_HOME:-$HOME/.local/share}/godot/app_userdata/$GAME"
    ;;
esac
SCRATCH="${SCRATCH%/}"
