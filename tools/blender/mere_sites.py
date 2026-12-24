# What stands on the water behind the looking glass (scripts/world/mirrormere.gd): pearl, lace, shells and
# coloured glass. Built by make_sites.py; fronts face -Y. A colour that ends in * shines.
import math
import random

from make_interiors import B, C, L, R, S, T, TAU, prism

PEARL, SHELL, SILK, TRIM = "f6f0f7", "e9dbe8", "f3cfdd", "e2bd74"
ROSE, LILAC, MINT, HONEY, DEEP = "eba0bb", "b9a5e6", "a6d8c9", "f3d08c", "8f7fc4"
WARM = "ffe6b4*"
GLASS = ["ff9cbc*", "ffd98a*", "9fe6c8*", "b79cf0*", "9cc8ff*", "ffb48a*"]
rng = random.Random(19)
cos, sin = math.cos, math.sin


def around(n, r, z=0.0, turn=0.0):
	return [(cos(turn + k * TAU / n) * r, sin(turn + k * TAU / n) * r, z) for k in range(n)]


def swag(a, b, dip, r, col, n=8, bead=0.0):
	"""Something hung between two points."""
	last = a
	for k in range(1, n + 1):
		t = k / n
		p = tuple(a[i] + (b[i] - a[i]) * t for i in range(2)) + (a[2] + (b[2] - a[2]) * t - dip * 4 * t * (1 - t),)
		R(last, p, r, col, 5)
		if bead:
			S(bead, PEARL, p, seg=7)
		last = p


def curl(x, y, z, r, col, thick, yaw=0.0, turns=1.6, way=1, n=30):
	"""A scroll of gold in an upright plane."""
	pts = []
	for k in range(n + 1):
		t = k / n
		a = t * turns * TAU
		q = r * (1 - 0.82 * t)
		u, v = way * (r - cos(a) * q), sin(a) * q
		pts.append((x + u * cos(yaw), y + u * sin(yaw), z + v))
	sweep(pts, [thick * (1 - 0.45 * k / n) for k in range(n + 1)], col, 8)
	S(thick * 1.6, col, pts[-1], seg=8)


def bow(x, y, z, size, col, yaw=0.0):
	c, s = cos(yaw), sin(yaw)
	at = lambda u, v: (x + u * c * size, y + u * s * size, z + v * size)
	for w in (-1, 1):
		S(0.34 * size, col, at(w * 0.40, 0.06), (1.25 if abs(c) > 0.5 else 0.42, 0.42 if abs(c) > 0.5 else 1.25, 0.78), 14)
		R(at(w * 0.08, -0.05), at(w * 0.34, -0.95), 0.085 * size, col, 6, 0.13 * size)
	S(0.15 * size, TRIM, at(0, 0.04), (1, 1, 1.1), 10)


def bell_flower(x, y, z, r, col=PEARL, glow=WARM):
	"""A lily of the valley, hanging, with a light in it."""
	L([(0.0, 0.0), (0.30 * r, -0.03 * r), (0.78 * r, -0.45 * r), (0.86 * r, -1.0 * r), (1.12 * r, -1.35 * r), (1.04 * r, -1.33 * r), (0.76 * r, -1.0 * r), (0.66 * r, -0.5 * r), (0.2 * r, -0.12 * r)], col, (x, y, z), seg=14)
	for px, py, _ in around(6, 1.10 * r):
		S(0.16 * r, col, (x + px, y + py, z - 1.36 * r), (1, 1, 0.7), 7)
	S(0.40 * r, glow, (x, y, z - 0.92 * r), (1, 1, 1.25), 10)


def scallops(r, z, n, size, col, squash=0.35):
	for x, y, _ in around(n, r):
		S(size, col, (x, y, z), (1, 1, squash), 9)


def sweep(points, radii, col, sides=12, closed=False, flat=1.0):
	"""One smooth tube along a line, as thick at each point as it is told."""
	import bmesh
	import make_interiors as mi
	from mathutils import Vector
	pts = [Vector(p) for p in points]
	n = len(pts)
	radii = [radii] * n if isinstance(radii, (int, float)) else radii
	bm = bmesh.new()
	rings, up = [], None
	for i, p in enumerate(pts):
		ahead = (pts[(i + 1) % n] if closed or i < n - 1 else p) - (pts[i - 1] if closed or i > 0 else p)
		ahead.normalize()
		if up is None:
			up = ahead.cross(Vector((0, 0, 1)) if abs(ahead.z) < 0.9 else Vector((1, 0, 0))).normalized()
		up = (up - ahead * up.dot(ahead)).normalized()
		side = ahead.cross(up)
		rings.append([bm.verts.new(p + (up * cos(k * TAU / sides) + side * sin(k * TAU / sides) * flat) * radii[i]) for k in range(sides)])
	for i in range(n if closed else n - 1):
		a, b = rings[i], rings[(i + 1) % n]
		for k in range(sides):
			bm.faces.new((a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]))
	if not closed:
		bm.faces.new(rings[0][::-1])
		bm.faces.new(rings[-1])
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	mi.keep(bm, col)


# ---- small things ----------------------------------------------------------------------------------------

def mere_lamp():
	L([(0, 0), (0.42, 0), (0.44, 0.07), (0.30, 0.13), (0.10, 0.24), (0.07, 0.5), (0, 0.5)], PEARL, seg=20)
	scallops(0.42, 0.05, 14, 0.07, SHELL)
	last = (0, 0, 0.4)
	for k in range(1, 15):   # a stem that leans over with what it carries
		t = k / 14
		p = (1.05 * t ** 2.6, 0, 0.4 + 2.9 * math.sin(t * 1.72) / math.sin(1.57))
		R(last, p, 0.050 - 0.022 * t, MINT, 8)
		last = p
	for t, side, r in ((0.60, 0.10, 0.13), (0.74, -0.10, 0.16), (0.86, 0.10, 0.18), (0.95, -0.08, 0.20), (1.0, 0.0, 0.23)):
		x, z = 1.05 * t ** 2.6, 0.4 + 2.9 * math.sin(t * 1.72) / math.sin(1.57)
		R((x, 0, z), (x + 0.10, side * 1.4, z - 0.13), 0.012, MINT, 5)
		bell_flower(x + 0.10, side * 1.4, z - 0.12, r)
	for a, l in ((0.5, 1.5), (2.4, 1.9), (4.3, 1.3)):   # leaves
		prism([(0, 0), (0.16, l * 0.30), (0.17, l * 0.62), (0, l), (-0.13, l * 0.60), (-0.11, l * 0.28)], 0.03, MINT, (cos(a) * 0.09, sin(a) * 0.09, 0.15), (-14, 0, math.degrees(a) + 90))


def mere_nest():
	"""Somewhere to sit down: half a shell, cushions, a blanket, and tea that stays warm."""
	L([(0, 0), (1.75, 0), (1.82, 0.10), (1.70, 0.20), (0, 0.22)], PEARL, seg=36)
	scallops(1.76, 0.12, 30, 0.13, SHELL, 0.5)
	n = 11
	for k in range(n):   # the shell behind
		a = math.radians(-78 + 156 * k / (n - 1))
		h = 1.75 + 0.55 * cos(a)
		foot, head = (sin(a) * 0.72, 0.78, 0.20), (sin(a) * 1.95, 1.18 + 0.10 * cos(a), 0.2 + h)
		R(foot, head, 0.10, SHELL if k % 2 else PEARL, 10, 0.27)
		S(0.27, SHELL if k % 2 else PEARL, head, (1, 0.7, 1), 12)
		S(0.06, TRIM, (head[0], head[1] - 0.18, head[2] + 0.10), seg=7)
	S(1.0, SILK, (0, 0.10, 0.30), (1.30, 0.78, 0.26), 22)
	for x, y, z, r, col, sq in ((-0.78, 0.52, 0.66, 0.36, LILAC, 0.62), (0.02, 0.66, 0.74, 0.40, PEARL, 0.66), (0.80, 0.50, 0.64, 0.35, ROSE, 0.62), (0.44, 0.40, 0.52, 0.24, HONEY, 0.6)):
		S(r, col, (x, y, z), (1.08, 0.55, sq + 0.25), 14)
	for x, y in ((-1.28, -0.62),):   # a low table with a pot and two cups
		L([(0, 0.2), (0.24, 0.2), (0.07, 0.27), (0.06, 0.48), (0.36, 0.52), (0.37, 0.56), (0, 0.56)], TRIM, (x, y, 0), seg=18)
		L([(0, 0.56), (0.10, 0.56), (0.15, 0.66), (0.12, 0.76), (0.03, 0.79), (0.03, 0.83), (0, 0.84)], PEARL, (x, y + 0.06, 0), seg=16)
		R((x + 0.12, y + 0.06, 0.65), (x + 0.24, y + 0.06, 0.76), 0.022, PEARL, 6, 0.014)
		for dx in (-0.20, 0.18):
			L([(0, 0.56), (0.035, 0.56), (0.065, 0.63), (0.055, 0.63), (0, 0.58)], SILK, (x + dx, y - 0.17, 0), seg=12)
	for x in (-1.72, 1.72):
		R((x, 0.72, 0.2), (x * 1.02, 0.60, 1.55), 0.025, TRIM, 6)
		bell_flower(x * 1.02, 0.56, 1.60, 0.20)


def mere_door():
	"""The looking glass itself, standing in the water: the way in is the way out."""
	L([(0, 0), (1.7, 0), (1.74, 0.10), (1.60, 0.18), (1.5, 0.20), (0, 0.22)], PEARL, seg=36)
	scallops(1.68, 0.10, 28, 0.12, SHELL, 0.5)
	n = 48
	ring = [(cos(k * TAU / n) * 1.25, 0.0, 2.35 + sin(k * TAU / n) * 1.95) for k in range(n)]
	sweep(ring, 0.11, TRIM, 12, True)
	sweep([(x * 0.90, y, 2.35 + (z - 2.35) * 0.925) for x, y, z in ring], 0.035, PEARL, 8, True)
	for k in range(n):
		S(0.085 if k % 2 else 0.12, PEARL, (ring[k][0] * 1.10, 0, 2.35 + (ring[k][2] - 2.35) * 1.075), seg=9)
	for w in (-1, 1):
		curl(w * 1.20, 0, 0.75, 0.42, TRIM, 0.055, way=w)
		curl(w * 0.35, 0, 4.42, 0.34, TRIM, 0.050, way=w)
	bow(0, -0.12, 4.42, 0.62, ROSE)


def mere_boat():
	"""A candle in a water lily, set afloat."""
	for ring, (r, many, up, col) in enumerate(((0.44, 9, 0.18, PEARL), (0.32, 8, 0.42, SILK), (0.20, 6, 0.75, ROSE))):
		for k in range(many):
			a = k * TAU / many + ring * 0.3
			tip = (cos(a) * r * 1.12, sin(a) * r * 1.12, 0.05 + up * 0.42)
			sweep([(cos(a) * 0.06, sin(a) * 0.06, 0.03), (cos(a) * r * 0.62, sin(a) * r * 0.62, 0.02 + up * 0.13), tip], [0.03, 0.105 - 0.02 * ring, 0.006], col, 8, flat=0.42)
	C(0.045, 0.04, 0.13, PEARL, (0, 0, 0.13), seg=10)
	S(0.045, WARM, (0, 0, 0.25), (0.8, 0.8, 1.7), 10)


def mere_arch():
	"""Lace, stood up: two posts and a curve of scrollwork with a light at its top."""
	for w in (-1, 1):
		L([(0, 0), (0.42, 0), (0.44, 0.12), (0.26, 0.24), (0.17, 0.42), (0.13, 3.0), (0.20, 3.14), (0.22, 3.30), (0, 3.34)], PEARL, (w * 2.4, 0, 0), seg=18)
		for k in range(4):
			curl(w * 2.24, 0, 0.75 + k * 0.62, 0.20, TRIM, 0.026, way=-w)
	for r, z, thick, col in ((2.4, 0.0, 0.09, PEARL), (1.92, 0.0, 0.05, TRIM)):
		last = None
		for k in range(29):
			a = math.pi * k / 28
			p = (cos(a) * r, 0, 3.3 + sin(a) * r * 0.86)
			if last:
				R(last, p, thick, col, 7)
			last = p
	for k in range(9):
		a = math.pi * (k + 1) / 10
		p = (cos(a) * 2.16, 0, 3.3 + sin(a) * 1.86)
		T(0.17, 0.022, TRIM, p, (90, 0, 0), 14)
		S(0.06, PEARL, p, seg=8)
	for k in range(15):
		a = math.pi * (k + 0.5) / 15
		S(0.12, SHELL, (cos(a) * 2.52, 0, 3.3 + sin(a) * 2.17), (1, 0.6, 1), 8)
	R((0, 0, 4.90), (0, 0, 4.55), 0.014, TRIM, 5)
	bell_flower(0, 0, 4.60, 0.26)


def glass_flower(kind):
	col = {"rose": "ff9cbc*", "lily": "f4ecff*", "tulip": "ffcf8f*", "bell": "b7a2f2*"}[kind]
	R((0, 0, 0), (0.05, 0.02, 0.9), 0.022, MINT, 6)
	for a in (0.6, 3.4):
		prism([(0, 0), (0.09, 0.22), (0, 0.55), (-0.07, 0.24)], 0.015, MINT, (0, 0, 0.12), (-26, 0, math.degrees(a)))
	z = 0.9
	if kind == "rose":
		for ring, (r, n, up) in enumerate(((0.10, 4, 0.12), (0.17, 6, 0.06), (0.23, 7, 0.0))):
			for x, y, _ in around(n, r, turn=ring):
				S(0.105, col, (0.05 + x, 0.02 + y, z + up), (1, 1, 0.75), 8)
	elif kind == "lily":
		for k in range(6):
			a = k * TAU / 6
			R((0.05, 0.02, z), (0.05 + cos(a) * 0.30, 0.02 + sin(a) * 0.30, z + 0.24), 0.05, col, 7, 0.012)
		S(0.05, WARM, (0.05, 0.02, z + 0.12), seg=8)
	elif kind == "tulip":
		L([(0, 0), (0.13, 0.04), (0.17, 0.18), (0.12, 0.36), (0.09, 0.34), (0.13, 0.18), (0.05, 0.06)], col, (0.05, 0.02, z), seg=9)
	else:
		for k, (dz, dx) in enumerate(((0.0, 0.16), (-0.14, -0.13), (-0.28, 0.14), (0.10, -0.08))):
			bell_flower(0.05 + dx, 0.02, z + dz, 0.09, "cdbcf6", col)


def mere_rose():
	glass_flower("rose")


def mere_lily():
	glass_flower("lily")


def mere_tulip():
	glass_flower("tulip")


def mere_bells():
	glass_flower("bell")


# ---- the great things ------------------------------------------------------------------------------------

def mere_willow():
	"""A tree of pale glass whose leaves are letters that nobody posted."""
	n = 26
	line = [(0.75 * sin(k / n * 2.6), 0.30 * sin(k / n * 4.2), -0.3 + 7.3 * k / n) for k in range(n + 1)]
	sweep(line, [1.55 * (1 - k / n) ** 3 + 0.52 + 0.10 * sin(k * 0.9) * (1 - k / n) for k in range(n + 1)], PEARL, 22)
	top = line[-1]
	for turn in (0.0, 2.1, 4.2):   # ribs of gold winding up it
		sweep([(x + cos(turn + k * 0.26) * (1.55 * (1 - k / n) ** 3 + 0.55), y + sin(turn + k * 0.26) * (1.55 * (1 - k / n) ** 3 + 0.55), z) for k, (x, y, z) in enumerate(line)], [0.05 * (1 - 0.6 * k / n) for k in range(n + 1)], TRIM, 7)
	for a in range(9):   # roots running out into the water
		w = a * TAU / 9 + 0.3
		sweep([(cos(w + 0.12 * j) * (0.9 + 0.62 * j), sin(w + 0.12 * j) * (0.9 + 0.62 * j), 0.62 * (1 - j / 5) ** 1.7 - 0.06) for j in range(6)], [0.36, 0.27, 0.20, 0.14, 0.09, 0.03], SHELL, 10)
	boughs = 17
	for k in range(boughs):
		w = k * TAU / boughs + 0.15
		far = (3.4, 5.2, 4.3)[k % 3]
		lift = (2.7, 1.7, 2.3)[k % 3]
		arc = []
		for j in range(11):
			t = j / 10
			arc.append((top[0] + cos(w + 0.22 * t) * far * t, top[1] + sin(w + 0.22 * t) * far * t, top[2] - 0.3 + lift * math.sin(t * 2.35) - 0.7 * t * t))
		sweep(arc, [0.30 * (1 - 0.86 * j / 10) + 0.02 for j in range(11)], PEARL, 9)
		for j in range(4, 11):
			for twin in ((-0.18, 0.18) if j % 2 else (0.0,)):
				x, y, z = arc[j]
				x, y = x - sin(w) * twin, y + cos(w) * twin
				drop = min(2.4 + 3.2 * rng.random() + (1.3 if j > 8 else 0), z - 1.1)
				out = 0.25 + 0.5 * rng.random()
				strand = [(x + cos(w) * out * (q / 6) ** 0.5, y + sin(w) * out * (q / 6) ** 0.5, z - drop * q / 6) for q in range(7)]
				sweep(strand, [0.016 - 0.0016 * q for q in range(7)], MINT, 4)
				for i in range(1, int(drop / 0.24)):
					q = i * 0.24 / drop
					px, py, pz = x + cos(w) * out * q ** 0.5, y + sin(w) * out * q ** 0.5, z - drop * q
					if (i * 3 + j + k) % 13 == 0:   # a letter, folded, with a seal
						turn = rng.uniform(0, 180)
						B((0.40, 0.02, 0.26), (PEARL, SILK, "fbf3e2")[i % 3], (px, py, pz), (rng.uniform(-10, 10), rng.uniform(-12, 12), turn), 0)
						S(0.040, ROSE, (px, py, pz + 0.02), seg=6)
					else:
						side = 0.05 if i % 2 else -0.05
						S(0.082, (MINT, "c4ebdd", "def5ec")[(i + j) % 3], (px + side, py + side, pz), (0.42, 0.42, 1.9), 5)


def mere_spool():
	"""A reel as tall as a tower, for ribbon enough to reach the sky."""
	L([(0, 0), (4.6, 0), (4.7, 0.25), (4.3, 0.55), (3.2, 0.80), (0, 0.85)], PEARL, seg=48)
	scallops(4.55, 0.22, 40, 0.26, SHELL, 0.6)
	L([(0, 0.8), (1.5, 0.8), (1.35, 1.2), (1.30, 11.6), (1.5, 12.0), (0, 12.0)], SHELL, seg=32)
	for k in range(34):
		z = 1.45 + k * 0.30
		T(1.62 + 0.30 * math.sin(math.pi * k / 33), 0.20, (ROSE, SILK, "e58fb0")[k % 3], (0, 0, z), (2.5, 0, k * 30), 30)
	L([(0, 12.0), (3.4, 12.0), (3.6, 12.25), (3.3, 12.6), (0, 12.75)], PEARL, seg=40)
	scallops(3.45, 12.25, 30, 0.24, SHELL, 0.6)
	for x, y, _ in around(8, 2.6):
		S(0.24, TRIM, (x, y, 12.72), seg=10)
	for k in range(8):
		a = k * TAU / 8 + 0.2
		curl(cos(a) * 1.5, sin(a) * 1.5, 0.95, 0.62, TRIM, 0.07, yaw=a)
	bow(0, -2.95, 12.9, 1.5, ROSE)


def mere_box():
	"""A music box one walks up into. The lid stands open behind, and the floor turns by itself (see mirrormere_music.gd)."""
	L([(0, 0), (9.0, 0), (9.1, 0.35), (8.6, 0.6), (8.5, 0.62), (8.4, 1.75), (8.7, 1.85), (8.8, 2.05), (8.5, 2.18), (7.05, 2.2), (7.0, 1.9), (7.0, 0.1), (8.9, 0.0)], PEARL, seg=64)
	scallops(8.95, 0.30, 60, 0.30, SHELL, 0.6)
	for k in range(24):   # little pointed windows round the side
		a = k * TAU / 24 + TAU / 48
		if abs(math.atan2(sin(a + math.pi / 2), cos(a + math.pi / 2))) < 0.30:
			continue
		x, y = cos(a) * 8.46, sin(a) * 8.46
		prism([(-0.42, 0), (0.42, 0), (0.42, 0.55), (0, 0.95), (-0.42, 0.55)], 0.14, TRIM, (x, y, 0.70), (0, 0, math.degrees(a) + 90))
		prism([(-0.32, 0.08), (0.32, 0.08), (0.32, 0.50), (0, 0.80), (-0.32, 0.50)], 0.20, GLASS[k % 6], (x, y, 0.70), (0, 0, math.degrees(a) + 90))
	for k in range(9):   # steps
		B((4.0 - 0.10 * k, 0.55, 0.26 + 0.245 * k), PEARL if k % 2 else SHELL, (0, -12.35 + 0.44 * k, (0.26 + 0.245 * k) / 2), bev=0.05)
	for w in (-1, 1):
		R((w * 2.05, -12.4, 0.75), (w * 1.75, -8.7, 3.0), 0.07, TRIM, 8)
		for k in range(6):
			t = k / 5
			x, y, z = w * (2.05 - 0.30 * t), -12.4 + 3.7 * t, 2.25 * t
			R((x, y, z), (x, y, z + 0.78), 0.035, PEARL, 6)
		S(0.24, WARM, (w * 2.05, -12.45, 1.0), seg=12)
	n = 34   # the lid: a great scalloped shell, lined with silk
	for k in range(n):
		a0, a1 = math.pi * k / n, math.pi * (k + 1) / n
		for r0, r1, col, y in ((0.0, 7.6, SILK if k % 2 else "f7dfe9", 7.6),):
			prism([(cos(a0) * r0, sin(a0) * r0 * 1.12), (cos(a0) * r1, sin(a0) * r1 * 1.12), (cos(a1) * r1, sin(a1) * r1 * 1.12), (cos(a1) * r0, sin(a1) * r0 * 1.12 + 0.001)], 0.16, col, (0, y, 2.1), (-9, 0, 0))
	for k in range(27):
		a = math.pi * k / 26
		x, z = cos(a) * 7.8, sin(a) * 7.8 * 1.12
		S(0.52, PEARL if k % 2 else SHELL, (x, 7.5 + z * 0.158, 2.1 + z), (1, 0.55, 1), 12)
	for k in range(9):
		a = math.pi * (k + 0.5) / 9
		x, z = cos(a) * 5.6, sin(a) * 6.2
		S(0.20, WARM, (x, 7.30 + z * 0.158, 2.1 + z), seg=10)
	T(2.2, 0.16, TRIM, (0, 8.02, 6.1), (81, 0, 0), 40)
	# The key that winds it.
	R((8.4, 0, 1.2), (10.4, 0, 1.2), 0.22, TRIM, 12)
	for w in (-1, 1):
		T(0.72, 0.17, TRIM, (10.9, 0, 1.2 + w * 0.80), (90, 0, 0), 26)


def mere_stage():
	"""Where the moon lies on the water: a floor for dancing, inlaid with it."""
	L([(6.6, 0), (9.6, 0), (9.7, 0.10), (9.4, 0.20), (6.6, 0.22), (6.5, 0.11), (6.6, 0)], PEARL, seg=72)
	scallops(9.6, 0.10, 72, 0.30, SHELL, 0.4)
	for r, w, col in ((8.6, 0.07, TRIM), (6.4, 0.05, TRIM), (2.6, 0.07, TRIM)):
		T(r, w, col, (0, 0, 0.21), seg=72)
	for k in range(16):
		a = k * TAU / 16
		long = 5.9 if k % 4 == 0 else 4.6 if k % 2 == 0 else 3.6
		prism([(0, 2.7), (0.42, 3.1), (0, long), (-0.42, 3.1)], 0.03, (LILAC, SILK, HONEY, MINT)[k % 4], (0, 0, 0.225), (-90, 0, math.degrees(a)))
		x, y = cos(a + TAU / 32) * 7.5, sin(a + TAU / 32) * 7.5
		S(0.22, PEARL, (x, y, 0.22), (1, 1, 0.3), 12)


def mere_gown():
	"""A dress as big as a hall, standing by itself. One goes in where the skirt is drawn aside, and inside the
	light comes through panes of coloured glass."""
	n = 48
	hem = lambda t: 11.0 * (1 - t) ** 0.72 * (1 - 0.16 * math.sin(math.pi * t)) + 1.75
	high = 15.5
	gap = lambda a: abs(math.atan2(sin(a + math.pi / 2), cos(a + math.pi / 2)))
	rows = 15
	for i in range(rows):
		t0, t1 = i / rows, (i + 1) / rows
		tier = i // 5
		for k in range(n):
			a0, a1 = k * TAU / n, (k + 1) * TAU / n
			mid = (a0 + a1) / 2
			if gap(mid) < 0.26 * (1 - t0 * 2.4):
				continue
			fold = lambda a, t: 1 + 0.035 * math.sin(a * 16) * (1 - t)
			r0, r1 = hem(t0), hem(t1)
			pane = k % 6 in (2, 3) and 3 <= i <= 9 and gap(mid) > 0.5
			col = GLASS[(k // 6) % 6] if pane else (PEARL, "f8e9f0", "efe4f6")[tier]
			pts = [(cos(a0) * r0 * fold(a0, t0), sin(a0) * r0 * fold(a0, t0), high * t0), (cos(a1) * r0 * fold(a1, t0), sin(a1) * r0 * fold(a1, t0), high * t0),
				(cos(a1) * r1 * fold(a1, t1), sin(a1) * r1 * fold(a1, t1), high * t1), (cos(a0) * r1 * fold(a0, t1), sin(a0) * r1 * fold(a0, t1), high * t1)]
			quad(pts, 0.10, col)
			if pane and k % 6 == 2:
				R(pts[0], pts[3], 0.07, TRIM, 5)
			if pane and k % 6 == 3:
				R(pts[1], pts[2], 0.07, TRIM, 5)
	for i, size in ((0, 0.52), (5, 0.42), (10, 0.32)):   # ruffles where the tiers meet
		t = i / rows
		many = int(TAU * hem(t) / (size * 1.25))
		for k in range(many):
			a = k * TAU / many
			if gap(a) < 0.27 * (1 - t * 2.4):
				continue
			S(size, SHELL if k % 2 else SILK, (cos(a) * hem(t) * 1.03, sin(a) * hem(t) * 1.03, high * t + 0.12), (1, 1, 0.8), 8)
	for k in range(8):   # pearls in swags under the second tier
		a0, a1 = k * TAU / 8 + 0.39, (k + 1) * TAU / 8 + 0.39
		t = 5 / rows
		r = hem(t) * 1.07
		if min(gap(a0), gap(a1)) < 0.3 and gap((a0 + a1) / 2) < 0.3:
			continue
		swag((cos(a0) * r, sin(a0) * r, high * t), (cos(a1) * r, sin(a1) * r, high * t), 1.5, 0.04, TRIM, 12, 0.15)
		bow(cos(a0) * r, sin(a0) * r, high * t + 0.1, 0.8, ROSE, a0 + math.pi / 2)
	# Curtains drawn aside.
	for w in (-1, 1):
		for k in range(5):
			a = -math.pi / 2 + w * (0.27 - 0.018 * k)
			R((cos(a) * 11.9, sin(a) * 11.9, 0), (cos(-math.pi / 2 + w * 0.03) * 9.0, sin(-math.pi / 2) * 9.0, 6.3), 0.34, SILK if k % 2 else ROSE, 9, 0.16)
		bow(w * 2.75, -10.9, 2.2, 0.9, TRIM)
		R((w * 3.7, -12.6, 0), (w * 3.7, -12.6, 1.6), 0.08, TRIM, 8)
		bell_flower(w * 3.7, -12.6, 2.2, 0.42)
	# The waist, the bodice laced in gold, and the sleeves.
	L([(1.80, high - 0.2), (2.10, high + 0.2), (2.05, high + 0.9), (1.75, high + 1.0)], ROSE, seg=40)
	bow(0, -2.25, high + 0.5, 1.9, ROSE)
	L([(1.75, high + 0.9), (1.95, high + 2.0), (2.65, high + 3.7), (2.80, high + 4.6), (2.45, high + 5.4), (2.30, high + 5.4), (2.5, high + 4.5), (1.6, high + 1.2)], PEARL, seg=40, scale=(1, 0.78, 1))
	for k in range(5):
		z = high + 1.5 + k * 0.62
		y = -(1.52 + 0.14 * k)
		R((-0.42 - 0.05 * k, y, z), (0.42 + 0.05 * k, y - 0.02, z + 0.5), 0.05, TRIM, 6)
		R((0.42 + 0.05 * k, y, z), (-0.42 - 0.05 * k, y - 0.02, z + 0.5), 0.05, TRIM, 6)
	for k in range(26):
		a = k * TAU / 26
		S(0.24, SHELL if k % 2 else SILK, (cos(a) * 2.45, sin(a) * 1.92, high + 5.45), seg=9)
	for w in (-1, 1):
		S(1.75, PEARL, (w * 3.6, 0, high + 4.2), (1, 0.92, 0.95), 24)
		for k in range(12):
			a = k * TAU / 12
			R((w * 3.6 + cos(a) * 0.55, sin(a) * 0.5, high + 5.75), (w * 3.9 + cos(a) * 1.0, sin(a) * 0.95, high + 2.7), 0.05, SHELL, 5)
		T(1.02, 0.17, ROSE, (w * 3.95, 0, high + 2.65), (0, 0, 0), 22)
		for k in range(10):
			a = k * TAU / 10
			S(0.24, SHELL, (w * 3.95 + cos(a) * 1.12, sin(a) * 1.12, high + 2.42), seg=8)
	for k in range(7):   # where a head would be, a crown of stars
		a = k * TAU / 7
		S(0.17 if k % 2 else 0.25, WARM, (cos(a) * 1.4, sin(a) * 1.4, high + 7.4 + 0.35 * (k % 2)), seg=10)
	T(1.4, 0.05, TRIM, (0, 0, high + 7.3), seg=32)
	# Inside: a floor, and lights hung from the waist.
	L([(6.0, 0), (10.6, 0), (10.6, 0.14), (6.0, 0.16), (5.9, 0.08), (6.0, 0)], SHELL, seg=48)
	for r, col in ((9.4, TRIM), (6.0, TRIM), (2.4, ROSE)):
		T(r, 0.06, col, (0, 0, 0.16), seg=60)
	R((0, 0, high), (0, 0, 9.6), 0.05, TRIM, 6)
	for r, z, many in ((2.7, 9.4, 10), (1.6, 10.4, 6)):
		T(r, 0.08, TRIM, (0, 0, z), seg=36)
		for x, y, _ in around(many, r):
			bell_flower(x, y, z, 0.32)
			R((x, y, z), (0, 0, z + 1.4), 0.018, TRIM, 4)


def quad(pts, thick, col):
	import bmesh
	import make_interiors as mi
	from mathutils import Vector
	bm = bmesh.new()
	v = [Vector(p) for p in pts]
	out = (v[1] - v[0]).cross(v[3] - v[0]).normalized() * thick
	near = [bm.verts.new(p) for p in v]
	far = [bm.verts.new(p - out) for p in v]
	bm.faces.new(near)
	bm.faces.new(far[::-1])
	for i in range(4):
		j = (i + 1) % 4
		bm.faces.new((near[i], far[i], far[j], near[j]))
	mi.keep(bm, col, smooth=False)


def mere_bow():
	"""A ribbon for somebody's hair."""
	bow(0, 0, 0, 0.11, ROSE)


def mere_pad():
	"""A round of pearl to stand on, up on its own stalk."""
	L([(0, 0.0), (1.5, 0.0), (1.62, -0.08), (1.45, -0.20), (0.5, -0.42), (0.16, -0.8), (0.12, -3.2), (0, -3.2)], PEARL, seg=30)
	scallops(1.55, -0.06, 22, 0.13, SHELL, 0.5)
	T(1.15, 0.03, TRIM, (0, 0, 0.0), seg=36)


def mere_form():
	"""A dressmaker's form, for the last dress."""
	L([(0, 0), (0.42, 0), (0.44, 0.05), (0.12, 0.12), (0.05, 0.3), (0.05, 0.85), (0, 0.85)], TRIM, seg=20)


def mere_wheel():
	"""A wheel of coloured panes on a stand: turn it, and the light through it changes."""
	L([(0, 0), (0.50, 0), (0.52, 0.08), (0.16, 0.20), (0.09, 0.5), (0.09, 1.15), (0, 1.15)], PEARL, seg=20)
	for k in range(6):
		a0, a1 = k * TAU / 6 + 0.06, (k + 1) * TAU / 6 - 0.06
		prism([(cos(a0) * 0.12, sin(a0) * 0.12), (cos(a0) * 0.62, sin(a0) * 0.62), (cos((a0 + a1) / 2) * 0.68, sin((a0 + a1) / 2) * 0.68), (cos(a1) * 0.62, sin(a1) * 0.62), (cos(a1) * 0.12, sin(a1) * 0.12)], 0.05, GLASS[k], (0, -0.02, 1.75))
		R((0, -0.02, 1.75), (cos(a0 - 0.06) * 0.70, -0.02, 1.75 + sin(a0 - 0.06) * 0.70), 0.022, TRIM, 6)
	T(0.72, 0.045, TRIM, (0, -0.02, 1.75), (90, 0, 0), 36)
	S(0.10, TRIM, (0, -0.10, 1.75), seg=10)


ALL = (mere_lamp, mere_nest, mere_door, mere_boat, mere_arch, mere_rose, mere_lily, mere_tulip, mere_bells, mere_willow, mere_spool, mere_box, mere_stage, mere_gown, mere_form, mere_wheel, mere_bow, mere_pad)
