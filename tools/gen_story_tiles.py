#!/usr/bin/env python3
"""Pack story-mode tiles into the existing environment atlas height.

Каждая ячейка 128px рисуется в игре в тайл 32px (масштаб 4:1, nearest-фильтр),
поэтому тонкие 1–2px детали пропадают. Тайлы спроектированы так, чтобы читаться
на 32px: жирные фаски (объёмный блок), затемнение по краям (ambient occlusion),
крупная фактура и сильный контраст значений, многослойное пламя у источников
света. Координаты ячеек совпадают с прежними — TileDB/LevelView не трогаем.
"""

from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
ATLAS = ROOT / "assets" / "tiles" / "roman-gothic-tileset.png"
CELL = 128
COLS = 12
ROWS = 8


def rgba(hex_color: str, alpha: int = 255) -> tuple[int, int, int, int]:
    hex_color = hex_color.lstrip("#")
    return (int(hex_color[0:2], 16), int(hex_color[2:4], 16), int(hex_color[4:6], 16), alpha)


def lerp(a: tuple[int, int, int, int], b: tuple[int, int, int, int], t: float) -> tuple[int, int, int, int]:
    return tuple(int(a[i] * (1.0 - t) + b[i] * t) for i in range(4))


def paste_cell(atlas: Image.Image, col: int, row: int, cell: Image.Image) -> None:
    ImageDraw.Draw(atlas).rectangle((col * CELL, row * CELL, (col + 1) * CELL - 1, (row + 1) * CELL - 1),
                                    fill=(0, 0, 0, 0))
    atlas.alpha_composite(cell, (col * CELL, row * CELL))


def bg_gradient(top: str, bottom: str) -> Image.Image:
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    px = img.load()
    a = rgba(top)
    b = rgba(bottom)
    for y in range(CELL):
        color = lerp(a, b, y / (CELL - 1))
        for x in range(CELL):
            px[x, y] = color
    return img


def block_bevel(d: ImageDraw.ImageDraw, box: tuple[int, int, int, int],
                hi: str, lo: str, seam: str, hw: int = 9, seam_w: int = 4) -> None:
    """Объёмный каменный блок: тёмный шов по периметру + светлая фаска сверху/слева
    и тень снизу/справа. На 4:1 ужатии это превращает плитку в читаемый кубик."""
    x0, y0, x1, y1 = box
    h = rgba(hi, 175)
    s = rgba(lo, 185)
    d.line((x0 + 3, y0 + 3, x1 - 3, y0 + 3), fill=h, width=hw)          # верхняя фаска
    d.line((x0 + 3, y0 + 3, x0 + 3, y1 - 3), fill=h, width=hw)          # левая фаска
    d.line((x0 + 3, y1 - 4, x1 - 3, y1 - 4), fill=s, width=hw)          # нижняя тень
    d.line((x1 - 4, y0 + 3, x1 - 4, y1 - 3), fill=s, width=hw)          # правая тень
    d.rectangle((x0, y0, x1, y1), outline=rgba(seam, 235), width=seam_w)  # шов между блоками


def edge_ao(img: Image.Image, depth: int = 16, strength: int = 120) -> None:
    """Лёгкое затемнение к краям ячейки — придаёт глубину при downscale."""
    d = ImageDraw.Draw(img, "RGBA")
    for i in range(depth):
        a = int(strength * (1.0 - i / depth) ** 2)
        d.rectangle((i, i, CELL - 1 - i, CELL - 1 - i), outline=(0, 0, 0, a), width=1)


# ---------------------------------------------------------------------------
# МРАМОР (двор) — тёплый солнечный травертин, читаемая кладка блоков
# ---------------------------------------------------------------------------
def marble_body(seed: int) -> Image.Image:
    rng = Random(seed)
    img = bg_gradient("#d3c39c", "#9c8a67")
    d = ImageDraw.Draw(img, "RGBA")
    # широкая горизонтальная растворная борозда по центру + блик над ней
    gy = 60 + rng.randrange(-6, 7)
    d.rectangle((0, gy, CELL, gy + 7), fill=rgba("#5d4f39", 200))
    d.line((0, gy - 2, CELL, gy - 2), fill=rgba("#f2e6c8", 150), width=2)
    # вертикальный шов вразбежку (одна кладка сверху, две снизу)
    d.rectangle((60, 0, 66, gy), fill=rgba("#5d4f39", 170))
    for vx in (28, 96):
        d.rectangle((vx, gy + 7, vx + 6, CELL), fill=rgba("#5d4f39", 170))
    # мраморные прожилки — крупные, мягкие
    for _ in range(3):
        x0 = rng.randrange(0, CELL)
        y0 = rng.randrange(0, CELL)
        d.line((x0, y0, x0 + rng.randrange(-30, 31), y0 + rng.randrange(20, 46)),
               fill=rgba("#7d6a4e", 90), width=2)
    block_bevel(d, (0, 0, CELL - 1, gy), "#efe2c1", "#7a684c", "#4f4230")
    block_bevel(d, (0, gy + 7, CELL - 1, CELL - 1), "#e6d8b6", "#6f5d43", "#4f4230")
    edge_ao(img, 14, 90)
    return img


def marble_top(seed: int) -> Image.Image:
    rng = Random(seed)
    img = marble_body(seed)
    d = ImageDraw.Draw(img, "RGBA")
    # солнечный карниз: яркая шапка сверху + резкий блик на самой кромке
    cap = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    cap.alpha_composite(bg_gradient("#f3e8c8", "#cdbb92").crop((0, 0, CELL, 30)))
    img.alpha_composite(cap)
    d = ImageDraw.Draw(img, "RGBA")
    d.rectangle((0, 0, CELL, 5), fill=rgba("#fff6da"))
    d.line((0, 28, CELL, 28), fill=rgba("#6a583c", 210), width=4)
    d.line((0, 31, CELL, 31), fill=rgba("#f0e3c2", 120), width=2)
    for _ in range(3):
        x = rng.randrange(10, CELL - 10)
        d.ellipse((x - 2, 12, x + 2, 18), fill=rgba("#b08434"))  # золочёные заклёпки
    edge_ao(img, 10, 70)
    return img


def marble_platform(seed: int) -> Image.Image:
    rng = Random(seed)
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    # парящая плита: яркая верхняя кромка, тело с фаской, тёмная нижняя грань
    d.rectangle((4, 16, 124, 56), fill=rgba("#cdbc94"), outline=rgba("#5f4d33"), width=4)
    d.rectangle((4, 16, 124, 26), fill=rgba("#f4e9c9"))           # солнечная кромка
    d.line((4, 27, 124, 27), fill=rgba("#fffae0", 160), width=2)
    d.rectangle((4, 52, 124, 56), fill=rgba("#4a3c28"))           # нижняя грань
    for x in range(20, 118, 30):                                  # консоли-кронштейны
        d.polygon([(x, 56), (x + 18, 56), (x + 13, 84 + rng.randrange(-4, 5)), (x + 5, 84)],
                  fill=rgba("#7c6a4e"), outline=rgba("#3f3322"))
        d.line((x + 4, 60, x + 4, 80), fill=rgba("#a89372", 150), width=2)
    for x in range(22, 116, 34):                                  # золочёные накладки
        d.ellipse((x, 30, x + 6, 36), fill=rgba("#bb8a37"), outline=rgba("#6a4d20"))
    return img


def marble_trim() -> Image.Image:
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    d.rectangle((0, 30, CELL, 74), fill=rgba("#d4c298"), outline=rgba("#5f4d33"), width=3)
    d.rectangle((0, 30, CELL, 40), fill=rgba("#f4e9c9"))          # верхний блик
    d.rectangle((0, 70, CELL, 74), fill=rgba("#4a3c28"))          # нижняя тень
    for x in range(6, CELL, 18):                                  # дентикулы карниза
        d.rectangle((x, 56, x + 10, 70), fill=rgba("#b6a47c"), outline=rgba("#6a583c"))
    return img


# ---------------------------------------------------------------------------
# ОРОЧИЙ ЛАК (чертоги) — тёмный кармин, золотая инкрустация, объёмные панели
# ---------------------------------------------------------------------------
def orc_body(seed: int) -> Image.Image:
    rng = Random(seed)
    img = bg_gradient("#4a1c24", "#1b0c10")
    d = ImageDraw.Draw(img, "RGBA")
    # вертикальные лакированные панели с золотой инкрустацией
    for px in range(8, CELL, 40):
        d.rectangle((px, 0, px + 30, CELL), fill=rgba("#5e242e", 150))     # лицо панели
        d.line((px + 2, 0, px + 2, CELL), fill=rgba("#7a3340", 150), width=3)  # блик лака
        d.rectangle((px - 5, 0, px, CELL), fill=rgba("#120709", 210))      # тёмная борозда
        d.line((px + 15, 6, px + 15, CELL - 6), fill=rgba("#c89a44", 90), width=2)  # золотая нить
    # горизонтальная золотая полоса-пояс
    by = 64 + rng.randrange(-6, 7)
    d.rectangle((0, by, CELL, by + 8), fill=rgba("#caa047", 220))
    d.line((0, by, CELL, by), fill=rgba("#f3d68a", 180), width=2)
    d.line((0, by + 8, CELL, by + 8), fill=rgba("#5a3c12", 200), width=2)
    block_bevel(d, (0, 0, CELL - 1, CELL - 1), "#7c2f3b", "#160a0d", "#0c0507", hw=8)
    edge_ao(img, 16, 150)
    return img


def orc_top(seed: int) -> Image.Image:
    rng = Random(seed)
    img = orc_body(seed)
    d = ImageDraw.Draw(img, "RGBA")
    # золотой венец сверху
    d.rectangle((0, 0, CELL, 14), fill=rgba("#d0a346"))
    d.line((0, 0, CELL, 0), fill=rgba("#f6dd95"), width=3)
    d.rectangle((0, 14, CELL, 20), fill=rgba("#160a0d"))
    for x in range(10, CELL, 22):                                # зубцы-кёнигсзан
        d.polygon([(x, 14), (x + 14, 14), (x + 7, 30)], fill=rgba("#3a161d"))
        d.ellipse((x + 4, 4, x + 10, 10), fill=rgba("#f1c45a"))  # золочёные шляпки
    edge_ao(img, 10, 90)
    return img


def orc_platform(seed: int) -> Image.Image:
    rng = Random(seed)
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    d.polygon([(4, 16), (124, 16), (116, 56), (12, 56)], fill=rgba("#5a1f28"),
              outline=rgba("#110608"))
    d.rectangle((6, 16, 122, 26), fill=rgba("#caa047"))          # золотая кромка
    d.line((6, 17, 122, 17), fill=rgba("#f3d68a", 180), width=2)
    d.line((12, 52, 116, 52), fill=rgba("#0e0507"), width=4)     # тёмная нижняя грань
    d.line((16, 38, 112, 38), fill=rgba("#7a3340", 150), width=2)
    for x in range(18, 116, 24):                                 # зубья-кронштейны
        d.polygon([(x, 56), (x + 16, 56), (x + 8, 86 + rng.randrange(-4, 5))],
                  fill=rgba("#2a1015"), outline=rgba("#caa047"))
    return img


def orc_trim() -> Image.Image:
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    d.polygon([(0, 30), (CELL, 30), (116, 70), (12, 70)], fill=rgba("#641f2c"),
              outline=rgba("#130709"))
    d.rectangle((0, 30, CELL, 40), fill=rgba("#caa047"))
    d.line((0, 31, CELL, 31), fill=rgba("#f3d68a", 180), width=2)
    for x in range(7, CELL, 20):                                 # клыки-подвес
        d.polygon([(x, 70), (x + 13, 70), (x + 6, 96)], fill=rgba("#241014"),
                  outline=rgba("#7a3340"))
    return img


# ---------------------------------------------------------------------------
# ИСТОЧНИКИ СВЕТА И ОБЪЕКТЫ
# ---------------------------------------------------------------------------
def flame(d: ImageDraw.ImageDraw, x: int, y: int, scale: float = 1.0) -> None:
    """Многослойное пламя: тёплое гало, оранжевое тело, жёлтое ядро, белый накал."""
    r = int(20 * scale)
    d.ellipse((x - r, y - r, x + r, y + int(r * 0.7)), fill=rgba("#ff7a1d", 60))      # гало
    d.polygon([(x, y - int(30 * scale)), (x - int(13 * scale), y + int(6 * scale)),
               (x + int(13 * scale), y + int(6 * scale))], fill=rgba("#ff7e1f"))      # тело
    d.polygon([(x, y - int(21 * scale)), (x - int(8 * scale), y + int(3 * scale)),
               (x + int(8 * scale), y + int(3 * scale))], fill=rgba("#ffc545"))       # ядро
    d.polygon([(x, y - int(12 * scale)), (x - int(4 * scale), y + int(1 * scale)),
               (x + int(4 * scale), y + int(1 * scale))], fill=rgba("#fff4cf"))       # накал


def courtyard_torch(seed: int) -> Image.Image:
    rng = Random(seed)
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    x = 64 + rng.randrange(-4, 5)
    d.ellipse((x - 30, 30, x + 30, 92), fill=rgba("#ff9a30", 36))    # тёплый свет
    d.line((x, 58, x, 110), fill=rgba("#5e3f1f", 255), width=9)      # древко (тень)
    d.line((x - 2, 58, x - 2, 110), fill=rgba("#8a6030", 255), width=4)  # блик древка
    d.arc((x - 26, 50, x + 26, 96), 0, 180, fill=rgba("#caa047"), width=6)  # бронзовая чаша
    d.rectangle((x - 24, 74, x + 24, 84), fill=rgba("#8a5d2c"), outline=rgba("#3a2618"))
    d.line((x - 22, 76, x + 22, 76), fill=rgba("#e8c878", 160), width=2)
    flame(d, x, 58, 1.05)
    return img


def orc_lantern(seed: int) -> Image.Image:
    rng = Random(seed)
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    x = 64 + rng.randrange(-4, 5)
    d.ellipse((x - 30, 36, x + 30, 96), fill=rgba("#ff8a20", 40))    # тёплый ореол
    d.line((x, 16, x, 36), fill=rgba("#d1a44b"), width=4)            # подвес
    d.ellipse((x - 6, 12, x + 6, 22), fill=rgba("#e6bd5e"), outline=rgba("#5a3c12"))  # кольцо
    d.rounded_rectangle((x - 24, 38, x + 24, 88), radius=14, fill=rgba("#f6d690", 235),
                        outline=rgba("#5a1e28"), width=5)            # абажур
    d.ellipse((x - 17, 48, x + 17, 84), fill=rgba("#ff9a28", 90))   # свет внутри
    for yy in range(48, 86, 11):                                    # золотые рёбра
        d.line((x - 21, yy, x + 21, yy), fill=rgba("#8d3340", 130), width=2)
    d.line((x - 14, 0, x + 14, 0), fill=rgba("#caa047"), width=3)
    d.rectangle((x - 14, 88, x + 14, 96), fill=rgba("#caa047"), outline=rgba("#2a1014"))
    return img


def courtyard_spikes(seed: int) -> Image.Image:
    rng = Random(seed)
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    d.rectangle((4, 96, 124, 114), fill=rgba("#8a7556"), outline=rgba("#3f3424"), width=2)
    d.line((4, 99, 124, 99), fill=rgba("#cdb98f", 150), width=2)
    for x in range(12, 118, 17):                                   # каменно-костяные пики
        h = rng.randrange(46, 66)
        tip = (x + 7, 98 - h)
        d.polygon([(x, 100), (x + 14, 100), tip], fill=rgba("#d9c39c"), outline=rgba("#5c4d35"))
        d.line((x + 4, 98, tip[0], tip[1] + 6), fill=rgba("#8a7556", 200), width=3)  # теневая грань
        d.line((x + 9, 98, tip[0], tip[1] + 6), fill=rgba("#fff2cf", 170), width=2)  # блик
    return img


def orc_spikes(seed: int) -> Image.Image:
    rng = Random(seed)
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    d.rectangle((4, 98, 124, 116), fill=rgba("#34141a"), outline=rgba("#0f0608"), width=2)
    d.line((4, 100, 124, 100), fill=rgba("#caa047", 150), width=2)
    for x in range(10, 120, 19):                                   # железные клинки
        h = rng.randrange(42, 62)
        tip = (x + 8, 99 - h)
        d.polygon([(x, 100), (x + 16, 100), tip], fill=rgba("#2b2b31"), outline=rgba("#caa047"))
        d.line((x + 4, 98, tip[0], tip[1] + 6), fill=rgba("#120709", 220), width=3)  # тень
        d.line((x + 9, 98, tip[0], tip[1] + 6), fill=rgba("#f1d37a", 150), width=2)  # золотой блик
    return img


def courtyard_decor(seed: int) -> Image.Image:
    rng = Random(seed)
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    x = 62 + rng.randrange(-6, 7)
    # мраморная колонна с каннелюрами, капителью и базой
    d.rectangle((x - 18, 30, x + 18, 110), fill=rgba("#cdbc94", 200), outline=rgba("#6f5b3b", 200))
    for fx in range(x - 12, x + 13, 8):
        d.line((fx, 36, fx, 104), fill=rgba("#8a7553", 120), width=2)      # каннелюры (тень)
        d.line((fx + 2, 36, fx + 2, 104), fill=rgba("#efe2c1", 120), width=1)  # блик
    d.rectangle((x - 24, 22, x + 24, 34), fill=rgba("#e2d2a6", 210), outline=rgba("#7d6b4d", 200))
    d.rectangle((x - 26, 12, x + 26, 24), fill=rgba("#d9c79e", 210), outline=rgba("#7d6b4d", 200))
    d.rectangle((x - 22, 104, x + 22, 116), fill=rgba("#a18a68", 210), outline=rgba("#5c4d35", 200))
    return img


def orc_decor(seed: int) -> Image.Image:
    rng = Random(seed)
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    x = 64 + rng.randrange(-6, 7)
    # кармазинный военный стяг с золотой каймой и кистью
    d.line((x - 34, 14, x + 34, 14), fill=rgba("#caa047"), width=5)        # карниз
    d.polygon([(x - 22, 18), (x + 22, 18), (x + 22, 96), (x, 110), (x - 22, 96)],
              fill=rgba("#641f2c"), outline=rgba("#caa047"))               # полотнище
    d.line((x, 22, x, 100), fill=rgba("#4a141d", 200), width=4)            # центральная складка
    d.line((x - 12, 20, x - 12, 92), fill=rgba("#7a2a36", 160), width=3)   # боковые складки
    d.line((x + 12, 20, x + 12, 92), fill=rgba("#4a141d", 160), width=3)
    d.ellipse((x - 11, 44, x + 11, 66), outline=rgba("#caa047"), width=3)  # золотой герб
    d.line((x - 7, 55, x + 7, 55), fill=rgba("#caa047"), width=3)
    d.line((x, 110, x, 122), fill=rgba("#caa047"), width=3)                # кисть
    return img


def main() -> None:
    src = Image.open(ATLAS).convert("RGBA")
    base = src.crop((0, 0, COLS * CELL, ROWS * CELL))
    atlas = Image.new("RGBA", (COLS * CELL, ROWS * CELL), (0, 0, 0, 0))
    atlas.alpha_composite(base, (0, 0))

    for i in range(4):
        paste_cell(atlas, i, 5, marble_top(100 + i))
        paste_cell(atlas, i + 4, 5, marble_body(120 + i))
    for i in range(3):
        paste_cell(atlas, i + 8, 5, marble_platform(140 + i))
    paste_cell(atlas, 11, 5, marble_trim())

    for i in range(4):
        paste_cell(atlas, i, 6, orc_top(200 + i))
        paste_cell(atlas, i + 4, 6, orc_body(220 + i))
    for i in range(3):
        paste_cell(atlas, i + 8, 6, orc_platform(240 + i))
    paste_cell(atlas, 11, 6, orc_trim())

    for i in range(2):
        paste_cell(atlas, i, 7, courtyard_torch(300 + i))
        paste_cell(atlas, i + 2, 7, orc_lantern(320 + i))
        paste_cell(atlas, i + 4, 7, courtyard_spikes(340 + i))
        paste_cell(atlas, i + 6, 7, orc_spikes(360 + i))
        paste_cell(atlas, i + 8, 7, courtyard_decor(400 + i))
        paste_cell(atlas, i + 10, 7, orc_decor(420 + i))

    atlas.save(ATLAS)
    print(f"wrote {ATLAS}")


if __name__ == "__main__":
    main()
