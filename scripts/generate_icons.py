#!/usr/bin/env python3
"""Procedural Swiss-chrono brand icon generator for SPLITLINE.

Produces anti-aliased RGBA/RGB PNG assets at exact Apple and Garmin dimensions
using pure Python standard library (zero third-party dependencies).
"""

from __future__ import annotations

import math
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# Swiss Chrono & Track Asphalt palette
BG = (10, 11, 13)          # #0A0B0D Obsidian
PANEL = (22, 25, 31)       # #16191F Matte bezel ring
TRACK_BAR = (242, 244, 248)  # #F2F4F8 Crisp chalk white
VOLT = (212, 255, 0)       # #D4FF00 Signal Volt split line
EMBER = (255, 87, 34)      # #FF5722 Station Ember tick
HAIRLINE = (46, 51, 61)    # Subtle outer track tick


def write_png(path: Path, width: int, height: int, rgb_bytes: bytes) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)

    def chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    raw_rows = bytearray()
    stride = width * 3
    for y in range(height):
        raw_rows.append(0)  # Filter type 0 (None)
        raw_rows.extend(rgb_bytes[y * stride : (y + 1) * stride])

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    idat = zlib.compress(bytes(raw_rows), level=9)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", idat) + chunk(b"IEND", b"")
    path.write_bytes(png)


def blend(base: tuple[float, float, float], fg: tuple[int, int, int], alpha: float) -> tuple[float, float, float]:
    inv = 1.0 - alpha
    return (
        base[0] * inv + fg[0] * alpha,
        base[1] * inv + fg[1] * alpha,
        base[2] * inv + fg[2] * alpha,
    )


def in_rotated_round_rect(
    px: float,
    py: float,
    cx: float,
    cy: float,
    half_w: float,
    half_h: float,
    radius: float,
    angle_rad: float = 0.0,
) -> bool:
    dx = px - cx
    dy = py - cy
    if angle_rad != 0.0:
        c = math.cos(-angle_rad)
        s = math.sin(-angle_rad)
        rx = dx * c - dy * s
        ry = dx * s + dy * c
    else:
        rx, ry = dx, dy
    qx = abs(rx) - (half_w - radius)
    qy = abs(ry) - (half_h - radius)
    ox = max(qx, 0.0)
    oy = max(qy, 0.0)
    return (ox * ox + oy * oy) <= radius * radius and max(qx, qy) <= radius


def sample_pixel(nx: float, ny: float, circular: bool) -> tuple[float, float, float]:
    """Sample normalized coordinates in [-1, 1] x [-1, 1]."""
    color = (float(BG[0]), float(BG[1]), float(BG[2]))

    r = math.hypot(nx, ny)
    # Subtle outer timing bezel ring + cardinal ticks
    if circular:
        if 0.86 <= r <= 0.91:
            color = blend(color, HAIRLINE, 0.7)
    else:
        if 0.74 <= r <= 0.785:
            color = blend(color, HAIRLINE, 0.8)

    # 12 o'clock and 6 o'clock precision index ticks
    if abs(nx) <= 0.022 and (0.72 <= abs(ny) <= 0.84):
        color = blend(color, TRACK_BAR, 0.55)

    # Two parallel architectural track bars angled slightly (-14 deg) like a split gate
    angle = -0.22
    # Upper-left white split bar
    if in_rotated_round_rect(nx, ny, -0.05, -0.175, 0.36, 0.075, 0.028, angle):
        color = blend(color, TRACK_BAR, 1.0)

    # Lower-right white split bar (offset to evoke staggered lane / split timing)
    if in_rotated_round_rect(nx, ny, 0.05, 0.175, 0.36, 0.075, 0.028, angle):
        color = blend(color, TRACK_BAR, 1.0)

    # Sharp Signal Volt split line bisecting the gate
    if in_rotated_round_rect(nx, ny, 0.0, 0.0, 0.48, 0.044, 0.018, angle):
        color = blend(color, VOLT, 1.0)

    # Station Ember precision tick marker on the right side of the split gate
    if in_rotated_round_rect(nx, ny, 0.39, -0.12, 0.068, 0.068, 0.022, angle):
        color = blend(color, EMBER, 1.0)

    # Subtle inner dark notch separating ember tick from volt gate
    if not circular and 0.785 < r <= 0.835 and abs(ny) < 0.03:
        color = blend(color, PANEL, 0.85)

    return color


def render_icon(size: int, circular: bool = False) -> bytes:
    sub = 4 if size <= 128 else 2
    out = bytearray(size * size * 3)
    inv_sub_sq = 1.0 / (sub * sub)

    for y in range(size):
        for x in range(size):
            acc_r = 0.0
            acc_g = 0.0
            acc_b = 0.0
            for sy in range(sub):
                py = (y + (sy + 0.5) / sub) / size * 2.0 - 1.0
                for sx in range(sub):
                    px = (x + (sx + 0.5) / sub) / size * 2.0 - 1.0
                    cr, cg, cb = sample_pixel(px, py, circular=circular)
                    acc_r += cr
                    acc_g += cg
                    acc_b += cb
            idx = (y * size + x) * 3
            out[idx] = max(0, min(255, int(round(acc_r * inv_sub_sq))))
            out[idx + 1] = max(0, min(255, int(round(acc_g * inv_sub_sq))))
            out[idx + 2] = max(0, min(255, int(round(acc_b * inv_sub_sq))))
    return bytes(out)


def write_contents_json(appicon_dir: Path, platform: str | None) -> None:
    entry: dict[str, object] = {
        "filename": "AppIcon-1024.png",
        "idiom": "universal",
        "size": "1024x1024",
    }
    if platform:
        entry["platform"] = platform
    import json

    contents = {
        "images": [entry],
        "info": {"author": "xcode", "version": 1},
    }
    appicon_dir.mkdir(parents=True, exist_ok=True)
    (appicon_dir / "Contents.json").write_text(json.dumps(contents, indent=2) + "\n")


def main() -> None:
    ios_appicon = ROOT / "AppleApp" / "Splitline" / "Assets.xcassets" / "AppIcon.appiconset"
    watch_appicon = ROOT / "AppleApp" / "SplitlineWatch" / "Assets.xcassets" / "AppIcon.appiconset"

    print("Generating 1024x1024 Apple AppIcons...")
    ios_bytes = render_icon(1024, circular=False)
    write_png(ios_appicon / "AppIcon-1024.png", 1024, 1024, ios_bytes)
    write_contents_json(ios_appicon, "ios")

    watch_bytes = render_icon(1024, circular=True)
    write_png(watch_appicon / "AppIcon-1024.png", 1024, 1024, watch_bytes)
    write_contents_json(watch_appicon, "watchos")

    for size, rel in [
        (65, Path("garmin-app/resources/drawables/launcher_icon.png")),
        (60, Path("garmin-app/resources-icon-60/drawables/launcher_icon.png")),
        (54, Path("garmin-app/resources-icon-54/drawables/launcher_icon.png")),
    ]:
        print(f"Generating {size}x{size} Garmin launcher icon -> {rel}...")
        write_png(ROOT / rel, size, size, render_icon(size, circular=True))

    print("Done generating all brand icons.")


if __name__ == "__main__":
    main()
