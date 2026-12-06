#!/usr/bin/env python3
"""
Dolphin / file dialog Places sidebar.

Rewrites every bookmark in ~/.local/share/user-places.xbel to match PLACES
below, but keeps the machine's device entries (local disks and removable
media, stored as <separator> elements) as they are.
"""

import os
import shutil
import time
import xml.etree.ElementTree as ET
from pathlib import Path

HOME = Path.home()

# (url, title, icon, hidden, system_item). Shown in this order.
PLACES = [
    (HOME.as_uri(), "Home", "user-home", False, True),
    ((HOME / "Desktop").as_uri(), "Desktop", "user-desktop", True, True),
    ((HOME / "Documents").as_uri(), "Documents", "folder-documents", False, True),
    ((HOME / "Downloads").as_uri(), "Downloads", "folder-downloads", False, True),
    ((HOME / "Music").as_uri(), "Music", "folder-music", True, True),
    ((HOME / "Pictures").as_uri(), "Pictures", "folder-pictures", False, True),
    ((HOME / "Programs").as_uri(), "Programs", "inode-directory", False, False),
    ((HOME / "Projects").as_uri(), "Projects", "inode-directory", False, False),
    ((HOME / "Videos").as_uri(), "Videos", "folder-videos", True, True),
    ("remote:/", "Network", "folder-network", False, True),
    ("trash:/", "Trash", "user-trash", True, True),
    ("recentlyused:/files", "Recent Files", "document-open-recent", False, True),
    ("recentlyused:/locations", "Recent Locations", "folder-open-recent", False, True),
    ("smb://andrew@192.168.2.6/Media", "Media", "network-workgroup", False, False),
]

# Sidebar section visibility and options (<info> metadata)
GROUP_METADATA = {
    "kde_places_version": "4",
    "GroupState-Places-IsHidden": "false",
    "GroupState-Remote-IsHidden": "false",
    "GroupState-Devices-IsHidden": "false",
    "GroupState-RemovableDevices-IsHidden": "false",
    "GroupState-Tags-IsHidden": "false",
    "GroupState-RecentlySaved-IsHidden": "true",
    "GroupState-SearchFor-IsHidden": "false",
    "withRecentlyUsed": "true",
    "withBaloo": "true",
}

NS_BOOKMARK = "http://www.freedesktop.org/standards/desktop-bookmarks"
NS_KDEPRIV = "http://www.kde.org/kdepriv"
NS_MIME = "http://www.freedesktop.org/standards/shared-mime-info"
OWNER_FDO = "http://freedesktop.org"
OWNER_KDE = "http://www.kde.org"

ET.register_namespace("bookmark", NS_BOOKMARK)
ET.register_namespace("kdepriv", NS_KDEPRIV)
ET.register_namespace("mime", NS_MIME)

DATA_HOME = Path(os.environ.get("XDG_DATA_HOME") or HOME / ".local/share")
XBEL = DATA_HOME / "user-places.xbel"


def metadata(parent, owner):
    """Find or create <metadata owner=...> directly under parent."""
    for md in parent.findall("metadata"):
        if md.get("owner") == owner:
            return md
    return ET.SubElement(parent, "metadata", owner=owner)


def make_bookmark(url, title, icon, hidden, system_item, bookmark_id):
    bm = ET.Element("bookmark", href=url)
    ET.SubElement(bm, "title").text = title
    info = ET.SubElement(bm, "info")
    fdo = ET.SubElement(info, "metadata", owner=OWNER_FDO)
    ET.SubElement(fdo, f"{{{NS_BOOKMARK}}}icon", name=icon)
    kde = ET.SubElement(info, "metadata", owner=OWNER_KDE)
    ET.SubElement(kde, "ID").text = bookmark_id
    if system_item:
        ET.SubElement(kde, "isSystemItem").text = "true"
    if hidden:
        ET.SubElement(kde, "IsHidden").text = "true"
    return bm


def main():
    if XBEL.exists():
        root = ET.parse(XBEL).getroot()
        shutil.copy2(XBEL, XBEL.with_name(XBEL.name + ".bak"))
    else:
        XBEL.parent.mkdir(parents=True, exist_ok=True)
        root = ET.Element("xbel")

    # Keep the <info> header (with updated group metadata) and device separators
    info = root.find("info")
    if info is None:
        info = ET.Element("info")
    kde_md = metadata(info, OWNER_KDE)
    for key, value in GROUP_METADATA.items():
        el = kde_md.find(key)
        if el is None:
            el = ET.SubElement(kde_md, key)
        el.text = value
    separators = root.findall("separator")

    for child in list(root):
        root.remove(child)
    root.append(info)

    id_prefix = str(int(time.time()))
    for i, place in enumerate(PLACES):
        root.append(make_bookmark(*place, bookmark_id=f"{id_prefix}/{i}"))
    root.extend(separators)

    ET.indent(root, space=" ")
    body = ET.tostring(root, encoding="unicode")
    XBEL.write_text(
        '<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE xbel>\n' + body + "\n"
    )
    print(f"Wrote {len(PLACES)} places to {XBEL} (kept {len(separators)} device entries)")


if __name__ == "__main__":
    main()
