"""The Lantern Caravan's camp (scripts/town/caravan_view.gd): the wagons, the snails that pull them, the counter,
the fire and what lies about. Blender -Y is the game's +Z."""
import math

import bmesh

import craft
import make_interiors as mi
from hollow_sites import lump
from make_interiors import B, C, GOLD, IRON, L, LEAF, LEAF2, MOSS, OAK, PINE, R, S, T, WALNUT, keep, prism

TAU = math.tau
RED, SEA, BLUE, VIOLET, STRAW, BLUSH = "a5344b", "20707a", "31718c", "7062c8", "dcae46", "e58fb5"
CANVAS, SKIN, SKIN2 = "f3e6cd", "e6d0ab", "d4b98f"
SHELL_A, SHELL_A2, SHELL_B, SHELL_B2 = "c97a4c", "e9b27c", "7a6fc2", "b3a6ea"
BARK, CUT, CHAR = "6d4a34", "dfc08c", "35292c"
craft.COLORS.update({c: craft.WOOD for c in (RED, SEA, BLUE, VIOLET, STRAW, BLUSH, BARK, CUT)})
craft.COLORS.update({c: craft.GLAZE for c in (SHELL_A, SHELL_A2, SHELL_B, SHELL_B2)})
craft.COLORS.update({c: craft.CLOTH for c in (CANVAS, "a5354c", "21717b", "e0b24a", "8a2a40", "efe0c2")})
craft.COLORS.update({CHAR: craft.STONE, SKIN: craft.MATTE, SKIN2: craft.MATTE})


def tube(points, radii, col, seg=16, flat=(1, 1), smooth=True, wavy=None):
	"""A smooth skin over a line in the y-z plane; `flat` is how wide and how tall it is for its radius."""
	bm = bmesh.new()
	rings = []
	for i, (y, z) in enumerate(points):
		a, b = points[max(i - 1, 0)], points[min(i + 1, len(points) - 1)]
		dy, dz = b[0] - a[0], b[1] - a[1]
		n = math.hypot(dy, dz) or 1
		uy, uz = -dz / n, dy / n
		r = radii[i]
		ring = []
		for k in range(seg):
			t = k * TAU / seg
			q = r * (wavy(i, t) if wavy else 1)
			ring.append(bm.verts.new((math.cos(t) * q * flat[0], y + uy * math.sin(t) * q * flat[1], z + uz * math.sin(t) * q * flat[1])))
		rings.append(ring)
	for a, b in zip(rings, rings[1:]):
		for k in range(seg):
			bm.faces.new((a[k], a[(k + 1) % seg], b[(k + 1) % seg], b[k]))
	bm.faces.new(rings[0])
	bm.faces.new(rings[-1])
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	return keep(bm, col, smooth=smooth)


def bend(points, n=5):
	"""More points along the same line, rounded."""
	out = []
	for i in range(len(points) - 1):
		a, b, c, d = points[max(i - 1, 0)], points[i], points[i + 1], points[min(i + 2, len(points) - 1)]
		for k in range(n):
			t = k / n
			out.append(tuple(0.5 * (2 * b[m] + (c[m] - a[m]) * t + (2 * a[m] - 5 * b[m] + 4 * c[m] - d[m]) * t * t + (3 * b[m] - a[m] - 3 * c[m] + d[m]) * t ** 3) for m in range(len(a))))
	return out + [points[-1]]


def scroll(at, size, side, col=GOLD, r=0.022):
	"""A curl of carved wood, in the x-z plane."""
	last = None
	for k in range(15):
		a = k * 0.42
		d = size * (1 - k / 17)
		p = (at[0] + side * (size - math.cos(a) * d), at[1], at[2] + math.sin(a) * d)
		if last:
			R(last, p, r * (1.15 - k * 0.04), col, 6)
		last = p
	S(r * 1.6, col, last, seg=8)


def wheel(x, y, r):
	n = 10
	for t, minor, col in ((r - 0.05, 0.05, OAK), (r - 0.012, 0.024, IRON)):
		T(t, minor, col, (x, y, r), (90, 0, 0), 30)
	for k in range(n):
		a = k * TAU / n
		mid = (x + math.cos(a) * r * 0.55, y, r + math.sin(a) * r * 0.55)
		R((x, y, r), mid, 0.032, STRAW, 7, 0.026)
		R(mid, (x + math.cos(a) * (r - 0.07), y, r + math.sin(a) * (r - 0.07)), 0.026, STRAW, 7, 0.034)
	s = -1 if y < 0 else 1
	L([(0, -0.10), (0.085, -0.10), (0.115, -0.04), (0.115, 0.04), (0.08, 0.10), (0.05, 0.15), (0, 0.16)], WALNUT, (x, y, r), (-90 * s, 0, 0), 14)
	T(0.112, 0.016, IRON, (x, y + s * 0.03, r), (90, 0, 0), 16)


def wagon(paint, trim, stripe):
	"""A house on wheels: its long side along x, its door toward -Y."""
	rng = mi.rng
	for x, r in ((-1.45, 0.62), (1.45, 0.74)):
		for y in (-1.2, 1.2):
			wheel(x, y, r)
		R((x, -1.2, r), (x, 1.2, r), 0.05, IRON, 8)
		B((0.16, 1.9, 0.86 - r + 0.1), WALNUT, (x, 0, (r + 0.90) / 2), bev=0.02)
	for y in (-0.55, 0.55):   # the beams under the floor, and the shafts for a snail
		B((5.0, 0.13, 0.16), WALNUT, (0, y, 0.87), bev=0.02)
		pts = bend([(-2.4, y, 0.84), (-3.0, y * 0.9, 0.74), (-3.5, y * 0.8, 0.80)], 4)
		for p, q in zip(pts, pts[1:]):
			R(p, q, 0.042, OAK, 8)
	B((4.7, 2.3, 0.10), OAK, (0, 0, 0.99), bev=0.02)
	lean = 5.0
	for side in (-1, 1):   # the long walls, board by board, leaning out a little
		n = 19
		for k in range(n):
			x = -2.13 + 4.26 * k / (n - 1)
			if side < 0 and abs(x) < 0.42:
				continue
			B((0.226, 0.055, 1.96), paint, (x, side * (1.05 + 0.085 + rng.uniform(-0.004, 0.004)), 2.02), (-side * lean, 0, rng.uniform(-0.15, 0.15)), bev=0.012)
	for side in (-1, 1):   # and the short ones, up into the bow of the roof
		for k in range(10):
			y = -1.0 + 2.0 * k / 9
			top = 3.02 + math.sqrt(max(1 - (y / 1.28) ** 2, 0)) * 0.82
			B((0.055, 0.215, top - 1.04), paint, (side * 2.20, y, (top + 1.04) / 2), bev=0.012)
		T(0.27, 0.035, GOLD, (side * 2.235, 0, 2.95), (0, 90, 0), 22)
		C(0.25, 0.25, 0.03, "ffdf9a*", (side * 2.225 - 0.015, 0, 2.95), (0, 90, 0), 22)
		for a in (0, 90):
			B((0.05, 0.03, 0.5), GOLD, (side * 2.25, 0, 2.95), (a, 0, 0), bev=0.006)
	for x in (-2.2, 2.2):
		for y in (-1, 1):   # turned corner posts
			L([(0, 0), (0.075, 0), (0.075, 0.18), (0.05, 0.24), (0.062, 0.5), (0.05, 0.98), (0.075, 1.04), (0.05, 1.12), (0.062, 1.5), (0.05, 1.76), (0.08, 1.82), (0.08, 2.0), (0, 2.0)], trim, (x, y * 1.08, 1.03), (-y * lean, 0, 0), 12)
	for y in (-1, 1):
		B((4.62, 0.10, 0.13), trim, (0, y * 1.09, 1.10), bev=0.025)
		B((4.72, 0.12, 0.13), trim, (0, y * 1.255, 2.98), bev=0.025)
		for k in range(23):   # little drops along the eaves
			prism([(-0.085, 0.09), (0.085, 0.09), (0.07, 0), (0, -0.07), (-0.07, 0)], 0.03, stripe if k % 2 else GOLD, (-2.2 + k * 0.2, y * 1.36 + 0.015, 2.92))
	arc = [(math.cos(math.pi * k / 16) * 1.44, math.sin(math.pi * k / 16) * 0.98) for k in range(17)]
	for k, (p, q) in enumerate(zip(arc, arc[1:])):   # canvas over hoops, in stripes
		bm = bmesh.new()
		rows = []
		for i in range(23):
			x = -2.52 + 5.04 * i / 22
			sag = 0.022 * math.sin(math.pi * ((i * 4 / 22) % 1.0))
			rows.append([bm.verts.new((x, y * (1 - sag * s), 3.02 + z - sag * s)) for (y, z), s in (((p[0], p[1]), 1), ((q[0], q[1]), 1), ((q[0] * 0.96, q[1] - 0.04), 0), ((p[0] * 0.96, p[1] - 0.04), 0))])
		for a, b in zip(rows, rows[1:]):
			for j in range(4):
				bm.faces.new((a[j], b[j], b[(j + 1) % 4], a[(j + 1) % 4]))
		bm.faces.new(rows[0][::-1])
		bm.faces.new(rows[-1])
		bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
		keep(bm, {RED: "a5354c", SEA: "21717b", STRAW: "e0b24a", BLUSH: "8a2a40"}.get(stripe, "a5354c") if k % 2 else CANVAS, smooth=False)
	for x in (-2.5, 2.5):
		for p, q in zip(arc, arc[1:]):
			R((x, p[0], 3.02 + p[1]), (x, q[0], 3.02 + q[1]), 0.045, trim, 7)
		for s in (-1, 1):
			S(0.07, GOLD, (x, s * 1.44, 3.0), seg=10)
	for x in (-1.32, 1.32):   # the windows: a light behind, curtains, shutters folded back, a box of flowers
		y = -1.19
		B((0.80, 0.03, 0.90), "ffd98c*", (x, y, 2.30), bev=0)
		for s in (-1, 1):
			B((0.07, 0.08, 1.0), GOLD, (x + s * 0.42, y - 0.03, 2.30), bev=0.012)
			for k in range(4):
				C(0.035, 0.045, 0.82, "efe0c2", (x + s * (0.36 - k * 0.055), y - 0.03, 1.88), seg=7)
			B((0.36, 0.035, 0.96), trim, (x + s * 0.64, y - 0.05, 2.30), (0, 0, s * -9), bev=0.01)
			for z in (2.06, 2.54):
				B((0.25, 0.02, 0.36), stripe, (x + s * 0.64, y - 0.075, z), (0, 0, s * -9), bev=0.008)
		for z in (1.82, 2.30, 2.79):
			B((0.9, 0.08 if z != 2.30 else 0.05, 0.07 if z != 2.30 else 0.035), GOLD, (x, y - 0.03, z), bev=0.012)
		B((0.035, 0.05, 0.95), GOLD, (x, y - 0.03, 2.30), bev=0.006)
		prism([(-0.5, 0), (0.5, 0), (0.42, 0.10), (0.18, 0.15), (0, 0.24), (-0.18, 0.15), (-0.42, 0.10)], 0.06, trim, (x, y - 0.02, 2.83))
		B((1.0, 0.24, 0.20), WALNUT, (x, y - 0.17, 1.66), bev=0.02)
		for k in range(6):
			S(0.10, (LEAF, LEAF2, MOSS)[k % 3], (x - 0.4 + k * 0.16, y - 0.17 + 0.03 * (k % 2), 1.79), (1, 0.9, 0.9), 8)
			for j in range(2):
				a = k * 1.9 + j * 2.6
				at = (x - 0.4 + k * 0.16 + math.cos(a) * 0.06, y - 0.20 + math.sin(a) * 0.06, 1.88 + 0.03 * j)
				for q in range(5):
					b = q * TAU / 5
					S(0.019, ("f08ab0", "ffd56b", "fff4f8")[(k + j) % 3], (at[0] + math.cos(b) * 0.024, at[1] + math.sin(b) * 0.024, at[2]), (1, 1, 0.5), 6)
				S(0.013, "e8a53c", (at[0], at[1], at[2] + 0.008), seg=6)
	y = -1.13   # the door, in two halves
	for z, h in ((1.52, 0.84), (2.36, 0.78)):
		for k in range(4):
			B((0.178, 0.05, h), trim, (-0.27 + k * 0.18, y, z), bev=0.010)
		B((0.70, 0.03, 0.09), WALNUT, (0, y - 0.035, z - h * 0.28), bev=0.008)
		B((0.30, 0.02, 0.05), IRON, (-0.2, y - 0.055, z - h * 0.28), bev=0.004)
	for s in (-1, 1):
		B((0.09, 0.12, 1.86), GOLD, (s * 0.42, y - 0.01, 1.98), bev=0.015)
		scroll((0, y - 0.07, 3.0), 0.13, s)
		scroll((s * 2.0, -1.32, 2.72), 0.12, -s)
	B((0.96, 0.13, 0.10), GOLD, (0, y - 0.01, 2.86), bev=0.02)
	S(0.045, GOLD, (0.26, y - 0.07, 1.86), seg=12)
	T(0.13, 0.03, LEAF, (0, y - 0.06, 2.42), (90, 0, 0), 14)
	for k in range(9):   # a wreath on it
		a = k * TAU / 9
		S(0.05, LEAF if k % 2 else MOSS, (math.cos(a) * 0.13, y - 0.08, 2.42 + math.sin(a) * 0.13), seg=7)
	for k in range(3):   # the steps let down
		B((0.86, 0.27, 0.05), OAK, (0, -1.36 - k * 0.27, 0.80 - k * 0.27), bev=0.012)
	for s in (-1, 1):
		B((0.05, 1.12, 0.12), WALNUT, (s * 0.42, -1.58, 0.52), (45, 0, 0), bev=0.012)
	C(0.075, 0.075, 0.75, IRON, (0.9, 0.62, 3.75), seg=12)   # the stove's pipe
	T(0.085, 0.018, GOLD, (0.9, 0.62, 4.25), seg=14)
	L([(0, 0.16), (0.17, 0.02), (0.16, 0), (0, 0.10)], IRON, (0.9, 0.62, 4.52), seg=14)
	for s in (-1, 1):
		R((0.9 + s * 0.06, 0.62, 4.46), (0.9 + s * 0.10, 0.62, 4.56), 0.01, IRON, 5)
	B((0.7, 0.62, 0.5), WALNUT, (0.1, 0, 0.64), bev=0.03)   # the box that hangs beneath
	for x in (-0.12, 0.32):
		B((0.05, 0.64, 0.52), IRON, (x, 0, 0.64), bev=0.008)
	for x, y in ((-2.6, -0.9), (2.6, -0.9)):   # brackets for the lanterns
		R((x * 0.94, y, 3.02), (x * 1.0, y, 3.06), 0.02, IRON, 6)


def caravan_wagon_a():
	wagon(RED, SEA, STRAW)


def caravan_wagon_b():
	wagon(BLUE, STRAW, SEA)


def caravan_wagon_c():
	wagon(VIOLET, BLUSH, BLUSH)


def caravan_lantern():
	"""Hung by its ring at the origin."""
	T(0.045, 0.009, IRON, (0, 0, -0.03), (90, 0, 0), 12)
	L([(0, 0.10), (0.035, 0.08), (0.05, 0.04), (0.17, -0.02), (0.18, -0.045), (0, -0.045)], IRON, (0, 0, -0.16), (0, 0, 45), 4, smooth=False)
	for a in range(4):
		t = a * TAU / 4 + TAU / 8
		R((math.cos(t) * 0.145, math.sin(t) * 0.145, -0.20), (math.cos(t) * 0.125, math.sin(t) * 0.125, -0.52), 0.011, IRON, 6)
	C(0.095, 0.105, 0.29, "ffcf86*", (0, 0, -0.51), seg=12)
	for z in (-0.36,):
		T(0.112, 0.006, IRON, (0, 0, z), seg=16)
	L([(0, 0), (0.12, 0), (0.17, 0.03), (0.15, 0.05), (0, 0.05)], IRON, (0, 0, -0.56), (0, 0, 45), 4, smooth=False)


def caravan_snail_body():
	"""Its foot, lying along y with the head end toward +Y; the shell and the neck are their own."""
	line = bend([(-2.75, 0.03), (-2.2, 0.12), (-1.4, 0.26), (-0.4, 0.40), (0.5, 0.44), (1.1, 0.40), (1.5, 0.22), (1.62, 0.12)], 5)
	size = bend([(0.04, 0), (0.20, 0), (0.36, 0), (0.50, 0), (0.52, 0), (0.44, 0), (0.24, 0), (0.08, 0)], 5)
	tube(line, [s[0] for s in size], SKIN, 26, (1.12, 0.80), wavy=lambda i, t: 1 + 0.030 * math.sin(i * 1.7 + 2.0 * math.sin(t * 3)) + 0.018 * math.sin(t * 9 + i))
	hem = [(y * 1.02, 0.055) for y, z in line]   # the frill it glides on
	tube(hem, [q[0] + 0.05 for q in size], SKIN2, 40, (1.16, 0.13), wavy=lambda i, t: 1 + 0.07 * abs(math.cos(t)) * math.sin(i * 1.15 + (0 if math.cos(t) > 0 else 1.7)))
	for k in range(60):   # and small warm bumps, where skin is thick
		t = 0.08 + 0.84 * ((k * 0.618) % 1.0)
		i = int(t * (len(line) - 1))
		a = math.radians(20 + 140 * ((k * 0.37) % 1.0))
		w = size[i][0]
		S(0.030 + 0.016 * (k % 3), SKIN2, (math.cos(a) * w * 1.10, line[i][0], line[i][1] + math.sin(a) * w * 0.79), (1, 1.3, 0.45), 7)


def caravan_snail_neck():
	line = bend([(-0.30, -0.15), (-0.02, 0.08), (0.14, 0.42), (0.26, 0.74), (0.46, 0.92), (0.72, 0.90), (0.86, 0.84)], 5)
	size = bend([(0.42, 0), (0.40, 0), (0.31, 0), (0.29, 0), (0.35, 0), (0.29, 0), (0.12, 0)], 5)
	tube(line, [s[0] for s in size], SKIN, 24, (1.0, 0.95), wavy=lambda i, t: 1 + 0.028 * math.sin(i * 2.1) * max(0, 1 - i / 18) + 0.012 * math.sin(t * 7 + i))
	for s in (-1, 1):
		pts = bend([(s * 0.14, 0.46, 1.14), (s * 0.19, 0.48, 1.38), (s * 0.27, 0.52, 1.60), (s * 0.29, 0.54, 1.70)], 4)
		for k, (p, q) in enumerate(zip(pts, pts[1:])):
			R(p, q, 0.075 - 0.0028 * k, SKIN, 10, 0.072 - 0.0028 * k)
		S(0.105, "f7efe2", (s * 0.29, 0.55, 1.75), seg=18)
		S(0.117, SKIN, (s * 0.29, 0.525, 1.775), (1.02, 1.0, 0.92), 18)   # a lid, half down
		S(0.072, "33272f", (s * 0.295, 0.612, 1.735), (1, 0.6, 1), 16)
		S(0.019, "fffbe8*", (s * 0.295 + 0.025, 0.652, 1.765), (1, 0.5, 1), 8)
		R((s * 0.13, 0.80, 0.78), (s * 0.165, 0.90, 0.70), 0.045, SKIN, 10, 0.034)   # and the short feelers
		S(0.036, SKIN, (s * 0.166, 0.905, 0.698), seg=10)
		S(0.075, "eda79a", (s * 0.235, 0.735, 0.86), (0.45, 1, 0.65), 12)
	for k in range(6):
		a = math.radians(208 + k * 22)
		b = math.radians(208 + (k + 1) * 22)
		R((math.cos(a) * 0.12, 0.945 - abs(math.cos(a)) * 0.05, 0.83 + math.sin(a) * 0.05), (math.cos(b) * 0.12, 0.945 - abs(math.cos(b)) * 0.05, 0.83 + math.sin(b) * 0.05), 0.010, "8a6248", 5)
	T(0.36, 0.030, "8a5236", (0, 0.12, 0.40), (-62, 0, 0), 24)   # its collar, with a bell
	S(0.07, GOLD, (0, 0.46, 0.34), (1, 1, 1.05), 14)
	B((0.012, 0.10, 0.012), IRON, (0, 0.50, 0.30), bev=0)


def shell(dark, light, blanket, edge):
	"""One tube rolled up on itself, its mouth down and forward, growing as it goes; the middle at the origin."""
	turns, n = 2.75, 118
	grow = math.log(1 / 0.085) / (turns * TAU)
	rings = []
	for i in range(n + 1):
		a = i / n * turns * TAU
		d = 0.60 * math.exp(grow * (a - turns * TAU))
		r = 0.46 * math.exp(grow * (a - turns * TAU)) * (1 + 0.028 * math.sin(i * 1.9)) + 0.012
		rings.append((a - turns * TAU - 0.95, d, r))
	seg = 20
	for tone in (0, 1):
		bm = bmesh.new()
		for i in range(n):
			if (i // 3) % 2 != tone:
				continue
			pair = []
			for a, d, r in rings[i:i + 2]:
				cy, cz = math.cos(a) * d, math.sin(a) * d
				pair.append([bm.verts.new((math.cos(k * TAU / seg) * r * 1.16, cy + math.cos(a) * math.sin(k * TAU / seg) * r, cz + math.sin(a) * math.sin(k * TAU / seg) * r)) for k in range(seg)])
			for k in range(seg):
				bm.faces.new((pair[0][k], pair[0][(k + 1) % seg], pair[1][(k + 1) % seg], pair[1][k]))
		bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
		keep(bm, light if tone else dark)
	for s in (-1, 1):
		S(0.13, light, (s * 0.02, 0, 0), (1.2, 1, 1), 12)
	a, d, r = rings[-1]   # the lip
	pts = [(math.cos(k * TAU / 18) * r * 1.13, math.cos(a) * d + math.cos(a) * math.sin(k * TAU / 18) * r, math.sin(a) * d + math.sin(a) * math.sin(k * TAU / 18) * r) for k in range(19)]
	for p, q in zip(pts, pts[1:]):
		R(p, q, 0.05, light, 7)
	for tone, w, lift, reach in ((edge, 0.50, 0.0, 0.62), (blanket, 0.44, 0.012, 0.56)):   # a saddle blanket over the top of it
		bm = bmesh.new()
		grid = []
		for i in range(13):
			row = []
			for j in range(13):
				u, v = (i / 6 - 1), (j / 6 - 1)
				t = math.pi / 2 + v * reach
				top = 0.985 + lift
				side = u * w * 1.25
				drop = 0.62 * (1 - math.cos(min(abs(side) / 0.52, 1.35))) + 0.012 * math.sin(j * 2.2) * abs(u)
				row.append(bm.verts.new((math.sin(max(-1.35, min(1.35, side / 0.52))) * 0.53, math.cos(t) * (top - drop) - 0.02, math.sin(t) * (top - drop))))
			grid.append(row)
		for i in range(12):
			for j in range(12):
				q = (grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1])
				bm.faces.new(q)
		bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
		ob = keep(bm, tone)
		m = ob.modifiers.new("t", "SOLIDIFY")
		m.thickness, m.offset = 0.03, 0.0
	for s in (-1, 1):   # tassels
		for j in range(6):
			v = -1 + j * 0.4
			t = math.pi / 2 + v * 0.60
			d = 0.985 - 0.62 * (1 - math.cos(1.25))
			p = (s * 0.500, math.cos(t) * d - 0.02, math.sin(t) * d)
			S(0.028, edge, p, seg=8)
			C(0.030, 0.016, 0.10, edge, (p[0], p[1], p[2] - 0.11), seg=7)
	L([(0, 0), (0.16, 0), (0.15, 0.05), (0.06, 0.07), (0.035, 0.16), (0, 0.16)], GOLD, (0, -0.02, 1.0), seg=14)   # what its lantern stands on


def caravan_shell_a():
	shell(SHELL_A, SHELL_A2, "a5354c", "e0b24a")


def caravan_shell_b():
	shell(SHELL_B, SHELL_B2, "21717b", "e0b24a")


def caravan_counter():
	"""People stand on its -Y side."""
	rng = mi.rng
	for k in range(15):
		B((0.208, 0.05, 0.86), (WALNUT, "84563c", "6d4632")[k % 3], (-1.47 + k * 0.21, -0.36 + rng.uniform(-0.004, 0.004), 0.47), bev=0.012)
	for s in (-1, 1):
		for k in range(4):
			B((0.05, 0.178, 0.86), WALNUT, (s * 1.55, -0.27 + k * 0.18, 0.47), bev=0.012)
	for z in (0.12, 0.82):
		B((3.22, 0.04, 0.09), OAK, (0, -0.40, z), bev=0.012)
	for k in range(4):
		B((3.4, 0.24, 0.055), OAK, (0, -0.36 + k * 0.245, 0.965), bev=0.012)
	bm = bmesh.new()   # a runner with a scalloped end hanging over the front
	line = [(0.44, 1.0), (0, 1.0), (-0.44, 1.0), (-0.50, 0.985), (-0.515, 0.92), (-0.515, 0.62)]
	rows = [[bm.verts.new((-0.55 + 1.1 * i / 12, y, z + (0.05 * abs(math.sin(i / 12 * math.pi * 4)) if j == 5 else 0))) for i in range(13)] for j, (y, z) in enumerate(line)]
	for a, b in zip(rows, rows[1:]):
		for i in range(12):
			bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	ob = keep(bm, "21717b", smooth=False)
	ob.modifiers.new("t", "SOLIDIFY").thickness = 0.012
	for x in (-1.62, 1.62):
		for y, h in ((-0.52, 2.42), (0.52, 2.86)):
			L([(0, 0), (0.07, 0), (0.07, 0.95), (0.045, 1.02), (0.055, 1.5), (0.042, h - 0.12), (0.07, h - 0.05), (0, h)], WALNUT, (x, y, 0), seg=10)
	for k in range(12):   # the awning, in stripes, with a scalloped edge
		x0 = -1.86 + k * 0.31
		bm = bmesh.new()
		rows = []
		for j in range(9):
			t = j / 8
			y, z = 0.72 - t * 1.78, 2.98 - t * 0.62 - 0.07 * math.sin(math.pi * t)
			rows.append([bm.verts.new((x0 + 0.31 * i / 4, y, z)) for i in range(5)])
		rows.append([bm.verts.new((x0 + 0.31 * i / 4, -1.075, 2.22 - 0.09 * math.sin(math.pi * i / 4))) for i in range(5)])
		for a, b in zip(rows, rows[1:]):
			for i in range(4):
				bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
		ob = keep(bm, "a5354c" if k % 2 else CANVAS, smooth=False)
		ob.modifiers.new("t", "SOLIDIFY").thickness = 0.018
	R((-1.86, -1.04, 2.34), (1.86, -1.04, 2.34), 0.025, OAK, 8)
	for x, col in ((-1.25, "b8653f"), (0.75, "9a5240")):   # pots of coloured powder
		L([(0, 0), (0.12, 0), (0.17, 0.08), (0.165, 0.17), (0.135, 0.21), (0.15, 0.235), (0.13, 0.235), (0.12, 0.20), (0, 0.19)], col, (x, -0.05, 0.99), seg=18)
		L([(0, 0.32), (0.05, 0.27), (0.115, 0.20), (0, 0.19)], "d9668c" if x < 0 else "e0a03c", (x, -0.05, 0.99), seg=14)
	for k, col in enumerate(("7fb0e0", "9fd08a", "e9b84c", "c3a8f0")):   # cloth on the roll
		at = (-0.82 + (k % 3) * 0.15 + (0.075 if k == 3 else 0), 0.05, 1.075 + (0.13 if k == 3 else 0))
		C(0.075, 0.075, 0.62, "efe0c2" if k == 9 else col, (at[0], at[1] + 0.31, at[2]), (90, 0, 0), 14)
		C(0.022, 0.022, 0.72, OAK, (at[0], at[1] + 0.36, at[2]), (90, 0, 0), 8)
	for k, col in enumerate(("ff9cc6*", "8de0ff*", "ffd56b*", "b6f0a0*", "c9b6ff*")):   # bottles with something in them
		x = 1.02 + 0.13 * k if k < 4 else 1.15
		y = -0.12 if k % 2 else 0.10
		L([(0, 0), (0.05, 0), (0.058, 0.03), (0.058, 0.12), (0.02, 0.17), (0.02, 0.21), (0, 0.21)], col, (x, y, 0.995), seg=12)
		C(0.024, 0.027, 0.045, OAK, (x, y, 1.20), seg=8)
		T(0.022, 0.006, GOLD, (x, y, 1.185), seg=10)
	L([(0, 0), (0.13, 0), (0.10, 0.03), (0.02, 0.05), (0.016, 0.38), (0, 0.38)], GOLD, (0.10, 0.10, 0.995), seg=14)   # the scales
	R((-0.14, 0.10, 1.36), (0.34, 0.10, 1.39), 0.012, GOLD, 7)
	for x, z in ((-0.14, 1.36), (0.34, 1.39)):
		for a in range(3):
			t = a * TAU / 3
			R((x, 0.10, z), (x + math.cos(t) * 0.085, 0.10 + math.sin(t) * 0.085, z - 0.22), 0.003, GOLD, 4)
		L([(0, -0.03), (0.06, -0.02), (0.095, 0), (0.088, 0), (0, -0.018)], GOLD, (x, 0.10, z - 0.22), seg=16)
	for k in range(7):   # things hanging from the front bar
		x = -1.2 + k * 0.4
		R((x, -0.52, 2.44), (x, -0.52, 2.30 - 0.05 * (k % 2)), 0.005, WALNUT, 4)
		z = 2.24 - 0.05 * (k % 2)
		if k % 3 == 0:
			for j in range(5):
				R((x, -0.52, z + 0.05), (x + math.cos(j * 1.26) * 0.05, -0.52 + math.sin(j * 1.26) * 0.05, z - 0.16), 0.007, LEAF if j % 2 else "9a7fc0", 5, 0.016)
		elif k % 3 == 1:
			S(0.05, GOLD, (x, -0.52, z), (1, 1, 1.1), 12)
		else:
			L([(0, 0.05), (0.055, 0), (0, -0.09)], "9fdcff*", (x, -0.52, z), seg=6, smooth=False)
	for x, y, s in ((-1.15, 0.75, 0.50), (-0.62, 0.80, 0.42), (1.2, 0.78, 0.46)):   # crates behind
		B((s, s, s), OAK, (x, y, s / 2), bev=0.01)
		for z in (0.06, s / 2, s - 0.06):
			for t in (-1, 1):
				B((s + 0.03, 0.02, 0.09), PINE, (x, y + t * (s / 2 + 0.008), z), bev=0.006)
				B((0.02, s + 0.03, 0.09), PINE, (x + t * (s / 2 + 0.008), y, z), bev=0.006)


def caravan_ring():
	"""Stays when they have gone: stones round a black patch."""
	rng = mi.rng
	L([(0, 0.03), (0.45, 0.035), (0.70, 0.0), (0, 0)], CHAR, seg=22)
	for k in range(11):
		a = TAU * k / 11 + rng.uniform(-0.05, 0.05)
		d = 0.80 + rng.uniform(-0.03, 0.03)
		lump(math.cos(a) * d, math.sin(a) * d, 0.09, 0.21 + rng.uniform(-0.03, 0.03), ("a9a2c0", "8a84a4", "bdb7cf")[k % 3], (1.1, 0.95, 0.85))
	for k in range(9):
		a, d = k * 2.4, 0.12 + 0.05 * k
		lump(math.cos(a) * d * 0.8, math.sin(a) * d * 0.8, 0.05, 0.06, (CHAR, "5a4e52")[k % 2])


def log(a, b, r, col=BARK):
	"""Bark with furrows, and rings on both ends."""
	from mathutils import Vector
	a, b = Vector(a), Vector(b)
	n = 10
	for k in range(n):
		t = k * TAU / n
		up = (b - a).normalized()
		side = up.orthogonal().normalized()
		out = side * math.cos(t) + up.cross(side) * math.sin(t)
		R(a + out * r * 0.80 + up * 0.012 * (k % 3), b + out * r * 0.80 - up * 0.012 * ((k + 1) % 3), r * 0.31, col, 7, r * 0.29)
	R(a - up * 0.004, b + up * 0.004, r * 0.90, CUT, 18)
	for k in (0.35, 0.65):
		R(a - up * 0.007, b + up * 0.007, r * k, "c99f66" if k > 0.5 else "b98b55", 16)


def caravan_logs():
	"""What burns, and the pot over it."""
	for k in range(5):
		a = k * TAU / 5
		log((math.cos(a) * 0.52, math.sin(a) * 0.52, 0.10), (math.cos(a) * 0.04, math.sin(a) * 0.04, 0.38), 0.075, CHAR if k % 2 else BARK)
	for k in range(7):
		S(0.05, "ff8a3c*", (math.cos(k * 2.4) * 0.05 * k * 0.8, math.sin(k * 2.4) * 0.05 * k * 0.8, 0.07), (1.2, 1, 0.7), 7)
	for k in range(3):
		a = k * TAU / 3 + 0.3
		R((math.cos(a) * 1.02, math.sin(a) * 1.02, 0), (math.cos(a) * -0.06, math.sin(a) * -0.06, 1.98), 0.032, WALNUT, 8, 0.024)
	T(0.05, 0.016, "c9a24e", (0, 0, 1.86), seg=12)
	R((0, 0, 1.86), (0, 0, 1.52), 0.008, IRON, 5)
	T(0.20, 0.010, IRON, (0, 0, 1.33), (90, 0, 0), 20)
	L([(0, -0.02), (0.13, 0), (0.21, 0.09), (0.22, 0.18), (0.18, 0.27), (0.205, 0.30), (0.18, 0.30), (0.16, 0.26), (0, 0.25)], IRON, (0, 0, 1.04), seg=22)
	L([(0, 0.02), (0.165, 0.0), (0, -0.02)], "d98a4a", (0, 0, 1.285), seg=16)


def caravan_seat():
	log((-0.95, 0, 0.26), (0.95, 0, 0.26), 0.27)
	for s in (-1, 1):
		prism([(-0.26, 0), (0.26, 0), (0.16, 0.10), (-0.16, 0.10)], 0.14, WALNUT, (s * 0.62, 0, 0), (0, 0, 90))
	S(0.075, MOSS, (0.55, 0.20, 0.40), (1.4, 1, 0.5), 8)


def rug(ground, border):
	bm = bmesh.new()
	for w, d, z, col in ((3.0, 1.7, 0.012, border), (2.78, 1.48, 0.020, ground), (2.40, 1.12, 0.024, "e0b24a"), (2.32, 1.04, 0.030, ground)):
		bm = bmesh.new()
		g = [[bm.verts.new((w * (i / 10 - 0.5), d * (j / 6 - 0.5), z + 0.006 * math.sin(i * 1.3 + j) + (0.012 if i in (0, 10) else 0))) for j in range(7)] for i in range(11)]
		for i in range(10):
			for j in range(6):
				bm.faces.new((g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1]))
		keep(bm, col).modifiers.new("t", "SOLIDIFY").thickness = 0.008
	for k in range(3):
		for r, z, col in ((0.40, 0.038, "e0b24a"), (0.31, 0.044, border), (0.17, 0.050, "efe0c2")):
			L([(0, 0.004), (r, 0.0), (0, 0)], col, (-0.8 + k * 0.8, 0, z), seg=4, smooth=False)
	for k in range(9):
		for s in (-1, 1):
			L([(0, 0.004), (0.055, 0), (0, 0)], "efe0c2", (-1.24 + k * 0.31, s * 0.63, 0.036), seg=4, smooth=False)
	for s in (-1, 1):
		for k in range(24):
			R((s * 1.49, -0.82 + k * 0.0713, 0.022), (s * (1.60 + 0.015 * (k % 3)), -0.82 + k * 0.0713 + 0.01 * math.sin(k * 2), 0.010), 0.011, "efe0c2", 4, 0.006)


def caravan_rug_a():
	rug("a5354c", "8a2a40")


def caravan_rug_b():
	rug("21717b", "a5354c")


def caravan_pole():
	L([(0, 0), (0.10, 0), (0.085, 0.3), (0.075, 2.0), (0.065, 3.5), (0, 3.52)], WALNUT, seg=9)
	S(0.085, GOLD, (0, 0, 3.58), (1, 1, 1.2), 12)
	for z in (3.38, 3.42, 3.46):
		T(0.072, 0.014, "c9a24e", (0, 0, z), seg=12)
	for k in range(5):
		a = k * TAU / 5
		lump(math.cos(a) * 0.15, math.sin(a) * 0.15, 0.03, 0.09, ("a9a2c0", "8a84a4")[k % 2])


def caravan_paper():
	"""A paper lantern hung by its top, white, for the game to colour."""
	n = 18
	L([(0.05, 0)] + [(0.05 + 0.10 * math.sin(math.pi * k / n) ** 0.7 + (0.006 if k % 2 else 0), -0.30 * k / n) for k in range(1, n)] + [(0.05, -0.30)], "ffffff*", seg=18)
	for z in (0.0, -0.30):
		T(0.052, 0.009, GOLD, (0, 0, z), seg=14)
	R((0, 0, 0.05), (0, 0, 0), 0.006, IRON, 5)
	C(0.012, 0.022, 0.09, "a5354c", (0, 0, -0.41), seg=7)
	R((0, 0, -0.32), (0, 0, -0.30), 0.006, "a5354c", 5)


def caravan_sign():
	"""Its board faces -Y, the middle of it at 1.75."""
	L([(0, 0), (0.10, 0), (0.085, 0.2), (0.075, 2.25), (0.05, 2.32), (0, 2.33)], WALNUT, (0, 0.10, 0), seg=9)
	for k in range(4):
		B((1.90, 0.05, 0.185), OAK, (0.01 * (k % 2), 0, 1.47 + k * 0.187), (0, 0.3 * (-1) ** k, 0), bev=0.014)
	B((1.60, 0.03, 0.58), "efe0c2", (0, -0.040, 1.75), bev=0.004)
	for s in (-1, 1):
		B((0.07, 0.03, 0.80), WALNUT, (s * 0.86, -0.036, 1.75), bev=0.010)
		for z in (1.44, 2.06):
			S(0.018, IRON, (s * 0.86, -0.055, z), seg=8)
	for k in range(5):
		a = k * TAU / 5
		lump(math.cos(a) * 0.16, 0.10 + math.sin(a) * 0.16, 0.03, 0.10, ("a9a2c0", "8a84a4")[k % 2])


ALL = (caravan_wagon_a, caravan_wagon_b, caravan_wagon_c, caravan_lantern, caravan_snail_body, caravan_snail_neck, caravan_shell_a, caravan_shell_b,
	caravan_counter, caravan_ring, caravan_logs, caravan_seat, caravan_rug_a, caravan_rug_b, caravan_pole, caravan_paper, caravan_sign)
