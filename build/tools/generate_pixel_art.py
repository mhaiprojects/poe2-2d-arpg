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


def _shade(rgb: tuple, delta: int) -> tuple:
    return tuple(clamp(c + delta, 0, 255) for c in rgb)


def clamp(v: int, lo: int, hi: int) -> int:
    return lo if v < lo else hi if v > hi else v


def _draw_humanoid(im: Image.Image, body: tuple, trim: tuple, accent: tuple, weapon: str) -> None:
    """Readable humanoid: head, torso shading, arms, legs, boots, held weapon."""
    p = im.load()
    w, h = im.size
    cx = w // 2
    u = max(1, w // 24)
    body_hi = _shade(body, 22)
    body_lo = _shade(body, -24)
    head_y0, head_y1 = 5 * u, 11 * u
    torso_y0, torso_y1 = head_y1 - 1, h - 10 * u // 2
    leg_y0 = torso_y1 - 1
    body_w = max(12, 5 * u)
    # boots + legs
    for side, ox in ((-1, -body_w // 4), (1, body_w // 4)):
        lx = cx + ox * side
        for y in range(leg_y0, h - 2):
            if 0 <= lx < w:
                tone = body_lo if y < h - 4 else PAL["ink"]
                p[lx, y] = (*tone, 255)
            if 0 <= lx + side < w and y > leg_y0 + 2:
                p[lx + side, y] = (*_shade(PAL["shadow"], 8), 255)
    # torso plate / cloth
    for y in range(torso_y0, torso_y1):
        for x in range(cx - body_w // 2, cx + body_w // 2 + 1):
            if 0 <= x < w:
                tone = body_hi if x < cx - 1 else body if x <= cx + 1 else body_lo
                p[x, y] = (*tone, 255)
    for y in range(torso_y0 + 2, torso_y1 - 4):
        if 0 <= cx < w:
            p[cx, y] = (*accent, 255)
    # arms
    for y in range(torso_y0 + 3, torso_y1 - 2):
        for ax in (cx - body_w // 2 - 3, cx + body_w // 2 + 3):
            if 0 <= ax < w:
                p[ax, y] = (*_shade(accent, -12), 255)
    # head + hair/helm
    for y in range(head_y0, head_y1):
        for x in range(cx - 6 * u // 2, cx + 6 * u // 2 + 1):
            if 0 <= x < w:
                p[x, y] = (*PAL["skin"], 255)
    for y in range(head_y0 - 2, head_y0 + 2):
        for x in range(cx - 7 * u // 2, cx + 7 * u // 2 + 1):
            if 0 <= x < w:
                p[x, y] = (*trim, 255)
    if cx - 2 >= 0:
        p[cx - 2, head_y0 + 2] = (*PAL["ink"], 255)
    if cx + 2 < w:
        p[cx + 2, head_y0 + 2] = (*PAL["ink"], 255)
    for y in range(head_y1 - 1, head_y1 + 2):
        for x in range(cx - 6 * u // 2, cx + 6 * u // 2 + 1):
            if 0 <= x < w:
                p[x, y] = (*trim, 255)
    if weapon == "blade":
        for y in range(6, min(h - 6, 24)):
            xw = cx + body_w // 2 + 4
            if xw < w:
                p[xw, y] = (*PAL["steel"], 255)
            if xw + 1 < w and y % 3 == 0:
                p[xw + 1, y] = (*PAL["stone_hi"], 255)
        if cx + body_w // 2 + 4 < w:
            p[cx + body_w // 2 + 4, 6] = (*PAL["gold"], 255)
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


def _weapon_for_class(class_id: str) -> str:
    if class_id in ("ranger", "huntress"):
        return "bow"
    if class_id in ("witch", "sorceress", "templar", "druid"):
        return "staff"
    if class_id in ("duelist", "shadow", "monk"):
        return "blade"
    return "axe"


def _draw_humanoid_pose(
    im: Image.Image,
    body: tuple,
    trim: tuple,
    accent: tuple,
    weapon: str,
    *,
    leg_shift: int = 0,
    torso_shift: int = 0,
    strike: int = 0,
) -> None:
    _draw_humanoid(im, body, trim, accent, weapon)
    p = im.load()
    w, h = im.size
    cx = w // 2 + torso_shift
    u = max(1, w // 24)
    body_w = max(10, 11 * u // 3)
    leg_y0 = h - 6 * u // 2
    for side, ox in ((0, -body_w // 3 + leg_shift), (1, body_w // 3 - leg_shift)):
        for y in range(leg_y0, h - 2):
            x = cx + ox
            if 0 <= x < w:
                p[x, y] = (*PAL["shadow"], 255)
            if y > leg_y0 + 3 and 0 <= x < w:
                p[x, y] = (*PAL["ink"], 255)
    if strike > 0 and weapon in ("blade", "axe"):
        for y in range(6, min(h - 6, 18 + strike)):
            x = cx + body_w // 2 + 4 + strike // 2
            if x < w:
                p[x, y] = (*PAL["steel"], 255)
        if cx + body_w // 2 + 5 + strike // 2 < w:
            p[cx + body_w // 2 + 5 + strike // 2, 5] = (*PAL["gold"], 255)


def player_anim_sheet(class_id: str, frame: int = 48) -> None:
    body, trim, accent = CLASS_THEME.get(class_id, CLASS_THEME["warrior"])
    weapon = _weapon_for_class(class_id)
    sheet = pix(frame * 4, frame * 3)
    rows = [
        ("idle", [(0, 0, 0), (0, 0, 0), (0, 1, 0), (0, 0, 0)]),
        ("walk", [(-2, 0, 0), (0, 0, 0), (2, 0, 0), (0, 0, 0)]),
        ("attack", [(0, 0, 2), (0, 0, 6), (0, 0, 10), (0, 0, 4)]),
    ]
    for row_i, (_name, poses) in enumerate(rows):
        for col_i, (leg, torso, strike) in enumerate(poses):
            cell = pix(frame, frame)
            _draw_humanoid_pose(cell, body, trim, accent, weapon, leg_shift=leg, torso_shift=torso, strike=strike)
            outline(cell)
            sheet.paste(cell, (col_i * frame, row_i * frame))
    save(f"player_{class_id}_sheet.png", sheet)
    idle = pix(frame, frame)
    _draw_humanoid_pose(idle, body, trim, accent, weapon)
    outline(idle)
    save(f"player_{class_id}.png", idle)


def player_sprite_for(class_id: str, size: int = 48) -> None:
    player_anim_sheet(class_id, size)


def portrait_for(class_id: str) -> None:
    body, trim, accent = CLASS_THEME.get(class_id, CLASS_THEME["warrior"])
    weapon = _weapon_for_class(class_id)
    pw, ph = 128, 160
    im = pix(pw, ph)
    p = im.load()
    for y in range(ph):
        for x in range(pw):
            t = y / float(ph)
            grad = tuple(int(PAL["ui_bg"][i] * (1.0 - t * 0.35) + body[i] * t * 0.2) for i in range(3))
            p[x, y] = (*grad, 255)
    frame = pix(96, 96)
    _draw_humanoid_pose(frame, body, trim, accent, weapon, torso_shift=0)
    outline(frame)
    im.paste(frame, ((pw - 96) // 2, 28), frame)
    for x in range(12, pw - 12):
        p[x, ph - 10] = (*trim, 255)
        p[x, ph - 9] = (*accent, 255)
    outline(im)
    save(f"portrait_{class_id}.png", im)


def player_sprite() -> None:
    player_sprite_for("warrior", 32)


def _enemy_frame(key: str, body: tuple, accent: tuple, leg: int = 0, wings: bool = False) -> Image.Image:
    frame = 48 if "boss" not in key else 56
    im = pix(frame, frame)
    p = im.load()
    cx = frame // 2
    h = frame
    trim = _shade(body, 30)
    lo = _shade(body, -28)
    bw = 14 if "boss" not in key else 18
    leg_shift = (leg % 2) * 2 - 1
    for side, ox in ((-1, -bw // 4 + leg_shift), (1, bw // 4 - leg_shift)):
        lx = cx + ox * side
        for y in range(h - 18, h - 4):
            if 0 <= lx < frame:
                p[lx, y] = (*lo, 255)
    for y in range(16 + leg % 2, h - 16):
        for x in range(cx - bw // 2, cx + bw // 2 + 1):
            tone = trim if x < cx else body if x == cx else lo
            p[x, y] = (*tone, 255)
    for y in range(8, 18):
        for x in range(cx - 9, cx + 10):
            if (x - cx) ** 2 + (y - 13) ** 2 < 62:
                p[x, y] = (*accent, 255)
    p[cx - 3, 12] = p[cx + 3, 12] = (*PAL["ink"], 255)
    if wings:
        for x in range(cx - 14, cx - 7):
            p[x, 14] = (*PAL["shadow"], 255)
        for x in range(cx + 8, cx + 15):
            p[x, 14] = (*PAL["shadow"], 255)
    if "ranged" in key or "caster" in key:
        for y in range(12, 24):
            p[5, y] = (*PAL["sand_hi"], 255)
        p[4, 13] = (*accent, 255)
    elif "boss" in key:
        for x in range(cx - 9, cx + 10):
            p[x, 4] = (*PAL["gold"], 255)
        for y in range(7, 13):
            p[cx - 11, y] = p[cx + 10, y] = (*PAL["red_hi"], 255)
    elif "beast" in key:
        for x in range(cx - 10, cx + 11):
            p[x, 17] = (*PAL["ink"], 255)
    else:
        for y in range(16, 30):
            p[cx - bw // 2 - 4, y] = (*PAL["steel"], 255)
    outline(im)
    return im


def enemy_sprite(key: str, body: tuple, accent: tuple) -> None:
    wings = "caster" in key or "ranged" in key
    cell_px = 48 if "boss" not in key else 56
    im = _enemy_frame(key, body, accent, wings=wings)
    save(f"{key}.png", im)
    sheet = pix(cell_px * 4, cell_px * 3)
    for col in range(4):
        cell = _enemy_frame(key, body, accent, leg=col, wings=wings)
        sheet.paste(cell, (col * cell_px, 0), cell)
    for row in range(1, 3):
        for col in range(4):
            cell = _enemy_frame(key, body, accent, leg=col + row, wings=wings)
            sheet.paste(cell, (col * cell_px, row * cell_px), cell)
    save(f"{key}_sheet.png", sheet)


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


def _tile_fill(p, x: int, y: int, a: tuple, b: tuple, pattern: str) -> None:
    if pattern == "brick":
        row = y // 8
        ox = 0 if row % 2 == 0 else 4
        if (y % 8) < 1 or ((x + ox) % 8) < 1:
            p[x, y] = (*PAL["ink"], 80)
        elif ((x + ox) // 8 + row) % 2:
            p[x, y] = (*b, 255)
        else:
            p[x, y] = (*a, 255)
    elif pattern == "noise" and (x * 3 + y * 5 + (x ^ y)) % 9 < 4:
        p[x, y] = (*b, 255)
    elif pattern == "crack" and (x * 7 + y * 3) % 13 < 4:
        p[x, y] = (*b, 255)
    else:
        p[x, y] = (*a, 255)


def tile(name: str, a: tuple, b: tuple, pattern: str = "checker", *, seamless: bool = True) -> None:
    im = pix(32, 32)
    p = im.load()
    for y in range(32):
        for x in range(32):
            _tile_fill(p, x, y, a, b, pattern)
    if not seamless:
        for y in range(32):
            p[0, y] = p[31, y] = (*PAL["ink"], 90)
            p[y, 0] = p[y, 31] = (*PAL["ink"], 90)
    if pattern == "wall":
        for y in range(32):
            for x in range(32):
                if y < 6:
                    p[x, y] = (*b, 255)
                elif y == 6:
                    p[x, y] = (*PAL["ink"], 255)
                elif y < 10:
                    p[x, y] = (*a, 255)
    save(name, im)


def autotile_cell(a: tuple, b: tuple, pattern: str, mask: int) -> Image.Image:
    """16-tile wang mask: N=1 E=2 S=4 W=8 when neighbor blend-group differs."""
    im = pix(32, 32)
    p = im.load()
    for y in range(32):
        for x in range(32):
            _tile_fill(p, x, y, a, b, pattern)
    shade = tuple(max(0, c - 28) for c in a)
    if mask & 1:
        for x in range(32):
            for y in range(5):
                p[x, y] = (*shade, 255)
    if mask & 4:
        for x in range(32):
            for y in range(27, 32):
                p[x, y] = (*shade, 255)
    if mask & 2:
        for y in range(32):
            for x in range(27, 32):
                p[x, y] = (*shade, 255)
    if mask & 8:
        for y in range(32):
            for x in range(5):
                p[x, y] = (*shade, 255)
    return im


def autotile_atlas(name: str, a: tuple, b: tuple, pattern: str) -> None:
    atlas = pix(128, 128)
    for mask in range(16):
        cell = autotile_cell(a, b, pattern, mask)
        col = mask % 4
        row = mask // 4
        atlas.paste(cell, (col * 32, row * 32), cell)
    save(name, atlas)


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


def prop_bush() -> None:
    im = pix(32, 32)
    p = im.load()
    for y in range(8, 24):
        for x in range(4, 28):
            if (x - 16) ** 2 + (y - 16) ** 2 < 90:
                p[x, y] = (*PAL["moss"], 255)
    for x in range(10, 22):
        p[x, 9] = (*PAL["shrine"], 255)
    outline(im)
    save("prop_bush.png", im)


def _loot_shape(kind: str, color: tuple) -> Image.Image:
    im = pix(24, 24)
    p = im.load()
    if kind == "weapon":
        for y in range(4, 20):
            p[14, y] = (*PAL["steel"], 255)
        p[13, 5] = p[15, 5] = (*PAL["gold"], 255)
        for x in range(8, 14):
            p[x, 16] = (*PAL["shadow"], 255)
    elif kind == "armor":
        for y in range(7, 17):
            for x in range(8, 16):
                p[x, y] = (*color, 255)
        p[8, 7] = p[15, 7] = (*PAL["steel"], 255)
    elif kind == "ring":
        for y in range(8, 16):
            for x in range(8, 16):
                if 12 <= x <= 15 and 8 <= y <= 11:
                    continue
                if 8 <= x <= 11 and 12 <= y <= 15:
                    continue
                p[x, y] = (*color, 255)
    else:
        for y in range(5, 18):
            for x in range(9, 15):
                p[x, y] = (*color, 255)
        p[11, 4] = p[12, 4] = (*PAL["white"], 255)
    outline(im)
    return im


def loot_sprite() -> None:
    save("loot_drop.png", _loot_shape("weapon", PAL["loot"]))
    save("loot_weapon.png", _loot_shape("weapon", PAL["steel"]))
    save("loot_armor.png", _loot_shape("armor", PAL["sand_hi"]))
    save("loot_ring.png", _loot_shape("ring", PAL["gold"]))
    save("loot_flask.png", _loot_shape("flask", PAL["cyan"]))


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


ZONE_LAYOUT: list[tuple[str, str, float]] = [
    ("a1_clearfell", "ogham", 0.72),
    ("a1_cemetery", "ogham", 0.58),
    ("a1_geonor_arena", "ogham", 0.45),
    ("a2_sands", "desert", 0.68),
    ("a2_dreadnought", "desert", 0.52),
    ("a2_jamanra_arena", "desert", 0.46),
    ("a3_jungle", "vaal", 0.66),
    ("a3_vaal_streets", "vaal", 0.5),
    ("a3_doryani_arena", "vaal", 0.42),
]


def _zone_palette(biome: str) -> tuple[tuple, tuple]:
    if biome == "desert":
        return (PAL["sand"], PAL["sand_hi"])
    if biome == "vaal":
        return (PAL["stone"], PAL["moss"])
    return (PAL["shadow"], PAL["moss"])


def zone_basemap(zone_id: str, biome: str, fill: float) -> None:
    w, h = 256, 192
    im = pix(w, h)
    p = im.load()
    a, b = _zone_palette(biome)
    seed = sum(ord(c) for c in zone_id)
    cx = int(w * (0.35 + (seed % 17) / 40.0))
    cy = int(h * (0.42 + (seed % 13) / 35.0))
    rad_x = int(w * fill * 0.5)
    rad_y = int(h * fill * 0.46)
    for y in range(h):
        for x in range(w):
            dx = (x - cx) / float(rad_x)
            dy = (y - cy) / float(rad_y)
            dist = dx * dx + dy * dy
            if dist > 1.15:
                p[x, y] = (*PAL["ink"], 255)
            elif dist > 0.92:
                p[x, y] = (*_shade(a, -18), 255)
            else:
                pat = "noise" if (x * 5 + y * 3 + seed) % 7 < 3 else "crack"
                _tile_fill(p, x, y, a, b, pat)
    for y in range(h):
        for x in range(w):
            if p[x, y][3] and p[x, y][:3] == PAL["ink"]:
                continue
            edge = False
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h:
                    if p[nx, ny][:3] == PAL["ink"]:
                        edge = True
                        break
            if edge and (x + y + seed) % 4 == 0:
                p[x, y] = (*_shade(b, 14), 255)
    save(f"map_zone_{zone_id}.png", im)


def main() -> None:
    os.chdir(ROOT)
    player_sprite_for("warrior", 48)
    for cid in CLASS_THEME:
        player_sprite_for(cid, 48)
        portrait_for(cid)
    map_player_pin()
    enemy_sprite("enemy_melee", PAL["red"], PAL["red_hi"])
    enemy_sprite("enemy_ranged", PAL["magic"], PAL["cyan"])
    enemy_sprite("enemy_caster", PAL["boss"], PAL["magic"])
    enemy_sprite("enemy_beast", PAL["sand"], PAL["red_hi"])
    enemy_sprite("enemy_boss", PAL["boss"], PAL["gold"])
    floor_specs = [
        ("tile_floor_desert.png", PAL["sand"], PAL["sand_hi"], "noise"),
        ("tile_floor_ogham.png", PAL["shadow"], PAL["moss"], "crack"),
        ("tile_floor_vaal.png", PAL["stone"], PAL["shadow"], "noise"),
        ("tile_grass.png", PAL["moss"], PAL["shrine"], "noise"),
        ("tile_dirt.png", PAL["sand"], PAL["sand_hi"], "crack"),
        ("tile_stone_floor.png", PAL["stone"], PAL["stone_hi"], "brick"),
        ("tile_path.png", PAL["sand_hi"], PAL["sand"], "noise"),
        ("tile_water.png", PAL["cyan"], PAL["magic"], "noise"),
    ]
    for fname, ca, cb, pat in floor_specs:
        tile(fname, ca, cb, pat, seamless=True)
        autotile_atlas(fname.replace(".png", "_atlas.png"), ca, cb, pat)
    tile("tile_wall.png", PAL["stone"], PAL["stone_hi"], "wall", seamless=False)
    tile("tile_wall_ogham.png", PAL["shadow"], PAL["stone_hi"], "wall", seamless=False)
    tile("tile_wall_desert.png", PAL["sand"], PAL["sand_hi"], "wall", seamless=False)
    tile("tile_wall_vaal.png", PAL["stone"], PAL["shadow"], "wall", seamless=False)
    prop_rock()
    prop_bush()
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
    for zid, biome, fill in ZONE_LAYOUT:
        zone_basemap(zid, biome, fill)
    print("done:", len(list(OUT.glob("*.png"))), "png files")


if __name__ == "__main__":
    main()