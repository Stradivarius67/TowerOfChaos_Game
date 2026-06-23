#!/usr/bin/env python3
"""Генерация живописных parallax-слоёв задников по темам (этап графики B.7).

Заменяет код-вектор задники (_draw_*_backdrop в LevelView) на нарисованные
силуэты с атмосферной перспективой: на тему — два слоя (far/near), которые в
игре скроллятся с разной скоростью (Parallax2D). Дальний слой мельче, выше,
размытее и десатурирован; ближний — крупнее, ниже, контрастнее (методичка
environment-design). Небо рисует код (градиент), здесь — только силуэты.

Силуэты бесшовны по горизонтали (структуры не пересекают края, фон прозрачный),
поэтому Parallax2D.repeat_size повторяет их без швов.

    python3 tools/gen_parallax.py
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
import math

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "backgrounds" / "parallax"
W, H = 1024, 560  # ширина (тайлится) × высота слоя

# Палитры тем: (силуэт_тёмный, силуэт_светлый/рим, занятость). День (двор) светлее.
PALETTE = {
	"catacomb":    ((42, 38, 64), (74, 68, 104)),
	"barracks":    ((58, 44, 30), (96, 74, 46)),
	"gardens":     ((34, 56, 30), (60, 96, 52)),
	"observatory": ((26, 44, 68), (52, 86, 120)),
	"sanctum":     ((52, 26, 70), (102, 54, 130)),
	"crypt":       ((24, 56, 54), (52, 110, 104)),
	"aqueduct":    ((30, 50, 70), (70, 110, 150)),
	"forge":       ((70, 32, 16), (150, 70, 30)),
	"outskirts":   ((40, 30, 34), (84, 64, 60)),
	"courtyard":   ((150, 134, 100), (210, 196, 158)),  # день — светлый камень
	"orc_palace":  ((74, 22, 28), (150, 50, 56)),
}
# тема → мотив структуры
MOTIF = {
	"catacomb": "arches", "barracks": "arches", "observatory": "arches",
	"sanctum": "arches", "crypt": "arches", "aqueduct": "arches",
	"courtyard": "arches", "gardens": "trees", "outskirts": "houses",
	"forge": "pipes", "orc_palace": "pagoda",
}


def _grad_fill(draw, box, top, bot):
	x0, y0, x1, y1 = box
	for y in range(int(y0), int(y1)):
		t = (y - y0) / max(1, (y1 - y0))
		c = tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3))
		draw.line([(x0, y), (x1, y)], fill=c + (255,))


def arches(d, dark, lite, base_y, scale, n):
	step = W // n
	cw = int(step * 0.62 * scale)
	for k in range(n + 1):
		cx = k * step + step // 2
		col_h = int((150 + (k * 53 % 70)) * scale)
		top = base_y - col_h
		# колонна
		d.rectangle([cx - cw // 2, top, cx + cw // 2, base_y], fill=dark + (255,))
		# арка между колоннами
		if k < n:
			ncx = cx + step
			d.arc([cx, top - cw, ncx, top + cw], 180, 360, fill=dark + (255,), width=max(2, int(cw * 0.5)))
		# капитель + рим-свет сверху
		d.rectangle([cx - cw, top - 8, cx + cw, top], fill=lite + (255,))


def trees(d, dark, lite, base_y, scale, n):
	step = W // n
	for k in range(n + 1):
		# равномерный ритм + лёгкая вариация (не хаос): centred + малый джиттер
		cx = k * step + step // 2 + ((k * 37) % 22 - 11)
		th = int((180 + (k * 41 % 90)) * scale)
		top = base_y - th
		d.rectangle([cx - int(7 * scale), top, cx + int(7 * scale), base_y], fill=dark + (255,))
		# крона — несколько кругов
		for j in range(5):
			r = int((34 - j * 3) * scale)
			ox = (j * 53 % 40) - 20
			oy = top + int(j * 16 * scale)
			d.ellipse([cx + ox - r, oy - r, cx + ox + r, oy + r], fill=dark + (255,))
		d.ellipse([cx - 14, top - 10, cx + 6, top + 10], fill=lite + (255,))


def houses(d, dark, lite, base_y, scale, n):
	step = W // n
	for k in range(n + 1):
		x = k * step + 6 + ((k * 29) % 14) # равномерно + малый сдвиг
		hw = int((150 + (k * 31 % 60)) * scale)
		hh = int((90 + (k * 47 % 70)) * scale)
		top = base_y - hh
		d.rectangle([x, top, x + hw, base_y], fill=dark + (255,))
		# двускатная крыша
		d.polygon([(x - 8, top), (x + hw // 2, top - int(34 * scale)), (x + hw + 8, top)], fill=lite + (255,))
		# башня иногда
		if k % 3 == 0:
			tw = int(36 * scale)
			d.rectangle([x + hw // 2 - tw // 2, top - int(120 * scale), x + hw // 2 + tw // 2, base_y], fill=dark + (255,))


def pipes(d, dark, lite, base_y, scale, n):
	step = W // n
	for k in range(n + 1):
		cx = k * step + step // 2
		pw = int((40 + (k * 23 % 30)) * scale)
		ph = int((160 + (k * 61 % 110)) * scale)
		top = base_y - ph
		d.rectangle([cx - pw // 2, top, cx + pw // 2, base_y], fill=dark + (255,))
		# обод трубы (рим)
		d.rectangle([cx - pw // 2 - 4, top, cx + pw // 2 + 4, top + 10], fill=lite + (255,))
		# отблеск горна у основания
		d.ellipse([cx - pw, base_y - 24, cx + pw, base_y + 24], fill=lite + (120,))


def pagoda(d, dark, lite, base_y, scale, n):
	step = W // n
	for k in range(n + 1):
		cx = k * step + step // 2
		tiers = 3
		bh = int(46 * scale)
		for t in range(tiers):
			ty = base_y - t * bh - bh
			tw = int((150 - t * 34) * scale)
			# крыша-навес
			d.polygon([(cx - tw, ty + bh), (cx - tw - 14, ty + bh - 6),
				(cx, ty), (cx + tw + 14, ty + bh - 6), (cx + tw, ty + bh)], fill=dark + (255,))
			d.line([(cx - tw, ty + bh), (cx + tw, ty + bh)], fill=lite + (255,), width=3)
		d.rectangle([cx - int(16 * scale), base_y - bh, cx + int(16 * scale), base_y], fill=dark + (255,))


DRAW = {"arches": arches, "trees": trees, "houses": houses, "pipes": pipes, "pagoda": pagoda}

# foreground-тип по мотиву: органика → лозы, прочее → цепи/корни
FG_TYPE = {"trees": "vines", "houses": "vines"}


def foreground(theme):
	"""Свисающие сверху элементы (лозы/цепи) — редкие, полупрозрачные, скроллят
	быстрее камеры («я прохожу мимо»). Только верхняя полоса кадра, по краям."""
	dark, lite = PALETTE[theme]
	fg = Image.new("RGBA", (W, 300), (0, 0, 0, 0))
	d = ImageDraw.Draw(fg)
	kind = FG_TYPE.get(MOTIF[theme], "chains")
	# равномерный ритм по ширине (равные интервалы + лёгкий джиттер), не хаос
	fn = 5
	xs = [int((i + 0.5) * W / fn) + ((i * 41) % 30 - 15) for i in range(fn)]
	for i, x in enumerate(xs):
		ln = 120 + (i * 53 % 130)
		if kind == "vines":
			# лоза: волнистая линия + листья
			pts = [(x + int(math.sin(t * 0.08) * 16), t) for t in range(0, ln, 4)]
			d.line(pts, fill=dark + (255,), width=6)
			for t in range(20, ln, 26):
				ly = t
				lx = x + int(math.sin(t * 0.08) * 16)
				d.ellipse([lx - 14, ly - 8, lx + 2, ly + 8], fill=dark + (255,))
				d.ellipse([lx - 2, ly - 8, lx + 14, ly + 8], fill=lite + (200,))
		else:
			# цепь: чередующиеся звенья
			for t in range(0, ln, 18):
				d.ellipse([x - 7, t, x + 7, t + 16], outline=lite + (220,), width=4)
				d.ellipse([x - 4, t + 9, x + 4, t + 25], outline=dark + (255,), width=4)
	fg = fg.filter(ImageFilter.GaussianBlur(0.6))
	return fg


def make_layer(theme, far):
	dark, lite = PALETTE[theme]
	img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)
	motif = DRAW[MOTIF[theme]]
	if far:
		# дальний: выше, мельче, реже
		motif(d, dark, lite, int(H * 0.82), 0.62, 5)
		img = img.filter(ImageFilter.GaussianBlur(3.2))
		# атмосферная десатурация дальнего слоя
		img = Image.blend(img, _desaturate(img), 0.5)
		img.putalpha(img.getchannel("A").point(lambda a: int(a * 0.7)))
	else:
		# ближний: ниже, крупнее, плотнее, легче блюр
		motif(d, dark, lite, int(H * 0.98), 1.0, 4)
		img = img.filter(ImageFilter.GaussianBlur(1.1))
	return img


def _desaturate(img):
	g = img.convert("L").convert("RGBA")
	g.putalpha(img.getchannel("A"))
	return g


def main():
	OUT.mkdir(parents=True, exist_ok=True)
	for theme in PALETTE:
		make_layer(theme, True).save(OUT / f"{theme}_far.png")
		make_layer(theme, False).save(OUT / f"{theme}_near.png")
		foreground(theme).save(OUT / f"{theme}_fg.png")
		print("wrote", theme)


if __name__ == "__main__":
	main()
