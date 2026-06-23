#!/usr/bin/env python3
"""Validate fixed-grid spritesheets and their sidecar metadata."""

from __future__ import annotations

import json
import sys
from pathlib import Path

from PIL import Image

EDGE_INSET = 3
ALPHA_CUT = 18
EDGE_PIXEL_RATIO_MAX = 0.36
PARTIAL_ALPHA_RATIO_MAX = 0.42


def _resolve_image(meta_path: Path, image_path: str) -> Path:
    path = Path(image_path)
    if path.is_absolute():
        return path
    return meta_path.parent / path


def _active_cells(meta: dict) -> set[tuple[int, int]]:
    active: set[tuple[int, int]] = set()
    for anim in meta.get("animations", {}).values():
        row = int(anim["row"])
        for col in range(int(anim["from"]), int(anim["to"]) + 1):
            active.add((row, col))
    return active


def _edge_pixels(alpha: Image.Image) -> int:
    w, h = alpha.size
    bands = (
        alpha.crop((0, 0, w, EDGE_INSET)),
        alpha.crop((0, h - EDGE_INSET, w, h)),
        alpha.crop((0, EDGE_INSET, EDGE_INSET, h - EDGE_INSET)),
        alpha.crop((w - EDGE_INSET, EDGE_INSET, w, h - EDGE_INSET)),
    )
    return sum(sum(1 for value in band.getdata() if value > ALPHA_CUT) for band in bands)


def check(meta_path: str | Path) -> list[str]:
    meta_path = Path(meta_path)
    meta = json.loads(meta_path.read_text(encoding="utf-8"))
    img = Image.open(_resolve_image(meta_path, meta["image"])).convert("RGBA")

    cw = int(meta["cell_w"])
    ch = int(meta["cell_h"])
    cols = int(meta["cols"])
    rows = int(meta["rows"])
    errors: list[str] = []
    if img.width != cols * cw or img.height != rows * ch:
        errors.append(f"Размер листа {img.size} не равен {cols * cw}x{rows * ch}")

    active = _active_cells(meta)
    for row, col in sorted(active):
        if not (0 <= row < rows and 0 <= col < cols):
            errors.append(f"[{row},{col}] активный кадр вне сетки {cols}x{rows}")
            continue
        cell = img.crop((col * cw, row * ch, col * cw + cw, row * ch + ch))
        alpha = cell.getchannel("A")
        bbox = alpha.getbbox()
        if bbox is None:
            errors.append(f"[{row},{col}] активный кадр пуст")
            continue
        edge_count = _edge_pixels(alpha)
        edge_capacity = EDGE_INSET * (cell.width * 2 + max(0, cell.height - EDGE_INSET * 2) * 2)
        if edge_count > edge_capacity * EDGE_PIXEL_RATIO_MAX:
            errors.append(
                f"[{row},{col}] арт заполнил слишком много защитной рамки "
                f"{EDGE_INSET}px: {edge_count}/{edge_capacity} px"
            )
        opaque = sum(1 for value in alpha.getdata() if value > ALPHA_CUT)
        partial = sum(1 for value in alpha.getdata() if 0 < value < 255)
        if partial > opaque * PARTIAL_ALPHA_RATIO_MAX:
            errors.append(
                f"[{row},{col}] слишком много полупрозрачной бахромы: "
                f"{partial}/{opaque} px"
            )
    return errors


def main() -> int:
    if len(sys.argv) < 2:
        print("Usage: validate_sheet.py <sheet.json> [<sheet.json> ...]")
        return 2
    failed = False
    for arg in sys.argv[1:]:
        errors = check(arg)
        if errors:
            failed = True
            print(f"{arg}: ВАЛИДАЦИЯ ПРОВАЛЕНА")
            for error in errors:
                print("  -", error)
        else:
            print(f"{arg}: OK: сетка, активные кадры и безопасные края в норме.")
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
