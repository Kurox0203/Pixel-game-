#!/usr/bin/env python3
"""Generates the placeholder pixel-art texture sources listed in ANNEXE_BUDGET_POLYGONES § 7.

Outputs small deterministic PNG files under src/assets/textures/. They are source placeholders
for the Roblox upload (Studio / Open Cloud) and keep the repository self-contained for
scripts/audit-assets.luau. Run from the repository root:

    python3 scripts/generate-textures.py
"""

import os
import struct
import zlib

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "src", "assets", "textures")


def chunk(kind, data):
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)


def write_png(name, size, palette, tile):
    rows = []
    for y in range(size):
        row = bytearray([0])
        for x in range(size):
            tx, ty = x // tile, y // tile
            base = palette[(tx * 7 + ty * 11) % len(palette)]
            shade = ((x + y) // 2) % 13 - 6
            row.extend(
                (
                    max(0, min(250, base[0] + shade)),
                    max(0, min(250, base[1] + shade)),
                    max(0, min(250, base[2] + shade)),
                    255,
                )
            )
        rows.append(bytes(row))
    raw = b"".join(rows)
    ihdr = struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    path = os.path.join(OUT, name + ".png")
    with open(path, "wb") as handle:
        handle.write(png)
    return len(png)


def main():
    os.makedirs(OUT, exist_ok=True)
    palettes = {
        "biome_foret": ([(52, 116, 62), (88, 150, 74), (140, 96, 58), (228, 196, 104)], 8),
        "biome_desert": ([(226, 186, 106), (204, 150, 84), (138, 188, 194), (250, 232, 178)], 8),
        "biome_glace": ([(188, 224, 238), (140, 186, 218), (98, 128, 178), (240, 250, 255)], 8),
        "biome_celestes": ([(238, 226, 190), (176, 198, 232), (250, 240, 216), (150, 174, 214)], 8),
        "biome_volcan": ([(64, 52, 58), (156, 62, 42), (224, 118, 48), (252, 208, 120)], 8),
        "atlas_commun": ([(166, 128, 88), (190, 112, 86), (120, 130, 150), (140, 120, 130)], 8),
        "atlas_heros": ([(214, 170, 72), (246, 214, 104), (32, 34, 44), (248, 240, 224)], 16),
        "ui_atlas": ([(248, 240, 224), (232, 106, 74), (58, 128, 132), (214, 170, 72)], 32),
        "normal_foret": ([(128, 128, 255), (116, 128, 255), (140, 128, 250), (128, 140, 255)], 8),
        "normal_desert": ([(128, 128, 255), (138, 128, 250), (128, 118, 255), (136, 136, 252)], 8),
        "normal_glace": ([(128, 128, 255), (122, 134, 255), (134, 122, 250), (128, 128, 255)], 8),
        "normal_volcan": ([(128, 128, 255), (146, 116, 250), (116, 140, 252), (128, 128, 255)], 8),
    }
    for name, (palette, tile) in palettes.items():
        size = 64 if name.startswith("biome_") or name.startswith("normal_") else (512 if name == "ui_atlas" else 128)
        n = write_png(name, size, palette, tile)
        print(f"{name}.png: {size}x{size}, {n} bytes")


if __name__ == "__main__":
    main()
