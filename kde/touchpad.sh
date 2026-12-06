#!/bin/bash
# Touchpads: enable natural scrolling on every touchpad KWin can currently see.
#
# KDE stores touchpad settings per device (vendor/product/name), so only
# touchpads connected when this runs are configured. Re-run it after adding
# a new external touchpad.
set -euo pipefail

DEST=org.kde.KWin
IFACE=org.kde.KWin.InputDevice

# Read one property of an input device, stripping GVariant wrapping
# e.g. "(<'Some Name'>,)" -> "Some Name", "(<uint32 1118>,)" -> "1118"
prop() {
    gdbus call --session -d $DEST -o "/org/kde/KWin/InputDevice/$1" \
        -m org.freedesktop.DBus.Properties.Get $IFACE "$2" \
        | sed -E "s/^\(<(uint32 )?'?//; s/'?>,\)$//"
}

devices=$(gdbus call --session -d $DEST -o /org/kde/KWin/InputDevice \
    -m org.freedesktop.DBus.Properties.Get org.kde.KWin.InputDeviceManager devicesSysNames \
    | grep -oE 'event[0-9]+' || true)

found=0
for dev in $devices; do
    [ "$(prop "$dev" touchpad)" = "true" ] || continue
    [ "$(prop "$dev" supportsNaturalScroll)" = "true" ] || continue

    name=$(prop "$dev" name)
    vendor=$(prop "$dev" vendor)
    product=$(prop "$dev" product)

    # Persist it (same place System Settings writes it)
    kwriteconfig6 --file kcminputrc --group Libinput --group "$vendor" --group "$product" \
        --group "$name" --key NaturalScroll true

    # Apply to the running session
    gdbus call --session -d $DEST -o "/org/kde/KWin/InputDevice/$dev" \
        -m org.freedesktop.DBus.Properties.Set $IFACE naturalScroll "<true>" > /dev/null

    echo "Natural scrolling enabled: $name"
    found=$((found + 1))
done

[ $found -gt 0 ] || echo "No touchpads found"
