#!/usr/bin/env python3
"""Print {icon name: file} for the icons apps ship themselves.

Icon themes such as Papirus redraw some apps and leave the rest in their own
style, so a dock built from the active theme mixes styles. This lists what each
app installed in hicolor or pixmaps so the shell can use the real icon instead.
Scalable files win over rasters, and rasters under 48px are skipped as they
would look blurry.
"""
import json
import os
import re
import struct

HOME = os.path.expanduser("~")
DATA_DIRS = [os.environ.get("XDG_DATA_HOME") or f"{HOME}/.local/share"]
DATA_DIRS += (os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":")
DATA_DIRS += [f"{HOME}/.local/share/flatpak/exports/share", "/var/lib/flatpak/exports/share"]

MIN_RASTER = 48
SIZE_DIR = re.compile(r"^(\d+)x\d+(?:@(\d+)x?)?$")

best = {}  # name -> (score, path)


def consider(root_idx, name, path, svg, size):
    score = (-root_idx, svg, size)
    if name not in best or score > best[name][0]:
        best[name] = (score, path)


def png_width(path):
    try:
        with open(path, "rb") as f:
            head = f.read(24)
        if head[:8] == b"\x89PNG\r\n\x1a\n":
            return struct.unpack(">I", head[16:20])[0]
    except OSError:
        pass
    return 0


def scan(root_idx, folder, size_of):
    try:
        names = os.listdir(folder)
    except OSError:
        return
    for file in names:
        stem, ext = os.path.splitext(file)
        if ext not in (".png", ".svg"):
            continue
        path = os.path.join(folder, file)
        svg = ext == ".svg"
        size = size_of(path, svg)
        if svg or size >= MIN_RASTER:
            consider(root_idx, stem, path, svg, size)


seen = set()
for idx, data in enumerate(DATA_DIRS):
    data = os.path.realpath(data)
    if data in seen:
        continue
    seen.add(data)

    hicolor = os.path.join(data, "icons", "hicolor")
    try:
        sizes = os.listdir(hicolor)
    except OSError:
        sizes = []
    for entry in sizes:
        if entry == "scalable":
            scan(idx, os.path.join(hicolor, entry, "apps"), lambda p, s: 0)
            continue
        match = SIZE_DIR.match(entry)
        if match:
            px = int(match.group(1)) * int(match.group(2) or 1)
            scan(idx, os.path.join(hicolor, entry, "apps"), lambda p, s, px=px: px)

    scan(idx, os.path.join(data, "pixmaps"), lambda p, s: 0 if s else png_width(p))

print(json.dumps({name: path for name, (_, path) in best.items()}))
