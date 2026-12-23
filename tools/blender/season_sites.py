# What the town puts out for each season (scripts/town/season_view.gd): something by every door and a
# wreath on the lamp posts of the plaza. Built by make_sites.py; fronts face -Y.
import math
import random

from make_interiors import B, C, CLAY, GOLD, L, LEAF, LEAF2, MOSS, OAK, R, S, T, TAU, WALNUT

rng = random.Random(21)
PETALS = ["ff9cc6", "fff4e0", "c9b6ff", "ffb3d1"]
LEAVES = ["e08a3c", "c8553a", "e8b04a", "b9733a"]
SNOW = "f4f7ff"


def around(n, r, start=0.0):
	return [(math.cos(start + k * TAU / n) * r, math.sin(start + k * TAU / n) * r) for k in range(n)]


def glint(x, y, z, r, col="fff0b8*"):
	for a in range(4):
		t = a * math.pi / 4
		w = r if a % 2 == 0 else r * 0.62
		R((x - math.cos(t) * w, y, z - math.sin(t) * w), (x, y, z), 0.004, col, 5, r * 0.20)
		R((x + math.cos(t) * w, y, z + math.sin(t) * w), (x, y, z), 0.004, col, 5, r * 0.20)


def season_lantern():
	"""A paper lantern on a crook."""
	C(0.20, 0.15, 0.10, WALNUT, seg=10)
	R((0, 0, 0.05), (0, 0, 1.45), 0.030, OAK, 7)
	pts = [(0, 0, 1.45), (0.03, 0, 1.62), (0.14, 0, 1.70), (0.26, 0, 1.64), (0.30, 0, 1.54)]
	for a, b in zip(pts, pts[1:]):
		R(a, b, 0.024, OAK, 6)
	L([(0, 0), (0.08, 0), (0.17, 0.08), (0.19, 0.18), (0.17, 0.28), (0.08, 0.36), (0, 0.36)], "ffcf8a*", (0.30, 0, 1.10), seg=14)
	for z in (1.10, 1.45):
		C(0.09, 0.09, 0.03, "a8434a", (0.30, 0, z), seg=12)
	for k in range(3):
		T([0.165, 0.192, 0.165][k], 0.005, "e0804a", (0.30, 0, 1.19 + 0.09 * k), seg=16)
	R((0.30, 0, 1.10), (0.30, 0, 0.94), 0.012, GOLD, 5, 0.022)


def season_bloom():
	"""A pot so full that the flowers lean out to see."""
	L([(0, 0), (0.20, 0), (0.27, 0.34), (0.31, 0.34), (0.31, 0.42), (0, 0.40)], CLAY, seg=14, smooth=False)
	T(0.272, 0.014, "fff4e0", (0, 0, 0.24), seg=18)
	for k in range(13):
		a, d = k * 2.4, 0.05 + 0.018 * k
		h = 1.02 - d * 1.5 + 0.06 * (k % 3)
		x, y = math.cos(a) * d * 1.5, math.sin(a) * d * 1.5
		R((math.cos(a) * d * 0.7, math.sin(a) * d * 0.7, 0.36), (x, y, h), 0.010, LEAF, 5)
		S(0.085, (LEAF, LEAF2, MOSS)[k % 3], (x * 0.8, y * 0.8, h * 0.62), (1.4, 0.8, 0.6), 7)
		col = PETALS[k % 4]
		for px, py in around(5, 0.050, k):
			S(0.042, col, (x + px, y + py, h), (1, 1, 0.55), 7)
		S(0.028, "ffd24a", (x, y, h + 0.02), seg=6)


def pumpkin(x, y, r, col):
	for px, py in around(8, r * 0.42):
		S(r * 0.66, col, (x + px, y + py, r * 0.62), (1, 1, 0.98), 9)
	R((x, y, r * 1.1), (x + r * 0.12, y, r * 1.6), r * 0.13, "7a8a4a", 6, r * 0.08)


def season_harvest():
	"""Two pumpkins, a sheaf and a basket of apples."""
	pumpkin(-0.10, -0.12, 0.25, "e8853a")
	pumpkin(0.32, -0.20, 0.15, "f0b45a")
	for k in range(22):
		a, d = k * 2.4, 0.012 * k
		x, y = -0.22 + math.cos(a) * d * 0.5, 0.24 + math.sin(a) * d * 0.5
		tx, ty = -0.22 + math.cos(a) * d * 1.15, 0.24 + math.sin(a) * d * 1.15
		R((x, y, 0), (tx, ty, 0.92 + 0.05 * (k % 3)), 0.010, "e0bd62", 5)
		S(0.030, "efcf74", (tx, ty, 0.98 + 0.05 * (k % 3)), (0.8, 0.8, 2.4), 6)
	T(0.135, 0.022, "a8434a", (-0.22, 0.24, 0.48), seg=14)
	C(0.17, 0.21, 0.20, "a9743f", (0.36, 0.20, 0), seg=12)
	T(0.21, 0.018, "7a4e36", (0.36, 0.20, 0.20), seg=16)
	for k in range(7):
		a, d = k * 2.4, 0.045 * math.sqrt(k)
		S(0.062, ["c8443a", "d9a03a", "a8434a"][k % 3], (0.36 + math.cos(a) * d * 1.3, 0.20 + math.sin(a) * d * 1.3, 0.24 - 0.02 * (k > 3)), seg=8)


def season_star():
	"""A little fir in a pot, with snow on it and a star at the top."""
	C(0.20, 0.25, 0.30, "6a4a86", seg=12)
	T(0.25, 0.018, GOLD, (0, 0, 0.29), seg=16)
	R((0, 0, 0.25), (0, 0, 0.55), 0.045, WALNUT, 6)
	for k, (r, h) in enumerate(((0.42, 0.44), (0.33, 0.40), (0.23, 0.36))):
		z = 0.42 + 0.27 * k
		C(r, 0.02, h, ["3f7a5c", "478566", "50906f"][k], (0, 0, z), seg=9)
		for x, y in around(6, r * 0.80, k * 0.5):
			S(0.085, SNOW, (x, y, z + 0.075), (1.2, 1.2, 0.42), 7)
	for k in range(9):
		a, z = k * 2.4, 0.52 + 0.075 * k
		r = 0.38 - 0.034 * k
		S(0.026, ("fff0b8*", "bfe0ff*")[k % 2], (math.cos(a) * r, math.sin(a) * r, z), seg=7)
	glint(0, 0, 1.42, 0.13)


def ring(leaf, extra):
	"""A wreath standing upright, 60 cm across, its face toward -Y."""
	for k in range(30):
		a = k * TAU / 30
		r = 0.27 + 0.025 * (k % 3 - 1)
		S(0.062, leaf[k % len(leaf)], (math.cos(a) * r, 0.02 * (k % 2), math.sin(a) * r), (1.1, 0.7, 1.0), 7)
	extra()
	for s in (-1, 1):
		S(0.07, "a8434a", (s * 0.07, -0.07, -0.27), (1.2, 0.45, 0.8), 8)
		R((s * 0.02, -0.07, -0.29), (s * 0.08, -0.07, -0.46), 0.02, "a8434a", 5, 0.03)


def season_wreath_lantern():
	def lamps():
		for x, z in around(6, 0.27, 0.5):
			S(0.045, "ffc878*", (x, -0.06, z), (1, 1, 1.2), 8)
	ring([LEAF, MOSS, LEAF2], lamps)


def season_wreath_bloom():
	def flowers():
		for k, (x, z) in enumerate(around(9, 0.27)):
			for px, pz in around(5, 0.034, k):
				S(0.030, PETALS[k % 4], (x + px, -0.07, z + pz), (1, 0.6, 1), 6)
			S(0.018, "ffd24a", (x, -0.09, z), seg=6)
	ring([LEAF, LEAF2], flowers)


def season_wreath_harvest():
	def fruit():
		for k, (x, z) in enumerate(around(7, 0.27, 0.3)):
			S(0.045, ["c8443a", "efcf74", "e8853a"][k % 3], (x, -0.07, z), seg=8)
	ring(LEAVES, fruit)


def season_wreath_stars():
	def lights():
		for k, (x, z) in enumerate(around(8, 0.27)):
			if k % 2:
				glint(x, -0.08, z, 0.055)
			else:
				S(0.05, SNOW, (x, -0.05, z + 0.02), (1.3, 0.8, 0.6), 7)
	ring(["3f7a5c", "50906f", "478566"], lights)


ALL = (season_lantern, season_bloom, season_harvest, season_star, season_wreath_lantern, season_wreath_bloom, season_wreath_harvest, season_wreath_stars)
