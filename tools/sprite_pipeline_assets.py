#!/usr/bin/env python3
"""Normalize shipped spritesheets and emit guide-compliant JSON metadata."""

from __future__ import annotations

import json
from dataclasses import dataclass
from pathlib import Path

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
SPRITES = ROOT / "assets" / "sprites"


@dataclass(frozen=True)
class SheetConfig:
    sheet_id: str
    filename: str
    cols: int
    rows: int
    cell_w: int
    cell_h: int
    anchor_mode: str = "bottom"


SHEETS: tuple[SheetConfig, ...] = (
    SheetConfig("hero", "hero-spritesheet.png", 8, 8, 256, 256),
    SheetConfig("hero_gladius", "hero-gladius-spritesheet.png", 8, 8, 256, 256),
    SheetConfig("hero_spear", "hero-spear-spritesheet.png", 8, 8, 256, 256),
    SheetConfig("hero_greatsword", "hero-greatsword-spritesheet.png", 8, 8, 256, 256),
    SheetConfig("hero_daggers", "hero-daggers-spritesheet.png", 8, 8, 256, 256),
    SheetConfig("enemies", "enemies-spritesheet.png", 6, 10, 256, 256),
    SheetConfig("bosses", "bosses-spritesheet.png", 4, 5, 280, 280),
    SheetConfig("vfx", "vfx-atlas.png", 6, 5, 256, 204, "center"),
    SheetConfig("spell_bolt", "spell-bolt-spritesheet.png", 6, 1, 256, 256, "center"),
    SheetConfig("gorgon", "gorgon-spritesheet.png", 4, 2, 280, 280),
    SheetConfig("instructors", "legion-instructors-spritesheet.png", 4, 1, 512, 512),
    SheetConfig("chronos", "chronos-spritesheet.png", 4, 1, 512, 512),
    SheetConfig("story_npcs", "story-npcs-spritesheet.png", 4, 2, 512, 512),
    SheetConfig("tentacle_legionary", "tentacle-legionary-spritesheet.png", 4, 2, 512, 512),
    SheetConfig("orc_samurai", "orc-samurai-spritesheet.png", 4, 2, 512, 512),
    SheetConfig("orc_ronin", "hero-orc-ronin-spritesheet.png", 8, 8, 256, 256),
)


def _alpha_binary(img: Image.Image, threshold: int = 18) -> Image.Image:
    out = img.convert("RGBA")
    r, g, b, a = out.split()
    out.putalpha(a.point(lambda value: 255 if value > threshold else 0))
    return out


def _sample_cell(img: Image.Image, cfg: SheetConfig, col: int, row: int) -> Image.Image:
    x0 = round(col * img.width / cfg.cols)
    y0 = round(row * img.height / cfg.rows)
    x1 = round((col + 1) * img.width / cfg.cols)
    y1 = round((row + 1) * img.height / cfg.rows)
    return img.crop((x0, y0, x1, y1)).convert("RGBA")


def _fit_if_needed(sprite: Image.Image, cfg: SheetConfig, anchor_x: int, anchor_y: int) -> Image.Image:
    max_w = cfg.cell_w - 4
    if cfg.anchor_mode == "center":
        max_h = cfg.cell_h - 4
    else:
        max_h = anchor_y - 2
    scale = min(1.0, max_w / max(1, sprite.width), max_h / max(1, sprite.height))
    if scale >= 1.0:
        return sprite
    size = (max(1, int(round(sprite.width * scale))), max(1, int(round(sprite.height * scale))))
    return sprite.resize(size, Image.Resampling.NEAREST)


def _normalized_cell(cell: Image.Image, cfg: SheetConfig, anchor_x: int, anchor_y: int) -> Image.Image:
    cell = _alpha_binary(cell)
    bbox = cell.getchannel("A").getbbox()
    out = Image.new("RGBA", (cfg.cell_w, cfg.cell_h), (0, 0, 0, 0))
    if bbox is None:
        return out

    sprite = cell.crop(bbox)
    sprite = _fit_if_needed(sprite, cfg, anchor_x, anchor_y)
    if cfg.anchor_mode == "center":
        left = int(round(anchor_x - sprite.width / 2.0))
        top = int(round(anchor_y - sprite.height / 2.0))
    else:
        left = int(round(anchor_x - sprite.width / 2.0))
        top = int(round(anchor_y - sprite.height))

    out.alpha_composite(sprite, (left, top))
    return out


def _animations(cfg: SheetConfig) -> dict:
    if cfg.sheet_id in {"hero", "hero_gladius", "hero_spear", "hero_greatsword", "hero_daggers", "orc_ronin"}:
        return {
            "idle": {"row": 0, "from": 0, "to": 5, "fps": 6, "loop": True},
            "run": {"row": 1, "from": 0, "to": 5, "fps": 13, "loop": True},
            "rise": {"row": 2, "from": 0, "to": 2, "fps": 12, "loop": False},
            "fall": {"row": 2, "from": 3, "to": 4, "fps": 8, "loop": False},
            "attack": {"row": 3, "from": 0, "to": 5, "fps": 21, "loop": False},
            "cast": {"row": 4, "from": 0, "to": 6, "fps": 22, "loop": False},
            "roll": {"row": 5, "from": 0, "to": 6, "fps": 24, "loop": False},
            "double_jump": {"row": 6, "from": 0, "to": 6, "fps": 18, "loop": False},
            "air_dash": {"row": 7, "from": 0, "to": 6, "fps": 24, "loop": False},
        }
    if cfg.sheet_id == "enemies":
        names = ["skel", "imp", "cult", "archer", "bomber", "guard", "harpy", "wraith", "lamia", "sentinel"]
        return {
            f"{name}_walk": {"row": row, "from": 0, "to": 2, "fps": 6, "loop": True}
            for row, name in enumerate(names)
        } | {
            f"{name}_attack": {"row": row, "from": 3, "to": 4, "fps": 8, "loop": True}
            for row, name in enumerate(names)
        } | {
            f"{name}_death": {"row": row, "from": 5, "to": 5, "fps": 1, "loop": False}
            for row, name in enumerate(names)
        }
    if cfg.sheet_id == "bosses":
        return {
            f"boss_{row}_idle": {"row": row, "from": 0, "to": 1, "fps": 2.6, "loop": True}
            for row in range(cfg.rows)
        } | {
            f"boss_{row}_action": {"row": row, "from": 2, "to": 3, "fps": 5, "loop": True}
            for row in range(cfg.rows)
        }
    if cfg.sheet_id == "vfx":
        return {"slash": {"row": 0, "from": 0, "to": 5, "fps": 21, "loop": False}}
    if cfg.sheet_id == "spell_bolt":
        return {"spell_bolt": {"row": 0, "from": 0, "to": 5, "fps": 16, "loop": True}}
    if cfg.sheet_id == "gorgon":
        return {
            "idle": {"row": 0, "from": 0, "to": 3, "fps": 4, "loop": True},
            "action": {"row": 1, "from": 0, "to": 3, "fps": 6, "loop": True},
        }
    if cfg.sheet_id == "story_npcs":
        return {
            "merchant_idle": {"row": 0, "from": 0, "to": 3, "fps": 1.4, "loop": True},
            "elder_idle": {"row": 1, "from": 0, "to": 3, "fps": 1.25, "loop": True},
        }
    return {"idle": {"row": 0, "from": 0, "to": cfg.cols - 1, "fps": 2, "loop": True}}


def _metadata(cfg: SheetConfig) -> dict:
    anchor = {"x": cfg.cell_w // 2, "y": cfg.cell_h // 2 if cfg.anchor_mode == "center" else cfg.cell_h - 4}
    return {
        "image": cfg.filename,
        "cell_w": cfg.cell_w,
        "cell_h": cfg.cell_h,
        "cols": cfg.cols,
        "rows": cfg.rows,
        "anchor": anchor,
        "anchor_mode": cfg.anchor_mode,
        "animations": _animations(cfg),
        "palette_id": "maximus_dark_roman_v1",
        "scale": 1,
    }


def normalize_sheet(cfg: SheetConfig) -> None:
    path = SPRITES / cfg.filename
    source = Image.open(path).convert("RGBA")
    out = Image.new("RGBA", (cfg.cols * cfg.cell_w, cfg.rows * cfg.cell_h), (0, 0, 0, 0))
    meta = _metadata(cfg)
    anchor_x = int(meta["anchor"]["x"])
    anchor_y = int(meta["anchor"]["y"])

    for row in range(cfg.rows):
        for col in range(cfg.cols):
            cell = _sample_cell(source, cfg, col, row)
            normalized = _normalized_cell(cell, cfg, anchor_x, anchor_y)
            out.alpha_composite(normalized, (col * cfg.cell_w, row * cfg.cell_h))

    out.save(path)
    (path.with_suffix(".json")).write_text(json.dumps(meta, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"normalized {path.relative_to(ROOT)}")


def main() -> None:
    for cfg in SHEETS:
        normalize_sheet(cfg)


if __name__ == "__main__":
    main()
