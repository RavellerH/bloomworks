# Dresses the plaza for its festivals: assets/festival/<kind>.glb for all but the Lantern Festival
# (festival_view.gd hangs those lanterns itself), and what each one's game sends running or falling.
# Built like the shops (make_interiors.py): three meshes with their colours, shadows baked in, empties
# for what is solid and what shines.
# Run: blender -b --python tools/blender/make_festivals.py [-- kind ...]
# The plaza's middle is 0, 0; angles go as in the game (degrees, 90 is south, toward the gate). The
# fountain fills the middle to 2.8 m, people stand in a ring at 6.3 m, the three stands are at 8.6 m
# (158, 22, 270) and the market stalls at 11.5 m (-28, 35, 65, 115, 145, 232).
import math
import random
import sys
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_interiors as mi  # noqa: E402
from make_interiors import (B, C, COPPER, CREAM, FIRE, GOLD, HONEY, IRON, L, LEAF, LEAF2, LILAC, LINEN,  # noqa: E402
	MOSS, NAVY, OAK, PINE, PINK, PLUM, R, RED, ROSE, S, T, TAU, TEAL, WALNUT, WARM, light, prism, put)

OUT = mi.ROOT / "assets" / "festival"
OUT.mkdir(parents=True, exist_ok=True)
STANDS = {"hang": 158, "wish": 22, "wisps": 270}
POLES = [2, 47, 80, 100, 131, 172, 206, 250, 290, 313]
rng = random.Random(3)


def ring(fn, *args, deg=0.0, r=10.0, z=0.0, turn=0.0, **kw):
	"""Stands something on the plaza, its front to the fountain."""
	a = math.radians(deg)
	x, y = math.cos(a) * r, -math.sin(a) * r
	put(fn, *args, x=x, y=y, z=z, yaw=math.degrees(math.atan2(-x, y)) + turn, **kw)


def at(deg, r, z=0.0):
	a = math.radians(deg)
	return (math.cos(a) * r, -math.sin(a) * r, z)


def swag(a, b, drop, thing, n):
	"""A sagging line with something hung at each step."""
	pts = []
	for i in range(n + 1):
		t = i / n
		pts.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t - drop * 4 * t * (1 - t)))
	for p, q in zip(pts, pts[1:]):
		R(p, q, 0.012, IRON, 5)
	for i, p in enumerate(pts[1:-1]):
		thing(p, i)


def lines(h, thing, drop, gap):
	"""Something strung from pole to pole, except across the way to the steps."""
	for p, q in zip(POLES, POLES[1:] + POLES[:1]):
		if (q - p) % 360 < 80:
			a, b = at(p, 10.0, h), at(q, 10.0, h)
			put(swag, a, b, drop, thing, max(int(math.dist(a, b) / gap), 2), solid=False)


def pole(h):
	L([(0, 0), (0.16, 0), (0.13, 0.05), (0.05, 0.09), (0.042, h), (0, h)], WALNUT, seg=12)
	S(0.075, GOLD, (0, 0, h + 0.05), seg=10)


def stand_frame(cloth, trim):
	B((1.7, 0.9, 0.10), OAK, (0, 0, 0.86), bev=0.02)
	B((1.76, 0.94, 0.50), cloth, (0, 0, 0.60), bev=0.02)
	for k in range(9):
		S(0.105, trim if k % 2 else cloth, (-0.78 + k * 0.195, -0.47, 0.36), (1, 0.25, 1.1), 10)
	B((1.80, 0.98, 0.05), trim, (0, 0, 0.83), bev=0.01)
	for x in (-0.78, 0.78):
		B((0.10, 0.7, 0.42), WALNUT, (x, 0, 0.21), bev=0.015)
		C(0.045, 0.035, 2.3, WALNUT, (x, 0.36, 0.80))
		S(0.07, GOLD, (x, 0.36, 3.14), seg=10)
	B((1.86, 0.09, 0.09), WALNUT, (0, 0.36, 3.03), bev=0.02)
	for k in range(7):
		prism([(-0.13, 0), (0.13, 0), (0.13, -0.24), (0, -0.36), (-0.13, -0.24)], 0.02, cloth if k % 2 == 0 else trim, (-0.75 + k * 0.25, 0.33, 2.98))


# ---- Moonbloom Night ------------------------------------------------------------------------------

def moonflower(h=1.6, col="cfe4ff", heart="fff2b0*", glow="bcd8ff*", lean=0.0):
	R((0, 0, 0), (lean * 0.4, 0, h * 0.55), 0.045, MOSS, 8, 0.035)
	R((lean * 0.4, 0, h * 0.55), (lean, -0.05, h), 0.035, LEAF, 8, 0.028)
	for k, (z, s) in enumerate(((0.30, 1), (0.52, -1), (0.72, 1))):
		for j in range(3):
			S(0.10 - 0.02 * j, LEAF if k % 2 else LEAF2, (s * (0.10 + 0.13 * j) + lean * 0.3, 0.02 * j, h * z + 0.07 * j - 0.02 * j * j), (1.5, 0.35, 0.55), 8)
	for tier, (n, size, up, out) in enumerate(((8, 0.23, 0.02, 0.24), (6, 0.17, 0.09, 0.14))):
		for k in range(n):
			a = k * TAU / n + tier * 0.4
			o = S(size, col if tier == 0 else "eef5ff", (lean + math.cos(a) * out, -0.05 + math.sin(a) * out, h + up), (1, 0.52, 0.22), 10)
			o.rotation_euler = (0, -0.55 - 0.35 * tier, a)
	S(0.085, heart, (lean, -0.05, h + 0.10), (1, 1, 0.8), 12)
	for k in range(5):
		a = k * TAU / 5
		S(0.022, glow, (lean + math.cos(a) * 0.12, -0.05 + math.sin(a) * 0.12, h + 0.18), seg=6)


BUNCHES = ((PINK, LINEN), ("cfe4ff", LINEN), ("ffe9a8", LINEN), (LILAC, "f3e8ff"))


def blossom_ball(p, r=0.16, cols=(PINK, LINEN, "ffd9e8")):
	for k in range(7):
		a = k * 2.4
		z = 1 - 2 * (k + 0.5) / 7
		q = math.sqrt(1 - z * z)
		S(r * 0.62, cols[k % len(cols)], (p[0] + math.cos(a) * q * r * 0.6, p[1] + math.sin(a) * q * r * 0.6, p[2] + z * r * 0.6), seg=8)


def flower_arch(w=4.2, h=3.3):
	n = 26
	pts = [(-w / 2, 0, 0)] + [(-math.cos(math.pi * k / n) * w / 2, 0, h - w / 2 + math.sin(math.pi * k / n) * w / 2) for k in range(n + 1)] + [(w / 2, 0, 0)]
	for dy in (-0.16, 0.16):
		for p, q in zip(pts, pts[1:]):
			R((p[0], dy, p[2]), (q[0], dy, q[2]), 0.035, LINEN, 7)
	line = []
	for p, q in zip(pts, pts[1:]):
		steps = max(int(math.dist(p, q) / 0.24), 1)
		line += [tuple(p[k] + (q[k] - p[k]) * i / steps for k in range(3)) for i in range(steps)]
	for i, p in enumerate(line):
		q = (p[0] + rng.uniform(-0.07, 0.07), rng.uniform(-0.18, 0.18), p[2] + rng.uniform(-0.05, 0.05))
		S(rng.uniform(0.12, 0.17), (LEAF, LEAF2, MOSS)[i % 3], q, (1, 0.9, 0.85), 8)
		if i % 2 == 0:
			blossom_ball((q[0], q[1] - 0.16, q[2]), rng.uniform(0.09, 0.15), BUNCHES[i // 2 % 4])
		if i % 9 == 4:
			S(0.045, WARM, (p[0], -0.27, p[2]), seg=8)


def maypole():
	L([(0, 0), (0.55, 0), (0.50, 0.10), (0.20, 0.18), (0.14, 0.30), (0, 0.30)], "bdb7cf", seg=18)
	C(0.085, 0.060, 5.2, LINEN, (0, 0, 0.2), seg=14)
	for k in range(40):   # the ribbon already wound
		a, b = k * 0.55, (k + 1) * 0.55
		R((math.cos(a) * 0.09, math.sin(a) * 0.09, 0.4 + k * 0.115), (math.cos(b) * 0.09, math.sin(b) * 0.09, 0.4 + (k + 1) * 0.115), 0.022, ROSE, 6)
	T(0.42, 0.045, LEAF, (0, 0, 4.85), seg=22)
	for k in range(12):
		a = k * TAU / 12
		blossom_ball((math.cos(a) * 0.42, math.sin(a) * 0.42, 4.88), 0.12, BUNCHES[k % 3])
	S(0.12, GOLD, (0, 0, 5.50), seg=12)
	L([(0, 0), (0.30, 0), (0, 0.06)], HONEY + "*", (0, -0.03, 5.72), (90, 0, 0), 5, smooth=False)
	for k in range(8):   # and the eight still to be danced round it
		a = k * TAU / 8
		pts = [(math.cos(a) * (0.42 + 1.75 * t), math.sin(a) * (0.42 + 1.75 * t), 4.8 - 3.7 * t ** 0.75) for t in [i / 7 for i in range(8)]]
		for p, q in zip(pts, pts[1:]):
			R(p, q, 0.022, (ROSE, "7fb0e0", HONEY, LILAC)[k % 4], 5)


def flower_tub(r=0.42):
	L([(0, 0), (r * 0.86, 0), (r, 0.42), (r * 0.92, 0.42), (r * 0.88, 0.36), (0, 0.36)], PINE, seg=18)
	for z in (0.10, 0.34):
		T(r * (0.90 if z < 0.2 else 0.99), 0.016, GOLD, (0, 0, z), seg=20)
	for k in range(16):
		a = k * 2.4
		d = r * 0.85 * math.sqrt((k + 0.5) / 16)
		p = (math.cos(a) * d, math.sin(a) * d, 0.50 + 0.12 * (1 - k / 16))
		if k % 3:
			blossom_ball(p, 0.10, BUNCHES[(k % 3) * (1 + k % 2) % 4])
		else:
			S(0.12, LEAF, p, (1, 1, 0.7), 8)


def petal_stand():
	stand_frame("d98bb0", LINEN)
	for x in (-0.45, 0.45):
		L([(0, 0), (0.20, 0), (0.27, 0.17), (0.24, 0.17), (0.18, 0.03), (0, 0.03)], "c98b4a", (x, 0, 0.91), seg=16)
	for k in range(26):
		S(0.07, (PINK, "ffd9e8", LINEN)[k % 3], (-0.45 + 0.9 * (k % 2) + math.cos(k * 2.4) * 0.13, math.sin(k * 2.4) * 0.13, 1.08 + 0.02 * (k % 3)), (1, 0.7, 0.35), 8)


def crown_stand():
	stand_frame("8a7fd0", "ffe9a8")
	for j, x in enumerate((-0.5, 0.0, 0.5)):
		T(0.17, 0.035, LEAF, (x, 0, 0.95), seg=16)
		for k in range(6):
			blossom_ball((x + math.cos(k * 1.05) * 0.17, math.sin(k * 1.05) * 0.17, 0.98), 0.055, BUNCHES[j])


def bough_stand():
	stand_frame("6fae8a", LINEN)
	L([(0, 0), (0.24, 0), (0.28, 0.26), (0.22, 0.32), (0, 0.32)], "a9c4c9", (0, 0, 0.91), seg=18)
	R((0, 0, 1.1), (0.05, 0, 1.75), 0.05, WALNUT, 8, 0.035)
	for a, b in (((0.05, 0, 1.7), (-0.55, -0.1, 2.35)), ((0.05, 0, 1.7), (0.55, -0.05, 2.45)), ((0.05, 0, 1.6), (0.05, -0.35, 2.15)), ((0.05, 0, 1.7), (0.1, 0.1, 2.6))):
		R(a, b, 0.03, WALNUT, 7, 0.012)
		for t in (0.45, 0.7, 0.95):
			blossom_ball(tuple(a[k] + (b[k] - a[k]) * t for k in range(3)), 0.20)


def bloom():
	tints = ("cfe4ff", "f3dcff", "ffe3f0")
	for k in range(9):
		deg = k * 40 + 12
		ring(moonflower, 1.25 + 0.35 * (k % 3), tints[k % 3], lean=(-1) ** k * 0.12, deg=deg, r=4.15, solid=False)
		ring(moonflower, 0.80, tints[(k + 1) % 3], lean=0.1, deg=deg + 8, r=4.45, solid=False)
	for k in range(16):
		ring(moonflower, 0.55 + 0.25 * (k % 3), tints[k % 3], deg=(190 + k * 1.9) if k < 8 else (300 + k * 1.6), r=13.3 + 0.5 * (k % 2), solid=False)
	ring(flower_arch, deg=90, r=14.4, solid=False)
	ring(flower_arch, deg=270, r=13.4, solid=False)
	ring(maypole, deg=196, r=10.2)
	for deg, r in ((4, 11.8), (172, 12.4), (84, 11.8), (96, 11.8), (262, 10.8), (278, 10.8), (310, 11.6), (214, 12.6)):
		ring(flower_tub, deg=deg, r=r)
	for deg in POLES:
		ring(pole, 3.3, deg=deg, r=10.0, solid=False)
	lines(3.25, lambda p, i: blossom_ball((p[0], p[1], p[2] - 0.05), 0.11, BUNCHES[i // 2 % 4]) if i % 2 else S(0.09, LEAF, p, (1, 1, 0.8), 8), 0.55, 0.42)
	ring(petal_stand, deg=STANDS["hang"], r=8.6, solid=False)
	ring(crown_stand, deg=STANDS["wish"], r=8.6, solid=False)
	ring(bough_stand, deg=STANDS["wisps"], r=8.6, solid=False)
	for deg in (20, 110, 200, 290):
		p = at(deg, 5.0)
		light(p[0], p[1], 2.2, "cfdcff", 8.0, 1.3)
	for deg in (90, 270):
		p = at(deg, 13.0)
		light(p[0], p[1], 2.6, "ffd9e8", 6.0, 1.1)


# ---- Potion Harvest --------------------------------------------------------------------------------

def pumpkin(r=0.28, col="e8923a", x=0.0, y=0.0, z=0.0):
	for k in range(9):
		a = k * TAU / 9
		S(r * 0.62, col if k % 2 else "f0a850", (x + math.cos(a) * r * 0.48, y + math.sin(a) * r * 0.48, z + r * 0.62), seg=10)
	R((x, y, z + r * 1.1), (x + r * 0.12, y, z + r * 1.5), r * 0.10, MOSS, 7, r * 0.07)
	T(r * 0.22, r * 0.035, LEAF, (x + r * 0.3, y, z + r * 1.25), (60, 0, 0), 10)


def great_cauldron():
	C(1.75, 1.65, 0.22, "bdb7cf", seg=30)
	C(1.35, 1.30, 0.16, "a9a2c0", (0, 0, 0.22), seg=30)
	for k in range(9):
		a = k * TAU / 9
		R((math.cos(a) * 0.25, math.sin(a) * 0.25, 0.44), (math.cos(a) * 1.05, math.sin(a) * 1.05, 0.46), 0.08, ("6b4a3a", "5a3a2c")[k % 2], 8)
		L([(0, 0), (0.13, 0.08), (0.10, 0.30), (0, 0.55)], FIRE if k % 2 else "ff8a3c*", (math.cos(a + 0.3) * 0.72, math.sin(a + 0.3) * 0.72, 0.46), seg=7, smooth=False)
	for k in range(4):
		a = k * TAU / 4 + 0.78
		R((math.cos(a) * 0.90, math.sin(a) * 0.90, 1.0), (math.cos(a) * 1.18, math.sin(a) * 1.18, 0.36), 0.09, IRON, 10)
	L([(0, 0.85), (0.55, 0.88), (1.02, 1.15), (1.22, 1.60), (1.16, 2.02), (1.02, 2.22), (1.14, 2.30), (1.14, 2.40), (0.96, 2.40), (0.90, 2.20), (0.90, 2.05), (0, 2.05)], IRON, seg=36)
	T(1.21, 0.045, GOLD, (0, 0, 1.55), seg=36)
	for k in range(12):
		a = k * TAU / 12
		L([(0, 0), (0.075, 0), (0, 0.03)], GOLD, (math.cos(a) * 1.23, math.sin(a) * 1.23, 1.75), (90, 0, math.degrees(a) + 90), 5, smooth=False)
	for s in (-1, 1):
		T(0.20, 0.045, GOLD, (s * 1.28, 0, 1.92), (0, 90, 0), 16)
	R((0.25, 0.45, 2.0), (0.95, 0.95, 3.35), 0.055, OAK, 10)
	for k in range(4):   # steps for whoever pours
		B((1.0, 0.34, 0.36 * (k + 1)), PINE if k % 2 else OAK, (0, -2.45 + k * 0.32, 0.18 * (k + 1)), bev=0.02)


def hay(w=1.0, x=0.0, y=0.0, z=0.0, turn=0):
	B((w, 0.52, 0.46), "e3bf62", (x, y, z + 0.23), (0, 0, turn), 0.05, 2)
	a = math.radians(turn)
	for k in (-0.28, 0.28):
		B((0.05, 0.54, 0.48), "b98a3c", (x + math.cos(a) * k * w, y + math.sin(a) * k * w, z + 0.23), (0, 0, turn), 0.01)


def sheaf(h=1.5):
	for k in range(26):
		a = k * 2.4
		d = 0.20 * math.sqrt(k / 26)
		tie = (math.cos(a) * (0.05 + d * 0.3), math.sin(a) * (0.05 + d * 0.3), h * 0.55)
		q = (math.cos(a) * d * 2.0, math.sin(a) * d * 2.0, h * (0.92 + 0.08 * math.sin(k)))
		R((math.cos(a) * d, math.sin(a) * d, 0), tie, 0.016, "d9b050", 5)
		R(tie, q, 0.014, "e3bf62", 5)
		S(0.045, "f0cf78", q, (0.7, 0.7, 2.0), 7)
	T(0.13, 0.035, RED, (0, 0, h * 0.55), seg=14)


def pile_of_harvest():
	hay(1.1)
	hay(1.0, 0.15, 0.60, 0, 12)
	hay(0.9, 0.05, 0.28, 0.46, -6)
	pumpkin(0.34, "e8923a", -0.75, -0.30)
	pumpkin(0.24, "d97a3a", -0.40, -0.62)
	pumpkin(0.22, "f0c878", 0.72, -0.42)
	pumpkin(0.20, "e8923a", 0.05, 0.28, 0.92)
	for k in range(5):
		S(0.085, (RED, LEAF2)[k % 2], (0.35 + k * 0.13, -0.55 - 0.05 * (k % 2), 0.08), seg=10)


def scarecrow():
	R((0, 0, 0), (0, 0, 1.9), 0.05, OAK)
	R((-0.75, 0, 1.45), (0.75, 0, 1.45), 0.04, OAK)
	L([(0.34, 0.62), (0.26, 1.10), (0.22, 1.50), (0.08, 1.60), (0, 1.60)], PLUM, seg=16, scale=(1, 0.7, 1))
	for s in (-1, 1):
		R((s * 0.18, 0, 1.45), (s * 0.70, 0, 1.45), 0.10, PLUM, 10, 0.13)
		for k in range(5):
			R((s * 0.72, 0, 1.45), (s * (0.92 + 0.03 * (k % 2)), (k - 2) * 0.05, 1.42 + 0.04 * (k - 2)), 0.012, "e3bf62", 5)
	for k in range(9):
		a = k * TAU / 9
		R((math.cos(a) * 0.28, math.sin(a) * 0.20, 0.64), (math.cos(a) * 0.34, math.sin(a) * 0.25, 0.42), 0.014, "e3bf62", 5)
	S(0.21, "e9d2a0", (0, 0, 1.82), seg=14)
	for s in (-1, 1):
		C(0.032, 0.032, 0.02, NAVY, (s * 0.075, -0.195, 1.86), (90, 0, 0), 10)
	for k in range(5):
		z = 1.745 - 0.012 * (1 - abs(k - 2) / 2)
		R((-0.08 + k * 0.04, -0.205, z), (-0.08 + k * 0.04, -0.205, z + 0.03), 0.006, RED, 5)
	L([(0, 0), (0.44, 0.0), (0.46, 0.02), (0.22, 0.04), (0.16, 0.26), (0.07, 0.52), (0.0, 0.62)], "4a3a6a", (0, 0, 1.94), (-6, 5, 0), 20)
	T(0.215, 0.028, GOLD, (0, 0, 2.0), (-6, 5, 0), 18)
	S(0.07, LEAF, (0.18, -0.13, 1.60), (1.5, 0.5, 0.6), 8)


BREWS = ("ff8fc0*", "9dffc8*", "8fd0ff*", "ffd27a*", "c9a8ff*", "ff8fc0*")


def pour_stand():
	stand_frame("b9623a", "ffe0a0")
	for k in range(6):
		mi.flask(-0.6 + k * 0.24, 0.12 * (k % 2) - 0.05, 0.91, BREWS[k], 0.30, 0.08)


def taste_stand():
	stand_frame("6f8a3f", "ffe9a8")
	for k in range(4):
		mi.crock(-0.55 + k * 0.36, 0.12, 0.91, None, 0.24, 0.10)
	L([(0, 0), (0.16, 0), (0.24, 0.12), (0.22, 0.12), (0.14, 0.03), (0, 0.03)], CREAM, (0.0, -0.22, 0.91), seg=18)
	R((0.05, -0.2, 0.96), (0.30, -0.30, 1.22), 0.018, OAK)


def crate_stand():
	stand_frame("7a4a6a", "f3d3a0")
	B((0.9, 0.6, 0.06), OAK, (0, 0, 0.94))
	for s in (-1, 1):
		for j in range(3):
			B((0.9, 0.05, 0.10), PINE, (0, s * 0.28, 1.00 + 0.13 * j))
			B((0.05, 0.6, 0.10), PINE, (s * 0.43, 0, 1.00 + 0.13 * j))
	for k in range(6):
		toadlet((-0.28 + 0.28 * (k % 3), -0.12 + 0.24 * (k // 3), 1.12), 0.8)


def leafy(p, i):
	if i % 4 == 2:
		mi.flask(p[0], p[1], p[2] - 0.27, BREWS[i // 4 % 4], 0.24, 0.07)
	else:
		o = prism([(0, 0), (-0.09, -0.07), (-0.07, -0.19), (0, -0.27), (0.07, -0.19), (0.09, -0.07)], 0.012, ("e8923a", "d9663a", "f0c04a", "a8434a", "c9a24a")[i % 5], p)
		o.rotation_euler.z = i * 0.9


def harvest():
	ring(great_cauldron, deg=196, r=10.4)
	for deg, r in ((6, 12.0), (172, 12.6), (81, 12.2), (99, 12.2), (260, 11.4), (281, 11.4), (311, 12.0), (216, 13.4)):
		ring(pile_of_harvest, deg=deg, r=r)
	for deg in (76, 104, 256, 284, 176, 0):
		ring(sheaf, deg=deg, r=13.8, solid=False)
	ring(scarecrow, deg=305, r=9.8)
	for deg in POLES:
		ring(pole, 3.2, deg=deg, r=10.0, solid=False)
	lines(3.15, leafy, 0.6, 0.42)
	for k in range(10):   # pumpkins round the fountain, some with a light by them
		ring(pumpkin, 0.26 + 0.07 * (k % 3), ("e8923a", "d97a3a", "f0c878")[k % 3], deg=k * 36 + 10, r=3.75, solid=False)
		if k % 2:
			ring(mi.candle, 0, 0, 0, 0.16, deg=k * 36 + 22, r=3.8, solid=False)
	ring(pour_stand, deg=STANDS["hang"], r=8.6, solid=False)
	ring(taste_stand, deg=STANDS["wish"], r=8.6, solid=False)
	ring(crate_stand, deg=STANDS["wisps"], r=8.6, solid=False)
	p = at(196, 9.0)
	light(p[0], p[1], 1.2, "ff9a4d", 7.0, 1.6, True)
	for deg in (20, 110, 290):
		p = at(deg, 7.0)
		light(p[0], p[1], 2.6, "ffcf8a", 8.0, 1.1)


def toadlet(p=(0, 0, 0), k=1.0, cap="d9566a"):
	"""A mushroom that has made up its mind to leave."""
	x, y, z = p
	L([(0, 0), (0.09 * k, 0), (0.115 * k, 0.07 * k), (0.09 * k, 0.17 * k), (0.07 * k, 0.20 * k), (0, 0.20 * k)], CREAM, (x, y, z), seg=14)
	L([(0.0, 0.17 * k), (0.17 * k, 0.17 * k), (0.21 * k, 0.21 * k), (0.18 * k, 0.29 * k), (0.10 * k, 0.36 * k), (0, 0.38 * k)], cap, (x, y, z), seg=18)
	for j in range(6):
		a = j * 1.9
		S(0.030 * k, LINEN, (x + math.cos(a) * 0.13 * k, y + math.sin(a) * 0.13 * k, z + (0.31 - 0.02 * (j % 2)) * k), (1, 1, 0.6), 8)
	for s in (-1, 1):
		S(0.016 * k, NAVY, (x + s * 0.040 * k, y - 0.098 * k, z + 0.115 * k), (0.8, 0.5, 1.3), 8)
		S(0.050 * k, "c9a27a", (x + s * 0.055 * k, y - 0.02 * k, z + 0.01 * k), (0.8, 1.3, 0.6), 8)
		S(0.018 * k, PINK, (x + s * 0.066 * k, y - 0.088 * k, z + 0.085 * k), (1, 0.4, 0.7), 8)


# ---- Night of Falling Stars --------------------------------------------------------------------------

def star(r, col, p=(0, 0, 0), thick=0.05):
	pts = [(math.sin(TAU * k / 10) * r * (1 if k % 2 == 0 else 0.48), math.cos(TAU * k / 10) * r * (1 if k % 2 == 0 else 0.48)) for k in range(10)]
	return prism(pts, thick, col, (p[0], p[1] + thick / 2, p[2]))


def flat_star(r, col, p):
	star(r, col, (0, 0, 0), 0.02).matrix_basis = mi.Matrix.Translation(p) @ mi.Matrix.Rotation(math.pi / 2, 4, "X")


def telescope():
	C(1.5, 1.42, 0.16, "8a84ac", seg=30)
	T(1.30, 0.03, GOLD, (0, 0, 0.17), seg=36)
	for k in range(12):
		a = k * TAU / 12
		flat_star(0.09, HONEY + "*", (math.cos(a) * 1.12, math.sin(a) * 1.12, 0.17))
	for k in range(3):
		a = k * TAU / 3 + 0.5
		R((math.cos(a) * 0.75, math.sin(a) * 0.75, 0.16), (0, 0, 1.55), 0.055, WALNUT, 10, 0.045)
	S(0.17, GOLD, (0, 0, 1.58), seg=14)
	a, b = (0, 1.0, 1.05), (0, -1.55, 2.75)

	def go(t):
		return tuple(a[k] + (b[k] - a[k]) * t for k in range(3))
	for t0, t1, r, col in ((0.10, 0.50, 0.13, COPPER), (0.45, 0.92, 0.19, NAVY), (0.90, 1.0, 0.23, GOLD), (0.44, 0.49, 0.215, GOLD), (0.02, 0.12, 0.085, WALNUT), (0.992, 1.004, 0.20, "bfe8ff*")):
		R(go(t0), go(t1), r, col, 20)
	for t in (0.60, 0.72, 0.84):
		q = go(t)
		star(0.06, GOLD, (0.19, q[1], q[2]), 0.02)
	B((0.9, 0.5, 0.42), OAK, (0, 1.55, 0.37), bev=0.03)


def armillary():
	L([(0, 0), (0.62, 0), (0.56, 0.12), (0.30, 0.20), (0.14, 0.50), (0.10, 1.05), (0.16, 1.12), (0, 1.12)], "8a84ac", seg=22)
	for k, (r, x, z) in enumerate(((0.95, 90, 0), (0.88, 90, 70), (0.82, 20, 30), (0.76, 65, 120))):
		T(r, 0.026, (GOLD, COPPER)[k % 2], (0, 0, 2.15), (x, 0, z), 44)
	S(0.20, "ffd98a*", (0, 0, 2.15), seg=16)
	for k in range(5):
		a = k * 1.4
		S(0.07, ("bfe8ff*", LILAC, TEAL, ROSE, "ffe9a8*")[k], (math.cos(a) * 0.55, math.sin(a) * 0.55, 2.15 + 0.3 * math.sin(a * 2)), seg=10)


def blanket(col, trim):
	B((1.9, 1.5, 0.05), trim, (0, 0, 0.035), bev=0.02)
	B((1.72, 1.32, 0.05), col, (0, 0, 0.045), bev=0.02)
	for k in range(5):
		flat_star(0.10, trim, (-0.62 + k * 0.31, -0.42 + 0.84 * (k % 2), 0.068))
	for x, c in ((-0.55, ROSE), (0.05, HONEY), (0.58, LILAC)):
		S(0.26, c, (x, 0.52, 0.19), (1, 0.62, 0.62), 12)
	mi.mug(-0.15, -0.10, 0.07)
	mi.mug(0.30, -0.22, 0.07)
	L([(0, 0), (0.09, 0), (0.12, 0.10), (0.07, 0.19), (0, 0.20)], COPPER, (0.55, 0.05, 0.07), seg=14)


def star_pole(h=3.6):
	L([(0, 0), (0.22, 0), (0.18, 0.08), (0.05, 0.14), (0.04, h), (0, h)], NAVY, seg=12)
	T(0.055, 0.015, GOLD, (0, 0, h * 0.5), seg=12)
	T(0.36, 0.022, GOLD, (0, 0, h + 0.34), (90, 0, 0), 24)
	star(0.27, "ffe79a*", (0, 0, h + 0.34), 0.07)


def twinkle(p, i):
	if i % 3 == 1:
		star(0.13, ("ffe79a*", "cfe8ff*", "f3dcff*")[i // 3 % 3], (p[0], p[1], p[2] - 0.18), 0.03)
		R(p, (p[0], p[1], p[2] - 0.07), 0.004, IRON, 4)
	else:
		S(0.028, "fff4d0*", (p[0], p[1], p[2] - 0.03), seg=6)


def frame_stand():
	stand_frame("34406f", "ffe9a8")
	T(0.42, 0.03, GOLD, (0, 0.05, 1.42), (90, 0, 0), 30)
	T(0.30, 0.018, COPPER, (0, 0.05, 1.42), (90, 40, 0), 26)
	for k in range(6):
		star(0.09, "bfe8ff*", (math.cos(k * 1.05) * 0.42, 0.04, 1.42 + math.sin(k * 1.05) * 0.42), 0.03)


def name_stand():
	stand_frame("6a5aa8", "cfe4ff")
	B((0.62, 0.42, 0.03), WALNUT, (0, 0, 0.93), bev=0.01)
	for s in (-1, 1):
		B((0.27, 0.38, 0.03), LINEN, (s * 0.14, 0, 0.955), (0, s * -4, 0), 0.005)
		mi.candle(s * 0.58, 0.08, 0.91, 0.15 + 0.02 * s)
	for k in range(9):
		S(0.012, NAVY, (-0.2 + 0.05 * k, -0.10 + 0.07 * (k % 4), 0.978), seg=6)
	R((0.38, 0.1, 0.92), (0.50, 0.18, 1.22), 0.014, CREAM, 6, 0.003)


def bell_stand():
	stand_frame("3f6f8a", "ffe9a8")
	L([(0.0, 0.42), (0.06, 0.40), (0.15, 0.30), (0.20, 0.06), (0.25, 0.0), (0.20, 0.0), (0.12, 0.28), (0, 0.33)], GOLD, (0, 0.05, 1.45), seg=22)
	S(0.05, IRON, (0, 0.05, 1.46), seg=10)
	for x in (-0.28, 0.28):
		R((x, 0.05, 0.92), (x, 0.05, 2.0), 0.03, WALNUT)
	R((-0.32, 0.05, 1.98), (0.32, 0.05, 1.98), 0.035, WALNUT)
	R((0, 0.05, 1.86), (0, 0.05, 1.98), 0.012, IRON)


def stars():
	ring(telescope, deg=196, r=10.4, turn=180)
	ring(armillary, deg=5, r=11.6)
	for k, (deg, r, col, trim) in enumerate(((82, 11.2, "3d4a8a", "ffe9a8"), (100, 11.4, "7a4a7a", "ffd9e8"), (257, 11.0, "2f6f7a", "ffe9a8"), (284, 11.2, "5a4a9a", "cfe4ff"), (308, 10.6, "8a4a5a", "ffe9a8"), (173, 12.2, "3d4a8a", "cfe4ff"), (218, 13.2, "5a4a9a", "ffd9e8"))):
		ring(blanket, col, trim, z=0.09, deg=deg, r=r, turn=8 * (-1) ** k, solid=False)
	for deg in POLES:
		ring(star_pole, deg=deg, r=10.0, solid=False)
	lines(3.55, twinkle, 0.5, 0.38)
	ring(frame_stand, deg=STANDS["hang"], r=8.6, solid=False)
	ring(name_stand, deg=STANDS["wish"], r=8.6, solid=False)
	ring(bell_stand, deg=STANDS["wisps"], r=8.6, solid=False)
	for deg in (15, 105, 195, 285):
		p = at(deg, 8.5)
		light(p[0], p[1], 2.8, "a9bcff", 8.0, 0.9)


# ---- what the games send out --------------------------------------------------------------------------

def petal():
	S(0.22, PINK + "*", (0, 0, 0), (1, 0.62, 0.16), 10)
	S(0.15, "ffe3f0*", (0.05, 0, 0.03), (1, 0.6, 0.18), 10)


def big_star():
	star(0.34, "ffe79a*", (0, 0, 0), 0.12)
	star(0.20, "fffbe0*", (0, -0.06, 0), 0.06)


KINDS = {"bloom": bloom, "harvest": harvest, "stars": stars, "catch_petal": lambda: put(petal, solid=False),
	"catch_toadlet": lambda: put(toadlet, (0, 0, 0), 1.7, solid=False), "catch_star": lambda: put(big_star, solid=False)}


def build(kind):
	bpy.ops.wm.read_factory_settings(use_empty=True)
	mi.HATS.clear()
	mi.FLIP = 1
	mi.marks = []
	mi.rng = random.Random(kind)
	KINDS[kind]()
	parts = mi.join(16)
	if "Paint" in parts and not kind.startswith("catch"):
		mi.shade(parts["Paint"], 40, False)
	for o in parts.values():
		o.data.color_attributes.active_color = o.data.color_attributes["Col"]
	path = OUT / f"{kind}.glb"
	bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", export_yup=True, export_materials="EXPORT", export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_texcoords=False, export_animations=False)
	print("DRESSED", kind, {k: len(o.data.polygons) for k, o in parts.items()}, len(mi.marks), "marks", path.stat().st_size // 1000, "KB")


if __name__ == "__main__":
	for kind in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) or KINDS:
		build(kind)
