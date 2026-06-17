#!/usr/bin/env python3
"""Pack story-mode tiles into the existing environment atlas height."""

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


def marble_top(seed: int) -> Image.Image:
    rng = Random(seed)
    img = bg_gradient("#d9cfb5", "#a79673")
    d = ImageDraw.Draw(img, "RGBA")
    d.rectangle((0, 0, CELL - 1, 10), fill=rgba("#fff2cf"))
    d.rectangle((0, 10, CELL - 1, 15), fill=rgba("#b99d67"))
    d.line((0, 18, CELL, 18), fill=rgba("#7a6749", 150), width=2)
    for x in (32 + rng.randrange(-8, 8), 72 + rng.randrange(-8, 8)):
        d.line((x, 16, x + rng.randrange(-18, 19), CELL), fill=rgba("#816f56", 90), width=2)
    for _ in range(8):
        x0 = rng.randrange(-20, CELL)
        y0 = rng.randrange(20, CELL)
        d.line((x0, y0, x0 + rng.randrange(25, 72), y0 + rng.randrange(-18, 19)),
               fill=rgba("#f7ecd0", 80), width=1)
    for _ in range(4):
        x = rng.randrange(12, CELL - 12)
        d.ellipse((x - 2, 18, x + 2, 22), fill=rgba("#b58232"))
    return img


def marble_body(seed: int) -> Image.Image:
    rng = Random(seed)
    img = bg_gradient("#bbaa88", "#7d6f59")
    d = ImageDraw.Draw(img, "RGBA")
    for y in range(0, CELL + 1, 28):
        d.line((0, y, CELL, y), fill=rgba("#5e5141", 150), width=2)
        d.line((0, y + 2, CELL, y + 2), fill=rgba("#e9dcc0", 65), width=1)
    for row, y in enumerate(range(0, CELL, 28)):
        offset = 0 if row % 2 == 0 else 34
        for x in range(-offset, CELL, 56):
            d.line((x, y, x, y + 28), fill=rgba("#625543", 120), width=2)
    for _ in range(9):
        x = rng.randrange(0, CELL)
        y = rng.randrange(0, CELL)
        d.line((x, y, x + rng.randrange(-24, 25), y + rng.randrange(16, 48)),
               fill=rgba("#5c5349", 80), width=1)
    return img


def marble_platform(seed: int) -> Image.Image:
    rng = Random(seed)
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    d.rounded_rectangle((4, 20, 124, 54), radius=3, fill=rgba("#d7c69f"), outline=rgba("#6f5b3b"), width=3)
    d.rectangle((8, 23, 120, 30), fill=rgba("#fff0c8", 170))
    for x in range(12, 122, 28):
        d.rectangle((x, 53, x + 12, 80 + rng.randrange(-4, 5)), fill=rgba("#806d50"), outline=rgba("#4d4030"))
        d.polygon([(x - 3, 80), (x + 18, 80), (x + 8, 101)], fill=rgba("#5f503d"))
    for x in range(18, 120, 34):
        d.ellipse((x, 31, x + 5, 36), fill=rgba("#b38439"))
    return img


def marble_trim() -> Image.Image:
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    d.rectangle((0, 34, CELL, 72), fill=rgba("#d8c69d"), outline=rgba("#6b563a"), width=2)
    d.rectangle((0, 30, CELL, 38), fill=rgba("#fff1c7"))
    for x in range(0, CELL, 24):
        d.arc((x - 12, 42, x + 28, 82), 180, 360, fill=rgba("#846a43"), width=3)
    return img


def orc_top(seed: int) -> Image.Image:
    rng = Random(seed)
    img = bg_gradient("#6b2330", "#291015")
    d = ImageDraw.Draw(img, "RGBA")
    d.rectangle((0, 0, CELL, 12), fill=rgba("#d0a346"))
    d.rectangle((0, 12, CELL, 18), fill=rgba("#241010"))
    for y in range(24, CELL, 25):
        d.line((0, y, CELL, y + rng.randrange(-2, 3)), fill=rgba("#19090d", 180), width=2)
    for x in range(12, CELL, 34):
        d.line((x, 18, x + rng.randrange(-8, 9), CELL), fill=rgba("#8e3946", 120), width=2)
    for x in range(14, CELL, 32):
        d.ellipse((x, 5, x + 6, 11), fill=rgba("#f1c45a"))
    return img


def orc_body(seed: int) -> Image.Image:
    rng = Random(seed)
    img = bg_gradient("#3a161d", "#17090d")
    d = ImageDraw.Draw(img, "RGBA")
    for x in range(0, CELL, 24):
        d.rectangle((x, 0, x + 12, CELL), fill=rgba("#51202a", 190))
        d.line((x + 12, 0, x + 12, CELL), fill=rgba("#0f0709", 200), width=2)
    for y in range(18, CELL, 32):
        d.line((0, y, CELL, y), fill=rgba("#c69a43", 150), width=2)
    for _ in range(12):
        x = rng.randrange(0, CELL)
        y = rng.randrange(0, CELL)
        d.line((x, y, x + rng.randrange(14, 46), y + rng.randrange(-5, 6)),
               fill=rgba("#732d39", 110), width=1)
    return img


def orc_platform(seed: int) -> Image.Image:
    rng = Random(seed)
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    d.polygon([(4, 22), (124, 22), (116, 58), (12, 58)], fill=rgba("#5e2029"), outline=rgba("#14080b"))
    d.rectangle((8, 20, 120, 28), fill=rgba("#d0a346"))
    d.line((14, 48, 114, 48), fill=rgba("#2a1015"), width=3)
    for x in range(14, 120, 22):
        d.polygon([(x, 58), (x + 14, 58), (x + 6, 84 + rng.randrange(-4, 5))], fill=rgba("#271015"))
    for x in range(20, 116, 32):
        d.ellipse((x, 30, x + 6, 36), fill=rgba("#efc45a"))
    return img


def orc_trim() -> Image.Image:
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    d.polygon([(0, 42), (128, 42), (116, 80), (12, 80)], fill=rgba("#651f2c"), outline=rgba("#16080c"))
    d.rectangle((0, 36, CELL, 44), fill=rgba("#d2a64b"))
    for x in range(7, CELL, 20):
        d.polygon([(x, 80), (x + 12, 80), (x + 5, 104)], fill=rgba("#251014"))
    return img


def flame(d: ImageDraw.ImageDraw, x: int, y: int, scale: float = 1.0) -> None:
    r = int(12 * scale)
    d.ellipse((x - r, y - r, x + r, y + r), fill=rgba("#ff7a1d", 70))
    d.polygon([(x, y - int(24 * scale)), (x - int(10 * scale), y + int(4 * scale)),
               (x + int(10 * scale), y + int(4 * scale))], fill=rgba("#ff8a22"))
    d.polygon([(x, y - int(15 * scale)), (x - int(5 * scale), y + int(2 * scale)),
               (x + int(5 * scale), y + int(2 * scale))], fill=rgba("#ffe07a"))


def courtyard_torch(seed: int) -> Image.Image:
    rng = Random(seed)
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    x = 64 + rng.randrange(-5, 6)
    d.line((x, 52, x, 108), fill=rgba("#7d5429"), width=7)
    d.arc((x - 24, 52, x + 24, 92), 0, 180, fill=rgba("#c99a42"), width=5)
    d.rectangle((x - 22, 74, x + 22, 83), fill=rgba("#8a5d2c"), outline=rgba("#3a2618"))
    flame(d, x, 61, 0.95)
    return img


def orc_lantern(seed: int) -> Image.Image:
    rng = Random(seed)
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    x = 64 + rng.randrange(-4, 5)
    d.line((x, 20, x, 38), fill=rgba("#d1a44b"), width=3)
    d.rounded_rectangle((x - 22, 38, x + 22, 86), radius=13, fill=rgba("#f3d08b", 230),
                        outline=rgba("#5a1e28"), width=4)
    for yy in range(46, 83, 9):
        d.line((x - 19, yy, x + 19, yy), fill=rgba("#8d3340", 110), width=1)
    d.rectangle((x - 14, 86, x + 14, 94), fill=rgba("#d2a64b"), outline=rgba("#2a1014"))
    d.ellipse((x - 18, 46, x + 18, 82), fill=rgba("#ff8a20", 45))
    return img


def courtyard_spikes(seed: int) -> Image.Image:
    rng = Random(seed)
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    d.rectangle((6, 98, 122, 112), fill=rgba("#7a6748"), outline=rgba("#3f3424"))
    for x in range(12, 120, 18):
        h = rng.randrange(42, 64)
        d.polygon([(x, 100), (x + 13, 100), (x + 6, 100 - h)], fill=rgba("#d7c19a"), outline=rgba("#5c4d35"))
        d.line((x + 6, 100 - h + 8, x + 6, 96), fill=rgba("#fff0c9", 115), width=1)
    return img


def orc_spikes(seed: int) -> Image.Image:
    rng = Random(seed)
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    d.rectangle((4, 100, 124, 114), fill=rgba("#38151b"), outline=rgba("#120608"))
    for x in range(10, 122, 20):
        h = rng.randrange(38, 60)
        d.polygon([(x, 101), (x + 15, 101), (x + 7, 101 - h)], fill=rgba("#2a2a2f"), outline=rgba("#d0a346"))
        d.line((x + 7, 96, x + 7, 101 - h + 9), fill=rgba("#f1d37a", 120), width=1)
    return img


def courtyard_decor(seed: int) -> Image.Image:
    rng = Random(seed)
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    x = 62 + rng.randrange(-8, 9)
    d.rectangle((x - 16, 40, x + 16, 105), fill=rgba("#c9b88e", 160), outline=rgba("#7d6b4d", 170))
    d.rectangle((x - 22, 31, x + 22, 42), fill=rgba("#e7d6ab", 160), outline=rgba("#8a7653", 170))
    d.rectangle((x - 21, 104, x + 21, 113), fill=rgba("#958064", 160))
    return img


def orc_decor(seed: int) -> Image.Image:
    rng = Random(seed)
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    x = 64 + rng.randrange(-8, 9)
    d.rectangle((x - 16, 28, x + 16, 110), fill=rgba("#5d202a", 170), outline=rgba("#d0a346", 180))
    d.polygon([(x - 24, 28), (x + 24, 28), (x + 17, 15), (x - 17, 15)], fill=rgba("#301016", 190))
    d.line((x - 11, 48, x + 11, 48), fill=rgba("#d0a346", 150), width=3)
    d.line((x, 32, x, 104), fill=rgba("#201015", 130), width=3)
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
