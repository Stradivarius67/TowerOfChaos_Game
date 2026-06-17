#!/usr/bin/env python3
"""Validate fixed-grid spritesheets and their sidecar metadata."""

from __future__ import annotations

import json
import sys
from pathlib import Path

from PIL import Image

DRIFT_TOL = 1.0
FRINGE_ALPHA_MAX = 0


def _resolve_image(meta_path: Path, image_path: str) -> Path:
    path = Path(image_path)
    if path.is_absolute():
        return path
    return meta_path.parent / path


def _content_bbox(cell: Image.Image):
    alpha = cell.getchannel("A")
    return alpha.getbbox()


def check(meta_path: str | Path) -> list[str]:
    meta_path = Path(meta_path)
    meta = json.loads(meta_path.read_text(encoding="utf-8"))
    img = Image.open(_resolve_image(meta_path, meta["image"])).convert("RGBA")

    cw = int(meta["cell_w"])
    ch = int(meta["cell_h"])
    cols = int(meta["cols"])
    rows = int(meta["rows"])
    anchor = meta["anchor"]
    ax = float(anchor["x"])
    ay = float(anchor["y"])
    anchor_mode = str(meta.get("anchor_mode", "bottom"))

    errors: list[str] = []
    if img.width != cols * cw or img.height != rows * ch:
        errors.append(f"Размер листа {img.size} не равен {cols * cw}x{rows * ch}")

    centers_x: list[float] = []
    anchors_y: list[float] = []
    for row in range(rows):
        for col in range(cols):
            cell = img.crop((col * cw, row * ch, col * cw + cw, row * ch + ch))
            bbox = _content_bbox(cell)
            if bbox is None:
                continue
            left, top, right, bottom = bbox
            content_cx = (left + right) / 2.0
            if anchor_mode == "center":
                content_y = (top + bottom) / 2.0
                y_label = "центр Y"
            else:
                content_y = float(bottom)
                y_label = "ступни"

            centers_x.append(content_cx)
            anchors_y.append(content_y)
            if abs(content_cx - ax) > DRIFT_TOL:
                errors.append(f"[{row},{col}] ось X уехала на {content_cx - ax:.1f}px")
            if abs(content_y - ay) > DRIFT_TOL:
                errors.append(f"[{row},{col}] {y_label} уехали на {content_y - ay:.1f}px")

            partial_alpha = sum(1 for a in cell.getchannel("A").getdata() if 0 < a < 255)
            if partial_alpha > FRINGE_ALPHA_MAX:
                errors.append(
                    f"[{row},{col}] полупрозрачных краёв: {partial_alpha} "
                    f"(ожидалось <= {FRINGE_ALPHA_MAX})"
                )

    if centers_x and (max(centers_x) - min(centers_x)) > DRIFT_TOL:
        errors.append(f"Ось X дрожит между кадрами: разброс {max(centers_x) - min(centers_x):.1f}px")
    if anchors_y and (max(anchors_y) - min(anchors_y)) > DRIFT_TOL:
        errors.append(f"Якорь Y дрожит между кадрами: разброс {max(anchors_y) - min(anchors_y):.1f}px")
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
            print(f"{arg}: OK: лист ровный, пивот стабилен, бахромы нет.")
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
