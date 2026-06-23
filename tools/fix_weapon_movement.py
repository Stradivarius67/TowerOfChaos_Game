#!/usr/bin/env python3
"""Убрать кривую процедурную накладку оружия из РЯДОВ ДВИЖЕНИЯ листов оружия.

Проблема: gen_weapon_animation_sheets рисовал процедурное оружие поверх героя на
всех рядах. В idle/run/jump оно висит оторванным («оружие как отдельный спрайт»)
и даёт артефакты при беге. Ряд атаки (3) уже заменён качественным AI-артом
(apply_gpt_art_pass), поэтому распознать оружие можно по атаке.

Фикс: ряды движения {0,1,2,4,5,6,7} берём из базового героя (цельная живопись),
ряд 3 (атака) оставляем как есть. Идемпотентно.

    python3 tools/fix_weapon_movement.py
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SPRITES = ROOT / "assets" / "sprites"
CELL = 256
WEAPONS = ("gladius", "spear", "greatsword", "daggers")
MOVE_ROWS = (0, 1, 2, 4, 5, 6, 7)  # всё, кроме 3 (атака — AI-арт)


def main() -> None:
	base = Image.open(SPRITES / "hero-spritesheet.png").convert("RGBA")
	for w in WEAPONS:
		path = SPRITES / f"hero-{w}-spritesheet.png"
		sheet = Image.open(path).convert("RGBA")
		for r in MOVE_ROWS:
			region = (0, r * CELL, sheet.width, (r + 1) * CELL)
			sheet.paste((0, 0, 0, 0), region)
			sheet.alpha_composite(base.crop(region), (0, r * CELL))
		sheet.save(path)
		print("fixed movement rows ->", path)


if __name__ == "__main__":
	main()
