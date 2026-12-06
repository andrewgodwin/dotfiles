#!/bin/bash
# Global theme: Breeze, locked to always-dark mode.
set -euo pipefail

DARK=org.kde.breezedark.desktop
LIGHT=org.kde.breeze.desktop

# Light/dark pair used by automatic switching
kwriteconfig6 --file kdeglobals --group KDE --key DefaultDarkLookAndFeel "$DARK"
kwriteconfig6 --file kdeglobals --group KDE --key DefaultLightLookAndFeel "$LIGHT"

# Always dark: turn off automatic switching and apply the dark theme. Without
# --resetLayout, applying leaves panels and widgets alone.
kwriteconfig6 --file kdeglobals --group KDE --key AutomaticLookAndFeel false
plasma-apply-lookandfeel --apply "$DARK"
