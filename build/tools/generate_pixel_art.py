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


CLASS_THEME: dict[str, tuple[tuple, tuple, tuple]] = {
    "warrior": (PAL["red_hi"], PAL["steel"], PAL["cloth"]),
    "marauder": (PAL["red"], PAL["shadow"], PAL["red_hi"]),
    "ranger": (PAL["moss"], PAL["sand_hi"], PAL["cloth_hi"]),
    "huntress": (PAL["cyan"], PAL["cloth_hi"], PAL["sand"]),
    "witch": (PAL["magic"], PAL["boss"], PAL["shadow"]),
    "sorceress": (PAL["magic"], PAL["cyan"], PAL["cloth_hi"]),
    "mercenary": (PAL["steel"], PAL["sand_hi"], PAL["cloth"]),
    "duelist": (PAL["gold"], PAL["steel"], PAL["cloth_hi"]),
    "druid": (PAL["moss"], PAL["shrine"], PAL["sand_hi"]),
    "templar": (PAL["gold"], PAL["white"], PAL["cloth"]),
    "monk": (PAL["sand_hi"], PAL["white"], PAL["shadow"]),
    "shadow": (PAL["ink"], PAL["magic"], PAL["shadow"]),
}


def _draw_humanoid(im: Image.Image, body: tuple, trim: tuple, accent: tuple, weapon: str) -> None:
    """48px-tuned humanoid; scale ratio avoids the 48//32=1 'vertical sliver' bug."""
    p = im.load()
    w, h = im.size
    cx = w // 2
    u = max(1, w // 24)
    body_w = max(10, 11 * u // 3)
    head_y0, head_y1 = 6 * u // 2, 11 * u // 2
    torso_y0, torso_y1 = head_y1 - 1, h - 6 * u // 2
    for y in range(torso_y0, torso_y1):
        for x in range(cx - body_w // 2, cx + body_w // 2 + 1):
            if 0 <= x < w:
                p[x, y] = (*body, 255)
    for y in range(head_y0 - 2, head_y1 + 2):
        for x in range(cx - 6 * u // 2, cx + 6 * u // 2 + 1):
            if 0 <= x < w:
                p[x, y] = (*trim, 255)
    for y in range(head_y0, head_y1):
        for x in range(cx - 5 * u // 2, cx + 5 * u // 2 + 1):
            if 0 <= x < w:
                p[x, y] = (*PAL["skin"], 255)
    if cx - 2 >= 0:
        p[cx - 2, head_y0 + 2] = (*PAL["ink"], 255)
    if cx + 2 < w:
        p[cx + 2, head_y0 + 2] = (*PAL["ink"], 255)
    for y in range(torso_y0 + 2, torso_y1 - 2):
        if cx - body_w // 2 - 2 >= 0:
            p[cx - body_w // 2 - 2, y] = (*accent, 255)
        if cx + body_w // 2 + 2 < w:
            p[cx + body_w // 2 + 2, y] = (*accent, 255)
    if weapon == "blade":
        for y in range(8, min(h - 4, 22)):
            if cx + body_w // 2 + 4 < w:
                p[cx + body_w // 2 + 4, y] = (*PAL["steel"], 255)
        if cx + body_w // 2 + 4 < w:
            p[cx + body_w // 2 + 4, 7] = (*PAL["gold"], 255)
    elif weapon == "staff":
        for y in range(4, h - 4):
            if cx + body_w // 2 + 3 < w:
                p[cx + body_w // 2 + 3, y] = (*PAL["sand_hi"], 255)
        if cx + body_w // 2 + 3 < w:
            p[cx + body_w // 2 + 3, 3] = (*accent, 255)
    elif weapon == "bow":
        for y in range(12, min(h - 4, 26)):
            if cx - body_w // 2 - 5 >= 0:
                p[cx - body_w // 2 - 5, y] = (*PAL["sand_hi"], 255)
                p[cx - body_w // 2 - 4, y] = (*PAL["white"], 255)
    else:
        for x in range(cx - body_w // 2 - 6, cx - body_w // 2 - 2):
            if 0 <= x < w:
                p[x, min(h - 8, 20)] = (*PAL["steel"], 255)
                p[x, min(h - 7, 21)] = (*PAL["steel"], 255)


def player_sprite_for(class_id: str, size: int = 48) -> None:
    body, trim, accent = CLASS_THEME.get(class_id, CLASS_THEME["warrior"])
    weapon = "axe"
    if class_id in ("ranger", "huntress"):
        weapon = "bow"
    elif class_id in ("witch", "sorceress", "templar", "druid"):
        weapon = "staff"
    elif class_id in ("duelist", "shadow", "monk"):
        weapon = "blade"
    im = pix(size, size)
    _draw_humanoid(im, body, trim, accent, weapon)
    outline(im)
    save(f"player_{class_id}.png", im)


def portrait_for(class_id: str) -> None:
    body, trim, accent = CLASS_THEME.get(class_id, CLASS_THEME["warrior"])
    im = pix(48, 48)
    p = im.load()
    for y in range(48):
        for x in range(48):
            p[x, y] = (*PAL["ui_bg"], 255)
    for y in range(14, 44):
        for x in range(14, 34):
            if abs(x - 24) < 10 - abs(y - 30) // 4:
                p[x, y] = (*body, 255)
    for y in range(10, 22):
        for x in range(16, 32):
            if (x - 24) ** 2 + (y - 14) ** 2 < 64:
                p[x, y] = (*PAL["skin"], 255)
    for y in range(6, 13):
        for x in range(14, 34):
            if (x - 24) ** 2 + (y - 9) ** 2 < 70:
                p[x, y] = (*trim, 255)
    p[21, 15] = p[27, 15] = (*PAL["ink"], 255)
    p[22, 19] = p[26, 19] = (*PAL["shadow"], 200)
    for y in range(28, 40):
        p[20, y] = p[28, y] = (*accent, 255)
    outline(im)
    save(f"portrait_{class_id}.png", im)


def player_sprite() -> None:
    player_sprite_for("warrior", 32)


def enemy_sprite(key: str, body: tuple, accent: tuple) -> None:
    im = pix(40, 40)
    p = im.load()
    cx = 20
    bw = 12 if "boss" not in key else 14
    for y in range(14, 34):
        for x in range(cx - bw // 2, cx + bw // 2 + 1):
            p[x, y] = (*body, 255)
    for y in range(6, 15):
        for x in range(cx - 7, cx + 8):
            if (x - cx) ** 2 + (y - 10) ** 2 < 52:
                p[x, y] = (*accent, 255)
    p[cx - 3, 10] = p[cx + 3, 10] = (*PAL["ink"], 255)
    if "ranged" in key:
        for y in range(12, 22):
            p[6, y] = (*PAL["sand_hi"], 255)
    elif "boss" in key:
        for x in range(cx - 8, cx + 9):
            p[x, 5] = (*PAL["gold"], 255)
        for y in range(8, 12):
            p[cx - 9, y] = p[cx + 8, y] = (*PAL["red_hi"], 255)
    else:
        for y in range(16, 28):
            p[cx - bw // 2 - 3, y] = (*PAL["steel"], 255)
    outline(im)
    save(f"{key}.png", im)


def map_player_pin() -> None:
    im = pix(16, 16)
    p = im.load()
    for y in range(16):
        for x in range(16):
            d = abs(x - 8) + abs(y - 6)
            if d < 6:
                p[x, y] = (*PAL["gold"], 255)
    p[7, 10] = p[8, 10] = (*PAL["ink"], 255)
    outline(im)
    save("map_player_pin.png", im)


def tile(name: str, a: tuple, b: tuple, pattern: str = "checker") -> None:
    im = pix(32, 32)
    p = im.load()
    for y in range(32):
        for x in range(32):
            if pattern == "checker" and (x // 4 + y // 4) % 2:
                p[x, y] = (*b, 255)
            elif pattern == "noise" and (x * 3 + y * 5 + (x ^ y)) % 9 < 4:
                p[x, y] = (*b, 255)
            else:
                p[x, y] = (*a, 255)
            if pattern == "noise" and (x + y) % 11 == 0:
                p[x, y] = (*PAL["ink"], 80)
    for y in range(32):
        p[0, y] = p[31, y] = (*PAL["ink"], 90)
        p[y, 0] = p[y, 31] = (*PAL["ink"], 90)
    if pattern == "wall":
        for y in range(16):
            for x in range(16):
                if y < 4:
                    p[x, y] = (*b, 255)
                elif y == 4:
                    p[x, y] = (*PAL["ink"], 255)
    save(name, im)


def prop_rock() -> None:
    im = pix(32, 32)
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
    im = pix(24, 24)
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
    im = pix(16, 16)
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
    player_sprite_for("warrior", 48)
    for cid in CLASS_THEME:
        player_sprite_for(cid, 48)
        portrait_for(cid)
    map_player_pin()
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