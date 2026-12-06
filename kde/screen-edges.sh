#!/bin/bash
# KWin screen edges: enforce exactly this setup and reset everything else to
# defaults:
#   - Top-right corner: Overview
#   - Dragging a window to the top edge does not maximise it
set -euo pipefail

KWINRC="${XDG_CONFIG_HOME:-$HOME/.config}/kwinrc"

kw() { kwriteconfig6 --file kwinrc "$@"; }

# Edge positions as KWin numbers them (used by BorderActivate keys)
TOP_RIGHT=1

# 1. Clear all edge/corner actions ([ElectricBorders] group)
for edge in Top TopRight Right BottomRight Bottom BottomLeft Left TopLeft; do
    kw --group ElectricBorders --key "$edge" --delete
done

# 2. Clear edge bindings for every effect, script and the task switcher
if [ -f "$KWINRC" ]; then
    # Print "<group>\t<key>" for each edge-binding key in an Effect-/Script- group
    awk '
        /^\[/ { group = ""; if (match($0, /^\[(Effect|Script)-[^]]*\]$/)) group = substr($0, 2, length($0) - 2); next }
        group != "" && match($0, /^(Touch)?Border(Alternative)?Activate[A-Za-z]*=/) {
            print group "\t" substr($0, 1, RLENGTH - 1)
        }
    ' "$KWINRC" | while IFS=$'\t' read -r group key; do
        kw --group "$group" --key "$key" --delete
    done
fi
for key in BorderActivate BorderAlternativeActivate TouchBorderActivate TouchBorderAlternativeActivate; do
    kw --group TabBox --key "$key" --delete
done

# 3. Reset the other Screen Edges settings to defaults
for key in ElectricBorders ElectricBorderDelay ElectricBorderCooldown \
           ElectricBorderPushbackPixels ElectricBorderTiling ElectricBorderCornerRatio; do
    kw --group Windows --key "$key" --delete
done
kw --group Edges --key RemainActiveOnFullscreen --delete

# 4. Apply our settings
kw --group Effect-overview --key BorderActivate "$TOP_RIGHT"
kw --group Windows --key ElectricBorderMaximize false

# Tell a running KWin to reload its config
dbus-send --session --type=method_call --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure 2>/dev/null || true
