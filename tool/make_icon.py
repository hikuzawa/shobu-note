#!/usr/bin/env python3
"""Zero-dependency 8-bit RGB PNG icon generator for Shobu Note (PlayLedger).

Generates assets/icon.png (1024x1024) and all required iOS AppIcon.appiconset
sizes without alpha channel (Apple App Store RGB requirement).
"""
from __future__ import annotations

import math
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
APPICON_DIR = ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"

# Palette: Deep Navy #1E3A5F -> #132844 subtle vertical gradient, crisp white ledger + emerald #34B387 trend line
NAVY_TOP = (34, 66, 108)
NAVY_BOT = (20, 42, 72)
WHITE = (248, 250, 252)
SLATE = (224, 232, 240)
EMERALD = (52, 179, 135)
GOLD_ACCENT = (212, 175, 95)


def _dist_seg(px: float, py: float, ax: float, ay: float, bx: float, by: float) -> float:
    dx, dy = bx - ax, by - ay
    denom = dx * dx + dy * dy
    if denom == 0:
        return math.hypot(px - ax, py - ay)
    t = max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / denom))
    return math.hypot(px - (ax + t * dx), py - (ay + t * dy))


def _in_round_rect(x: float, y: float, x0: float, y0: float, x1: float, y1: float, r: float) -> bool:
    if x < x0 or x > x1 or y < y0 or y > y1:
        return False
    cx = min(max(x, x0 + r), x1 - r)
    cy = min(max(y, y0 + r), y1 - r)
    return (x - cx) ** 2 + (y - cy) ** 2 <= r * r


def render_rgb(size: int) -> bytes:
    """Render size x size RGB raw scanlines (1 filter byte + 3*size bytes per row)."""
    rows = bytearray()
    # Normalized polyline for clean rising chart inside the ledger card
    segs = [
        (0.30, 0.62, 0.44, 0.56),
        (0.44, 0.56, 0.54, 0.60),
        (0.54, 0.60, 0.71, 0.37),
    ]
    line_r = 0.032

    for y in range(size):
        ny = (y + 0.5) / size
        bg_r = int(NAVY_TOP[0] * (1 - ny) + NAVY_BOT[0] * ny)
        bg_g = int(NAVY_TOP[1] * (1 - ny) + NAVY_BOT[1] * ny)
        bg_b = int(NAVY_TOP[2] * (1 - ny) + NAVY_BOT[2] * ny)
        rows.append(0)  # PNG filter type None

        for x in range(size):
            nx = (x + 0.5) / size
            r, g, b = bg_r, bg_g, bg_b

            # Main clean white notebook card
            if _in_round_rect(nx, ny, 0.21, 0.17, 0.81, 0.83, 0.085):
                r, g, b = WHITE
                # Subtle left spine strip inside notebook
                if nx < 0.275:
                    r, g, b = SLATE
                # Top-right small gold bookmark ribbon
                if 0.65 <= nx <= 0.72 and 0.17 <= ny <= 0.30:
                    if ny < 0.265 or abs(nx - 0.685) > (ny - 0.265) * 1.0:
                        r, g, b = GOLD_ACCENT
                # Subtle horizontal ledger ruled lines
                if 0.30 <= nx <= 0.73 and (abs(ny - 0.71) < 0.008 or abs(ny - 0.47) < 0.006):
                    r, g, b = SLATE

                # Rising emerald profit curve
                min_d = min(_dist_seg(nx, ny, *seg) for seg in segs)
                if min_d <= line_r:
                    r, g, b = EMERALD
                # Terminal dot at top-right of chart
                if math.hypot(nx - 0.71, ny - 0.37) <= 0.044:
                    r, g, b = EMERALD

            rows.append(r)
            rows.append(g)
            rows.append(b)
    return bytes(rows)


def encode_png(size: int, raw_rows: bytes) -> bytes:
    def chunk(ctype: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(ctype + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + ctype + data + struct.pack(">I", crc)

    ihdr = struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0)  # 8-bit RGB, no alpha
    idat = zlib.compress(raw_rows, level=6)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", idat) + chunk(b"IEND", b"")


def main() -> None:
    assets_icon = ROOT / "assets" / "icon.png"
    assets_icon.parent.mkdir(parents=True, exist_ok=True)
    png1024 = encode_png(1024, render_rgb(1024))
    assets_icon.write_bytes(png1024)
    print(f"Wrote {assets_icon} ({len(png1024)} bytes, 1024x1024 RGB)")

    targets = [
        ("Icon-App-20x20@1x.png", 20),
        ("Icon-App-20x20@2x.png", 40),
        ("Icon-App-20x20@3x.png", 60),
        ("Icon-App-29x29@1x.png", 29),
        ("Icon-App-29x29@2x.png", 58),
        ("Icon-App-29x29@3x.png", 87),
        ("Icon-App-40x40@1x.png", 40),
        ("Icon-App-40x40@2x.png", 80),
        ("Icon-App-40x40@3x.png", 120),
        ("Icon-App-60x60@2x.png", 120),
        ("Icon-App-60x60@3x.png", 180),
        ("Icon-App-76x76@1x.png", 76),
        ("Icon-App-76x76@2x.png", 152),
        ("Icon-App-83.5x83.5@2x.png", 167),
        ("Icon-App-1024x1024@1x.png", 1024),
    ]
    cache: dict[int, bytes] = {1024: png1024}
    APPICON_DIR.mkdir(parents=True, exist_ok=True)
    for fname, px in targets:
        if px not in cache:
            cache[px] = encode_png(px, render_rgb(px))
        (APPICON_DIR / fname).write_bytes(cache[px])
    print(f"Updated {len(targets)} RGB AppIcon PNGs in {APPICON_DIR}")


if __name__ == "__main__":
    main()
