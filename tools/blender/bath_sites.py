# The bath house at the top of Weavers' Lane (scripts/town/bath_house.gd): a floor with a view, a roof on posts, a
# basin to sit round with one's feet in, and a room behind a curtain with a tub for one. Fronts face -Y.
import math

import make_interiors as mi
from make_interiors import B, C, GOLD, L, LEAF, LEAF2, OAK, PINE, R, S, T, TAU, WALNUT, WARM, put

W, D = 8.8, 7.2
PALE, STONE, DARK = "fff4e0", "cfc8dc", "a39cb8"
SEA, FOAM, ROSE = "5fa8a0", "bfe6de", "e8a0b4"
ROOF = "7d5a94"
POOL = (-1.55, 0.15, 4.3, 3.7)      # middle, and how wide and deep it is outside
mi.SEATS["foot_seat"] = (0.60, 0.04)


def foot_seat():
	B((0.86, 0.46, 0.42), STONE, (0, 0, 0.21), bev=0.05, seg=2)
	B((0.80, 0.40, 0.05), PALE, (0, 0, 0.435), bev=0.02)


def floor():
	B((W, D, 0.24), STONE, (0, 0, -0.13), bev=0.04)
	n, m = 11, 9
	for i in range(n):
		for j in range(m):
			col = ("f2e6da", "e6dcec", "dcece6")[(i + 2 * j) % 3]
			B((W / n - 0.03, D / m - 0.03, 0.04), col, (-W / 2 + (i + 0.5) * W / n, -D / 2 + (j + 0.5) * D / m, -0.015), bev=0.008)
	B((W - 0.3, D - 0.3, 5.0), DARK, (0, 0, -2.7), bev=0.05)
	for i in range(5):     # blind arches, looked at from down the hill
		x = -W / 2 + 0.95 + i * 1.72
		for y in (-D / 2 + 0.12, D / 2 - 0.12):
			B((0.26, 0.14, 3.2), STONE, (x - 0.86, y, -1.85), bev=0.03)
			for k in range(9):
				a = math.pi * (k + 0.5) / 9
				B((0.30, 0.16, 0.18), (STONE, "b9b2cc")[k % 2], (x + math.cos(a) * 0.72, y, -1.35 + math.sin(a) * 0.72), (0, 90 - math.degrees(a), 0), 0.02)


def basin_corner():
	B((0.46, 0.46, 0.50), "b9b2cc", (0, 0, 0.25), bev=0.05)
	S(0.13, GOLD, (0, 0, 0.58), seg=12)


def basin_floor():
	x, y, w, d = POOL
	B((w - 0.5, d - 0.5, 0.05), SEA, (x, y, 0.03), bev=0)
	n = 14
	for k in range(n):         # a band of mosaic round the inside
		for s in (-1, 1):
			B((0.20, 0.02, 0.12), (SEA, FOAM, ROSE)[k % 3], (x - w / 2 + 0.55 + k * (w - 1.1) / (n - 1), y + s * (d / 2 - 0.47), 0.36), bev=0.004)
	for k in range(12):
		for s in (-1, 1):
			B((0.02, 0.20, 0.12), (SEA, FOAM, ROSE)[k % 3], (x + s * (w / 2 - 0.47), y - d / 2 + 0.55 + k * (d - 1.1) / 11, 0.36), bev=0.004)


def spout():
	"""A little stone dragon, asleep, with the water coming out by her chin."""
	B((0.9, 0.5, 0.85), "b9b2cc", (0, 0, 0.42), bev=0.06, seg=2)
	S(0.30, "e9e2f2", (0, -0.02, 1.02), (1.35, 0.8, 0.72), 14)
	S(0.19, "e9e2f2", (0, -0.30, 0.98), (1.0, 1.1, 0.75), 14)
	for s in (-1, 1):
		S(0.030, "6b5f86", (s * 0.11, -0.44, 1.03), (1.5, 0.5, 0.35), 8)
		R((s * 0.13, -0.10, 1.18), (s * 0.24, 0.10, 1.42), 0.045, GOLD, 8, 0.012)
		S(0.15, "d6cbe6", (s * 0.40, 0.02, 1.00), (0.35, 0.8, 1.0), 10)
	for k in range(5):
		S(0.05, "d6cbe6", (0, 0.02 + k * 0.06, 1.24 - k * 0.03), (0.5, 0.8, 1.3), 8)
	R((0, -0.42, 0.86), (0, -0.62, 0.80), 0.055, GOLD, 10)


def post():
	C(0.21, 0.19, 0.22, STONE, seg=12)
	C(0.12, 0.10, 2.55, WALNUT, (0, 0, 0.2), seg=12)
	T(0.13, 0.03, GOLD, (0, 0, 0.36), seg=14)
	T(0.12, 0.03, GOLD, (0, 0, 2.62), seg=14)
	B((0.34, 0.34, 0.14), WALNUT, (0, 0, 2.78), bev=0.03)
	for s in (-1, 1):
		R((s * 0.05, 0, 2.30), (s * 0.55, 0, 2.86), 0.045, WALNUT, 6)


def roof():
	z = 2.95
	for y in (-D / 2 + 0.35, D / 2 - 0.35):
		B((W + 0.2, 0.20, 0.20), WALNUT, (0, y, z), bev=0.03)
	for x in (-W / 2 + 0.35, W / 2 - 0.35):
		B((0.20, D + 0.2, 0.20), WALNUT, (x, 0, z), bev=0.03)
	r, g, b = (int(ROOF[i:i + 2], 16) for i in (0, 2, 4))
	rows = 9
	for k in range(rows):      # a hipped roof, a ring of tiles at a time
		t0, t1 = k / rows, (k + 1) / rows
		m = 1.0 + 0.10 * math.sin(k * 2.4)
		col = "%02x%02x%02x" % tuple(min(255, int(c * m)) for c in (r, g, b))
		lift = lambda t: z + 0.02 + 1.75 * t ** 1.18
		hx, hy = lambda t: (W / 2 + 0.55) * (1 - t * 0.70), lambda t: (D / 2 + 0.55) * (1 - t * 0.84)
		tm = (t0 + t1) / 2
		for s in (-1, 1):
			run = hy(t0) - hy(t1)
			turn = math.degrees(math.atan2(lift(t1) - lift(t0), run))
			B((2 * hx(tm) + 0.12, math.hypot(run, lift(t1) - lift(t0)) + 0.09, 0.09), col, (0, s * hy(tm), lift(tm) + 0.05), (-s * (turn - 4), 0, 0), 0.015)
			run = hx(t0) - hx(t1)
			turn = math.degrees(math.atan2(lift(t1) - lift(t0), run))
			B((math.hypot(run, lift(t1) - lift(t0)) + 0.09, 2 * hy(tm) + 0.12, 0.09), col, (s * hx(tm), 0, lift(tm) + 0.05), (0, s * (turn - 4), 0), 0.015)
	for sx in (-1, 1):         # a ridge down each corner, over the ends of the tiles
		for sy in (-1, 1):
			way = [((W / 2 + 0.55) * (1 - t * 0.70) * sx, (D / 2 + 0.55) * (1 - t * 0.84) * sy, z + 0.10 + 1.75 * max(t, 0) ** 1.18) for t in (-0.015, 0.2, 0.4, 0.6, 0.8, 1.0)]
			for a, b in zip(way, way[1:]):
				R(a, b, 0.105, "6b4b86", 8)
			S(0.13, GOLD, way[0], seg=10)
	top = z + 1.75
	for s in (-1, 1):          # where the steam goes out
		for x in (-1.0, 0, 1.0):
			B((0.12, 0.12, 0.62), WALNUT, (x, s * 0.42, top + 0.25), bev=0.015)
		B((2.9, 0.85, 0.09), ROOF, (0, s * 0.33, top + 0.72), (-s * 34, 0, 0), 0.02)
	R((-1.45, 0, top + 0.98), (1.45, 0, top + 0.98), 0.07, GOLD, 8)
	for s in (-1, 1):
		S(0.12, GOLD, (s * 1.5, 0, top + 0.98), seg=10)


def rail(long):
	for k in range(int(long / 0.42) + 1):
		C(0.045, 0.045, 0.78, PALE, (-long / 2 + k * long / int(long / 0.42), 0, 0), seg=8)
	B((long + 0.1, 0.14, 0.09), STONE, (0, 0, 0.82), bev=0.03)


def screen(long, high=2.3):
	n = max(2, round(long / 0.42))
	for k in range(n):
		B((long / n - 0.015, 0.07, high - 0.62), (PINE, OAK)[k % 2], (-long / 2 + (k + 0.5) * long / n, 0, (high - 0.62) / 2 + 0.03), bev=0.012)
	for z in (high - 0.60, high):
		B((long, 0.11, 0.09), WALNUT, (0, 0, z), bev=0.015)
	for k in range(n + 1):
		B((0.035, 0.05, 0.56), WALNUT, (-long / 2 + k * long / n, 0, high - 0.30), bev=0.005)
	B((long, 0.045, 0.035), WALNUT, (0, 0, high - 0.30), bev=0.005)


def curtain():
	"""In two halves, with a moon: one walks through it."""
	R((-0.62, 0, 2.18), (0.62, 0, 2.18), 0.022, GOLD, 8)
	for s in (-1, 1):
		for k in range(5):
			x = s * (0.05 + (k + 0.5) * 0.11)
			B((0.112, 0.035, 0.95), "5f6fa8", (x, 0.02 * (-1) ** k, 1.70), bev=0.012)
	for j in range(11):
		a = 0.75 + j * 0.48
		S(0.034 * (1.2 - abs(j - 5) * 0.13), PALE, (-math.cos(a) * 0.17, -0.045, 1.74 + math.sin(a) * 0.17), (1, 0.5, 1), 8)


def shelf():
	for z in (0.35, 0.85, 1.35):
		B((1.5, 0.40, 0.05), OAK, (0, 0, z), bev=0.012)
	for s in (-1, 1):
		B((0.06, 0.42, 1.55), WALNUT, (s * 0.75, 0, 0.78), bev=0.012)
	dye = ("fff4e0", "f4b6cf", "bfe6de", "d6cff0", "ffe2a8")
	for i, z in enumerate((0.375, 0.875)):
		for k in range(4):
			for j in range(3 - (k + i) % 2):
				B((0.30, 0.30, 0.075), dye[(k + j + i) % 5], (-0.54 + k * 0.36, 0, z + 0.04 + j * 0.08), bev=0.03, seg=2)
	for k in range(4):
		L([(0, 0), (0.06, 0), (0.065, 0.13), (0.03, 0.17), (0.03, 0.21), (0, 0.21)], dye[k + 1], (-0.5 + k * 0.32, 0, 1.375), seg=10)


def lantern():
	R((0, 0, 0.55), (0, 0, 0.20), 0.010, GOLD, 5)
	S(0.17, WARM, (0, 0, 0), (1, 1, 1.12), 14)
	for z in (-0.17, 0.17):
		C(0.10, 0.10, 0.04, WALNUT, (0, 0, z - 0.02), seg=12)


def fern():
	L([(0, 0), (0.22, 0), (0.28, 0.34), (0.24, 0.38), (0, 0.34)], "c46a4f", seg=14)
	for k in range(12):
		a = k * TAU / 12
		R((0, 0, 0.34), (math.cos(a) * 0.30, math.sin(a) * 0.30, 0.78 + 0.12 * (k % 3)), 0.02, LEAF, 5)
		S(0.13, (LEAF, LEAF2)[k % 2], (math.cos(a) * 0.32, math.sin(a) * 0.32, 0.80 + 0.12 * (k % 3)), (1.2, 1.2, 0.5), 7)


def slippers():
	for k in range(4):
		for s in (-1, 1):
			B((0.09, 0.24, 0.03), ("d6a873", "b98552")[k % 2], (k * 0.32 + s * 0.06, 0, 0.02), bev=0.03, seg=2)
			S(0.05, ("f4b6cf", "8dc8e8", "c9b6ff", "ffe2a8")[k], (k * 0.32 + s * 0.06, -0.05, 0.045), (1, 1.2, 0.6), 8)


def bath_house():
	x, y, w, d = POOL
	put(floor, solid=False)
	put(lambda: B((W, D, 0.2), STONE, (0, 0, -0.105), bev=0), solid=True)
	put(basin_floor, solid=False)
	for sx in (-1, 1):
		for sy in (-1, 1):
			put(basin_corner, x=x + sx * (w / 2 - 0.23), y=y + sy * (d / 2 - 0.23))
	for k in range(4):         # one sits looking in
		sx = x - w / 2 + 0.46 + (k + 0.5) * (w - 0.92) / 4
		put(foot_seat, x=sx, y=y - d / 2 + 0.23, yaw=180)
		if k != 1 and k != 2:
			put(foot_seat, x=sx, y=y + d / 2 - 0.23)
	put(lambda: B((1.69, 0.46, 0.46), STONE, (0, 0, 0.23), bev=0.05), x=x, y=y + d / 2 - 0.23)
	for k in range(3):
		sy = y - d / 2 + 0.46 + (k + 0.5) * (d - 0.92) / 3
		put(foot_seat, x=x - w / 2 + 0.23, y=sy, yaw=90)
		put(foot_seat, x=x + w / 2 - 0.23, y=sy, yaw=-90)
	put(spout, x=x, y=y + d / 2 - 0.10)
	for px in (-W / 2 + 0.35, -1.35, 1.35, W / 2 - 0.35):
		for py in (-D / 2 + 0.35, D / 2 - 0.35):
			put(post, x=px, y=py)
	put(roof, solid=False)
	put(rail, W - 1.0, y=D / 2 - 0.30, solid=True)
	put(rail, D - 1.0, x=-W / 2 + 0.30, yaw=90, solid=True)
	put(rail, 2.6, x=W / 2 - 0.30, y=-1.9, yaw=90, solid=True)
	# her room: x 1.1 to 4.1, y 0 to 3.3
	put(screen, 3.2, x=1.10, y=1.62, yaw=90, solid=True)
	put(screen, 3.2, x=4.05, y=1.62, yaw=90, solid=True)
	put(screen, 2.95, x=2.575, y=3.22, solid=True)
	put(screen, 0.85, x=1.50, y=0.02, solid=True)
	put(screen, 0.85, x=3.65, y=0.02, solid=True)
	put(curtain, x=2.575, y=0.0, solid=False)
	put(shelf, x=W / 2 - 0.62, y=-1.6, yaw=-90, solid=True)
	put(fern, x=-W / 2 + 0.85, y=-D / 2 + 0.95)
	put(fern, x=1.75, y=-D / 2 + 0.85, size=0.85)
	put(slippers, x=-0.9, y=-D / 2 + 0.75, solid=False)
	for lx, ly in ((-3.0, -1.0), (-0.1, 1.6), (2.6, 1.6)):
		put(lantern, x=lx, y=ly, z=2.35, solid=False)
	mi.light(-1.5, 0.2, 2.2, "ffd59a", 6.5, 1.3)
	mi.light(2.6, 1.6, 2.0, "ffc98a", 4.0, 0.9, True)


ALL = (bath_house,)
