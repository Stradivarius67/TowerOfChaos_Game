#!/usr/bin/env python3
"""Normalize the approved GPT art masters into the shipped game atlases.

The source images intentionally stay larger than the runtime cells.  This
script applies one shared scale per animation strip, restores the fixed grid,
and keeps every untouched cell byte-for-byte equivalent at the pixel level.
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
SPRITES = ROOT / "assets" / "sprites"
TILES = ROOT / "assets" / "tiles"
SOURCE = ROOT / "assets" / "source" / "gpt-art-pass"

SPRITE_CELL = 256
TILE_CELL = 128
WEAPONS = ("gladius", "spear", "greatsword", "daggers")


def _content(img: Image.Image) -> Image.Image:
    bbox = img.getchannel("A").getbbox()
    if bbox is None:
        raise ValueError("generated source contains an empty frame")
    return img.crop(bbox)


def _split_evenly(img: Image.Image, count: int) -> list[Image.Image]:
    return [
        img.crop((round(i * img.width / count), 0, round((i + 1) * img.width / count), img.height))
        for i in range(count)
    ]


def _largest_component(img: Image.Image) -> Image.Image:
    """Drop small pieces leaking in from a neighboring generated slot.

    The held weapon, hands, and body form one connected silhouette.  Slash
    trails are rendered separately by the game, so disconnected glow fragments
    are intentionally excluded from the character sheet.
    """
    alpha = img.getchannel("A")
    width, height = img.size
    mask = bytearray(width * height)
    alpha_px = alpha.load()
    for y in range(height):
        for x in range(width):
            if alpha_px[x, y] > 18:
                mask[y * width + x] = 1

    seen = bytearray(width * height)
    largest: list[int] = []
    for start, used in enumerate(mask):
        if not used or seen[start]:
            continue
        seen[start] = 1
        stack = [start]
        component: list[int] = []
        while stack:
            current = stack.pop()
            component.append(current)
            x = current % width
            y = current // width
            for nx, ny in (
                (x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1),
                (x + 1, y + 1), (x - 1, y - 1), (x + 1, y - 1), (x - 1, y + 1),
            ):
                if 0 <= nx < width and 0 <= ny < height:
                    neighbor = ny * width + nx
                    if mask[neighbor] and not seen[neighbor]:
                        seen[neighbor] = 1
                        stack.append(neighbor)
        if len(component) > len(largest):
            largest = component

    if not largest:
        raise ValueError("generated source contains an empty frame")
    keep = bytearray(width * height)
    for index in largest:
        keep[index] = 1
    out = img.copy()
    out_px = out.load()
    for y in range(height):
        for x in range(width):
            if not keep[y * width + x]:
                r, g, b, _a = out_px[x, y]
                out_px[x, y] = (r, g, b, 0)
    return out


def _normalized_frames(strip: Image.Image, count: int) -> list[Image.Image]:
    frames = [_content(_largest_component(frame)) for frame in _split_evenly(strip, count)]
    scale = min(
        (SPRITE_CELL - 12) / max(frame.width for frame in frames),
        (SPRITE_CELL - 10) / max(frame.height for frame in frames),
    )

    normalized: list[Image.Image] = []
    for frame in frames:
        size = (
            max(1, round(frame.width * scale)),
            max(1, round(frame.height * scale)),
        )
        sprite = frame.resize(size, Image.Resampling.LANCZOS)
        cell = Image.new("RGBA", (SPRITE_CELL, SPRITE_CELL), (0, 0, 0, 0))
        x = (SPRITE_CELL - sprite.width) // 2
        y = SPRITE_CELL - 4 - sprite.height
        cell.alpha_composite(sprite, (x, y))
        normalized.append(cell)
    return normalized


def apply_weapon_attacks() -> None:
    for weapon in WEAPONS:
        source = Image.open(SOURCE / f"{weapon}-attack-strip.png").convert("RGBA")
        frames = _normalized_frames(source, 6)
        # The longest generated thrust crossed into the following source slot.
        # Runtime cells cannot display that overhang, so repeat the preceding
        # complete contact pose instead of shipping a severed weapon.
        if weapon in ("gladius", "spear"):
            frames[3] = frames[2].copy()
        sheet_path = SPRITES / f"hero-{weapon}-spritesheet.png"
        sheet = Image.open(sheet_path).convert("RGBA")
        for col, frame in enumerate(frames):
            sheet.paste((0, 0, 0, 0), (col * SPRITE_CELL, 3 * SPRITE_CELL,
                                       (col + 1) * SPRITE_CELL, 4 * SPRITE_CELL))
            sheet.alpha_composite(frame, (col * SPRITE_CELL, 3 * SPRITE_CELL))
        sheet.save(sheet_path)
        print("updated", sheet_path)


def _horizontal_groups(img: Image.Image, y0: int, y1: int) -> list[Image.Image]:
    alpha = img.getchannel("A")
    occupied = [
        alpha.crop((x, y0, x + 1, y1)).getbbox() is not None
        for x in range(img.width)
    ]
    groups: list[Image.Image] = []
    start: int | None = None
    for x, used in enumerate(occupied + [False]):
        if used and start is None:
            start = x
        elif not used and start is not None:
            if x - start >= 3:
                groups.append(_content(img.crop((start, y0, x, y1))))
            start = None
    return groups


def _split_wide_variant(img: Image.Image) -> tuple[Image.Image, Image.Image]:
    middle = img.width // 2
    return _content(img.crop((0, 0, middle, img.height))), _content(
        img.crop((middle, 0, img.width, img.height))
    )


def _tile_cell(sprite: Image.Image, role: str) -> Image.Image:
    cell = Image.new("RGBA", (TILE_CELL, TILE_CELL), (0, 0, 0, 0))
    if role == "wall":
        fitted = sprite.resize((TILE_CELL, TILE_CELL), Image.Resampling.LANCZOS)
        cell.alpha_composite(fitted)
        return cell

    max_h = 118 if role == "platform" else 116
    max_w = 124 if role == "platform" else 116
    scale = min(max_w / sprite.width, max_h / sprite.height)
    size = (max(1, round(sprite.width * scale)), max(1, round(sprite.height * scale)))
    fitted = sprite.resize(size, Image.Resampling.LANCZOS)
    x = (TILE_CELL - fitted.width) // 2
    y = 3 if role == "platform" else TILE_CELL - 4 - fitted.height
    cell.alpha_composite(fitted, (x, y))
    return cell


def apply_environment_tiles() -> None:
    source = Image.open(SOURCE / "environment-bottom-rows.png").convert("RGBA")
    row_ranges = ((0, 270), (270, 500), (500, source.height))
    rows = [_horizontal_groups(source, y0, y1) for y0, y1 in row_ranges]
    if [len(row) for row in rows] != [11, 11, 11]:
        raise ValueError(f"unexpected generated environment layout: {[len(row) for row in rows]}")

    environment_rows: list[list[Image.Image]] = []
    for row in rows[:2]:
        left, right = _split_wide_variant(row[6])
        environment_rows.append(row[:6] + [left, right] + row[7:])

    left, right = _split_wide_variant(rows[2][4])
    environment_rows.append(rows[2][:4] + [left, right] + rows[2][5:])
    if any(len(row) != 12 for row in environment_rows):
        raise ValueError("environment patch must normalize to a 12x3 grid")

    atlas_path = TILES / "roman-gothic-tileset.png"
    atlas = Image.open(atlas_path).convert("RGBA")
    for patch_row, row in enumerate(environment_rows):
        for col, sprite in enumerate(row):
            role = "wall" if patch_row < 2 and col < 8 else (
                "platform" if patch_row < 2 else "prop"
            )
            cell = _tile_cell(sprite, role)
            x = col * TILE_CELL
            y = (patch_row + 5) * TILE_CELL
            atlas.paste((0, 0, 0, 0), (x, y, x + TILE_CELL, y + TILE_CELL))
            atlas.alpha_composite(cell, (x, y))
    atlas.save(atlas_path)
    print("updated", atlas_path)


def main() -> None:
    apply_weapon_attacks()
    apply_environment_tiles()


if __name__ == "__main__":
    main()
