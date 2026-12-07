#!/bin/bash
# Konsole: "Aer" profile as default (AerBreeze: Breeze colours, translucent with blur),
# and both toolbars hidden.
set -euo pipefail

SRC="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/konsole"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}/konsole"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/konsolestaterc"

# Profile and colour scheme (copied, as Konsole rewrites these when edited)
mkdir -p "$DATA"
install -m 600 "$SRC/Aer.profile" "$DATA/Aer.profile"
install -m 600 "$SRC/AerBreeze.colorscheme" "$DATA/AerBreeze.colorscheme"

# Remove my old name for the colourscheme
rm -f "$DATA/Breeze.colorscheme"

# Start new sessions in this machine's home directory
kwriteconfig6 --file "$DATA/Aer.profile" --group General --key Directory "$HOME"
kwriteconfig6 --file konsolerc --group "Desktop Entry" --key DefaultProfile Aer.profile

# Toolbars: whether each toolbar is visible is only stored in Qt's saved
# window state, so write a state with the main and session toolbars (and the
# Quick Commands / SSH Manager docks) hidden. Konsole saves its state on exit,
# so close all Konsole windows before running this.
TOOLBARS_HIDDEN='AAAA/wAAAAD9AAAAAQAAAAAAAAAAAAAAAPwCAAAAAvsAAAAiAFEAdQBpAGMAawBDAG8AbQBtAGEAbgBkAHMARABvAGMAawAAAAAA/////wAAAXIA////+wAAABwAUwBTAEgATQBhAG4AYQBnAGUAcgBEAG8AYwBrAAAAAAD/////AAABEQD///8AAAOAAAACigAAAAQAAAAEAAAACAAAAAj8AAAAAQAAAAIAAAACAAAAFgBtAGEAaQBuAFQAbwBvAGwAQgBhAHIAAAAAAP////8AAAAAAAAAAAAAABwAcwBlAHMAcwBpAG8AbgBUAG8AbwBsAGIAYQByAAAAAAD/////AAAAAAAAAAA='
mkdir -p "$(dirname "$STATE")"
kwriteconfig6 --file "$STATE" --group MainWindow --key State "$TOOLBARS_HIDDEN"

if pgrep -x konsole > /dev/null; then
    echo "Note: Konsole is running, and will save its own toolbar state over this when it exits"
fi
