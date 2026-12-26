# What the four festivals do together (scripts/town/together.gd): paper lanterns to hold, the big one that everybody
# has patched, mugs, buds that open, lamps on stakes, and what's lying about the day before. Front is -Y.
import math
import random

import make_interiors as mi
from make_interiors import B, C, S, T, R, L, OAK, PINE, WALNUT, GOLD, IRON, COPPER, LINEN, LEAF, LEAF2, MOSS
from worn import uneven

CANE = "b98d56"
BRASS = "c9a253"
ROPE = "cdb48a"


def _paper(r, h, z, col, ribs=7, seg=20, seed=0, patches=()):
	"""Paper over cane hoops: it goes in a little between one hoop and the next, and it isn't quite round."""
	pts = []
	n = ribs * 4
	for i in range(n + 1):
		t = i / n
		a = (t - 0.5) * 2.0
		w = r * math.sqrt(max(1 - (abs(a) ** 2.6) * 0.72, 0.05))
		pts.append((w * (1 - 0.035 * abs(math.sin(t * ribs * math.pi))), z + t * h))
	uneven(L(pts, col, seg=seg), r * 0.03, 5.0 / max(r, 0.2), seed)
	for k in range(1, ribs):
		t = k / ribs
		a = (t - 0.5) * 2.0
		T(r * math.sqrt(1 - (abs(a) ** 2.6) * 0.72) * 1.004, r * 0.011, CANE, (0, 0, z + t * h), seg=seg)
	w = r * math.sqrt(0.28)
	for zz in (z, z + h):
		L([(w * 0.80, -r * 0.05), (w * 1.05, -r * 0.05), (w * 1.05, r * 0.05), (w * 0.80, r * 0.05), (w * 0.80, -r * 0.05)], WALNUT, (0, 0, zz), seg=seg)
	return w


def _hand(col):
	R((0, 0, 0.0), (0, 0, -0.10), 0.0035, ROPE, 6)
	w = _paper(0.135, 0.30, -0.44, col, 6, 18, 3)
	for s in (-1, 1):
		R((s * w * 0.95, 0, -0.14), (0, 0, -0.09), 0.003, IRON, 5)
	S(0.012, WALNUT, (0, 0, 0.0), seg=8)
	R((0, 0, -0.45), (0, 0, -0.50), 0.003, ROPE, 5)
	L([(0, 0), (0.014, 0.0), (0.010, 0.05), (0.004, 0.065), (0, 0.065)], "b5594a", (0, 0, -0.56), seg=8)


def fest_lantern():
	_hand("efe2c4")


def fest_lantern_lit():
	_hand("ffcf86*")
	S(0.05, "fff1cc*", (0, 0, -0.40), (1, 1, 1.2), 10)


PATCHES = ("f0e4c8", "e8c9a0", "d9b7b0", "efe0b0", "c9cfe0", "e6d3c0")


def _great(lit):
	r, h, z = 0.78, 1.55, 0.62
	w = _paper(r, h, z, "ffd592*" if lit else "eadcbd", 8, 32, 5)
	rng = random.Random(8)
	for k in range(26):         # everybody has mended it once, with whatever paper they had
		a = rng.uniform(0, math.tau)
		t = rng.uniform(0.14, 0.86)
		q = r * math.sqrt(1 - (abs((t - 0.5) * 2) ** 2.6) * 0.72) * 1.004
		col = rng.choice(PATCHES)
		if lit:
			col = {"c9cfe0": "ffe6c2", "d9b7b0": "ffbf94"}.get(col, "ffdca0") + "*"
		s = rng.uniform(0.13, 0.25)
		ob = B((s, 0.006, s * rng.uniform(0.7, 1.1)), col, (math.cos(a) * q, math.sin(a) * q, z + t * h), (rng.uniform(-7, 7) - (t - 0.5) * 26, rng.uniform(-14, 14), math.degrees(a) + 90), 0)
		if k % 2 == 0:
			c, d = math.cos(a), math.sin(a)
			for j in range(4):
				u = (j - 1.5) * s * 0.26
				R((c * (q + 0.008) - d * u, d * (q + 0.008) + c * u, z + t * h - s * 0.40), (c * (q + 0.008) - d * u, d * (q + 0.008) + c * u, z + t * h - s * 0.32), 0.004, "8a5a4a", 5)
	for k in range(4):
		a = k * math.pi / 2 + 0.4
		R((math.cos(a) * w, math.sin(a) * w, z + h), (0, 0, z + h + 0.30), 0.010, ROPE, 7)
	T(0.055, 0.012, BRASS, (0, 0, z + h + 0.35), (90, 0, 0), 14)
	S(0.03, ROPE, (0, 0, z + h + 0.30), (1.2, 1.2, 0.9), 8)


def fest_great():
	_great(False)


def fest_great_lit():
	_great(True)


def fest_cradle():
	for a in (0, 90):
		B((1.60, 0.12, 0.10), OAK, (0, 0, 0.10 + a / 900), (0, 0, a + 45), 0.012, 2)
	for k in range(4):
		a = k * math.pi / 2 + math.pi / 4
		c, s = math.cos(a), math.sin(a)
		B((0.10, 0.10, 0.58), OAK, (c * 0.72, s * 0.72, 0.33), (0, 0, math.degrees(a)), 0.012, 2)
		R((c * 0.72, s * 0.72, 0.18), (c * 0.40, s * 0.40, 0.14), 0.028, WALNUT, 8)
		T(0.075, 0.012, ROPE, (c * 0.72, s * 0.72, 0.50), seg=12)
	T(0.60, 0.035, WALNUT, (0, 0, 0.56), seg=30)
	R((0.62, -0.72, 0), (0.62, -0.72, 0.95), 0.030, WALNUT, 10, 0.026)       # the taper, on its own post
	C(0.055, 0.075, 0.035, BRASS, (0.62, -0.72, 0.95), seg=14)
	uneven(C(0.030, 0.026, 0.20, "f1e6cc", (0.62, -0.72, 0.985), seg=12), 0.004, 20.0, 2)
	S(0.016, "ffd27a*", (0.62, -0.72, 1.215), (1, 1, 1.9), 8)
	C(0.13, 0.12, 0.03, OAK, (0.62, -0.72, 0), seg=12)


def _mug(x=0.0, y=0.0, z=0.0, turn=0.0, brew="c67fb0*"):
	for k in range(11):          # staves, each its own piece of wood
		a = k * math.tau / 11
		B((0.027, 0.011, 0.125), ("a9784a", "9a6a40", "b38555")[k % 3], (x + math.cos(a) * 0.043, y + math.sin(a) * 0.043, z + 0.064), (0, 0, math.degrees(a) + 90), 0.003)
	C(0.041, 0.041, 0.012, OAK, (x, y, z + 0.004), seg=16)
	for zz in (0.024, 0.104):
		T(0.050, 0.0042, COPPER, (x, y, z + zz), seg=22)
	C(0.040, 0.040, 0.004, brew, (x, y, z + 0.108), seg=16)
	c, s = math.cos(turn), math.sin(turn)
	pts = [(0.047, 0.104), (0.082, 0.100), (0.092, 0.070), (0.082, 0.038), (0.047, 0.030)]
	for p, q in zip(pts, pts[1:]):
		R((x + c * p[0], y + s * p[0], z + p[1]), (x + c * q[0], y + s * q[0], z + q[1]), 0.0075, WALNUT, 8)
		S(0.0078, WALNUT, (x + c * q[0], y + s * q[0], z + q[1]), seg=8)


def fest_mug():
	_mug(-0.085, 0, -0.065)      # held by its handle


def fest_rack():
	for x in (-0.44, 0.44):      # two barrels and a door off its hinges
		L([(0, 0), (0.22, 0), (0.262, 0.20), (0.27, 0.36), (0.262, 0.52), (0.22, 0.72), (0, 0.72)], "95683f", (x, 0, 0), seg=22)
		for zz, rr in ((0.07, 0.240), (0.22, 0.268), (0.50, 0.268), (0.65, 0.240)):
			T(rr, 0.010, IRON, (x, 0, zz), seg=26)
	for k in range(4):
		B((1.55, 0.155, 0.045), PINE if k % 2 else "a9763f", (0, -0.24 + k * 0.16, 0.745), (0, 0, (-1) ** k * 0.2), 0.006)
	B((0.10, 0.62, 0.02), IRON, (-0.60, 0, 0.775), bev=0.004)
	uneven(B((0.62, 0.50, 0.008), LINEN, (0.10, -0.03, 0.774), (0, 0, 5), 0), 0.004, 9.0)
	rng = random.Random(4)
	for k in range(11):
		_mug(-0.36 + (k % 4) * 0.23 + rng.uniform(-0.02, 0.02), -0.15 + (k // 4) * 0.155, 0.778, rng.uniform(0, 6), ("c67fb0*", "8fb6e6*", "e0b36a*")[k % 3])
	L([(0, 0), (0.055, 0.010), (0.075, 0.045), (0.075, 0.07), (0.068, 0.07), (0.066, 0.045), (0, 0.018)], COPPER, (0.60, -0.10, 0.775), seg=18)
	R((0.66, -0.10, 0.83), (0.74, 0.16, 0.86), 0.009, WALNUT, 8)
	mi.light(0, 0, 1.3, "ffd9a0", 4.0, 0.6)


def _stem(h):
	uneven(R((0, 0, 0), (0.04, 0, h * 0.5), 0.040, MOSS, 10, 0.034), 0.006, 12)
	uneven(R((0.04, 0, h * 0.5), (0, 0, h), 0.034, LEAF, 10, 0.040), 0.005, 12)
	for k in range(5):
		a = k * 2.4
		z = h * (0.06 + 0.11 * k)
		for j in range(4):
			S(0.105 - 0.017 * j, LEAF if k % 2 else LEAF2, (math.cos(a) * (0.09 + 0.10 * j), math.sin(a) * (0.09 + 0.10 * j), z + 0.075 * j - 0.018 * j * j), (1.0, 1.0, 0.22), 10)


def _petal(a, r, up, tilt, size, col):
	ob = S(size, col, (math.cos(a) * r, math.sin(a) * r, up), (1, 0.55, 0.13), 14)
	uneven(ob, 0.012, 9.0, a)
	ob.rotation_euler = (0, tilt, a)


def fest_bud():
	_stem(0.72)
	for k in range(6):
		_petal(k * math.tau / 6, 0.075, 0.93, -1.42, 0.215, "c5cfee" if k % 2 else "b4bfe6")
	S(0.11, "a9b4de", (0, 0, 0.92), (1, 1, 1.9), 14)
	for k in range(5):
		_petal(k * math.tau / 5 + 0.3, 0.085, 0.80, -1.30, 0.110, LEAF)


def fest_open():
	_stem(0.72)
	for n, r, up, tilt, size, col in ((9, 0.27, 0.82, -0.30, 0.27, "d5defa"), (7, 0.18, 0.90, -0.75, 0.21, "e6ebff"), (5, 0.09, 0.95, -1.10, 0.14, "f6f4ff")):
		for k in range(n):
			_petal(k * math.tau / n + size * 7, r, up, tilt, size, col)
	S(0.075, "fff0b8*", (0, 0, 0.93), (1, 1, 0.8), 14)
	for k in range(9):
		a = k * math.tau / 9
		R((math.cos(a) * 0.05, math.sin(a) * 0.05, 0.95), (math.cos(a) * 0.12, math.sin(a) * 0.12, 1.09), 0.004, "e8d9a0", 5)
		S(0.016, "fff6d0*", (math.cos(a) * 0.12, math.sin(a) * 0.12, 1.10), seg=8)


def fest_stake():
	uneven(R((0, 0, 0), (0, 0, 1.02), 0.024, WALNUT, 10, 0.020), 0.003, 14)
	C(0.075, 0.085, 0.022, IRON, (0, 0, 1.02), seg=12)
	for k in range(6):
		a = k * math.tau / 6
		R((math.cos(a) * 0.076, math.sin(a) * 0.076, 1.04), (math.cos(a) * 0.066, math.sin(a) * 0.066, 1.24), 0.0055, IRON, 6)
	L([(0, 0.0), (0.102, 0.0), (0.082, 0.024), (0.034, 0.078), (0.016, 0.088), (0, 0.088)], IRON, (0, 0, 1.24), seg=18)
	T(0.026, 0.005, BRASS, (0, 0, 1.352), (90, 0, 0), 12)
	uneven(C(0.024, 0.021, 0.085, "f1e6cc", (0, 0, 1.042), seg=12), 0.004, 24.0, 1)
	R((0, 0, 1.125), (0.002, 0, 1.142), 0.0025, "3a3030", 5)
	for k in range(4):           # stones to keep it standing
		a = k * 1.6 + 0.3
		uneven(S(0.07, "8d87a0" if k % 2 else "a29bb4", (math.cos(a) * 0.085, math.sin(a) * 0.085, 0.03), (1.1, 0.9, 0.65), 10), 0.014, 12, k)


def fest_snuffer():
	for x in (-0.26, 0.26):
		for y in (-0.18, 0.18):
			R((x, y, 0), (x * 0.86, y * 0.86, 0.72), 0.024, OAK, 8, 0.020)
	B((0.70, 0.50, 0.04), WALNUT, (0, 0, 0.74), bev=0.010, seg=2)
	uneven(B((0.44, 0.52, 0.010), "39427e", (0, 0, 0.766), bev=0), 0.004, 8)
	uneven(B((0.44, 0.010, 0.20), "39427e", (0, -0.258, 0.67), (3, 0, 0), 0), 0.004, 8)
	for k in range(7):
		S(0.009, "efd890", (-0.17 + k * 0.057, -0.10 + 0.13 * math.sin(k * 2.2), 0.773), (1, 1, 0.3), 8)
	L([(0.052, 0), (0.046, 0.030), (0.020, 0.075), (0.008, 0.090), (0, 0.092)], BRASS, (-0.17, -0.03, 0.774), seg=18)
	R((-0.17, -0.03, 0.862), (0.24, 0.09, 0.80), 0.008, BRASS, 10)
	T(0.024, 0.006, BRASS, (0.262, 0.096, 0.798), seg=14)
	uneven(C(0.030, 0.028, 0.12, "f1e6cc", (0.17, -0.13, 0.774), seg=12), 0.005, 22.0, 3)


def fest_eve():
	"""A ladder, two crates with straw in them and a good deal of rope."""
	for s in (-1, 1):
		R((s * 0.27, -0.42, 0), (s * 0.19, 0, 2.05), 0.028, OAK, 8, 0.024)
		R((s * 0.25, 0.46, 0), (s * 0.18, 0.02, 2.05), 0.022, PINE, 8)
	for k in range(7):
		t = (k + 0.7) / 7.4
		B((0.52 - 0.15 * t, 0.075, 0.026), PINE, (0, -0.42 + 0.42 * t, 2.05 * t), bev=0.004)
	B((0.44, 0.22, 0.035), OAK, (0, 0.0, 2.06), bev=0.006)
	R((-0.23, -0.2, 0.9), (-0.22, 0.25, 0.9), 0.005, ROPE, 6)
	rng = random.Random(6)
	for x, y, turn, w in ((0.98, 0.10, 8, 0.66), (1.12, -0.62, -14, 0.52)):
		c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
		for k in range(3):
			for side in (-1, 1):
				B((w, 0.022, 0.095), PINE if (k + side) % 2 else "b98a55", (x - s * side * 0.21, y + c * side * 0.21, 0.065 + k * 0.112), (0, 0, turn), 0.004)
				B((0.022, 0.42, 0.095), "b98a55" if k % 2 else PINE, (x + c * side * w / 2, y + s * side * w / 2, 0.065 + k * 0.112), (0, 0, turn), 0.004)
		B((w - 0.02, 0.41, 0.20), "8a6a3c", (x, y, 0.12), (0, 0, turn), 0)
		for k in range(70):
			u, v, a = rng.uniform(-w / 2 + 0.05, w / 2 - 0.05), rng.uniform(-0.17, 0.17), rng.uniform(0, 3.1)
			px, py, pz = x + c * u - s * v, y + s * u + c * v, rng.uniform(0.23, 0.33)
			R((px, py, pz), (px + math.cos(a) * 0.09, py + math.sin(a) * 0.09, pz + rng.uniform(-0.02, 0.05)), 0.0035, "d9bd78" if k % 3 else "c4a45c", 4)
	for k in range(5):
		T(0.19 - 0.006 * k, 0.017, ROPE, (-0.72 + 0.01 * (k % 2), -0.30, 0.02 + k * 0.028), (rng.uniform(-3, 3), rng.uniform(-3, 3), 0), 24)
	R((-0.53, -0.30, 0.03), (-0.20, -0.62, 0.015), 0.016, ROPE, 7)
	T(0.055, 0.016, BRASS, (-0.16, -0.65, 0.02), seg=14)


def fest_post():
	"""What the garland is tied to: a spruce pole with its bark off, wedged in a tub of stones."""
	L([(0, 0), (0.20, 0), (0.235, 0.16), (0.25, 0.34), (0.225, 0.34), (0.215, 0.27), (0, 0.27)], "95683f", seg=18)
	for zz, rr in ((0.07, 0.217), (0.26, 0.248)):
		T(rr, 0.008, IRON, (0, 0, zz), seg=22)
	for k in range(8):
		a = k * math.tau / 8
		uneven(S(0.062, "8d87a0" if k % 2 else "a29bb4", (math.cos(a) * 0.135, math.sin(a) * 0.135, 0.29), (1.1, 0.9, 0.7), 9), 0.012, 14, k)
	uneven(R((0, 0, 0.05), (0, 0, 3.20), 0.045, PINE, 12, 0.032), 0.005, 9.0)
	for k in range(4):
		T(0.040, 0.008, ROPE, (0, 0, 3.02 + k * 0.016), seg=14)
	S(0.034, WALNUT, (0, 0, 3.21), (1, 1, 0.7), 10)


def fest_garland():
	"""Six metres of it, hung between its two ends at x = -3 and 3, z = 0."""
	n = 40
	pts = [(-3 + 6 * i / n, 0, -0.62 * 4 * (i / n) * (1 - i / n)) for i in range(n + 1)]
	rng = random.Random(9)
	for p, q in zip(pts, pts[1:]):
		R(p, q, 0.013, ROPE, 6)
	cloth = ("a8574e", "e9dcc0", "5b6fa8", "d0a458", "6f8f68")
	for i, p in enumerate(pts[1:-1]):
		if i % 3 == 1:
			ob = mi.prism([(-0.15, 0), (0.15, 0), (rng.uniform(-0.02, 0.02), -0.40)], 0.006, cloth[(i // 3) % 5])
			if ob is not None:
				ob.location = (p[0], p[1], p[2] - 0.01)
				ob.rotation_euler = (rng.uniform(-0.12, 0.12), 0, rng.uniform(-0.15, 0.15))
		else:
			for k in range(2):
				S(0.045, (LEAF, LEAF2, MOSS)[(i + k) % 3], (p[0] + rng.uniform(-0.04, 0.04), rng.uniform(-0.03, 0.03), p[2] + rng.uniform(-0.04, 0.02)), (1.4, 0.7, 0.35), 8)
	for x in (-3, 3):
		T(0.045, 0.012, ROPE, (x, 0, 0), (90, 0, 0), 12)


ALL = (fest_lantern, fest_lantern_lit, fest_great, fest_great_lit, fest_cradle, fest_mug, fest_rack, fest_bud, fest_open, fest_stake, fest_snuffer, fest_eve, fest_post, fest_garland)
