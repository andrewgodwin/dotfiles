#!/bin/bash
# Dolphin: startup folder and view settings.
# (Places sidebar entries are handled separately by dolphin-places.py.)
set -euo pipefail

kw() { kwriteconfig6 --file dolphinrc "$@"; }

# Startup: always open a fresh window on the home folder, rather than
# restoring tabs from last time
kw --group General --key RememberOpenedTabs false
kw --group General --key HomeUrl "$HOME"

# Icons view mode: icon size, and the size used when previews are shown
kw --group IconsMode --key IconSize 48
kw --group IconsMode --key PreviewSize 80
