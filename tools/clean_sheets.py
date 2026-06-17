#!/usr/bin/env python3
"""Очистка спрайтшита от арта, пересекающего границы ячеек.

Использование: python3 clean_sheets.py <файл.png> <cols> <rows>

Главный артефакт, который чинит этот скрипт: «ноги соседнего ряда».
Когда художник рисует персонажа во всю высоту ячейки, его ступни свисают
ниже нижней границы — и попадают в ВЕРХ ячейки ряда снизу. В игре при бге
и прыжке это выглядит как оторванные ноги над головой модельки.

Алгоритм (по каждой ячейке отдельно):
  1. Ищем связные компоненты непрозрачных пикселей (8-связность).
  2. Самый крупный компонент — это тело персонажа, его НИКОГДА не трогаем.
  3. Любой ДРУГОЙ компонент, который прижат к верхней или нижней границе
     ячейки и при этом мелкий (хвост соседнего кадра, а не второе тело),
     стираем. Оружие/плащ держатся за тело → входят в крупнейший компонент
     → остаются нетронутыми.

Так удаляются именно протечки через горизонтальные границы, а легитимный
арт (оружие, тянущееся вбок; поднятый над головой клинок, соединённый с
руками) сохраняется.
"""
import sys
from PIL import Image

# Доля площади тела, ниже которой прижатый к краю компонент считаем протечкой.
SIZE_FRAC = 0.34
# Доля высоты ячейки, выше которой компонент считаем самостоятельным телом
# (а не оторванными ногами) и не трогаем.
HEIGHT_FRAC = 0.55
# Полоса у верх/низ границы, попадание в которую считаем «прижатостью к краю».
EDGE_BAND_FRAC = 0.07
ALPHA_CUT = 25


def _components(px, x0, y0, W, H):
    """Связные компоненты непрозрачных пикселей в ячейке. Координаты локальные."""
    seen = bytearray(W * H)
    comps = []
    for sy in range(H):
        for sx in range(W):
            if seen[sy * W + sx] or px[x0 + sx, y0 + sy][3] <= ALPHA_CUT:
                continue
            stack = [(sx, sy)]
            seen[sy * W + sx] = 1
            pts = []
            while stack:
                ax, ay = stack.pop()
                pts.append((ax, ay))
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        bx, by = ax + dx, ay + dy
                        if 0 <= bx < W and 0 <= by < H and not seen[by * W + bx] \
                                and px[x0 + bx, y0 + by][3] > ALPHA_CUT:
                            seen[by * W + bx] = 1
                            stack.append((bx, by))
            comps.append(pts)
    return comps


def clean_sheet(path: str, cols: int, rows: int, verbose: bool = True) -> int:
    img = Image.open(path).convert('RGBA')
    w, h = img.size
    cw, ch = w / cols, h / rows
    px = img.load()
    erased = 0
    for r in range(rows):
        for c in range(cols):
            x0, y0 = int(round(c * cw)), int(round(r * ch))
            x1, y1 = int(round((c + 1) * cw)), int(round((r + 1) * ch))
            W, H = x1 - x0, y1 - y0
            band = max(3, round(H * EDGE_BAND_FRAC))
            comps = _components(px, x0, y0, W, H)
            if len(comps) < 2:
                continue
            main = max(range(len(comps)), key=lambda i: len(comps[i]))
            main_area = len(comps[main])
            for i, pts in enumerate(comps):
                if i == main:
                    continue
                ys = [p[1] for p in pts]
                miny, maxy = min(ys), max(ys)
                touches_edge = miny <= band or maxy >= H - 1 - band
                small = len(pts) < SIZE_FRAC * main_area
                short = (maxy - miny + 1) < HEIGHT_FRAC * H
                if touches_edge and small and short:
                    for ax, ay in pts:
                        p = px[x0 + ax, y0 + ay]
                        px[x0 + ax, y0 + ay] = (p[0], p[1], p[2], 0)
                    erased += len(pts)
    img.save(path)
    if verbose:
        print(f"{path}: стёрто {erased} px протёкшего арта")
    return erased


if __name__ == '__main__':
    if len(sys.argv) != 4:
        print(__doc__)
        sys.exit(1)
    clean_sheet(sys.argv[1], int(sys.argv[2]), int(sys.argv[3]))
