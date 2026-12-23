# The School of Practical Magic above the clouds (scripts/world/cloudmere.gd): ivory stone, pale gold and
# violet shingles, after the pictures in docs/PROMPT_KOTA_AWAN.md. Built by make_sites.py; fronts face -Y.
import math
import random

from make_interiors import B, C, GLASS, GOLD, IRON, L, LEAF, LEAF2, MOSS, OAK, R, S, T, TAU, WALNUT, prism

IVORY, IVORY2, ROSY = "ecdccb", "dcc9bc", "d8bcb4"
TRIM, VIOLET, BANNER = "e6bf6c", "7a5fb8", "5d45a4"
ROOFS = ["8468c4", "7a5fb8", "7056ad", "8f76cc"]
PANE, BRONZE = "7fa9e6*", "6b4e3c"
STRAWS = ["c9984d", "b98a45", "d6a860"]
rng = random.Random(12)


def gothic(w, h, d=0.0):
	"""The outline of a pointed arch, w wide and h high, grown by d."""
	r, rise = w / 2 + d, min(w * 0.85, h * 0.5) + d
	s = h + d - rise
	out = [(-r, -d), (r, -d)]
	for k in range(6):
		u = k / 5
		out.append((r * (1 - u ** 1.6), s + rise * math.sin(u * math.pi / 2)))
	for k in range(4, -1, -1):
		u = k / 5
		out.append((-r * (1 - u ** 1.6), s + rise * math.sin(u * math.pi / 2)))
	return out


def at(x, y, yaw, dx, dy):
	a = math.radians(yaw)
	return x + dx * math.cos(a) - dy * math.sin(a), y + dx * math.sin(a) + dy * math.cos(a)


def window(w, h, x, y, z, yaw=0, bars=True):
	"""A pointed window on a wall whose outside is toward -Y (turned by yaw)."""
	prism(gothic(w, h, 0.20), 0.10, IVORY, (x, y, z), (0, 0, yaw))
	prism(gothic(w, h, 0.10), 0.15, TRIM, (x, y, z), (0, 0, yaw))
	prism(gothic(w, h), 0.18, PANE, (x, y, z), (0, 0, yaw))
	if bars:
		px, py = at(x, y, yaw, 0, -0.18)
		B((0.05, 0.05, h * 0.96), TRIM, (px, py, z + h * 0.48), (0, 0, yaw), 0)
		for k in range(1, max(int(h / 0.7), 2)):
			B((w * 0.96 if k * 0.7 < h * 0.55 else w * 0.55, 0.04, 0.04), TRIM, (px, py, z + k * 0.7), (0, 0, yaw), 0)
	px, py = at(x, y, yaw, 0, -0.14)
	B((w + 0.5, 0.30, 0.13), IVORY2, (px, py, z - 0.12), (0, 0, yaw), 0.02)


def star(r, x, y, z, yaw=0, d=0.06, col=TRIM, flat=False):
	"""The school's star: eight points, four long and four short."""
	pts = []
	for k in range(16):
		a = k * TAU / 16
		q = r * ((1.0 if k % 4 == 0 else 0.62) if k % 2 == 0 else 0.24)
		pts.append((math.sin(a) * q, math.cos(a) * q))
	prism(pts, d, col, (x, y, z), (90 if flat else 0, 0, yaw))


def gable_roof(x, y, z, long, wide, rise, turn=False, over=0.35):
	"""Shingles on two slopes; the ridge runs along x, or along y when turned."""
	half = wide / 2 + over
	slope = math.hypot(half, rise)
	tilt = math.degrees(math.atan2(rise, half))
	rows = max(int(slope / 0.62), 3)
	for side in (-1, 1):
		for i in range(rows):
			u = (i + 0.5) / rows
			n = max(int(long / 0.95), 2)
			for k in range(n):
				t = (k + 0.5) / n * (long + over * 2) - long / 2 - over
				o = side * half * (1 - u)
				p = (x + t, y + o, z + rise * u + 0.03 * (k % 2)) if not turn else (x + o, y + t, z + rise * u + 0.03 * (k % 2))
				size = ((long + over * 2) / n * 1.01, slope / rows * 1.16, 0.10)
				rot = (-side * tilt - side * 3, 0, 0)
				if turn:
					size, rot = (size[1], size[0], size[2]), (0, side * tilt + side * 3, 0)
				B(size, rng.choice(ROOFS), p, rot, 0)
	end = long / 2 + over
	if turn:
		B((0.22, end * 2 + 0.1, 0.20), TRIM, (x, y, z + rise + 0.10), bev=0.04)
	else:
		B((end * 2 + 0.1, 0.22, 0.20), TRIM, (x, y, z + rise + 0.10), bev=0.04)
	for s in (-1, 1):
		tip = (x, y + s * end, z + rise + 0.1) if turn else (x + s * end, y, z + rise + 0.1)
		finial(*tip, 0.75)


def gable_wall(x, y, z, wide, rise, yaw=0):
	"""The three-cornered wall under a roof's end, edged in gold."""
	prism([(-wide / 2, 0), (wide / 2, 0), (0, rise)], 0.30, IVORY, (*at(x, y, yaw, 0, 0.12), z), (0, 0, yaw))
	h = wide / 2 + 0.36
	up = rise * h / (wide / 2)
	for s in (-1, 1):
		a, b = at(x, y, yaw, s * h, -0.24), at(x, y, yaw, 0, -0.24)
		R((*a, z + rise - up), (*b, z + rise + 0.05), 0.13, TRIM, 6)


def finial(x, y, z, size=1.0):
	S(0.13 * size, TRIM, (x, y, z + 0.10 * size), seg=8)
	C(0.075 * size, 0.0, 0.75 * size, TRIM, (x, y, z + 0.16 * size), seg=6)


def spire(x, y, z, r, h, seg=8):
	rows = max(int(h / 0.55), 5)
	for k in range(rows):
		u, v = k / rows, (k + 1) / rows
		curve = lambda t: r * ((1 - t) ** 1.12)
		C(curve(u) * 1.05 + 0.03, curve(v) * 0.98, h / rows + 0.02, ROOFS[k % 2 + (k % 3 == 0)], (x, y, z + h * u), seg=seg)
	T(r * 1.03, 0.07, TRIM, (x, y, z + 0.03), seg=seg * 3)
	finial(x, y, z + h - 0.08, 1.0 + r * 0.25)


def turret(x, y, z, r, h, top, seg=10):
	C(r * 1.12, r * 1.05, 0.5, IVORY2, (x, y, z), seg=seg)
	C(r, r * 0.96, h, IVORY, (x, y, z), seg=seg)
	for u in (0.42, 1.0):
		C(r * 1.10, r * 1.16, 0.20, TRIM if u == 1.0 else IVORY2, (x, y, z + h * u - 0.12), seg=seg)
	spire(x, y, z + h + 0.06, r * 1.22, top, seg)


def buttress(x, y, z, h, yaw=0):
	for k, (d, t) in enumerate(((0.95, 0.42), (0.62, 0.78), (0.34, 1.0))):
		px, py = at(x, y, yaw, 0, -d / 2)
		B((0.62, d, h * t), IVORY2 if k == 0 else IVORY, (px, py, z + h * t / 2), (0, 0, yaw), 0.03)
		B((0.72, d + 0.08, 0.14), TRIM if k == 2 else IVORY2, (px, py, z + h * t), (0, 0, yaw), 0.02)


def course(x, y, z, w, d, col=IVORY2, t=0.22, out=0.12):
	B((w + out * 2, d + out * 2, t), col, (x, y, z), bev=0.03)


def stones(x0, x1, z0, z1, y, yaw=0, n=12, cx=0.0, cy=0.0):
	"""A few blocks that stand a little proud of a wall."""
	for k in range(n):
		w, h = rng.uniform(0.5, 0.95), 0.34
		px, py = at(cx, cy, yaw, rng.uniform(x0 + w / 2, x1 - w / 2), y - 0.012)
		B((w, 0.05, h), rng.choice([IVORY2, ROSY, "f4e8da"]), (px, py, z0 + round((rng.uniform(z0, z1 - h) - z0) / 0.36) * 0.36 + h / 2), (0, 0, yaw), 0.012)


def banner(x, y, z, w, h, yaw=0):
	"""Violet, with a gold hem and the star; z is its top."""
	px, py = at(x, y, yaw, 0, -0.10)
	tail = h * 0.16
	shape = lambda g: [(-w / 2 + g, -g), (w / 2 - g, -g), (w / 2 - g, -h + tail + g * 0.4), (0, -h + g * 1.5), (-w / 2 + g, -h + tail + g * 0.4)]
	prism(shape(0)[::-1], 0.05, TRIM, (px, py, z), (0, 0, yaw))
	prism(shape(w * 0.07)[::-1], 0.07, BANNER, (px, py, z), (0, 0, yaw))
	sx, sy = at(px, py, yaw, 0, -0.05)
	star(w * 0.34, sx, sy, z - h * 0.42, yaw, 0.05)
	a, b = at(x, y, yaw, -w / 2 - 0.12, -0.12), at(x, y, yaw, w / 2 + 0.12, -0.12)
	R((*a, z + 0.03), (*b, z + 0.03), 0.04, BRONZE, 6)


def lantern(x, y, z, s=1.0):
	C(0.10 * s, 0.17 * s, 0.10 * s, BRONZE, (x, y, z), seg=6)
	C(0.13 * s, 0.17 * s, 0.34 * s, "ffe3a0*", (x, y, z + 0.09 * s), seg=6)
	for k in range(6):
		a = (k + 0.5) * TAU / 6
		R((x + math.cos(a) * 0.14 * s, y + math.sin(a) * 0.14 * s, z + 0.09 * s), (x + math.cos(a) * 0.185 * s, y + math.sin(a) * 0.185 * s, z + 0.44 * s), 0.014 * s, BRONZE, 5)
	C(0.23 * s, 0.05 * s, 0.17 * s, BRONZE, (x, y, z + 0.43 * s), seg=6)
	S(0.045 * s, TRIM, (x, y, z + 0.63 * s), seg=8)


def hydrangeas(x, y, z, r, n=9):
	for k in range(int(n * 1.6)):
		a, d = k * 2.4, r * math.sqrt((k + 0.4) / (n * 1.6))
		S(0.15 + 0.03 * (k % 3), (LEAF, LEAF2, MOSS)[k % 3], (x + math.cos(a) * d, y + math.sin(a) * d, z + 0.05 + 0.10 * (1 - d / r)), (1.2, 1.1, 0.75), 7)
	for k in range(n):
		a, d = k * 2.4 + 0.7, r * 0.92 * math.sqrt((k + 0.3) / n)
		col = ("b79cf0", "a487e6", "f4eefc", "c9b6f6")[k % 4]
		px, py, pz = x + math.cos(a) * d, y + math.sin(a) * d, z + 0.24 + 0.20 * (1 - d / r)
		S(0.155, col, (px, py, pz), (1, 1, 0.82), 9)
		for j in range(7):
			b = j * TAU / 7 + k
			S(0.055, col, (px + math.cos(b) * 0.115, py + math.sin(b) * 0.115, pz + 0.05 + 0.03 * (j % 2)), (1, 1, 0.7), 6)


# ---- the school ---------------------------------------------------------------------------------

def cloud_school():
	g = 1.2   # the floor stands this high over the court
	B((34.4, 12.6, g), IVORY2, (-1, 1.0, g / 2), bev=0.06)
	B((9.6, 4.0, g), IVORY2, (0, -5.4, g / 2), bev=0.06)
	course(-1, 1.0, g, 34.4, 12.6, IVORY, 0.16)
	for k in range(7):   # steps up to the door
		B((8.0 + 0.10 * k, 0.62, 0.171), ROSY if k % 2 else IVORY2, (0, -7.2 - 0.52 * k, g - 0.171 * (k + 0.5)), bev=0.03)
		B((8.0, 0.52 * k + 0.7, 0.17), IVORY2, (0, -7.0 - 0.26 * k, g - 0.171 * (k + 0.5) - 0.01), bev=0)
	for s in (-1, 1):
		B((0.7, 4.2, 0.7), IVORY, (s * 4.45, -9.0, 0.45), bev=0.05)
		B((1.2, 1.2, 1.3), IVORY, (s * 4.6, -11.3, 0.65), bev=0.06)
		B((1.4, 1.4, 0.16), TRIM, (s * 4.6, -11.3, 1.34), bev=0.03)
		hydrangeas(s * 4.6, -11.3, 1.42, 0.62, 10)
	# the hall: its gable to the front, and a long wing to either side
	B((8.4, 12.0, 8.4), IVORY, (0, 0, g + 4.2), bev=0.05)
	B((25.6, 7.6, 6.2), IVORY, (-1.2, 1.6, g + 3.1), bev=0.05)
	for z in (0.35, 3.6):
		course(0, 0, g + z, 8.4, 12.0, IVORY2)
		course(-1.2, 1.6, g + z, 25.6, 7.6, IVORY2)
	course(0, 0, g + 8.35, 8.4, 12.0, TRIM, 0.18, 0.2)
	course(-1.2, 1.6, g + 6.15, 25.6, 7.6, TRIM, 0.16, 0.18)
	gable_roof(0, 0, g + 8.45, 12.0, 8.4, 5.4, True)
	gable_roof(-1.2, 1.6, g + 6.25, 25.6, 7.6, 4.2)
	for s, yaw in ((-1, 0), (1, 180)):
		gable_wall(0, s * 6.0, g + 8.45, 8.4, 5.4, yaw)
	gable_wall(11.6, 1.6, g + 6.25, 7.6, 4.2, 90)
	gable_wall(-14.0, 1.6, g + 6.25, 7.6, 4.2, -90)
	stones(-4.0, 4.0, g + 0.5, g + 8.2, -6.0, n=26)
	stones(-13.6, -4.4, g + 0.5, g + 5.8, -2.2, n=22)
	stones(4.4, 11.4, g + 0.5, g + 5.8, -2.2, n=12)
	# the great doors under their own arch
	prism(gothic(3.5, 5.1, 0.55), 0.75, IVORY2, (0, -5.9, g))
	prism(gothic(3.5, 5.1, 0.30), 0.90, TRIM, (0, -5.9, g))
	prism(gothic(3.5, 5.1, 0.10), 0.98, ROSY, (0, -5.9, g))
	prism(gothic(3.1, 4.8), 1.02, WALNUT, (0, -5.9, g))
	for s in (-1, 1):
		for k in range(4):
			B((0.30, 0.06, 2.9 if k in (1, 2) else 2.6), "8a5c42", (s * (0.24 + 0.36 * k), -6.94, g + 1.55), bev=0.02)
		window(0.86, 1.9, s * 0.72, -6.86, g + 2.05, 0, True)
		star(0.24, s * 0.72, -7.08, g + 2.95)
		S(0.09, TRIM, (s * 0.16, -7.02, g + 1.35), seg=8)
		C(0.40, 0.34, 5.4, IVORY, (s * 2.45, -6.45, g), seg=10)
		C(0.44, 0.50, 0.26, TRIM, (s * 2.45, -6.45, g + 3.7), seg=10)
		finial(s * 2.45, -6.45, g + 5.4, 1.4)
	B((0.05, 0.06, 4.6), "4e3226", (0, -6.94, g + 2.3), bev=0)
	prism([(-2.9, 0), (2.9, 0), (0, 2.5)], 0.5, IVORY, (0, -6.1, g + 5.35))
	for s in (-1, 1):
		R((s * 3.05, -6.62, g + 5.25), (0, -6.62, g + 7.95), 0.12, TRIM, 6)
	star(0.62, 0, -6.60, g + 6.2)
	finial(0, -6.4, g + 7.95, 1.3)
	window(2.3, 3.7, 0, -6.17, g + 8.7)
	for s in (-1, 1):
		window(0.9, 2.5, s * 3.25, -6.0, g + 5.1)
		banner(s * 3.35, -6.0, g + 4.7, 1.15, 2.7)
		turret(s * 4.35, -5.95, g, 0.62, 9.6, 2.9, 8)
		turret(s * 4.35, 5.95, g, 0.62, 9.0, 2.6, 8)
	# the wings
	for x in (-12.2, -9.6, -7.0):
		window(1.25, 3.5, x, -2.2, g + 1.3)
	for x in (-13.5, -10.9, -8.3, -5.7):
		buttress(x, -2.2, g, 5.9)
	window(1.25, 3.5, 10.2, -2.2, g + 1.3)
	buttress(11.4, -2.2, g, 5.9)
	for x in (-12.2, -9.6, -7.0, -4.4, 4.4, 7.0, 9.6):
		window(1.25, 3.5, x, 5.4, g + 1.3, 180, False)
	for s, x in ((1, 11.6), (-1, -14.0)):
		window(1.7, 4.4, x, 1.6, g + 1.6, 90 * s)
	for x in (-11.0, -7.4):   # dormers
		B((1.5, 2.2, 1.5), IVORY, (x, -1.0, g + 7.4), bev=0.03)
		window(0.8, 1.25, x, -2.1, g + 6.95, 0, False)
		gable_roof(x, -0.9, g + 8.1, 2.4, 1.5, 1.1, True, 0.18)
	turret(-14.9, -2.3, g, 1.75, 8.8, 5.2, 12)
	for yaw in (0, -55):
		px, py = at(-14.9, -2.3, yaw, 0, -1.68)
		window(0.8, 2.3, px, py, g + 4.9, yaw)
	turret(-14.4, 5.5, g, 0.95, 7.2, 3.4, 10)
	turret(11.9, 5.5, g, 0.95, 7.2, 3.4, 10)
	turret(12.0, -2.5, g, 1.0, 7.6, 3.8, 10)
	# the bell tower
	x, y, w = 7.0, -2.9, 4.4
	B((w + 0.5, w + 0.5, 1.0), IVORY2, (x, y, g + 0.5), bev=0.05)
	B((w, w, 13.6), IVORY, (x, y, g + 6.8), bev=0.06)
	stones(-w / 2, w / 2, g + 1.2, g + 13.0, -w / 2, n=24, cx=x, cy=y)
	for z in (4.2, 9.2):
		course(x, y, g + z, w, w, IVORY2, 0.24, 0.14)
	course(x, y, g + 13.5, w, w, TRIM, 0.28, 0.32)
	for sx in (-1, 1):
		for sy in (-1, 1):
			B((0.72, 0.72, 13.4), IVORY2, (x + sx * w / 2, y + sy * w / 2, g + 6.7), bev=0.05)
			B((0.62, 0.62, 4.3), IVORY, (x + sx * (w / 2 - 0.30), y + sy * (w / 2 - 0.30), g + 15.7), bev=0.04)
			spire(x + sx * (w / 2 + 0.05), y + sy * (w / 2 + 0.05), g + 18.2, 0.42, 1.9, 6)
	for yaw in (0, 90, 180, 270):
		px, py = at(x, y, yaw, 0, -w / 2)
		window(1.1, 3.0, px, py, g + 5.3, yaw)
		window(0.7, 1.7, px, py, g + 10.4, yaw, False)
		star(0.55, *at(x, y, yaw, 0, -w / 2 - 0.05), g + 2.9, yaw)
		out = gothic(2.5, 3.7)   # the open arches of the belfry
		for s in (-1, 1):
			half = [(s * w / 2, 0), (s * w / 2, 4.5), (0, 4.5)] + [(px2, pz) for px2, pz in (out[7:] + out[:1] if s < 0 else out[1:8][::-1])]
			prism(half, 0.35, IVORY, (*at(x, y, yaw, 0, -w / 2 + 0.38), g + 13.6), (0, 0, yaw))
		a, b = at(x, y, yaw, -1.25, -w / 2 + 0.15), at(x, y, yaw, 1.25, -w / 2 + 0.15)
		R((*a, g + 14.55), (*b, g + 14.55), 0.10, IVORY2, 6)
		for k in range(5):
			px, py = at(x, y, yaw, -1.0 + 0.5 * k, -w / 2 + 0.15)
			C(0.07, 0.07, 0.85, IVORY2, (px, py, g + 13.7), seg=6)
	course(x, y, g + 18.1, w, w, TRIM, 0.26, 0.28)
	L([(0, 1.35), (0.25, 1.32), (0.44, 1.10), (0.56, 0.60), (0.72, 0.22), (0.92, 0), (0.80, 0.02), (0, 0.5)], "f0b93e", (x, y, g + 14.75), seg=18)
	S(0.17, BRONZE, (x, y, g + 14.75), seg=8)
	B((w - 0.4, 0.22, 0.26), WALNUT, (x, y, g + 16.25), bev=0.03)
	spire(x, y, g + 18.25, 2.9, 7.0, 8)


# ---- the court ----------------------------------------------------------------------------------

def cloud_court():
	"""Paving 11 m across the middle, with the star laid into it."""
	rings = [(0.0, 2.2, 6), (2.2, 4.0, 14), (4.0, 5.6, 20), (5.6, 7.4, 26), (7.4, 9.2, 32), (9.2, 11.0, 38)]
	C(11.0, 11.0, 0.03, "a18c8c", seg=64)
	for i, (r0, r1, n) in enumerate(rings):
		for k in range(n):
			a0, a1 = (k + 0.5 * (i % 2)) * TAU / n + 0.012, (k + 1 + 0.5 * (i % 2)) * TAU / n - 0.012
			g = 0.03
			pts = [(math.cos(a0) * (r0 + g), math.sin(a0) * (r0 + g)), (math.cos(a0) * (r1 - g), math.sin(a0) * (r1 - g))]
			pts += [(math.cos((a0 + a1) / 2) * (r1 - g), math.sin((a0 + a1) / 2) * (r1 - g))]
			pts += [(math.cos(a1) * (r1 - g), math.sin(a1) * (r1 - g)), (math.cos(a1) * (r0 + g), math.sin(a1) * (r0 + g))]
			if r0 == 0:
				pts = pts[1:-1] + [(0, 0)]
			prism([(p, -q) for p, q in pts], 0.03, rng.choice(["d9c6b8", "cfb9ae", "c9aea8", "c2aba9", "ddccbf"]), (0, 0, 0.06), (90, 0, 0))
	for r in (6.6, 7.6):
		L([(r - 0.09, 0), (r + 0.09, 0), (r + 0.07, 0.075), (r - 0.07, 0.075), (r - 0.09, 0)], TRIM, seg=64, smooth=False)
	star(6.4, 0, 0, 0.075, 0, 0.04, "e9c878", True)
	star(3.0, 0, 0, 0.085, 22.5, 0.04, "d9ab52", True)


def cloud_rail():
	"""Two metres of balustrade, with a post at its left end."""
	B((0.42, 0.42, 1.10), IVORY, (-1.0, 0, 0.55), bev=0.04)
	B((0.52, 0.52, 0.12), TRIM, (-1.0, 0, 1.12), bev=0.03)
	S(0.17, IVORY2, (-1.0, 0, 1.30), seg=10)
	B((2.0, 0.34, 0.16), IVORY2, (0, 0, 0.08), bev=0.03)
	B((2.0, 0.32, 0.14), IVORY, (0, 0, 0.93), bev=0.03)
	for k in range(4):
		L([(0, 0), (0.09, 0), (0.06, 0.10), (0.11, 0.30), (0.05, 0.55), (0.08, 0.72), (0, 0.72)], IVORY, (-0.58 + 0.40 * k, 0, 0.15), seg=8)


def cloud_lamp():
	C(0.30, 0.24, 0.35, BRONZE, seg=8)
	L([(0, 0), (0.13, 0), (0.16, 0.2), (0.08, 0.45), (0.065, 2.6), (0.11, 2.75), (0.06, 2.9), (0.05, 3.5), (0, 3.5)], BRONZE, (0, 0, 0.3), seg=10)
	T(0.10, 0.03, TRIM, (0, 0, 1.0), seg=12)
	lantern(0, 0, 3.75, 1.35)
	R((-0.62, 0, 3.25), (0.62, 0, 3.25), 0.035, BRONZE, 6)
	for s in (-1, 1):
		S(0.06, TRIM, (s * 0.64, 0, 3.25), seg=8)
	banner(0, 0, 3.20, 0.95, 1.75)
	banner(0, 0, 3.20, 0.95, 1.75, 180)


def cloud_planter():
	B((1.5, 1.5, 0.85), IVORY, (0, 0, 0.44), bev=0.06)
	B((1.66, 1.66, 0.14), IVORY2, (0, 0, 0.08), bev=0.03)
	B((1.68, 1.68, 0.14), IVORY2, (0, 0, 0.90), bev=0.03)
	for yaw in (0, 90, 180, 270):
		star(0.26, *at(0, 0, yaw, 0, -0.74), 0.50, yaw, 0.05)
	hydrangeas(0, 0, 0.95, 0.78, 14)


def cloud_fountain():
	C(2.7, 2.6, 0.18, IVORY2, seg=24)
	L([(1.9, 0), (2.25, 0), (2.35, 0.55), (2.45, 0.62), (2.45, 0.76), (2.02, 0.76), (1.95, 0.3), (1.9, 0)], IVORY, (0, 0, 0.12), seg=24, smooth=False)
	C(2.0, 2.0, 0.42, "8fd0ee", (0, 0, 0.16), seg=24)
	L([(0, 0), (0.55, 0), (0.42, 0.4), (0.5, 0.8), (0.95, 1.15), (1.0, 1.28), (0.85, 1.28), (0, 1.1)], IVORY, (0, 0, 0.4), seg=16, smooth=False)
	C(0.86, 0.86, 0.05, "a9def4", (0, 0, 1.62), seg=16)
	C(0.10, 0.08, 0.6, TRIM, (0, 0, 1.6), seg=8)
	for rot, r in (((0, 0, 0), 0.98), ((90, 0, 0), 1.02), ((66, 0, 40), 0.90), ((90, 0, 90), 0.94), ((30, 25, 0), 0.82)):
		T(r, 0.042, "efc255", (0, 0, 3.05), rot, 30)
	S(0.30, "fff0b8*", (0, 0, 3.05), seg=14)
	R((0, 0, 1.9), (0, 0, 4.35), 0.028, TRIM, 6)
	finial(0, 0, 4.2, 0.7)
	for k in range(5):
		a = k * TAU / 5
		R((math.cos(a) * 0.95, math.sin(a) * 0.95, 1.62), (math.cos(a) * 1.5, math.sin(a) * 1.5, 0.6), 0.045, "cdeefb*", 6, 0.07)


def cloud_rack():
	"""Five school brooms, leaning. The empty hook is hers."""
	for s in (-1, 1):
		B((0.20, 0.20, 1.9), OAK, (s * 1.6, 0, 0.95), bev=0.03)
		B((0.30, 0.8, 0.14), WALNUT, (s * 1.6, 0, 0.07), bev=0.02)
		S(0.11, TRIM, (s * 1.6, 0, 1.96), seg=8)
	for z in (0.75, 1.62):
		B((3.3, 0.14, 0.14), OAK, (0, 0, z), bev=0.02)
	star(0.24, 0, -0.08, 1.62)
	for k in range(4):
		x = -1.15 + 0.5 * k + (0.26 if k > 1 else 0)
		cloud_broom(x, -0.34, k)


def cloud_broom(x=0.0, y=0.0, k=0):
	top = (x + 0.05 * (k % 3 - 1), y + 0.22, 2.0)
	R((x, y, 0.62), top, 0.032, ("785139", "8a5e40", "6a4632")[k % 3], 7)
	L([(0, 0), (0.17, 0), (0.20, 0.12), (0.13, 0.48), (0.05, 0.66), (0, 0.66)], STRAWS[k % 3], (x, y, 0.02), seg=10, smooth=False)
	for j in range(9):
		a = j * TAU / 9
		R((x + math.cos(a) * 0.05, y + math.sin(a) * 0.05, 0.62), (x + math.cos(a) * 0.19, y + math.sin(a) * 0.19, 0.02), 0.022, STRAWS[(j + k) % 3], 5, 0.03)
	for z in (0.50, 0.58):
		T(0.085, 0.022, BANNER, (x, y, z), seg=10)


def cloud_own_broom():
	"""Hers: a violet ribbon and a gold star."""
	cloud_broom(0, 0, 0)
	for s in (-1, 1):
		S(0.09, "a487e6", (s * 0.10, -0.09, 0.62), (1.2, 0.45, 0.75), 8)
		R((s * 0.02, -0.10, 0.60), (s * 0.08, -0.13, 0.36), 0.022, "a487e6", 5)
	star(0.10, 0, -0.13, 0.36, 0, 0.03)


def cloud_bunting():
	"""Six metres of flags, sagging from post to post."""
	sag = lambda t: -0.62 * (1 - (2 * t - 1) ** 2)
	for k in range(12):
		a, b = k / 12, (k + 1) / 12
		R((a * 6 - 3, 0, sag(a)), (b * 6 - 3, 0, sag(b)), 0.022, TRIM, 5)
		m, big = (a + b) / 2, k % 2 == 0
		w, h = (0.40, 0.58) if big else (0.26, 0.36)
		prism([(-w / 2, 0), (w / 2, 0), (0, -h)][::-1], 0.03, TRIM, (m * 6 - 3, 0.0, sag(m)))
		prism([(-w / 2 + 0.04, -0.03), (w / 2 - 0.04, -0.03), (0, -h + 0.07)][::-1], 0.044, BANNER if k % 4 == 0 else ("f3e2b8" if big else "c9b6f6"), (m * 6 - 3, 0.007, sag(m)))


def cloud_bench():
	for s in (-1, 1):
		B((0.26, 0.50, 0.44), IVORY, (s * 0.72, 0, 0.22), bev=0.04)
	for k in range(3):
		B((2.0, 0.16, 0.07), OAK, (0, -0.18 + 0.18 * k, 0.48), bev=0.02)


# ---- the smaller islands --------------------------------------------------------------------------

def cloud_glasshouse():
	n, r, h = 12, 5.6, 4.0
	C(r + 0.35, r + 0.25, 0.75, IVORY, seg=n)
	C(r + 0.45, r + 0.45, 0.14, TRIM, (0, 0, 0.72), seg=n)
	L([(r, 0), (r, h)], GLASS, (0, 0, 0.8), seg=n, smooth=False)
	curve = [(r * math.cos(t), 3.3 * math.sin(t)) for t in [k * math.pi / 2 / 6 for k in range(6)]] + [(0.9, 3.3)]
	L(curve, GLASS, (0, 0, 0.8 + h), seg=n, smooth=False)
	for k in range(n):
		a = k * TAU / n
		c, s = math.cos(a), math.sin(a)
		R((c * r, s * r, 0.8), (c * r, s * r, 0.8 + h), 0.09, "f6ecd8", 6)
		for (r0, z0), (r1, z1) in zip(curve, curve[1:]):
			R((c * r0, s * r0, 0.8 + h + z0), (c * r1, s * r1, 0.8 + h + z1), 0.07, "f6ecd8", 6)
		b = a + TAU / n
		for q, z in ((r, 2.6), (r, 0.8 + h), (curve[2][0], 0.8 + h + curve[2][1]), (curve[4][0], 0.8 + h + curve[4][1])):
			R((c * q, s * q, z), (math.cos(b) * q, math.sin(b) * q, z), 0.055, TRIM, 6)
	top = 0.8 + h + 3.3
	C(1.0, 0.95, 0.9, "f6ecd8", (0, 0, top - 0.1), seg=n)
	C(1.2, 1.2, 0.12, TRIM, (0, 0, top + 0.8), seg=n)
	spire(0, 0, top + 0.9, 1.1, 1.5, n)
	prism(gothic(1.7, 2.9, 0.25), 0.5, IVORY, (0, -r + 0.05, 0.05))
	prism(gothic(1.7, 2.9, 0.08), 0.56, TRIM, (0, -r + 0.05, 0.05))
	prism(gothic(1.6, 2.8), 0.62, "8fb7a4", (0, -r + 0.05, 0.05))
	for k in range(26):   # what grows inside
		a, d = k * 2.4, 0.9 + 3.9 * math.sqrt(k / 26)
		t = 0.8 + 1.5 * ((k * 7) % 10) / 10
		R((math.cos(a) * d, math.sin(a) * d, 0.2), (math.cos(a) * d, math.sin(a) * d, t + 0.6), 0.05, "7a5a3e", 5)
		S(0.62, (LEAF, LEAF2, MOSS)[k % 3], (math.cos(a) * d, math.sin(a) * d, t + 0.9), (1, 1, 0.9), 8)
		if k % 2:
			S(0.17, ("ff9cc4", "ffd873", "c9b6f6")[k % 3], (math.cos(a) * d + 0.35, math.sin(a) * d - 0.35, t + 1.25), seg=7)


def cloud_observatory():
	r = 3.6
	C(r + 0.6, r + 0.4, 0.5, IVORY2, seg=24)
	C(r + 0.1, r, 5.4, IVORY, (0, 0, 0.3), seg=24)
	for z, col in ((2.9, IVORY2), (5.5, TRIM)):
		C(r + 0.22, r + 0.28, 0.24, col, (0, 0, z), seg=24)
	for k in range(5):
		yaw = -110 + 55 * k
		if yaw != 0:
			window(0.8, 1.9, *at(0, 0, yaw, 0, -r + 0.02), 3.3, yaw)
	banner(*at(0, 0, 0, 0, -r + 0.04), 5.3, 1.1, 2.1)
	prism(gothic(1.5, 2.4, 0.22), 0.4, IVORY2, (0, -r + 0.05, 0.3))
	prism(gothic(1.5, 2.4), 0.5, WALNUT, (0, -r + 0.05, 0.3))
	star(0.28, 0, -r - 0.42, 1.9)
	for k in range(3):
		B((2.0, 0.4, 0.16), ROSY, (0, -r - 0.85 - 0.36 * k, 0.35 - 0.14 * k), bev=0.03)
	n = 20   # the dome, with a slice of it drawn back
	for k in range(n):
		if k in (14, 15):
			continue
		a, b = k * TAU / n, (k + 1) * TAU / n
		for j in range(6):
			u, v = j * math.pi / 12, (j + 1) * math.pi / 12
			p = [(math.cos(q) * math.cos(t) * (r + 0.1), math.sin(q) * math.cos(t) * (r + 0.1), 5.75 + math.sin(t) * (r + 0.1)) for q, t in ((a, u), (b, u), (b, v), (a, v))]
			m = [sum(c) / 4 for c in zip(*p)]
			w = (r + 0.1) * math.cos((u + v) / 2) * TAU / n
			B((w * 1.06, (r + 0.1) * math.pi / 12 * 1.05, 0.12), ("e2ac48", "d99f3c", "ebbb5c")[(k + j) % 3], m, (90 - math.degrees((u + v) / 2), 0, math.degrees((a + b) / 2) + 90), 0)
	T(r + 0.12, 0.12, "c98f34", (0, 0, 5.75), seg=40)
	S(0.26, TRIM, (0, 0, 9.55), seg=10)
	C(0.35, 0.28, 0.9, BRONZE, (0, 0, 5.8), seg=10)
	R((0, 1.1, 6.2), (0, -2.6, 8.5), 0.34, "e8c060", 12, 0.44)
	R((0, -2.6, 8.5), (0, -3.0, 8.75), 0.50, BRONZE, 12)
	R((0, 1.5, 5.95), (0, 1.1, 6.2), 0.16, BRONZE, 8)
	C(3.3, 3.3, 0.06, WALNUT, (0, 0, 5.72), seg=20)


ALL = (cloud_school, cloud_court, cloud_rail, cloud_lamp, cloud_planter, cloud_fountain, cloud_rack, cloud_own_broom, cloud_bunting, cloud_bench, cloud_glasshouse, cloud_observatory)
