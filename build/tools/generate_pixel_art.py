#!/usr/bin/env python3
"""Generate original 16px-grid pixel art PNGs for poe2-2d-arpg (no PoE2 asset copying)."""
from __future__ import annotations

import os
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "pixel"

# Limited dungeon palette (original)
PAL = {
    "ink": (18, 20, 28),
    "shadow": (32, 36, 48),
    "stone": (58, 62, 74),
    "stone_hi": (82, 86, 98),
    "moss": (48, 72, 52),
    "sand": (120, 98, 64),
    "sand_hi": (148, 124, 82),
    "skin": (210, 172, 140),
    "cloth": (52, 88, 140),
    "cloth_hi": (72, 118, 178),
    "steel": (168, 176, 188),
    "gold": (220, 180, 72),
    "red": (184, 52, 48),
    "red_hi": (220, 72, 64),
    "magic": (88, 110, 220),
    "rare": (220, 200, 64),
    "boss": (168, 48, 168),
    "cyan": (64, 200, 220),
    "white": (236, 238, 244),
    "ui_bg": (24, 26, 34),
    "ui_border": (88, 72, 48),
    "ui_border_hi": (140, 118, 72),
    "fog": (12, 14, 20),
    "loot": (240, 210, 96),
    "shrine": (96, 220, 160),
    "strongbox": (200, 140, 48),
}


def pix(w: int, h: int, fill: tuple[int, int, int] | None = None) -> Image.Image:
    im = Image.new("RGBA", (w, h), (*fill, 255) if fill else (0, 0, 0, 0))
    return im


def outline(im: Image.Image, ink: tuple[int, int, int] = PAL["ink"]) -> None:
    px = im.load()
    w, h = im.size
    edge = pix(w, h)
    ep = edge.load()
    for y in range(h):
        for x in range(w):
            if px[x, y][3] == 0:
                continue
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] == 0:
                    ep[nx, ny] = (*ink, 255)
    im.alpha_composite(edge)


def save(name: str, im: Image.Image) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / name
    im.save(path, optimize=True)
    print("wrote", path.relative_to(ROOT))


def player_sprite() -> None:
    im = pix(16, 16)
    p = im.load()
    for y in range(4, 14):
        for x in range(5, 11):
            p[x, y] = (*PAL["cloth"], 255)
    for y in range(2, 6):
        for x in range(6, 10):
            p[x, y] = (*PAL["skin"], 255)
    p[6, 3] = (*PAL["ink"], 255)
    p[8, 3] = (*PAL["ink"], 255)
    for x in range(2, 5):
        p[x, 8] = (*PAL["steel"], 255)
    outline(im)
    save("player_warrior.png", im)


def enemy_sprite(key: str, body: tuple, accent: tuple) -> None:
    im = pix(16, 16)
    p = im.load()
    r = 6 if "boss" not in key else 7
    cx, cy = 8, 9
    for y in range(16):
        for x in range(16):
            if (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                p[x, y] = (*body, 255)
    for x in range(5, 11):
        p[x, 5] = (*accent, 255)
    p[6, 6] = (*PAL["ink"], 255)
    p[9, 6] = (*PAL["ink"], 255)
    outline(im)
    save(f"{key}.png", im)


def tile(name: str, a: tuple, b: tuple, pattern: str = "checker") -> None:
    im = pix(16, 16)
    p = im.load()
    for y in range(16):
        for x in range(16):
            if pattern == "checker" and (x // 4 + y // 4) % 2:
                p[x, y] = (*b, 255)
            elif pattern == "noise" and (x * 3 + y * 5) % 7 < 3:
                p[x, y] = (*b, 255)
            else:
                p[x, y] = (*a, 255)
    if pattern == "wall":
        for y in range(16):
            for x in range(16):
                if y < 4:
                    p[x, y] = (*b, 255)
                elif y == 4:
                    p[x, y] = (*PAL["ink"], 255)
    save(name, im)


def prop_rock() -> None:
    im = pix(16, 16)
    p = im.load()
    for y in range(6, 14):
        for x in range(3, 13):
            if (x - 8) ** 2 + (y - 10) ** 2 < 30:
                p[x, y] = (*PAL["stone"], 255)
    for x in range(5, 10):
        p[x, 7] = (*PAL["stone_hi"], 255)
    outline(im)
    save("prop_rock.png", im)


def loot_sprite() -> None:
    im = pix(12, 12)
    p = im.load()
    for y in range(3, 10):
        for x in range(3, 9):
            p[x, y] = (*PAL["loot"], 255)
    outline(im)
    save("loot_drop.png", im)


def telegraph_sprite() -> None:
    im = pix(32, 32)
    p = im.load()
    for y in range(32):
        for x in range(32):
            d = ((x - 16) ** 2 + (y - 16) ** 2) ** 0.5
            if 10 < d < 14:
                p[x, y] = (220, 60, 60, 180)
    save("effect_telegraph_ring.png", im)


def poi_sprite(name: str, color: tuple, glyph: str) -> None:
    im = pix(12, 12)
    p = im.load()
    for y in range(12):
        for x in range(12):
            if 2 <= x <= 9 and 2 <= y <= 9:
                p[x, y] = (*color, 255)
    if glyph == "wp":
        p[5, 4] = p[6, 4] = (*PAL["cyan"], 255)
        p[5, 7] = p[6, 7] = (*PAL["cyan"], 255)
    elif glyph == "boss":
        p[5, 5] = p[6, 5] = p[5, 6] = p[6, 6] = (*PAL["red_hi"], 255)
    elif glyph == "exit":
        for x in range(4, 8):
            p[x, 6] = (*PAL["white"], 255)
    outline(im)
    save(f"poi_{name}.png", im)


def ui_panel_tile() -> None:
    im = pix(16, 16)
    p = im.load()
    for y in range(16):
        for x in range(16):
            p[x, y] = (*PAL["ui_bg"], 255)
    for x in range(16):
        p[x, 0] = (*PAL["ui_border_hi"], 255)
        p[x, 15] = (*PAL["ui_border"], 255)
    for y in range(16):
        p[0, y] = (*PAL["ui_border_hi"], 255)
        p[15, y] = (*PAL["ui_border"], 255)
    save("ui_panel_corner.png", im)


def font_atlas_hint() -> None:
    """Small decorative pixel border strip for HUD."""
    im = pix(8, 8)
    p = im.load()
    for i in range(8):
        p[i, 0] = (*PAL["ui_border_hi"], 255)
        p[0, i] = (*PAL["ui_border_hi"], 255)
    save("ui_pixel_border.png", im)


def main() -> None:
    os.chdir(ROOT)
    player_sprite()
    enemy_sprite("enemy_melee", PAL["red"], PAL["red_hi"])
    enemy_sprite("enemy_ranged", PAL["magic"], PAL["magic"])
    enemy_sprite("enemy_boss", PAL["boss"], PAL["gold"])
    tile("tile_floor_ogham.png", PAL["shadow"], PAL["moss"], "noise")
    tile("tile_floor_desert.png", PAL["sand"], PAL["sand_hi"], "checker")
    tile("tile_floor_vaal.png", PAL["stone"], PAL["shadow"], "noise")
    tile("tile_wall.png", PAL["stone"], PAL["stone_hi"], "wall")
    prop_rock()
    loot_sprite()
    telegraph_sprite()
    poi_sprite("waypoint", PAL["cyan"], "wp")
    poi_sprite("boss", PAL["boss"], "boss")
    poi_sprite("exit", PAL["cyan"], "exit")
    poi_sprite("shrine", PAL["shrine"], "wp")
    poi_sprite("strongbox", PAL["strongbox"], "boss")
    poi_sprite("vendor", PAL["gold"], "exit")
    ui_panel_tile()
    font_atlas_hint()
    print("done:", len(list(OUT.glob("*.png"))), "png files")


if __name__ == "__main__":
    main()