# Hollowhearth, under the mountain (scripts/world/hollow.gd): Garrick's timbers and his father's curled lamp
# brackets, the old stone of the Lantern Roads, what grows by the still water, and the Crustlings, who are soft
# inside. Built by make_sites.py; fronts face -Y.
import math

import make_interiors as mi
from make_interiors import B, C, GLASS, GOLD, IRON, L, LEAF, LEAF2, LINEN, MOSS, OAK, PINE, R, S, T, TAU, WALNUT, WARM, prism

OLD, OLD2, OLD3, INLAY = "b9b2c6", "a199b4", "cfc8d8", "d8b36a"
ROCK, ROCK2, ROCK3 = "6a6078", "7d728c", "585068"
CRUST = ("8b8496", "9d96a8", "777086")
BLOOM, SILVER, ECHO = "e08a5a", "d6dcf4", "7fe6e0"


def lump(x, y, z, r, col, sq=(1, 1, 1)):
	o = L([(0, -r * 0.9), (r * 0.75, -r * 0.6), (r, 0), (r * 0.7, r * 0.65), (0, r * 0.92)], col, (x, y, z), (mi.rng.uniform(-25, 25), mi.rng.uniform(-25, 25), mi.rng.uniform(0, 90)), 7, sq, smooth=False)
	return o


def curl(x, y, z, s=1.0, side=1):
	"""The bracket Garrick made at sixteen: the curl holds no weight. It's just nice."""
	R((x, y, z - 0.45 * s), (x, y, z + 0.30 * s), 0.028 * s, IRON, 7)
	p = None
	for k in range(17):
		t = k / 16
		a = math.pi * (1.0 - 2.6 * t)
		r = 0.30 * s * (1 - 0.62 * t)
		q = (x + side * (0.36 * s + math.cos(a) * r), y, z + 0.12 * s + math.sin(a) * r)
		if p:
			R(p, q, 0.022 * s * (1 - 0.4 * t), IRON, 6)
		p = q
	S(0.035 * s, GOLD, p, seg=8)
	return x + side * 0.36 * s, y, z - 0.20 * s


def lamp(x, y, z, s=1.0):
	C(0.05 * s, 0.13 * s, 0.07 * s, IRON, (x, y, z), seg=8)
	C(0.10 * s, 0.10 * s, 0.26 * s, WARM, (x, y, z - 0.27 * s), seg=8)
	for k in range(4):
		a = (k + 0.5) * TAU / 4
		R((x + math.cos(a) * 0.12 * s, y + math.sin(a) * 0.12 * s, z - 0.28 * s), (x + math.cos(a) * 0.12 * s, y + math.sin(a) * 0.12 * s, z), 0.012 * s, IRON, 5)
	C(0.13 * s, 0.10 * s, 0.04 * s, IRON, (x, y, z - 0.32 * s), seg=8)
	R((x, y, z + 0.05 * s), (x, y, z + 0.16 * s), 0.010 * s, IRON, 5)


def mine_frame():
	"""Timbers over a gallery 5 m wide, with a lamp on one leg."""
	for s in (-1, 1):
		B((0.34, 0.34, 3.7), OAK, (s * 2.45, 0, 1.85), (0, s * -3, 0), 0.04)
		R((s * 2.35, 0, 2.45), (s * 1.45, 0, 3.45), 0.11, WALNUT, 7)
		B((0.46, 0.46, 0.22), IRON, (s * 2.52, 0, 0.11), bev=0.03)
		lump(s * 2.75, 0.2, 0.15, 0.36, ROCK2)
		lump(s * 2.9, -0.25, 0.1, 0.28, ROCK)
	B((5.7, 0.38, 0.36), OAK, (0, 0, 3.66), bev=0.05)
	B((5.9, 0.30, 0.16), WALNUT, (0, 0, 3.92), bev=0.03)
	for x in (-2.3, 2.3):
		B((0.12, 0.42, 0.42), IRON, (x, 0, 3.66), bev=0.02)
	q = curl(-2.28, 0, 2.35, 1.1, 1)
	lamp(q[0], q[1], q[2] + 0.02, 1.15)


def mine_rail():
	"""Two metres of track."""
	for k in range(3):
		B((1.35, 0.22, 0.10), WALNUT, (0, -0.68 + 0.68 * k, 0.05), (0, 0, mi.rng.uniform(-3, 3)), 0.015)
	for s in (-1, 1):
		B((0.07, 2.02, 0.10), "8a8698", (s * 0.42, 0, 0.14), bev=0.012)


def mine_cart():
	pts = [(-0.55, 0), (0.55, 0), (0.72, 0.72), (-0.72, 0.72)]
	prism(pts, 1.35, OAK, (0, 0.675, 0.42))
	for y in (0.69, -0.02, -0.68):
		prism([(-0.58, -0.02), (0.58, -0.02), (0.76, 0.76), (-0.76, 0.76)], 0.07, IRON, (0, y, 0.42))
	B((1.2, 1.1, 0.04), "4a3a34", (0, 0, 1.12), bev=0)
	for s in (-1, 1):
		for y in (-0.42, 0.42):
			C(0.20, 0.20, 0.07, IRON, (s * 0.46, y, 0.30), (0, 90, 0), 14)
			C(0.06, 0.06, 0.10, GOLD, (s * 0.45, y, 0.30), (0, 90, 0), 8)


def cart_load():
	for k in range(14):
		a, d = k * 2.4, 0.42 * math.sqrt((k + 0.3) / 14)
		lump(math.cos(a) * d, math.sin(a) * d * 1.05, 1.14 + 0.16 * (1 - d / 0.45), 0.16, (BLOOM, "f0a878", ROCK2, SILVER)[k % 4])


def mine_lift():
	"""A cage of oak and iron, with its wheel overhead; you walk in from -Y."""
	B((2.6, 2.6, 0.16), OAK, (0, 0, 0.08), bev=0.03)
	for s in (-1, 1):
		for t in (-1, 1):
			B((0.18, 0.18, 3.0), WALNUT, (s * 1.2, t * 1.2, 1.55), bev=0.03)
	for z in (0.55, 1.05):
		B((2.4, 0.08, 0.10), IRON, (0, 1.2, z), bev=0.015)
		for s in (-1, 1):
			B((0.08, 2.4, 0.10), IRON, (s * 1.2, 0, z), bev=0.015)
	B((2.8, 2.8, 0.14), WALNUT, (0, 0, 3.10), bev=0.04)
	T(0.55, 0.05, GOLD, (0, 0, 3.80), (90, 0, 0), 22)
	for k in range(6):
		a = k * TAU / 6
		R((0, 0, 3.80), (math.cos(a) * 0.55, 0, 3.80 + math.sin(a) * 0.55), 0.025, IRON, 5)
	for s in (-1, 1):
		B((0.16, 0.30, 0.95), OAK, (0, s * 0.22, 3.55), bev=0.02)
		R((s * 0.55, 0, 3.8), (s * 0.55, 0, 8.5), 0.025, "8a7a68", 6)
	q = curl(1.05, -1.2, 2.55, 0.75, -1)
	lamp(q[0], q[1], q[2], 0.8)
	B((0.10, 0.10, 0.9), IRON, (-0.85, -0.95, 0.6), bev=0.01)
	R((-0.85, -0.95, 1.05), (-0.62, -0.95, 1.35), 0.03, GOLD, 7)


def way_lamp():
	"""A lantern on a post: she comes back to these."""
	C(0.34, 0.26, 0.20, ROCK2, seg=8)
	B((0.16, 0.16, 2.1), WALNUT, (0, 0, 1.15), bev=0.03)
	q = curl(0.06, 0, 2.0, 1.0, 1)


def way_flame():
	lamp(0, 0, 0, 1.25)


# ---- what is in the rock -----------------------------------------------------------------------------

def vein(col, col2):
	for k, (x, y, z, r) in enumerate(((0, 0.35, 0.55, 0.75), (-0.75, 0.25, 0.32, 0.52), (0.78, 0.28, 0.38, 0.56), (0.3, 0.1, 1.15, 0.48), (-0.42, 0.18, 1.05, 0.42))):
		lump(x, y, z, r, (ROCK, ROCK2, ROCK3)[k % 3])
	for k in range(12):
		a = k * 2.4
		x, z = math.cos(a) * 0.75 * math.sqrt((k + 1) / 12), 0.68 + math.sin(a) * 0.6 * math.sqrt((k + 1) / 12)
		lump(x, -0.22 + 0.12 * abs(x), z, 0.10, col if k % 3 else col2, (1.5, 0.6, 0.8))


def vein_copper():
	vein(BLOOM, "ffb888")


def vein_silver():
	vein(SILVER, "ffffff")


def vein_echo():
	vein(ECHO, "c8fff8*")


def knob_copper():
	"""It does look like a flower."""
	for k in range(7):
		a = k * TAU / 7
		R((0, 0, 0), (math.cos(a) * 0.19, -0.13, math.sin(a) * 0.19), 0.055, (BLOOM, "f0a878")[k % 2], 5, 0.012)
	S(0.075, "ffd08a*", (0, -0.09, 0), seg=8)


def knob_silver():
	for k, (x, z, r) in enumerate(((0, 0, 0.14), (0.13, 0.05, 0.10), (-0.12, 0.06, 0.10), (0.03, -0.13, 0.09), (-0.05, 0.15, 0.08))):
		S(r, (SILVER, "eef2ff")[k % 2], (x, -0.05, z), (1, 0.8, 1), 9)
	S(0.05, "ffffff*", (0.02, -0.17, 0.03), seg=7)


def knob_echo():
	for k in range(6):
		a = k * TAU / 6 + 0.3
		h = 0.20 + 0.09 * (k % 3)
		R((math.cos(a) * 0.05, 0, math.sin(a) * 0.05), (math.cos(a) * 0.12, -h, math.sin(a) * 0.12), 0.042, (ECHO, "b4f6f0")[k % 2] + "*", 6, 0.004)


# ---- the Lantern Roads ---------------------------------------------------------------------------------

def road_pillar():
	C(0.85, 0.80, 0.35, OLD2, seg=8)
	for k in range(6):
		C(0.62 - 0.012 * k, 0.60 - 0.012 * k, 0.88, (OLD, OLD3)[k % 2], (0, 0, 0.35 + 0.90 * k), (0, 0, 11 * k), 8)
	T(0.62, 0.05, INLAY, (0, 0, 1.25), seg=24)
	T(0.60, 0.05, INLAY, (0, 0, 4.0), seg=24)
	C(0.62, 0.98, 0.5, OLD2, (0, 0, 5.7), seg=8)
	for k in range(9):
		a = k * 2.4
		S(0.10, (MOSS, LEAF)[k % 2], (math.cos(a) * 0.62, math.sin(a) * 0.62, 0.35 + 0.12 * (k % 3)), (1.3, 1.3, 0.6), 6)


def broken_pillar():
	C(0.85, 0.80, 0.35, OLD2, seg=8)
	for k in range(2):
		C(0.62, 0.60, 0.80, (OLD, OLD3)[k % 2], (0, 0, 0.35 + 0.82 * k), (0, 0, 11 * k), 8)
	lump(0.1, 0, 2.0, 0.5, OLD, (1, 1, 0.5))
	C(0.6, 0.58, 1.0, OLD3, (1.5, 0.3, 0.55), (0, 86, 20), 8)


def road_lamp():
	B((0.5, 0.5, 0.35), OLD2, (0, 0, 0.17), bev=0.05)
	C(0.16, 0.12, 1.9, OLD, (0, 0, 0.35), seg=8)
	C(0.12, 0.30, 0.18, OLD3, (0, 0, 2.2), seg=8)
	S(0.23, "8fc4ff*", (0, 0, 2.55), (1, 1, 1.2), 12)
	for k in range(4):
		a = k * TAU / 4
		R((math.cos(a) * 0.27, math.sin(a) * 0.27, 2.36), (math.cos(a) * 0.06, math.sin(a) * 0.06, 2.98), 0.025, INLAY, 5)


def nine_gate():
	"""A round door as high as a house, with nine places for nine bells."""
	r0, r1 = 3.3, 4.5
	n = 26
	for k in range(n):
		a0, a1 = k * TAU / n + 0.012, (k + 1) * TAU / n - 0.012
		pts = [(math.cos(a) * r, math.sin(a) * r) for a, r in ((a0, r0), (a0, r1), (a1, r1), (a1, r0))]
		if (math.sin(a0) + math.sin(a1)) / 2 * r1 > -3.35:
			prism(pts[::-1], 1.2 if k % 2 else 1.3, (OLD, OLD2, OLD3)[k % 3], (0, 0.6, 3.0))
	T(3.36, 0.07, INLAY, (0, -0.62, 3.0), (90, 0, 0), 48)
	for s in (-1, 1):
		B((1.6, 2.0, 1.0), OLD2, (s * 4.4, 0, 0.5), bev=0.08)
		B((1.2, 1.6, 3.4), OLD, (s * 4.7, 0, 2.4), bev=0.08)
	for k in range(9):
		a = math.pi * (0.06 + 0.88 * k / 8)
		x, z = math.cos(a) * 3.9, 3.0 + math.sin(a) * 3.9
		R((x, -0.6, z), (x, -1.0, z), 0.05, INLAY, 6)


def gate_disc():
	C(3.32, 3.32, 0.5, OLD2, (0, 0.25, 0), (90, 0, 0), 40)
	for r in (2.9, 2.0, 1.0):
		T(r, 0.05, INLAY, (0, -0.27, 0), (90, 0, 0), 40)
	for k in range(9):
		a = k * TAU / 9 + math.pi / 2
		C(0.30, 0.30, 0.08, OLD3, (math.cos(a) * 2.45, -0.22, math.sin(a) * 2.45), (90, 0, 0), 14)
	for k in range(16):
		a = k * TAU / 16
		R((math.cos(a) * 0.35, -0.27, math.sin(a) * 0.35), (math.cos(a) * 0.92, -0.27, math.sin(a) * 0.92), 0.035, INLAY, 5, 0.008)
	S(0.24, "ffb878*", (0, -0.27, 0), (1, 0.4, 1), 14)


def gate_bell():
	L([(0, 0.0), (0.05, 0), (0.10, -0.06), (0.13, -0.20), (0.20, -0.32), (0.17, -0.32), (0.09, -0.18), (0, -0.05)], SILVER, seg=14)
	S(0.045, GOLD, (0, 0, -0.31), seg=8)


def light_lens():
	"""A lens on a turning foot; it looks along -Y."""
	C(0.55, 0.48, 0.25, OLD2, seg=8)
	C(0.20, 0.16, 0.75, OLD, (0, 0, 0.25), seg=8)
	T(0.55, 0.07, INLAY, (0, 0, 1.62), (90, 0, 0), 28)
	C(0.50, 0.50, 0.05, "9fd6ff*", (0, 0.025, 1.62), (90, 0, 0), 26)
	for s in (-1, 1):
		R((s * 0.60, 0, 1.0), (s * 0.60, 0, 1.65), 0.05, INLAY, 6)
	R((-0.60, 0, 1.0), (0.60, 0, 1.0), 0.05, INLAY, 6)
	R((0, -0.10, 1.62), (0, -0.55, 1.62), 0.03, INLAY, 6, 0.004)


def light_eye():
	"""Where a beam has to come in for the bridge to come out."""
	C(0.70, 0.60, 0.30, OLD2, seg=8)
	B((0.5, 0.4, 1.4), OLD, (0, 0, 0.9), bev=0.06)
	T(0.36, 0.06, INLAY, (0, -0.22, 1.62), (90, 0, 0), 24)
	S(0.28, "5f7fae", (0, -0.14, 1.62), (1, 0.6, 1), 14)


# ---- by the still water -----------------------------------------------------------------------------------

def glow_mushrooms():
	for k, (x, y, h, r) in enumerate(((0, 0, 1.5, 0.62), (0.7, -0.25, 0.9, 0.42), (-0.62, -0.10, 1.1, 0.46), (0.25, -0.62, 0.55, 0.28), (-0.35, -0.65, 0.42, 0.22), (0.95, 0.35, 0.5, 0.25))):
		C(0.10 * r / 0.5, 0.07 * r / 0.5, h, "cfe6ea", (x, y, 0), seg=8)
		L([(0, 0), (r * 0.98, -0.04), (r, 0.05), (r * 0.72, r * 0.48), (0, r * 0.62)], ("2f8f9a", "3fa8a4")[k % 2], (x, y, h), seg=16)
		C(r * 0.9, r * 0.2, 0.05, "8ff6ea*", (x, y, h - 0.05), seg=16)
		for j in range(5):
			a = j * 2.4 + k
			S(0.05 * r / 0.5, "b8fff4*", (x + math.cos(a) * r * 0.55, y + math.sin(a) * r * 0.55, h + r * 0.38), seg=6)


def still_crystals():
	for k in range(9):
		a = k * 2.4
		d = 0.12 + 0.10 * k ** 0.6
		h = 1.7 - 0.13 * k
		R((math.cos(a) * d, math.sin(a) * d, -0.1), (math.cos(a) * d * 1.9, math.sin(a) * d * 1.9, h), 0.17 - 0.008 * k, ("5fc8cc", "7fe6e0", "4aa8b8")[k % 3], 6, 0.02)
	lump(0, 0, 0, 0.6, ROCK3, (1.2, 1.2, 0.4))


def echo_stone():
	"""Speak to it, and the lake says it back."""
	lump(0, 0, 0.25, 0.7, OLD2, (1, 1, 0.5))
	B((0.8, 0.45, 1.5), OLD, (0, 0, 1.0), (4, 0, 0), 0.12, 2)
	T(0.24, 0.035, INLAY, (0, -0.27, 1.30), (94, 0, 0), 20)
	for k in range(3):
		T(0.07 + 0.06 * k, 0.010, "8ff6ea*", (0, -0.27, 1.30), (94, 0, 0), 16)


# ---- the warm wall ---------------------------------------------------------------------------------------

def warm_wall():
	"""You would say it was rock, if it didn't go in and out."""
	r = mi.rng
	for row in range(19):
		z = -0.4 + row * 0.74
		n = 34
		for k in range(n):
			t = (k + 0.5 * (row % 2)) / n - 0.5
			a = t * 1.9
			bulge = 3.4 * math.cos(t * math.pi) * math.sin(min(max((row + 2) / 22, 0), 1) * math.pi) ** 0.7
			x, y = math.sin(a) * 17.0, 17.0 - math.cos(a) * 17.0 - bulge
			col = ("c98a72", "d69a7c", "bd7a68", "e0a888")[(k * 7 + row * 3) % 4]
			o = L([(0, 0), (0.62, 0.02), (0.55, 0.12), (0.25, 0.20), (0, 0.22)], col, (x, y, z), (78, 0, math.degrees(a)), 9, (0.92, 1.12, 1), smooth=True)
			if (k * 5 + row * 11) % 9 == 0:
				S(0.10, "ff9a5a*", (x, y - 0.22, z - 0.42), (1.6, 0.4, 0.6), 7)


def offerings():
	for k in range(9):
		a = math.pi * (k + 0.5) / 9 + math.pi
		x, y = math.cos(a) * 1.7, math.sin(a) * 0.9
		if k % 3 == 1:
			mi.candle(x, y, 0.02, 0.22)
		elif k % 3 == 0:
			for j in range(5):
				b = j * TAU / 5
				S(0.07, ("f4b6cf", "fff0c8", "c9b6f6")[k % 3 if k < 6 else 1], (x + math.cos(b) * 0.08, y + math.sin(b) * 0.08, 0.16), (1, 1, 0.6), 8)
			C(0.09, 0.12, 0.14, OLD2, (x, y, 0), seg=8)
		else:
			C(0.12, 0.17, 0.07, "c46a4f", (x, y, 0), seg=10)
			S(0.09, "e8b26a", (x, y, 0.09), (1, 1, 0.7), 8)


def brazier():
	for k in range(3):
		a = k * TAU / 3
		R((math.cos(a) * 0.42, math.sin(a) * 0.42, 0), (math.cos(a) * 0.22, math.sin(a) * 0.22, 0.85), 0.045, IRON, 6)
	L([(0, 0.75), (0.30, 0.80), (0.52, 1.05), (0.56, 1.12), (0.48, 1.12), (0, 1.0)], IRON, seg=16)
	T(0.53, 0.03, INLAY, (0, 0, 1.12), seg=20)
	for k in range(8):
		lump(math.cos(k * 2.4) * 0.26, math.sin(k * 2.4) * 0.26, 1.10, 0.12, "4a3a3c")


# ---- Crustlings ------------------------------------------------------------------------------------------

def fluff(r, col, belly, feet=True, ears=True):
	"""What is inside: a ball of down, with a face."""
	S(r, col, (0, 0, r * 1.05), (1, 0.95, 0.98), 18)
	for k in range(44):
		t = (k + 0.5) / 44
		ph, a = math.acos(1 - 2 * t), k * 2.39996
		x, y, z = math.sin(ph) * math.cos(a), math.sin(ph) * math.sin(a), math.cos(ph)
		if y < -0.62 and -0.55 < z < 0.6:
			continue
		S(r * 0.30, (col, belly)[k % 3 == 0], (x * r * 0.82, y * r * 0.80, r * 1.05 + z * r * 0.80), (1, 1, 1), 8)
	S(r * 0.62, belly, (0, -r * 0.42, r * 0.88), (1, 0.85, 0.95), 14)
	for s in (-1, 1):
		S(r * 0.150, "2c2438", (s * r * 0.33, -r * 0.90, r * 1.20), (0.85, 0.5, 1.15), 12)
		S(r * 0.050, "ffffff*", (s * r * 0.33 - r * 0.04, -r * 0.985, r * 1.27), seg=7)
		S(r * 0.10, "f59ab0", (s * r * 0.58, -r * 0.80, r * 0.98), (1.2, 0.5, 0.7), 8)
		if feet:
			S(r * 0.24, belly, (s * r * 0.42, -r * 0.35, r * 0.10), (1, 1.5, 0.6), 10)
		if ears:
			S(r * 0.26, col, (s * r * 0.55, r * 0.05, r * 1.92), (0.75, 0.6, 1.2), 10)
			S(r * 0.14, "f7b8c4", (s * r * 0.55, -r * 0.09, r * 1.92), (0.75, 0.5, 1.2), 8)
	S(r * 0.05, "a8566a", (0, -r * 0.98, r * 1.05), (1.4, 0.6, 0.9), 8)


def plates(r, n, eyes=True, squash=1.0):
	"""Stone that has grown over it, with the warmth showing in the cracks."""
	S(r * 0.93, "ff9a4a*", (0, 0, r * 1.02 * squash), (1, 1, squash), 14)
	for k in range(n):
		t = (k + 0.5) / n
		ph, a = math.acos(1 - 2 * t), k * 2.39996
		x, y, z = math.sin(ph) * math.cos(a), math.sin(ph) * math.sin(a), math.cos(ph)
		if eyes and y < -0.80 and 0.0 < z < 0.42:
			continue
		lump(x * r * 0.86, y * r * 0.86, r * 1.02 * squash + z * r * 0.86 * squash, r * mi.rng.uniform(0.33, 0.42), CRUST[k % 3])
	if eyes:
		for s in (-1, 1):
			S(r * 0.13, "ffe08a*", (s * r * 0.30, -r * 0.97, r * 1.22 * squash), (1, 0.5, 0.75), 10)


def crust_pebbler():
	plates(0.42, 34)


def fluff_pebbler():
	fluff(0.36, "f3c9a8", "fff0e0")


def crust_shellback():
	plates(0.75, 30, True, 0.8)
	r = 1.0
	S(0.90, "ff9a4a*", (0, 0.25, 0.75), (1, 1.1, 0.9), 14)
	for row in range(5):   # the back: big plates like roof tiles
		ph = 0.25 + row * 0.33
		m = 4 + row * 3
		for k in range(m):
			a = (k + 0.5 * (row % 2)) * TAU / m
			x, y, z = math.sin(ph) * math.cos(a), math.sin(ph) * math.sin(a), math.cos(ph)
			if y > -0.75:
				lump(x * r, 0.25 + y * r * 1.12, 0.75 + z * r * 0.92, 0.36, CRUST[(k + row) % 3], (1.15, 1.15, 0.75))
	for s in (-1, 1):
		for y in (-0.45, 0.75):
			lump(s * 0.62, y, 0.18, 0.28, CRUST[1])


def fluff_shellback():
	fluff(0.72, "a9c4e8", "f0f6ff")


def crust_drip():
	for k in range(6):
		C(0.30 - 0.045 * k, 0.26 - 0.045 * k, 0.20, CRUST[k % 3], (0, 0, -0.18 * k - 0.2), (0, 0, 17 * k), 7)
	S(0.16, "9fe0ff*", (0, 0, -1.28), (1, 1, 1.25), 10)
	for s in (-1, 1):
		S(0.05, "ffe08a*", (s * 0.10, -0.24, -0.42), (1, 0.6, 0.8), 8)


def fluff_drip():
	fluff(0.30, "9fdcd8", "eafffb", True, False)
	R((0, 0, 0.62), (0.04, 0, 0.80), 0.02, "9fdcd8", 6)
	S(0.06, "8ff6ea*", (0.05, 0, 0.84), seg=8)


def crust_stubborn():
	plates(2.2, 64, True, 0.86)
	for k in range(16):
		a = k * 2.4
		lump(math.cos(a) * 1.6, 0.4 + math.sin(a) * 1.5, 3.3 + 0.35 * (k % 3), 0.62, CRUST[k % 3])
	for s in (-1, 1):
		for y in (-1.4, 1.2):
			lump(s * 1.6, y, 0.4, 0.75, CRUST[1])
	for k, (x, z) in enumerate(((-0.8, 3.5), (0.0, 3.9), (0.8, 3.5))):   # a few mushrooms have moved in
		C(0.07, 0.05, 0.5, "cfe6ea", (x, 0.3, z), seg=7)
		L([(0, 0), (0.26, 0), (0.18, 0.14), (0, 0.18)], "3fa8a4", (x, 0.3, z + 0.5), seg=12)


def fluff_stubborn():
	fluff(2.1, "e9b59a", "fff0e2")


def stub_crack():
	"""A thin place in the stone."""
	for k in range(5):
		a = k * TAU / 5 + 0.4
		R((0, 0, 0), (math.cos(a) * 0.42, -0.05, math.sin(a) * 0.42), 0.06, "ffc46a*", 5, 0.01)
	S(0.17, "fff0b0*", (0, -0.05, 0), (1, 0.5, 1), 10)


def falling_rock():
	L([(0, -1.0), (0.16, -0.5), (0.34, 0), (0.42, 0.35), (0, 0.45)], ROCK2, seg=7, smooth=False)


ALL = (mine_frame, mine_rail, mine_cart, cart_load, mine_lift, way_lamp, way_flame, vein_copper, vein_silver, vein_echo, knob_copper, knob_silver, knob_echo,
	road_pillar, broken_pillar, road_lamp, nine_gate, gate_disc, gate_bell, light_lens, light_eye, glow_mushrooms, still_crystals, echo_stone, warm_wall, offerings, brazier,
	crust_pebbler, fluff_pebbler, crust_shellback, fluff_shellback, crust_drip, fluff_drip, crust_stubborn, fluff_stubborn, stub_crack, falling_rock)
