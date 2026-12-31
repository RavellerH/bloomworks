"""Draws the mouse pointers: python tools/make_cursors.py -> assets/ui/cursors/*.png (128 px; Pointer scales them)."""
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[1] / "assets/ui/cursors"
K = 8                      # drawn eight times as large as 128
PLUM, CREAM, SHADE = (74, 48, 104, 255), (255, 249, 236, 255), (222, 205, 236, 255)
LILAC, LILAC_SHADE, GOLD = (178, 150, 228, 255), (142, 112, 200, 255), (246, 196, 92, 255)
S = 128 * K


def mask():
	im = Image.new("L", (S, S))
	return im, ImageDraw.Draw(im)


def bar(d, a, b, r):
	"""A rounded stroke from a to b."""
	a, b, r = [v * K for v in a], [v * K for v in b], r * K
	d.line([*a, *b], fill=255, width=int(r * 2))
	for p in (a, b):
		d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=255)


def grown(m, by):
	return m.filter(ImageFilter.GaussianBlur(by * K / 2)).point(lambda v: 255 if v > 14 else 0)


def shape(im, m, fill, shade, line=3.6):
	"""Outline, fill, and a soft shade along the lower right."""
	im.paste(PLUM, mask=grown(m, line))
	im.paste(fill, mask=m)
	lit = ImageChops.offset(m, -5 * K, -5 * K).filter(ImageFilter.GaussianBlur(3 * K))
	im.paste(shade, mask=ImageChops.multiply(m, ImageChops.invert(lit)))


def star(im, x, y, r):
	from math import cos, pi, sin
	m, d = mask()
	d.polygon([((x + cos(i * pi / 4 - pi / 2) * r * (1 if i % 2 == 0 else 0.36)) * K, (y + sin(i * pi / 4 - pi / 2) * r * (1 if i % 2 == 0 else 0.36)) * K) for i in range(8)], fill=255)
	im.paste(PLUM, mask=grown(m, 3.2))
	im.paste(GOLD, mask=m)


def finger_lines(im, lines):
	m, d = mask()
	for a, b in lines:
		bar(d, a, b, 1.4)
	im.paste(PLUM, mask=m)


def cuff(im, x0, x1, y):
	m, d = mask()
	d.rounded_rectangle([x0 * K, y * K, x1 * K, (y + 19) * K], 7 * K, fill=255)
	shape(im, m, LILAC, LILAC_SHADE)
	star(im, (x0 + x1) / 2, y + 9.5, 7)


def save(im, name):
	OUT.mkdir(parents=True, exist_ok=True)
	im.resize((128, 128), Image.LANCZOS).save(OUT / f"{name}.png")


def arrow():
	im = Image.new("RGBA", (S, S))
	m, d = mask()
	d.polygon([(v[0] * K, v[1] * K) for v in [(12, 10), (92, 60), (55, 68), (36, 102)]], fill=255)
	m = m.filter(ImageFilter.GaussianBlur(2.2 * K)).point(lambda v: 255 if v > 118 else 0)
	shape(im, m, CREAM, SHADE)
	star(im, 82, 92, 17)
	save(im, "arrow")


def point():
	im = Image.new("RGBA", (S, S))
	cuff(im, 40, 94, 101)
	m, d = mask()
	bar(d, (46, 17), (46, 70), 9)
	bar(d, (63, 53), (63, 72), 8.5)
	bar(d, (79, 57), (79, 74), 8)
	bar(d, (93, 64), (92, 78), 7)
	bar(d, (24, 66), (42, 88), 8)
	d.rounded_rectangle([37 * K, 62 * K, 99 * K, 104 * K], 15 * K, fill=255)
	shape(im, m, CREAM, SHADE)
	finger_lines(im, [((55, 56), (55, 72)), ((71, 58), (71, 73)), ((86, 63), (86, 75))])
	save(im, "point")


def hold():
	im = Image.new("RGBA", (S, S))
	cuff(im, 38, 92, 96)
	m, d = mask()
	bar(d, (40, 48), (40, 64), 9)
	bar(d, (57, 42), (57, 62), 9)
	bar(d, (74, 44), (74, 64), 8.5)
	bar(d, (89, 51), (89, 68), 7.5)
	bar(d, (26, 66), (42, 78), 8.5)
	d.rounded_rectangle([31 * K, 54 * K, 97 * K, 99 * K], 17 * K, fill=255)
	shape(im, m, CREAM, SHADE)
	finger_lines(im, [((48.5, 46), (48.5, 63)), ((65.5, 46), (65.5, 63)), ((81.5, 50), (81.5, 65)), ((32, 71), (47, 80))])
	save(im, "hold")


def open_hand():
	im = Image.new("RGBA", (S, S))
	cuff(im, 38, 92, 102)
	m, d = mask()
	bar(d, (37, 28), (42, 66), 8.5)
	bar(d, (57, 18), (58, 62), 8.5)
	bar(d, (77, 24), (74, 64), 8.5)
	bar(d, (95, 40), (89, 70), 7.5)
	bar(d, (17, 62), (40, 86), 8.5)
	d.rounded_rectangle([33 * K, 58 * K, 97 * K, 105 * K], 17 * K, fill=255)
	shape(im, m, CREAM, SHADE)
	save(im, "open")


arrow()
point()
hold()
open_hand()
