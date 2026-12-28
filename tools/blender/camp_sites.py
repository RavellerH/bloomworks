"""Moira's camp on the smallest floating island (scripts/story/nest_props.gd): eleven years in one tent, kept neat.
Blender -Y is the game's +Z."""
import math

import bmesh

import craft
from make_interiors import B, C, GOLD, IRON, L, LINEN, OAK, PINE, R, S, T, WALNUT, keep

TAU = math.tau
DYED, FADED, HEM, QUILT, QUILT2, SHAWL, TWINE = "75689c", "9186b4", "e9c3cf", "4f8089", "e6d3b0", "b8566e", "cdb48a"
STONE, STONE2, SOOT, ASH = "8f8a94", "a39c9c", "3a3236", "b9b1ac"
craft.COLORS.update({c: craft.CLOTH for c in (DYED, FADED, HEM, QUILT, QUILT2, SHAWL)})
craft.COLORS.update({c: craft.STONE for c in (STONE, STONE2, ASH, SOOT)})


def cloth(where, nu, nv, col, thick=0.012):
	"""A sheet with two sides: where(u, v) for u and v from 0 to 1."""
	bm = bmesh.new()
	p = [[where(i / nu, k / nv) for k in range(nv + 1)] for i in range(nu + 1)]
	face, back = [], []
	for i in range(nu + 1):
		face.append([])
		back.append([])
		for k in range(nv + 1):
			a, b = p[max(i - 1, 0)][k], p[min(i + 1, nu)][k]
			c, d = p[i][max(k - 1, 0)], p[i][min(k + 1, nv)]
			u, v = [b[m] - a[m] for m in range(3)], [d[m] - c[m] for m in range(3)]
			n = (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])
			far = math.hypot(*n) or 1
			face[i].append(bm.verts.new([p[i][k][m] + n[m] / far * thick / 2 for m in range(3)]))
			back[i].append(bm.verts.new([p[i][k][m] - n[m] / far * thick / 2 for m in range(3)]))
	for i in range(nu):
		for k in range(nv):
			bm.faces.new((face[i][k], face[i + 1][k], face[i + 1][k + 1], face[i][k + 1]))
			bm.faces.new((back[i][k], back[i][k + 1], back[i + 1][k + 1], back[i + 1][k]))
		for k in (0, nv):
			bm.faces.new((face[i][k], back[i][k], back[i + 1][k], face[i + 1][k]))
	for k in range(nv):
		for i in (0, nu):
			bm.faces.new((face[i][k], face[i][k + 1], back[i][k + 1], back[i][k]))
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	return keep(bm, col)


HALF, TALL, WIDE = 1.36, 1.96, 1.24


def _slope(s, y, v):
	"""The tent's side: v is 0 at the ridge and 1 at the hem. It hangs between its poles and between its pegs."""
	t = y / HALF
	z = TALL - 0.07 * (1 - t * t) - (TALL - 0.06) * v
	x = WIDE * v
	pull = math.sin(v * math.pi)
	sag = pull * (0.10 + 0.035 * math.cos(t * math.pi * 2)) + 0.012 * pull * math.sin(y * 17 + v * 5)
	x += 0.05 * v ** 4 * math.cos(t * math.pi * 3)
	return (s * (x - sag * 0.84), y, z - sag * 0.54)


def _ropes(s, y):
	a = _slope(s, y, 0.985)
	peg = (s * 1.72, y * 1.10, 0.05)
	R(a, peg, 0.008, TWINE, 6)
	R((peg[0] - s * 0.03, peg[1], -0.08), (peg[0] + s * 0.05, peg[1], 0.13), 0.018, OAK, 7, 0.022)
	T(0.022, 0.006, GOLD, a, (0, 90, 0), 12)


def camp_tent():
	panels = 5
	for s in (-1, 1):
		for i in range(panels):
			a, b = -HALF + 2 * HALF * i / panels, -HALF + 2 * HALF * (i + 1) / panels
			cloth(lambda u, v: _slope(s, a + (b - a) * u, v * 0.90), 6, 16, DYED if i % 2 == 0 else FADED)
			if i:
				for k in range(12):        # the seam, sewn over
					p, q = _slope(s, a, k / 12 * 0.9), _slope(s, a, (k + 1) / 12 * 0.9)
					R([p[0] + s * 0.007, p[1], p[2] + 0.006], [q[0] + s * 0.007, q[1], q[2] + 0.006], 0.007, HEM, 6)
		cloth(lambda u, v: _slope(s, -HALF + 2 * HALF * u, 0.895 + v * 0.105), 30, 3, HEM, 0.018)
		for y in (-1.33, -0.45, 0.45, 1.33):
			_ropes(s, y)
		for y in (-1.38, 1.40):            # poles crossed over the ridge
			R((s * 1.16, y, 0.0), (-s * 0.13, y, 2.17), 0.034, WALNUT, 10, 0.027)
	# A patch, sewn on by somebody patient.
	cloth(lambda u, v: tuple(m + d for m, d in zip(_slope(1, 0.34 + 0.34 * u, 0.42 + 0.17 * v), (0.012, 0, 0.012))), 5, 5, SHAWL, 0.010)
	for k in range(5):
		for v in (0.415, 0.595):
			p = _slope(1, 0.36 + 0.075 * k, v)
			B((0.012, 0.006, 0.050), LINEN, (p[0] + 0.022, p[1], p[2] + 0.018), (0, -33, 0), 0.002)
	R((0, -1.52, TALL + 0.02), (0, 1.52, TALL + 0.02), 0.032, WALNUT, 12)
	for y in (-1.38, 1.40):
		for k in range(4):
			T(0.052, 0.009, TWINE, (0, y - 0.03 + k * 0.02, TALL + 0.02), (90, 0, 0), 14)
	# The back, and two flaps in front tied open.
	cloth(lambda u, v: ((u * 2 - 1) * (WIDE - 0.10) * v, HALF - 0.02 + 0.05 * math.sin(u * math.pi) * math.sin(v * math.pi), TALL - 0.05 - (TALL - 0.10) * v - 0.05 * math.sin(v * math.pi)), 14, 14, DYED)
	for s in (-1, 1):
		def flap(u, v):
			tight = 1 - 0.72 * math.exp(-((v - 0.62) / 0.20) ** 2)
			outer = _slope(s, -HALF, v)
			w = 0.42 * v * tight
			return (outer[0] - s * w * u, -HALF - 0.02 - 0.045 * math.sin(u * 16) * v * (1.2 - 0.6 * tight), outer[2])
		cloth(flap, 18, 18, FADED)
		p = _slope(s, -HALF, 0.62)
		T(0.075, 0.012, HEM, (p[0] - s * 0.05, p[1] - 0.02, p[2]), (0, 0, 0), 16)
	# Inside: a rush mat, a bed that has been slept in for years, and a lamp to read by.
	B((1.72, 2.36, 0.018), "c9ab74", (0, 0.05, 0.012), bev=0.006)
	for k in range(15):
		B((1.70, 0.012, 0.006), "a88a58", (0, -1.05 + k * 0.155, 0.022), bev=0.002)
	B((0.82, 1.86, 0.13), QUILT2, (0.22, 0.22, 0.09), bev=0.05, seg=4)
	for i in range(4):
		for k in range(5):
			def square(u, v):
				x, y = 0.22 + (i - 2 + u) * 0.235, -0.76 + (k + v) * 0.27
				z = 0.172 + 0.022 * math.sqrt(abs(math.sin(u * math.pi) * math.sin(v * math.pi))) + 0.014 * math.sin(x * 9 + y * 5)
				over = max(abs(x - 0.22) - 0.40, 0)
				return (x, y, max(z - over * 1.7, 0.04))
			cloth(square, 6, 6, (QUILT, QUILT2, SHAWL)[(i + k * 2) % 3], 0.02)
	cloth(lambda u, v: (0.22 + (u - 0.5) * 0.92, 0.56 + v * 0.12, 0.196 + 0.012 * math.sin(v * math.pi)), 10, 4, LINEN, 0.024)
	S(0.17, LINEN, (0.22, 0.92, 0.21), (1.75, 0.95, 0.48), 20)
	B((0.34, 0.26, 0.24), OAK, (-0.56, 0.86, 0.14), bev=0.012, seg=2)
	for k, c in enumerate(("a8324a", "1f6f78", "d98a3a")):
		B((0.21, 0.15, 0.035), c, (-0.56, 0.86, 0.28 + k * 0.037), (0, 0, k * 11 - 8), 0.005)
	R((0, -0.30, TALL - 0.05), (0, -0.30, 1.52), 0.005, IRON, 6)
	L([(0, 0), (0.075, 0), (0.080, 0.012), (0.060, 0.022), (0, 0.022)], GOLD, (0, -0.30, 1.28), seg=20)
	L([(0.050, 0.02), (0.066, 0.07), (0.058, 0.14), (0.040, 0.17), (0, 0.17)], "ffd58a*", (0, -0.30, 1.28), seg=20)
	L([(0.075, 0.17), (0.030, 0.215), (0.012, 0.235), (0, 0.235)], GOLD, (0, -0.30, 1.28), seg=20)
	for k in range(4):
		a = k * TAU / 4 + 0.4
		R((math.cos(a) * 0.072, -0.30 + math.sin(a) * 0.072, 1.29), (math.cos(a) * 0.070, -0.30 + math.sin(a) * 0.070, 1.455), 0.005, GOLD, 6)


def camp_table():
	"""A crate for a table, with a runner on it; the letter lies in front (nest_props.gd)."""
	for s in (-1, 1):
		for y in (-0.29, 0.29):
			B((0.06, 0.06, 0.56), WALNUT, (s * 0.43, y, 0.28), bev=0.008)
		for k in range(4):
			B((0.022, 0.54, 0.118), PINE if k % 2 else OAK, (s * 0.455, 0, 0.08 + k * 0.132), bev=0.006)
	for y in (-0.315, 0.315):
		for k in range(4):
			B((0.86, 0.022, 0.118), OAK if k % 2 else PINE, (0, y, 0.08 + k * 0.132), bev=0.006)
		B((0.98, 0.020, 0.055), WALNUT, (0, y * 1.05, 0.28), (0, 27, 0), 0.005)
	for k in range(5):
		B((1.05, 0.146, 0.036), PINE if k % 2 else OAK, (0, -0.30 + k * 0.150, 0.586), bev=0.007, seg=2)
	for s in (-1, 1):
		for k in range(5):
			S(0.009, IRON, (s * 0.46, -0.30 + k * 0.150, 0.604), (1, 1, 0.4), 10)
	def runner(u, v):
		y = (v - 0.5) * 1.10
		over = max(abs(y) - 0.385, 0)
		return (-0.02 + (u - 0.5) * 0.44 + 0.010 * math.sin(over * 30), math.copysign(min(abs(y), 0.392 + 0.010 * math.sin(u * 15)), y), 0.609 - over)
	cloth(runner, 14, 34, DYED, 0.007)
	for k, c in enumerate(("a8324a", "1f6f78", "d98a3a")):
		w, d, z, yaw = 0.29 - k * 0.02, 0.21 - k * 0.01, 0.635 + k * 0.050, (4, -13, 9)[k]
		B((w, d, 0.044), c, (0.36, 0.13, z), (0, 0, yaw), 0.006, 2)
		B((w - 0.018, d + 0.004, 0.030), LINEN, (0.36, 0.13, z), (0, 0, yaw), 0.002)
	L([(0, 0), (0.075, 0.004), (0.092, 0.014), (0.088, 0.018), (0, 0.012)], "f4ece0", (-0.36, 0.12, 0.604), seg=28)
	L([(0, 0), (0.030, 0), (0.054, 0.034), (0.060, 0.080), (0.055, 0.080), (0.048, 0.036), (0, 0.010)], "f4ece0", (-0.36, 0.12, 0.614), seg=28)
	L([(0, 0.060), (0.0545, 0.060)], "9c5a30", (-0.36, 0.12, 0.614), seg=28)
	T(0.024, 0.006, "f4ece0", (-0.428, 0.12, 0.655), (90, 0, 0), 14)
	T(0.0575, 0.0025, GOLD, (-0.36, 0.12, 0.694), seg=28)
	L([(0, 0), (0.034, 0), (0.036, 0.03), (0.018, 0.045), (0.018, 0.052), (0, 0.052)], "2f3f5c", (0.12, 0.24, 0.606), seg=18)
	R((0.12, 0.24, 0.64), (0.21, 0.29, 0.84), 0.004, LINEN, 6)
	cloth(lambda u, v: (0.145 + 0.075 * v + (u - 0.5) * 0.045 * math.sin(0.4 + v * 2.6), 0.254 + 0.042 * v, 0.70 + 0.165 * v), 4, 10, "e8dff0", 0.003)


def camp_fire():
	for k in range(11):
		a = k * TAU / 11
		r = 0.105 + 0.022 * math.sin(k * 5.1)
		S(r, (STONE, STONE2)[k % 2], (math.cos(a) * 0.43, math.sin(a) * 0.43, 0.045), (1.15, 0.85, 0.78 + 0.12 * math.sin(k * 3)), 9)
	L([(0, 0.030), (0.18, 0.036), (0.33, 0.014), (0.36, 0)], SOOT, seg=26)
	for k in range(13):
		a, d = k * 2.4, 0.07 + 0.016 * k
		S(0.036, ("ff8a3c*", ASH, "ffb45a*")[k % 3], (math.cos(a) * d, math.sin(a) * d, 0.040), (1.2, 0.9, 0.6), 8)
	for k in range(5):
		a = k * TAU / 5 + 0.3
		R((math.cos(a) * 0.29, math.sin(a) * 0.29, 0.05), (math.cos(a) * 0.03, math.sin(a) * 0.03, 0.15), 0.032, "5b3d2c", 9, 0.026)
		S(0.030, "ff9444*", (math.cos(a) * 0.045, math.sin(a) * 0.045, 0.142), seg=8)
	for k in range(3):
		a = k * TAU / 3 + 0.5
		R((math.cos(a) * 0.52, math.sin(a) * 0.52, 0.0), (-math.cos(a) * 0.05, -math.sin(a) * 0.05, 1.32), 0.021, IRON, 9, 0.016)
	T(0.050, 0.010, IRON, (0, 0, 1.18), seg=18)
	for k in range(9):
		T(0.021, 0.0055, IRON, (0, 0, 1.15 - k * 0.034), (90, 0, 90 * (k % 2)), 12)
	T(0.125, 0.009, IRON, (0, 0, 0.70), (90, 0, 0), 26)
	L([(0, 0), (0.13, 0), (0.172, 0.035), (0.182, 0.095), (0.160, 0.160), (0.105, 0.198), (0.098, 0.208), (0, 0.208)], "4f5f7e", (0, 0, 0.47), seg=34)
	L([(0.108, 0), (0.100, 0.018), (0.040, 0.036), (0, 0.040)], "5f7090", (0, 0, 0.676), seg=30)
	S(0.022, GOLD, (0, 0, 0.73), seg=14)
	T(0.180, 0.006, GOLD, (0, 0, 0.560), seg=34)
	for a, b, r, q in (((0.15, 0.545), (0.235, 0.590), 0.034, 0.026), ((0.235, 0.590), (0.275, 0.665), 0.026, 0.019)):
		R((a[0], 0, a[1]), (b[0], 0, b[1]), r, "4f5f7e", 12, q)
	S(0.027, "4f5f7e", (0.235, 0, 0.590), seg=12)


def camp_wood():
	for row, n in enumerate((5, 4, 3)):
		for k in range(n):
			x, z = (k - (n - 1) / 2) * 0.150, 0.075 + row * 0.128
			r = 0.070 + 0.007 * math.sin(k * 3 + row)
			L([(0, -0.27), (r, -0.27), (r * 1.04, 0), (r * 0.98, 0.27), (0, 0.27)], ("6d4a34", "7d5840")[(k + row) % 2], (x, 0.02 * math.sin(k * 7), z), (90, 0, k * 4), 12)
			for y in (-1, 1):
				L([(0, 0), (r * 0.86, 0), (r * 0.84, 0.006), (0, 0.008)], "d9b98c", (x, 0.02 * math.sin(k * 7) + y * 0.270, z), (-90 * y, 0, 0), 12)
	for s in (-1, 1):
		R((s * 0.44, 0, 0), (s * 0.47, 0, 0.50), 0.022, WALNUT, 9)


def camp_stool():
	"""A bucket, upside down, with a cushion on it. There has only ever been one."""
	L([(0, 0.02), (0.232, 0.02), (0.246, 0), (0.256, 0.004), (0.200, 0.400), (0.190, 0.410), (0, 0.396)], OAK, seg=36)
	for k in range(18):
		a = k * TAU / 18
		R((math.cos(a) * 0.2525, math.sin(a) * 0.2525, 0.01), (math.cos(a) * 0.1995, math.sin(a) * 0.1995, 0.398), 0.004, WALNUT, 6)
	for r, z in ((0.2475, 0.075), (0.2140, 0.325)):
		L([(r - 0.010, -0.020), (r + 0.006, -0.020), (r, 0.020), (r - 0.014, 0.020)], IRON, (0, 0, z), seg=36)
	last = None
	for k in range(13):
		a = -0.15 + 3.45 * k / 12
		p = (math.cos(a) * 0.262, -0.02 - math.sin(a) * 0.262, 0.030 + 0.03 * abs(math.cos(a)))
		if last:
			R(last, p, 0.006, IRON, 7)
		last = p
	S(0.205, SHAWL, (0, 0, 0.432), (1, 1, 0.22), 28)
	S(0.016, GOLD, (0, 0, 0.475), (1, 1, 0.5), 12)


def camp_line():
	"""Washing: a shawl, a cloth and two stockings."""
	def rope(x):
		return 1.55 - 0.10 * (1 - (x / 1.15) ** 2)
	for s in (-1, 1):
		R((s * 1.20, 0, -0.10), (s * 1.15, 0, 1.68), 0.030, WALNUT, 10, 0.024)
		S(0.032, WALNUT, (s * 1.15, 0, 1.69), seg=12)
		R((s * 1.15, 0, 1.55), (s * 1.62, 0, 0.03), 0.007, TWINE, 6)
		R((s * 1.60, 0, -0.06), (s * 1.66, 0, 0.12), 0.017, OAK, 7)
	for k in range(16):
		a, b = -1.15 + 2.3 * k / 16, -1.15 + 2.3 * (k + 1) / 16
		R((a, 0, rope(a)), (b, 0, rope(b)), 0.007, TWINE, 6)
	def hung(x0, wide, tall, tip, way):
		def at(u, v):
			x = x0 + (u - 0.5) * wide * (1 - 0.04 * v)
			drop = tall * (1 - tip * abs(u * 2 - 1))
			return (x, way * 0.006 + 0.035 * math.sin(u * 13 + x0) * v + 0.03 * v * v, rope(x) + 0.004 - drop * v)
		return at
	cloth(hung(-0.55, 0.86, 0.78, 0.55, 1), 24, 16, SHAWL, 0.012)
	for k in range(17):                # its fringe
		p = hung(-0.55, 0.86, 0.78, 0.55, 1)((k + 0.5) / 17, 1)
		R(p, (p[0] + 0.004, p[1] + 0.004, p[2] - 0.07), 0.006, HEM, 6, 0.003)
	cloth(hung(0.26, 0.50, 0.56, 0.0, 1), 18, 12, LINEN, 0.010)
	cloth(lambda u, v: tuple(a + b for a, b in zip(hung(0.26, 0.50, 0.56, 0.0, 1)(u, 0.80 + v * 0.07), (0, -0.008, 0))), 18, 2, QUILT, 0.008)
	for x in (0.72, 0.89):
		cloth(lambda u, v: (x + (u - 0.5) * 0.095 * (1 - 0.25 * math.sin(v * 3)) + 0.075 * max(v - 0.78, 0) / 0.22, 0.012 * math.sin(u * 6), rope(x) + 0.004 - 0.44 * v), 6, 14, FADED, 0.024)
	for x in (-0.92, -0.55, -0.18, 0.05, 0.47, 0.72, 0.89):
		B((0.016, 0.030, 0.062), PINE, (x, 0, rope(x)), bev=0.004)


ALL = (camp_tent, camp_table, camp_fire, camp_wood, camp_stool, camp_line)
