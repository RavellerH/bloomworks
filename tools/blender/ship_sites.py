"""What still stands on the deck of the white ship (scripts/world/undercloud.gd): the wheel, the lamp by the
door, and the horn that she spoke with. Three things that anybody could have looked at. Blender -Y is the game's +Z."""
import math

import bmesh
from mathutils import Vector

import craft
from make_interiors import B, C, GOLD, L, LEAF2, MOSS, OAK, R, S, T, WALNUT, keep

TAU = math.tau
PALE, PALE2, BAND, BAND2, WAX, STAIN = "d8d2c4", "beb7a8", "a5526a", "c98a9a", "f3e6cd", "6f8f7c"
craft.COLORS.update({PALE: craft.STONE, PALE2: craft.STONE, BAND: craft.CLOTH, BAND2: craft.CLOTH, WAX: craft.MATTE, STAIN: craft.METAL})


def foot(r):
	"""A stepped round foot, pale like the ship, with what has grown on it since."""
	L([(0, 0), (r, 0), (r, 0.07), (r * 0.86, 0.11), (r * 0.84, 0.17), (r * 0.62, 0.22), (r * 0.44, 0.24), (0, 0.24)], PALE, seg=20)
	T(r * 0.85, 0.018, GOLD, (0, 0, 0.115), seg=28)
	for a, s, col in ((0.6, 0.11, MOSS), (2.5, 0.14, LEAF2), (4.1, 0.09, MOSS)):
		S(s, col, (math.cos(a) * r * 0.86, math.sin(a) * r * 0.86, 0.10), (1.2, 1, 0.55), 7)


def ship_helm():
	foot(0.52)
	L([(0, 0.2), (0.20, 0.2), (0.15, 0.34), (0.12, 0.62), (0.14, 0.95), (0.19, 1.04), (0.19, 1.12), (0, 1.12)], PALE, (0, 0.16, 0), seg=14)
	T(0.145, 0.018, GOLD, (0, 0.16, 0.95), seg=20)
	B((0.30, 0.30, 0.34), OAK, (0, 0.16, 1.27), bev=0.04, seg=2)
	z, turn = 1.30, 0.42
	R((0, 0.10, z), (0, -0.16, z), 0.055, GOLD, 12)
	for t, minor, col in ((0.56, 0.042, OAK), (0.605, 0.013, GOLD), (0.515, 0.013, GOLD)):
		T(t, minor, col, (0, -0.10, z), (90, 0, 0), 40)
	L([(0, -0.07), (0.13, -0.07), (0.15, -0.03), (0.15, 0.03), (0.10, 0.08), (0, 0.10)], WALNUT, (0, -0.10, z), (90, 0, 0), 18)
	T(0.10, 0.012, GOLD, (0, -0.185, z), (90, 0, 0), 20)
	for k in range(8):
		a = turn + k * TAU / 8
		c, s = math.cos(a), math.sin(a)
		at = lambda r: (c * r, -0.10, z + s * r)
		R(at(0.12), at(0.34), 0.022, OAK, 8, 0.032)
		R(at(0.34), at(0.54), 0.032, OAK, 8, 0.022)
		R(at(0.58), at(0.68), 0.020, OAK, 8, 0.034)
		R(at(0.68), at(0.80), 0.034, OAK, 8, 0.024)
		S(0.026, GOLD, at(0.805), seg=10)
	# Tied hard over: one low spoke to a cleat on the foot, with strips of a blanket, and then tied again.
	a = turn + 6 * TAU / 8 + TAU / 16 * 0
	c, s = math.cos(a), math.sin(a)
	hold = Vector((c * 0.62, -0.10, z + s * 0.62))
	cleat = Vector((0.42, -0.20, 0.30))
	R((0.40, -0.18, 0.10), tuple(cleat), 0.035, GOLD, 8)
	R((0.32, -0.20, 0.30), (0.52, -0.20, 0.30), 0.030, GOLD, 10)
	for i, (off, col) in enumerate(((-0.030, BAND), (0.0, BAND2), (0.030, BAND))):
		p, q = hold + Vector((off, -0.02 * i, 0)), cleat + Vector((off * 1.6, 0, 0))
		last = p
		for k in range(1, 11):
			t = k / 10
			on = p.lerp(q, t) + Vector((math.sin(t * 13 + i * 2.1) * 0.016, math.cos(t * 13 + i * 2.1) * 0.016, 0))
			R(tuple(last), tuple(on), 0.017, col, 7)
			last = on
	for k in range(5):
		T(0.040, 0.013, BAND if k % 2 else BAND2, tuple(hold + Vector((c, 0, s)) * (k - 2) * 0.024), (0, math.degrees(math.pi / 2 - a), 0), 14)
	for k in range(4):
		T(0.040, 0.013, BAND2 if k % 2 else BAND, tuple(cleat + Vector((0.030 * (k - 1.5), 0, 0))), (0, 90, 0), 14)
	for on, way in ((hold + Vector((0.02, -0.05, 0.0)), -1), (cleat + Vector((0, -0.05, 0.02)), 1), (cleat + Vector((0.03, -0.055, 0.09)), -1)):
		S(0.040, BAND, tuple(on), (1.25, 0.9, 0.95), 12)
		for side in (-1, 1):
			R(tuple(on), tuple(on + Vector((0.10 * side, -0.03, -0.10 - 0.03 * way * side))), 0.012, BAND2 if side > 0 else BAND, 6, 0.018)


def ship_lamp():
	foot(0.34)
	L([(0, 0.2), (0.09, 0.2), (0.06, 0.32), (0.05, 1.2), (0.055, 2.1), (0.08, 2.16), (0.05, 2.22), (0, 2.26)], PALE, seg=12)
	for h in (0.34, 1.2, 2.1):
		T(0.062, 0.014, GOLD, (0, 0, h), seg=16)
	last = (0, 0, 2.12)
	for k in range(1, 13):
		a = math.pi * k / 12
		on = (0, -0.24 + 0.24 * math.cos(a), 2.12 + 0.26 * math.sin(a))
		R(last, on, 0.022, GOLD, 8)
		last = on
	at = (0, -0.48, 0)
	T(0.035, 0.009, GOLD, (0, -0.48, 2.085), (90, 0, 0), 14)
	L([(0, 2.06), (0.03, 2.05), (0.05, 2.0), (0.15, 1.95), (0.17, 1.91), (0, 1.91)], GOLD, at, seg=8, smooth=False)
	for k in range(8):
		a = (k + 0.5) * TAU / 8
		R((math.cos(a) * 0.150, -0.48 + math.sin(a) * 0.150, 1.91), (math.cos(a) * 0.150, -0.48 + math.sin(a) * 0.150, 1.55), 0.009, GOLD, 6)
	L([(0.141, 1.55), (0.141, 1.91), (0.137, 1.91), (0.137, 1.55)], "dff0ee~", at, (0, 0, 22.5), 8, smooth=False)
	L([(0, 1.47), (0.07, 1.48), (0.16, 1.52), (0.17, 1.55), (0, 1.55)], GOLD, at, seg=8, smooth=False)
	L([(0, 1.55), (0.085, 1.55), (0.075, 1.565), (0.052, 1.572), (0.046, 1.60), (0.040, 1.606), (0, 1.595)], WAX, at, seg=14)   # it burned right down
	for a, r in ((0.4, 0.09), (2.0, 0.10), (4.4, 0.085)):
		S(0.024, WAX, (math.cos(a) * r, -0.48 + math.sin(a) * r, 1.555), (1.4, 1, 0.4), 8)
	R((0, -0.48, 1.595), (0.004, -0.48, 1.622), 0.004, "35292c", 5)


def ship_horn():
	foot(0.44)
	L([(0, 0.2), (0.11, 0.2), (0.075, 0.34), (0.065, 0.78), (0.10, 0.86), (0, 0.88)], PALE, (0, 0.10, 0), seg=12)
	T(0.075, 0.015, GOLD, (0, 0.10, 0.78), seg=18)
	for x in (-0.13, 0.13):
		R((x * 0.4, 0.10, 0.84), (x, 0.10, 1.08), 0.022, GOLD, 8)
	T(0.13, 0.020, GOLD, (0, 0.10, 1.16), (76, 0, 0), 22)

	def ring(t):
		"""Along her: where the middle is, and how wide."""
		return Vector((0, 0.72 - 1.55 * t, 1.02 + 0.36 * t)), 0.045 + 0.05 * t + 0.42 * t ** 5
	bm = bmesh.new()
	n, seg = 26, 44
	rows = []
	for i in range(n + 1):
		mid, r = ring(i / n)
		rows.append([bm.verts.new((mid.x + math.cos(k * TAU / seg) * r, mid.y + math.sin(k * TAU / seg) * r * 0.22, mid.z + math.sin(k * TAU / seg) * r * 0.97)) for k in range(seg)])
	for i in range(n):
		for k in range(seg):
			off = (k - 12.5 + 2.0 * math.sin(i * 2.3) + 1.1 * math.sin(i * 4.1)) # the crack runs crooked, and widens
			if i > 9 and abs(off) < 0.6 + (i - 9) * 0.17:
				continue
			bm.faces.new((rows[i][k], rows[i][(k + 1) % seg], rows[i + 1][(k + 1) % seg], rows[i + 1][k]))
	ob = keep(bm, GOLD)
	m = ob.modifiers.new("s", "SOLIDIFY")
	m.thickness = 0.014
	for t, w in ((0.06, 0.016), (0.40, 0.014), (0.62, 0.016)):
		mid, r = ring(t)
		T(r + 0.004, w, STAIN, tuple(mid), (77, 0, 0), 26)
	L([(0.02, -0.06), (0.06, -0.06), (0.065, -0.045), (0.035, 0.0), (0.035, 0.05), (0.02, 0.05)], GOLD, tuple(ring(0)[0]), (77, 0, 0), 14)
	# And the piece that came out of it, set down on the foot by somebody.
	bm = bmesh.new()
	pts = [(-0.13, 0, 0), (-0.05, 0.03, 0.30), (0.02, 0.05, 0.40), (0.06, 0.03, 0.22), (0.15, 0, 0.03), (0.02, -0.02, -0.03)]
	bm.faces.new([bm.verts.new(p) for p in pts])
	ob = keep(bm, GOLD, (0.30, -0.34, 0.06), (-24, 8, 20))
	m = ob.modifiers.new("s", "SOLIDIFY")
	m.thickness = 0.014


ALL = (ship_helm, ship_lamp, ship_horn)
