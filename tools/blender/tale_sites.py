# What the small stories leave lying about (scripts/story/errands.gd, scripts/story/kitchen.gd): a dress on its stand,
# a crate with straw in it, a hat, a row of cups, and the jars on Sorrel's counter.
import math
import random
import make_interiors as mi
from make_interiors import B, C, S, T, R, L, OAK, PINE, WALNUT, GOLD, IRON, LINEN
from worn import uneven

TAU = math.tau
STRAW = ("d9b76a", "c9a252", "e6cb86", "b98f47")


def shell(rows, thick, col):
	"""Cloth: rings of points from the bottom up, and the same again a little way in, joined at both ends."""
	import bmesh
	from mathutils import Vector
	bm = bmesh.new()
	n = len(rows[0])
	outer = [[bm.verts.new(p) for p in row] for row in rows]
	inner = [[bm.verts.new(Vector((p[0], p[1], p[2])) - Vector((p[0], p[1], 0)).normalized() * thick) for p in row] for row in rows]
	for i in range(len(rows) - 1):
		for k in range(n):
			j = (k + 1) % n
			bm.faces.new((outer[i][k], outer[i][j], outer[i + 1][j], outer[i + 1][k]))
			bm.faces.new((inner[i][j], inner[i][k], inner[i + 1][k], inner[i + 1][j]))
	for i in (0, len(rows) - 1):
		for k in range(n):
			j = (k + 1) % n
			f = (outer[i][j], outer[i][k], inner[i][k], inner[i][j])
			bm.faces.new(f if i == 0 else f[::-1])
	return mi.keep(bm, col)


def tale_stand():
	"""A dressmaker's stand: a turned foot, a pole, and linen over the shoulders."""
	uneven(L([(0, 0), (0.17, 0), (0.18, 0.018), (0.12, 0.05), (0.035, 0.085), (0.026, 0.12), (0.022, 0.60), (0.022, 0.86), (0, 0.86)], WALNUT, seg=24), 0.002, 30)
	for k in range(3):
		a = k * TAU / 3 + 0.5
		R((math.cos(a) * 0.05, math.sin(a) * 0.05, 0.07), (math.cos(a) * 0.24, math.sin(a) * 0.24, 0.022), 0.022, WALNUT, 10, 0.016)
		S(0.024, WALNUT, (math.cos(a) * 0.24, math.sin(a) * 0.24, 0.020), seg=10)
	L([(0, 0.80), (0.150, 0.80), (0.135, 0.90), (0.118, 0.99), (0.130, 1.08), (0.150, 1.19), (0.158, 1.27), (0.140, 1.36), (0.070, 1.42), (0.050, 1.46), (0.050, 1.50), (0, 1.50)], LINEN, seg=32, scale=(1, 0.72, 1))
	L([(0, 1.50), (0.052, 1.50), (0.054, 1.515), (0.030, 1.53), (0.014, 1.55), (0.022, 1.575), (0, 1.59)], WALNUT, seg=20, scale=(1, 0.80, 1))


def tale_pole():
	"""A hat stand to go on the floor: a turned foot and pole, and a head at the top of it."""
	uneven(L([(0, 0), (0.15, 0), (0.16, 0.018), (0.11, 0.045), (0.032, 0.08), (0.022, 0.13), (0.019, 0.45), (0.028, 0.50), (0.019, 0.55), (0.017, 1.05), (0.030, 1.10), (0.055, 1.14), (0.080, 1.19), (0.088, 1.25), (0.075, 1.31), (0.040, 1.345), (0, 1.35)], WALNUT, seg=28), 0.002, 31)


def tale_gown():
	"""The dress by itself, in white: what colour it is depends on who is looking (Errands)."""
	rng = random.Random(4)
	n = 120
	phase = [rng.uniform(-0.25, 0.25) for _ in range(9)]
	rows = []
	high = 0.985
	for i in range(23):
		t = i / 22
		z = 0.035 + (high - 0.035) * t
		wide = 0.128 + 0.315 * (1 - t) ** 1.15 + 0.075 * math.sin(math.pi * min(t * 1.02, 1)) ** 1.5
		row = []
		for k in range(n):
			a = k * TAU / n
			deep = (0.105 * (1 - t) ** 0.8 + 0.022) * min(1, (1 - t) * 6)
			fold = math.cos(a * 13 + phase[int(a / TAU * 9) % 9] * 0 + 0.7 * math.sin(a * 3)) * 0.62 + math.cos(a * 21 + 1.3) * 0.38
			r = wide * (1 + deep * fold)
			row.append((math.cos(a) * r, math.sin(a) * r * (0.80 + 0.14 * (1 - t)), z + (0.012 * fold * (1 - t) if i else 0.010 * fold)))
		rows.append(row)
	shell(rows, 0.006, "ffffff")
	body = []
	for z, r, y in ((0.965, 0.130, 0.73), (0.985, 0.126, 0.73), (1.03, 0.130, 0.73), (1.10, 0.143, 0.74), (1.17, 0.160, 0.77), (1.22, 0.168, 0.79), (1.27, 0.168, 0.76), (1.31, 0.163, 0.72)):
		body.append([(math.cos(k * TAU / n) * r, math.sin(k * TAU / n) * r * y - (0.012 if 1.14 < z < 1.26 and math.sin(k * TAU / n) < 0 else 0), z + (0.020 * math.cos(2 * k * TAU / n + math.pi) if z > 1.30 else 0)) for k in range(n)])
	shell(body, 0.006, "ffffff")
	for w in (-1, 1):
		sleeve = []
		for j in range(9):
			t = j / 8
			c = (w * (0.150 + 0.085 * t), 0.0, 1.352 - 0.20 * t)
			r = 0.050 + 0.026 * math.sin(math.pi * t) + 0.012 * t
			sleeve.append([(c[0] + math.cos(k * TAU / 48) * r * (1 + 0.07 * math.cos(k * TAU / 48 * 9) * t), c[1] + math.sin(k * TAU / 48) * r * (1 + 0.07 * math.cos(k * TAU / 48 * 9) * t), c[2] + w * 0.0 + math.cos(k * TAU / 48) * w * 0.030) for k in range(48)])
		shell(sleeve[::-1], 0.004, "ffffff")
		R((w * 0.125, -0.070, 1.30), (w * 0.115, 0, 1.392), 0.020, "ffffff", 10, 0.016)
		R((w * 0.115, 0, 1.392), (w * 0.125, 0.070, 1.30), 0.016, "ffffff", 10, 0.020)


def tale_sash():
	"""What stays white: the ribbon at the waist, and nine small buttons down the back."""
	L([(0.131, 0.968), (0.134, 0.972), (0.133, 1.004), (0.129, 1.008)], "fff6e6", seg=60, scale=(1, 0.75, 1))
	for w in (-1, 1):
		S(0.030, "fff6e6", (w * 0.032, 0.108, 0.992), (1.25, 0.35, 0.8), 14)
		R((w * 0.008, 0.106, 0.98), (w * 0.045, 0.165, 0.62), 0.010, "fff6e6", 8, 0.016)
	S(0.012, "fff6e6", (0, 0.113, 0.990), seg=10)
	for k in range(9):
		S(0.0065, "f2e2c0", (0, 0.099 + 0.030 * math.sin(k / 8 * math.pi * 0.8), 1.035 + k * 0.031), (1, 0.6, 1), 10)


def tale_crate():
	rng = random.Random(9)
	for s in (-1, 1):
		for k in range(3):
			ob = B((0.56, 0.016, 0.066), (PINE, "c79a62", "b98a54")[(k + (s > 0)) % 3], (rng.uniform(-0.003, 0.003), s * 0.165, 0.045 + k * 0.074), (rng.uniform(-1, 1), rng.uniform(-0.8, 0.8), 0), 0.004)
			B((0.016, 0.33, 0.066), ("c79a62", PINE, "ad7f4c")[(k + (s > 0)) % 3], (s * 0.272, 0, 0.045 + k * 0.074), (0, rng.uniform(-1, 1), 0), 0.004)
		for w in (-1, 1):
			B((0.030, 0.030, 0.225), OAK, (s * 0.255, w * 0.146, 0.1125), bev=0.004)
			for k in range(3):
				S(0.0045, IRON, (s * 0.252, w * 0.1745, 0.045 + k * 0.074), (1, 0.5, 1), 8)
	B((0.54, 0.32, 0.014), "ad7f4c", (0, 0, 0.012), bev=0)
	for k in range(230):       # straw, and five dents in it where bottles have stood before
		x, y = rng.uniform(-0.23, 0.23), rng.uniform(-0.125, 0.125)
		near = min(math.hypot(x - p[0], y - p[1]) for p in SEATS)
		z = 0.085 + 0.055 * min(near / 0.07, 1) + rng.uniform(-0.012, 0.012)
		a, l = rng.uniform(0, TAU), rng.uniform(0.03, 0.062)
		up = rng.uniform(-0.018, 0.018)
		x2, y2 = max(-0.25, min(0.25, x + math.cos(a) * l)), max(-0.14, min(0.14, y + math.sin(a) * l))
		R((x, y, z), (x2, y2, z + up), 0.0022, STRAW[k % 4], 4, 0.0016)
	B((0.50, 0.29, 0.06), "a8843f", (0, 0, 0.050), bev=0)


SEATS = ((-0.16, -0.055), (0.0, -0.065), (0.16, -0.05), (-0.085, 0.065), (0.085, 0.07))


def tale_bottle():
	"""Moon Potion, corked and sealed, with a string round its neck."""
	L([(0, 0), (0.030, 0), (0.036, 0.006), (0.038, 0.050), (0.033, 0.074), (0.014, 0.092), (0.0125, 0.118), (0.0165, 0.121), (0.0165, 0.127), (0, 0.127)], "b9a4f0", seg=26)
	L([(0.0355, 0.010), (0.0386, 0.030), (0.0386, 0.048), (0.0355, 0.062)], "8f7be6", seg=26)
	L([(0, 0.124), (0.0105, 0.124), (0.0125, 0.146), (0, 0.148)], "c49a6a", seg=12)
	T(0.0145, 0.0026, "e8d6b0", (0, 0, 0.104), seg=16)
	R((0.014, 0, 0.104), (0.028, -0.010, 0.080), 0.0014, "e8d6b0", 5)


def tale_hat():
	"""Soft felt, a wide brim that dips at one side, and no ribbon on it yet."""
	rng = random.Random(2)
	rows = []
	for r, z in ((0.255, 0.012), (0.250, 0.020), (0.200, 0.020), (0.150, 0.022), (0.118, 0.030), (0.108, 0.050), (0.106, 0.085), (0.102, 0.120), (0.090, 0.146), (0.062, 0.160), (0.028, 0.158), (0.003, 0.154)):
		row = []
		for k in range(72):
			a = k * TAU / 72
			dip = (-0.045 * math.cos(a - 0.6) + 0.012 * math.sin(a * 2)) * max(0, (r - 0.115) / 0.14) ** 1.6
			row.append((math.cos(a) * r, math.sin(a) * r * 0.96, z + dip + 0.045))
		rows.append(row)
	uneven(shell(rows, 0.004, "efe2cf"), 0.0014, 40)


def tale_plait():
	"""Three colours in one ribbon, round the crown and tied at the side."""
	cols = ("9fc4ee", "f6d98a", "eeaebd")
	n = 132
	for j, col in enumerate(cols):
		for i in range(n):
			def at(q):
				a = q * TAU / n
				w = a * 16 + j * TAU / 3
				r = 0.113 + 0.0045 * math.sin(w * 2)
				return (math.cos(a) * r, math.sin(a) * r * 0.96, 0.095 + 0.010 * math.sin(w))
			R(at(i), at(i + 1.15), 0.0062, col, 6)
	for j, col in enumerate(cols):
		x = 0.118 + 0.002 * j
		R((x, 0.02 - 0.02 * j, 0.094), (0.21 + 0.012 * j, 0.055 - 0.055 * j, 0.052 - 0.012 * j), 0.0055, col, 6, 0.0075)
		S(0.0085, col, (0.21 + 0.012 * j, 0.055 - 0.055 * j, 0.052 - 0.012 * j), seg=8)
	T(0.014, 0.007, cols[1], (0.122, 0, 0.095), (0, 90, 0), 14)


def hank(col):
	"""A little hank of thread, wound and tied."""
	for k in range(9):
		T(0.040 + 0.0016 * (k % 3), 0.0042, col, (0.0014 * (k % 2), 0, 0.006 + 0.0035 * k), (4 * math.sin(k * 2.1), 5 * math.cos(k * 1.7), 0), 26)
	T(0.018, 0.0045, "fff6e6", (0.040, 0, 0.020), (90, 0, 0), 12)


def tale_hank_blue():
	hank("9fc4ee")


def tale_hank_butter():
	hank("f6d98a")


def tale_hank_rose():
	hank("eeaebd")


def tale_cup():
	"""One of thirty: they were all bought at different times."""
	L([(0, 0), (0.026, 0), (0.028, 0.006), (0.040, 0.030), (0.043, 0.062), (0.0405, 0.062), (0.037, 0.030), (0.024, 0.009), (0, 0.009)], "ffffff", seg=26)
	T(0.0418, 0.0018, "e0b5a0", (0, 0, 0.0625), seg=26)
	pts = [(0.041, 0, 0.050), (0.060, 0, 0.050), (0.067, 0, 0.035), (0.058, 0, 0.020), (0.038, 0, 0.020)]
	for a, b in zip(pts, pts[1:]):
		R(a, b, 0.0042, "ffffff", 8)
	for p in pts[1:-1]:
		S(0.0042, "ffffff", p, seg=8)


def tale_trestle():
	rng = random.Random(5)
	for k in range(4):
		uneven(B((2.30 + rng.uniform(-0.03, 0.03), 0.128, 0.032), ("c08a56", OAK, "c99762", "b98250")[k], (0, -0.198 + k * 0.132, 0.744), (rng.uniform(-0.4, 0.4), 0, 0), 0.006), 0.001, 12)
	for s in (-1, 1):
		B((0.055, 0.50, 0.045), WALNUT, (s * 0.88, 0, 0.705), bev=0.006)
		for w in (-1, 1):
			R((s * 0.88, w * 0.17, 0.70), (s * 0.88, -w * 0.25, 0.0), 0.024, WALNUT, 8)
		for x in (-0.6, 0.6):
			S(0.006, IRON, (s * 0.88, x * 0.33, 0.762), (1, 1, 0.4), 8)
	R((-0.88, 0, 0.37), (0.88, 0, 0.37), 0.020, WALNUT, 8)
	n = 40                         # a runner down the middle of it, hanging a little over both ends
	for k in range(n):
		x0, x1 = -1.22 + 2.44 * k / n, -1.22 + 2.44 * (k + 1) / n
		drop = lambda x: 0.7625 - max(0, abs(x) - 1.165) * 1.9
		R((x0, -0.13, drop(x0)), (x1, -0.13, drop(x1)), 0.003, "e8b7a8", 5)
		R((x0, 0.13, drop(x0)), (x1, 0.13, drop(x1)), 0.003, "e8b7a8", 5)
	B((2.33, 0.26, 0.004), "fbf1df", (0, 0, 0.7625), bev=0)


def tale_stick():
	"""A garden stick with a scrap of rag on it, leaning the way that a flower leaned."""
	uneven(R((0, 0, -0.04), (0.012, -0.050, 0.26), 0.0062, "9a7550", 8, 0.0045), 0.0012, 60)
	S(0.006, "9a7550", (0.006, -0.026, 0.12), seg=8)
	B((0.034, 0.0025, 0.020), "e8d3c0", (0.028, -0.043, 0.226), (4, -14, 8), 0)
	T(0.0062, 0.002, "e8d3c0", (0.0105, -0.044, 0.226), (12, 0, 0), 10)


def tale_salve():
	"""A small pot of salve with its lid off."""
	uneven(L([(0, 0), (0.026, 0), (0.032, 0.008), (0.034, 0.030), (0.030, 0.038), (0.026, 0.038), (0.027, 0.028), (0, 0.026)], "d8cbb4", seg=22), 0.0008, 50)
	L([(0, 0.026), (0.0268, 0.028), (0, 0.031)], "7fd6a4", seg=18)
	T(0.0315, 0.0022, "a88f6c", (0, 0, 0.034), seg=20)


def tale_jar():
	"""The big one: thick old glass, green at the edges, with a wired lid leaning on it."""
	L([(0, 0), (0.062, 0), (0.070, 0.010), (0.073, 0.075), (0.062, 0.100), (0.055, 0.106), (0.056, 0.114), (0.051, 0.114), (0.050, 0.104), (0.066, 0.074), (0.063, 0.014), (0, 0.010)], "cfe3d6", seg=32)
	T(0.0565, 0.0032, "8a9a90", (0, 0, 0.107), seg=30)
	T(0.0715, 0.0018, "a9c8b6", (0, 0, 0.030), seg=30)
	B((0.056, 0.003, 0.034), LINEN, (0, -0.0725, 0.052), (-2, 0, 0), 0.001)
	for k in range(3):
		B((0.040 - 0.010 * (k == 2), 0.001, 0.0022), "6a5a4a", (-0.002, -0.0745, 0.060 - k * 0.007), (-2, 0, 0), 0)


def tale_cake():
	"""One of Gran's: a small round cake, pinched at the edge by somebody's thumb."""
	rows = []
	for r, z in ((0.036, 0.0), (0.041, 0.006), (0.0425, 0.016), (0.039, 0.025), (0.028, 0.029), (0.014, 0.030), (0.001, 0.030)):
		rows.append([(math.cos(k * TAU / 60) * r * (1 + (0.045 * math.cos(k * TAU / 60 * 10) if r > 0.035 else 0)), math.sin(k * TAU / 60) * r * (1 + (0.045 * math.cos(k * TAU / 60 * 10) if r > 0.035 else 0)), z) for k in range(60)])
	uneven(shell(rows, 0.001, "ffffff"), 0.0006, 80)


def tale_petal():
	"""A Moonpetal in a bed: it looks along -Y, with its chin a little up."""
	pts = [(0, 0.012, -0.03), (0.004, 0.020, 0.09), (0, 0.012, 0.19), (-0.002, -0.010, 0.262), (0, -0.042, 0.300), (0, -0.066, 0.306)]
	for a, b in zip(pts, pts[1:]):
		R(a, b, 0.0065, "7cae6e", 8)
		S(0.0065, "7cae6e", b, seg=8)
	for a, z, l in ((0.5, 0.05, 0.13), (2.5, 0.08, 0.12), (4.0, 0.03, 0.10), (5.4, 0.11, 0.09)):
		rows = []
		for i in range(9):
			t = i / 8
			w = 0.021 * math.sin(math.pi * min(t * 0.93 + 0.07, 1)) ** 0.7
			c = (math.cos(a) * l * t, 0.014 + math.sin(a) * l * t, z + 0.085 * math.sin(t * 2.3))
			side = (-math.sin(a), math.cos(a))
			rows.append([(c[0] + side[0] * w * q, c[1] + side[1] * w * q, c[2] + 0.006 * abs(q) + 0.0016 * h) for q, h in ((-1, 0), (0, 0), (1, 0), (0, -1))])
		import bmesh
		bm = bmesh.new()
		vs = [[bm.verts.new(p) for p in row] for row in rows]
		for i in range(8):
			for k in range(4):
				bm.faces.new((vs[i][k], vs[i][(k + 1) % 4], vs[i + 1][(k + 1) % 4], vs[i + 1][k]))
		bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
		mi.keep(bm, "6ea066" if a < 3 else "82b573")
	face = (0, -0.070, 0.306)
	for ring, (many, long, wide, back, col) in enumerate(((6, 0.092, 0.030, 0.012, "b99be8"), (6, 0.070, 0.024, -0.010, "d3bdf4"))):
		for k in range(many):
			a = k * TAU / many + ring * TAU / many / 2 + 0.2
			import bmesh
			bm = bmesh.new()
			vs = []
			for i in range(9):
				t = i / 8
				w = wide * math.sin(math.pi * min(t * 0.90 + 0.06, 1)) ** 0.8
				d = 0.010 + long * t
				y = face[1] - 0.030 * math.sin(t * math.pi * 0.62) + back + 0.030 * t * t
				c = (face[0] + math.cos(a) * d, y, face[2] + math.sin(a) * d)
				s = (-math.sin(a), math.cos(a))
				vs.append([bm.verts.new((c[0] + s[0] * w * q, c[1] + h, c[2] + s[1] * w * q)) for q, h in ((-1, -0.005), (0, 0.003), (1, -0.005), (0, 0.0046))])
			for i in range(8):
				for j in range(4):
					bm.faces.new((vs[i][j], vs[i][(j + 1) % 4], vs[i + 1][(j + 1) % 4], vs[i + 1][j]))
			bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
			mi.keep(bm, col)
	for k in range(9):
		a = k * 2.4
		r = 0.0045 * math.sqrt(k)
		S(0.0055, "fff0c4*", (face[0] + math.cos(a) * r, face[1] - 0.030, face[2] + math.sin(a) * r), seg=8)


def tale_ticket():
	B((0.150, 0.004, 0.090), "fbf1da", (0, 0, 0.045), (-14, 0, 0), 0.001)
	B((0.150, 0.0035, 0.088), "efe0c0", (0, 0.022, 0.044), (14, 0, 0), 0.001)


def tale_sea_crate():
	"""A crate that has been to the bottom: shut, roped, white with salt to half its height, and lived on."""
	rng = random.Random(21)
	wood = ("a98a66", "9c7c58", "b3946e", "8f7252")
	for s in (-1, 1):
		for k in range(4):
			B((0.60, 0.020, 0.088), wood[(k + (s > 0)) % 4], (rng.uniform(-0.003, 0.003), s * 0.200, 0.052 + k * 0.094), (rng.uniform(-1, 1), rng.uniform(-0.8, 0.8), 0), 0.005)
			B((0.020, 0.40, 0.088), wood[(k + 2 + (s > 0)) % 4], (s * 0.290, 0, 0.052 + k * 0.094), (0, rng.uniform(-1, 1), 0), 0.005)
		for w in (-1, 1):
			B((0.040, 0.036, 0.385), "7d6248", (s * 0.270, w * 0.182, 0.1925), bev=0.006)
			for k in range(4):
				S(0.0055, "8a5a3c", (s * 0.268, w * 0.2115, 0.052 + k * 0.094), (1, 0.5, 1), 8)
	for k in range(4):
		uneven(B((0.62, 0.104, 0.020), wood[(k * 3) % 4], (0, -0.162 + k * 0.108, 0.392), (rng.uniform(-0.6, 0.6), 0, 0), 0.005), 0.0015, 14)
	for s in (-1, 1):
		B((0.050, 0.42, 0.014), "7d6248", (s * 0.20, 0, 0.408), bev=0.004)
	for k in range(260):       # salt, thick at the foot and thinner as it goes up
		h = rng.random() ** 2.2 * 0.26
		a, b = rng.uniform(-0.29, 0.29), rng.uniform(-0.19, 0.19)
		x, y = ((a, rng.choice((-1, 1)) * 0.211) if rng.random() < 0.6 else (rng.choice((-1, 1)) * 0.301, b))
		S(rng.uniform(0.004, 0.011), "eee6dc", (x, y, 0.012 + h), (1, 1, 0.7), 6)
	for k in range(26):        # and those who have moved in
		a = rng.uniform(-0.26, 0.26)
		s = rng.choice((-1, 1))
		z, r = rng.uniform(0.03, 0.20), rng.uniform(0.009, 0.017)
		C(r, r * 0.55, r * 1.1, ("d8cdc2", "cbbdb4", "e4dad0")[k % 3], (a, s * 0.212, z), (90 if s < 0 else -90, 0, 0), 9)
	for x in (-0.13, 0.13):    # rope, twice round, and knotted on the lid
		for q in (0.0, 0.022):
			pts = [(x + q, -0.222, 0.0), (x + q, -0.222, 0.40), (x + q, -0.205, 0.424), (x + q, 0.205, 0.424), (x + q, 0.222, 0.40), (x + q, 0.222, 0.0)]
			for a, b in zip(pts, pts[1:]):
				R(a, b, 0.0095, "c4ab82", 7)
	S(0.026, "b89d74", (0.14, 0.0, 0.432), (1.2, 1, 0.8), 10)
	R((0.14, 0.0, 0.436), (0.20, -0.07, 0.424), 0.008, "c4ab82", 6)
	B((0.150, 0.100, 0.003), "f3e6c8", (-0.02, -0.02, 0.4045), (0, 0, 7), 0)
	for k in range(4):
		B((0.110 - 0.02 * (k % 2), 0.005, 0.0012), "6a5848", (-0.022 + 0.005 * k, 0.012 - k * 0.020, 0.4066), (0, 0, 7), 0)
	S(0.012, "a8443c", (0.036, -0.046, 0.4068), (1, 1, 0.35), 12)


def tale_slate():
	"""A slate as large as a tea tray, in driftwood, with a ledge and the end of a chalk on it."""
	rng = random.Random(4)
	uneven(B((0.92, 0.022, 0.66), "3d4450", (0, 0, 0), bev=0.003), 0.0012, 20)
	for s in (-1, 1):
		uneven(R((-0.53, 0.004, s * 0.352), (0.53, 0.004, s * 0.345), 0.034, "b7a58d", 12, 0.029), 0.004, 9)
		uneven(R((s * 0.478, 0.004, -0.40), (s * 0.484, 0.004, 0.40), 0.031, "a99679", 12, 0.027), 0.004, 9)
		for w in (-1, 1):
			for k in range(3):
				T(0.040, 0.0065, "cdb991", (s * 0.478, 0.004, w * (0.350 + 0.013 * (k - 1))), (0, 0, 0), 16)
	uneven(B((0.62, 0.075, 0.018), "a99679", (0, -0.048, -0.372), bev=0.005), 0.0015, 18)
	C(0.0085, 0.0085, 0.052, "f4efe4", (0.17, -0.058, -0.354), (0, 90, 12), 12)
	C(0.0085, 0.0070, 0.024, "f0b8c4", (0.09, -0.050, -0.354), (0, 90, -30), 12)
	for k in range(14):
		S(rng.uniform(0.003, 0.006), "ded8cc", (rng.uniform(-0.25, 0.28), rng.uniform(-0.075, -0.03), -0.361), (1, 1, 0.3), 6)


def _flag(at, along, w, h, col, tail, blow):
	"""Cloth on a line: it hangs from two corners, belly out with the wind, and a hem of a darker thread."""
	import bmesh
	bm = bmesh.new()
	nx, nz = 6, 7
	sides = []
	for off in (0.0, 0.004):
		grid = []
		for i in range(nz + 1):
			v = i / nz
			row = []
			for k in range(nx + 1):
				u = k / nx * 2 - 1
				half = w / 2 * (1 - (v if tail == "point" else 0.10 * v))
				z = -h * v + (0.24 * h * v ** 3 * (1 - abs(u)) if tail == "swallow" else 0)
				out = blow * v * (0.65 + 0.35 * math.cos(u * 2.2)) + 0.018 * math.sin(u * 4 + v * 5) * v + off
				row.append(bm.verts.new((at[0] + out, at[1] + u * half * along, at[2] + z)))
			grid.append(row)
		sides.append(grid)
	for g, flip in ((sides[0], False), (sides[1], True)):
		for i in range(nz):
			for k in range(nx):
				f = (g[i][k], g[i][k + 1], g[i + 1][k + 1], g[i + 1][k])
				if len({v.co.to_tuple(5) for v in f}) == 4:
					bm.faces.new(f[::-1] if flip else f)
				else:
					bm.faces.new((f[2], f[1], f[0]) if flip else f[:3])
	for g in sides:
		for row in g[1:]:
			if (row[0].co - row[-1].co).length < 0.001:      # the point of it
				for v in row[1:]:
					v.co = row[0].co
	rim = [(i, 0) for i in range(nz + 1)] + [(nz, k) for k in range(1, nx + 1)] + [(i, nx) for i in range(nz - 1, -1, -1)] + [(0, k) for k in range(nx - 1, 0, -1)]
	for (a, b), (c, d) in zip(rim, rim[1:] + rim[:1]):       # one piece of cloth, with two sides to it
		if (sides[0][a][b].co - sides[0][c][d].co).length > 0.001:
			bm.faces.new((sides[0][a][b], sides[0][c][d], sides[1][c][d], sides[1][a][b]))
	bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0002)
	mi.keep(bm, col)


def tale_season():
	"""Forty yards of bunting along both sides of the pier at Pearlhaven (make_sites.pier: 13 m along -Y, posts at 0.92)."""
	rng = random.Random(40)
	cols = ("e88f86", "f2d59a", "8fc0c4", "f4ece0", "c3a5d6", "e9b3c4")
	n = 0
	for s in (-1, 1):
		posts = [-0.5, -5.4, -10.3]
		for y in posts:
			uneven(R((s * 0.92, y, 0.42), (s * 0.94, y, 2.62), 0.034, "a08a6c", 10, 0.026), 0.003, 8)
			for k in range(4):
				T(0.040, 0.008, LINEN, (s * 0.92, y, 0.50 + 0.017 * k), seg=14)
			S(0.045, "f0c870", (s * 0.94, y, 2.65), (1, 1, 1.15), 14)
		for a, b in zip(posts, posts[1:]):
			sag = lambda t: 2.56 - 0.42 * (1 - (2 * t - 1) ** 2)
			m = 20
			for k in range(m):
				t0, t1 = k / m, (k + 1) / m
				R((s * 0.94, a + (b - a) * t0, sag(t0)), (s * 0.94, a + (b - a) * t1, sag(t1)), 0.0065, "d8c8a4", 6)
			for k in range(11):
				t = (k + 0.5) / 11
				_flag((s * 0.94, a + (b - a) * t, sag(t)), 1, 0.33, 0.40 + rng.uniform(-0.02, 0.02), cols[n % 6], "point" if n % 2 else "swallow", 0.07 + rng.uniform(-0.03, 0.05))
				n += 1


ALL = (tale_sea_crate, tale_slate, tale_season, tale_stand, tale_pole, tale_gown, tale_sash, tale_crate, tale_bottle, tale_hat, tale_plait, tale_hank_blue, tale_hank_butter, tale_hank_rose, tale_cup, tale_trestle, tale_stick, tale_salve, tale_jar, tale_cake, tale_petal, tale_ticket)
