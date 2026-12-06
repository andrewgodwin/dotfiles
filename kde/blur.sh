#!/bin/bash
# KWin Blur desktop effect: enabled, strength 7, noise at its default.
set -euo pipefail

kw() { kwriteconfig6 --file kwinrc "$@"; }

kw --group Plugins --key blurEnabled true
kw --group Effect-blur --key BlurStrength 7
kw --group Effect-blur --key NoiseStrength --delete

# Tell a running KWin to reload its config
dbus-send --session --type=method_call --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure 2>/dev/null || true
