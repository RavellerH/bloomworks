# Moira's old stall by the gate road (scripts/town/stall_view.gd): the stall, the sheet that lies over it
# until somebody opens it again, and the box that the courier leaves the money in. Built by make_sites.py; fronts face -Y.
import math

from mathutils import Vector

from make_interiors import B, C, CREAM, GOLD, L, LEAF, LEAF2, LILAC, OAK, PINE, R, S, T, TAU, WALNUT, keep

CLOTH, PALE = "8a6aa8", "fff4e0"
WIDE = 3.0


def tray(x, y, z):
	"""A basket with a cloth in it, 46 cm across: what's for sale stands on z + 0.07."""
	B((0.46, 0.40, 0.03), WALNUT, (x, y, z + 0.015), bev=0.01)
	for sx, sy, w, d in ((0, -1, 0.48, 0.03), (0, 1, 0.48, 0.03), (-1, 0, 0.03, 0.42), (1, 0, 0.03, 0.42)):
		B((w, d, 0.10), PINE, (x + sx * 0.23, y + sy * 0.20, z + 0.06), bev=0.01)
	B((0.42, 0.36, 0.03), PALE, (x, y, z + 0.055), bev=0.012)


def stall():
	# a counter of boards with a panel of painted moons
	for x in (-1.40, 1.40):
		for y, h in ((-0.42, 2.42), (0.62, 2.86)):
			B((0.11, 0.11, h), WALNUT, (x, y, h / 2), bev=0.02)
			S(0.075, GOLD, (x, y, h + 0.03), seg=10)
	for k in range(10):
		B((0.275, 0.05, 0.80), (OAK, PINE)[k % 2], (-1.24 + k * 0.2755, -0.40, 0.46), bev=0.012)
	for x in (-1.36, 1.36):
		B((0.05, 0.86, 0.80), OAK, (x, 0.05, 0.46), bev=0.012)
	B((3.10, 0.66, 0.06), WALNUT, (0, -0.24, 0.89), bev=0.02)
	B((3.10, 0.05, 0.07), GOLD, (0, -0.575, 0.89), bev=0.012)
	for k in range(5):
		x = -1.0 + k * 0.5
		C(0.125, 0.125, 0.02, PALE, (x, -0.43, 0.48), (90, 0, 0), 20)
		C(0.105, 0.105, 0.022, LILAC, (x, -0.434, 0.48), (90, 0, 0), 20)
		if k % 2 == 0:
			for j in range(5):
				a = j * TAU / 5
				S(0.022, GOLD, (x + math.cos(a) * 0.055, -0.46, 0.48 + math.sin(a) * 0.055), (1, 0.5, 1), 7)
		else:
			for j in range(9):
				a = -2.0 + j * 0.5
				S(0.020 * (1.1 - abs(j - 4) * 0.16), GOLD, (x - 0.01 + math.cos(a) * -0.055, -0.46, 0.48 + math.sin(a) * 0.055), (1, 0.5, 1), 7)
	for k in range(3):
		tray(-0.95 + k * 0.62, -0.22, 0.92)
	# the shelf behind
	B((2.76, 0.46, 0.05), WALNUT, (0, 0.46, 1.28), bev=0.014)
	for x in (-1.36, 0, 1.36):
		B((0.06, 0.42, 1.26), OAK, (x, 0.48, 0.64), bev=0.012)
	for k in range(3):
		tray(-0.95 + k * 0.62, 0.44, 1.305)
	B((2.80, 0.04, 0.60), PINE, (0, 0.66, 1.58), bev=0.012)
	# striped cloth over it, scalloped along the front
	n, step = 11, 3.30 / 11
	for k in range(n):
		x = -1.65 + step * (k + 0.5)
		col = CLOTH if k % 2 == 0 else PALE
		for j in range(5):
			t0, t1 = j / 5, (j + 1) / 5
			y0, y1 = 0.80 - 1.60 * t0, 0.80 - 1.60 * t1
			z0, z1 = 2.94 - 0.50 * t0 - 0.10 * math.sin(t0 * math.pi), 2.94 - 0.50 * t1 - 0.10 * math.sin(t1 * math.pi)
			B((step + 0.002, math.hypot(y1 - y0, z1 - z0) + 0.012, 0.022), col, (x, (y0 + y1) / 2, (z0 + z1) / 2), (math.degrees(math.atan2(z0 - z1, y0 - y1)), 0, 0), 0.004)
		B((step + 0.002, 0.022, 0.13), col, (x, -0.80, 2.385), bev=0.006)
		C(step / 2, step / 2, 0.022, col, (x, -0.789, 2.32), (90, 0, 0), 18)
	R((-1.68, -0.80, 2.45), (1.68, -0.80, 2.45), 0.022, GOLD, 8)
	R((-1.68, 0.80, 2.95), (1.68, 0.80, 2.95), 0.026, WALNUT, 8)
	# her sign: a moon in a well
	for x in (-0.34, 0.34):
		R((x, -0.76, 2.42), (x, -0.80, 2.12), 0.008, GOLD, 5)
	B((0.98, 0.05, 0.36), WALNUT, (0, -0.80, 1.98), bev=0.05)
	B((0.90, 0.06, 0.28), PALE, (0, -0.80, 1.98), bev=0.04)
	T(0.085, 0.014, CLOTH, (0, -0.835, 1.98), (90, 0, 0), 24)
	S(0.052, GOLD, (0, -0.835, 1.98), (1, 0.4, 1), 14)
	for s in (-1, 1):
		for j in range(3):
			S(0.030 - 0.006 * j, (LEAF, LEAF2)[j % 2], (s * (0.17 + 0.075 * j), -0.835, 1.97 + 0.02 * (j % 2)), (1.7, 0.5, 0.8), 7)
	# a lamp on a hook, and a pot that somebody has kept watering
	R((1.40, -0.42, 2.10), (1.40, -0.78, 2.16), 0.014, GOLD, 6)
	R((1.40, -0.76, 2.15), (1.40, -0.76, 2.02), 0.008, GOLD, 5)
	C(0.075, 0.05, 0.05, GOLD, (1.40, -0.76, 1.97), seg=8)
	L([(0, 0), (0.06, 0), (0.085, 0.06), (0.085, 0.14), (0.06, 0.19), (0, 0.19)], "ffcf7a*", (1.40, -0.76, 1.78), seg=10)
	C(0.06, 0.07, 0.03, GOLD, (1.40, -0.76, 1.755), seg=8)
	L([(0, 0), (0.15, 0), (0.20, 0.26), (0.225, 0.26), (0.225, 0.32), (0, 0.30)], "b9704a", (-1.72, -0.44, 0), seg=14, smooth=False)
	for k in range(9):
		a, d = k * 2.4, 0.03 + 0.016 * k
		x, y, h = -1.72 + math.cos(a) * d * 1.3, -0.44 + math.sin(a) * d * 1.3, 0.70 - d
		R((-1.72 + math.cos(a) * 0.05, -0.44 + math.sin(a) * 0.05, 0.28), (x, y, h), 0.008, LEAF, 5)
		S(0.07, (LEAF, LEAF2)[k % 2], (x * 1.0, y, h * 0.75), (1.3, 0.9, 0.6), 7)
		for j in range(5):
			S(0.026, ("c9b6ff", "fff4e0", "ff9cc6")[k % 3], (x + math.cos(j * TAU / 5) * 0.032, y + math.sin(j * TAU / 5) * 0.032, h), (1, 1, 0.5), 6)
		S(0.018, "ffd24a", (x, y, h + 0.012), seg=6)
	# her stool, behind
	C(0.20, 0.20, 0.05, CLOTH, (-0.5, 1.10, 0.52), seg=18)
	for k in range(3):
		a = k * TAU / 3 + 0.3
		R((-0.5 + math.cos(a) * 0.12, 1.10 + math.sin(a) * 0.12, 0.52), (-0.5 + math.cos(a) * 0.20, 1.10 + math.sin(a) * 0.20, 0), 0.020, WALNUT, 7)


def stall_sheet():
	"""Eleven years of it, tucked in all round, over the counter and the shelf."""
	import bmesh
	prof = [(-0.70, 0.26), (-0.66, 0.62), (-0.63, 0.96), (-0.52, 1.09), (-0.10, 1.12), (0.12, 1.24), (0.26, 1.50), (0.46, 1.58), (0.66, 1.54), (0.76, 1.32), (0.80, 0.86)]
	n, m = 72, 40

	def along(t):
		i = min(int(t * (len(prof) - 1)), len(prof) - 2)
		u = t * (len(prof) - 1) - i
		p = [Vector(prof[min(max(i + k, 0), len(prof) - 1)]) for k in (-1, 0, 1, 2)]
		return 0.5 * (2 * p[1] + (p[2] - p[0]) * u + (2 * p[0] - 5 * p[1] + 4 * p[2] - p[3]) * u * u + (3 * p[1] - p[0] - 3 * p[2] + p[3]) * u ** 3)
	bm = bmesh.new()
	rows = []
	for j in range(m + 1):
		t = j / m
		q, d = along(t), along(min(t + 0.01, 1)) - along(max(t - 0.01, 0))
		out = Vector((-d.y, d.x)).normalized()
		hang = max(0.0, 1 - t / 0.30, (t - 0.84) / 0.16)
		row = []
		for i in range(n + 1):
			f = i / n * 2 - 1
			fold = (0.030 * hang + 0.005) * (math.sin(f * 27 + 0.8 * math.sin(f * 7)) + 0.4 * math.sin(f * 51 + 2 * t))
			sag = -0.018 * (1 - hang) * math.sin(f * 9.4) ** 2
			row.append(bm.verts.new((f * (1.50 + 0.05 * hang), q.x + out.x * (fold + sag), q.y + out.y * (fold + sag) - 0.03 * hang * math.sin(f * 5) ** 2)))
		rows.append(row)
	for a, b in zip(rows, rows[1:]):
		for i in range(n):
			bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.012)
	keep(bm, "e8dfce")
	for z, y in ((0.70, -0.70),):
		for a, b in zip([(-1.52 + 0.38 * k, y - 0.012 * (k % 2), z - 0.03 * math.sin(k * 0.8)) for k in range(9)], [(-1.52 + 0.38 * k, y - 0.012 * (k % 2), z - 0.03 * math.sin(k * 0.8)) for k in range(1, 9)]):
			R(a, b, 0.016, "a8764a", 6)
	for s in (-1, 1):
		T(0.055, 0.012, "a8764a", (s * 0.06, -0.72, 0.70), (90, 0, 0), 14)


def stall_box():
	"""Where the money waits: walnut, with a slot in the lid and a moon on the front."""
	B((0.34, 0.24, 0.17), WALNUT, (0, 0, 0.085), bev=0.02)
	B((0.36, 0.26, 0.05), CLOTH, (0, 0, 0.19), bev=0.018)
	B((0.13, 0.024, 0.012), "3a2a30", (0, 0, 0.217), bev=0.004)
	for x in (-0.13, 0.13):
		B((0.03, 0.25, 0.20), GOLD, (x, 0, 0.105), bev=0.008)
	C(0.045, 0.045, 0.02, GOLD, (0, -0.115, 0.09), (90, 0, 0), 18)
	S(0.026, CREAM, (0, -0.137, 0.09), (1, 0.4, 1), 10)


ALL = (stall, stall_sheet, stall_box)
