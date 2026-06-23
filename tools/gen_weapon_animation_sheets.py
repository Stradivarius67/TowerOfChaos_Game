#!/usr/bin/env python3
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
import math

sys.path.insert(0, str(Path(__file__).resolve().parent))
from clean_sheets import clean_sheet

ROOT = Path(__file__).resolve().parents[1]
SPRITES = ROOT / "assets" / "sprites"
UI = ROOT / "assets" / "ui"

CELL = 256
COLS = 8
ROWS = 8

WEAPONS = {
    "gladius": {
        "color": (245, 238, 205, 255),
        "edge": (120, 125, 130, 255),
        "gold": (218, 162, 68, 255),
        "red": (133, 36, 31, 255),
    },
    "spear": {
        "color": (220, 224, 210, 255),
        "edge": (105, 110, 110, 255),
        "gold": (190, 130, 55, 255),
        "wood": (118, 66, 28, 255),
    },
    "greatsword": {
        "color": (236, 234, 218, 255),
        "edge": (100, 105, 115, 255),
        "gold": (218, 154, 58, 255),
        "red": (126, 38, 34, 255),
    },
    "daggers": {
        "color": (238, 238, 220, 255),
        "edge": (105, 112, 120, 255),
        "gold": (210, 150, 56, 255),
        "red": (132, 42, 38, 255),
    },
}


def line(draw, a, b, fill, width):
    draw.line([a, b], fill=fill, width=width)


def poly(draw, pts, fill, outline=None):
    draw.polygon(pts, fill=fill)
    if outline:
        draw.line(pts + [pts[0]], fill=outline, width=2)


def blade(draw, p0, p1, width, fill, edge, gold=None):
    vx = p1[0] - p0[0]
    vy = p1[1] - p0[1]
    ln = max(1.0, math.hypot(vx, vy))
    nx, ny = -vy / ln, vx / ln
    base = (p0[0] + vx * 0.18, p0[1] + vy * 0.18)
    pts = [
        (base[0] + nx * width, base[1] + ny * width),
        (p1[0], p1[1]),
        (base[0] - nx * width, base[1] - ny * width),
        (p0[0] - nx * width * 0.45, p0[1] - ny * width * 0.45),
        (p0[0] + nx * width * 0.45, p0[1] + ny * width * 0.45),
    ]
    poly(draw, pts, fill, edge)
    inner = [
        (base[0] + nx * width * 0.55, base[1] + ny * width * 0.55),
        (p1[0] - vx * 0.04, p1[1] - vy * 0.04),
        (base[0] - nx * width * 0.55, base[1] - ny * width * 0.55),
        (p0[0] - nx * width * 0.2, p0[1] - ny * width * 0.2),
        (p0[0] + nx * width * 0.2, p0[1] + ny * width * 0.2),
    ]
    poly(draw, inner, fill)
    if gold:
        line(draw, p0, (p1[0] - vx * 0.18, p1[1] - vy * 0.18), gold, 2)


def hilt(draw, center, angle, length, fill, guard):
    dx, dy = math.cos(angle), math.sin(angle)
    nx, ny = -dy, dx
    p0 = (center[0] - dx * length * 0.5, center[1] - dy * length * 0.5)
    p1 = (center[0] + dx * length * 0.5, center[1] + dy * length * 0.5)
    line(draw, p0, p1, fill, 7)
    line(draw, (center[0] - nx * 16, center[1] - ny * 16), (center[0] + nx * 16, center[1] + ny * 16), guard, 6)
    draw.ellipse((p0[0] - 4, p0[1] - 4, p0[0] + 4, p0[1] + 4), fill=guard)


def draw_gladius(draw, anchor, angle=-1.05, scale=1.0):
    w = WEAPONS["gladius"]
    dx, dy = math.cos(angle), math.sin(angle)
    grip = anchor
    tip = (grip[0] + dx * 72 * scale, grip[1] + dy * 72 * scale)
    blade(draw, grip, tip, 9 * scale, w["color"], w["edge"], w["gold"])
    hilt(draw, (grip[0] - dx * 10 * scale, grip[1] - dy * 10 * scale), angle, 24 * scale, w["red"], w["gold"])


def draw_greatsword(draw, anchor, angle=-0.42, scale=1.0):
    w = WEAPONS["greatsword"]
    dx, dy = math.cos(angle), math.sin(angle)
    grip = anchor
    tip = (grip[0] + dx * 120 * scale, grip[1] + dy * 120 * scale)
    blade(draw, grip, tip, 14 * scale, w["color"], w["edge"], w["gold"])
    hilt(draw, (grip[0] - dx * 16 * scale, grip[1] - dy * 16 * scale), angle, 34 * scale, w["red"], w["gold"])


def draw_spear(draw, anchor, angle=-0.18, scale=1.0, reach=1.0):
    w = WEAPONS["spear"]
    dx, dy = math.cos(angle), math.sin(angle)
    butt = (anchor[0] - dx * 82 * scale, anchor[1] - dy * 82 * scale)
    head_base = (anchor[0] + dx * 86 * scale * reach, anchor[1] + dy * 86 * scale * reach)
    tip = (anchor[0] + dx * 126 * scale * reach, anchor[1] + dy * 126 * scale * reach)
    line(draw, butt, head_base, w["wood"], int(7 * scale))
    line(draw, butt, head_base, (173, 114, 49, 255), max(1, int(2 * scale)))
    blade(draw, head_base, tip, 10 * scale, w["color"], w["edge"], w["gold"])
    draw.ellipse((butt[0] - 4, butt[1] - 4, butt[0] + 4, butt[1] + 4), fill=w["gold"])


def draw_daggers(draw, anchor, angle=-0.85, scale=1.0):
    w = WEAPONS["daggers"]
    draw_gladius_like_dagger(draw, (anchor[0] - 8 * scale, anchor[1] + 4 * scale), angle, scale, w)
    draw_gladius_like_dagger(draw, (anchor[0] + 15 * scale, anchor[1] + 2 * scale), angle + 0.58, scale, w)


def draw_gladius_like_dagger(draw, anchor, angle, scale, w):
    dx, dy = math.cos(angle), math.sin(angle)
    tip = (anchor[0] + dx * 48 * scale, anchor[1] + dy * 48 * scale)
    blade(draw, anchor, tip, 6 * scale, w["color"], w["edge"], w["gold"])
    hilt(draw, (anchor[0] - dx * 7 * scale, anchor[1] - dy * 7 * scale), angle, 14 * scale, w["red"], w["gold"])


def draw_one_dagger(draw, anchor, angle, scale):
    draw_gladius_like_dagger(draw, anchor, angle, scale, WEAPONS["daggers"])


def _ease(t):
    return t * t * (3.0 - 2.0 * t)  # smoothstep — плавный разгон/торможение взмаха


def streak(draw, p0, p1, fill, width):
    draw.line([p0, p1], fill=fill, width=width)


def arc_trail(draw, center, radius, a0, a1, fill, width=4, steps=12):
    # дуга-след взмаха; после GaussianBlur мягко светится за клинком
    prev = None
    for i in range(steps + 1):
        a = a0 + (a1 - a0) * i / steps
        pt = (center[0] + math.cos(a) * radius, center[1] + math.sin(a) * radius)
        if prev is not None:
            draw.line([prev, pt], fill=fill, width=width)
        prev = pt


# Анимация атаки под мувсет конкретного оружия (ряд 3, кадры 0..5, лицом вправо).
# Тело героя общее (рисованный арт), поэтому движение «продаёт» само оружие + след.
def draw_attack(draw, weapon, col):
    p = col / 5.0
    if weapon == "gladius":
        # серия-слэш: клинок идёт сверху вниз-вперёд (база уже даёт белую дугу-крест)
        a = -1.3 + _ease(p) * 1.6
        hand = (116 + _ease(p) * 10, 132 + _ease(p) * 5)
        draw_gladius(draw, hand, a, 0.66)
    elif weapon == "spear":
        # выпад: замах назад (0-1) → рывок вперёд с выносом и удлинением (2-4) → возврат (5)
        if col <= 1:
            reach, off = 0.55 + col * 0.12, -12 + col * 4
        elif col <= 4:
            reach, off = 0.96 + (col - 2) * 0.12, 4 + (col - 2) * 12
        else:
            reach, off = 1.05, 24
        hand = (116 + off, 128)
        if col >= 2:  # след выноса древка
            tip_x = hand[0] + 126 * 0.72 * reach
            streak(draw, (hand[0] + 28, 126), (tip_x - 8, 126), (255, 240, 170, 80), 6)
        draw_spear(draw, hand, -0.04, 0.72, reach)
    elif weapon == "greatsword":
        # тяжёлый разруб: из-за головы (0-1) широкой дугой вниз (2-5), клинок крупнее в середине
        a = -1.55 + _ease(p) * 2.15
        scale = 0.70 + 0.08 * math.sin(p * math.pi)
        hand = (110 + _ease(p) * 16, 128)
        arc_trail(draw, hand, 120 * scale * 0.92, -1.55, a, (255, 224, 150, 85), 8)
        draw_greatsword(draw, hand, a, scale)
    elif weapon == "daggers":
        # шквал: кадры чередуют ведущий кинжал — быстрые перекрёстные удары
        if col % 2 == 0:
            draw_one_dagger(draw, (134, 130), -0.16, 0.74)
            draw_one_dagger(draw, (106, 138), -1.08, 0.70)
            streak(draw, (124, 124), (178, 140), (220, 255, 210, 85), 4)
        else:
            draw_one_dagger(draw, (134, 138), -0.04, 0.74)
            draw_one_dagger(draw, (108, 128), -0.92, 0.70)
            streak(draw, (124, 142), (178, 126), (220, 255, 210, 85), 4)


def weapon_pose(row, col, weapon):
    # Coordinates are inside the original 256x256 hero frame, facing right.
    if row == 0:  # idle
        return (104, 142), -1.05, 0.62
    if row == 1:  # run
        return (108, 151), -0.74 + (col % 3 - 1) * 0.12, 0.62
    if row == 2:  # jump
        return (111, 141), -0.96 if col < 3 else -0.48, 0.62
    if row == 3:  # attack
        if weapon == "spear":
            return (122, 126), -0.03, 0.72
        if weapon == "greatsword":
            return (115, 130), -0.22 + col * 0.08, 0.7
        if weapon == "daggers":
            return (111, 134), -0.52 + col * 0.08, 0.72
        return (118, 132), -0.38 + col * 0.06, 0.68
    if row == 4:  # cast
        return (118, 132), -0.12, 0.6
    if row == 5:  # roll
        return (118, 161), -0.08, 0.55
    if row == 6:  # double jump
        return (116, 139), -0.78 + (col % 2) * 0.45, 0.58
    return (124, 142), -0.02, 0.62  # air dash


def draw_weapon(draw, weapon, row, col):
    if row == 3:  # ряд атаки — анимация под мувсет оружия (серия/выпад/разруб/шквал)
        draw_attack(draw, weapon, col)
        return
    anchor, angle, scale = weapon_pose(row, col, weapon)
    if weapon == "gladius":
        # базовый лист уже держит гладиус; добавляем его в кадрах каста/рывка
        if row in (4, 7):
            draw_gladius(draw, anchor, angle, scale)
    elif weapon == "spear":
        draw_spear(draw, anchor, angle, scale)
    elif weapon == "greatsword":
        draw_greatsword(draw, anchor, angle, scale)
    elif weapon == "daggers":
        draw_daggers(draw, anchor, angle, scale)


def make_hero_weapon_sheets():
    base = Image.open(SPRITES / "hero-spritesheet.png").convert("RGBA")
    for weapon in WEAPONS.keys():
        out = base.copy()
        for row in range(ROWS):
            for col in range(COLS):
                overlay = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
                d = ImageDraw.Draw(overlay)
                draw_weapon(d, weapon, row, col)
                # Soft glow for readability around metal, then crisp weapon on top.
                glow = overlay.filter(ImageFilter.GaussianBlur(1.1))
                glow_px = glow.load()
                for y in range(CELL):
                    for x in range(CELL):
                        r, g, b, a = glow_px[x, y]
                        if a:
                            glow_px[x, y] = (255, 230, 155, int(a * 0.18))
                frame = out.crop((col * CELL, row * CELL, (col + 1) * CELL, (row + 1) * CELL))
                frame.alpha_composite(glow)
                frame.alpha_composite(overlay)
                out.alpha_composite(frame, (col * CELL, row * CELL))
        path = SPRITES / f"hero-{weapon}-spritesheet.png"
        out.save(path)
        # Обязательная очистка: базовый лист героя рисует тело во всю высоту
        # ячейки, и его ступни свисают в ВЕРХ ряда снизу. Без этого шага в игре
        # при беге/прыжке над головой модельки видны оторванные ноги.
        clean_sheet(str(path), COLS, ROWS)
        print("wrote", path)


def normalize_weapon_icons(src_path):
    src = Image.open(src_path).convert("RGBA")
    out = Image.new("RGBA", (CELL * 4, CELL), (0, 0, 0, 0))
    for i in range(4):
        x0 = round(i * src.width / 4)
        x1 = round((i + 1) * src.width / 4)
        slot = src.crop((x0, 0, x1, src.height))
        box = slot.getchannel("A").getbbox()
        if not box:
            continue
        item = slot.crop(box)
        max_w = CELL - 34
        max_h = CELL - 34
        s = min(max_w / item.width, max_h / item.height)
        nw, nh = max(1, int(item.width * s)), max(1, int(item.height * s))
        item = item.resize((nw, nh), Image.Resampling.LANCZOS)
        out.alpha_composite(item, (i * CELL + (CELL - nw) // 2, (CELL - nh) // 2))
    out.save(UI / "weapon-icons.png")
    print("wrote", UI / "weapon-icons.png")


def main():
    make_hero_weapon_sheets()
    # Approved GPT masters replace only the attack row after the deterministic
    # base/weapon pass, so rerunning this generator cannot erase final art.
    gpt_source = ROOT / "assets" / "source" / "gpt-art-pass"
    if gpt_source.exists():
        from apply_gpt_art_pass import apply_weapon_attacks
        apply_weapon_attacks()
    src = Path("/private/tmp/weapon-icons-alpha.png")
    if src.exists():
        normalize_weapon_icons(src)


if __name__ == "__main__":
    main()
