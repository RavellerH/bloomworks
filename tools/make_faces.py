# Paints the masks for the witch's make-up, freckles and marks (scripts/player/witch_face.gd dyes them):
#   python tools/make_faces.py
# They lie over her face's own 1024 picture; places below are in 32nds of it. Her right eye is at
# (11, 17.3), her left at (21, 17.3), her mouth from (14.5, 24) to (17.6, 24).
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "characters", "face")
BIG = 2     # drawn at twice the size, then brought down
U = 32 * BIG


def mask(draw, blur=0.0, mirror=True, strength=1.0):
	im = Image.new("L", (1024 * BIG, 1024 * BIG), 0)
	draw(ImageDraw.Draw(im))
	if blur:
		im = im.filter(ImageFilter.GaussianBlur(blur * U))
	if mirror:
		im = Image.fromarray(np.maximum(im, im.transpose(Image.FLIP_LEFT_RIGHT)))
	return im.point(lambda v: int(v * strength))


def over(*ims):
	out = np.asarray(ims[0])
	for im in ims[1:]:
		out = np.maximum(out, np.asarray(im))
	return Image.fromarray(out)


def ball(d, x, y, rx, ry=None, v=255):
	ry = ry or rx
	d.ellipse(((x - rx) * U, (y - ry) * U, (x + rx) * U, (y + ry) * U), fill=v)


def shape(d, points, v=255):
	d.polygon([(x * U, y * U) for x, y in points], fill=v)


def curve(points, n=24):
	"""A smooth line through the points (Catmull-Rom)."""
	p = [points[0]] + list(points) + [points[-1]]
	out = []
	for i in range(1, len(p) - 2):
		for k in range(n):
			t = k / n
			out.append(tuple(0.5 * (2 * p[i][a] + (p[i + 1][a] - p[i - 1][a]) * t + (2 * p[i - 1][a] - 5 * p[i][a] + 4 * p[i + 1][a] - p[i + 2][a]) * t * t
				+ (3 * p[i][a] - p[i - 1][a] - 3 * p[i + 1][a] + p[i + 2][a]) * t ** 3) for a in (0, 1)))
	return out + [points[-1]]


def star(d, x, y, r, inner=0.42, points=5, turn=-90):
	shape(d, [(x + math.cos(math.radians(turn + k * 180 / points)) * r * (inner if k % 2 else 1), y + math.sin(math.radians(turn + k * 180 / points)) * r * (inner if k % 2 else 1)) for k in range(points * 2)])


LID = [(8.3, 17.3), (9.0, 16.5), (10.0, 16.0), (11.2, 15.8), (12.4, 16.0), (13.3, 16.7)]


def lid(rise, outer=0.0):
	top = [(x - outer * max(0, 11 - x) / 2.7, y - rise * math.sin(math.pi * min(1, 0.25 + 0.75 * (k + 0.6) / 6.2))) for k, (x, y) in enumerate(LID)]
	return curve(top) + curve(LID)[::-1] + [(13.0, 18.0), (9.0, 18.0)]


def freckles(n, seed, spread):
	def draw(d):
		r = random.Random(seed)
		for _ in range(n):
			x = 16 + r.gauss(0, 1) * spread
			y = 20.9 + abs(x - 16) * -0.10 + r.gauss(0, 0.55)
			ball(d, x, y, r.uniform(0.055, 0.125), v=r.randint(150, 255))
	return draw


MASKS = {
	"blush_soft": lambda: mask(lambda d: ball(d, 10.4, 20.6, 1.35, 0.75), 0.55, strength=0.9),
	"blush_sun": lambda: over(mask(lambda d: ball(d, 11.0, 20.3, 1.6, 0.5), 0.5, strength=0.95), mask(lambda d: ball(d, 16, 20.6, 3.6, 0.32), 0.42, False, 0.9)),
	"blush_doll": lambda: mask(lambda d: ball(d, 10.3, 20.9, 0.95, 0.85), 0.14, strength=0.75),
	"blush_drawn": lambda: mask(lambda d: [d.line([((9.4 + k * 0.62 + 0.22) * U, 20.2 * U), ((9.4 + k * 0.62 - 0.12) * U, 21.0 * U)], fill=255, width=int(0.13 * U)) for k in range(4)], 0.02),
	"lids_soft": lambda: mask(lambda d: shape(d, lid(1.15)), 0.28, strength=0.9),
	"lids_smoky": lambda: over(mask(lambda d: shape(d, lid(1.5, 0.7)), 0.30), mask(lambda d: d.line([(x * U, y * U) for x, y in curve([(8.6, 17.9), (9.8, 18.75), (11.4, 19.0), (12.8, 18.6)])], fill=255, width=int(0.32 * U)), 0.14, strength=0.8)),
	"lids_wing": lambda: mask(lambda d: shape(d, curve([(7.05, 15.7), (8.0, 16.1), (9.2, 15.75), (10.4, 15.3), (12.4, 15.45)]) + curve([(12.4, 16.2), (10.2, 16.5), (8.9, 17.4), (8.3, 17.5), (7.05, 15.7)])), 0.03),
	"lids_under": lambda: mask(lambda d: d.line([(x * U, y * U) for x, y in curve([(8.6, 18.1), (9.8, 18.95), (11.4, 19.2), (12.9, 18.75)])], fill=255, width=int(0.55 * U)), 0.22, strength=0.95),
	"lips_tint": lambda: mask(lambda d: ball(d, 16, 24.1, 1.0, 0.30), 0.20, False, 0.85),
	"lips_full": lambda: mask(lambda d: shape(d, curve([(14.45, 24.0), (15.3, 23.62), (15.75, 23.45), (16, 23.56), (16.25, 23.45), (16.7, 23.62), (17.55, 24.0)]) + curve([(17.55, 24.0), (16.8, 24.62), (16, 24.82), (15.2, 24.62), (14.45, 24.0)])), 0.05, False),
	"lips_heart": lambda: mask(lambda d: shape(d, curve([(15.1, 23.95), (15.45, 23.5), (15.8, 23.42), (16, 23.6), (16.2, 23.42), (16.55, 23.5), (16.9, 23.95)]) + curve([(16.9, 23.95), (16.5, 24.5), (16, 24.72), (15.5, 24.5), (15.1, 23.95)])), 0.05, False),
	"freckles_few": lambda: mask(freckles(34, 5, 3.0), 0.012, False),
	"freckles_many": lambda: mask(freckles(120, 9, 4.1), 0.012, False),
	"mark_eye": lambda: mask(lambda d: ball(d, 22.7, 19.75, 0.13), 0.012, False),
	"mark_lip": lambda: mask(lambda d: ball(d, 18.05, 24.75, 0.12), 0.012, False),
	"mark_stars": lambda: mask(lambda d: [star(d, 9.0, 20.4, 0.42), star(d, 10.1, 20.95, 0.30), star(d, 11.05, 21.05, 0.2)], 0.012),
	"mark_moon": lambda: mask(lambda d: [ball(d, 16, 11.6, 0.95), ball(d, 16, 11.25, 0.82, v=0), star(d, 16, 11.15, 0.36, 0.3, 4)], 0.012, False),
	"mark_tears": lambda: mask(lambda d: [ball(d, 11.0, 20.0, 0.16), ball(d, 11.0, 20.6, 0.13), ball(d, 11.0, 21.1, 0.10)], 0.012),
	"mark_leaf": lambda: mask(lambda d: [shape(d, curve([(9.0 + math.cos(a) * 0.1, 20.9 + math.sin(a) * 0.1), (9.0 + math.cos(a) * 0.65 - math.sin(a) * 0.24, 20.9 + math.sin(a) * 0.65 + math.cos(a) * 0.24), (9.0 + math.cos(a) * 1.25, 20.9 + math.sin(a) * 1.25)]) + curve([(9.0 + math.cos(a) * 1.25, 20.9 + math.sin(a) * 1.25), (9.0 + math.cos(a) * 0.65 + math.sin(a) * 0.24, 20.9 + math.sin(a) * 0.65 - math.cos(a) * 0.24), (9.0 + math.cos(a) * 0.1, 20.9 + math.sin(a) * 0.1)])) for a in (-0.75, 0.05, 0.85)], 0.012),
}

os.makedirs(OUT, exist_ok=True)
for name, make in MASKS.items():
	make().resize((1024, 1024), Image.LANCZOS).save(os.path.join(OUT, name + ".png"), optimize=True)
	print(name)
