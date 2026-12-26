# Weavers' Lane, outside the old wall (scripts/town/lane_view.gd): ten row houses, no two alike, the low wall
# that everybody put a stone in, and what stands about at the top. Built by make_sites.py; fronts face -Y.
# The walls are put together from small pieces, so that a house can go up a piece at a time.
import math

import make_interiors as mi

from make_interiors import B, C, CREAM, GOLD, IRON, L, LEAF, LEAF2, OAK, PINE, PINK, R, S, STONE, T, TAU, WALNUT, WARM, light, prism

WIDE, DEEP = 5.3, 6.0
FOOT = -4.2
PALE = "fff4e0"
# wall, roof, timber, door, shutters, gable to the street, what hangs over the door
HOUSES = [
	("fbead2", "b0524a", "7a4e36", "5fa8a0", "5fa8a0", True, "clock"),
	("f6d3d6", "7d5a94", "6a4632", "f0c24a", "8a6aa8", False, "bun"),
	("dcebd2", "a8485a", "7a4e36", "c9784a", "c9784a", False, "shuttle"),
	("fff1c9", "5f6fa8", "6a4632", "d9668c", "5f6fa8", True, "boot"),
	("d6e4f2", "b0624a", "7a4e36", "8a6aa8", "f0b8a0", True, "fish"),
	("f3dcc2", "8a4a6e", "6a4632", "5f8a4a", "5f8a4a", False, "leaf"),
	("e6dbf4", "a8485a", "7a4e36", "3d5f8a", "3d5f8a", False, "moon"),
	("fbead2", "4f7a78", "6a4632", "b0524a", "b0524a", True, "key"),
	("f6d9c4", "6f5a9c", "7a4e36", "4f8a8a", "e8b04a", True, "cup"),
	("dfeee6", "b0524a", "6a4632", "d98aa8", "7d5a94", False, "star"),
]


def window(x, y, z, w, h, col, timber, out=-1, box=True, shutters=True):
	"""A window in a wall that looks along `out` (y)."""
	B((w, 0.05, h), "ffe6a8~", (x, y + out * 0.02, z), bev=0)
	for dx in (-w / 2, 0, w / 2):
		B((0.07 if dx else 0.04, 0.10, h + 0.07), PALE, (x + dx, y + out * 0.05, z), bev=0.008)
	for dz, t in ((-h / 2, 0.08), (h * 0.12, 0.04), (h / 2, 0.08)):
		B((w + 0.10, 0.11, t), PALE, (x, y + out * 0.05, z + dz), bev=0.008)
	if shutters:
		for s in (-1, 1):
			B((w * 0.44, 0.05, h + 0.04), col, (x + s * (w / 2 + w * 0.22 + 0.06), y + out * 0.06, z), bev=0.01)
			for k in range(3):
				B((w * 0.34, 0.03, 0.05), PALE, (x + s * (w / 2 + w * 0.22 + 0.06), y + out * 0.09, z - h * 0.28 + k * h * 0.28), bev=0.006)
	if box:
		B((w + 0.24, 0.24, 0.17), timber, (x, y + out * 0.17, z - h / 2 - 0.13), bev=0.015)
		n = max(4, round(w / 0.17))
		dye = mi.rng.choice((("ff9cc6", "fff4c2"), ("f06a6a", "ffd0d8"), ("c9b6ff", "fff4f8"), ("ffc45c", "fff0c0")))
		for k in range(n):
			fx = x + (k - (n - 1) / 2) * w / n * 1.05
			S(0.11, (LEAF, LEAF2)[k % 2], (fx, y + out * 0.19, z - h / 2 - 0.01), (1, 0.9, 0.7), 7)
			S(0.062, dye[k % 2], (fx + 0.02, y + out * (0.20 + 0.05 * (k % 2)), z - h / 2 + 0.09), (1, 1, 0.8), 7)


def sign(what, x, y, z):
	R((x, y, z + 0.34), (x, y - 0.72, z + 0.34), 0.020, IRON, 6)
	R((x, y, z + 0.08), (x, y - 0.40, z + 0.34), 0.013, IRON, 6)
	y -= 0.44
	for d in (-0.13, 0.13):
		R((x, y + d, z + 0.34), (x, y + d, z + 0.21), 0.008, IRON, 5)
	C(0.23, 0.23, 0.05, WALNUT, (x - 0.025, y, z), (0, 90, 0), 20)
	for s in (-1, 1):
		C(0.195, 0.195, 0.012, PALE, (x + s * 0.026 - (0.012 if s < 0 else 0), y, z), (0, 90, 0), 20)
		at = x + s * 0.045
		if what == "clock":
			T(0.12, 0.018, GOLD, (at, y, z), (0, 90, 0), 18)
			R((at, y, z), (at, y, z + 0.09), 0.010, IRON, 5)
			R((at, y, z), (at, y + 0.06, z), 0.010, IRON, 5)
		elif what == "bun":
			S(0.11, "c9843a", (at, y, z), (0.35, 1.1, 0.8), 12)
			S(0.09, "fff4e0", (at + s * 0.01, y, z + 0.035), (0.35, 1.0, 0.5), 10)
		elif what == "shuttle":
			S(0.14, OAK, (at, y, z), (0.25, 1.1, 0.36), 12)
			B((0.05, 0.13, 0.045), "d9668c", (at, y, z), bev=0.005)
		elif what == "boot":
			B((0.04, 0.08, 0.18), "8a4a3c", (at, y + 0.04, z + 0.02), bev=0.012)
			B((0.04, 0.19, 0.07), "8a4a3c", (at, y - 0.02, z - 0.08), bev=0.012)
		elif what == "fish":
			S(0.10, "5f9fb0", (at, y + 0.02, z), (0.3, 1.1, 0.62), 12)
			prism([(-0.06, -0.07), (0.05, 0.0), (-0.06, 0.07)], 0.03, "5f9fb0", (at - 0.015, y - 0.10, z), (0, 0, 90))
		elif what == "leaf":
			S(0.12, LEAF, (at, y, z), (0.25, 0.62, 1.05), 12)
			R((at + s * 0.02, y, z - 0.14), (at + s * 0.02, y, z + 0.10), 0.009, PALE, 5)
		elif what == "moon":
			for j in range(9):
				a = 0.75 + j * 0.6
				S(0.034 * (1.15 - abs(j - 4) * 0.15), GOLD, (at, y + math.cos(a) * 0.10, z + math.sin(a) * 0.10), (0.5, 1, 1), 8)
		elif what == "key":
			T(0.05, 0.016, GOLD, (at, y, z + 0.07), (0, 90, 0), 14)
			R((at, y, z + 0.02), (at, y, z - 0.13), 0.013, GOLD, 6)
			B((0.02, 0.06, 0.025), GOLD, (at, y + 0.03, z - 0.11), bev=0.003)
		elif what == "cup":
			L([(0, -0.08), (0.06, -0.08), (0.10, 0.06), (0, 0.06)], "5f6fa8", (at, y, z), seg=14, scale=(0.3, 1, 1))
			T(0.04, 0.012, "5f6fa8", (at, y - 0.11, z), (0, 90, 0), 12)
		else:
			for j in range(5):
				a = math.pi / 2 + j * TAU / 5
				S(0.05, GOLD, (at, y + math.cos(a) * 0.075, z + math.sin(a) * 0.075), (0.4, 1, 1), 8)
			S(0.055, GOLD, (at, y, z), (0.4, 1, 1), 8)


def slope(x0, x1, y0, z0, y1, z1, roof, thick=0.10):
	"""One side of a roof, in rows of tiles, from the eaves (y0, z0) up to the ridge."""
	rows = 8
	long = math.hypot(y1 - y0, z1 - z0)
	turn = math.degrees(math.atan2(z1 - z0, y1 - y0))
	r, g, b = (int(roof[i:i + 2], 16) for i in (0, 2, 4))
	for k in range(rows):
		t = (k + 0.5) / rows
		m = 1.0 + 0.10 * math.sin(k * 2.4)
		col = "%02x%02x%02x" % tuple(min(255, int(c * m)) for c in (r, g, b))
		B((x1 - x0, long / rows + 0.09, thick), col, ((x0 + x1) / 2, y0 + (y1 - y0) * t, z0 + (z1 - z0) * t + 0.05), (turn + (4 if y1 > y0 else -4), 0, 0), 0.02)


def house(n, side):
	wall, roof, timber, door, shutter, gable, what = HOUSES[n]
	w, d = WIDE / 2, DEEP / 2
	up = 2.75                      # the first floor
	top = up + 2.65                # the eaves
	hang = 0.34                    # how far the upper floor stands out over the street
	# down into the hill, and a plinth to stand on
	B((WIDE - 0.04, DEEP - 0.04, -FOOT), "a9a2b8", (0, 0, FOOT / 2), bev=0.03)
	for k in range(6):
		for j in range(2):
			B((WIDE / 6 - 0.03, 0.12, 0.24), ("bdb7cf", "b0a9c4", "c9c3d6")[(k + j) % 3], (-w + (k + 0.5) * WIDE / 6, -d - 0.02, 0.12 + 0.25 * j), bev=0.03)
	B((WIDE - 0.12, DEEP - 0.12, 0.10), OAK, (0, 0, 0.05), bev=0)
	dx = side * 1.45               # the door, on the uphill side
	wx = -side * 0.95
	# the walls, in panels between the timbers
	for y, out in ((-d + 0.10, -1), (d - 0.10, 1)):
		for k in range(4):
			B((WIDE / 4 + 0.01, 0.16, up - 0.45), wall, (-w + (k + 0.5) * WIDE / 4, y, 0.5 + (up - 0.5) / 2), bev=0)
		yy = y - hang if out < 0 else y
		for k in range(4):
			B((WIDE / 4 + 0.01, 0.16, top - up), wall, (-w + (k + 0.5) * WIDE / 4, yy, (top + up) / 2), bev=0)
		for k in range(5):
			B((0.15, 0.22, top - up), timber, (-w + 0.08 + k * (WIDE - 0.16) / 4, yy, (top + up) / 2), bev=0.015)
		for k, (a, b) in enumerate(((0, 1), (4, 3))):
			xa, xb = (-w + 0.08 + q * (WIDE - 0.16) / 4 for q in (a, b))
			R((xa, yy + out * 0.07, up + 0.14), (xb, yy + out * 0.07, up + 0.80), 0.06, timber, 4)
		B((WIDE, 0.24, 0.18), timber, (0, yy, up + 0.05), bev=0.02)
		B((WIDE, 0.24, 0.16), timber, (0, yy, top - 0.04), bev=0.02)
		for s in (-1, 1):
			B((0.17, 0.22, up), timber, (s * (w - 0.085), y, up / 2), bev=0.015)
	for s in (-1, 1):              # party walls
		B((0.14, DEEP - 0.3, up - 0.4), wall, (s * (w - 0.08), 0, 0.45 + (up - 0.4) / 2), bev=0)
		B((0.14, DEEP - 0.1, top - up), wall, (s * (w - 0.08), -hang / 2, (top + up) / 2), bev=0)
		B((0.18, DEEP, 0.16), timber, (s * (w - 0.08), -hang / 2, up + 0.05), bev=0.02)
		B((0.20, DEEP - 0.02, 0.62), "b0a9c4", (s * (w - 0.09), 0, 0.29), bev=0.03)
		B((0.18, DEEP + hang, 0.16), timber, (s * (w - 0.08), -hang / 2, top - 0.04), bev=0.02)
		for y in (-1.5, 0, 1.5):
			B((0.18, 0.15, top - up), timber, (s * (w - 0.08), y, (top + up) / 2), bev=0.015)
		for y in (-1.0, 1.0):
			B((0.18, 0.15, up - 0.5), timber, (s * (w - 0.08), y, 0.5 + (up - 0.5) / 2), bev=0.015)
		for a, b in (((-3.1, up + 0.14), (-1.5, up + 1.3)), ((2.85, up + 0.14), (1.5, up + 1.3))):
			R((s * (w - 0.05), *a), (s * (w - 0.05), *b), 0.06, timber, 4)
		for z in (0.62, up + 1.45):
			y = 0 if z < 1 else 0.75
			if z > 1:
				B((0.05, 0.80, 0.95), "ffe6a8~", (s * (w - 0.01), y, z), bev=0)
				for dy in (-0.40, 0, 0.40):
					B((0.10, 0.07 if dy else 0.04, 1.02), PALE, (s * (w + 0.01), y + dy, z), bev=0.008)
				for dz in (-0.47, 0.08, 0.47):
					B((0.11, 0.90, 0.07), PALE, (s * (w + 0.01), y, z + dz), bev=0.008)
	B((WIDE - 0.2, hang + 0.3, 0.08), OAK, (0, -d - hang / 2 + 0.1, up - 0.02), bev=0)
	for k in range(4):             # the ends of the beams that carry it
		B((0.15, hang + 0.16, 0.17), timber, (-w + 0.3 + k * (WIDE - 0.6) / 3, -d - hang / 2 + 0.02, up - 0.14), bev=0.03)
	# the roof
	rise = 2.5 if gable else 2.1
	fy, by = -d - hang, d
	if gable:
		for s in (-1, 1):
			# drawn as a slope across x: a row of tiles at a time
			rows, long = 8, math.hypot(w + 0.02, rise)
			turn = math.degrees(math.atan2(rise, w))
			r, g, b = (int(roof[i:i + 2], 16) for i in (0, 2, 4))
			for k in range(rows):
				t = (k + 0.5) / rows
				m = 1.0 + 0.10 * math.sin(k * 2.4 + s)
				col = "%02x%02x%02x" % tuple(min(255, int(c * m)) for c in (r, g, b))
				B((long / rows + 0.09, by - fy + 0.6, 0.10), col, (s * (w + 0.02) * (1 - t), (fy + by) / 2, top + rise * t + 0.05), (0, s * (turn + 4), 0), 0.02)
		for y, out in ((fy + 0.10, -1), (by - 0.10, 1)):
			prism([(-w + 0.05, top), (w - 0.05, top), (0, top + rise - 0.08)], 0.14, wall, (0, y + 0.07, 0))
			B((0.14, 0.20, rise - 0.2), timber, (0, y, top + rise / 2 - 0.1), bev=0.015)
			B((WIDE * 0.52, 0.20, 0.13), timber, (0, y, top + rise * 0.48), bev=0.015)
			for s in (-1, 1):
				R((s * (w + 0.10), y + out * 0.34, top - 0.04), (0, y + out * 0.34, top + rise + 0.06), 0.075, timber, 4)
		window(0, fy + 0.02, top + rise * 0.28, 0.72, 0.62, shutter, timber, box=False, shutters=False)
		B((0.16, by - fy + 0.64, 0.14), roof, (0, (fy + by) / 2, top + rise + 0.12), bev=0.03)
	else:
		mid = (fy + by) / 2
		slope(-w, w, fy - 0.30, top - 0.16, mid, top + rise, roof)
		slope(-w, w, by + 0.30, top - 0.16, mid, top + rise, roof)
		B((WIDE, 0.22, 0.16), roof, (0, mid, top + rise + 0.06), bev=0.04)
		for s in (-1, 1):
			prism([(fy + 0.05, top), (by - 0.05, top), (mid, top + rise - 0.06)], 0.14, wall, (s * (w - 0.08) - 0.07, 0, 0), (0, 0, 90))
		# a dormer
		x, y, z = wx * 0.4, fy + 0.95, top + 0.55
		B((1.30, 1.5, 1.05), wall, (x, y + 0.5, z + 0.45), bev=0)
		for s in (-1, 1):
			B((0.12, 0.14, 1.08), timber, (x + s * 0.62, y - 0.26, z + 0.45), bev=0.01)
			B((0.90, 1.9, 0.09), roof, (x + s * 0.38, y + 0.40, z + 1.22), (0, s * 38, 0), 0.02)
		prism([(-0.62, 0), (0.62, 0), (0, 0.50)], 0.08, wall, (x, y - 0.22, z + 0.97))
		window(x, y - 0.27, z + 0.45, 0.74, 0.70, shutter, timber, shutters=False)
	# a chimney, with a pot
	cx, cy = -side * (w - 0.55), d - 1.4
	B((0.62, 0.62, rise + 1.0), "b5736a", (cx, cy, top + (rise + 1.0) / 2 - 0.1), bev=0.02)
	B((0.76, 0.76, 0.14), "8f8aa6", (cx, cy, top + rise + 0.92), bev=0.02)
	L([(0.13, 0), (0.17, 0.05), (0.13, 0.34), (0.16, 0.38), (0.10, 0.38)], "c46a4f", (cx, cy, top + rise + 0.98), seg=12)
	# the door
	front = -d + 0.02
	B((1.02, 0.10, 1.72), door, (dx, front - 0.02, 0.18 + 0.86), bev=0.02)
	C(0.51, 0.51, 0.10, door, (dx, front + 0.03, 1.90), (90, 0, 0), 24)
	for k in (-1, 0, 1):
		B((0.025, 0.02, 1.95), timber, (dx + k * 0.25, front - 0.078, 1.16), bev=0)
	for s in (-1, 1):
		B((0.15, 0.20, 1.76), "cfc8dc", (dx + s * 0.59, front - 0.04, 0.18 + 0.88), bev=0.02)
	for k in range(7):
		a = math.pi * (k + 0.5) / 7
		B((0.26, 0.20, 0.16), ("cfc8dc", "b9b2cc")[k % 2], (dx + math.cos(a) * 0.60, front - 0.04, 1.90 + math.sin(a) * 0.60), (0, 90 - math.degrees(a), 0), 0.02)
	S(0.17, "ffe6a8~", (dx, front - 0.07, 1.92), (1, 0.25, 1), 14)
	S(0.045, GOLD, (dx - side * 0.36, front - 0.11, 1.10), seg=10)
	T(0.06, 0.012, GOLD, (dx, front - 0.10, 1.48), (90, 0, 0), 14)
	B((1.5, 0.80, 0.18), "b0a9c4", (dx, -d - 0.38, 0.09), bev=0.03)
	B((1.8, 1.10, 2.4), "a39cb8", (dx, -d - 0.40, -1.2), bev=0.03)
	# a lantern beside it, that somebody lights
	lx = dx - side * 0.86
	R((lx, front, 2.12), (lx, front - 0.30, 2.16), 0.016, IRON, 6)
	B((0.17, 0.17, 0.24), WARM, (lx, front - 0.30, 1.94), bev=0.02)
	C(0.15, 0.02, 0.12, IRON, (lx, front - 0.30, 2.06), seg=8)
	B((0.20, 0.20, 0.03), IRON, (lx, front - 0.30, 1.81), bev=0.006)
	# windows, before and behind
	window(wx, front - 0.02, 1.52, 1.26, 1.16, shutter, timber)
	for x in (-1.32, 1.32):
		window(x, fy, up + 1.42, 0.78, 1.02, shutter, timber, box=x * side > 0 or n % 2 == 0)
		window(x, d - 0.02, up + 1.42, 0.78, 1.02, shutter, timber, 1, box=False)
	window(-side * 1.2, d - 0.02, 1.55, 0.9, 1.0, shutter, timber, 1)
	B((0.95, 0.10, 1.95), door, (side * 1.2, d, 1.1), bev=0.02)
	B((1.3, 0.9, 2.6), "a39cb8", (side * 1.2, d + 0.36, -1.18), bev=0.03)
	sign(what, side * (w - 0.35), -d - hang, up + 0.62)
	# something by the door: a tub, or a climber
	if n % 3 == 0:
		for k in range(11):
			t = k / 10
			x = -side * (w - 0.22) + 0.10 * math.sin(k * 1.7)
			S(0.17, (LEAF, LEAF2)[k % 2], (x, -d - 0.06, 0.3 + 2.3 * t), (1.1, 0.5, 0.95), 7)
			if k % 2:
				S(0.075, (PINK, "fff4f8")[k // 2 % 2], (x + 0.06, -d - 0.16, 0.36 + 2.3 * t), (1, 0.7, 1), 7)
		B((0.5, 0.4, 0.3), "a39cb8", (-side * (w - 0.3), -d - 0.2, 0.15), bev=0.04)
	elif n % 3 == 1:
		x = wx
		L([(0, 0), (0.24, 0), (0.30, 0.36), (0.26, 0.40), (0, 0.36)], "c46a4f", (x, -d - 0.42, 0.0), seg=14)
		S(0.30, LEAF, (x, -d - 0.42, 0.62), (1, 1, 1.05), 10)
		for k in range(7):
			a = k * TAU / 7
			S(0.055, "fff4c2", (x + math.cos(a) * 0.25, -d - 0.42 + math.sin(a) * 0.25, 0.68 + 0.08 * math.sin(k * 2.3)), seg=7)
		B((0.9, 0.9, 2.4), "a39cb8", (x, -d - 0.40, -1.2), bev=0.03)


def _house(n, side):
	def fn():
		house(n, side)
	fn.__name__ = f"row_{n}"
	return fn


ROW = [_house(n, 1 if n % 2 == 0 else -1) for n in range(10)]
STONES = 14


def stone_wall():
	"""The wall that everybody has a stone in, but for hers. The faces with a mark on are 0.5 apart (STONES)."""
	for k in range(STONES):
		if k == 6:
			continue
		x = (k % 7 - 3) * 0.56
		z = 0.24 + 0.40 * (k // 7)
		B((0.53, 0.46, 0.37), ("c9c3d6", "bdb7cf", "d4cbdc", "b0a9c4")[(k * 3) % 4], (x, 0, z), (mi.rng.uniform(-1, 1), 0, mi.rng.uniform(-1.5, 1.5)), 0.05, 2)
	B((4.3, 0.62, 0.9), "9a93ae", (0, 0, -0.42), bev=0.05)
	for k in range(5):
		S(0.12, ("7fae63", "5f8a4a")[k % 2], (-2.0 + k * 0.98, -0.24, 0.04), (1.7, 0.7, 0.6), 7)


def stone_hers():
	B((0.53, 0.46, 0.37), "efe6f4", (0, 0, 0), bev=0.05, seg=2)


def plot():
	"""Four pegs and a string: kept for somebody."""
	for x in (-2.4, 2.4):
		for y in (-2.7, 2.7):
			B((0.07, 0.07, 1.6), PINE, (x, y, -0.2), bev=0.01)
			B((0.09, 0.03, 0.10), "f4b6cf", (x, y - 0.03, 0.46), bev=0.004)


def lane_well():
	C(1.0, 0.95, 0.72, "bdb7cf", seg=14)
	T(0.92, 0.10, "cfc8dc", (0, 0, 0.74), seg=20)
	C(0.80, 0.80, 0.02, "8fc8e0", (0, 0, 0.60), seg=20)
	for k in range(14):
		a = k * TAU / 14
		B((0.30, 0.10, 0.20), ("cfc8dc", "a9a2b8")[k % 2], (math.cos(a) * 0.98, math.sin(a) * 0.98, 0.18 + 0.24 * (k % 2)), (0, 0, math.degrees(a) + 90), 0.03)
	for s in (-1, 1):
		B((0.12, 0.12, 2.1), WALNUT, (s * 0.92, 0, 1.45), bev=0.02)
		B((1.0, 1.7, 0.07), "8a6aa8", (s * 0.42, 0, 2.62), (0, s * 32, 0), 0.02)
	R((-1.0, 0, 1.85), (1.0, 0, 1.85), 0.06, OAK, 10)
	R((0, 0, 1.85), (0, 0, 1.12), 0.012, "e8d8b0", 5)
	L([(0, 0), (0.15, 0), (0.19, 0.28), (0, 0.24)], OAK, (0, 0, 0.84), seg=12)
	B((3.4, 3.4, 2.2), "a39cb8", (0, 0, -1.08), bev=0.05)


def rope_swing():
	for x in (-1.5, 1.5):
		R((x, -0.55, 0), (x, 0, 2.5), 0.06, WALNUT, 8)
		R((x, 0.55, 0), (x, 0, 2.5), 0.06, WALNUT, 8)
	R((-1.7, 0, 2.5), (1.7, 0, 2.5), 0.065, OAK, 10)
	for x in (-0.95, 0.35):
		for s in (0, 0.6):
			R((x + s, 0, 2.5), (x + s, 0, 0.55), 0.012, "e8d8b0", 5)
		B((0.72, 0.28, 0.05), ("d9668c", "5fa8a0")[x > 0], (x + 0.3, 0, 0.54), bev=0.015)


def hopscotch():
	for k, (x, y) in enumerate(((0, 0), (0, 0.62), (-0.32, 1.24), (0.32, 1.24), (0, 1.86), (-0.32, 2.48), (0.32, 2.48), (0, 3.10))):
		B((0.60, 0.58, 0.5), ("f4c6d6", "cfe6d8", "fff0c0", "d6cff0")[k % 4], (x, y - 1.5, -0.22), bev=0.02)


def snail_slide():
	"""A stone snail to climb up the back of, and slide down in front."""
	S(0.95, "d6a8c4", (0, 0.3, 0.95), (0.62, 1.0, 1.0), 18)
	for k in range(16):
		a, r = k * 0.62, 0.86 - k * 0.048
		for s in (-1, 1):
			S(0.085, "fff0d8", (s * (0.36 + 0.24 * (1 - r)), 0.3 + math.cos(a) * r, 0.95 + math.sin(a) * r), seg=7)
	S(0.42, "f3dcc2", (0, -1.25, 0.38), (0.9, 1.5, 0.75), 14)
	S(0.34, "f3dcc2", (0, -1.75, 0.78), (0.9, 0.9, 1.0), 14)
	for s in (-1, 1):
		R((s * 0.13, -1.85, 1.0), (s * 0.20, -1.95, 1.42), 0.035, "f3dcc2", 7)
		S(0.075, IRON, (s * 0.20, -1.95, 1.45), seg=9)
	for k in range(4):
		B((0.7, 0.30, 0.36 * (k + 1)), "bdb7cf", (0, 2.3 - 0.34 * k, 0.18 * (k + 1)), bev=0.03)


ALL = (*ROW, stone_wall, stone_hers, plot, lane_well, rope_swing, hopscotch, snail_slide)
