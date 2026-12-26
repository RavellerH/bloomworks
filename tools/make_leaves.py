# A spray of leaves for the crowns of trees and bushes (TreeKit, forest_leaf.gdshader): assets/textures/leaves.png.
# Red is how light it is (ribs, the fold down the middle, what lies underneath), green how yellow each leaf has gone,
# blue how thin it is there; alpha cuts it out.
# Run: python tools/make_leaves.py
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "assets" / "textures" / "leaves.png"
N = 1024
rng = random.Random(11)
pic = np.zeros((N, N, 4), np.float32)
pic[..., 0] = 0.42
pic[..., 1] = 0.5
pic[..., 2] = 0.5
yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)


def leaf(x, y, turn, long, tone, dry, seed):
	c, s = math.cos(turn), math.sin(turn)
	r = int(long * 1.15)
	y0, y1, x0, x1 = max(int(y) - r, 4), min(int(y) + r, N - 4), max(int(x) - r, 4), min(int(x) + r, N - 4)
	if y1 <= y0 or x1 <= x0:
		return
	X, Y = xx[y0:y1, x0:x1] - x, yy[y0:y1, x0:x1] - y
	u = (X * c + Y * s) / long
	v = (-X * s + Y * c) / long + 0.10 * np.sin(u * 2.2 + seed) * (1 - u * u)
	t = np.clip((u + 1) / 2, 0, 1)
	half = 0.40 * np.power(np.maximum(np.sin(math.pi * np.power(t, 0.78)), 0), 0.85) * (1 - 0.25 * t)
	half = half * (1 + 0.045 * np.abs(np.sin(u * 21 + seed)))
	inside = (np.abs(u) < 1) & (np.abs(v) < half)
	stalk = (u > -1.28) & (u <= -0.9) & (np.abs(v) < 0.016)
	side = v / np.maximum(half, 1e-3)
	light = tone + 0.10 * np.sign(v) * np.minimum(np.abs(side) * 3, 1) - 0.13 * np.abs(side) ** 2
	ribs = np.abs(((u * 5.2 - np.abs(v) * 6.5 + 40) % 1.0) - 0.5)
	light = light + 0.10 * (ribs < 0.07) * (np.abs(side) < 0.85) - 0.05 * (ribs > 0.38)
	light = np.where(np.abs(v) < 0.018, tone + 0.22, light)
	thin = np.clip(0.35 + 0.5 * np.abs(side), 0, 1)
	# what it lies on is in its shade
	shade = (np.abs(u - 0.05) < 1.08) & (np.abs(v - 0.05) < half + 0.09)
	block = pic[y0:y1, x0:x1]
	block[..., 0] = np.where(shade & ~inside, block[..., 0] * 0.80, block[..., 0])
	for k, val in enumerate((light, dry + 0.12 * np.abs(side), thin)):
		block[..., k] = np.where(inside | stalk, np.clip(val, 0, 1), block[..., k])
	block[..., 3] = np.where(inside | stalk, 1, block[..., 3])


def twig(a, b, wide):
	d = np.array([b[0] - a[0], b[1] - a[1]], np.float32)
	t = np.clip(((xx - a[0]) * d[0] + (yy - a[1]) * d[1]) / (d @ d), 0, 1)
	near = np.hypot(xx - a[0] - d[0] * t, yy - a[1] - d[1] * t) < wide * (1.2 - 0.7 * t)
	for k, val in enumerate((0.16, 0.9, 0.0, 1.0)):
		pic[..., k] = np.where(near, val, pic[..., k])


mid = N / 2
ends = []
for i in range(105):          # what's behind
	a = i * 2.39996 + rng.uniform(-0.3, 0.3)
	d = math.sqrt((i + 0.5) / 105) * N * 0.39
	turn = a + rng.uniform(-1.1, 1.1)
	leaf(mid + math.cos(a) * d, mid + math.sin(a) * d, turn, rng.uniform(58, 80), rng.uniform(0.20, 0.44), rng.uniform(0.2, 0.7), i * 0.9)
for i in range(7):
	a = i * math.tau / 7 + rng.uniform(-0.25, 0.25)
	d = rng.uniform(0.31, 0.38) * N
	end = (mid + math.cos(a) * d, mid + math.sin(a) * d)
	twig((mid, mid), end, 5)
	ends.append((a, end))
sprays = []
for a, end in ends:
	for k in range(9):
		t = 0.25 + 0.75 * k / 8
		side = -1 if k % 2 else 1
		x, y = mid + (end[0] - mid) * t, mid + (end[1] - mid) * t
		turn = a + side * rng.uniform(0.55, 1.05) * (1.05 - 0.8 * t * (k == 8))
		long = rng.uniform(56, 78) * (1.05 - 0.25 * t)
		sprays.append((x + math.cos(turn) * long, y + math.sin(turn) * long, turn, long))
rng.shuffle(sprays)
for i, (x, y, turn, long) in enumerate(sprays):
	f = i / len(sprays)
	leaf(x, y, turn, long, 0.30 + 0.38 * f + rng.uniform(-0.06, 0.06), rng.uniform(0.25, 0.75), i * 1.7)
im = Image.fromarray((np.clip(pic, 0, 1) * 255).astype(np.uint8), "RGBA").resize((512, 512), Image.LANCZOS)
im.save(OUT, optimize=True)
print(OUT.stat().st_size // 1024, "KB", "covers", round(float((np.array(im)[..., 3] > 115).mean()), 2))
