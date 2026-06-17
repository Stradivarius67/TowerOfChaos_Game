#!/usr/bin/env python3
"""Generate the added production sprite sheets for the Godot build.

The script preserves shipped cells and appends purpose-built rows for the
new enemies, Gorgon boss, and expanded hero ability animations.
"""

from pathlib import Path
from math import sin, cos, pi
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance


ROOT = Path(__file__).resolve().parents[1]
REPO = ROOT.parent
SPRITES = ROOT / "assets" / "sprites"
SOURCE = ROOT / "assets" / "source"
BASE_SPRITES = REPO / "web-legacy" / "assets" / "generated" / "dark-roman-pack" / "transparent"
GENERATED_REFERENCE = SOURCE / "generated-sprite-reference.png"
GENERATED_REFERENCE_ALPHA = SOURCE / "generated-sprite-reference-alpha.png"
BACKLOG_REFERENCE = SOURCE / "backlog-enemies-levels-reference.png"
BACKLOG_REFERENCE_ALPHA = SOURCE / "backlog-enemies-levels-reference-alpha.png"
CELL = 256
GORGON_CELL = 280


OUTLINE = (18, 13, 20, 255)
SHADOW = (0, 0, 0, 72)
STEEL = (164, 171, 190, 255)
STEEL_DARK = (82, 88, 111, 255)
GOLD = (207, 157, 64, 255)
CAPE = (116, 28, 42, 255)
CAPE_DARK = (62, 19, 28, 255)
SKIN = (220, 169, 122, 255)
MAGIC = (93, 210, 255, 220)
MAGIC_CORE = (218, 248, 255, 240)
BONE = (213, 205, 171, 255)
BONE_DARK = (130, 118, 91, 255)
BRONZE = (171, 119, 56, 255)
VENOM = (95, 220, 84, 235)


def load_rgba(path: Path) -> Image.Image:
    return Image.open(path).convert("RGBA")


def paste_existing_cells(src_path: Path, dst: Image.Image, old_cols: int, old_rows: int) -> None:
    src = load_rgba(src_path)
    old_w = src.width // old_cols
    old_h = src.height // old_rows
    for row in range(old_rows):
        for col in range(old_cols):
            cell = src.crop((col * old_w, row * old_h, (col + 1) * old_w, (row + 1) * old_h))
            cell = cell.resize((CELL, CELL), Image.Resampling.NEAREST)
            dst.alpha_composite(cell, (col * CELL, row * CELL))


def source_cell(src: Image.Image, col: int, row: int, cols: int, rows: int) -> Image.Image:
    cw = src.width // cols
    ch = src.height // rows
    return src.crop((col * cw, row * ch, (col + 1) * cw, (row + 1) * ch)).resize(
        (CELL, CELL), Image.Resampling.LANCZOS
    )


def source_cell_sized(src: Image.Image, col: int, row: int, cols: int, rows: int, size: int) -> Image.Image:
    cw = src.width // cols
    ch = src.height // rows
    return src.crop((col * cw, row * ch, (col + 1) * cw, (row + 1) * ch)).resize(
        (size, size), Image.Resampling.LANCZOS
    )


def crop_content(img: Image.Image, pad: int = 0) -> Image.Image:
    bbox = img.getbbox()
    if not bbox:
        return img.copy()
    x0, y0, x1, y1 = bbox
    return img.crop((max(0, x0 - pad), max(0, y0 - pad), min(img.width, x1 + pad), min(img.height, y1 + pad)))


def fit_content(img: Image.Image, target_h: int, target_w=None) -> Image.Image:
    sprite = crop_content(img, 2)
    scale = target_h / max(1, sprite.height)
    if target_w is not None:
        scale = min(scale, target_w / max(1, sprite.width))
    return sprite.resize((max(1, int(sprite.width * scale)), max(1, int(sprite.height * scale))), Image.Resampling.LANCZOS)


def paste_bottom_center(dst: Image.Image, sprite: Image.Image, cx: int, ground: int) -> None:
    dst.alpha_composite(sprite, (int(cx - sprite.width / 2), int(ground - sprite.height)))


def set_cell(dst: Image.Image, cell: Image.Image, col: int, row: int, size: int = CELL) -> None:
    x = col * size
    y = row * size
    dst.paste((0, 0, 0, 0), (x, y, x + size, y + size))
    dst.alpha_composite(cell, (x, y))


def paste_fitted(dst: Image.Image, sprite: Image.Image, cx: int, ground: int, target_h: int, target_w=None) -> None:
    fitted = fit_content(sprite, target_h, target_w)
    paste_bottom_center(dst, fitted, cx, ground)


def soft_tint(img: Image.Image, color, strength: float) -> Image.Image:
    out = img.copy()
    tint = Image.new("RGBA", img.size, color)
    tint.putalpha(img.getchannel("A").point(lambda v: int(v * strength)))
    out.alpha_composite(tint)
    return out


def painterly_orb(diameter: int, inner, mid, outer) -> Image.Image:
    img = Image.new("RGBA", (diameter, diameter), (0, 0, 0, 0))
    px = img.load()
    c = diameter / 2.0
    for y in range(diameter):
        for x in range(diameter):
            dx = (x + 0.5 - c) / c
            dy = (y + 0.5 - c) / c
            d = (dx * dx + dy * dy) ** 0.5
            if d > 1:
                continue
            noise = (sin(x * 0.31) + cos(y * 0.23) + sin((x + y) * 0.17)) * 0.035
            t = min(1.0, max(0.0, d + noise))
            if t < 0.45:
                k = t / 0.45
                col = tuple(int(inner[i] * (1 - k) + mid[i] * k) for i in range(4))
            else:
                k = (t - 0.45) / 0.55
                col = tuple(int(mid[i] * (1 - k) + outer[i] * k) for i in range(4))
            px[x, y] = col
    glow_img = Image.new("RGBA", (diameter + 24, diameter + 24), (0, 0, 0, 0))
    glow_img.alpha_composite(img.filter(ImageFilter.GaussianBlur(5)), (12, 12))
    glow_img.alpha_composite(img, (12, 12))
    return glow_img


def aa_layer(size: int, scale: int = 3) -> tuple[Image.Image, ImageDraw.ImageDraw, int]:
    layer = Image.new("RGBA", (size * scale, size * scale), (0, 0, 0, 0))
    return layer, ImageDraw.Draw(layer, "RGBA"), scale


def aa_line(dst: Image.Image, points, color, width: int, glow_color=None, glow_width: int = 0) -> None:
    layer, draw, scale = aa_layer(dst.width, 3)
    pts = [(int(x * scale), int(y * scale)) for x, y in points]
    if glow_color:
        draw.line(pts, fill=glow_color, width=(width + glow_width) * scale, joint="curve")
        layer = layer.filter(ImageFilter.GaussianBlur(max(1, glow_width)))
        draw = ImageDraw.Draw(layer, "RGBA")
    draw.line(pts, fill=(15, 10, 18, min(255, color[3] if len(color) > 3 else 255)), width=(width + 2) * scale, joint="curve")
    draw.line(pts, fill=color, width=width * scale, joint="curve")
    layer = layer.resize(dst.size, Image.Resampling.LANCZOS)
    dst.alpha_composite(layer)


def chroma_to_alpha(img: Image.Image) -> Image.Image:
    out = img.convert("RGBA")
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if r > 210 and b > 195 and g < 110:
                px[x, y] = (r, g, b, 0)
            elif a > 0 and r > 150 and b > 140 and g < 120:
                # Despill the magenta antialiasing fringe without eating dark art.
                px[x, y] = (max(0, r - 45), g, max(0, b - 45), a)
    return out


def connected_sprites(img: Image.Image) -> list:
    w, h = img.size
    alpha = img.getchannel("A")
    mask = bytearray(w * h)
    apx = alpha.load()
    for y in range(h):
        for x in range(w):
            if apx[x, y] > 18:
                mask[y * w + x] = 1
    seen = bytearray(w * h)
    sprites = []
    for y in range(h):
        for x in range(w):
            idx = y * w + x
            if not mask[idx] or seen[idx]:
                continue
            stack = [(x, y)]
            seen[idx] = 1
            xs = []
            ys = []
            n = 0
            while stack:
                ax, ay = stack.pop()
                xs.append(ax)
                ys.append(ay)
                n += 1
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    bx, by = ax + dx, ay + dy
                    if 0 <= bx < w and 0 <= by < h:
                        bi = by * w + bx
                        if mask[bi] and not seen[bi]:
                            seen[bi] = 1
                            stack.append((bx, by))
            if n < 900:
                continue
            x0, y0, x1, y1 = min(xs), min(ys), max(xs) + 1, max(ys) + 1
            sprites.append({
                "bbox": (x0, y0, x1, y1),
                "area": n,
                "img": img.crop((max(0, x0 - 4), max(0, y0 - 4), min(w, x1 + 4), min(h, y1 + 4))),
            })
    return sprites


def reference_sets() -> dict:
    ref_path = GENERATED_REFERENCE_ALPHA if GENERATED_REFERENCE_ALPHA.exists() else GENERATED_REFERENCE
    if not ref_path.exists():
        return {}
    ref = load_rgba(ref_path)
    if ref_path == GENERATED_REFERENCE:
        ref = chroma_to_alpha(ref)
    comps = connected_sprites(ref)

    def band_components(y0, y1, min_area=1800):
        row = [c for c in comps if y0 <= c["bbox"][1] and c["bbox"][3] <= y1 and c["area"] >= min_area]
        return sorted(row, key=lambda c: c["bbox"][0])

    def by_band(y0, y1, min_area=1800):
        return [c["img"] for c in band_components(y0, y1, min_area)]

    gorgon = by_band(0, 238, 7000)
    archer = by_band(238, 405, 3500)
    bomber = by_band(400, 520, 3200)
    roll = by_band(640, 738, 2500)
    double_jump = by_band(738, 880, 2500)
    air_dash = by_band(895, 992, 3500)
    magic = [c["img"] for c in band_components(520, 640, 1200) if c["bbox"][0] > 120]

    def pad_frames(frames, count):
        if not frames:
            return []
        out = list(frames)
        bounce = list(reversed(frames))
        while len(out) < count:
            out.extend(bounce if len(out) % 2 else frames)
        return out[:count]

    return {
        "gorgon": gorgon[:7],
        "archer": archer[:6],
        "bomber": bomber[:6],
        "roll": pad_frames(roll, 8),
        "double_jump": pad_frames(double_jump, 8),
        "air_dash": pad_frames(air_dash, 8),
        "magic_bolt": pad_frames(magic, 6),
    }


def backlog_enemy_sets() -> dict:
    ref_path = BACKLOG_REFERENCE_ALPHA if BACKLOG_REFERENCE_ALPHA.exists() else BACKLOG_REFERENCE
    if not ref_path.exists():
        return {}
    ref = load_rgba(ref_path)
    if ref_path == BACKLOG_REFERENCE:
        ref = chroma_to_alpha(ref)
    comps = connected_sprites(ref)

    def by_band(y0, y1, min_area=2600):
        row = [
            c for c in comps
            if y0 <= c["bbox"][1] and c["bbox"][3] <= y1 and c["area"] >= min_area
        ]
        return [c["img"] for c in sorted(row, key=lambda c: c["bbox"][0])]

    def pad_frames(frames, count):
        if not frames:
            return []
        out = list(frames)
        while len(out) < count:
            out.extend(list(reversed(frames)))
        return out[:count]

    return {
        "guard": pad_frames(by_band(0, 180), 6),
        "harpy": pad_frames(by_band(170, 335), 6),
        "wraith": pad_frames(by_band(320, 500), 6),
        "lamia": pad_frames(by_band(485, 665), 6),
        "sentinel": pad_frames(by_band(640, 795), 6),
    }


def alpha_scaled(img: Image.Image, factor: float) -> Image.Image:
    out = img.copy()
    r, g, b, a = out.split()
    out.putalpha(a.point(lambda v: int(v * factor)))
    return out


def color_wash(img: Image.Image, color, strength: float) -> Image.Image:
    wash = Image.new("RGBA", img.size, color)
    wash.putalpha(img.getchannel("A").point(lambda v: int(v * strength)))
    out = img.copy()
    out.alpha_composite(wash)
    return out


def paste_centered(dst: Image.Image, sprite: Image.Image, cx: int, cy: int) -> None:
    dst.alpha_composite(sprite, (int(cx - sprite.width / 2), int(cy - sprite.height / 2)))


def glow(draw: ImageDraw.ImageDraw, x: float, y: float, r: float, color=MAGIC) -> None:
    for i, alpha in enumerate((42, 74, 115, 180)):
        rr = r * (1.8 - i * 0.32)
        c = (color[0], color[1], color[2], alpha)
        draw.ellipse((x - rr, y - rr, x + rr, y + rr), fill=c)


def shadow(draw: ImageDraw.ImageDraw, cx: float, y: float, w: float = 78, h: float = 14) -> None:
    draw.ellipse((cx - w / 2, y - h / 2, cx + w / 2, y + h / 2), fill=SHADOW)


def line(draw: ImageDraw.ImageDraw, points, fill, width=5) -> None:
    draw.line(points, fill=OUTLINE, width=width + 4, joint="curve")
    draw.line(points, fill=fill, width=width, joint="curve")


def poly(draw: ImageDraw.ImageDraw, points, fill, outline=OUTLINE) -> None:
    draw.polygon(points, fill=fill)
    if outline:
        draw.line(points + [points[0]], fill=outline, width=4, joint="curve")


def ellipse(draw: ImageDraw.ImageDraw, box, fill, outline=OUTLINE, width=4) -> None:
    draw.ellipse(box, fill=fill, outline=outline, width=width)


def rect(draw: ImageDraw.ImageDraw, box, fill, outline=OUTLINE, width=4) -> None:
    draw.rounded_rectangle(box, radius=6, fill=fill, outline=outline, width=width)


def draw_maximus(draw: ImageDraw.ImageDraw, frame: int, anim: str) -> None:
    cx = 118
    ground = 224
    bob = int(sin(frame * pi / 4) * 4)
    lean = 0
    crouch = 0
    arm_up = 0
    tuck = 0

    if anim == "cast":
        lean = min(frame, 4) * 2
        arm_up = min(frame, 5) * 7
    elif anim == "roll":
        crouch = 28 + int(sin(frame / 7 * pi) * 8)
        tuck = 1
    elif anim == "double_jump":
        ground = 212 - int(sin(frame / 7 * pi) * 22)
        bob = -12 + int(sin(frame * pi / 3) * 4)
        arm_up = 16
    elif anim == "air_dash":
        lean = 24
        ground = 210
        bob = -6

    if anim == "roll":
        shadow(draw, cx + 8, ground + 2, 86, 12)
        phase = frame / 8 * pi * 2
        ellipse(draw, (cx - 28, ground - 66, cx + 58, ground - 6), CAPE_DARK)
        ellipse(draw, (cx - 18, ground - 78, cx + 42, ground - 18), STEEL_DARK)
        line(draw, [(cx - 18, ground - 42), (cx + 4, ground - 66), (cx + 34, ground - 48)], GOLD, 6)
        line(draw, [(cx - 22, ground - 30), (cx + 2, ground - 12), (cx + 44, ground - 25)], STEEL, 6)
        line(draw, [(cx - 6, ground - 70), (cx + 18 + cos(phase) * 18, ground - 48 + sin(phase) * 18)], MAGIC, 4)
        ellipse(draw, (cx + 28, ground - 62, cx + 54, ground - 38), SKIN)
        return

    if anim == "air_dash":
        shadow(draw, cx + 24, ground + 6, 90, 11)
        for i in range(4):
            a = 92 - i * 18
            draw.rectangle((16 + i * 16, ground - 84 + i * 10, 96 + i * 20, ground - 78 + i * 10),
                           fill=(74, 205, 255, a))
            draw.rectangle((10 + i * 22, ground - 52 + i * 5, 72 + i * 18, ground - 47 + i * 5),
                           fill=(210, 246, 255, a))

    if anim == "double_jump":
        shadow(draw, cx, 226, 76, 10)
        for i in range(3):
            y = 212 + i * 9
            draw.arc((cx - 44 - i * 7, y - 16, cx + 42 + i * 7, y + 18), 200, 340,
                     fill=(113, 220, 255, 130 - i * 28), width=5)
        for side in (-1, 1):
            wing = [(cx - 10, ground - 106 + bob),
                    (cx - 48 * side, ground - 136 + bob),
                    (cx - 36 * side, ground - 98 + bob)]
            poly(draw, wing, (146, 224, 255, 116), outline=(78, 180, 230, 150))

    if anim == "cast":
        orb_x = cx + 62 + frame * 2
        orb_y = ground - 92 - min(frame, 4) * 4
        glow(draw, orb_x, orb_y, 12 + frame * 2)
        if frame >= 4:
            for i in range(4):
                line(draw, [(orb_x + 8 + i * 16, orb_y + sin(i + frame) * 7),
                            (orb_x + 24 + i * 16, orb_y + sin(i + frame + 1) * 8)],
                     (124, 226, 255, 180), 3)

    shadow(draw, cx + lean * 0.35, ground + 2, 70, 12)
    hip_y = ground - 58 - crouch * 0.45 + bob
    chest_y = ground - 112 - crouch * 0.5 + bob
    head_y = ground - 149 - crouch * 0.45 + bob

    cape = [(cx - 24, chest_y + 4), (cx - 76, hip_y - 6), (cx - 60, ground - 18), (cx - 10, hip_y + 12)]
    if anim == "air_dash":
        cape = [(cx - 20, chest_y + 4), (cx - 96, hip_y - 16), (cx - 84, hip_y + 22), (cx - 8, hip_y + 18)]
    poly(draw, cape, CAPE)

    line(draw, [(cx - 10, hip_y), (cx - 34, ground - 18), (cx - 14, ground - 8)], STEEL, 8)
    line(draw, [(cx + 14, hip_y), (cx + 30, ground - 18), (cx + 52, ground - 9)], STEEL, 8)
    rect(draw, (cx - 22 + lean, chest_y, cx + 24 + lean, hip_y + 18), STEEL)
    rect(draw, (cx - 15 + lean, chest_y + 6, cx + 28 + lean, hip_y + 8), STEEL_DARK, width=3)
    rect(draw, (cx - 26 + lean, chest_y + 30, cx + 28 + lean, chest_y + 39), GOLD, width=3)

    arm_start = (cx + 16 + lean, chest_y + 24)
    arm_mid = (cx + 42 + lean, chest_y + 12 - arm_up)
    arm_end = (cx + 62 + lean, chest_y + 4 - arm_up)
    line(draw, [arm_start, arm_mid, arm_end], SKIN if anim == "cast" else STEEL, 8)
    line(draw, [(cx - 20 + lean, chest_y + 26), (cx - 44 + lean, chest_y + 44), (cx - 34 + lean, hip_y + 12)],
         STEEL, 7)

    ellipse(draw, (cx - 18 + lean, head_y, cx + 22 + lean, head_y + 34), SKIN)
    rect(draw, (cx - 22 + lean, head_y - 8, cx + 26 + lean, head_y + 14), STEEL_DARK, width=4)
    poly(draw, [(cx + 12 + lean, head_y - 10), (cx + 42 + lean, head_y - 20),
                (cx + 26 + lean, head_y + 2)], GOLD)
    draw.rectangle((cx + 10 + lean, head_y + 15, cx + 18 + lean, head_y + 20), fill=OUTLINE)


def draw_skeleton_archer(draw: ImageDraw.ImageDraw, frame: int) -> None:
    cx = 122
    ground = 226
    if frame == 5:
        shadow(draw, cx, ground, 82, 12)
        line(draw, [(cx - 48, ground - 15), (cx - 5, ground - 28), (cx + 44, ground - 14)], BONE, 8)
        ellipse(draw, (cx - 30, ground - 55, cx + 6, ground - 22), BONE)
        line(draw, [(cx + 8, ground - 36), (cx + 34, ground - 52)], BRONZE, 6)
        return
    step = [-6, 3, 8, 0, -2][frame]
    attacking = frame in (3, 4)
    shadow(draw, cx, ground, 68, 10)
    line(draw, [(cx - 10, ground - 78), (cx - 18 + step, ground - 10)], BONE, 7)
    line(draw, [(cx + 10, ground - 78), (cx + 25 - step, ground - 10)], BONE, 7)
    line(draw, [(cx, ground - 132), (cx, ground - 72)], BONE, 8)
    for i in range(4):
        line(draw, [(cx - 24, ground - 120 + i * 9), (cx + 22, ground - 119 + i * 9)], BONE, 4)
    poly(draw, [(cx - 30, ground - 136), (cx + 6, ground - 158), (cx + 44, ground - 134),
                (cx + 20, ground - 106), (cx - 22, ground - 110)], (45, 70, 92, 255))
    ellipse(draw, (cx - 16, ground - 176, cx + 28, ground - 132), BONE)
    draw.rectangle((cx + 9, ground - 156, cx + 15, ground - 151), fill=OUTLINE)
    bow_x = cx + (50 if attacking else 38)
    line(draw, [(bow_x, ground - 168), (bow_x + 22, ground - 118), (bow_x - 2, ground - 72)], BRONZE, 5)
    line(draw, [(bow_x, ground - 168), (bow_x - 3, ground - 72)], (230, 226, 190, 230), 2)
    if attacking:
        line(draw, [(cx + 8, ground - 124), (bow_x - 28, ground - 120), (bow_x + 52, ground - 120)],
             (234, 214, 128, 255), 4)
    line(draw, [(cx - 4, ground - 123), (bow_x - 10, ground - 120)], BONE, 7)
    line(draw, [(cx - 12, ground - 119), (cx + 18, ground - 104)], BONE, 7)


def draw_bomber(draw: ImageDraw.ImageDraw, frame: int) -> None:
    cx = 126
    ground = 222
    if frame == 5:
        shadow(draw, cx, ground, 82, 12)
        for i in range(8):
            x = cx - 44 + i * 13
            y = ground - 18 - (i % 3) * 6
            ellipse(draw, (x, y, x + 20, y + 15), (47, 37, 37, 220), outline=OUTLINE, width=2)
        glow(draw, cx + 8, ground - 30, 17, (255, 126, 54, 180))
        return
    fuse = frame in (3, 4)
    bob = int(sin(frame / 5 * pi * 2) * 7)
    shadow(draw, cx, ground + 4, 78, 13)
    for side in (-1, 1):
        poly(draw, [(cx - 22 * side, ground - 102 + bob),
                    (cx - 62 * side, ground - 134 + bob),
                    (cx - 44 * side, ground - 82 + bob)],
             (100, 35, 35, 235))
    ellipse(draw, (cx - 36, ground - 128 + bob, cx + 36, ground - 54 + bob), (112, 42, 44, 255))
    ellipse(draw, (cx - 22, ground - 164 + bob, cx + 26, ground - 118 + bob), (152, 55, 50, 255))
    poly(draw, [(cx - 18, ground - 159 + bob), (cx - 34, ground - 184 + bob), (cx - 4, ground - 168 + bob)], BRONZE)
    poly(draw, [(cx + 12, ground - 160 + bob), (cx + 32, ground - 184 + bob), (cx + 26, ground - 150 + bob)], BRONZE)
    draw.rectangle((cx + 8, ground - 145 + bob, cx + 15, ground - 140 + bob), fill=OUTLINE)
    line(draw, [(cx - 18, ground - 72 + bob), (cx - 34, ground - 22), (cx - 16, ground - 13)], (84, 39, 39, 255), 8)
    line(draw, [(cx + 18, ground - 72 + bob), (cx + 36, ground - 23), (cx + 54, ground - 14)], (84, 39, 39, 255), 8)
    bomb_x = cx + 56
    bomb_y = ground - 88 + bob
    ellipse(draw, (bomb_x - 22, bomb_y - 22, bomb_x + 22, bomb_y + 22), (38, 37, 43, 255))
    line(draw, [(cx + 26, ground - 103 + bob), (bomb_x - 6, bomb_y - 14)], (118, 47, 40, 255), 8)
    line(draw, [(bomb_x + 3, bomb_y - 21), (bomb_x + 18, bomb_y - 37)], (210, 154, 77, 255), 4)
    if fuse:
        glow(draw, bomb_x + 22, bomb_y - 40, 11, (255, 118, 44, 210))


def draw_gorgon(draw: ImageDraw.ImageDraw, frame: int, action: bool) -> None:
    cx = GORGON_CELL // 2
    ground = 254
    sway = sin(frame / 4 * pi * 2) * 8
    shadow(draw, cx + 4, ground + 4, 132, 16)
    tail = [
        (cx - 76, ground - 24),
        (cx - 35, ground - 64),
        (cx + 38, ground - 55),
        (cx + 68, ground - 90),
        (cx + 26, ground - 122),
        (cx - 8 + sway, ground - 104),
    ]
    line(draw, tail, (72, 132, 58, 255), 24)
    line(draw, [(cx - 84, ground - 20), (cx - 122, ground - 10), (cx - 80, ground - 3)], VENOM, 10)
    rect(draw, (cx - 31 + sway, ground - 174, cx + 31 + sway, ground - 100), (115, 75, 48, 255))
    rect(draw, (cx - 36 + sway, ground - 147, cx + 36 + sway, ground - 132), BRONZE)
    ellipse(draw, (cx - 24 + sway, ground - 220, cx + 28 + sway, ground - 168), SKIN)
    rect(draw, (cx - 30 + sway, ground - 220, cx + 34 + sway, ground - 198), (34, 96, 48, 255))
    eye = (VENOM if action else (235, 218, 112, 255))
    draw.rectangle((cx + 7 + sway, ground - 197, cx + 14 + sway, ground - 191), fill=eye)
    if action:
        glow(draw, cx + 18 + sway, ground - 194, 18, VENOM)
    for i in range(7):
        ang = -1.25 + i * 0.38 + frame * 0.12
        length = 58 if action else 42
        root = (cx + sway + (i - 3) * 7, ground - 214)
        tip = (root[0] + cos(ang) * length, root[1] + sin(ang) * length)
        mid = ((root[0] + tip[0]) / 2 + sin(frame + i) * 10, (root[1] + tip[1]) / 2 - 8)
        line(draw, [root, mid, tip], (42, 128, 51, 255), 7)
        ellipse(draw, (tip[0] - 7, tip[1] - 5, tip[0] + 9, tip[1] + 6), (66, 170, 72, 255), width=2)
    if action:
        line(draw, [(cx - 34 + sway, ground - 144), (cx - 76 + sway, ground - 178)], SKIN, 8)
        line(draw, [(cx + 34 + sway, ground - 144), (cx + 86 + sway, ground - 174)], SKIN, 8)
        for i in range(3):
            draw.rectangle((cx + 44 + i * 22 + sway, ground - 190 + i * 4,
                            cx + 72 + i * 22 + sway, ground - 185 + i * 4),
                           fill=(114, 236, 90, 138 - i * 26))
    else:
        line(draw, [(cx - 34 + sway, ground - 142), (cx - 66 + sway, ground - 124)], SKIN, 8)
        line(draw, [(cx + 33 + sway, ground - 143), (cx + 62 + sway, ground - 122)], SKIN, 8)


def render_hero() -> None:
    refs = reference_sets()
    src_path = BASE_SPRITES / "hero-spritesheet.png"
    src = load_rgba(src_path if src_path.exists() else SPRITES / "hero-spritesheet.png")
    boss_src = load_rgba(BASE_SPRITES / "bosses-spritesheet.png")
    dst = Image.new("RGBA", (CELL * 8, CELL * 8), (0, 0, 0, 0))
    paste_existing_cells(src_path if src_path.exists() else SPRITES / "hero-spritesheet.png", dst, 6, 4)

    # Row 4: magic shot. Uses the shipped sword/cast pose and adds a growing
    # spell core plus release streaks.
    cast_map = [0, 1, 2, 3, 4, 5, 4, 3]
    for frame, src_col in enumerate(cast_map):
        cell = source_cell(src, src_col, 3, 6, 4)
        ox = 156 + frame * 8
        oy = 104 - min(frame, 4) * 4
        orb = painterly_orb(30 + frame * 5, (246, 255, 255, 245), (91, 219, 255, 220), (37, 92, 180, 20))
        paste_centered(cell, orb, ox, oy)
        if frame >= 4:
            for i in range(5):
                aa_line(cell, [(ox + 8 + i * 14, oy + sin(i + frame) * 6),
                               (ox + 28 + i * 14, oy + sin(i + frame + 1) * 7)],
                        (125, 228, 255, 205), 2, (80, 190, 255, 70), 6)
        dst.alpha_composite(cell, (frame * CELL, 4 * CELL))

    # Row 5: roll. The detailed shipped hero is tumbled into a low spinning
    # silhouette with a cape arc, keeping the original palette and rendering.
    roll_map = [0, 1, 2, 3, 4, 5, 4, 2]
    for frame, src_col in enumerate(roll_map):
        cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
        draw = ImageDraw.Draw(cell, "RGBA")
        shadow(draw, 126, 226, 88, 13)
        base = source_cell(src, src_col, 1, 6, 4)
        bbox = base.getbbox()
        if bbox:
            sprite = base.crop(bbox)
            scale = 0.58
            sprite = sprite.resize((int(sprite.width * scale), int(sprite.height * scale)), Image.Resampling.LANCZOS)
            sprite = sprite.rotate(frame * 45, resample=Image.Resampling.BICUBIC, expand=True)
            paste_centered(cell, sprite, 128, 174)
        draw.arc((48, 142, 207, 232), 190 + frame * 16, 345 + frame * 16, fill=(196, 52, 58, 185), width=7)
        draw.arc((58, 151, 198, 222), 200 + frame * 16, 333 + frame * 16, fill=(232, 205, 129, 170), width=4)
        dst.alpha_composite(cell, (frame * CELL, 5 * CELL))
    if refs.get("roll"):
        for frame, sprite in enumerate(refs["roll"][:8]):
            cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
            paste_fitted(cell, sprite, 128, 238, 118, 222)
            set_cell(dst, cell, frame, 5)

    # Row 6: double jump. Starts from the shipped jump frames and adds the
    # unlocked wing/burst read without changing jump physics.
    jump_map = [0, 1, 2, 1, 0, 3, 4, 3]
    for frame, src_col in enumerate(jump_map):
        cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
        aura = source_cell_sized(boss_src, 2, 3, 4, 5, CELL)
        aura = crop_content(aura, 0).resize((150, 150), Image.Resampling.LANCZOS)
        aura = alpha_scaled(soft_tint(aura, (62, 228, 255, 255), 0.18), 0.42)
        paste_centered(cell, aura, 126, 145 - (frame % 3) * 4)
        cell.alpha_composite(source_cell(src, src_col, 2, 6, 4))
        draw = ImageDraw.Draw(cell, "RGBA")
        for side in (-1, 1):
            for k in range(3):
                aa_line(cell,
                        [(124, 118 + k * 5),
                         (124 - side * (28 + k * 12), 84 + frame % 2 * 4),
                         (126 - side * (46 + k * 9), 126 + k * 4)],
                        (132, 232, 255, 120 - k * 18), 2, (70, 185, 255, 55), 7)
        for i in range(3):
            draw.arc((72 - i * 8, 205 + i * 8, 181 + i * 8, 239 + i * 8), 200, 340,
                     fill=(114, 231, 255, 142 - i * 32), width=5)
        dst.alpha_composite(cell, (frame * CELL, 6 * CELL))
    if refs.get("double_jump"):
        for frame, sprite in enumerate(refs["double_jump"][:8]):
            cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
            paste_fitted(cell, sprite, 128, 238, 178, 230)
            set_cell(dst, cell, frame, 6)

    # Row 7: air dash. Uses existing run/attack silhouettes with translucent
    # afterimages and a blue speed trail.
    dash_map = [0, 1, 2, 3, 4, 5, 4, 3]
    for frame, src_col in enumerate(dash_map):
        cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
        base = source_cell(src, src_col, 1 if frame < 4 else 3, 6, 4)
        for i, alpha in enumerate((0.18, 0.28, 0.42)):
            cell.alpha_composite(alpha_scaled(base, alpha), (-28 - i * 23, -2 + i * 2))
        cell.alpha_composite(base, (0, 0))
        for i in range(4):
            y = 134 + i * 10 + sin(frame + i) * 3
            aa_line(cell, [(10 + i * 6, y), (42 + i * 14, y + 3), (92 + i * 11, y - 1)],
                    (128, 231, 255, 120 - i * 18), 3, (60, 180, 255, 55), 7)
        dst.alpha_composite(cell, (frame * CELL, 7 * CELL))
    if refs.get("air_dash"):
        for frame, sprite in enumerate(refs["air_dash"][:8]):
            cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
            paste_fitted(cell, sprite, 128, 238, 138, 238)
            set_cell(dst, cell, frame, 7)
    dst.save(SPRITES / "hero-spritesheet.png")


def render_enemies() -> None:
    refs = reference_sets()
    backlog_refs = backlog_enemy_sets()
    src_path = BASE_SPRITES / "enemies-spritesheet.png"
    src = load_rgba(src_path if src_path.exists() else SPRITES / "enemies-spritesheet.png")
    dst = Image.new("RGBA", (CELL * 6, CELL * 10), (0, 0, 0, 0))
    paste_existing_cells(src_path if src_path.exists() else SPRITES / "enemies-spritesheet.png", dst, 6, 3)
    for frame in range(6):
        archer = color_wash(source_cell(src, frame, 0, 6, 3), (90, 145, 210, 255), 0.2)
        bow_x = 176 if frame in (3, 4) else 164
        aa_line(archer, [(bow_x, 52), (bow_x + 24, 110), (bow_x - 2, 176)],
                (214, 157, 79, 245), 4, (226, 177, 91, 45), 4)
        aa_line(archer, [(bow_x, 52), (bow_x - 4, 176)], (235, 230, 188, 210), 1)
        if frame in (3, 4):
            aa_line(archer, [(112, 120), (bow_x - 26, 118), (224, 118)],
                    (242, 221, 132, 255), 3, (255, 232, 150, 54), 5)
        quiver = painterly_orb(34, (92, 123, 145, 230), (43, 62, 86, 220), (12, 18, 26, 0))
        quiver = quiver.resize((42, 24), Image.Resampling.LANCZOS).rotate(-8, resample=Image.Resampling.BICUBIC, expand=True)
        archer.alpha_composite(quiver, (84, 75))
        dst.alpha_composite(archer, (frame * CELL, 3 * CELL))

        bomber = color_wash(source_cell(src, frame, 1, 6, 3), (255, 112, 58, 255), 0.18)
        bomb_x = 177 if frame < 3 else 184
        bomb_y = 145
        bomb = painterly_orb(58, (92, 86, 92, 255), (35, 34, 42, 255), (5, 3, 8, 0))
        paste_centered(bomber, bomb, bomb_x, bomb_y)
        aa_line(bomber, [(bomb_x + 6, bomb_y - 23), (bomb_x + 24, bomb_y - 44)],
                (209, 151, 75, 245), 3, (255, 159, 54, 55), 5)
        if frame in (3, 4):
            spark = painterly_orb(34, (255, 237, 178, 245), (255, 118, 44, 220), (80, 12, 0, 0))
            paste_centered(bomber, spark, bomb_x + 28, bomb_y - 48)
        if frame == 5:
            bomber = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
            draw = ImageDraw.Draw(bomber, "RGBA")
            shadow(draw, 128, 224, 96, 13)
            for i in range(7):
                x = 76 + i * 15
                y = 202 - (i % 3) * 7
                rubble = painterly_orb(24, (92, 72, 64, 220), (38, 30, 30, 210), (0, 0, 0, 0))
                bomber.alpha_composite(rubble.resize((22, 16), Image.Resampling.LANCZOS), (x, y))
            blast = painterly_orb(70, (255, 226, 165, 210), (255, 122, 45, 180), (74, 12, 0, 0))
            paste_centered(bomber, blast, 152, 190)
        dst.alpha_composite(bomber, (frame * CELL, 4 * CELL))
    if refs.get("archer"):
        for frame, sprite in enumerate(refs["archer"][:6]):
            cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
            paste_fitted(cell, sprite, 128, 236, 172, 230)
            set_cell(dst, cell, frame, 3)
    if refs.get("bomber"):
        for frame, sprite in enumerate(refs["bomber"][:6]):
            cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
            paste_fitted(cell, sprite, 128, 232, 132, 230)
            set_cell(dst, cell, frame, 4)
    new_rows = [
        ("guard", 5, 178, 236),
        ("harpy", 6, 144, 238),
        ("wraith", 7, 154, 238),
        ("lamia", 8, 164, 240),
        ("sentinel", 9, 124, 220),
    ]
    for enemy_id, row, height, width in new_rows:
        frames = backlog_refs.get(enemy_id, [])
        for frame, sprite in enumerate(frames[:6]):
            cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
            paste_fitted(cell, sprite, 128, 236, height, width)
            set_cell(dst, cell, frame, row)
    dst.save(SPRITES / "enemies-spritesheet.png")


def render_gorgon() -> None:
    refs = reference_sets()
    if refs.get("gorgon") and len(refs["gorgon"]) >= 4:
        dst = Image.new("RGBA", (GORGON_CELL * 4, GORGON_CELL * 2), (0, 0, 0, 0))
        idle = [refs["gorgon"][0], refs["gorgon"][1], refs["gorgon"][0], refs["gorgon"][1]]
        action = (refs["gorgon"][2:6] if len(refs["gorgon"]) >= 6 else refs["gorgon"][:4])
        for row, frames in ((0, idle), (1, action)):
            for frame, sprite in enumerate(frames[:4]):
                cell = Image.new("RGBA", (GORGON_CELL, GORGON_CELL), (0, 0, 0, 0))
                paste_fitted(cell, sprite, 132 if row == 1 else 140, 266, 244, 232 if row == 1 else 246)
                dst.alpha_composite(cell, (frame * GORGON_CELL, row * GORGON_CELL))
        dst.save(SPRITES / "gorgon-spritesheet.png")
        return

    boss_src = load_rgba(BASE_SPRITES / "bosses-spritesheet.png")
    dst = Image.new("RGBA", (GORGON_CELL * 4, GORGON_CELL * 2), (0, 0, 0, 0))
    idle_frames = [0, 1, 0, 1]
    action_frames = [1, 2, 3, 2]
    for row, action in ((0, False), (1, True)):
        frame_map = action_frames if action else idle_frames
        for frame, boss_col in enumerate(frame_map):
            cell = Image.new("RGBA", (GORGON_CELL, GORGON_CELL), (0, 0, 0, 0))
            draw = ImageDraw.Draw(cell, "RGBA")
            ground = 256
            cx = 142
            sway = sin(frame / 4 * pi * 2) * 7
            shadow(draw, cx + 4, ground + 2, 140, 16)

            # Serpentine lower body: several antialiased layered strokes with
            # highlights and scale marks so it reads painterly, not geometric.
            tail_color = (55, 119, 58, 250)
            tail_hi = (118, 204, 83, 180)
            tail_path = [
                (cx - 74, ground - 6),
                (cx - 38, ground - 46),
                (cx + 42, ground - 42),
                (cx + 74, ground - 78),
                (cx + 30 + sway, ground - 116),
                (cx - 10 + sway, ground - 94),
            ]
            aa_line(cell, tail_path, tail_color, 22, (55, 200, 75, 45), 8)
            aa_line(cell, [(p[0] - 4, p[1] - 5) for p in tail_path], tail_hi, 5)
            aa_line(cell, [(cx - 88, ground - 4), (cx - 128, ground + 3), (cx - 86, ground + 15)],
                    (113, 244, 79, 220), 8, (76, 235, 82, 45), 7)
            for i in range(10):
                sx = cx - 55 + i * 13 + sin(i + frame) * 4
                sy = ground - 33 - abs(sin(i * 0.7)) * 34
                draw.arc((sx - 8, sy - 5, sx + 10, sy + 8), 205, 335, fill=(161, 218, 98, 95), width=2)

            body = source_cell_sized(boss_src, boss_col, 3, 4, 5, GORGON_CELL)
            body = fit_content(body, 172 if not action else 182, 130)
            body = soft_tint(body, (78, 178, 76, 255), 0.24)
            body = ImageEnhance.Contrast(body).enhance(1.06)
            paste_bottom_center(cell, body, int(cx + sway * 0.35), ground - 28)

            # Snake hair crown. The heads are small textured orbs, the bodies
            # are curved, glowing strokes with dark ink edges.
            crown_y = 54 if action else 62
            crown_x = cx + 3 + sway
            for i in range(8):
                ang = -1.55 + i * 0.34 + frame * 0.09
                length = 58 if action else 45
                root = (crown_x + (i - 3.5) * 6, crown_y + abs(i - 3.5) * 2)
                mid = (root[0] + cos(ang) * length * 0.55 + sin(frame + i) * 8,
                       root[1] + sin(ang) * length * 0.55 - 8)
                tip = (root[0] + cos(ang) * length, root[1] + sin(ang) * length)
                aa_line(cell, [root, mid, tip], (49, 158, 61, 245), 5, (88, 238, 75, 45), 5)
                head = painterly_orb(20, (152, 234, 104, 245), (56, 153, 64, 230), (5, 24, 6, 0))
                paste_centered(cell, head, int(tip[0]), int(tip[1]))

            if action:
                eye = painterly_orb(46, (250, 255, 190, 245), (111, 245, 74, 215), (18, 72, 12, 0))
                paste_centered(cell, eye, int(cx + 34 + sway), 94)
                for i in range(4):
                    aa_line(cell,
                            [(cx + 40 + i * 18 + sway, 92 + i * 4),
                             (cx + 78 + i * 28 + sway, 94 + sin(frame + i) * 6)],
                            (126, 247, 82, 150 - i * 22), 3, (97, 242, 67, 45), 7)
            dst.alpha_composite(cell, (frame * GORGON_CELL, row * GORGON_CELL))
    dst.save(SPRITES / "gorgon-spritesheet.png")


def render_spell_bolt() -> None:
    refs = reference_sets()
    dst = Image.new("RGBA", (CELL * 6, CELL), (0, 0, 0, 0))
    frames = refs.get("magic_bolt", [])
    if frames:
        for frame, sprite in enumerate(frames[:6]):
            cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
            paste_fitted(cell, sprite, 128, 162, 88, 226)
            set_cell(dst, cell, frame, 0)
    else:
        for frame in range(6):
            cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
            orb = painterly_orb(42 + frame * 4, (246, 255, 255, 245), (91, 219, 255, 220), (37, 92, 180, 20))
            paste_centered(cell, orb, 130, 128)
            set_cell(dst, cell, frame, 0)
    dst.save(SPRITES / "spell-bolt-spritesheet.png")


def main() -> None:
    render_hero()
    render_enemies()
    render_gorgon()
    render_spell_bolt()
    print("Generated hero, enemies, gorgon, and spell bolt sprite sheets.")


if __name__ == "__main__":
    main()
