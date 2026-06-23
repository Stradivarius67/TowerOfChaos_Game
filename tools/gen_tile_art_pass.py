#!/usr/bin/env python3
"""Процедурный clarity-пасс по СТАРЫМ рядам тайлов 0-4 (этап графики B.6).

Не заменяет AI-мастер-арт (декоративный кант/фризы рядов 5-7 так не получить),
но подтягивает старые тайлы по ЧЁТКОСТИ/КОНТРАСТУ/насыщенности ближе к новым:
autocontrast + contrast + color + unsharp по всему региону рядов 0-4 разом
(не по ячейкам — иначе на границах 128px появятся полосы-сетка).

Идемпотентен: исходные ряды 0-4 один раз бэкапятся в source, и каждый запуск
обрабатывает ИЗ бэкапа → атлас. Цвет всё равно унифицирует грейд-шейдер в игре,
здесь — только детализация.

    python3 tools/gen_tile_art_pass.py
"""
from pathlib import Path
from PIL import Image, ImageOps, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
ATLAS = ROOT / "assets" / "tiles" / "roman-gothic-tileset.png"
BACKUP = ROOT / "assets" / "source" / "tile-pass" / "rows0-4-original.png"
TILE = 128
OLD_ROWS = 5  # ряды 0..4 — старые (5,6,7 — gpt-art-pass, не трогаем)


def restyle(region: Image.Image) -> Image.Image:
	rgb = region.convert("RGB")
	rgb = ImageOps.autocontrast(rgb, cutoff=1)
	rgb = ImageEnhance.Contrast(rgb).enhance(1.16)
	rgb = ImageEnhance.Color(rgb).enhance(1.08)
	rgb = rgb.filter(ImageFilter.UnsharpMask(radius=2.2, percent=135, threshold=2))
	out = rgb.convert("RGBA")
	out.putalpha(region.getchannel("A"))
	return out


def main() -> None:
	atlas = Image.open(ATLAS).convert("RGBA")
	h = OLD_ROWS * TILE
	box = (0, 0, atlas.width, h)
	# один раз сохраняем пристину старых рядов
	if not BACKUP.exists():
		BACKUP.parent.mkdir(parents=True, exist_ok=True)
		atlas.crop(box).save(BACKUP)
		print("saved pristine backup", BACKUP)
	src = Image.open(BACKUP).convert("RGBA")
	atlas.paste(restyle(src), box)
	atlas.save(ATLAS)
	print("clarity-pass applied to rows 0-4 ->", ATLAS)


if __name__ == "__main__":
	main()
