# The Waystone (factory_view.gd): a standing stone with a round window near its top, older than the town. Somebody set a
# ledge into its foot to put supper on, and somebody mended its crack with gold. The same from both sides.
import math
import random

import bmesh
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree

from make_interiors import B, C, GOLD, L, LEAF, LEAF2, MOSS, R, S, T, TAU, keep
from worn import uneven

BODY, LIGHTER, DARK = "a49db0", "b7b0c0", "7d768c"
CUT = "4d4860"
SHINE = "a8e6ff*"
EYE = 2.17         # the middle of the window
WIDE = 0.335       # and how wide it is, from there
DEEP = 0.24        # half of how thick the stone is


def _edge(a):
	"""How far the stone goes from the middle of its window, that way."""
	dx, dz = math.cos(a), math.sin(a)
	far = 0.0
	while far < 3.0:
		far += 0.01
		x, z = dx * far, EYE + dz * far
		half = 0.60 - 0.055 * z + 0.035 * math.sin(z * 2.3 + (0.6 if x > 0 else 2.4))
		top = 2.90 - 0.17 * abs(x + 0.10) - 0.55 * max(abs(x + 0.06) - 0.20, 0.0) ** 1.4
		if abs(x) > half or z > top or z < 0.18:
			break
	return far + 0.022 * noise.noise(Vector((dx * 5.0, dz * 5.0, 2.0))) - 0.09 * max(noise.noise(Vector((dx * 8.0, dz * 8.0, 6.0))) - 0.22, 0.0)


def _face(x, z, near):
	"""How far out its face stands there; `near` 0 at an edge, 1 well inside."""
	soft = 1.0 - (1.0 - min(near, 1.0)) ** 2.4
	rough = 0.030 * noise.noise(Vector((x * 2.2, z * 1.7, 5.0))) + 0.010 * noise.noise(Vector((x * 9.0, z * 8.0, 1.0)))
	chip = -0.022 * max(noise.noise(Vector((x * 5.0, z * 4.0, 9.0))) - 0.30, 0.0) * 4.0
	seam = 0.0                    # the beds it was split along
	for k, h in enumerate((0.74, 1.66, 2.62)):
		off = abs(z - h - 0.05 * noise.noise(Vector((x * 2.6, k * 3.0, 0.0))) - 0.06 * x)
		seam -= 0.013 * max(1.0 - off / 0.035, 0.0) * max(0.25 + noise.noise(Vector((x * 3.0, k * 7.0, 4.0))) * 1.6, 0.0)
	tool = 0.0045 * noise.noise(Vector((x * 26.0, z * 21.0, 3.0)))
	return DEEP * (0.66 + 0.34 * soft) + (rough * 1.35 + chip * 1.5 + seam + tool) * soft + 0.030 * max(1.2 - z, 0.0)


_seen = [None]


def _on(x, z, side):
	"""A point on the stone's face; x counts from the left of whoever looks at it."""
	return _seen[0].ray_cast(Vector((x * -side, side * 2.0, z)), Vector((0, -side, 0)))[0]


def _stone():
	bm = bmesh.new()
	around, rows = 104, 20
	fronts, backs = [], []
	for side, keep_in in ((-1, fronts), (1, backs)):
		for k in range(around):
			a = TAU * k / around
			out = _edge(a)
			line = []
			for j in range(rows + 1):
				t = j / rows
				r = WIDE + (out - WIDE) * (t ** 1.15)
				x, z = math.cos(a) * r, EYE + math.sin(a) * r
				near = min((r - WIDE) / 0.07, (out - r) / 0.12)
				line.append(bm.verts.new((x, side * _face(x + side * 3.0, z, max(near, 0.0)), z)))
			keep_in.append(line)
	for k in range(around):
		n = (k + 1) % around
		for j in range(rows):
			bm.faces.new((fronts[k][j], fronts[k][j + 1], fronts[n][j + 1], fronts[n][j]))
			bm.faces.new((backs[k][j], backs[n][j], backs[n][j + 1], backs[k][j + 1]))
		for j, out in ((0, -0.012), (rows, 0.030)):
			if k == 0:
				mids = {}
			for i in (k, n):
				if (j, i) not in mids:
					a = TAU * i / around
					p = (fronts[i][j].co + backs[i][j].co) / 2
					mids[(j, i)] = bm.verts.new((p.x + math.cos(a) * out, p.y, p.z + math.sin(a) * out))
			for one, other in ((fronts, mids), (mids, backs)):
				p = [one[i][j] if one is not mids else mids[(j, i)] for i in (k, n)]
				q = [other[i][j] if other is not mids else mids[(j, i)] for i in (n, k)]
				bm.faces.new(p + q)
		if k == 0:
			first = mids
	bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	_seen[0] = BVHTree.FromBMesh(bm)
	keep(bm, BODY)


def _strip(points, side, wide, col, up, ends=1.0):
	"""A flat stroke that follows the face."""
	fine = []
	for (ax, az), (bx, bz) in zip(points, points[1:]):
		n = max(int(math.hypot(bx - ax, bz - az) / 0.03), 1)
		fine += [(ax + (bx - ax) * k / n, az + (bz - az) * k / n) for k in range(n)]
	fine.append(points[-1])
	shut = math.dist(points[0], points[-1]) < 0.002
	bm = bmesh.new()
	rows = []
	last = len(fine) - 1
	for k, (x, z) in enumerate(fine):
		p, q = fine[k - 1 if k else (last - 1 if shut else 0)], fine[k + 1 if k < last else (1 if shut else last)]
		d = Vector((q[0] - p[0], q[1] - p[1])).normalized()
		w = wide * (1.0 + (ends - 1.0) * k / last)
		row = []
		for s, lift in ((-1.0, -0.020), (-0.8, up), (0.8, up), (1.0, -0.020)):
			at = _on(x - d.y * w * s, z + d.x * w * s, side)
			row.append(bm.verts.new((at.x, at.y + side * lift, at.z)))
		rows.append(row)
	for one, other in zip(rows, rows[1:]):
		for j in range(4):
			bm.faces.new((one[j], one[(j + 1) % 4], other[(j + 1) % 4], other[j]))
	if shut:
		bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.001)
	else:
		for row in (rows[0], rows[-1]):
			bm.faces.new(row)
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	keep(bm, col)


def _line(points, side, wide=0.011):
	"""A stroke cut into the face, with light lying in it."""
	_strip(points, side, wide * 2.4, CUT, 0.004)
	_strip(points, side, wide, SHINE, 0.008)


def _hoop(x, z, r, side, a0=0.0, a1=TAU, n=14):
	_line([(x + math.cos(a0 + (a1 - a0) * k / n) * r, z + math.sin(a0 + (a1 - a0) * k / n) * r) for k in range(n + 1)], side)


def _letters(side):
	"""The town's own signs: a lit window, a drop, a moon with its star."""
	_hoop(0, 1.49, 0.092, side, n=18)
	_hoop(0, 1.49, 0.030, side, n=10)
	_line([(0.080 * math.cos(math.pi * (0.75 + 1.5 * k / 12)) * (1 if k not in (0, 12) else 0), 1.18 + 0.075 * math.sin(math.pi * (0.75 + 1.5 * k / 12)) if k not in (0, 12) else 1.33) for k in range(13)], side)
	n = 12
	outer = [(0.01 + math.cos(math.pi * (0.30 + 1.40 * k / n)) * 0.092, 0.93 + math.sin(math.pi * (0.30 + 1.40 * k / n)) * 0.092) for k in range(n + 1)]
	tip, end = outer[0], outer[-1]
	inner = [(tip[0] - 0.062 * math.sin(math.pi * k / n), end[1] + (tip[1] - end[1]) * k / n) for k in range(n + 1)]
	_line(outer, side)
	_line(inner, side)
	_hoop(0.085, 0.93, 0.014, side, n=8)
	for s in (-1, 1):      # and a thin line up either side, that goes round the window
		_line([(s * 0.27, 0.84), (s * 0.27, 1.62), (s * 0.31, 1.76)], side, 0.007)
	n = 30
	for k in range(n):
		if k % 5 == 4:
			continue
		a, b = (TAU * i / n for i in (k, k + 1))
		_line([(math.cos(i) * 0.425, EYE + math.sin(i) * 0.425) for i in (a, b)], side, 0.007)


def _foot(rng):
	for ring, r, z, h, count in ((0, 0.93, 0.0, 0.17, 11), (1, 0.66, 0.15, 0.16, 8)):
		for k in range(count):
			a = (k + 0.5 * ring + rng.uniform(-0.06, 0.06)) * TAU / count
			long = 2 * r * math.sin(math.pi / count) * 1.06
			ob = B((0.40, long - 0.025, h + rng.uniform(-0.02, 0.03)), rng.choice((BODY, LIGHTER, DARK, "a8a0a4")), (math.cos(a) * (r - 0.05), math.sin(a) * (r - 0.05), z + h / 2), (rng.uniform(-2.5, 2.5), rng.uniform(-2.5, 2.5), math.degrees(a)), 0.035, 2)
			uneven(ob, 0.010, 6.0, k + ring * 20)
	C(0.80, 0.70, 0.20, DARK, seg=20)
	for a, r, s in ((0.5, 1.10, 0.10), (2.3, 1.07, 0.13), (3.9, 1.12, 0.08), (5.6, 1.06, 0.11)):
		uneven(S(s, LIGHTER, (math.cos(a) * r, math.sin(a) * r, s * 0.35), (1.2, 0.9, 0.7), 12), 0.012, 9.0, a)


def _ledge(side):
	"""Where supper used to stand."""
	y = side * 0.40
	uneven(B((0.62, 0.30, 0.075), LIGHTER, (0, y, 0.60), bev=0.022, seg=2), 0.006, 8.0, side)
	for s in (-1, 1):
		B((0.09, 0.20, 0.20), DARK, (s * 0.20, side * 0.35, 0.47), bev=0.02)


def _mend(side):
	"""An old crack, filled with gold."""
	pts = [(-0.500, 1.30), (-0.43, 1.36), (-0.37, 1.31), (-0.30, 1.43), (-0.21, 1.47), (-0.165, 1.60), (-0.19, 1.70), (-0.135, 1.80)]
	_strip(pts, side, 0.015, GOLD, 0.005, 0.45)
	_strip([(-0.30, 1.43), (-0.255, 1.36), (-0.235, 1.27)], side, 0.009, GOLD, 0.005, 0.3)


def _crystal(profile, loc=(0, 0, 0), rot=(0, 0, 0)):
	"""Six sides, each with a light of its own."""
	for k in range(6):
		for row, ((r0, z0), (r1, z1)) in enumerate(zip(profile, profile[1:])):
			bm = bmesh.new()
			a, b = k * TAU / 6, (k + 1) * TAU / 6
			p = [(math.cos(q) * r, math.sin(q) * r, z) for q, r, z in ((a, r0, z0), (b, r0, z0), (b, r1, z1), (a, r1, z1))]
			if r0 == 0:
				p.pop(0)
			elif r1 == 0:
				p.pop()
			bm.faces.new([bm.verts.new(v) for v in p])
			keep(bm, ("3f9fd0*", "8fd8f6*", "5cb8e4*", "c9f2ff*", "4aa8da*", "7accf0*")[(k + row * 2) % 6], loc, rot, smooth=False)


def way_stone():
	rng = random.Random(12)
	_foot(rng)
	_stone()
	for side in (-1, 1):
		_letters(side)
		_ledge(side)
	_mend(-1)
	for y in (-1, 1):             # the window's rim, with a rivet at each quarter and between
		T(WIDE + 0.012, 0.022, GOLD, (0, y * 0.185, EYE), (90, 0, 0), 40)
		for k in range(8):
			a = (k + 0.5) * TAU / 8
			S(0.017, GOLD, (math.cos(a) * (WIDE + 0.030), y * 0.198, EYE + math.sin(a) * (WIDE + 0.030)), seg=10)
	for a, r, z, s in ((0.3, 0.88, 0.17, 0.12), (1.2, 0.97, 0.15, 0.09), (2.6, 0.82, 0.18, 0.13), (3.7, 0.95, 0.16, 0.10), (4.4, 0.62, 0.32, 0.09), (5.4, 0.90, 0.17, 0.12), (6.0, 0.58, 0.32, 0.10)):
		S(s, MOSS, (math.cos(a) * r, math.sin(a) * r, z), (1.6, 1.3, 0.42), 8)
	for x, y, z, s in ((-0.34, 0.02, 2.72, 0.10), (-0.16, -0.05, 2.86, 0.09), (0.10, 0.04, 2.86, 0.08), (0.44, -0.10, 2.40, 0.06), (-0.50, 0.08, 1.95, 0.07), (0.53, 0.05, 1.30, 0.07)):
		S(s, MOSS, (x, y, z), (1.4, 1.5, 0.42), 8)
	last = None                   # ivy up one shoulder
	for k in range(19):
		t = k / 18
		z = 0.24 + 1.55 * t
		x = 0.57 - 0.05 * z + 0.05 * math.sin(t * 9.0)
		p = (x, -0.17 + 0.12 * math.sin(t * 7.0 + 1.0), z)
		if last:
			R(last, p, 0.012, "6b4f3a", 6)
		if k % 2:
			S(0.075 - 0.02 * t, LEAF if k % 4 == 1 else LEAF2, (p[0] + 0.02, p[1] - 0.03, p[2]), (0.9, 1.3, 1.1), 8)
		last = p
	for a, r in ((0.95, 1.00), (1.12, 0.93), (3.3, 1.01), (4.05, 1.00), (4.2, 0.92), (5.0, 1.00)):   # flowers in the joints
		x, y = math.cos(a) * r, math.sin(a) * r
		R((x, y, 0.12), (x + 0.01, y, 0.27), 0.006, LEAF, 5)
		for q in range(5):
			b = q * TAU / 5
			S(0.017, "f6f0ff", (x + 0.01 + math.cos(b) * 0.022, y + math.sin(b) * 0.022, 0.275), (1, 1, 0.5), 10)
		S(0.012, "f2c65a", (x + 0.01, y, 0.283), seg=10)
	for a, r, h, w, lean in ((2.05, 0.78, 0.44, 0.075, 12), (2.22, 0.88, 0.29, 0.055, 24), (1.86, 0.88, 0.23, 0.050, 20), (5.15, 0.80, 0.26, 0.055, 16)):
		_crystal([(0, 0), (w, h * 0.12), (w * 0.84, h * 0.70), (0, h)], (math.cos(a) * r, math.sin(a) * r, 0.14), (math.sin(a) * -lean, math.cos(a) * lean, a * 50))


def way_gem():
	"""What hangs in the window, its middle at the origin."""
	_crystal([(0, -0.185), (0.082, -0.03), (0.082, 0.045), (0, 0.185)])


def way_hoop():
	T(0.235, 0.011, GOLD, rot=(90, 0, 0), seg=36)
	for k in range(4):
		a = k * TAU / 4
		S(0.022, "dff6ff*", (math.cos(a) * 0.235, 0, math.sin(a) * 0.235), seg=10)


ALL = (way_stone, way_gem, way_hoop)
