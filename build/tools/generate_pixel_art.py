#!/usr/bin/env python3
"""Generate original 16px-grid pixel art PNGs for poe2-2d-arpg (no PoE2 asset copying)."""
from __future__ import annotations

import json
import os
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "pixel"
TILE_SZ = 64
HUMANOID_FRAME = 80
MACRO_TILE_SZ = 128  # iter20 baseline identifier in tests
MACRO_TILE_RENDER = 256  # feathered biome washes (Iteration 21+)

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


def _pix_rect(
    p,
    w: int,
    h: int,
    x0: int,
    y0: int,
    x1: int,
    y1: int,
    color: tuple,
    *,
    alpha: int = 255,
) -> None:
    for y in range(y0, y1):
        for x in range(x0, x1):
            if 0 <= x < w and 0 <= y < h:
                p[x, y] = (*color, alpha)


def _draw_humanoid(
    im: Image.Image,
    body: tuple,
    trim: tuple,
    accent: tuple,
    weapon: str,
    *,
    torso_shift: int = 0,
    leg_l_shift: int = 0,
    leg_r_shift: int = 0,
    arm_raise: int = 0,
    strike: int = 0,
) -> None:
    """Pixel humanoid with limbs, armour, boots, pauldrons, and held weapon — readable at gameplay zoom."""
    p = im.load()
    w, h = im.size
    sf = max(1.0, h / 64.0)
    cx = w // 2 + int(torso_shift * sf)
    body_hi = _shade(body, 26)
    body_mid = _shade(body, 4)
    body_lo = _shade(body, -28)
    skin_hi = _shade(PAL["skin"], 12)
    skin_lo = _shade(PAL["skin"], -22)
    leg_y0 = h - int(26 * sf)
    boot_y0 = h - int(8 * sf)
    leg_w = max(6, int(7 * sf))
    lx0 = cx - int(15 * sf) + leg_l_shift
    rx0 = cx + int(7 * sf) + leg_r_shift
    for leg_x, tone in ((lx0, body_lo), (rx0, body_mid)):
        _pix_rect(p, w, h, leg_x, leg_y0, leg_x + leg_w, boot_y0, tone)
        _pix_rect(p, w, h, leg_x + 1, leg_y0 + 2, leg_x + leg_w - 1, boot_y0, body_hi)
        _pix_rect(p, w, h, leg_x, boot_y0, leg_x + leg_w, h - 3, PAL["ink"])
        _pix_rect(p, w, h, leg_x + 1, boot_y0 + 1, leg_x + leg_w - 1, h - 4, trim)
    # hips / belt — leave a readable stride gap between thighs
    _pix_rect(p, w, h, cx - 14, leg_y0 - 4, cx + 14, leg_y0, body_mid)
    _pix_rect(p, w, h, cx - 12, leg_y0 - 2, cx - 5, leg_y0, accent)
    _pix_rect(p, w, h, cx + 5, leg_y0 - 2, cx + 12, leg_y0, accent)
    for y in range(leg_y0 - 10, leg_y0):
        for x in range(cx - 4, cx + 4):
            if 0 <= x < w and 0 <= y < h:
                p[x, y] = (0, 0, 0, 0)
    torso_y0, torso_y1 = int(18 * sf), leg_y0 - 2
    _pix_rect(p, w, h, cx - int(13 * sf), torso_y0, cx + int(13 * sf), torso_y1, body_mid)
    for y in range(torso_y0, torso_y1):
        for x in range(cx - 12, cx + 12):
            if not (0 <= x < w and 0 <= y < h):
                continue
            if x < cx - 4:
                p[x, y] = (*body_hi, 255)
            elif x > cx + 4:
                p[x, y] = (*body_lo, 255)
    _pix_rect(p, w, h, cx - 6, torso_y0 + 4, cx + 6, torso_y1 - 6, accent)
    _pix_rect(p, w, h, cx - 4, torso_y0 + 5, cx + 4, torso_y1 - 7, _shade(accent, 16))
    # pauldrons
    for px0 in (cx - 18, cx + 10):
        _pix_rect(p, w, h, px0, torso_y0 + 1, px0 + 8, torso_y0 + 7, trim)
        _pix_rect(p, w, h, px0 + 1, torso_y0 + 2, px0 + 7, torso_y0 + 6, _shade(trim, 18))
    # arms (multi-pixel thick)
    for side, arm_x in ((-1, cx - 20), (1, cx + 12)):
        ay0 = torso_y0 + 6 - arm_raise
        arm_col = skin_lo if side < 0 else skin_hi
        _pix_rect(p, w, h, arm_x, ay0, arm_x + 5, torso_y1 - 2, arm_col)
        _pix_rect(p, w, h, arm_x + 1, ay0 + 2, arm_x + 4, torso_y1 - 3, PAL["skin"])
        hand_y = torso_y1 - 1
        _pix_rect(p, w, h, arm_x, hand_y, arm_x + 5, hand_y + 3, PAL["skin"])
    # head (slightly larger, higher in frame)
    head_y0, head_y1 = 5, 19
    _pix_rect(p, w, h, cx - 9, head_y0, cx + 9, head_y1, PAL["skin"])
    _pix_rect(p, w, h, cx - 7, head_y0 + 2, cx + 7, head_y1 - 2, skin_hi)
    # hair / helm band
    _pix_rect(p, w, h, cx - 10, head_y0 - 3, cx + 10, head_y0 + 2, trim)
    _pix_rect(p, w, h, cx - 8, head_y0 - 1, cx + 8, head_y0 + 1, _shade(trim, 22))
    for ex in (-int(3 * sf), int(3 * sf)):
        exx = cx + ex
        ey = head_y0 + int(5 * sf)
        if 0 <= exx < w and 0 <= ey < h:
            _pix_rect(p, w, h, exx - 1, ey - 1, exx + 2, ey + 2, PAL["white"])
            p[exx, ey] = (*PAL["ink"], 255)
    mouth_y = head_y0 + int(10 * sf)
    if 0 <= mouth_y < h:
        for mx in range(cx - 2, cx + 3):
            if 0 <= mx < w:
                p[mx, mouth_y] = (*skin_lo, 255)
    # collar under head
    _pix_rect(p, w, h, cx - 10, head_y1 - 1, cx + 10, head_y1 + 2, trim)
    # gloves / bracers on outer hands
    for side, arm_x in ((-1, cx - 20), (1, cx + 12)):
        _pix_rect(p, w, h, arm_x, torso_y1 - 6, arm_x + 5, torso_y1 - 1, trim)
        _pix_rect(p, w, h, arm_x + 1, torso_y1 - 5, arm_x + 4, torso_y1 - 2, accent)
    # knees / greaves
    for leg_x in (lx0, rx0):
        _pix_rect(p, w, h, leg_x, leg_y0 + 4, leg_x + leg_w, leg_y0 + 8, trim)
        _pix_rect(p, w, h, leg_x + 1, leg_y0 + 5, leg_x + leg_w - 1, leg_y0 + 7, accent)
    # weapons
    wx = cx + int(18 * sf) + strike // 2
    if weapon == "blade":
        blade_top = max(4, int(6 * sf))
        blade_bot = min(h - int(8 * sf), int(34 * sf) + strike)
        for y in range(blade_top, blade_bot):
            for bx in range(wx, min(w, wx + 4)):
                tone = PAL["steel"] if bx <= wx else PAL["stone_hi"]
                p[bx, y] = (*tone, 255)
        if wx + 2 < w:
            _pix_rect(p, w, h, wx, blade_top - 3, wx + 3, blade_top, PAL["gold"])
            _pix_rect(p, w, h, wx + 1, blade_top - 2, wx + 2, blade_top - 1, PAL["sand_hi"])
    elif weapon == "staff":
        sx = cx + 18
        for y in range(4, h - 6):
            if sx < w:
                p[sx, y] = (*PAL["sand_hi"], 255)
        if sx < w:
            _pix_rect(p, w, h, sx - 2, 3, sx + 3, 8, accent)
    elif weapon == "bow":
        bx = cx - 22
        for y in range(14, min(h - 6, 34)):
            if bx >= 0:
                p[bx, y] = (*PAL["sand_hi"], 255)
            if bx + 1 >= 0:
                p[bx + 1, y] = (*PAL["white"], 255)
        if bx >= 0:
            p[bx, 22] = (*trim, 255)
    else:
        for x in range(cx - 24, cx - 16):
            if 0 <= x < w:
                yy = min(h - 10, 22 + strike % 3)
                p[x, yy] = (*PAL["steel"], 255)
                p[x, yy + 1] = (*PAL["stone_hi"], 255)
        if cx - 20 >= 0:
            p[cx - 20, min(h - 9, 23)] = (*PAL["sand"], 255)


def _weapon_for_class(class_id: str) -> str:
    if class_id in ("ranger", "huntress"):
        return "bow"
    if class_id in ("witch", "sorceress", "templar", "druid"):
        return "staff"
    if class_id in ("duelist", "shadow", "monk"):
        return "blade"
    return "axe"


def _class_flair(
    p,
    w: int,
    h: int,
    class_id: str,
    cx: int,
    torso_y0: int,
    torso_y1: int,
    body: tuple,
    trim: tuple,
    accent: tuple,
) -> None:
    if class_id in ("warrior", "marauder", "duelist"):
        _pix_rect(p, w, h, cx - 8, torso_y0 + 3, cx + 8, torso_y1 - 4, _shade(body, -18))
        _pix_rect(p, w, h, cx - 6, torso_y0 + 5, cx + 6, torso_y1 - 6, PAL["steel"])
    elif class_id in ("ranger", "huntress"):
        _pix_rect(p, w, h, cx - 9, torso_y0 + 2, cx - 2, torso_y1 - 3, trim)
        _pix_rect(p, w, h, cx + 2, torso_y0 + 2, cx + 9, torso_y1 - 3, _shade(trim, 10))
    elif class_id in ("witch", "sorceress"):
        _pix_rect(p, w, h, cx - 16, torso_y0 + 10, cx + 16, torso_y1, accent, alpha=140)
        for x in range(cx - 10, cx + 11):
            if 0 <= x < w:
                p[x, torso_y0 + 6] = (*accent, 220)
    elif class_id in ("templar", "monk"):
        _pix_rect(p, w, h, cx - 12, torso_y0 - 2, cx + 12, torso_y0 + 4, PAL["gold"])
    elif class_id == "druid":
        for ox in (-14, 14):
            _pix_rect(p, w, h, cx + ox - 2, torso_y0 + 4, cx + ox + 2, torso_y1 - 6, PAL["moss"])


def _draw_silhouette_flair(
    p,
    w: int,
    h: int,
    class_id: str,
    cx: int,
    torso_y0: int,
    torso_y1: int,
    body: tuple,
    trim: tuple,
    accent: tuple,
) -> None:
    """Cloaks, quivers, horns — distinct class/enemy silhouettes at gameplay zoom."""
    if class_id in ("shadow", "witch", "sorceress"):
        for y in range(torso_y0 + 2, h - 8):
            for x in range(cx - 20, cx - 14):
                if 0 <= x < w and 0 <= y < h:
                    p[x, y] = (*_shade(body, -12), 230)
            for x in range(cx + 15, cx + 21):
                if 0 <= x < w and 0 <= y < h:
                    p[x, y] = (*_shade(trim, 8), 220)
    if class_id in ("ranger", "huntress"):
        for y in range(torso_y0 + 8, torso_y1 + 4):
            if cx - 22 >= 0:
                p[cx - 22, y] = (*PAL["sand_hi"], 255)
                if cx - 21 >= 0:
                    p[cx - 21, y] = (*accent, 255)
    if class_id in ("marauder", "warrior"):
        for ox in (-11, 9):
            _pix_rect(p, w, h, cx + ox, torso_y0 - 6, cx + ox + 3, torso_y0, trim)
    if class_id in ("templar", "monk"):
        _pix_rect(p, w, h, cx - 14, torso_y0 + 2, cx + 14, torso_y0 + 6, PAL["gold"])
    if class_id == "mercenary":
        _pix_rect(p, w, h, cx - 4, torso_y0 + 8, cx + 4, torso_y1 - 4, PAL["steel"])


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
    class_id: str = "",
) -> None:
    _draw_humanoid(
        im,
        body,
        trim,
        accent,
        weapon,
        torso_shift=torso_shift,
        leg_l_shift=-leg_shift,
        leg_r_shift=leg_shift,
        arm_raise=min(6, strike // 2),
        strike=strike,
    )
    if class_id:
        p = im.load()
        w, h = im.size
        cx = w // 2 + torso_shift
        torso_y0 = int(18 * max(1.0, h / 64.0))
        _class_flair(p, w, h, class_id, cx, torso_y0, h - 30, body, trim, accent)
        _draw_silhouette_flair(p, w, h, class_id, cx, torso_y0, h - 30, body, trim, accent)
        _draw_illustration_detail(p, w, h, cx, h, body, trim, accent, weapon)


def _draw_illustration_detail(
    p,
    w: int,
    h: int,
    cx: int,
    frame_h: int,
    body: tuple,
    trim: tuple,
    accent: tuple,
    weapon: str,
) -> None:
    """Extra shading, fingers, buckles, and weapon hilts for 80px+ gameplay frames."""
    sf = max(1.0, frame_h / 64.0)
    leg_y0 = frame_h - int(26 * sf)
    boot_y0 = frame_h - int(8 * sf)
    leg_w = max(6, int(7 * sf))
    lx0 = cx - int(15 * sf)
    rx0 = cx + int(7 * sf)
    for leg_x in (lx0, rx0):
        _pix_rect(p, w, h, leg_x + 2, leg_y0 + 6, leg_x + leg_w - 2, leg_y0 + 9, _shade(trim, 24))
    buckle_y = leg_y0 - 3
    if 0 <= buckle_y < h:
        for x in range(cx - 3, cx + 4):
            if 0 <= x < w:
                p[x, buckle_y] = (*PAL["gold"], 255)
    torso_y0 = int(18 * sf)
    for side, arm_x in ((-1, cx - 20), (1, cx + 12)):
        fx = arm_x + (4 if side > 0 else 0)
        fy = min(h - 6, leg_y0 - 2)
        if 0 <= fx < w and 0 <= fy < h:
            p[fx, fy] = (*PAL["skin"], 255)
            if side > 0 and fx + 1 < w:
                p[fx + 1, fy] = (*_shade(PAL["skin"], -12), 255)
    head_y0 = 5
    cheek = _shade(PAL["skin"], -16)
    for ex in (-5, 5):
        exx = cx + ex
        if 0 <= exx < w and head_y0 + 8 < h:
            p[exx, head_y0 + 8] = (*cheek, 255)
    if weapon == "blade":
        wx = cx + int(18 * sf)
        if wx + 1 < w and torso_y0 + 12 < h:
            _pix_rect(p, w, h, wx, torso_y0 + 10, wx + 2, torso_y0 + 14, PAL["gold"])
    elif weapon == "bow":
        if cx - 22 >= 0:
            p[cx - 22, 24] = (*accent, 255)
    elif weapon == "staff":
        sx = cx + 18
        if sx + 2 < w:
            _pix_rect(p, w, h, sx - 1, torso_y0 + 4, sx + 2, torso_y0 + 8, accent)


def _draw_cast_pose(
    im: Image.Image, body: tuple, trim: tuple, accent: tuple, weapon: str, phase: int
) -> None:
    _draw_humanoid_pose(im, body, trim, accent, weapon, torso_shift=-2 + phase, leg_shift=0)
    p = im.load()
    w, h = im.size
    cx = w // 2 - 2 + phase
    for y in range(4, 18 + phase):
        if weapon == "staff" and cx + 8 < w:
            p[cx + 8, y] = (*PAL["sand_hi"], 255)
        if cx + 6 < w:
            p[cx + 6, y - 2] = (*accent, 255)


def _draw_hit_pose(im: Image.Image, body: tuple, trim: tuple, accent: tuple, weapon: str, phase: int) -> None:
    _draw_humanoid_pose(
        im, body, trim, accent, weapon, torso_shift=4 - phase * 2, leg_shift=2 - phase
    )


def _draw_death_pose(im: Image.Image, body: tuple, trim: tuple, accent: tuple, weapon: str, phase: int) -> None:
    _draw_humanoid_pose(
        im, body, trim, accent, weapon, torso_shift=6 + phase * 3, leg_shift=phase * 2 - 4, strike=0
    )
    p = im.load()
    w, h = im.size
    cx = w // 2 + 4 + phase * 2
    for y in range(h - 10 - phase * 2, h - 4):
        if 0 <= cx < w:
            p[cx, y] = (*PAL["shadow"], 255)


def player_anim_sheet(class_id: str, frame: int = 48) -> None:
    body, trim, accent = CLASS_THEME.get(class_id, CLASS_THEME["warrior"])
    weapon = _weapon_for_class(class_id)
    row_defs = [
        ("idle", [(0, 0, 0), (0, 0, 0), (0, 1, 0), (0, 0, 0)], "pose"),
        ("walk", [(-2, 0, 0), (0, 0, 0), (2, 0, 0), (0, 0, 0)], "pose"),
        ("attack", [(0, 0, 2), (0, 0, 6), (0, 0, 10), (0, 0, 4)], "pose"),
        ("cast", [(0, 0, 0), (1, 0, 0), (2, 0, 0), (1, 0, 0)], "cast"),
        ("hit", [(0, 0, 0), (1, 0, 0)], "hit"),
        ("death", [(0, 0, 0), (1, 0, 0), (2, 0, 0), (3, 0, 0)], "death"),
    ]
    sheet = pix(frame * 4, frame * len(row_defs))
    for row_i, (_name, poses, kind) in enumerate(row_defs):
        for col_i, pose in enumerate(poses):
            cell = pix(frame, frame)
            if kind == "cast":
                _draw_cast_pose(cell, body, trim, accent, weapon, col_i)
            elif kind == "hit":
                leg, torso, _strike = pose if len(pose) == 3 else (pose[0], 0, 0)
                _draw_hit_pose(cell, body, trim, accent, weapon, col_i)
            elif kind == "death":
                _draw_death_pose(cell, body, trim, accent, weapon, col_i)
            else:
                leg, torso, strike = pose
                _draw_humanoid_pose(
                    cell,
                    body,
                    trim,
                    accent,
                    weapon,
                    leg_shift=leg,
                    torso_shift=torso,
                    strike=strike,
                    class_id=class_id,
                )
            outline(cell)
            sheet.paste(cell, (col_i * frame, row_i * frame))
    save(f"player_{class_id}_sheet.png", sheet)
    idle = pix(frame, frame)
    _draw_humanoid_pose(idle, body, trim, accent, weapon, class_id=class_id)
    outline(idle)
    save(f"player_{class_id}.png", idle)


def player_sprite_for(class_id: str, size: int = 64) -> None:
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
            vignette = 1.0 - abs(x - pw / 2) / (pw * 0.55)
            grad = tuple(
                int(PAL["ink"][i] * (0.58 + t * 0.26) + body[i] * vignette * (0.34 - t * 0.1))
                for i in range(3)
            )
            p[x, y] = (*grad, 255)
    fig_src = pix(HUMANOID_FRAME + 32, HUMANOID_FRAME + 48)
    _draw_humanoid_pose(
        fig_src, body, trim, accent, weapon, torso_shift=0, strike=2, class_id=class_id
    )
    outline(fig_src)
    fig = fig_src.resize((pw, int(ph * 0.86)), Image.Resampling.NEAREST)
    im.paste(fig, (0, 6), fig)
    for x in range(8, pw - 8):
        p[x, ph - 14] = (*trim, 255)
        p[x, ph - 13] = (*accent, 255)
        p[x, ph - 12] = (*trim, 255)
    for y in range(4, ph - 4):
        p[4, y] = p[5, y] = (*trim, 255)
        p[pw - 5, y] = p[pw - 6, y] = (*trim, 255)
    outline(im)
    save(f"portrait_{class_id}.png", im)


def player_sprite() -> None:
    player_sprite_for("warrior", 32)


def _draw_melee_enemy(im: Image.Image, body: tuple, accent: tuple, leg: int) -> None:
    trim = _shade(body, 28)
    _draw_humanoid_pose(
        im, body, trim, accent, "blade", leg_shift=(leg % 2) * 2 - 1, torso_shift=(leg % 3) - 1, strike=leg % 5
    )
    p = im.load()
    w, h = im.size
    cx = w // 2 + (leg % 3) - 1
    for x in range(cx - 11, cx + 12):
        if 0 <= x < w:
            p[x, 7] = (*trim, 255)
            p[x, 8] = (*accent, 255)
            p[x, 9] = (*_shade(trim, -14), 255)
    for x in range(cx - 16, cx - 7):
        if 0 <= x < w:
            p[x, 16 + (leg % 2)] = (*PAL["steel"], 255)
            if 17 + (leg % 2) < h:
                p[x, 17 + (leg % 2)] = (*PAL["stone_hi"], 255)
    for y in range(20, h - 12):
        if cx + 14 < w:
            p[cx + 14, y] = (*PAL["shadow"], 200)


def _draw_ranged_enemy(im: Image.Image, body: tuple, accent: tuple, leg: int) -> None:
    trim = _shade(body, 22)
    _draw_humanoid_pose(
        im, body, trim, accent, "bow", leg_shift=(leg % 2) * 2 - 1, torso_shift=-1 + (leg % 2), strike=0
    )
    p = im.load()
    w, h = im.size
    cx = w // 2 - 1
    for y in range(10, 18):
        for x in range(cx - 14, cx - 6):
            if 0 <= x < w:
                p[x, y] = (*PAL["shadow"], 255)
    for y in range(20, 28):
        if cx - 16 >= 0:
            p[cx - 16, y] = (*PAL["sand_hi"], 255)


def _draw_caster_enemy(im: Image.Image, body: tuple, accent: tuple, leg: int) -> None:
    trim = _shade(body, 18)
    _draw_humanoid_pose(
        im, body, trim, accent, "staff", leg_shift=0, torso_shift=-2 + (leg % 2), strike=0
    )
    p = im.load()
    w, h = im.size
    cx = w // 2 - 2
    for y in range(14, h - 10):
        for x in range(cx - 16, cx + 17):
            if 0 <= x < w:
                p[x, y] = (*_shade(body, -10), 220)
    for y in range(12, 28 + leg % 3):
        if cx + 14 < w:
            p[cx + 14, y] = (*accent, 255)
    if cx + 16 < w:
        p[cx + 16, 8] = (*PAL["cyan"], 255)


def _draw_beast_enemy(im: Image.Image, body: tuple, accent: tuple, leg: int) -> None:
    p = im.load()
    w, h = im.size
    cx = w // 2 + (leg % 2)
    body_hi = _shade(body, 20)
    body_lo = _shade(body, -22)
    for y in range(26, h - 8):
        for x in range(cx - 16, cx + 17):
            if (x - cx) ** 2 + (y - 34) ** 2 < 200:
                torso_tone = body if x < cx else body_lo
                p[x, y] = (*torso_tone, 255)
    for side, ox in ((-1, -18 - leg % 3), (1, 18 + leg % 3)):
        for y in range(h - 14, h - 4):
            lx = cx + ox
            if 0 <= lx < w:
                p[lx, y] = (*body_lo, 255)
            if 0 <= lx + side * 3 < w:
                p[lx + side * 3, h - 5] = (*PAL["ink"], 255)
    for x in range(cx - 12, cx + 13):
        if 0 <= x < w:
            p[x, 22] = (*body_hi, 255)
    for x in range(cx - 8, cx + 9):
        if 0 <= x < w:
            p[x, 16] = (*accent, 255)
    p[cx - 4, 18] = p[cx + 4, 18] = (*PAL["ink"], 255)
    if cx + 14 < w:
        p[cx + 14, 24] = (*PAL["sand_hi"], 255)


def _draw_grunt_boss(im: Image.Image, body: tuple, accent: tuple, leg: int) -> None:
    _draw_melee_enemy(im, body, accent, leg)
    p = im.load()
    w = im.size[0]
    cx = w // 2
    for x in range(cx - 12, cx + 13):
        if 0 <= x < w:
            p[x, 6] = (*PAL["gold"], 255)


def _enemy_frame(key: str, body: tuple, accent: tuple, leg: int = 0, wings: bool = False) -> Image.Image:
    frame = HUMANOID_FRAME if "boss" not in key else 56
    im = pix(frame, frame)
    if "beast" in key:
        _draw_beast_enemy(im, body, accent, leg)
    elif "ranged" in key:
        _draw_ranged_enemy(im, body, accent, leg)
    elif "caster" in key:
        _draw_caster_enemy(im, body, accent, leg)
    elif "boss" in key:
        _draw_grunt_boss(im, body, accent, leg)
    else:
        _draw_melee_enemy(im, body, accent, leg)
    if wings:
        p = im.load()
        cx = frame // 2
        for x in range(cx - 18, cx - 10):
            if 0 <= x < frame:
                p[x, 18] = (*PAL["shadow"], 255)
        for x in range(cx + 11, cx + 19):
            if 0 <= x < frame:
                p[x, 18] = (*PAL["shadow"], 255)
    outline(im)
    return im


def enemy_sprite(key: str, body: tuple, accent: tuple) -> None:
    wings = "caster" in key or "ranged" in key
    cell_px = HUMANOID_FRAME if "boss" not in key else 64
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


def _boss_frame(kind: str, phase: int = 0) -> Image.Image:
    frame = 96
    im = pix(frame, frame)
    p = im.load()
    cx = frame // 2 + phase
    themes = {
        "geonor": (PAL["red"], PAL["red_hi"], PAL["shadow"]),
        "jamanra": (PAL["gold"], PAL["sand_hi"], PAL["cyan"]),
        "doryani": (PAL["boss"], PAL["magic"], PAL["cyan"]),
    }
    body, trim, accent = themes.get(kind, themes["geonor"])
    body_hi = _shade(body, 18)
    body_lo = _shade(body, -22)
    bw = 28
    for y in range(32, frame - 10):
        for x in range(cx - bw // 2, cx + bw // 2 + 1):
            if 0 <= x < frame:
                tone = body_hi if x < cx else body if x == cx else body_lo
                p[x, y] = (*tone, 255)
    for side, ox in ((-1, -8), (1, 8)):
        for y in range(36, frame - 14):
            ax = cx + ox * 2
            if 0 <= ax < frame:
                p[ax, y] = (*accent, 255)
    for y in range(38, frame - 8 + phase % 2):
        for lx in (cx - 10 - phase, cx + 10 + phase):
            if 0 <= lx < frame:
                p[lx, y] = (*body_lo, 255)
    for y in range(14, 32):
        for x in range(cx - 14, cx + 15):
            if (x - cx) ** 2 + (y - 22) ** 2 < 120:
                p[x, y] = (*trim, 255)
    p[cx - 4, 20] = p[cx + 4, 20] = (*PAL["ink"], 255)
    if kind == "geonor":
        for x in range(cx - 18, cx + 19):
            if 0 <= x < frame:
                p[x, 9] = (*PAL["ink"], 255)
                p[x, 10] = (*trim, 255)
                p[x, 11] = (*PAL["red_hi"], 255)
        for x in range(cx - 22, cx - 9):
            if 0 <= x < frame:
                p[x, 12] = (*PAL["red_hi"], 255)
        for x in range(cx + 9, cx + 23):
            if 0 <= x < frame:
                p[x, 12] = (*PAL["red_hi"], 255)
        for y in range(16, 38):
            bx = cx + 20
            if bx < frame:
                p[bx, y] = (*PAL["steel"], 255)
                if bx + 1 < frame:
                    p[bx + 1, y] = (*PAL["stone_hi"], 255)
        if cx + 20 < frame:
            _pix_rect(p, frame, frame, cx + 18, 12, cx + 23, 18, PAL["gold"])
        for y in range(40, frame - 6):
            for x in range(cx - 24, cx + 25):
                if 0 <= x < frame and abs(x - cx) > 10:
                    p[x, y] = (*_shade(body, -18), 180)
    elif kind == "jamanra":
        for x in range(cx - 18, cx + 19):
            if 0 <= x < frame:
                p[x, 8] = (*PAL["gold"], 255)
                p[x, 9] = (*PAL["sand"], 255)
        for y in range(20, 34):
            for x in range(cx - 20, cx + 21):
                if abs(x - cx) > 12 and y < 26:
                    p[x, y] = (*PAL["cyan"], 200)
        for x in range(cx - 22, cx + 23):
            p[x, 34] = (*PAL["gold"], 255)
    else:
        for y in range(8, 40):
            if cx + 20 < frame:
                p[cx + 20, y] = (*PAL["magic"], 255)
            if y % 5 == 0 and cx + 21 < frame:
                p[cx + 21, y] = (*PAL["cyan"], 255)
        for x in range(cx - 12, cx + 13):
            p[x, 30] = (*PAL["boss"], 255)
    outline(im)
    return im


def _feather_macro_alpha(im: Image.Image, feather_frac: float = 0.24) -> None:
    """Radial alpha falloff so overlapping macro tiles blend without square edges."""
    p = im.load()
    sz = im.size[0]
    half = sz * 0.5
    for y in range(sz):
        for x in range(sz):
            dx = abs(x - half + 0.5) / half
            dy = abs(y - half + 0.5) / half
            edge = 1.0 - max(dx, dy)
            if edge < feather_frac:
                mult = max(0.0, edge / feather_frac)
                r, g, b, a = p[x, y]
                p[x, y] = (r, g, b, int(a * mult))


def macro_floor_tile(name: str, a: tuple, b: tuple) -> None:
    """Large soft biome wash — underlay to break 64px floor lattice at gameplay zoom."""
    sz = MACRO_TILE_RENDER
    im = pix(sz, sz)
    p = im.load()
    seed = sum(a) + sum(b) * 11 + len(name)
    for y in range(sz):
        for x in range(sz):
            v = _seamless_noise_blend(x // 3, y // 3, sz // 3, seed)
            delta = (v % 11) - 5
            if v < 14:
                tone = _shade(a, 8)
            elif v > 242:
                tone = _shade(b, -4)
            else:
                tone = _shade(a, delta // 3)
            p[x, y] = (*tone, 255)
    _feather_macro_alpha(im)
    save(name, im)


def biome_cohesive_tiles() -> None:
    """Biome-matched path/water/citadel tiles (cohesive palettes, no bright cyan grass mash)."""
    citadel_ash = (52, 42, 38)
    citadel_ember = (96, 52, 36)
    specs = [
        ("tile_path_ogham.png", PAL["shadow"], PAL["moss"], "crack"),
        ("tile_path_desert.png", PAL["sand"], PAL["sand_hi"], "noise"),
        ("tile_path_vaal.png", PAL["stone"], PAL["moss"], "crack"),
        ("tile_path_citadel.png", citadel_ash, citadel_ember, "crack"),
        ("tile_water_ogham.png", (28, 36, 42), (42, 54, 62), "noise"),
        ("tile_water_desert.png", (88, 110, 96), (72, 130, 118), "noise"),
        ("tile_water_vaal.png", (36, 68, 72), (48, 96, 102), "noise"),
        ("tile_water_citadel.png", (40, 28, 26), (120, 48, 28), "noise"),
        ("tile_floor_citadel.png", citadel_ash, citadel_ember, "noise"),
    ]
    for fname, ca, cb, pat in specs:
        tile(fname, ca, cb, pat, seamless=True)
        autotile_atlas(fname.replace(".png", "_atlas.png"), ca, cb, pat)
    tile("tile_wall_citadel.png", citadel_ash, citadel_ember, "wall", seamless=False)


def _pinnacle_frame(tag: str, phase: int = 0) -> Image.Image:
    frame = 112
    im = pix(frame, frame)
    p = im.load()
    cx = frame // 2 + phase % 2
    citadel_ember = (120, 48, 32)
    themes = {
        "breach": (PAL["cyan"], PAL["red_hi"], PAL["magic"]),
        "ritual": (PAL["boss"], PAL["gold"], PAL["white"]),
        "expedition": (PAL["stone"], PAL["sand_hi"], PAL["cyan"]),
        "delirium": (PAL["shadow"], PAL["magic"], PAL["boss"]),
        "arbiter": (PAL["red_hi"], citadel_ember, PAL["gold"]),
    }
    body, trim, accent = themes.get(tag, themes["breach"])
    big = pix(96, 96)
    _draw_humanoid_pose(big, body, trim, accent, "staff" if tag == "ritual" else "blade", strike=phase * 2)
    outline(big)
    im.paste(big, ((frame - 96) // 2, 8), big)
    if tag == "breach":
        for y in range(10, 40):
            if cx - 28 >= 0:
                p[cx - 28, y] = (*accent, 200)
            if cx + 28 < frame:
                p[cx + 28, y] = (*accent, 200)
    elif tag == "arbiter":
        for x in range(cx - 20, cx + 21):
            if 0 <= x < frame:
                p[x, 8] = (*PAL["gold"], 255)
        for y in range(14, 50):
            if cx + 24 < frame:
                p[cx + 24, y] = (*citadel_ember, 255)
    elif tag == "delirium":
        for x in range(cx - 22, cx + 23):
            for y in range(12, 28):
                p[x, y] = (*_shade(body, 12), 180)
    outline(im)
    return im


def pinnacle_boss_sprite(tag: str) -> None:
    still = _pinnacle_frame(tag)
    save(f"enemy_pinnacle_{tag}.png", still)
    cell = 112
    sheet = pix(cell * 4, cell)
    for col in range(4):
        frame = _pinnacle_frame(tag, col)
        sheet.paste(frame, (col * cell, 0), frame)
    save(f"enemy_pinnacle_{tag}_sheet.png", sheet)


def campaign_boss_sprite(boss_id: str) -> None:
    kind = boss_id.replace("enemy_boss_", "")
    cell = 96
    still = _boss_frame(kind)
    save(f"enemy_boss_{kind}.png", still)
    sheet = pix(cell * 4, cell)
    for col in range(4):
        frame = _boss_frame(kind, col)
        sheet.paste(frame, (col * cell, 0), frame)
    save(f"enemy_boss_{kind}_sheet.png", sheet)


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


def _seamless_noise(x: int, y: int, sz: int, seed: int) -> int:
    """Tile-periodic hash so adjacent floor tiles align without a visible grid."""
    x %= sz
    y %= sz
    n = (x * 92837111 + y * 689287499 + seed) & 0xFFFFFFFF
    n = (n ^ (n >> 16)) * 0x7FEB352D & 0xFFFFFFFF
    return int((n ^ (n >> 15)) % 256)


def _seamless_noise_blend(x: int, y: int, sz: int, seed: int) -> int:
    """Three-octave seamless noise — cohesive biome floors without harsh speckle or grid lines."""
    a = _seamless_noise(x, y, sz, seed)
    b = _seamless_noise(x * 2 + 3, y * 2 + 7, sz, seed + 131)
    c = _seamless_noise(x * 4 + 11, y * 4 + 5, sz, seed + 271)
    return (a * 5 + b * 2 + c) // 8


def _tile_fill(
    p,
    x: int,
    y: int,
    a: tuple,
    b: tuple,
    pattern: str,
    *,
    sz: int = TILE_SZ,
    seed: int = 0,
) -> None:
    if pattern == "brick":
        row = y // 8
        ox = 0 if row % 2 == 0 else 4
        if (y % 8) < 1 or ((x + ox) % 8) < 1:
            p[x, y] = (*PAL["ink"], 80)
        elif ((x + ox) // 8 + row) % 2:
            p[x, y] = (*b, 255)
        else:
            p[x, y] = (*a, 255)
    elif pattern == "noise":
        v = _seamless_noise_blend(x, y, sz, seed)
        delta = (v % 7) - 3
        if v < 12:
            p[x, y] = (*_shade(a, 6), 255)
        elif v > 248:
            p[x, y] = (*_shade(b, -3), 255)
        else:
            p[x, y] = (*_shade(a, delta), 255)
    elif pattern == "crack" and _seamless_noise(x, y, sz, seed + 19) % 11 == 0:
        p[x, y] = (*_shade(b, -6), 255)
    else:
        p[x, y] = (*a, 255)


def tile(name: str, a: tuple, b: tuple, pattern: str = "checker", *, seamless: bool = True) -> None:
    sz = TILE_SZ
    im = pix(sz, sz)
    p = im.load()
    seed = sum(a) + sum(b) * 3 + len(name)
    for y in range(sz):
        for x in range(sz):
            _tile_fill(p, x, y, a, b, pattern, sz=sz, seed=seed)
    if not seamless:
        edge = sz - 1
        for y in range(sz):
            p[0, y] = p[edge, y] = (*PAL["ink"], 90)
            p[y, 0] = p[y, edge] = (*PAL["ink"], 90)
    if pattern == "wall":
        cap = max(8, sz // 5)
        lip = cap + max(2, sz // 16)
        for y in range(sz):
            for x in range(sz):
                if y < cap:
                    p[x, y] = (*b, 255)
                elif y == cap:
                    p[x, y] = (*PAL["ink"], 255)
                elif y < lip:
                    p[x, y] = (*a, 255)
    save(name, im)


def autotile_cell(a: tuple, b: tuple, pattern: str, mask: int) -> Image.Image:
    """16-tile wang mask: N=1 E=2 S=4 W=8 when neighbor blend-group differs."""
    sz = TILE_SZ
    im = pix(sz, sz)
    p = im.load()
    seed = sum(a) + sum(b) * 5 + mask * 17
    for y in range(sz):
        for x in range(sz):
            _tile_fill(p, x, y, a, b, pattern, sz=sz, seed=seed)
    edge = max(1, sz // 32)
    hi = sz - edge
    blend = _shade(a, -4)
    if mask & 1:
        for x in range(sz):
            for y in range(edge):
                p[x, y] = (*blend, 255)
    if mask & 4:
        for x in range(sz):
            for y in range(hi, sz):
                p[x, y] = (*blend, 255)
    if mask & 2:
        for y in range(sz):
            for x in range(hi, sz):
                p[x, y] = (*blend, 255)
    if mask & 8:
        for y in range(sz):
            for x in range(edge):
                p[x, y] = (*blend, 255)
    return im


def autotile_atlas(name: str, a: tuple, b: tuple, pattern: str) -> None:
    sz = TILE_SZ
    atlas = pix(sz * 4, sz * 4)
    for mask in range(16):
        cell = autotile_cell(a, b, pattern, mask)
        col = mask % 4
        row = mask // 4
        atlas.paste(cell, (col * sz, row * sz), cell)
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


def prop_tree_dark() -> None:
    im = pix(48, 48)
    p = im.load()
    for y in range(18, 44):
        for x in range(20, 28):
            p[x, y] = (*PAL["shadow"], 255)
    for y in range(8, 26):
        for x in range(8, 40):
            if (x - 24) ** 2 + (y - 18) ** 2 < 180:
                p[x, y] = (*PAL["moss"], 255)
    for x in range(14, 34):
        p[x, 10] = (*PAL["shrine"], 255)
    outline(im)
    save("prop_tree_ogham.png", im)


def prop_cactus() -> None:
    im = pix(32, 40)
    p = im.load()
    for y in range(8, 36):
        p[15, y] = (*PAL["moss"], 255)
        p[16, y] = (*_shade(PAL["moss"], 22), 255)
    for x in range(10, 18):
        p[x, 18] = (*PAL["moss"], 255)
    p[10, 19] = p[11, 20] = (*PAL["shrine"], 255)
    outline(im)
    save("prop_cactus_desert.png", im)


def prop_bones() -> None:
    im = pix(32, 24)
    p = im.load()
    for x in range(6, 26):
        p[x, 14] = (*PAL["sand_hi"], 255)
    p[8, 12] = p[22, 12] = (*PAL["white"], 255)
    outline(im)
    save("prop_bones_desert.png", im)


def prop_vaal_pillar() -> None:
    im = pix(32, 48)
    p = im.load()
    for y in range(6, 42):
        for x in range(10, 22):
            p[x, y] = (*PAL["stone"], 255)
    for x in range(8, 24):
        p[x, 6] = (*PAL["boss"], 255)
        p[x, 8] = (*PAL["magic"], 255)
    outline(im)
    save("prop_pillar_vaal.png", im)


def prop_cart() -> None:
    im = pix(48, 32)
    p = im.load()
    for y in range(14, 22):
        for x in range(6, 42):
            p[x, y] = (*PAL["sand"], 255)
    for cx in (12, 36):
        for y in range(20, 28):
            for x in range(cx - 3, cx + 4):
                p[x, y] = (*PAL["ink"], 255)
    outline(im)
    save("prop_cart.png", im)


def poi_world_sprite(name: str, base: tuple, accent: tuple) -> None:
    im = pix(48, 48)
    p = im.load()
    cx = 24
    if name == "waypoint":
        for y in range(12, 40):
            for x in range(14, 34):
                p[x, y] = (*PAL["stone"], 255)
        for y in range(4, 18):
            for x in range(18, 30):
                if abs(x - cx) + abs(y - 8) < 10:
                    p[x, y] = (*base, 255)
        for x in range(16, 32):
            p[x, 26] = (*accent, 255)
    elif name == "exit":
        for y in range(8, 42):
            for x in range(10, 38):
                if (x - cx) ** 2 + (y - 22) ** 2 < 220:
                    p[x, y] = (*base, 200)
        for y in range(10, 38):
            if 20 <= y <= 32:
                for x in range(6, 18):
                    p[x, y] = (*accent, 255)
    elif name == "shrine":
        for y in range(20, 42):
            p[22, y] = p[23, y] = (*PAL["sand_hi"], 255)
        for x in range(10, 36):
            p[x, 16] = (*base, 255)
        for x in range(14, 32):
            p[x, 12] = (*accent, 255)
    elif name == "strongbox":
        for y in range(18, 38):
            for x in range(12, 36):
                p[x, y] = (*PAL["strongbox"], 255)
        for x in range(14, 34):
            p[x, 20] = (*accent, 255)
        p[22, 26] = p[25, 26] = (*PAL["gold"], 255)
    elif name == "vendor":
        for y in range(22, 40):
            for x in range(8, 40):
                p[x, y] = (*PAL["sand"], 255)
        for x in range(6, 12):
            for y in range(16, 28):
                p[x, y] = (*PAL["sand_hi"], 255)
        for x in range(12, 36):
            p[x, 14] = (*accent, 255)
    elif name == "portal":
        for y in range(6, 44):
            for x in range(8, 40):
                d = ((x - cx) ** 2 + (y - 22) ** 2) ** 0.5
                if 10 < d < 16:
                    p[x, y] = (*base, 255)
                elif d <= 10:
                    p[x, y] = (*accent, 220)
    outline(im)
    save(f"poi_world_{name}.png", im)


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


def telegraph_cone_sprite() -> None:
    im = pix(32, 32)
    p = im.load()
    for y in range(32):
        for x in range(32):
            if y > 8 and y < 28 and abs(x - 16) < (y - 6) * 0.55:
                p[x, y] = (220, 120, 48, 170)
    outline(im)
    save("effect_telegraph_cone.png", im)


def telegraph_beam_sprite() -> None:
    im = pix(32, 32)
    p = im.load()
    for y in range(32):
        for x in range(32):
            if 12 <= x <= 19 and 4 <= y <= 27:
                p[x, y] = (240, 80, 200, 190)
    outline(im)
    save("effect_telegraph_beam.png", im)


def projectile_sprites() -> None:
    specs: list[tuple[str, tuple, tuple]] = [
        ("physical", PAL["steel"], PAL["stone_hi"]),
        ("fire", PAL["red_hi"], PAL["gold"]),
        ("cold", PAL["cyan"], PAL["magic"]),
        ("lightning", PAL["gold"], PAL["white"]),
        ("chaos", PAL["boss"], PAL["red_hi"]),
    ]
    for elem, core, rim in specs:
        im = pix(16, 16)
        p = im.load()
        for y in range(16):
            for x in range(16):
                d = ((x - 8) ** 2 + (y - 8) ** 2) ** 0.5
                if d < 5:
                    p[x, y] = (*core, 255)
                elif d < 6:
                    p[x, y] = (*rim, 255)
        if elem == "fire":
            p[7, 5] = p[8, 5] = (*PAL["white"], 220)
        elif elem == "cold":
            p[8, 8] = (*PAL["white"], 255)
        outline(im)
        save(f"proj_{elem}.png", im)


def ailment_overlay_sprites() -> None:
    overlays: list[tuple[str, tuple, tuple]] = [
        ("ignite", PAL["red_hi"], PAL["gold"]),
        ("chill", PAL["cyan"], PAL["magic"]),
        ("shock", PAL["gold"], PAL["white"]),
        ("poison", PAL["moss"], PAL["shrine"]),
    ]
    for name, a, b in overlays:
        im = pix(32, 32)
        p = im.load()
        for y in range(32):
            for x in range(32):
                if (x + y + (3 if name == "shock" else 0)) % 7 < 3:
                    tone = a if (x + y) % 2 else b
                    p[x, y] = (*tone, 140)
        outline(im)
        save(f"fx_ailment_{name}.png", im)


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


def _circular_icon(inner: tuple, rim: tuple, accent: tuple, sz: int = 32) -> Image.Image:
    im = pix(sz, sz)
    p = im.load()
    cx = cy = sz // 2
    for y in range(sz):
        for x in range(sz):
            d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
            if d < sz * 0.28:
                p[x, y] = (*inner, 255)
            elif d < sz * 0.36:
                p[x, y] = (*rim, 255)
    for y in range(sz // 5, sz // 3):
        for x in range(sz // 4, sz // 2):
            if ((x - sz // 3) ** 2 + (y - sz // 4) ** 2) < 16:
                p[x, y] = (*_shade(inner, 36), 255)
    p[cx, cy] = (*accent, 255)
    outline(im)
    return im


def currency_icons() -> None:
    specs: list[tuple[str, tuple, tuple, tuple]] = [
        ("orb_of_transmutation", PAL["white"], PAL["magic"], PAL["white"]),
        ("orb_of_augmentation", PAL["cyan"], PAL["magic"], PAL["cyan"]),
        ("orb_of_alchemy", PAL["gold"], PAL["rare"], PAL["gold"]),
        ("chaos_orb", PAL["boss"], PAL["shadow"], PAL["red_hi"]),
        ("exalted_orb", PAL["gold"], PAL["sand_hi"], PAL["white"]),
        ("regal_orb", PAL["rare"], PAL["gold"], PAL["rare"]),
        ("vaal_orb", PAL["red"], PAL["red_hi"], PAL["boss"]),
        ("artificers_orb", PAL["steel"], PAL["stone_hi"], PAL["cyan"]),
        ("armourers_scrap", PAL["sand_hi"], PAL["stone"], PAL["steel"]),
        ("blacksmiths_whetstone", PAL["stone_hi"], PAL["sand"], PAL["steel"]),
        ("arcanists_etcher", PAL["magic"], PAL["cyan"], PAL["white"]),
        ("transmutation_shard", PAL["white"], PAL["shadow"], PAL["magic"]),
        ("regal_shard", PAL["rare"], PAL["shadow"], PAL["gold"]),
        ("artificer_shard", PAL["steel"], PAL["shadow"], PAL["cyan"]),
        ("quality_scrap", PAL["sand"], PAL["stone_hi"], PAL["sand_hi"]),
    ]
    for cid, inner, rim, accent in specs:
        save(f"currency_{cid}.png", _circular_icon(inner, rim, accent))


def _gem_color(tags: list) -> tuple:
    t = {str(x).lower() for x in tags}
    if "fire" in t:
        return PAL["red_hi"]
    if "cold" in t or "frost" in t:
        return PAL["cyan"]
    if "lightning" in t or "thunder" in t:
        return PAL["gold"]
    if "chaos" in t or "poison" in t:
        return PAL["boss"]
    if "support" in t:
        return PAL["stone_hi"]
    if "spell" in t:
        return PAL["magic"]
    return PAL["shrine"]


def gem_icon(gem_id: str, tags: list) -> None:
    color = _gem_color(tags)
    im = pix(32, 32)
    p = im.load()
    for y in range(32):
        for x in range(32):
            d = abs(x - 16) + abs(y - 16)
            if d < 14:
                tone = _shade(color, 16 if (x + y) % 3 else -8)
                p[x, y] = (*tone, 255)
    for y in range(8, 24):
        p[16, y] = (*PAL["white"], 200)
    p[15, 9] = p[16, 9] = (*PAL["ink"], 255)
    outline(im)
    save(f"gem_{gem_id}.png", im)


def gem_icons_from_data() -> None:
    path = ROOT / "data" / "gems.json"
    if not path.is_file():
        return
    data = json.loads(path.read_text(encoding="utf-8"))
    for g in data.get("skill_gems", []):
        gem_icon(str(g.get("id", "")), list(g.get("tags", [])))
    for g in data.get("support_gems", []):
        tags = list(g.get("tags", []))
        tags.append("support")
        gem_icon(str(g.get("id", "")), tags)


def inv_icon_for_base(base: dict) -> None:
    bid = str(base.get("id", "item"))
    tags = [str(t).lower() for t in base.get("tags", [])]
    slot = str(base.get("slot", ""))
    color = PAL["steel"]
    if "bow" in tags:
        color = PAL["sand_hi"]
    elif "staff" in tags or "wand" in tags:
        color = PAL["magic"]
    elif "armour" in tags or "body" in slot:
        color = PAL["sand_hi"]
    elif "ring" in slot or "amulet" in slot:
        color = PAL["gold"]
    elif "flask" in slot or "charm" in slot:
        color = PAL["cyan"]
    shape = "weapon"
    if "armour" in tags:
        shape = "armor"
    elif "ring" in slot or "amulet" in slot:
        shape = "ring"
    elif "flask" in slot or "charm" in slot:
        shape = "flask"
    cell = _loot_shape(shape, color)
    # rarity frame tint
    p = cell.load()
    for x in range(2, 22):
        p[x, 2] = (*PAL["ui_border"], 255)
        p[x, 21] = (*PAL["ui_border"], 255)
    save(f"inv_{bid}.png", cell)


def inventory_icons_top_bases(limit: int = 40) -> None:
    path = ROOT / "data" / "base_items.json"
    if not path.is_file():
        return
    data = json.loads(path.read_text(encoding="utf-8"))
    for base in data.get("bases", [])[:limit]:
        inv_icon_for_base(base)


def ui_orb_frame(kind: str) -> None:
    im = pix(64, 64)
    p = im.load()
    inner = PAL["red"] if kind == "life" else PAL["magic"]
    for y in range(64):
        for x in range(64):
            d = ((x - 32) ** 2 + (y - 32) ** 2) ** 0.5
            if d < 28:
                p[x, y] = (*_shade(inner, -40), 40)
            elif d < 30:
                p[x, y] = (*PAL["gold"], 255)
            elif d < 31:
                p[x, y] = (*PAL["ink"], 255)
    for y in range(14, 26):
        for x in range(18, 28):
            if ((x - 22) ** 2 + (y - 18) ** 2) < 22:
                p[x, y] = (*_shade(inner, 28), 90)
    outline(im)
    save(f"ui_orb_{kind}.png", im)


def ui_skill_slot_tile() -> None:
    im = pix(40, 40)
    p = im.load()
    for y in range(40):
        for x in range(40):
            p[x, y] = (*PAL["ui_bg"], 255)
    for x in range(40):
        p[x, 0] = p[x, 39] = (*PAL["ui_border_hi"], 255)
    for y in range(40):
        p[0, y] = p[39, y] = (*PAL["ui_border_hi"], 255)
    for y in range(8, 32):
        for x in range(8, 32):
            if ((x - 20) ** 2 + (y - 20) ** 2) < 120:
                p[x, y] = (*PAL["shadow"], 255)
    p[20, 14] = p[21, 14] = (*PAL["gold"], 255)
    save("ui_skill_slot.png", im)


def ui_inv_slot_tile() -> None:
    im = pix(32, 32)
    p = im.load()
    for y in range(32):
        for x in range(32):
            p[x, y] = (*PAL["shadow"], 255)
    for x in range(32):
        p[x, 0] = p[x, 31] = (*PAL["ui_border_hi"], 255)
    for y in range(32):
        p[0, y] = p[31, y] = (*PAL["ui_border_hi"], 255)
    save("ui_inv_slot.png", im)


def bitmap_font_atlas() -> None:
    digits = "0123456789"
    cw, ch = 8, 8
    atlas = pix(cw * len(digits), ch)
    patterns: list[list[tuple[int, int]]] = [
        [(2, 1), (3, 1), (4, 1), (2, 2), (4, 2), (2, 3), (3, 3), (4, 3), (2, 4), (4, 4), (2, 5), (3, 5), (4, 5)],
        [(3, 1), (3, 2), (3, 3), (3, 4), (3, 5)],
        [(2, 1), (3, 1), (4, 1), (4, 2), (2, 3), (3, 3), (4, 3), (2, 4), (2, 5), (3, 5), (4, 5)],
        [(2, 1), (3, 1), (4, 1), (4, 2), (2, 3), (3, 3), (4, 3), (4, 4), (2, 5), (3, 5), (4, 5)],
        [(2, 1), (4, 1), (2, 2), (4, 2), (2, 3), (3, 3), (4, 3), (4, 4), (4, 5)],
        [(2, 1), (3, 1), (4, 1), (2, 2), (2, 3), (3, 3), (4, 3), (4, 4), (2, 5), (3, 5), (4, 5)],
        [(2, 1), (3, 1), (4, 1), (2, 2), (2, 3), (3, 3), (4, 3), (2, 4), (4, 4), (2, 5), (3, 5), (4, 5)],
        [(2, 1), (3, 1), (4, 1), (4, 2), (4, 3), (4, 4), (4, 5)],
        [(2, 1), (3, 1), (4, 1), (2, 2), (4, 2), (2, 3), (3, 3), (4, 3), (2, 4), (4, 4), (2, 5), (3, 5), (4, 5)],
        [(2, 1), (3, 1), (4, 1), (2, 2), (4, 2), (2, 3), (3, 3), (4, 3), (4, 4), (2, 5), (3, 5), (4, 5)],
    ]
    for i, chc in enumerate(digits):
        cell = pix(cw, ch)
        cp = cell.load()
        n = int(chc)
        for x, y in patterns[n]:
            cp[x, y] = (*PAL["loot"], 255)
        atlas.paste(cell, (i * cw, 0))
    save("ui_bitmap_font.png", atlas)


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
    player_sprite_for("warrior", HUMANOID_FRAME)
    for cid in CLASS_THEME:
        player_sprite_for(cid, HUMANOID_FRAME)
        portrait_for(cid)
    map_player_pin()
    enemy_sprite("enemy_melee", PAL["red"], PAL["red_hi"])
    enemy_sprite("enemy_ranged", PAL["magic"], PAL["cyan"])
    enemy_sprite("enemy_caster", PAL["boss"], PAL["magic"])
    enemy_sprite("enemy_beast", PAL["sand"], PAL["red_hi"])
    enemy_sprite("enemy_boss", PAL["boss"], PAL["gold"])
    for bid in ("geonor", "jamanra", "doryani"):
        campaign_boss_sprite(bid)
    for ptag in ("breach", "ritual", "expedition", "delirium", "arbiter"):
        pinnacle_boss_sprite(ptag)
    biome_cohesive_tiles()
    floor_specs = [
        ("tile_floor_desert.png", PAL["sand"], PAL["sand_hi"], "noise"),
        ("tile_floor_ogham.png", (36, 40, 34), PAL["moss"], "noise"),
        ("tile_floor_vaal.png", PAL["stone"], PAL["shadow"], "noise"),
        ("tile_grass.png", PAL["moss"], PAL["shrine"], "noise"),
        ("tile_dirt.png", PAL["sand"], PAL["sand_hi"], "crack"),
        ("tile_stone_floor.png", PAL["stone"], PAL["stone_hi"], "noise"),
        ("tile_path.png", PAL["sand_hi"], PAL["sand"], "noise"),
        ("tile_water.png", PAL["cyan"], PAL["magic"], "noise"),
    ]
    for fname, ca, cb, pat in floor_specs:
        tile(fname, ca, cb, pat, seamless=True)
        autotile_atlas(fname.replace(".png", "_atlas.png"), ca, cb, pat)
    macro_specs = [
        ("tile_floor_ogham_macro.png", (36, 40, 34), PAL["moss"]),
        ("tile_floor_desert_macro.png", PAL["sand"], PAL["sand_hi"]),
        ("tile_floor_vaal_macro.png", PAL["stone"], PAL["shadow"]),
        ("tile_floor_citadel_macro.png", (52, 42, 38), (96, 52, 36)),
    ]
    for fname, ca, cb in macro_specs:
        macro_floor_tile(fname, ca, cb)
    tile("tile_wall.png", PAL["stone"], PAL["stone_hi"], "wall", seamless=False)
    tile("tile_wall_ogham.png", PAL["shadow"], PAL["stone_hi"], "wall", seamless=False)
    tile("tile_wall_desert.png", PAL["sand"], PAL["sand_hi"], "wall", seamless=False)
    tile("tile_wall_vaal.png", PAL["stone"], PAL["shadow"], "wall", seamless=False)
    prop_rock()
    prop_bush()
    prop_tree_dark()
    prop_cactus()
    prop_bones()
    prop_vaal_pillar()
    prop_cart()
    loot_sprite()
    telegraph_sprite()
    telegraph_cone_sprite()
    telegraph_beam_sprite()
    projectile_sprites()
    ailment_overlay_sprites()
    for pname, col_a, col_b in [
        ("waypoint", PAL["cyan"], PAL["white"]),
        ("exit", PAL["cyan"], PAL["magic"]),
        ("shrine", PAL["shrine"], PAL["gold"]),
        ("strongbox", PAL["strongbox"], PAL["gold"]),
        ("vendor", PAL["gold"], PAL["sand_hi"]),
        ("portal", PAL["magic"], PAL["cyan"]),
    ]:
        poi_world_sprite(pname, col_a, col_b)
    poi_sprite("waypoint", PAL["cyan"], "wp")
    poi_sprite("boss", PAL["boss"], "boss")
    poi_sprite("exit", PAL["cyan"], "exit")
    poi_sprite("shrine", PAL["shrine"], "wp")
    poi_sprite("strongbox", PAL["strongbox"], "boss")
    poi_sprite("vendor", PAL["gold"], "exit")
    ui_panel_tile()
    font_atlas_hint()
    currency_icons()
    gem_icons_from_data()
    inventory_icons_top_bases(40)
    ui_orb_frame("life")
    ui_orb_frame("mana")
    ui_skill_slot_tile()
    ui_inv_slot_tile()
    bitmap_font_atlas()
    for zid, biome, fill in ZONE_LAYOUT:
        zone_basemap(zid, biome, fill)
    print("done:", len(list(OUT.glob("*.png"))), "png files")


if __name__ == "__main__":
    main()