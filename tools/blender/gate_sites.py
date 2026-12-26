# The Moon Gate's stonework (gate_props.gd): the arch the rings turn in, its towers, and what comes back to
# it as Moonwell gives it warmth. The middle of the rings' foot is at the origin; the front faces -Y.
import math

from make_interiors import B, C, GOLD, L, LEAF, LEAF2, MOSS, R, S, T, TAU

PALE, GREY, DEEP, WARM = "d9d0dc", "bdb2c6", "8f86a6", "e9dfe0"
BLUE, NIGHT, SKY = "5f86d8", "3f4f9c", "9fdcff*"
HIGH = 8.7          # the middle of the rings
OPEN = 9.75         # they turn inside this


def _round(a, r, z=0.0):
	return (math.cos(a) * r, math.sin(a) * r, z)


def _stones(cx, cy, r, z0, z1, count, rows, cols=(PALE, GREY, WARM)):
	"""A round wall in courses."""
	h = (z1 - z0) / rows
	C(r - 0.10, r - 0.10, z1 - z0, DEEP, (cx, cy, z0), seg=24)
	for row in range(rows):
		for k in range(count):
			a = (k + 0.5 * (row % 2)) * TAU / count
			B((0.26, 2 * r * math.sin(math.pi / count) - 0.03, h - 0.03), cols[(k * 5 + row * 3) % 7 % 3], (cx + math.cos(a) * (r - 0.09), cy + math.sin(a) * (r - 0.09), z0 + h * (row + 0.5)), (0, 0, math.degrees(a)), bev=0.035)


def _band(cx, cy, r, z, h=0.34, col=PALE):
	L([(0, 0), (r, 0), (r + 0.16, h * 0.3), (r + 0.16, h * 0.7), (r + 0.04, h), (0, h)], col, (cx, cy, z), seg=28)


def _spire(cx, cy, r, z, h):
	L([(r + 0.34, 0), (r + 0.30, 0.10), (r * 0.62, h * 0.32), (r * 0.30, h * 0.66), (0.05, h), (0, h)], BLUE, (cx, cy, z), seg=20)
	for k in range(10):
		a = k * TAU / 10
		R((cx + math.cos(a) * (r + 0.31), cy + math.sin(a) * (r + 0.31), z + 0.08), (cx + math.cos(a) * r * 0.63, cy + math.sin(a) * r * 0.63, z + h * 0.32), 0.035, NIGHT, 5)
	L([(r + 0.38, 0), (r + 0.42, 0.10), (r + 0.38, 0.20), (r + 0.26, 0.20)], GOLD, (cx, cy, z - 0.06), seg=28)
	R((cx, cy, z + h - 0.1), (cx, cy, z + h + 0.9), 0.05, GOLD, 8, 0.015)
	S(0.17, GOLD, (cx, cy, z + h + 0.1))
	S(0.11, GOLD, (cx, cy, z + h + 0.42))


def _window(cx, cy, r, z, a, h=1.5, w=0.52):
	x, y = cx + math.cos(a) * (r + 0.03), cy + math.sin(a) * (r + 0.03)
	d = math.degrees(a) + 90
	B((w + 0.30, 0.24, h + 0.2), WARM, (x, y, z), (0, 0, d), bev=0.05)
	C(w / 2 + 0.15, w / 2 + 0.15, 0.24, WARM, (x - math.cos(a) * 0.12, y - math.sin(a) * 0.12, z + h / 2 + 0.05), (90, 0, d), seg=18)
	x, y = x + math.cos(a) * 0.09, y + math.sin(a) * 0.09
	B((w, 0.12, h), NIGHT, (x, y, z), (0, 0, d), bev=0.01)
	C(w / 2, w / 2, 0.12, NIGHT, (x - math.cos(a) * 0.06, y - math.sin(a) * 0.06, z + h / 2), (90, 0, d), seg=16)


def _tower(cx, cy, r, tall, spire, windows=()):
	_band(cx, cy, r + 0.30, 0, 0.7, DEEP)
	_band(cx, cy, r + 0.10, 0.7, 0.4, GREY)
	_stones(cx, cy, r, 1.0, tall, 13 if r > 1.4 else 9, max(int(tall / 0.75), 2))
	for z in (tall * 0.40, tall * 0.72):
		_band(cx, cy, r, z, 0.26)
	_band(cx, cy, r + 0.12, tall - 0.1, 0.5, WARM)
	for k in range(12):   # what holds the parapet out
		a = k * TAU / 12
		B((0.34, 0.22, 0.5), GREY, (cx + math.cos(a) * (r + 0.13), cy + math.sin(a) * (r + 0.13), tall - 0.28), (0, 0, math.degrees(a)), bev=0.05)
	for z, a in windows:
		_window(cx, cy, r, z, a)
	_spire(cx, cy, r, tall + 0.4, spire)


def _arch(r0, r1, deep, count, cols, y=0.0):
	"""Wedge stones over the opening, springing at the middle of the rings."""
	rm, wide = (r0 + r1) / 2, (r1 - r0)
	for k in range(count):
		a = math.pi * (k + 0.5) / count
		long = 2 * r1 * math.sin(math.pi / count / 2) - 0.03
		B((wide, deep + (0.10 if k % 2 else 0.0), long), cols[k % len(cols)], (math.cos(a) * rm, y, HIGH + math.sin(a) * rm), (0, -math.degrees(a), 0), bev=0.05)


def gate_arch():
	for sx in (-1, 1):
		x = sx * (OPEN + 1.55)
		B((3.9, 4.0, 0.7), DEEP, (x, 0, 0.35), bev=0.08)      # the pillar: foot, stones, a panel, a head
		B((3.5, 3.6, 0.5), GREY, (x, 0, 0.92), bev=0.08)
		for row in range(9):
			z = 1.17 + row * 0.76
			for k in range(2):
				w = (1.9, 1.2)[(row + k) % 2]
				at = x + (-0.62 if (k == 0) == (row % 2 == 0) else 0.95) * (1 if k == 0 or row % 2 == 0 else 1)
				at = x + ((-0.60, 0.95) if row % 2 == 0 else (-0.95, 0.60))[k]
				B((w - 0.03, 3.1, 0.73), (PALE, GREY, WARM)[(row * 2 + k) % 3], (at, 0, z + 0.38), bev=0.05)
		B((3.5, 3.5, 0.42), WARM, (x, 0, HIGH - 0.45), bev=0.08)
		B((3.8, 3.8, 0.26), GOLD, (x, 0, HIGH - 0.13), bev=0.05)
		for sy in (-1, 1):   # a night-blue niche in either face, with a moon in it
			B((1.5, 0.12, 4.6), WARM, (x, sy * 1.58, 4.4), bev=0.04)
			B((1.16, 0.12, 4.2), NIGHT, (x, sy * 1.63, 4.4), bev=0.03)
			for k in range(12):
				a, b = math.radians(55 + k * 21), math.radians(76 + k * 21)
				w = 0.02 + 0.055 * math.sin(math.pi * (k + 0.5) / 12)
				R((x + math.cos(a) * 0.36, sy * 1.71, 5.3 + math.sin(a) * 0.36), (x + math.cos(b) * 0.36, sy * 1.71, 5.3 + math.sin(b) * 0.36), w, GOLD, 8)
			for k in range(3):
				S(0.07, GOLD, (x, sy * 1.70, 3.9 - k * 0.55), (1, 0.5, 1.6), 8)
	_arch(OPEN, OPEN + 0.34, 2.5, 34, (GOLD,))
	_arch(OPEN + 0.34, OPEN + 2.3, 3.0, 25, (PALE, GREY, WARM))
	_arch(OPEN + 2.3, OPEN + 2.75, 3.5, 29, (WARM, PALE))
	for sy in (-1, 1):   # the months, along the arch
		for k in range(1, 12):
			a = math.pi * k / 12
			if k == 6:
				continue
			C(0.42, 0.42, 0.10, GOLD, (math.cos(a) * (OPEN + 1.32), sy * 1.55 - 0.05 * sy, HIGH + math.sin(a) * (OPEN + 1.32)), (90, 0, 0), seg=20)
			C(0.33, 0.33, 0.14, NIGHT, (math.cos(a) * (OPEN + 1.32), sy * 1.60 + 0.07, HIGH + math.sin(a) * (OPEN + 1.32)), (90, 0, 0), seg=18)
			t = (k - 6) / 6
			S(0.20, "ffe9b0", (math.cos(a) * (OPEN + 1.32) + 0.11 * t, sy * 1.70, HIGH + math.sin(a) * (OPEN + 1.32)), (1 - abs(t) * 0.55, 0.25, 1), 12)
	top = HIGH + OPEN + 1.5      # the keystone, and the shield on it
	B((2.5, 3.9, 3.5), WARM, (0, 0, top), bev=0.12)
	B((2.9, 4.2, 0.4), GOLD, (0, 0, top + 1.8), bev=0.08)
	for sy in (-1, 1):
		B((1.75, 0.3, 1.75), GOLD, (0, sy * 2.0, top + 0.1), (0, 45, 0), bev=0.08)
		B((1.45, 0.3, 1.45), NIGHT, (0, sy * 2.07, top + 0.1), (0, 45, 0), bev=0.06)
	L([(0.95, 0), (1.0, 0.12), (0.55, 0.9), (0.16, 2.3), (0, 3.1)], BLUE, (0, 0, top + 2.0), seg=8, smooth=False)
	R((0, 0, top + 4.9), (0, 0, top + 6.0), 0.06, GOLD, 8, 0.02)
	front, back = -math.pi / 2, math.pi / 2
	for sx in (-1, 1):
		_tower(sx * 14.6, 0.6, 1.75, 14.2, 6.4, [(z, a) for z in (4.2, 8.4, 11.8) for a in (front, back, 0 if sx > 0 else math.pi)])
		for k in range(7):   # ivy, from three hundred years of standing there
			a = (front if k % 2 else back) + (k - 3) * 0.16
			S(0.42 - k * 0.03, (LEAF, LEAF2, MOSS)[k % 3], (sx * 14.6 + math.cos(a) * 1.84, 0.6 + math.sin(a) * 1.84, 1.2 + k * 0.62), (1, 1, 1.25), 9)
		for k in range(6):
			S(0.34, (MOSS, LEAF)[k % 2], (sx * (OPEN + 0.2 + k * 0.62), -2.0 + 0.1 * (k % 2), 0.3), (1.4, 1, 0.8), 8)


def gate_turrets():
	"""What is built again once there's warmth to spare: smaller towers before and behind, and the walls between."""
	front, back = -math.pi / 2, math.pi / 2
	for sx in (-1, 1):
		for y, tall, r in ((-5.6, 7.4, 1.15), (6.6, 9.6, 1.25)):
			_tower(sx * 14.4, y, r, tall, 3.9, [(z, a) for z in (tall * 0.55,) for a in (front, back, 0 if sx > 0 else math.pi)])
		for y0, y1, h in ((-4.6, -1.2, 4.4), (2.4, 5.5, 5.2)):
			long = y1 - y0
			for row in range(int(h / 0.7)):
				for k in range(3):
					B((0.8, long / 3 - 0.03, 0.67), (PALE, GREY, WARM)[(row + k) % 3], (sx * 14.5, y0 + long * (k + 0.5) / 3, 0.35 + row * 0.7), bev=0.04)
			B((1.1, long, 0.24), WARM, (sx * 14.5, (y0 + y1) / 2, int(h / 0.7) * 0.7 + 0.1), bev=0.05)


def gate_basins():
	for sx in (-1, 1):
		x, y = sx * 7.6, -5.6
		L([(0, 0), (1.75, 0), (1.82, 0.16), (1.62, 0.26), (1.66, 0.62), (1.80, 0.70), (1.80, 0.80), (1.46, 0.80), (1.42, 0.40), (0, 0.40)], PALE, (x, y, 0), seg=28)
		for k in range(8):
			a = k * TAU / 8
			S(0.09, GOLD, (x + math.cos(a) * 1.70, y + math.sin(a) * 1.70, 0.46), (1, 1, 1), 8)
		C(1.44, 1.44, 0.04, "6fb4ee*", (x, y, 0.58), seg=28)
		for k in range(4):
			T(0.35 + k * 0.29, 0.018, "d8f4ff*", (x, y, 0.625), seg=28)


def gate_crystals():
	"""The blue in the basins, and the one that hangs under the keystone."""
	for sx in (-1, 1):
		x, y = sx * 7.6, -5.6
		for k in range(7):
			a, r = k * 2.4, 0 if k == 0 else 0.42 + 0.06 * k
			h = 2.9 if k == 0 else 0.9 + 0.23 * (k % 4)
			w = 0.30 if k == 0 else 0.17
			L([(0, 0), (w, h * 0.12), (w * 0.86, h * 0.68), (0, h)], ("bfe9ff*", "8fc8ff*", "d6d0ff*")[k % 3], (x + math.cos(a) * r, y + math.sin(a) * r, 0.5), (math.sin(a) * -14 if k else 0, math.cos(a) * 14 if k else 0, k * 31), 6, smooth=False)


def gate_heart():
	L([(0, -1.35), (0.46, 0), (0, 1.35)], "c6ecff*", seg=6, smooth=False)
	for k in range(4):
		a = k * TAU / 4 + 0.4
		L([(0, -0.42), (0.13, 0), (0, 0.42)], "a4c8ff*", _round(a, 0.85), seg=6, smooth=False)


def gate_lights():
	"""The windows with somebody in, and the lamps along the walk."""
	front, back = -math.pi / 2, math.pi / 2
	for sx in (-1, 1):
		for z in (4.2, 8.4, 11.8):
			for a in (front, back, 0 if sx > 0 else math.pi):
				x, y = sx * 14.6 + math.cos(a) * 1.97, 0.6 + math.sin(a) * 1.97
				d = math.degrees(a) + 90
				for ox in (-0.115, 0.115):
					for oz in (-0.42, 0.06, 0.52):
						B((0.19, 0.06, 0.40), "ffd98c*", (x - math.sin(a) * ox, y + math.cos(a) * ox, z + oz), (0, 0, d), bev=0.02)


def gate_lamps():
	for sx in (-1, 1):
		for y in (-9.5, -13.0):
			x = sx * 3.0
			L([(0, 0), (0.34, 0), (0.30, 0.22), (0.13, 0.34), (0.10, 2.5), (0.22, 2.62), (0, 2.62)], GREY, (x, y, 0), seg=12)
			for k in range(4):
				a = k * TAU / 4 + 0.78
				R((x + math.cos(a) * 0.20, y + math.sin(a) * 0.20, 2.62), (x + math.cos(a) * 0.24, y + math.sin(a) * 0.24, 3.16), 0.018, GOLD, 5)
			S(0.17, "ffdf94*", (x, y, 2.88))
			L([(0.32, 0), (0.05, 0.32), (0, 0.36)], BLUE, (x, y, 3.16), seg=12)


def gate_banner():
	"""Hangs from its rod at the origin, three metres long and a bit."""
	R((-0.95, 0, 0), (0.95, 0, 0), 0.06, GOLD, 8)
	for sx in (-1, 1):
		S(0.11, GOLD, (sx * 0.98, 0, 0))
	for k in range(12):
		z = -0.04 - 0.30 * k
		B((1.6, 0.05, 0.31), BLUE, (0, math.sin(k * 0.55) * 0.05, z - 0.15), bev=0.0)
		for sx in (-1, 1):
			B((0.09, 0.07, 0.31), GOLD, (sx * 0.77, math.sin(k * 0.55) * 0.05, z - 0.15), bev=0.0)
	for k in range(5):
		w = 1.6 * (1 - k / 5)
		B((w, 0.05, 0.17), BLUE if k < 4 else GOLD, (0, math.sin(12 * 0.55) * 0.05, -3.72 - 0.16 * k), bev=0.0)
	for sy in (-1, 1):
		for k in range(12):
			a, b = math.radians(55 + k * 21), math.radians(76 + k * 21)
			w = 0.015 + 0.05 * math.sin(math.pi * (k + 0.5) / 12)
			R((math.cos(a) * 0.42, sy * 0.085, -1.6 + math.sin(a) * 0.42), (math.cos(b) * 0.42, sy * 0.085, -1.6 + math.sin(b) * 0.42), w, GOLD, 6)
		for k in range(3):
			S(0.075, GOLD, (0, sy * 0.08, -2.4 - k * 0.34), (1, 0.4, 1.5), 8)


ALL = (gate_arch, gate_turrets, gate_basins, gate_crystals, gate_heart, gate_lights, gate_lamps, gate_banner)
