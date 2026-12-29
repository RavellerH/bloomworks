# What was in the front of the cloud-ship (undercloud.gd): one box that has been opened, and the shoes that were in it.
import math
import random

import bmesh

from make_interiors import B, C, GOLD, IRON, L, LINEN, OAK, PINE, R, S, T, WALNUT, keep
from worn import uneven

BLANKET, HEM = "7c6488", "d8cbb0"


def _cloth(at, u, v, col, thick=0.012):
	bm = bmesh.new()
	top = [[bm.verts.new(at(i / u, j / v)) for i in range(u + 1)] for j in range(v + 1)]
	for j in range(v):
		for i in range(u):
			bm.faces.new((top[j][i], top[j][i + 1], top[j + 1][i + 1], top[j + 1][i]))
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=thick)
	keep(bm, col)


def gift_open():
	"""0.80 wide, 0.72 deep; the lid is off, and the blanket hangs down over the front."""
	rng = random.Random(4)
	for s in (-1, 1):
		for k in range(3):
			B((0.78, 0.024, 0.150), PINE if k % 2 else OAK, (0, s * 0.33, 0.085 + k * 0.158), (rng.uniform(-1, 1), 0, 0), 0.006)
			B((0.024, 0.64, 0.150), OAK if k % 2 else PINE, (s * 0.378, 0, 0.085 + k * 0.158), bev=0.006)
		for t in (-1, 1):
			B((0.045, 0.045, 0.49), WALNUT, (s * 0.355, t * 0.305, 0.245), bev=0.006)
	B((0.75, 0.64, 0.02), PINE, (0, 0, 0.02), bev=0)
	B((0.735, 0.62, 0.05), LINEN, (0, 0, 0.30), bev=0.02, seg=2)
	def hung(x0, wide, long, lift, col):
		def at(u, v):
			d = v * long
			y = 0.20 - min(d, 0.545) if d < 0.545 else -0.352
			z = 0.500 + lift if d < 0.545 else 0.500 + lift - (d - 0.545)
			if d < 0.17:
				z -= (0.17 - d) * 0.9
			return (x0 + (u - 0.5) * wide, y - 0.012 * math.sin(u * 15 + x0) * max(v - 0.6, 0) - lift, z + 0.004 * math.sin(u * 11))
		_cloth(at, 16, 24, col)
	hung(-0.20, 0.34, 0.90, 0.0, BLANKET)
	# soap, wrapped once; needles in their case; seeds in twists of paper
	for k, col in enumerate(("e9dcc0", "d9b8b0", "e9dcc0", "bccbb0")):
		uneven(B((0.105, 0.070, 0.045), col, (0.06 + 0.115 * (k % 2), 0.17 + 0.0 * k, 0.350 + 0.048 * (k // 2)), (0, 0, rng.uniform(-7, 7)), 0.014, 2), 0.002, 20, k)
		B((0.034, 0.074, 0.0475), LINEN, (0.06 + 0.115 * (k % 2), 0.17, 0.350 + 0.048 * (k // 2)), (0, 0, 0), 0.004)
	for k in range(5):
		x, y = 0.05 + 0.066 * k, 0.03 + 0.012 * (k % 2)
		uneven(S(0.030, ("d8c49a", "cdb98c", "e2d2ae")[k % 3], (x, y, 0.352), (1, 1, 1.05), 12), 0.003, 30, k)
		L([(0.008, 0), (0.022, 0.030), (0.018, 0.032), (0, 0.006)], "e2d2ae", (x, y, 0.378), seg=9)
		T(0.010, 0.003, ("9a4a48", "4f6f8a", "6a8a58")[k % 3], (x, y, 0.382), seg=12)
	B((0.17, 0.070, 0.022), "54708f", (0.14, -0.085, 0.338), (0, 0, 8), 0.006)
	for k in range(6):
		R((0.075 + 0.022 * k, -0.115, 0.352), (0.082 + 0.022 * k, -0.045, 0.352), 0.0022, "c9ced6", 5, 0.0006)
	for k, col in enumerate(("a8604e", "b8924a", "66805e")):
		C(0.020, 0.020, 0.046, OAK, (0.285, -0.12 + 0.052 * k, 0.327), seg=12)
		C(0.0235, 0.0235, 0.032, col, (0.285, -0.12 + 0.052 * k, 0.334), seg=14)


def gift_shoes():
	"""Four pairs in a row, the smallest first, and all of them new."""
	x = -0.31
	for k, (size, col) in enumerate(((0.62, "a5644a"), (0.78, "8a5a3e"), (0.95, "7b4b3f"), (1.14, "5f4436"))):
		for s in (-1, 1):
			X, w = x + s * 0.036 * size, size * 0.092
			uneven(S(w * 0.38, col, (X, -0.045 * size, w * 0.36), (0.90, 1.70, 0.74), 16), 0.0012, 40, k)
			uneven(L([(w * 0.30, 0.0), (w * 0.36, w * 0.14), (w * 0.31, w * 0.42), (w * 0.33, w * 0.52), (w * 0.30, w * 0.55), (w * 0.24, w * 0.52), (w * 0.22, w * 0.26), (0, w * 0.20)], col, (X, 0.035 * size, w * 0.12), seg=16), 0.0010, 40, k + 9)
			L([(0, 0), (w * 0.40, 0), (w * 0.42, w * 0.05), (w * 0.40, w * 0.12), (0, w * 0.12)], WALNUT, (X, -0.010 * size, 0), seg=22, scale=(0.92, 2.15, 1))
			R((X - w * 0.20, -0.005 * size, w * 0.54), (X + w * 0.20, -0.005 * size, w * 0.54), w * 0.040, HEM, 6)
			R((X - w * 0.20, -0.026 * size, w * 0.49), (X + w * 0.20, -0.026 * size, w * 0.49), w * 0.040, HEM, 6)
		x += 0.150 + 0.036 * k


ALL = (gift_open, gift_shoes)
