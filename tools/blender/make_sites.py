# Builds what stands out in the world: the five keepers' secrets (secret_sites.gd), the smithy at the
# old mine, and the mills, bridges and crops round Moonwell (countryside.gd) into assets/sites/<name>.glb.
# Made like the shops (make_interiors.py): Paint, Glass and Glow meshes with their colours, shadows
# baked in, empties for what is solid. Fronts face Godot +Z, here -Y.
# Run: blender -b --python tools/blender/make_sites.py [-- name ...]
import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bath_sites  # noqa: E402
import caravan_sites  # noqa: E402
import camp_sites  # noqa: E402
import cook_sites  # noqa: E402
import count_sites  # noqa: E402
import fest_sites  # noqa: E402
import old_sites  # noqa: E402
import cloud_sites  # noqa: E402
import gate_sites  # noqa: E402
import gift_sites  # noqa: E402
import hollow_sites  # noqa: E402
import mere_sites  # noqa: E402
import row_sites  # noqa: E402
import school_sites  # noqa: E402
import season_sites  # noqa: E402
import ship_sites  # noqa: E402
import snack_sites  # noqa: E402
import stall_sites  # noqa: E402
import tale_sites  # noqa: E402
import way_sites  # noqa: E402
import make_interiors as mi  # noqa: E402
from make_interiors import (B, C, CLAY, COPPER, CREAM, FIRE, GOLD, HONEY, IRON, L, LEAF, LEAF2, LILAC, LINEN,  # noqa: E402
	MOSS, NAVY, OAK, PINE, PINK, R, RED, ROSE, S, STONE, T, TAU, TEAL, WALNUT, WARM, light, prism, put)

OUT = mi.ROOT / "assets" / "sites"
OUT.mkdir(parents=True, exist_ok=True)
PALE, GREY, DEEP = "c9c4d8", "a9a2c0", "8a84a4"
rng = random.Random(5)


def rock(x, y, r, h, col=GREY):
	L([(0, 0), (r, 0), (r * 1.05, h * 0.35), (r * 0.82, h * 0.8), (r * 0.4, h), (0, h)], col, (x, y, 0), (rng.uniform(-6, 6), rng.uniform(-6, 6), rng.uniform(0, 90)), 7, (1, rng.uniform(0.75, 1), 1), smooth=False)


# ---- what every secret ends in: a stone egg with an ear carved on it, that opens ------------------------

def cache():
	C(1.05, 0.95, 0.18, DEEP, seg=20)
	C(0.80, 0.74, 0.14, GREY, (0, 0, 0.18), seg=20)
	for k in range(9):   # the back of the shell
		a = math.pi * (0.08 + 0.84 * k / 8)
		S(0.24, PALE if k % 2 else GREY, (math.cos(a) * 0.52, math.sin(a) * 0.52, 0.80), (1, 1, 2.5), 10)
	S(0.66, PALE, (0, 0.14, 1.46), (1, 0.9, 0.55), 18)
	C(0.40, 0.36, 0.30, DEEP, (0, 0, 0.32), seg=16)
	for k in range(7):
		a = k * TAU / 7
		S(0.10, MOSS, (math.cos(a) * 0.93, math.sin(a) * 0.93, 0.17), (1.6, 1.2, 0.5), 8)
	S(0.09, LEAF, (0.30, -0.05, 1.77), (1.8, 1.2, 0.5), 8)
	S(0.10, LEAF2, (-0.22, 0.16, 1.80), (1.6, 1.3, 0.45), 8)


def cache_door():
	"""One leaf of the front, hung at x = 0; it swings open to its own side."""
	pts = [(0.0, 0.0), (0.46, 0.0), (0.49, 0.40), (0.45, 0.78), (0.30, 1.02), (0.0, 1.12)]
	prism(pts, 0.13, PALE)
	for k in range(9):   # half of the ear
		a = -1.35 + k * 0.34
		b = a + 0.34
		R((0.02 + math.cos(a) * 0.20, -0.14, 0.46 + math.sin(a) * 0.26), (0.02 + math.cos(b) * 0.20, -0.14, 0.46 + math.sin(b) * 0.26), 0.022, GOLD, 6)
	for k in range(5):
		a = -1.0 + k * 0.42
		b = a + 0.42
		R((0.02 + math.cos(a) * 0.10, -0.14, 0.44 + math.sin(a) * 0.13), (0.02 + math.cos(b) * 0.10, -0.14, 0.44 + math.sin(b) * 0.13), 0.016, GOLD, 6)


def tablet():
	B((0.36, 0.09, 0.50), "fff2c8*", (0, 0, 0.30), bev=0.03)
	for k in range(5):
		B((0.24 - 0.03 * (k % 2), 0.02, 0.022), "c9923a", (0, -0.05, 0.44 - k * 0.07), bev=0)
	for k in range(6):
		a = k * TAU / 6
		S(0.018, "fff6d8*", (math.cos(a) * 0.30, math.sin(a) * 0.16, 0.34 + 0.12 * math.sin(k * 2.1)), seg=6)


# ---- Moonlight Grove: mushrooms that remember ------------------------------------------------------------

def big_mushroom():
	L([(0, 0), (0.42, 0), (0.34, 0.12), (0.26, 0.34), (0.30, 0.55), (0, 0.58)], CREAM, seg=20)
	T(0.36, 0.05, LINEN, (0, 0, 0.42), seg=22)
	for k in range(22):   # gills
		a = k * TAU / 22
		R((math.cos(a) * 0.28, math.sin(a) * 0.28, 0.545), (math.cos(a) * 0.88, math.sin(a) * 0.88, 0.60), 0.014, "e9d8c4", 4)
	for k in range(5):
		a = k * 1.3
		S(0.09, MOSS, (math.cos(a) * 0.42, math.sin(a) * 0.42, 0.03), (1.4, 1.2, 0.5), 8)


def big_cap():
	"""The cap alone, white: the game colours it."""
	L([(0.0, 0.0), (0.88, 0.02), (1.02, 0.08), (1.0, 0.18), (0.80, 0.34), (0.46, 0.44), (0, 0.48)], "ffffff", seg=30)
	for k, (r, a, s) in enumerate(((0.62, 0.3, 0.13), (0.70, 1.5, 0.10), (0.58, 2.6, 0.14), (0.72, 3.8, 0.09), (0.60, 5.0, 0.12), (0.18, 0.8, 0.13), (0.28, 3.3, 0.10))):
		h = 0.48 * (1 - (r / 1.02) ** 2.2) ** 0.6 + 0.01
		S(s, "ffffff*", (math.cos(a) * r, math.sin(a) * r, h), (1, 1, 0.35), 10)


def listening_stump():
	L([(0, 0), (0.72, 0), (0.58, 0.12), (0.50, 0.40), (0.54, 0.62), (0, 0.62)], "7a5a48", seg=16, smooth=False)
	for k in range(6):
		a = k * TAU / 6 + 0.2
		R((math.cos(a) * 0.45, math.sin(a) * 0.45, 0.14), (math.cos(a) * 0.95, math.sin(a) * 0.95, 0.02), 0.11, "7a5a48", 8, 0.04)
	C(0.48, 0.48, 0.03, "d9b98a", (0, 0, 0.62), seg=22)
	for r in (0.14, 0.26, 0.38):
		T(r, 0.012, "a9805a", (0, 0, 0.655), seg=24)
	L([(0, 0), (0.10, 0), (0.24, 0.22), (0.30, 0.42), (0.27, 0.42), (0.20, 0.22), (0.05, 0.05), (0, 0.05)], GOLD, (0, 0.05, 0.64), (28, 0, 0), 20)


# ---- the desert: a dial with no sun ------------------------------------------------------------------------

def sundial():
	C(2.3, 2.2, 0.22, "d9b98c", seg=40)
	C(1.9, 1.84, 0.12, "e9cfa4", (0, 0, 0.22), seg=40)
	T(1.72, 0.035, GOLD, (0, 0, 0.345), seg=44)
	for k in range(12):
		a = k * TAU / 12
		B((0.10, 0.34 if k % 3 == 0 else 0.20, 0.03), COPPER, (math.sin(a) * 1.48, math.cos(a) * 1.48, 0.35), (0, 0, -math.degrees(a)), 0.01)
	prism([(-0.75, 0), (0.75, 0), (0.75, 1.05)], 0.10, COPPER, (0, 0.05, 0.34), (0, 0, 90))
	L([(0, 0), (0.24, 0), (0.30, 0.10), (0.22, 0.20), (0, 0.24)], GREY, (0, 0, 0.34), seg=16)
	for k in range(5):
		rock(math.cos(k * 1.9) * 2.6, math.sin(k * 1.9) * 2.6, 0.22, 0.3, "d9b98c")


def sun_tower():
	C(0.95, 0.85, 0.25, "d9b98c", seg=8)
	L([(0.52, 0), (0.42, 1.0), (0.38, 1.05)], "e9cfa4", (0, 0, 0.25), seg=8, smooth=False)
	T(0.42, 0.05, GOLD, (0, 0, 1.28), seg=24)
	for k in range(4):
		a = k * TAU / 4
		R((math.cos(a) * 0.34, math.sin(a) * 0.34, 1.28), (math.cos(a) * 0.20, math.sin(a) * 0.20, 1.78), 0.035, GOLD, 8)
	S(0.24, "ffcf6a*", (0, 0, 1.55), seg=16)
	L([(0, 0), (0.26, 0), (0, 0.30)], GOLD, (0, 0, 1.80), seg=8, smooth=False)


def mirror():
	"""Its glass faces -Y; the game turns it on its post."""
	for s in (-1, 1):
		R((s * 0.58, 0, 0.0), (s * 0.58, 0, 0.95), 0.045, GOLD, 10)
		S(0.075, GOLD, (s * 0.58, 0, 0.98), seg=10)
	R((-0.58, 0, 0.04), (0.58, 0, 0.04), 0.045, GOLD, 10)
	T(0.50, 0.05, COPPER, (0, 0, 0.62), (90, 0, 0), 30)
	C(0.48, 0.48, 0.03, "d8ecf6", (0, 0.0, 0.62), (90, 0, 0), 30)
	C(0.47, 0.47, 0.02, "8a6a4a", (0, 0.035, 0.62), (90, 0, 0), 30)
	for k in range(3):
		B((0.03, 0.006, 0.34 - 0.08 * k), LINEN, (-0.12 + 0.09 * k, -0.036, 0.66), (0, 28, 0), 0)


def mirror_foot():
	C(0.62, 0.55, 0.16, "d9b98c", seg=16)
	C(0.20, 0.16, 0.66, "e9cfa4", (0, 0, 0.16), seg=12)
	T(0.20, 0.03, GOLD, (0, 0, 0.80), seg=18)


# ---- the lake: stones that come if you wait ------------------------------------------------------------------

def step_stone():
	L([(0, -1.6), (0.30, -1.6), (0.55, -0.7), (0.78, -0.12), (0.80, 0.0), (0.72, 0.07), (0, 0.09)], GREY, seg=14, smooth=False)
	T(0.44, 0.022, "8fd0e8*", (0, 0, 0.088), seg=26)
	S(0.10, "8fd0e8*", (0, 0, 0.085), (1, 1, 0.18), 10)
	for k in range(4):
		a = k * 1.7
		S(0.13, MOSS, (math.cos(a) * 0.70, math.sin(a) * 0.70, -0.05), (1, 1, 0.6), 8)


def islet():
	L([(0, -6.2), (3.2, -6.2), (3.0, -3.0), (3.6, -0.7), (3.9, 0.10), (3.4, 0.34), (2.0, 0.46), (0, 0.50)], DEEP, seg=20, smooth=False)
	L([(3.75, 0.16), (3.3, 0.40), (2.0, 0.52), (0, 0.56)], LEAF, seg=26)
	for k in range(9):
		a = k * 0.7 + 0.3
		rock(math.cos(a) * 3.5, math.sin(a) * 3.5, 0.30 + 0.1 * (k % 3), 0.55 + 0.2 * (k % 2), PALE)
	for k in range(14):
		a = k * 2.4
		d = 1.4 + 1.6 * (k % 3) / 2
		x, y = math.cos(a) * d, math.sin(a) * d
		R((x, y, 0.45), (x + 0.03, y, 0.85), 0.012, LEAF2, 5)
		S(0.075, ("cfe4ff", LINEN, "bfe8ff*")[k % 3], (x + 0.03, y, 0.88), (1, 1, 0.7), 8)


# ---- the fields: a ring that opens for the quiet ------------------------------------------------------------

def bud_foot():
	L([(0, 0), (0.30, 0), (0.24, 0.10), (0.12, 0.16), (0.09, 0.42), (0.16, 0.52), (0, 0.55)], LEAF, seg=14)
	for k in range(5):
		a = k * TAU / 5
		o = S(0.42, LEAF2 if k % 2 else LEAF, (math.cos(a) * 0.42, math.sin(a) * 0.42, 0.10), (1, 0.42, 0.12), 10)
		o.rotation_euler = (0, -0.25, a)
	S(0.13, "ffe9a8*", (0, 0, 0.56), (1, 1, 0.8), 12)


def bud_petal():
	"""Hinged at the origin, standing up along +Z when shut and leaning out toward -Y when open. White."""
	import bmesh
	bm = bmesh.new()
	rows = []
	across = [k / 4 - 1 for k in range(9)]
	for i in range(19):
		t = i / 18
		w = 0.27 * math.sin(math.pi * (0.10 + 0.86 * t)) ** 0.75 * (1 - 0.35 * t)
		z = 0.95 * t
		bow = -0.20 * math.sin(math.pi * t * 0.9)
		rows.append([bm.verts.new((w * u, bow + 0.10 * u * u * min(t * 8, 1) + 0.010 * math.cos(u * 11) * math.sin(math.pi * t), z)) for u in across])
	for lo, hi in zip(rows, rows[1:]):
		for k in range(8):
			bm.faces.new((lo[k], lo[k + 1], hi[k + 1], hi[k]))
	o = mi.keep(bm, "ffffff")
	m = o.modifiers.new("s", "SOLIDIFY")
	m.thickness = 0.03


def quiet_stone():
	C(1.5, 1.4, 0.14, PALE, seg=30)
	T(1.18, 0.03, "ffd9e8*", (0, 0, 0.145), seg=36)
	S(0.42, GREY, (0, 0.0, 0.18), (1.25, 1, 0.55), 14)
	for k in range(6):
		a = k * TAU / 6
		S(0.11, MOSS, (math.cos(a) * 1.42, math.sin(a) * 1.42, 0.10), (1.5, 1.2, 0.5), 8)


# ---- the marsh: frogs that sing it in order ------------------------------------------------------------------

def butterfly_wing():
	"""The right pair, lying flat from the root at the origin; white where the game colours it."""
	def bow(points, grow):
		mid = [sum(p[m] for p in points) / len(points) for m in (0, 1)]
		pts = [tuple(mid[m] + (p[m] - mid[m]) * grow for m in (0, 1)) for p in points]
		out = []
		for i in range(len(pts)):
			a, b, c, d = (pts[(i + j - 1) % len(pts)] for j in range(4))
			for t in (0, 0.34, 0.67):
				out.append(tuple(0.5 * (2 * b[m] + (c[m] - a[m]) * t + (2 * a[m] - 5 * b[m] + 4 * c[m] - d[m]) * t * t + (3 * b[m] - a[m] - 3 * c[m] + d[m]) * t ** 3) for m in (0, 1)))
		return out
	fore = [(0.0, 0.005), (0.045, 0.055), (0.105, 0.092), (0.142, 0.088), (0.132, 0.045), (0.095, 0.008), (0.040, -0.006)]
	hind = [(0.0, -0.004), (0.050, -0.002), (0.095, -0.012), (0.108, -0.052), (0.080, -0.082), (0.040, -0.062), (0.012, -0.030)]
	for shape, z in ((hind, 0.0), (fore, 0.002)):
		prism(bow(shape, 1.0), 0.0012, "3a2c34", (0, 0, z), (-90, 0, 0))
		for up in (0.0016, -0.0016):
			prism(bow(shape, 0.80), 0.0012, WHITE, (0, 0, z + up), (-90, 0, 0))
	for x, y in ((0.128, 0.078), (0.127, 0.058), (0.098, -0.060), (0.084, -0.072)):
		S(0.0045, WHITE, (x, y, 0.003), (1, 1, 0.5), 7)
	for p in ((0.10, 0.075), (0.115, 0.05), (0.09, 0.022)):
		R((0.006, 0.004, 0.0052), (*p, 0.0052), 0.0010, "3a2c34", 4, 0.0005)
	S(0.006, "4a3a40", (0, 0, 0), (0.6, 5.0, 0.7), 8)


def frog():
	"""White where the game colours it."""
	S(0.26, "ffffff", (0, 0.04, 0.22), (1.05, 1.15, 0.85), 16)
	S(0.19, "ffffff", (0, -0.17, 0.33), (1.2, 0.95, 0.80), 14)
	S(0.17, CREAM, (0, -0.16, 0.19), (1.1, 0.8, 0.8), 12)
	for s in (-1, 1):
		S(0.072, "ffffff", (s * 0.115, -0.19, 0.475), seg=10)
		S(0.050, LINEN, (s * 0.120, -0.235, 0.485), seg=10)
		S(0.030, NAVY, (s * 0.123, -0.272, 0.487), (1, 0.6, 1.2), 8)
		S(0.13, "ffffff", (s * 0.25, 0.10, 0.13), (0.7, 1.3, 0.9), 10)
		R((s * 0.17, -0.10, 0.20), (s * 0.20, -0.26, 0.03), 0.042, "ffffff", 8)
		S(0.060, "ffffff", (s * 0.21, -0.29, 0.025), (1.2, 1.3, 0.4), 8)
		S(0.070, "ffffff", (s * 0.31, -0.06, 0.025), (1.1, 1.6, 0.4), 8)
		S(0.025, PINK, (s * 0.155, -0.31, 0.345), (1, 0.4, 0.6), 8)
	for k in range(6):
		a = -0.75 + k * 0.3
		R((math.sin(a) * 0.17, -0.17 - math.cos(a) * 0.165, 0.315), (math.sin(a + 0.3) * 0.17, -0.17 - math.cos(a + 0.3) * 0.165, 0.315), 0.008, "5a4a4a", 5)


def lilypad():
	pts = [(math.cos(a) * 0.62, math.sin(a) * 0.62) for a in [0.35 + (TAU - 0.7) * k / 26 for k in range(27)]] + [(0.08, 0)]
	prism(pts, 0.035, "5f9a4a", (0, 0, 0.03), (90, 0, 90))
	for k in range(7):
		a = 0.7 + k * 0.8
		R((0.05, 0, 0.055), (math.cos(a) * 0.52, math.sin(a) * 0.52, 0.055), 0.010, LEAF2, 4)
	S(0.10, PINK, (0.44, 0.30, 0.10), (1, 1, 0.8), 8)
	S(0.05, HONEY, (0.44, 0.30, 0.17), seg=8)


def pond_bank():
	"""Stones, moss and reeds round four metres of water."""
	rng = mi.rng
	for k in range(38):
		a = TAU * k / 38 + rng.uniform(-0.04, 0.04)
		d = 4.18 + rng.uniform(-0.10, 0.22)
		hollow_sites.lump(math.cos(a) * d, math.sin(a) * d, 0.16 + rng.uniform(-0.04, 0.06), rng.uniform(0.30, 0.48), ("a9a2c0", "8a84a4", "bdb7cf")[k % 3], (1.15, 1.0, 0.8))
		if k % 3 == 0:
			S(0.16, MOSS, (math.cos(a) * (d + 0.05), math.sin(a) * (d + 0.05), 0.42), (1.4, 1.2, 0.5), 8)
	for k in range(9):   # reeds behind, away from the bells
		a = math.radians(35 + k * 14 + rng.uniform(-4, 4))
		x, y = math.cos(a) * 4.75, math.sin(a) * 4.75
		for j in range(6):
			t, h = rng.random() * TAU, rng.uniform(0.7, 1.5)
			R((x + math.cos(t) * 0.10, y + math.sin(t) * 0.10, 0), (x + math.cos(t) * 0.28, y + math.sin(t) * 0.28, h), 0.016, ("8fa85a", "7a9450")[j % 2], 5, 0.004)
		R((x, y, 0), (x + 0.05, y, 1.45), 0.012, "8fa85a", 5)
		S(0.045, "7a5a3a", (x + 0.052, y, 1.5), (1, 1, 3.4), 10)


def reed_bell():
	"""A bell on a bent reed; the bell itself is white, for the game to colour."""
	pts = [(0, 0, 0), (0.02, 0, 0.7), (0.10, 0, 1.25), (0.28, 0, 1.58), (0.46, 0, 1.60)]
	for p, q in zip(pts, pts[1:]):
		R(p, q, 0.038, "8fa85a", 8)
	for k in range(5):
		a = k * 1.3
		R((math.cos(a) * 0.08, math.sin(a) * 0.08, 0), (math.cos(a) * 0.26, math.sin(a) * 0.26, 0.55 + 0.12 * (k % 3)), 0.020, MOSS, 5, 0.004)
	S(0.065, "7a5a3a", (-0.10, 0.05, 1.05), (1, 1, 3.0), 8)
	R((-0.05, 0.03, 0), (-0.10, 0.05, 1.0), 0.014, "8fa85a", 5)
	R((0.46, 0, 1.60), (0.46, 0, 1.46), 0.010, IRON, 5)
	L([(0, 0.34), (0.05, 0.33), (0.12, 0.25), (0.16, 0.08), (0.21, 0.0), (0.17, 0.0), (0.10, 0.22), (0, 0.27)], "ffffff", (0.46, 0, 1.12), seg=20)
	S(0.040, GOLD, (0.46, 0, 1.13), seg=8)


# ---- the smithy at the mine -------------------------------------------------------------------------------------

def smithy():
	# a lean-to roof on four posts, an open forge, an anvil on its block, a trough and a rack
	for x, y, h in ((-2.0, 1.4, 2.9), (2.0, 1.4, 2.9), (-2.0, -1.4, 2.35), (2.0, -1.4, 2.35)):
		put(lambda: B((0.16, 0.16, h), WALNUT, (0, 0, h / 2), bev=0.02), x=x, y=y)
	put(lambda: [B((4.7, 3.6, 0.10), "6f6a8a", (0, 0, 2.70), (11, 0, 0), 0.02)] + [B((4.7, 0.08, 0.05), "5a5674", (0, -1.6 + 0.4 * k, 2.765 + (-1.6 + 0.4 * k) * 0.194), (11, 0, 0), 0.01) for k in range(9)], solid=False)
	put(lambda: [B((1.7, 1.0, 0.85), GREY, (0, 0, 0.42), bev=0.05), B((1.9, 1.2, 0.12), DEEP, (0, 0, 0.90), bev=0.03), B((1.2, 0.7, 0.06), "2e2a33", (0, 0, 0.98), bev=0.01)] + [S(0.10, "ff7a3a*" if k % 2 else "ffb04a*", (-0.4 + 0.2 * (k % 5), -0.18 + 0.18 * (k // 5), 1.02), (1, 1, 0.7), 8) for k in range(15)] + [L([(0, 0), (0.09, 0.06), (0.06, 0.24), (0, 0.42)], FIRE, (x, 0.05, 1.02), seg=7, smooth=False) for x in (-0.22, 0.05, 0.28)] + [L([(0.62, 0), (0.50, 0.4), (0.30, 0.9), (0.28, 1.6)], GREY, (0, 0.10, 1.45), seg=14, scale=(1, 0.75, 1))], x=-0.95, y=0.75)
	put(lambda: [L([(0, 0), (0.30, 0), (0.27, 0.10), (0.27, 0.46), (0.30, 0.50), (0, 0.50)], "7a5a48", seg=12), B((0.26, 0.20, 0.10), IRON, (0, 0, 0.55), bev=0.02), B((0.16, 0.14, 0.14), IRON, (0, 0, 0.66), bev=0.02), B((0.52, 0.22, 0.13), "5a5468", (0, 0, 0.79), bev=0.025), L([(0, 0), (0.09, 0), (0.0, 0.34)], "5a5468", (-0.24, 0, 0.80), (0, -90, 0), 12)], x=0.75, y=-0.35)
	put(lambda: [B((0.9, 0.5, 0.42), OAK, (0, 0, 0.21), bev=0.02), B((0.78, 0.38, 0.03), "8fc8e0", (0, 0, 0.40), bev=0)], x=1.45, y=0.95)
	put(lambda: [B((1.3, 0.06, 0.10), OAK, (0, 0, 1.75), bev=0.01)] + [R((-0.5 + 0.25 * k, -0.05, 1.72), (-0.5 + 0.25 * k, -0.05, 1.15), 0.016, (IRON, OAK)[k % 2], 6) for k in range(5)] + [B((0.16, 0.07, 0.10), IRON, (-0.5 + 0.5 * k, -0.05, 1.14), bev=0.01) for k in range(3)], x=0.9, y=1.32, solid=False)
	put(lambda: [S(0.16, ("4a4458", "ffb8e8*", "bfe8ff*")[k % 3], (-0.2 + 0.2 * (k % 3), 0.1 * (k // 3), 0.13 + 0.05 * (k % 2)), (1, 1, 0.8), 7) for k in range(6)], x=-1.7, y=-0.9, solid=False)
	light(-0.95, 0.6, 1.4, "ff9a4d", 5.0, 1.5, True)


# ---- round about Moonwell -----------------------------------------------------------------------------------------

def windmill():
	"""The tower; its sails are their own model, turned by the game about (0, -1.95, 7.4)."""
	put(lambda: C(3.1, 3.0, 0.35, GREY, seg=26), solid=False)
	put(lambda: [L([(2.45, 0.3), (2.30, 2.2)], "d9c9b0", seg=12, smooth=False), L([(2.30, 2.2), (1.72, 6.4)], "fff4e0", seg=12, smooth=False)] + [T(2.33, 0.09, WALNUT, (0, 0, 2.2), seg=12), T(1.75, 0.09, WALNUT, (0, 0, 6.35), seg=12)] + [R((math.cos(a) * 2.31, math.sin(a) * 2.31, 2.2), (math.cos(a) * 1.74, math.sin(a) * 1.74, 6.35), 0.07, WALNUT, 6) for a in [k * TAU / 12 for k in range(12)]])
	put(lambda: [L([(2.15, 6.35), (2.05, 6.6), (1.2, 8.1), (0.0, 8.9)], "b5654f", seg=12, smooth=False), S(0.14, GOLD, (0, 0, 8.98), seg=10), R((0, -0.9, 7.4), (0, -1.9, 7.4), 0.16, WALNUT, 12)], solid=False)
	put(lambda: [B((1.05, 0.18, 2.0), WALNUT, (0, -2.40, 1.35), bev=0.03), B((0.85, 0.10, 1.8), "5f7fae", (0, -2.48, 1.30), bev=0.02), S(0.05, GOLD, (0.28, -2.56, 1.25), seg=8), B((1.3, 0.6, 0.35), GREY, (0, -2.95, 0.18), bev=0.04)], solid=False)
	for z, a in ((3.6, -90), (5.0, -90), (3.6, 20), (4.4, 160)):
		r = 2.30 - (z - 2.2) * 0.138
		t = math.radians(a)
		put(lambda: [B((0.62, 0.12, 0.80), WALNUT, bev=0.02), B((0.46, 0.14, 0.62), "ffe9a8*", bev=0.01), B((0.05, 0.16, 0.62), WALNUT, bev=0), B((0.46, 0.16, 0.05), WALNUT, bev=0)], x=math.cos(t) * r, y=math.sin(t) * r, z=z, yaw=a + 90, solid=False)
	put(lambda: [S(0.17, "d9c39a", (0, 0, 0.18), (1, 0.8, 1.2), 10), S(0.17, "e3d0aa", (0.32, 0.05, 0.16), (1, 0.8, 1.1), 10), S(0.16, "d9c39a", (0.15, 0.02, 0.45), (1, 0.8, 1.0), 10)], x=1.5, y=-2.9, z=0.05, solid=False)


def sails():
	S(0.28, GOLD, (0, -0.05, 0), seg=12)
	for k in range(4):
		a = k * TAU / 4
		c, s = math.cos(a), math.sin(a)
		R((0, 0, 0), (c * 4.3, 0, s * 4.3), 0.07, WALNUT, 8, 0.045)
		for j in range(8):
			d = 0.9 + j * 0.46
			w = 0.95
			R((c * d, 0, s * d), (c * d - s * w, 0, s * d + c * w), 0.022, OAK, 5)
		R((c * 0.9 - s * 0.95, 0, s * 0.9 + c * 0.95), (c * 4.12 - s * 0.95, 0, s * 4.12 + c * 0.95), 0.022, OAK, 5)
		o = B((3.2, 0.02, 0.86), ("fbf3e2", "f4b6cf")[k % 2], (0, 0, 0), bev=0)
		o.matrix_basis = mi.Matrix.Rotation(-a, 4, "Y") @ mi.Matrix.Translation((2.52, 0.02, 0.50))


def watermill():
	"""A little mill on the stream; its wheel is its own model, at (-2.62, 0, 1.15)."""
	put(lambda: B((4.4, 5.2, 0.5), GREY, (0, 0, 0.0), bev=0.06), solid=False)
	put(lambda: [B((4.0, 4.8, 1.3), "bdb7cf", (0, 0, 0.85), bev=0.03), B((3.9, 4.7, 1.9), "fff4e0", (0, 0, 2.40), bev=0.02)] + [B((0.16, 0.16, 1.9), WALNUT, (x, y, 2.40), bev=0.02) for x in (-1.93, 0, 1.93) for y in (-2.33, 2.33)] + [B((4.05, 4.85, 0.16), WALNUT, (0, 0, z), bev=0.02) for z in (1.50, 3.35)])
	put(lambda: [prism([(-2.5, 0), (2.5, 0), (0, 2.0)], 4.9, "fff4e0", (0, 2.45, 3.42))] + [B((3.35, 5.7, 0.14), "b5654f", (s * 1.35, 0, 4.42), (0, s * 38.7, 0), 0.03) for s in (-1, 1)] + [B((3.40, 0.10, 0.06), "9a5240", (s * 1.35 , -2.6 + 0.52 * k, 4.51), (0, s * 38.7, 0), 0.01) for s in (-1, 1) for k in range(11)] + [R((0, -2.9, 5.46), (0, 2.9, 5.46), 0.10, "9a5240", 8)], solid=False)
	put(lambda: [B((1.0, 0.16, 1.95), WALNUT, (0, -2.44, 1.20), bev=0.02), B((0.82, 0.08, 1.78), TEAL, (0, -2.50, 1.16), bev=0.02), S(0.045, GOLD, (0.28, -2.57, 1.1), seg=8), B((1.2, 0.5, 0.25), GREY, (0, -2.80, 0.12), bev=0.03)], x=0.8, solid=False)
	for x, y, yaw in ((-0.9, -2.38, 0), (1.98, 0.9, 90), (1.98, -1.0, 90), (0, 2.38, 180)):
		put(lambda: [B((0.86, 0.10, 0.86), WALNUT, (0, -0.02, 0), bev=0.02), B((0.66, 0.12, 0.66), "ffe9a8*", (0, -0.03, 0), bev=0.01), B((0.05, 0.14, 0.66), WALNUT, (0, -0.03, 0), bev=0), B((0.66, 0.14, 0.05), WALNUT, (0, -0.03, 0), bev=0), B((0.90, 0.26, 0.16), OAK, (0, -0.14, -0.50), bev=0.02)] + [S(0.085, (PINK, HONEY, LILAC)[k % 3], (-0.34 + 0.17 * k, -0.15, -0.38), seg=8) for k in range(5)], x=x, y=y, z=2.45, yaw=yaw, solid=False)
	put(lambda: R((-2.0, 0, 1.15), (-3.1, 0, 1.15), 0.12, WALNUT, 12), solid=False)
	put(lambda: [B((0.5, 0.5, 1.5), "bdb7cf", (0, 0, 4.95), bev=0.03), B((0.62, 0.62, 0.12), GREY, (0, 0, 5.72), bev=0.02)], x=1.1, y=1.2, solid=False)


def waterwheel():
	"""Turns about X at the origin."""
	for x in (-0.38, 0.38):
		T(1.55, 0.07, WALNUT, (x, 0, 0), (0, 90, 0), 32)
		T(0.85, 0.05, WALNUT, (x, 0, 0), (0, 90, 0), 24)
		for k in range(8):
			a = k * TAU / 8
			R((x, 0, 0), (x, math.cos(a) * 1.55, math.sin(a) * 1.55), 0.045, OAK, 6)
	for k in range(16):
		a = k * TAU / 16
		o = B((0.80, 0.40, 0.05), PINE, (0, 0, 0), bev=0.01)
		o.matrix_basis = mi.Matrix.Rotation(a, 4, "X") @ mi.Matrix.Translation((0, 1.48, 0))
	R((-0.6, 0, 0), (0.6, 0, 0), 0.14, IRON, 12)


def stone_bridge():
	"""Over a stream running along X; walked along Y. Its deck is made solid by the game."""
	n = 13
	for i in range(n):
		t0, t1 = i / n, (i + 1) / n
		y0, y1 = -2.9 + 5.8 * t0, -2.9 + 5.8 * t1
		z = lambda t: 0.10 + 0.62 * math.sin(math.pi * t)
		B((2.5, (y1 - y0) * 1.05, 0.26), (PALE, GREY)[i % 2], (0, (y0 + y1) / 2, (z(t0) + z(t1)) / 2 - 0.10), (math.degrees(math.atan2(z(t1) - z(t0), y1 - y0)), 0, 0), 0.03)
		for s in (-1, 1):
			B((0.26, (y1 - y0) * 1.04, 0.62), (GREY, PALE)[i % 2], (s * 1.24, (y0 + y1) / 2, (z(t0) + z(t1)) / 2 + 0.24), (math.degrees(math.atan2(z(t1) - z(t0), y1 - y0)), 0, 0), 0.04)
	for s in (-1, 1):
		for y in (-2.9, 2.9):
			B((0.42, 0.42, 1.15), DEEP, (s * 1.24, y, 0.45), bev=0.04)
			S(0.20, "ffe2a8*" if s * y > 0 else PALE, (s * 1.24, y, 1.18), seg=12)


def wheat():
	"""A tuft of four ears for a field of hundreds: grains in two rows, a beard, and a leaf or two."""
	turned = lambda way: tuple(math.degrees(v) for v in way.to_track_quat("Z", "Y").to_euler())
	for k in range(5):
		a = k * 2.4 + 0.3
		out = Vector((math.cos(a), math.sin(a), 0))
		foot = out * 0.15 * math.sqrt(k)
		high = 0.60 + 0.07 * math.sin(k * 2.3)
		stem = (out * 0.13 + Vector((0, 0, 1))).normalized()
		mi.keep(mi.lathe([(0.010, 0), (0.006, high)], 3), "c9a24a", tuple(foot), turned(stem))
		ear = (out * 0.42 + Vector((0, 0, 1))).normalized()     # it hangs over a little
		side = ear.cross(Vector((-out.x, -out.y, 0.3))).normalized()
		from_ = foot + stem * high
		for j in range(5):
			for s in (-1, 1):
				way = (ear + side * s * 0.42).normalized()
				at = from_ + ear * (j * 0.040 + (0.018 if s > 0 else 0)) + side * s * 0.006
				fat = 0.021 - 0.0016 * j
				mi.keep(mi.lathe([(0, 0), (fat, 0.030), (0, 0.078)], 3), ("e3bb5e", "efcd7c", "d8ab4c")[(j + k + (s > 0)) % 3], tuple(at), turned(way), (1, 1, 1), False)
				if j % 2 == 0:
					mi.keep(mi.lathe([(0.0028, 0), (0, 0.15)], 3), "f0d998", tuple(at + way * 0.055), turned((ear + side * s * 0.22).normalized()))
		if k % 2 == 0:
			leaf = (out * 0.75 + Vector((0, 0, 0.8))).normalized()
			mi.keep(mi.lathe([(0.004, 0), (0.017, 0.09), (0, 0.27)], 3), "bfa352", tuple(foot + stem * high * 0.42), turned(leaf), (1, 1, 1), False)


def wheat_far():
	"""The same tuft from a few steps off: the ears whole, and nothing that's too thin to be seen."""
	for k in range(5):
		a = k * 2.4 + 0.3
		out = Vector((math.cos(a), math.sin(a), 0))
		foot = out * 0.15 * math.sqrt(k)
		high = 0.60 + 0.07 * math.sin(k * 2.3)
		stem = (out * 0.13 + Vector((0, 0, 1))).normalized()
		ear = (out * 0.42 + Vector((0, 0, 1))).normalized()
		turned = lambda way: tuple(math.degrees(v) for v in way.to_track_quat("Z", "Y").to_euler())
		mi.keep(mi.lathe([(0.013, 0), (0, high + 0.03)], 3), "c9a24a", tuple(foot), turned(stem))
		mi.keep(mi.lathe([(0, 0), (0.036, 0.09), (0, 0.33)], 3), ("dcb457", "e8c670", "d2a649")[k % 3], tuple(foot + stem * high), turned(ear), (1, 1, 1), False)


def river_bridge():
	"""Across the river west of the town: 24 m along X, the far end 0.7 m higher, on two piers."""
	n = 24
	lift = lambda t: 0.7 * (1 - t) + 1.3 * math.sin(math.pi * t)
	for i in range(n):
		t0, t1 = i / n, (i + 1) / n
		x0, x1 = -12 + 24 * t0, -12 + 24 * t1
		z = (lift(t0) + lift(t1)) / 2
		tip = (0, -math.degrees(math.atan2(lift(t1) - lift(t0), x1 - x0)), 0)
		B(((x1 - x0) * 1.05, 3.4, 0.42), (PALE, GREY)[i % 2], ((x0 + x1) / 2, 0, z - 0.21), tip, 0.04)
		for s in (-1, 1):
			B(((x1 - x0) * 1.04, 0.30, 0.80), (GREY, PALE)[i % 2], ((x0 + x1) / 2, s * 1.62, z + 0.36), tip, 0.05)
			B(((x1 - x0) * 1.05, 0.42, 0.12), DEEP, ((x0 + x1) / 2, s * 1.62, z + 0.80), tip, 0.03)
	for x in (-4.2, 4.2):
		z = lift((x + 12) / 24)
		L([(1.5, -8.0), (1.35, z - 1.2), (1.6, z - 0.35)], GREY, (x, 0, 0), seg=8, scale=(0.8, 1.35, 1), smooth=False)
		for s in (-1, 1):
			S(0.30, MOSS, (x + 0.5 * s, s * 1.7, z - 2.6), (1.2, 0.6, 1.4), 8)
	for t in (0.0, 0.5, 1.0):
		for s in (-1, 1):
			x, z = -12 + 24 * t, lift(t)
			B((0.5, 0.5, 1.3), DEEP, (x, s * 1.62, z + 0.35), bev=0.05)
			R((x, s * 1.62, z + 1.0), (x, s * 1.62, z + 1.75), 0.04, IRON)
			B((0.26, 0.26, 0.34), "ffe2a8*", (x, s * 1.62, z + 1.92), bev=0.03)
			L([(0.24, 0), (0, 0.20)], IRON, (x, s * 1.62, z + 2.09), seg=4, smooth=False)


def spout():
	"""Where the town's rill comes out of the terrace wall."""
	B((2.2, 0.5, 2.4), PALE, (0, 0.1, 1.2), bev=0.05)
	T(0.62, 0.12, GREY, (0, -0.18, 1.45), (90, 0, 0), 22)
	C(0.55, 0.55, 0.06, "3a4a5a", (0, -0.12, 1.45), (90, 0, 0), 20)
	S(0.30, DEEP, (0, -0.30, 1.98), (1.1, 0.8, 0.9), 12)
	for s in (-1, 1):
		S(0.06, GOLD, (s * 0.12, -0.52, 2.02), seg=8)
		L([(0.09, 0), (0, 0.22)], DEEP, (s * 0.20, -0.28, 2.18), (0, s * 20, 0), 6)
	for k in range(7):
		S(0.16, (LEAF, MOSS, LEAF2)[k % 3], (-0.95 + 0.32 * k, -0.16, 2.42), (1.2, 0.8, 0.7), 8)


def scarecrow():
	import make_festivals as mf
	mf.scarecrow()


def hay_pile():
	import make_festivals as mf
	mf.hay(1.1)
	mf.hay(1.0, 0.15, 0.60, 0, 12)
	mf.hay(0.9, 0.05, 0.28, 0.46, -6)


def cabbage():
	S(0.16, "a9cf7a", (0, 0, 0.17), seg=10)
	for k in range(7):
		a = k * TAU / 7
		o = S(0.19, LEAF if k % 2 else "8fc06a", (math.cos(a) * 0.15, math.sin(a) * 0.15, 0.13), (1, 0.9, 0.22), 10)
		o.rotation_euler = (0, -0.75, a)


def moonroot():
	for k in range(5):
		a = k * TAU / 5
		o = S(0.17, "8f7fd0" if k % 2 else "a99ae0", (math.cos(a) * 0.11, math.sin(a) * 0.11, 0.24), (0.55, 0.22, 1.5), 8)
		o.rotation_euler = (0, 0.55, a)
	S(0.10, "e3d4ff", (0, 0, 0.06), (1, 1, 0.8), 10)
	S(0.04, "cfe4ff*", (0, 0, 0.42), seg=8)


def pumpkin():
	import make_festivals as mf
	mf.pumpkin(0.24)


def soil():
	"""A raised bed, 1 m of it along X."""
	B((1.02, 0.86, 0.16), "6b4a3a", (0, 0, 0.05), bev=0.05)
	for k in range(6):
		S(0.10, "7a5846", (-0.42 + k * 0.17, -0.2 + 0.4 * (k % 2), 0.10), (1.3, 1, 0.5), 7)


# ---- the cable car up Frostpeak ----------------------------------------------------------------------------

def cable_cabin():
	"""Rides along Y, open at both ends; the bench is on +X and looks out over -X. Floor at 0, cable at 4.7."""
	ROOF, REDDER = "4f6aa8", "c8504a"
	for k in range(7):
		B((0.30, 2.80, 0.10), (OAK, PINE)[k % 2], (-0.93 + k * 0.31, 0, -0.05), bev=0.012)
	for s in (-1, 1):
		B((0.10, 2.90, 0.16), WALNUT, (s * 1.09, 0, -0.06), bev=0.02)
		B((2.20, 0.10, 0.14), WALNUT, (0, s * 1.38, -0.08), bev=0.02)
		for y in (-1, 1):
			B((0.12, 0.12, 2.30), WALNUT, (s * 1.05, y * 1.33, 1.15), bev=0.02)
			S(0.085, GOLD, (s * 1.05, y * 1.33, 0.98), seg=10)
			o = B((0.07, 0.42, 0.07), WALNUT, (s * 1.05, y * 1.14, 2.06), (y * 45, 0, 0), 0.01)
	for s, h in ((1, 0.98), (-1, 0.62)):
		B((0.06, 2.56, h - 0.12), REDDER, (s * 1.05, 0, h / 2), bev=0.012)
		B((0.13, 2.60, 0.08), CREAM, (s * 1.05, 0, h), bev=0.025)
		B((0.10, 2.60, 0.08), CREAM, (s * 1.05, 0, 0.08), bev=0.02)
		for k in range(5):
			S(0.055, GOLD, (s * 1.09, -1.0 + k * 0.5, h * 0.55), (0.5, 1, 1), 10)
	# the bench, its cushions and a folded blanket
	B((0.52, 2.30, 0.07), OAK, (0.72, 0, 0.45), bev=0.02)
	B((0.05, 2.30, 0.36), WALNUT, (0.50, 0, 0.24), bev=0.012)
	for k in range(3):
		B((0.48, 0.72, 0.09), (PINK, LILAC, PINK)[k], (0.72, -0.76 + k * 0.76, 0.52), bev=0.035, seg=2)
		B((0.10, 0.66, 0.40), (LILAC, PINK, LILAC)[k], (0.95, -0.76 + k * 0.76, 0.78), (0, 8, 0), 0.035, 2)
	B((0.36, 0.30, 0.10), TEAL, (0.72, 0.96, 0.62), bev=0.03, seg=2)
	# roof
	L([(0, 0), (1.42, 0), (1.46, 0.07), (1.36, 0.22), (1.02, 0.44), (0.42, 0.60), (0, 0.63)], ROOF, (0, 0, 2.30), seg=26, scale=(0.94, 1.18, 1))
	for k in range(26):
		a = k * TAU / 26
		S(0.09, (GOLD, CREAM)[k % 2], (math.cos(a) * 1.33, math.sin(a) * 1.67, 2.31), (1, 1, 0.9), 8)
	S(0.13, GOLD, (0, 0, 2.95), seg=12)
	# hanger, its two wheels on the cable
	R((0, 0, 2.90), (0.26, 0, 3.55), 0.055, IRON, 10)
	R((0.26, 0, 3.55), (0.26, 0, 4.72), 0.055, IRON, 10)
	R((0.26, -0.42, 4.72), (0.26, 0.42, 4.72), 0.05, IRON, 10)
	for y in (-0.40, 0.40):
		R((-0.07, y, 4.86), (0.28, y, 4.80), 0.03, IRON, 8)
		T(0.15, 0.045, COPPER, (0, y, 4.88), (0, 90, 0), 18)
		C(0.12, 0.12, 0.05, IRON, (-0.025, y, 4.88), (0, 90, 0), 14)
	# a lantern inside, flowers outside
	R((0, 0, 2.32), (0, 0, 2.12), 0.012, IRON, 6)
	C(0.10, 0.10, 0.20, "ffe2a8*", (0, 0, 1.90), seg=8)
	C(0.13, 0.03, 0.09, IRON, (0, 0, 2.09), seg=8)
	C(0.11, 0.11, 0.03, IRON, (0, 0, 1.88), seg=8)
	light(0, 0, 1.85, "ffd9a0", 5.0, 1.0)
	B((0.20, 1.50, 0.16), OAK, (-1.20, 0, 0.44), bev=0.02)
	for k in range(9):
		S(0.10, (LEAF, LEAF2, MOSS)[k % 3], (-1.21, -0.64 + k * 0.16, 0.55), (0.9, 1, 0.8), 8)
		S(0.045, (PINK, "fff4e0", ROSE)[k % 3], (-1.26 - 0.03 * (k % 2), -0.62 + k * 0.155, 0.63), seg=8)


def cable_station():
	"""The roof the cabin comes in under, 5.6 m clear, with the wheel the rope goes round."""
	for x in (-1.75, 1.75):
		for y in (-1.95, 1.95):
			B((0.30, 0.30, 5.7), WALNUT, (x, y, 2.85), bev=0.03)
			B((0.44, 0.44, 0.40), GREY, (x, y, 0.20), bev=0.05)
			B((0.12, 0.90, 0.12), OAK, (x, y - math.copysign(0.36, y), 5.18), (math.copysign(45, y), 0, 0), 0.015)
		B((0.24, 4.30, 0.26), OAK, (x, 0, 5.68), bev=0.03)
	for y in (-1.95, 1.95):
		B((3.80, 0.24, 0.26), OAK, (0, y, 5.70), bev=0.03)
	for s in (-1, 1):
		B((2.75, 5.0, 0.13), "b5654f", (s * 1.12, 0, 6.52), (0, s * 34, 0), 0.03)
		for k in range(10):
			B((2.80, 0.09, 0.06), "9a5240", (s * 1.12, -2.25 + 0.5 * k, 6.61), (0, s * 34, 0), 0.01)
	R((0, -2.6, 7.28), (0, 2.6, 7.28), 0.10, "9a5240", 8)
	for y in (-2.02, 1.90):
		prism([(-1.95, 0), (1.95, 0), (0, 1.32)], 0.10, CREAM, (0, y + 0.1, 5.82))
		S(0.17, GOLD, (0, y, 6.28), (1, 0.4, 1), 14)
	T(0.92, 0.075, IRON, (0, 0, 5.24), seg=32)
	T(0.92, 0.035, COPPER, (0, 0, 5.32), seg=32)
	for k in range(6):
		a = k * TAU / 6
		R((0, 0, 5.24), (math.cos(a) * 0.9, math.sin(a) * 0.9, 5.24), 0.035, IRON, 6)
	C(0.17, 0.17, 0.45, COPPER, (0, 0, 5.10), seg=14)
	for x in (-1.75, 1.75):   # lanterns
		R((x, -2.12, 3.1), (x, -2.42, 3.1), 0.025, IRON, 6)
		B((0.20, 0.20, 0.28), "ffe2a8*", (x, -2.42, 2.84), bev=0.02)
		L([(0.19, 0), (0, 0.16)], IRON, (x, -2.42, 2.99), seg=4, smooth=False)
	light(0, -2.4, 2.7, "ffd9a0", 7.0, 1.0)


def cable_deck():
	"""From the cabin's door at y = 0 back to the terrace, 6.2 m of boards with a rail each side."""
	for k in range(20):
		B((2.90, 0.29, 0.10), (OAK, PINE, "a87647")[k % 3], (0, 0.16 + k * 0.31, -0.05), bev=0.012)
	for s in (-1, 1):
		B((0.20, 6.2, 0.26), WALNUT, (s * 1.25, 3.1, -0.22), bev=0.03)
		for k in range(5):
			y = 0.15 + k * 1.45
			B((0.12, 0.12, 1.10), WALNUT, (s * 1.38, y, 0.52), bev=0.02)
			S(0.09, GOLD if k % 2 == 0 else CREAM, (s * 1.38, y, 1.12), seg=10)
		R((s * 1.38, 0.15, 0.96), (s * 1.38, 5.95, 0.96), 0.045, OAK, 8)
		R((s * 1.38, 0.15, 0.52), (s * 1.38, 5.95, 0.52), 0.030, OAK, 8)


def cable_bell():
	"""Rung to bring the cabin from the other end."""
	B((0.16, 0.16, 1.90), WALNUT, (0, 0, 0.95), bev=0.02)
	L([(0.20, 0), (0.14, 0.12), (0, 0.12)], GREY, seg=10)
	R((0, 0, 1.78), (0, -0.42, 1.78), 0.04, WALNUT, 8)
	R((0, 0, 1.45), (0, -0.30, 1.76), 0.03, OAK, 8)
	L([(0.15, 0), (0.135, 0.03), (0.095, 0.10), (0.08, 0.18), (0.04, 0.23), (0, 0.24)], GOLD, (0, -0.36, 1.48), seg=18)
	S(0.035, IRON, (0, -0.36, 1.47), seg=8)
	R((0, -0.36, 1.45), (0, -0.36, 1.12), 0.010, LINEN, 6)
	S(0.035, RED, (0, -0.36, 1.10), seg=8)
	B((0.52, 0.05, 0.32), OAK, (0, -0.10, 1.20), bev=0.02)
	prism([(-0.16, 0), (-0.02, 0), (-0.02, -0.06), (0.14, 0.03), (-0.02, 0.12), (-0.02, 0.06), (-0.16, 0.06)], 0.02, CREAM, (0, -0.12, 1.17))


# ---- umbrellas ------------------------------------------------------------------------------------------

def umbrella(top, trim):
	"""Held in a fist at 0: the shaft goes up past a hat, and the crook hangs below the hand."""
	import bmesh
	n = 10
	for k in range(n):   # a cloth panel between each pair of ribs, dipping at the hem
		a0, a1 = k * TAU / n, (k + 1) * TAU / n
		mid = (a0 + a1) / 2
		for r0, z0, r1, z1, col in ((0.02, 1.20, 0.30, 1.16, top), (0.30, 1.16, 0.55, 1.05, top), (0.55, 1.05, 0.73, 0.91, top), (0.73, 0.91, 0.83, 0.79, trim)):
			bm = bmesh.new()
			pts = [(r0, a0, z0), (r1, a0, z1), (r1 * 0.945, mid, z1 + 0.014), (r1, a1, z1), (r0, a1, z0), (r0 * 0.945, mid, z0 + 0.014)]
			ring = [[bm.verts.new((math.cos(a) * r, math.sin(a) * r, z + up)) for r, a, z in pts] for up in (0.0, 0.012)]
			bm.faces.new(ring[1])
			bm.faces.new(ring[0][::-1])
			for i in range(len(pts)):
				j = (i + 1) % len(pts)
				bm.faces.new((ring[0][i], ring[0][j], ring[1][j], ring[1][i]))
			mi.keep(bm, col, smooth=False)
		at = lambda r, z: (math.cos(a0) * r, math.sin(a0) * r, z)
		R(at(0.02, 0.90), at(0.42, 1.09), 0.006, GOLD, 5)
		R(at(0.73, 0.905), at(0.84, 0.775), 0.008, GOLD, 5)
		S(0.019, GOLD, at(0.845, 0.770), seg=6)
	R((0, 0, -0.10), (0, 0, 1.28), 0.013, WALNUT, 8)
	C(0.030, 0.030, 0.05, GOLD, (0, 0, 0.90), seg=10)
	S(0.030, GOLD, (0, 0, 1.29), seg=8)
	for k in range(7):   # the crook
		a0, a1 = math.pi + k * math.pi / 7, math.pi + (k + 1) * math.pi / 7
		R((0.055 + math.cos(a0) * 0.055, 0, -0.10 + math.sin(a0) * 0.055), (0.055 + math.cos(a1) * 0.055, 0, -0.10 + math.sin(a1) * 0.055), 0.016, WALNUT, 8)


def umbrella_rose():
	umbrella("e58aa8", "fff4e0")


def umbrella_teal():
	umbrella("5fa8a0", "ffe2b0")


def umbrella_honey():
	umbrella("f0b85a", "fff4e0")


def umbrella_lilac():
	umbrella("9a86d6", "f4d0e4")


# ---- what carries a factory's goods across the island (couriers.gd): vehicles look along -Y ---------------

PUMP, PUMP2, VINE = "f0913e", "e07a2c", "6f9a4a"


def pumpkin_carriage():
	for k in range(12):   # the pumpkin, in ribs
		a = k * TAU / 12
		S(0.40, PUMP if k % 2 else PUMP2, (math.cos(a) * 0.42, math.sin(a) * 0.52 + 0.35, 1.22), (1.0, 1.0, 1.72), 12)
	S(0.62, PUMP2, (0, 0.35, 1.22), (1, 1.1, 1.0), 14)
	L([(0, 0), (0.30, 0.0), (0.16, 0.12), (0.07, 0.30), (0.10, 0.42), (0, 0.44)], VINE, (0, 0.35, 1.84), (8, 10, 0), 9)
	for a in (0.4, 2.5, 4.6):
		S(0.17, LEAF, (math.cos(a) * 0.30, 0.35 + math.sin(a) * 0.32, 1.90), (1.5, 1.0, 0.22), 8)
	for sx in (-1, 1):   # round windows with a light behind
		C(0.27, 0.27, 0.05, GOLD, (sx * 0.80, 0.35, 1.30), (0, sx * 90, 0), 20)
		C(0.21, 0.21, 0.06, "ffd98a*", (sx * 0.81, 0.35, 1.30), (0, sx * 90, 0), 20)
		B((0.03, 0.42, 0.035), GOLD, (sx * 0.87, 0.35, 1.30), bev=0)
		B((0.03, 0.035, 0.42), GOLD, (sx * 0.87, 0.35, 1.30), bev=0)
	B((1.20, 2.30, 0.12), WALNUT, (0, 0.05, 0.60), bev=0.03)
	for sx in (-1, 1):   # curling runners along the side
		pts = [(sx * 0.62, -1.35, 0.98), (sx * 0.62, -1.42, 0.76), (sx * 0.62, -1.15, 0.60), (sx * 0.62, 0.2, 0.52), (sx * 0.62, 1.15, 0.62), (sx * 0.62, 1.38, 0.86), (sx * 0.62, 1.26, 1.04)]
		for p, q in zip(pts, pts[1:]):
			R(p, q, 0.04, GOLD, 7)
			S(0.04, GOLD, q, seg=7)
	B((1.04, 0.46, 0.09), OAK, (0, -0.68, 0.98), bev=0.03)   # the driver's bench
	B((0.96, 0.42, 0.08), ROSE, (0, -0.68, 1.06), bev=0.035, seg=2)
	B((1.04, 0.09, 0.40), OAK, (0, -0.47, 1.22), bev=0.03)
	B((0.96, 0.34, 0.32), WALNUT, (0, -0.66, 0.80), bev=0.02)
	B((1.04, 0.34, 0.06), OAK, (0, -1.22, 0.78), (-24, 0, 0), bev=0.015)
	for sx in (-1, 1):   # lanterns on hooks
		R((sx * 0.60, -1.05, 0.62), (sx * 0.72, -1.15, 1.62), 0.022, IRON, 7)
		S(0.10, "ffe2a8*", (sx * 0.72, -1.22, 1.50), (1, 1, 1.15), 10)
		C(0.12, 0.02, 0.10, GOLD, (sx * 0.72, -1.22, 1.60), seg=8)
	for sx in (-1, 1):
		R((sx * 0.30, -1.10, 0.62), (sx * 0.26, -2.60, 0.86), 0.028, OAK, 7)
	B((1.10, 0.50, 0.07), OAK, (0, 1.10, 0.74), bev=0.02)   # the rack at the back


def carriage_wheel():
	"""Its hub at the origin, turning round X."""
	T(0.40, 0.05, WALNUT, rot=(0, 90, 0), seg=26)
	T(0.44, 0.02, GOLD, rot=(0, 90, 0), seg=26)
	for k in range(8):
		a = k * TAU / 8
		R((0, 0, 0), (0, math.cos(a) * 0.39, math.sin(a) * 0.39), 0.022, OAK, 6)
	C(0.09, 0.07, 0.14, GOLD, (-0.07, 0, 0), (0, 90, 0), 12)


def cloud_pony():
	white, blush = "f7f3ff", "e6dcfa"
	for x, y, z, r in ((0, 0.42, 0.95, 0.36), (0, 0.10, 0.98, 0.38), (0, -0.24, 1.00, 0.35), (0.16, 0.2, 0.84, 0.28), (-0.16, 0.2, 0.84, 0.28), (0, 0.62, 1.02, 0.26)):
		S(r, white, (x, y, z), seg=12)
	S(0.24, white, (0, -0.48, 1.30), (0.9, 0.9, 1.35), 12)
	S(0.22, white, (0, -0.66, 1.62), (0.85, 1.25, 0.95), 12)
	S(0.13, blush, (0, -0.90, 1.55), (0.95, 0.9, 0.85), 10)
	for sx in (-1, 1):
		S(0.035, NAVY, (sx * 0.155, -0.78, 1.68), (0.6, 1, 1.2), 8)
		L([(0, 0), (0.06, 0.02), (0.045, 0.12), (0, 0.19)], blush, (sx * 0.11, -0.52, 1.78), (12, sx * 14, 0), 8)
		for y in (-0.24, 0.44):   # legs that thin away into nothing
			for k in range(4):
				S(0.13 - 0.022 * k, white if k < 2 else blush, (sx * 0.19, y, 0.66 - k * 0.15), seg=9)
	for k in range(6):   # the mane, and the tail
		S(0.12, LILAC if k % 2 else "f4b6cf", (0, -0.44 + 0.05 * k, 1.84 - 0.12 * k), (0.8, 1, 1), 8)
	for k in range(4):
		S(0.13 - 0.015 * k, LILAC if k % 2 else "f4b6cf", (0, 0.86 + 0.09 * k, 1.05 - 0.13 * k), seg=8)
	T(0.33, 0.035, GOLD, (0, -0.10, 0.98), (90, 0, 0), 20)
	S(0.06, "ffe08a*", (0, -0.74, 1.36), seg=8)


def cargo_load():
	"""Boxes and sacks, for whatever is carrying something."""
	B((0.44, 0.40, 0.36), OAK, (-0.24, 0, 0.18), bev=0.02)
	B((0.46, 0.06, 0.38), WALNUT, (-0.24, 0, 0.19), bev=0.01)
	B((0.36, 0.34, 0.28), PINE, (0.22, 0.02, 0.14), (0, 0, 12), bev=0.02)
	S(0.17, LINEN, (0.20, 0.0, 0.40), (1.1, 1, 0.9), 10)
	C(0.05, 0.07, 0.08, LINEN, (0.20, 0, 0.52), seg=8)
	S(0.10, ROSE, (-0.26, 0.02, 0.44), seg=9)
	S(0.09, HONEY, (-0.12, -0.06, 0.42), seg=9)


def carriage_stop():
	C(0.92, 0.84, 0.14, STONE, seg=9)
	for sx in (-1, 1):
		C(0.075, 0.06, 2.20, WALNUT, (sx * 0.62, 0.35, 0.10), seg=8)
		R((sx * 0.62, 0.35, 1.75), (sx * 0.28, 0.35, 2.12), 0.04, WALNUT, 6)
	for k in range(5):   # a little striped roof
		B((0.32, 1.10, 0.05), PUMP if k % 2 == 0 else CREAM, (-0.64 + k * 0.32, 0.12, 2.36), (14, 0, 0), bev=0.01)
		C(0.16, 0.16, 0.05, PUMP if k % 2 == 0 else CREAM, (-0.64 + k * 0.32, -0.42, 2.20), (90, 0, 0), 14)
	B((1.12, 0.36, 0.08), OAK, (0, 0.32, 0.56), bev=0.02)
	B((1.12, 0.07, 0.34), OAK, (0, 0.50, 0.86), bev=0.02)
	for sx in (-1, 1):
		B((0.08, 0.32, 0.42), WALNUT, (sx * 0.46, 0.32, 0.33), bev=0.01)
	C(0.045, 0.04, 1.75, WALNUT, (0.72, -0.52, 0.10), seg=7)
	C(0.24, 0.24, 0.05, GOLD, (0.72, -0.53, 1.92), (90, 0, 0), 20)
	S(0.15, PUMP, (0.72, -0.60, 1.92), (1.15, 0.4, 0.9), 12)
	C(0.02, 0.015, 0.09, VINE, (0.72, -0.60, 2.03), seg=6)
	S(0.24, PUMP, (-0.66, -0.45, 0.33), (1.15, 1.15, 0.85), 12)
	C(0.03, 0.02, 0.12, VINE, (-0.66, -0.45, 0.52), seg=6)
	S(0.10, "ffe2a8*", (0, 0.20, 2.02), (1, 1, 1.2), 10)


def lily_raft():
	pts = [(math.cos(a) * 1.62, math.sin(a) * 1.95) for a in [math.radians(108 + k * 324 / 34) for k in range(35)]] + [(0, 0.35)]
	prism(pts, 0.10, "6fae62", (0, 0, 0.06), (-90, 0, 0))
	for k in range(34):   # its turned-up rim, and veins
		a, b = math.radians(108 + k * 324 / 34), math.radians(108 + (k + 1) * 324 / 34)
		R((math.cos(a) * 1.60, math.sin(a) * 1.93, 0.16), (math.cos(b) * 1.60, math.sin(b) * 1.93, 0.16), 0.075, "8fc873", 7)
	for k in range(9):
		a = math.radians(130 + k * 35)
		R((0, 0.2, 0.12), (math.cos(a) * 1.5, math.sin(a) * 1.8, 0.14), 0.022, "a6d68a", 5)
	B((1.05, 0.95, 0.08), OAK, (0, 0.95, 0.18), bev=0.02)
	B((0.86, 0.34, 0.30), OAK, (0, -0.42, 0.30), bev=0.03)
	B((0.80, 0.32, 0.08), ROSE, (0, -0.42, 0.49), bev=0.03, seg=2)
	C(0.045, 0.035, 1.55, WALNUT, (0, -1.45, 0.12), (-8, 0, 0), 8)
	R((0, -1.65, 1.62), (0, -1.95, 1.50), 0.022, IRON, 6)
	S(0.14, "ffe2a8*", (0, -1.95, 1.33), (1, 1, 1.2), 12)
	C(0.16, 0.03, 0.12, GOLD, (0, -1.95, 1.45), seg=9)
	for k in range(9):   # a water lily at the stern
		a = k * TAU / 9
		S(0.17, PINK if k % 2 else "ffd9e6", (0.98 + math.cos(a) * 0.14, 1.15 + math.sin(a) * 0.14, 0.26), (0.8, 0.8, 1.0), 8)
	S(0.09, "ffe08a*", (0.98, 1.15, 0.36), seg=8)


def raft_dock():
	for sx in (-1, 1):
		for y in (-0.85, 0.85):
			C(0.10, 0.09, 2.6, WALNUT, (sx * 0.80, y, -1.6), seg=8)
			S(0.11, GOLD, (sx * 0.80, y, 1.02), (1, 1, 0.7), 8)
	for k in range(7):
		B((1.86, 0.25, 0.08), OAK if k % 2 else PINE, (0, -0.84 + k * 0.28, 0.36), bev=0.015)
	for sx in (-1, 1):
		R((sx * 0.80, -0.85, 0.85), (sx * 0.80, 0.85, 0.85), 0.03, LINEN, 6)
	C(0.05, 0.045, 2.0, WALNUT, (-0.62, 0.62, 0.36), seg=7)
	R((-0.62, 0.62, 2.26), (-0.12, 0.62, 2.26), 0.03, WALNUT, 6)
	pts = [(math.cos(a) * 0.32, math.sin(a) * 0.32) for a in [math.radians(110 + k * 320 / 20) for k in range(21)]] + [(0, 0.04)]
	prism(pts, 0.05, "6fae62", (-0.12, 0.62, 1.86))
	S(0.10, PINK, (-0.12, 0.55, 1.86), (1, 0.6, 1), 9)
	S(0.10, "ffe2a8*", (0.62, 0.62, 0.62), (1, 1, 1.2), 10)
	B((0.56, 0.50, 0.42), OAK, (0.42, 0.10, 0.61), bev=0.02)
	B((0.58, 0.06, 0.44), WALNUT, (0.42, 0.10, 0.62), bev=0.01)


NIGHT, SILVER = "4a4f8f", "c9d2f2"


def moonrail_engine():
	B((1.02, 2.20, 0.16), NIGHT, (0, 0, 0.26), bev=0.05, seg=2)
	L([(0, 0), (0.36, 0), (0.42, 0.10), (0.42, 1.10), (0.34, 1.26), (0, 1.30)], NIGHT, (0, 0.20, 0.74), (90, 0, 0), 20)
	for y in (-0.10, -0.55, -0.95):
		T(0.43, 0.03, GOLD, (0, y + 0.10, 0.74), (90, 0, 0), 24)
	for k in range(12):   # the crescent on her nose
		a, b = math.radians(50 + k * 260 / 12), math.radians(50 + (k + 1) * 260 / 12)
		w = 0.03 + 0.055 * math.sin(math.pi * (k + 0.5) / 12)
		R((math.cos(a) * 0.40, -1.20, 0.78 + math.sin(a) * 0.40), (math.cos(b) * 0.40, -1.20, 0.78 + math.sin(b) * 0.40), w, "ffe9a8*", 8)
	S(0.13, "fff6d8*", (0.06, -1.16, 0.78), seg=12)
	L([(0, 0), (0.09, 0), (0.07, 0.20), (0.15, 0.40), (0.12, 0.40), (0, 0.36)], GOLD, (0, -0.62, 1.12), seg=12)
	S(0.12, GOLD, (0, -0.15, 1.18), (1, 1, 0.8), 12)
	for sx in (-1, 1):   # the cab
		B((0.07, 0.80, 0.52), NIGHT, (sx * 0.47, 0.64, 0.60), bev=0.03)
		for y in (0.28, 1.00):
			C(0.035, 0.035, 0.80, GOLD, (sx * 0.46, y, 0.84), seg=8)
	B((1.0, 0.07, 0.52), NIGHT, (0, 1.02, 0.60), bev=0.03)
	B((0.84, 0.36, 0.10), ROSE, (0, 0.76, 0.66), bev=0.035, seg=2)
	B((0.84, 0.34, 0.28), WALNUT, (0, 0.76, 0.47), bev=0.02)
	L([(0.72, 0), (0.70, 0.07), (0.45, 0.20), (0, 0.27)], NIGHT, (0, 0.64, 1.62), seg=20, scale=(0.86, 0.86, 1))
	L([(0, 0), (0.72, 0), (0.72, 0.03), (0, 0.03)], GOLD, (0, 0.64, 1.60), seg=20, scale=(0.88, 0.88, 1))
	S(0.07, "ffe08a*", (0, 0.64, 1.93), seg=8)
	for sx in (-1, 1):
		for y in (-0.72, 0.0, 0.72):
			C(0.20, 0.20, 0.07, SILVER, (sx * 0.42 - 0.035, y, 0.20), (0, 90, 0), 16)
			C(0.07, 0.07, 0.10, GOLD, (sx * 0.42 - 0.05, y, 0.20), (0, 90, 0), 10)


def moonrail_car():
	B((1.02, 1.80, 0.14), NIGHT, (0, 0, 0.27), bev=0.05, seg=2)
	for sx in (-1, 1):
		B((0.06, 1.72, 0.36), "6f76b8", (sx * 0.48, 0, 0.52), bev=0.025)
		B((0.08, 1.80, 0.05), GOLD, (sx * 0.48, 0, 0.72), bev=0.015)
		for y in (-0.55, 0.55):
			C(0.20, 0.20, 0.07, SILVER, (sx * 0.42 - 0.035, y, 0.20), (0, 90, 0), 16)
			C(0.07, 0.07, 0.10, GOLD, (sx * 0.42 - 0.05, y, 0.20), (0, 90, 0), 10)
		for y in (-0.5, 0, 0.5):
			S(0.05, "ffe9a8*", (sx * 0.52, y, 0.54), (0.5, 1, 1), 8)
	for sy in (-1, 1):
		B((1.0, 0.06, 0.36), "6f76b8", (0, sy * 0.86, 0.52), bev=0.025)
		B((1.04, 0.08, 0.05), GOLD, (0, sy * 0.86, 0.72), bev=0.015)
		R((0, sy * 0.88, 0.26), (0, sy * 1.16, 0.26), 0.035, GOLD, 7)


def moonrail_post():
	"""The rails go over it along Y, 2.62 up."""
	L([(0, 0), (0.62, 0), (0.55, 0.16), (0.40, 0.22), (0, 0.22)], STONE, seg=8, smooth=False)
	L([(0, 0), (0.20, 0), (0.13, 0.5), (0.12, 1.5), (0.20, 2.1), (0, 2.12)], NIGHT, (0, 0, 0.18), seg=10)
	for z in (0.62, 1.66):
		T(0.145, 0.03, GOLD, (0, 0, z), seg=18)
	for sx in (-1, 1):
		pts = [(sx * 0.10, 0, 1.75), (sx * 0.42, 0, 1.95), (sx * 0.60, 0, 2.25), (sx * 0.50, 0, 2.50)]
		for p, q in zip(pts, pts[1:]):
			R(p, q, 0.055, NIGHT, 8)
			S(0.055, NIGHT, q, seg=8)
		S(0.09, "cfe0ff*", (sx * 0.66, 0, 2.05), (1, 1, 1.3), 9)
	B((1.30, 0.34, 0.12), OAK, (0, 0, 2.50), bev=0.03)
	for k in range(5):
		a = k * TAU / 5
		S(0.10, MOSS, (math.cos(a) * 0.52, math.sin(a) * 0.52, 0.16), (1.4, 1.1, 0.5), 7)


def moonrail_station():
	"""The rails go through it along Y, 2.62 up."""
	C(1.08, 1.0, 0.18, STONE, seg=12)
	for sx in (-1, 1):
		for sy in (-1, 1):
			C(0.09, 0.075, 5.05, NIGHT, (sx * 0.98, sy * 0.78, 0.10), seg=8)
			T(0.10, 0.025, GOLD, (sx * 0.98, sy * 0.78, 0.9), seg=14)
			R((sx * 0.98, sy * 0.78, 4.35), (sx * 0.52, sy * 0.78, 5.0), 0.05, NIGHT, 7)
		B((0.52, 2.30, 0.10), OAK, (sx * 1.02, 0, 2.62), bev=0.02)
		B((0.50, 2.20, 0.12), WALNUT, (sx * 1.02, 0, 2.52), bev=0.02)
		R((sx * 1.24, -1.10, 3.35), (sx * 1.24, 1.10, 3.35), 0.03, GOLD, 7)
		for y in (-1.10, -0.37, 0.37, 1.10):
			R((sx * 1.24, y, 2.64), (sx * 1.24, y, 3.35), 0.022, GOLD, 6)
		S(0.13, "cfe0ff*", (sx * 0.98, -0.92, 4.10), (1, 1, 1.3), 10)
		C(0.14, 0.03, 0.10, GOLD, (sx * 0.98, -0.92, 4.23), seg=9)
	L([(1.55, 0), (1.58, 0.06), (1.10, 0.42), (0.55, 0.72), (0, 0.84)], NIGHT, (0, 0, 5.08), seg=8, smooth=False)
	L([(0, 0), (1.55, 0), (1.55, 0.05), (0, 0.05)], GOLD, (0, 0, 5.05), seg=8, smooth=False)
	C(0.03, 0.02, 0.45, GOLD, (0, 0, 5.88), seg=7)
	for k in range(10):   # a moon on the roof
		a, b = math.radians(60 + k * 24), math.radians(84 + k * 24)
		w = 0.025 + 0.05 * math.sin(math.pi * (k + 0.5) / 10)
		R((math.cos(a) * 0.26, 0, 6.52 + math.sin(a) * 0.26), (math.cos(b) * 0.26, 0, 6.52 + math.sin(b) * 0.26), w, "ffe9a8*", 8)
	C(0.06, 0.05, 2.4, WALNUT, (0.60, 0.72, 0.15), seg=7)   # the ladder up
	C(0.06, 0.05, 2.4, WALNUT, (1.0, 0.72, 0.15), seg=7)
	for k in range(8):
		R((0.60, 0.72, 0.42 + k * 0.28), (1.0, 0.72, 0.42 + k * 0.28), 0.022, OAK, 6)
	B((0.60, 0.54, 0.46), OAK, (-0.45, 0.30, 0.41), bev=0.02)
	B((0.62, 0.07, 0.48), WALNUT, (-0.45, 0.30, 0.42), bev=0.01)
	B((0.46, 0.42, 0.34), PINE, (0.15, -0.42, 0.35), (0, 0, 18), bev=0.02)


# ---- what lies about to be found (finds_view.gd) -----------------------------------------------------------

def find_starshard():
	for k in range(5):
		a = k * TAU / 5
		rock(math.cos(a) * 0.36, math.sin(a) * 0.36, 0.20, 0.16 + 0.05 * (k % 2), GREY if k % 2 else DEEP)
	for x, y, h, r, tilt, turn, col in ((0, 0, 0.95, 0.15, 6, 0, "9fc4ff*"), (0.17, 0.05, 0.58, 0.10, 26, 0, "c4b4ff*"), (-0.16, 0.08, 0.50, 0.09, -30, 0, "bfe4ff*"), (0.02, -0.18, 0.42, 0.08, 8, 90, "9fc4ff*"), (0.03, 0.19, 0.38, 0.08, -20, 60, "d9ccff*")):
		L([(0, 0), (r, 0.02), (r * 0.9, h * 0.66), (0, h)], col, (x, y, 0.04), (0, tilt, turn), 6, smooth=False)


def find_golden_sprout():
	for k in range(6):
		a = k * TAU / 6
		S(0.15, "6b4a34" if k % 2 else "7d583e", (math.cos(a) * 0.20, math.sin(a) * 0.20, 0.03), (1.2, 1.2, 0.5), 8)
	R((0, 0, 0.05), (0.02, 0, 0.55), 0.028, "d9a51f*", 7)
	for s in (-1, 1):
		for k in range(5):
			t = k / 4
			S(0.11 * math.sin(math.pi * (0.25 + 0.7 * t)) + 0.02, "ffd34d*", (0.02 + s * (0.06 + 0.30 * t), 0, 0.56 + 0.17 * math.sin(t * 2.4)), (1.15, 1.0, 0.35), 9)
	S(0.06, "fff0a8*", (0.02, 0, 0.62), (0.8, 0.8, 1.6), 8)
	for k in range(5):
		a = k * TAU / 5 + 0.4
		S(0.075, LEAF if k % 2 else LEAF2, (math.cos(a) * 0.30, math.sin(a) * 0.30, 0.08), (1.7, 0.8, 0.5), 7)


def wishing_well():
	L([(0, 0), (0.92, 0), (0.92, 0.10), (0, 0.10)], DEEP, seg=12, smooth=False)
	for row in range(3):   # its ring of stones
		for k in range(11):
			a = (k + 0.5 * (row % 2)) * TAU / 11
			B((0.40, 0.22, 0.22), (GREY, PALE, "b6afcc")[(k + row) % 3], (math.cos(a) * 0.70, math.sin(a) * 0.70, 0.21 + row * 0.225), (0, 0, math.degrees(a) + 90), bev=0.04)
	L([(0.60, 0), (0.86, 0), (0.86, 0.08), (0.60, 0.08)], PALE, (0, 0, 0.76), seg=22)
	C(0.60, 0.60, 0.02, "2c2f6b", (0, 0, 0.60), seg=24)
	C(0.52, 0.52, 0.02, "5f8fe8*", (0, 0, 0.615), seg=24)
	for k in range(9):
		a, r = k * 2.4, 0.08 + 0.045 * k
		S(0.022 + 0.008 * (k % 3), "fff3c4*", (math.cos(a) * r, math.sin(a) * r, 0.64), (1, 1, 0.5), 6)
	for sx in (-1, 1):
		B((0.13, 0.13, 1.60), WALNUT, (sx * 0.74, 0, 1.55), bev=0.02)
	R((-0.74, 0, 1.92), (0.74, 0, 1.92), 0.055, OAK, 10)
	T(0.075, 0.025, LINEN, (0.02, 0, 1.92), (0, 90, 0), 14)
	R((0.02, 0, 1.86), (0.02, 0, 1.34), 0.014, LINEN, 6)
	L([(0, 0), (0.11, 0), (0.14, 0.22), (0.12, 0.22), (0.10, 0.03), (0, 0.03)], OAK, (0.02, 0, 1.06), seg=12)
	T(0.13, 0.012, GOLD, (0.02, 0, 1.22), seg=16)
	R((0.80, 0, 1.92), (0.96, 0, 1.92), 0.02, IRON, 6)
	R((0.96, 0, 1.92), (0.96, 0, 1.72), 0.02, IRON, 6)
	for sy in (-1, 1):   # a roof the colour of the night
		B((1.92, 0.92, 0.07), "4a4f8f", (0, sy * 0.36, 2.52), (sy * -38, 0, 0), bev=0.02)
		for k in range(3):
			B((1.96, 0.05, 0.05), "6f76b8", (0, sy * (0.12 + 0.25 * k), 2.75 - 0.195 * k), (sy * -38, 0, 0), bev=0.01)
	R((-1.0, 0, 2.80), (1.0, 0, 2.80), 0.05, GOLD, 8)
	for k in range(10):
		a, b = math.radians(60 + k * 24), math.radians(84 + k * 24)
		w = 0.015 + 0.035 * math.sin(math.pi * (k + 0.5) / 10)
		R((math.cos(a) * 0.17, 0, 3.04 + math.sin(a) * 0.17), (math.cos(b) * 0.17, 0, 3.04 + math.sin(b) * 0.17), w, "ffe9a8*", 8)
	for k in range(6):
		a = k * TAU / 6 + 0.2
		S(0.12, MOSS if k % 2 else LEAF, (math.cos(a) * 0.90, math.sin(a) * 0.90, 0.12), (1.5, 1.0, 0.6), 8)


# ---- Gloomlings (gloomling_view.gd). What is pure white takes the colour of whoever it is; fronts look along -Y ---

WHITE = "ffffff"


def hushcap_body():
	L([(0, 0), (0.17, 0.0), (0.235, 0.07), (0.225, 0.19), (0.16, 0.31), (0.12, 0.40), (0, 0.42)], CREAM, seg=18)
	for sx in (-1, 1):
		S(0.075, "f3dcc0", (sx * 0.10, -0.10, 0.03), (1.0, 1.35, 0.6), 10)   # feet
		S(0.055, "f3dcc0", (sx * 0.205, -0.06, 0.20), (0.7, 0.8, 1.35), 9)   # little arms
		S(0.036, "ffb3c0", (sx * 0.135, -0.165, 0.165), (1.0, 0.45, 0.65), 8)
	T(0.155, 0.022, "f3dcc0", (0, 0, 0.33), seg=20)


def hushcap_cap():
	L([(0, 0.02), (0.20, -0.02), (0.345, -0.055), (0.375, -0.02), (0.355, 0.07), (0.28, 0.19), (0.16, 0.27), (0, 0.30)], WHITE, seg=24)
	for a, up, r in ((0.3, 0.10, 0.052), (1.5, 0.17, 0.040), (2.5, 0.07, 0.056), (3.7, 0.15, 0.045), (4.9, 0.09, 0.050), (5.7, 0.20, 0.034)):
		d = 0.345 - up * 0.72 if up < 0.12 else 0.30 - (up - 0.12) * 1.25
		S(r, "fff6dc", (math.cos(a) * d, math.sin(a) * d, up), (1, 1, 0.6), 9)
	for k in range(12):
		a = k * TAU / 12
		R((math.cos(a) * 0.13, math.sin(a) * 0.13, 0.0), (math.cos(a) * 0.33, math.sin(a) * 0.33, -0.045), 0.007, "ead9bd", 4)


def eyes_open(sx, y, z, r, gap):
	for s in (-1, 1):
		S(r, "2f2440", (s * gap, y, z), (0.8, 0.55, 1.15), 12)
		S(r * 0.32, "fffdf6*", (s * gap - r * 0.18, y - r * 0.52, z + r * 0.42), seg=7)


def eyes_shut(y, z, r, gap):
	for s in (-1, 1):
		for k in range(5):
			a, b = math.radians(200 + k * 28), math.radians(228 + k * 28)
			R((s * gap + math.cos(a) * r, y - r * 0.15, z + math.sin(a) * r * 0.75 + r * 0.4), (s * gap + math.cos(b) * r, y - r * 0.15, z + math.sin(b) * r * 0.75 + r * 0.4), r * 0.17, "2f2440", 5)


def hushcap_eyes_open():
	eyes_open(1, -0.197, 0.225, 0.042, 0.085)
	S(0.013, "c46a6a", (0, -0.215, 0.175), (1.3, 0.5, 0.8), 7)


def hushcap_eyes_shut():
	eyes_shut(-0.205, 0.215, 0.040, 0.085)


def wick_body():
	S(0.155, "8a6f9c", (0, 0, 0.06), (0.9, 0.95, 1.0), 14)   # a round fluffy moth
	for k in range(11):
		a = k * TAU / 11
		S(0.060, "f2e6d8", (math.cos(a) * 0.115, math.sin(a) * 0.115, 0.155), (1, 1, 0.8), 8)
	S(0.125, "8a6f9c", (0, -0.03, 0.255), (1, 0.95, 0.92), 14)
	L([(0, 0), (0.10, 0.02), (0.115, 0.10), (0.06, 0.20), (0, 0.23)], WHITE, (0, 0.01, -0.17), seg=14)   # the light it carries
	for sx in (-1, 1):
		pts = [(sx * 0.045, -0.05, 0.36), (sx * 0.085, -0.09, 0.44), (sx * 0.15, -0.12, 0.485)]
		for p, q in zip(pts, pts[1:]):
			R(p, q, 0.011, "6a5380", 5)
		S(0.026, "f2e6d8", pts[-1], (1, 1, 1.4), 7)
		S(0.022, "ffb3c0", (sx * 0.082, -0.128, 0.225), (1, 0.5, 0.7), 7)


def wick_wing():
	"""The right one, from its root; the game turns it round for the left."""
	upper = [(0, 0.02), (0.10, 0.17), (0.27, 0.27), (0.43, 0.25), (0.47, 0.13), (0.38, 0.02), (0.20, -0.04), (0.04, -0.03)]
	lower = [(0.02, 0.0), (0.18, -0.03), (0.32, -0.08), (0.34, -0.20), (0.22, -0.26), (0.10, -0.17)]
	def bow(points):   # rounded, as wings are
		n = len(points)
		out = []
		for i in range(n):
			a, b, c, d = (points[(i + j - 1) % n] for j in range(4))
			for t in (0, 0.25, 0.5, 0.75):
				out.append(tuple(0.5 * (2 * b[m] + (c[m] - a[m]) * t + (2 * a[m] - 5 * b[m] + 4 * c[m] - d[m]) * t * t + (3 * b[m] - a[m] - 3 * c[m] + d[m]) * t ** 3) for m in (0, 1)))
		return out
	upper, lower = bow(upper), bow(lower)
	prism(upper, 0.016, WHITE, (0, 0.008, 0))
	prism(lower, 0.014, "f2e6d8", (0, 0.016, 0))
	for x, z, r in ((0.32, 0.16, 0.055), (0.22, -0.15, 0.038)):
		C(r, r, 0.024, "8a6f9c", (x, 0.012, z), (90, 0, 0), 14)
		C(r * 0.5, r * 0.5, 0.030, "fff6dc", (x, 0.015, z), (90, 0, 0), 12)


def wick_eyes_open():
	eyes_open(1, -0.138, 0.262, 0.036, 0.052)


def wick_eyes_shut():
	eyes_shut(-0.142, 0.252, 0.034, 0.052)


def wick_lamp():
	for k in range(5):
		a = k * TAU / 5
		rock(math.cos(a) * 0.17, math.sin(a) * 0.17, 0.13, 0.13, GREY if k % 2 else DEEP)
	pts = [(0, 0, 0), (0.03, 0, 0.7), (-0.03, 0, 1.4), (0.06, 0, 1.95), (0.24, 0, 2.12), (0.42, 0, 2.06)]
	for k, (p, q) in enumerate(zip(pts, pts[1:])):
		R(p, q, 0.055 - 0.006 * k, WALNUT, 8, 0.049 - 0.006 * k)
	T(0.035, 0.010, IRON, (0.42, 0, 2.00), (90, 0, 0), 12)
	C(0.15, 0.05, 0.10, IRON, (0.42, 0, 1.86), seg=6)
	C(0.13, 0.15, 0.04, IRON, (0.42, 0, 1.44), seg=6)
	L([(0, 0), (0.085, 0.02), (0.10, 0.20), (0.06, 0.36), (0, 0.38)], WHITE, (0.42, 0, 1.48), seg=12)
	for k in range(6):
		a = k * TAU / 6
		R((0.42 + math.cos(a) * 0.125, math.sin(a) * 0.125, 1.47), (0.42 + math.cos(a) * 0.12, math.sin(a) * 0.12, 1.87), 0.010, IRON, 5)
	for k in range(4):
		S(0.07, MOSS, (0.10 * math.cos(k * 1.9), 0.10 * math.sin(k * 1.9), 0.13), (1.4, 1.2, 0.5), 7)


def old_hush_body():
	"""A great soft thing like a hill with a face, lying down."""
	fur, pale = "7d6f9e", "e9dcc8"
	L([(0, 0), (1.95, 0.0), (2.20, 0.35), (2.05, 0.95), (1.62, 1.55), (1.10, 1.95), (0, 2.10)], fur, seg=30, scale=(1, 1.02, 1))
	S(1.12, pale, (0, -1.18, 0.92), (1.12, 0.92, 0.86), 24)   # its face and chin
	for k in range(26):   # tufts all round the hem
		a = k * TAU / 26
		L([(0, 0), (0.24, 0.03), (0.15, 0.24), (0, 0.42)], "8d7fae" if k % 2 else fur, (math.cos(a) * 1.98, math.sin(a) * 2.0, 0.03), (math.sin(a) * -34, math.cos(a) * 34, 0), 7, smooth=False)
	for sx in (-1, 1):
		S(0.42, pale, (sx * 1.20, -1.62, 0.22), (1.0, 1.35, 0.62), 14)   # paws
		for k in range(3):
			S(0.085, "cdbba4", (sx * 1.20 + (k - 1) * 0.20, -2.12, 0.20), (0.8, 0.7, 0.8), 8)
		S(0.17, "ffb3c0", (sx * 0.74, -1.93, 0.72), (1.1, 0.4, 0.65), 10)
		L([(0, 0), (0.30, 0.05), (0.20, 0.42), (0, 0.62)], fur, (sx * 1.05, -0.72, 1.55), (18, sx * 34, 0), 12)
	S(0.13, "5a4668", (0, -2.18, 0.90), (1.35, 0.7, 0.85), 10)
	for k in range(9):
		a = 0.5 + k * 0.62
		S(0.20, MOSS if k % 2 else LEAF, (math.cos(a) * 1.62, 0.25 + math.sin(a) * 1.35, 1.42), (1.6, 1.3, 0.45), 8)


def old_hush_cap():
	L([(0, 0.05), (1.3, -0.08), (2.15, -0.42), (2.42, -0.36), (2.40, -0.12), (2.05, 0.42), (1.35, 0.88), (0.62, 1.10), (0, 1.16)], WHITE, seg=34)
	for a, d, z, r in ((0.2, 2.10, 0.28, 0.30), (1.1, 1.62, 0.66, 0.24), (1.9, 2.18, 0.16, 0.34), (2.9, 1.74, 0.58, 0.27), (3.7, 2.14, 0.22, 0.28), (4.5, 1.55, 0.72, 0.30), (5.4, 2.05, 0.34, 0.33), (0.6, 0.85, 1.00, 0.22), (3.2, 0.72, 1.04, 0.25)):
		S(r, "fff1cf", (math.cos(a) * d, math.sin(a) * d, z), (1, 1, 0.55), 12)
	for k in range(7):   # small mushrooms that have moved in
		a, d = 0.8 + k * 0.9, 1.15 + 0.32 * (k % 3)
		z = 0.98 - 0.42 * max(d - 1.0, 0)
		C(0.035, 0.03, 0.16, CREAM, (math.cos(a) * d, math.sin(a) * d, z - 0.03), seg=6)
		L([(0, 0), (0.12, -0.02), (0.08, 0.06), (0, 0.09)], ("f4b6cf", "a9d6cf", "f2d2a0")[k % 3], (math.cos(a) * d, math.sin(a) * d, z + 0.13), seg=10)
	for k in range(22):
		a = k * TAU / 22
		R((math.cos(a) * 1.25, math.sin(a) * 1.25, -0.09), (math.cos(a) * 2.2, math.sin(a) * 2.2, -0.40), 0.028, "d9c9e8", 4)


def old_hush_eyes_open():
	eyes_open(1, -2.06, 1.14, 0.15, 0.46)
	for s in (-1, 1):   # tired lids
		S(0.175, "cdbba4", (s * 0.46, -2.045, 1.20), (0.95, 0.62, 0.62), 12)


def old_hush_eyes_shut():
	eyes_shut(-2.12, 1.04, 0.16, 0.46)


def umbrel_body():
	"""A jellyfish that has taken after an umbrella: what hangs below the bell."""
	S(0.185, "fff0e6", (0, 0, -0.055), (1.05, 1.0, 0.88), 16)
	R((0, 0, 0.05), (0, 0, -0.42), 0.016, "e8bd62", 7, 0.013)
	hook = [(-0.055 + 0.055 * math.cos(a), 0, -0.42 - 0.055 * math.sin(a)) for a in [k * math.pi / 7 for k in range(8)]]
	for p, q in zip(hook, hook[1:]):   # the crook of the handle
		R(p, q, 0.013, "e8bd62", 6)
	for k in range(6):
		a = k * TAU / 6 + 0.5
		px, py = math.cos(a), math.sin(a)
		ruffle = [(px * (0.10 + 0.025 * math.sin(i * 1.7 + k)), py * (0.10 + 0.025 * math.sin(i * 1.7 + k)), -0.04 - i * 0.075) for i in range(7)]
		for i, (p, q) in enumerate(zip(ruffle, ruffle[1:])):
			R(p, q, 0.024 - 0.003 * i, WHITE if k % 2 else "fff0e6", 6, 0.021 - 0.003 * i)
	for sx in (-1, 1):
		S(0.032, "ffb3c0", (sx * 0.125, -0.140, -0.110), (1, 0.5, 0.7), 8)


def umbrel_bell():
	"""The bell, from its own foot: eight panels, scalloped at the hem."""
	L([(0.0, 0.0), (0.30, -0.02), (0.345, 0.0), (0.325, 0.09), (0.24, 0.20), (0.12, 0.275), (0, 0.30)], WHITE, seg=24)
	for k in range(8):
		a = k * TAU / 8
		rib = [(0.350, 0.0), (0.330, 0.095), (0.245, 0.207), (0.122, 0.282), (0.0, 0.306)]
		for (r0, z0), (r1, z1) in zip(rib, rib[1:]):
			R((math.cos(a) * r0, math.sin(a) * r0, z0), (math.cos(a) * r1, math.sin(a) * r1, z1), 0.008, "fff0d8", 5)
		S(0.024, "ffe6a8*", (math.cos(a) * 0.352, math.sin(a) * 0.352, -0.012), seg=7)
		b = a + TAU / 16
		S(0.085, WHITE, (math.cos(b) * 0.275, math.sin(b) * 0.275, -0.010), (1, 1, 0.45), 9)
	R((0, 0, 0.29), (0, 0, 0.37), 0.012, "e8bd62", 6, 0.006)
	S(0.020, "ffe6a8*", (0, 0, 0.375), seg=8)


def umbrel_eyes_open():
	eyes_open(1, -0.176, -0.070, 0.043, 0.070)


def umbrel_eyes_shut():
	eyes_shut(-0.182, -0.085, 0.042, 0.070)


def long_tide_body():
	"""Something like a whale, thirteen metres of it, that has lain so long that a garden took it for ground."""
	knots = [(0.0, 0.0), (0.30, 0.10), (0.42, 1.0), (0.78, 2.6), (1.35, 4.4), (1.85, 6.2), (2.08, 8.0), (2.02, 9.6), (1.72, 11.0), (1.22, 12.0), (0.62, 12.6), (0, 12.8)]
	hull = []
	for i in range(len(knots) - 1):   # a smooth line through them
		p = [knots[max(i - 1, 0)], knots[i], knots[i + 1], knots[min(i + 2, len(knots) - 1)]]
		for t in (0, 0.25, 0.5, 0.75):
			hull.append(tuple(max(0.5 * (2 * p[1][n] + (p[2][n] - p[0][n]) * t + (2 * p[0][n] - 5 * p[1][n] + 4 * p[2][n] - p[3][n]) * t * t + (3 * p[1][n] - p[0][n] - 3 * p[2][n] + p[3][n]) * t ** 3), 0.0) for n in (0, 1)))
	hull.append(knots[-1])
	L(hull, WHITE, (0, 6.4, 1.75), (90, 0, 0), 60, (1.08, 0.86, 1))
	L([(r * 0.93, z) for r, z in hull[9:]], "f3e8dc", (0, 6.05, 1.42), (90, 0, 0), 60, (1.07, 0.80, 1))   # a pale belly
	for k in range(7):   # the pleats of its throat
		x = (k - 3) * 0.34
		pts = [(x * (1.0 - 0.10 * abs(i - 3) / 3), -5.6 + i * 0.75, 0.12 + 0.105 * k0 + (0.55 if i == 0 else 0.0)) for i in range(7) for k0 in (abs(k - 3) ** 1.5 * 0.55,)]
		for p, q in zip(pts[1:], pts[2:]):
			R(p, q, 0.030, "d8c8c4", 5)
	for sx in (-1, 1):
		smile = []
		for i in range(9):
			y, z = -6.02 + 0.22 * i, 1.36 + 0.0065 * i * i
			out = 0.0
			for foot, big, high, wide, tall in ((6.4, 1.0, 1.75, 1.08, 0.86), (6.05, 0.93, 1.42, 1.07, 0.80)):   # whichever of back and belly is outside
				r = big * next((r0 + (r1 - r0) * (foot - y - z0) / max(z1 - z0, 1e-6) for (r0, z0), (r1, z1) in zip(hull[4:], hull[5:]) if z0 <= foot - y <= z1), 0.0)
				out = max(out, wide * math.sqrt(max(r * r - ((z - high) / tall) ** 2, 0)))
			smile.append((sx * (out + 0.01), y, z))
		for p, q in zip(smile, smile[1:]):
			R(p, q, 0.035, "5a4a78", 6)
		S(0.20, "ffb3c0", (sx * 1.50, -4.72, 1.38), (0.45, 1.2, 0.7), 10)
		for k in range(9):   # little lights down its side
			S(0.075 - 0.004 * k, "fff0b0*", (sx * (1.98 - 0.0035 * (k * 3.3) ** 2), -3.2 + k * 0.85, 2.25 + 0.10 * math.sin(k * 1.4)), seg=8)
	L([(0, 0), (0.22, 0.0), (0.20, 0.10), (0.10, 0.12), (0.08, 0.04), (0, 0.04)], "5a4a78", (0, -3.6, 3.42), seg=14)   # where it breathes
	for k in range(20):   # the garden on its back
		y = -2.4 + (k * 0.61) % 5.6
		x = 0.95 * math.sin(k * 2.4)
		z = 1.75 + 1.72 * math.sqrt(max(1 - (x / 2.15) ** 2, 0)) * (1.0 - 0.020 * max(y - 0.4, 0) ** 2)
		if k % 3 == 0:
			for j in range(5):
				R((x, y, z - 0.08), (x + 0.16 * math.sin(j * 1.3 + k), y + 0.16 * math.cos(j * 1.3 + k), z + 0.62), 0.062, ("ff9a8a", "ffb3d1", "c9a6ff")[k % 9 // 3], 5, 0.022)
		elif k % 3 == 1:
			S(0.34, "7fae8a", (x, y, z - 0.02), (1.3, 1.1, 0.42), 8)
		else:
			for j in range(6):
				R((x + 0.07 * math.sin(j * 2.1), y + 0.07 * math.cos(j * 2.1), z - 0.06), (x + 0.13 * math.sin(j * 2.1), y + 0.13 * math.cos(j * 2.1), z + 0.55 + 0.05 * j), 0.030, "6fb58a", 4, 0.008)


def long_tide_tail():
	"""The flukes, from the root, behind."""
	R((0, -0.25, 0), (0, 0.75, 0.02), 0.36, WHITE, 14, 0.20)
	for sx in (-1, 1):
		prism([(0.0, -0.05), (sx * 0.75, 0.10), (sx * 1.70, 0.75), (sx * 2.05, 1.35), (sx * 1.35, 1.22), (sx * 0.55, 1.05), (0.0, 0.80)] [::sx], 0.17, WHITE, (0, 0.45, -0.085), (-90, 0, 0))


def long_tide_fin():
	"""The right one, from its root; the game turns it round for the left."""
	prism([(-0.1, 0.35), (0.9, 0.42), (2.1, -0.10), (2.75, -0.95), (1.9, -0.80), (0.9, -0.55), (-0.1, -0.45)], 0.18, WHITE, (0, 0, -0.09), (90, 0, 0))


def long_tide_eyes_open():
	for s in (-1, 1):
		S(0.31, "2f2440", (s * 1.66, -4.85, 1.95), (0.36, 0.85, 1.1), 16)
		S(0.095, "fffdf6*", (s * 1.755, -4.99, 2.09), seg=8)


def long_tide_eyes_shut():
	for s in (-1, 1):
		for k in range(6):
			a, b = math.radians(195 + k * 25), math.radians(220 + k * 25)
			R((s * 1.73, -4.85 + math.cos(a) * 0.32, 1.98 + math.sin(a) * 0.20), (s * 1.73, -4.85 + math.cos(b) * 0.32, 1.98 + math.sin(b) * 0.20), 0.048, "2f2440", 6)


# ---- under the water (deep.gd): fish and plants are drawn many at a time, so each is one small mesh -------------

def fish_minnow():
	S(0.10, WHITE, (0, 0, 0), (0.42, 1.45, 0.85), 10)
	prism([(0.0, -0.02), (0.10, -0.085), (0.075, 0.0), (0.10, 0.085)], 0.012, "ffe3b0", (0, 0.13, 0), (0, 0, 90))
	prism([(-0.05, 0), (0.05, 0), (0.025, 0.06)], 0.01, "ffe3b0", (0, 0.0, 0.075), (0, 0, 90))
	for sx in (-1, 1):
		S(0.018, "2f2440", (sx * 0.037, -0.10, 0.018), seg=6)


def fish_round():
	S(0.17, WHITE, (0, 0, 0), (0.42, 1.0, 1.0), 14)
	S(0.172, "fff3dc", (0, -0.035, 0), (0.44, 0.22, 0.96), 12)
	prism([(0.0, -0.03), (0.15, -0.13), (0.11, 0.0), (0.15, 0.13)], 0.018, "ffd27a", (0, 0.15, 0), (0, 0, 90))
	prism([(-0.10, 0), (0.12, 0), (0.15, 0.14), (0.02, 0.09)], 0.014, "ffd27a", (0, 0.0, 0.14), (0, 0, 90))
	prism([(-0.06, 0), (0.09, 0), (0.11, -0.10)], 0.014, "ffd27a", (0, 0.02, -0.14), (0, 0, 90))
	for sx in (-1, 1):
		S(0.030, "2f2440", (sx * 0.055, -0.115, 0.035), (0.6, 1, 1), 8)
		S(0.024, "ffb3c0", (sx * 0.060, -0.10, -0.03), (0.4, 1, 0.8), 7)


def fish_ribbon():
	for k in range(7):
		S(0.085 - 0.008 * k, WHITE, (0, -0.22 + k * 0.10, 0.02 * math.sin(k * 1.1)), (0.55, 1.1, 1.0), 9)
	for k in range(5):
		prism([(-0.05, 0), (0.05, 0), (0.05, 0.08), (0.0, 0.10)], 0.010, "bfe4ff", (0, -0.12 + k * 0.10, 0.07 - 0.006 * k), (0, 0, 90))
	prism([(0.0, -0.02), (0.20, -0.12), (0.12, 0.0), (0.20, 0.12)], 0.012, "bfe4ff", (0, 0.40, 0), (0, 0, 90))
	for sx in (-1, 1):
		S(0.020, "2f2440", (sx * 0.040, -0.27, 0.025), seg=7)
		R((sx * 0.02, -0.29, -0.02), (sx * 0.07, -0.33, -0.10), 0.006, "bfe4ff", 4)


def ribbon(at, out, long, wide, col, wave=0.0, drop=0.35, n=7):
	"""A long soft leaf, seen from both sides, with a ruffle in its edge."""
	import bmesh
	from mathutils import Vector
	bm = bmesh.new()
	out = Vector(out).normalized()
	side = out.cross(Vector((0, 0, 1))).normalized()
	rows = []
	for k in range(n + 1):
		u = k / n
		p = Vector(at) + out * long * u + Vector((0, 0, long * (0.45 * u - drop * 2.2 * u * u)))
		w = wide * (math.sin(math.pi * min(0.12 + u * 0.9, 1.0)) ** 0.7 if k < n else 0.02)
		ruffle = math.sin(k * 1.9 + wave) * wide * 0.35
		rows.append((p + side * w + Vector((0, 0, ruffle)), p, p - side * w - Vector((0, 0, ruffle))))
	for a, b in zip(rows, rows[1:]):
		for i in (0, 1):
			quad = (a[i], a[i + 1], b[i + 1], b[i])
			for q in (quad, quad[::-1]):
				bm.faces.new([bm.verts.new(v) for v in q])
	return mi.keep(bm, col, smooth=False)


def moss_clump():
	"""A metre of it, low and uneven, for wherever nobody has swept."""
	for k in range(13):
		a, d = k * 2.4, 0.13 * math.sqrt(k)
		S(0.16 - 0.005 * k, (MOSS, LEAF, "6a8f4c")[k % 3], (math.cos(a) * d, math.sin(a) * d, 0.04), (1.3, 1.2, 0.55), 8)


def kelp():
	pts = [(0, 0, 0)] + [(0.05 * math.sin(k * 1.3), 0.04 * math.cos(k * 1.7), k * 0.5) for k in range(1, 9)]
	for p, q in zip(pts, pts[1:]):
		R(p, q, 0.022, "4a6a3a", 5, 0.018)
	for k in range(1, 9):
		x, y, z = pts[k]
		for s in (-1, 1):
			a = k * 1.1 + (0 if s > 0 else math.pi)
			d = (math.cos(a), math.sin(a), 0)
			S(0.030, "8a9a4a", (x + d[0] * 0.05, y + d[1] * 0.05, z + 0.02), (1, 1, 1.4), 5)
			ribbon((x + d[0] * 0.06, y + d[1] * 0.06, z + 0.03), d, 0.62 - 0.03 * k, 0.062, ("5c7a34", "6d8a3c", "7f9444")[(k + s) % 3], k * 1.7 + s)
	for s in (0, 2.1, 4.2):
		ribbon((pts[8][0], pts[8][1], 4.0), (math.cos(s), math.sin(s), 0), 0.36, 0.045, "9aa850", s, 0.05)


def seagrass():
	for k in range(9):
		a, r = k * 2.4, 0.05 + 0.028 * k
		x, y, h = math.cos(a) * r, math.sin(a) * r, 0.55 + 0.35 * ((k * 7) % 5) / 4
		L([(0, 0), (0.030, 0.0), (0.026, h * 0.6), (0, h)], "5fa873" if k % 2 else "7cc08a", (x, y, 0), (8 * math.sin(a), 8 * math.cos(a), 0), 4, (1, 0.35, 1), smooth=False)


def coral_branch():
	def arm(p, d, n, r):
		q = (p[0] + d[0], p[1] + d[1], p[2] + d[2])
		R(p, q, r, WHITE, 7, r * 0.8)
		S(r * 0.84, WHITE, q, seg=8)
		if n:
			for s in (-1, 1):
				arm(q, (d[0] * 0.55 + s * 0.13, d[1] * 0.55 + (0.10 if n % 2 else -0.10) * s, d[2] * 0.80), n - 1, r * 0.76)
	for k in range(4):
		a = k * TAU / 4 + 0.4
		arm((0.06 * math.cos(a), 0.06 * math.sin(a), 0), (0.15 * math.cos(a), 0.15 * math.sin(a), 0.30), 2, 0.055)
	rock(0, 0, 0.20, 0.10, GREY)


def coral_fan():
	rock(0, 0, 0.18, 0.12, DEEP)
	for k in range(11):
		a = math.pi * (0.10 + 0.80 * k / 10)
		R((0, 0, 0.05), (math.cos(a) * 0.78, 0.02 * (k % 2), 0.10 + math.sin(a) * 0.95), 0.020, WHITE, 5, 0.011)
	for ring in (0.35, 0.58, 0.78):
		for k in range(10):
			a, b = math.pi * (0.10 + 0.08 * k), math.pi * (0.18 + 0.08 * k)
			R((math.cos(a) * 0.78 * ring, 0, 0.10 + math.sin(a) * 0.95 * ring), (math.cos(b) * 0.78 * ring, 0, 0.10 + math.sin(b) * 0.95 * ring), 0.012, WHITE, 4)


def coral_cups():
	for x, y, r, h in ((0, 0, 0.24, 0.42), (0.34, 0.08, 0.17, 0.28), (-0.27, 0.17, 0.19, 0.33), (0.08, -0.30, 0.15, 0.24)):
		L([(0, 0), (r * 0.45, 0), (r * 0.60, h * 0.5), (r, h), (r * 0.86, h * 1.02), (r * 0.45, h * 0.62), (0, h * 0.55)], WHITE, (x, y, 0), seg=12)


def starfish():
	for k in range(5):
		a = k * TAU / 5
		R((0, 0, 0.03), (math.cos(a) * 0.20, math.sin(a) * 0.20, 0.018), 0.055, WHITE, 8, 0.018)
		for j in range(3):
			S(0.011, "fff6dc", (math.cos(a) * (0.05 + 0.05 * j), math.sin(a) * (0.05 + 0.05 * j), 0.078 - 0.013 * j), seg=5)
	S(0.075, WHITE, (0, 0, 0.03), (1, 1, 0.7), 10)


def find_moon_pearl():
	rock(0.05, 0.1, 0.42, 0.16, GREY)
	S(0.12, "e9dcff*", (0, -0.10, 0.36), seg=16)   # the pearl, on a bed of its own
	S(0.30, "f3c6d6", (0, -0.03, 0.25), (1.15, 0.9, 0.30), 16)
	for part, tilt in ((-1, 6), (1, -58)):   # the two halves, the upper one open
		for k in range(9):
			a = math.radians(-64 + 16 * k)
			c, s = math.sin(a), -math.cos(a)
			t = math.radians(tilt)
			reach = 0.52
			tip = (c * reach, 0.24 + s * reach * math.cos(t), 0.20 - s * reach * math.sin(-t) * (1 if part > 0 else 0.2))
			R((c * 0.05, 0.24, 0.20), tip, 0.052, "c9b4e6" if k % 2 else "b39bd8", 7, 0.075)
	for k in range(4):
		a = 0.7 + k * 1.5
		S(0.07, "6fae8a", (math.cos(a) * 0.46, math.sin(a) * 0.42, 0.08), (1.4, 1.2, 0.5), 7)


def drowned_arch():
	for sx in (-1, 1):
		for k in range(5):
			w = 0.50 - 0.02 * k
			B((w, 0.52, 0.52), PALE if k % 2 else GREY, (sx * (1.75 + 0.015 * k * (-1) ** k), 0, 0.26 + 0.53 * k), (0, 0, 4 * (-1) ** k * sx), bev=0.05)
		B((0.86, 0.86, 0.22), DEEP, (sx * 1.75, 0, 0.06), bev=0.05)
	for k in range(9):
		a = math.pi * (k + 0.5) / 9
		B((0.62, 0.54, 0.50), PALE if k % 2 else GREY, (math.cos(a) * 1.75, 0, 2.70 + math.sin(a) * 1.55), (0, 90 - math.degrees(a), 0), bev=0.05)
	for k in range(7):
		a = 0.5 + k * 0.9
		S(0.16, "6fae8a" if k % 2 else "7cc08a", (math.copysign(1.75, math.cos(a)) + 0.18 * math.sin(k), 0.26 * math.sin(a * 2), 0.5 + 0.42 * k), (1.2, 1.0, 0.5), 7)


def arch_light():
	T(1.36, 0.045, "ffffff*", (0, 0, 2.45), (90, 0, 0), 44)
	for k in range(9):
		a = k * TAU / 9
		S(0.085, "ffffff*", (math.cos(a) * 1.36, 0, 2.45 + math.sin(a) * 1.36), seg=8)


def sunken_boat():
	hull = [(-0.02, -2.1), (0.42, -1.55), (0.66, -0.6), (0.68, 0.5), (0.56, 1.5), (0.44, 1.9)]
	for z, w in ((0.10, 0.62), (0.30, 0.80), (0.50, 0.95), (0.70, 1.04)):   # planks from keel to rim
		for sx in (-1, 1):
			for p, q in zip(hull, hull[1:]):
				if sx > 0 and z == 0.50 and p[1] == -0.6:
					continue   # where the water came in
				R((sx * p[0] * w, p[1], z + 0.10 * (p[1] / 2.1) ** 2), (sx * q[0] * w, q[1], z + 0.10 * (q[1] / 2.1) ** 2), 0.085, WALNUT if z in (0.10, 0.50) else OAK, 6)
	B((0.95, 3.4, 0.07), WALNUT, (0, -0.05, 0.10), bev=0.01)
	B((0.95, 0.10, 0.62), OAK, (0, 1.88, 0.45), bev=0.02)
	for y in (-0.5, 0.75):
		B((1.25, 0.26, 0.06), OAK, (0, y, 0.62), bev=0.015)
	R((0, -1.0, 0.1), (0.75, -1.35, 2.35), 0.055, WALNUT, 8, 0.045)   # the mast, leaning
	R((0.32, -1.62, 1.55), (0.98, -0.72, 1.75), 0.030, WALNUT, 6)
	prism([(0, 0), (0.95, 0.12), (0.72, -0.62), (0.40, -0.40), (0.18, -0.78)], 0.02, "e9dcc4", (0.30, -1.55, 1.52), (0, 0, 52))
	R((-0.9, 0.9, 0.12), (-1.65, -0.9, 0.05), 0.030, OAK, 6)   # an oar that fell out
	B((0.16, 0.42, 0.03), OAK, (-1.72, -1.08, 0.05), (0, 0, 22), bev=0.01)
	T(0.045, 0.012, IRON, (0, 2.0, 0.95), (90, 0, 0), 10)
	S(0.085, "ffe3a0*", (0, 2.0, 0.80), (1, 1, 1.3), 10)   # its lantern, which nobody told
	C(0.075, 0.05, 0.05, IRON, (0, 2.0, 0.89), seg=8)
	for k in range(8):
		a = k * 0.8
		S(0.14, "6fae8a" if k % 2 else "8cc46a", (0.72 * math.cos(a), 1.7 * math.sin(a), 0.30), (1.3, 1.1, 0.5), 7)


def sea_chest():
	B((0.62, 0.42, 0.30), OAK, (0, 0, 0.17), bev=0.03)
	L([(0, -0.31), (0.205, -0.31), (0.205, 0.31), (0, 0.31)], WALNUT, (0, 0, 0.32), (0, 90, 0), 14)
	B((0.60, 0.40, 0.06), WALNUT, (0, 0, 0.33), bev=0)
	for x in (-0.22, 0.22):
		T(0.215, 0.018, GOLD, (x, 0, 0.32), (0, 90, 0), 18)
		B((0.05, 0.44, 0.31), GOLD, (x, 0, 0.17), bev=0.01)
	B((0.11, 0.04, 0.13), GOLD, (0, -0.215, 0.30), bev=0.015)
	S(0.05, "e07a5f", (0.24, -0.15, 0.50), (1.2, 1.2, 0.4), 7)


# ---- Pearlhaven (reef.gd): the island in the south-west, and the town that went under beside it -----------------

THATCH, BAMBOO, SEAWEED, SHELL = "d9b36a", "d8b77a", "6fae8a", "ffd9d0"


def palm():
	pts = [(0.022 * k * k, 0.0, 0.62 * k) for k in range(10)]
	for k, (p, q) in enumerate(zip(pts, pts[1:])):
		R(p, q, 0.17 - 0.010 * k, "a98260" if k % 2 else "967050", 8, 0.145 - 0.010 * k)
	x, z = pts[-1][0], pts[-1][2]
	for k in range(9):   # fronds, each a drooping row of leaflets
		a = k * TAU / 9 + 0.2 * (k % 2)
		lift, spread = 0.42 - 0.20 * (k % 3), 0.0
		at = [x, 0.0, z]
		for j in range(7):
			lean = lift - j * 0.24
			step = 0.42
			to = [at[0] + math.cos(a) * math.cos(lean) * step, at[1] + math.sin(a) * math.cos(lean) * step, at[2] + math.sin(lean) * step]
			R(tuple(at), tuple(to), 0.026 - 0.002 * j, "7a9a48", 4)
			w = (0.30, 0.46, 0.52, 0.50, 0.42, 0.30, 0.16)[j]
			for sd in (-1, 1):
				B((0.40, w, 0.018), ("6fae4e", "86c25c", "5f9c48")[(j + k) % 3], ((at[0] + to[0]) / 2 - math.sin(a) * sd * w * 0.48, (at[1] + to[1]) / 2 + math.cos(a) * sd * w * 0.48, (at[2] + to[2]) / 2 - 0.09), (sd * -24, -math.degrees(lean), math.degrees(a)), 0)
			at = to
	for k in range(4):
		a = k * 1.6
		S(0.13, "7a5238", (x + math.cos(a) * 0.19, math.sin(a) * 0.19, z - 0.12), (1, 1, 1.1), 9)


def beach_hut():
	"""One room on short stilts, its porch toward -Y, a ramp of planks down to the sand. Floor at 0.9."""
	for x in (-2.0, 0, 2.0):
		for y in (-2.6, -0.9, 1.7):
			C(0.11, 0.10, 0.95, WALNUT, (x, y, -0.05), seg=8)
	for k in range(15):
		B((4.5, 0.30, 0.09), (OAK, PINE, "b98a5c")[k % 3], (0, -2.75 + k * 0.315, 0.86), bev=0.012)
	for k in range(9):   # the ramp
		B((1.3, 0.28, 0.07), (OAK, PINE)[k % 2], (0, -3.05 - k * 0.27, 0.80 - k * 0.096), (19.5, 0, 0), 0.01)
	for y, l in ((1.70, 4.0),):
		for k in range(17):
			C(0.125, 0.12, 2.25, BAMBOO if k % 3 else "c9a566", (-2.0 + k * 0.25, y, 0.9), seg=7)
	for sx in (-1, 1):
		for k in range(11):
			tall = 2.25 if not 3 <= k <= 6 else 0.95
			C(0.125, 0.12, tall, BAMBOO if k % 3 else "c9a566", (sx * 2.0, -0.80 + k * 0.25, 0.9), seg=7)
		for k in range(3, 7):
			C(0.125, 0.12, 0.35, BAMBOO, (sx * 2.0, -0.80 + k * 0.25, 2.80), seg=7)
		B((0.10, 1.05, 0.09), WALNUT, (sx * 2.0, 0.33, 1.90), bev=0.01)
	for k in range(17):
		if 6 <= k <= 10:
			continue
		C(0.125, 0.12, 2.25, BAMBOO if k % 3 else "c9a566", (-2.0 + k * 0.25, -0.90, 0.9), seg=7)
	B((1.40, 0.16, 0.14), WALNUT, (0, -0.90, 3.10), bev=0.02)
	for k in range(4):   # a curtain of shells in the doorway
		for j in range(5):
			S(0.045, (SHELL, "fff3e0", "ffc9d8")[(k + j) % 3], (-0.42 + k * 0.28, -0.92, 2.92 - j * 0.17), (1, 0.6, 1), 6)
	for x in (-2.0, 2.0):
		C(0.09, 0.08, 2.2, WALNUT, (x, -2.6, 0.9), seg=8)
	for k in range(6):   # thatch, in shaggy courses
		w, h = 3.05 - k * 0.50, 3.05 + k * 0.42
		for sx in (-1, 1):
			B((0.66, 5.5 - k * 0.10, 0.16), (THATCH, "cfa65c", "e2c07c")[k % 3], (sx * (w - 0.18), -0.45, h), (0, sx * 41, 0), 0.03)
	B((0.42, 5.2, 0.20), "b98f4c", (0, -0.45, 5.40), bev=0.06)
	prism([(-2.5, 3.05), (2.5, 3.05), (0, 5.25)], 0.10, "cfa65c", (0, 1.80, 0))
	prism([(-2.5, 3.05), (2.5, 3.05), (0, 5.25)], 0.10, "cfa65c", (0, -0.82, 0))
	R((-1.95, -2.55, 2.35), (-1.95, -1.05, 2.35), 0.02, LINEN, 5)
	for k in range(9):   # a hammock across the porch
		t, u = k / 8, (k + 1) / 8
		z = lambda v: 2.05 - 1.05 * max(math.sin(math.pi * v), 0.0) ** 0.8
		B((3.7 / 9, 0.72, 0.035), ("ff9a8a", "fff3e0", "7cc8c0")[k % 3], (-1.80 + 3.6 * (t + u) / 2, -1.85, z((t + u) / 2)), (0, math.degrees(math.atan2(z(t) - z(u), 3.6 / 9)), 0), 0.01)
	for x in (-1.9, 1.9):
		R((x, -2.0, 2.10), (x * 0.94, -1.85, 2.05), 0.018, LINEN, 5)
	B((1.7, 0.85, 0.35), OAK, (-0.95, 1.10, 1.10), bev=0.03)
	B((1.6, 0.78, 0.18), "7cc8c0", (-0.95, 1.10, 1.34), bev=0.07)
	S(0.20, CREAM, (-1.55, 1.10, 1.48), (0.8, 1.3, 0.5), 10)
	C(0.36, 0.36, 0.05, OAK, (1.15, 0.85, 1.45), seg=14)
	C(0.07, 0.10, 0.55, WALNUT, (1.15, 0.85, 0.9), seg=8)
	S(0.10, "fff3e0", (1.10, 0.80, 1.56), (1.4, 1, 0.8), 8)
	S(0.12, "ffd98a*", (1.62, -2.55, 2.55), (1, 1, 1.2), 10)
	R((1.62, -2.55, 2.68), (1.62, -2.55, 2.95), 0.012, IRON, 4)
	light(1.62, -2.7, 2.4, "ffd9a0", 6.0, 1.0, True)


def pier():
	"""Planks out over the water along -Y, 13 m of them; the top is at 0."""
	for k in range(41):
		B((1.9, 0.29, 0.09), (OAK, PINE, "b98a5c", "a87647")[(k * 7) % 4], (0.02 * ((k * 5) % 3 - 1), -0.15 - k * 0.317, -0.05), (0, 0, 0.8 * ((k * 3) % 3 - 1)), 0.012)
	for k in range(6):
		for sx in (-1, 1):
			C(0.12, 0.11, 6.2, WALNUT, (sx * 0.92, -0.5 - k * 2.45, -5.7), seg=8)
			T(0.13, 0.03, LINEN, (sx * 0.92, -0.5 - k * 2.45, 0.30), seg=12)
	for sx in (-1, 1):
		B((0.14, 12.9, 0.16), WALNUT, (sx * 0.72, -6.5, -0.16), bev=0.02)
	C(0.07, 0.06, 1.7, WALNUT, (0.92, -12.75, 0.45), seg=8)
	S(0.15, "ffd98a*", (0.92, -12.75, 2.05), (1, 1, 1.2), 10)
	light(0.92, -12.75, 2.1, "ffd9a0", 8.0, 1.2, True)


def shell_lamp():
	R((0, 0, -0.2), (0.04, 0, 1.35), 0.055, "c9a57c", 7, 0.045)
	for k in range(7):
		a = math.radians(-60 + 20 * k)
		R((0.04, 0.02, 1.35), (0.04 + math.sin(a) * 0.34, 0.06, 1.35 + math.cos(a) * 0.34), 0.045, SHELL if k % 2 else "ffc4b8", 6, 0.06)
	S(0.10, "fff0c0*", (0.04, -0.06, 1.48), seg=12)


def _stones(w, d, h, gaps, cols=("c9c4d8", "a9a2c0", "b8b2cc")):
	"""The four walls of a house that has stood under water: stone courses with doorways, windows and bites out of the top.
	gaps: (side, from, to, bottom, top) as parts of a side's length."""
	th = 0.32
	for side in range(4):
		long = w if side % 2 == 0 else d
		n = max(int(long / 0.95), 2)
		for row in range(int(h / 0.55)):
			for k in range(n):
				t = (k + 0.5) / n
				z = 0.275 + row * 0.55
				if any(g[0] == side and g[1] < t < g[2] and g[3] < z < g[4] for g in gaps):
					continue
				if row >= int(h / 0.55) - 2 and (k * 5 + side * 3 + row * 2) % 4 == 0:
					continue
				u = -long / 2 + (k + 0.5) * long / n
				loc = {0: (u, -d / 2, z), 1: (w / 2, u, z), 2: (u, d / 2, z), 3: (-w / 2, u, z)}[side]
				size = (long / n - 0.03, th, 0.52) if side % 2 == 0 else (th, long / n - 0.03, 0.52)
				B(size, cols[(k * 3 + row + side) % 3], loc, (0, 0, rng.uniform(-1.2, 1.2)), 0.04)


def _growth(w, d, n):
	for k in range(n):
		a = k * 2.4
		x, y = math.cos(a) * w * 0.52, math.sin(a) * d * 0.52
		S(0.20, SEAWEED if k % 2 else "8cc46a", (x, y, 0.3 + 0.35 * (k % 5)), (1.4, 1.2, 0.5), 7)


def drowned_house_a():
	_stones(6.0, 5.0, 3.85, [(0, 0.38, 0.62, -1, 2.4), (1, 0.35, 0.65, 0.9, 2.2), (3, 0.35, 0.65, 0.9, 2.2), (2, 0.1, 0.3, 0.9, 2.2)])
	for k in range(3):   # what is left of the roof
		R((-3.0, -1.6 + k * 1.6, 3.9), (3.0 - k * 1.1, -1.6 + k * 1.6, 3.9 - 0.35 * k), 0.11, "7a6a78", 7)
	B((1.7, 0.5, 0.20), DEEP, (0, -2.5, 2.62), bev=0.04)
	B((6.6, 5.6, 0.16), DEEP, (0, 0, 0.02), bev=0.04)
	B((1.3, 0.7, 0.62), "7a6a78", (1.6, 1.5, 0.35), bev=0.03)
	L([(0, 0), (0.22, 0), (0.30, 0.30), (0.14, 0.52), (0.18, 0.60), (0, 0.60)], "c98a6a", (-1.9, 1.4, 0.1), seg=12)
	_growth(6.0, 5.0, 14)


def drowned_house_b():
	_stones(4.6, 4.6, 5.5, [(0, 0.36, 0.64, -1, 2.4), (1, 0.35, 0.65, 3.2, 4.6), (2, 0.35, 0.65, 0.9, 2.2), (3, 0.35, 0.65, 3.2, 4.6), (3, 0.6, 1.0, 3.8, 9.0)], ("d6cfe0", "b8b0cc", "c6bfd8"))
	B((5.2, 5.2, 0.16), DEEP, (0, 0, 0.02), bev=0.04)
	B((1.5, 0.5, 0.20), DEEP, (0, -2.3, 2.62), bev=0.04)
	for k in range(5):
		B((4.3 - 0.2 * (k % 2), 0.55, 0.10), "7a6a78", (0, 1.8 - k * 0.6, 2.85), (0, 0, 2 * (k % 2)), 0.02)
	_growth(4.6, 4.6, 16)


def bell_tower():
	"""Leans a little; its top comes up out of the water. Bottom at 0, 16.6 m tall."""
	for row in range(24):
		z = 0.29 + row * 0.56
		for k in range(12):
			a = (k + 0.5 * (row % 2)) * TAU / 12
			if row in (1, 2, 3, 4) and abs(math.degrees(a) % 360 - 270) < 17:
				continue
			if row in (9, 10, 16, 17) and k in (1, 7):
				continue
			r = 1.75 - row * 0.016
			B((0.96, 0.34, 0.53), (PALE, GREY, "b8b2cc")[(k * 5 + row) % 3], (math.cos(a) * r, math.sin(a) * r, z), (0, 0, math.degrees(a) + 90), 0.04)
	C(2.25, 2.1, 0.30, DEEP, (0, 0, 13.60), seg=16)
	for k in range(6):
		a = k * TAU / 6
		C(0.15, 0.13, 1.7, PALE, (math.cos(a) * 1.55, math.sin(a) * 1.55, 13.85), seg=8)
	C(2.0, 1.95, 0.18, DEEP, (0, 0, 15.45), seg=16)
	L([(2.05, 15.6), (1.1, 16.7), (0.0, 18.2)], "4f8fa0", seg=12, smooth=False)
	S(0.17, GOLD, (0, 0, 18.25), seg=10)
	L([(0, 0.62), (0.16, 0.60), (0.30, 0.36), (0.38, 0.06), (0.48, 0), (0, 0)], "c9a14a", (0, 0, 14.45), seg=18)
	R((0, 0, 15.05), (0, 0, 15.45), 0.05, IRON, 6)
	for k in range(26):
		a, z = k * 1.9, 0.3 + (k * 0.47) % 12.2
		S(0.22, SEAWEED if k % 2 else "8cc46a", (math.cos(a) * 1.86, math.sin(a) * 1.86, z), (1.2, 1.2, 0.7), 7)
	for k in range(9):
		a = k * 0.8
		rock(math.cos(a) * 2.6, math.sin(a) * 2.6, 0.35 + 0.12 * (k % 3), 0.4, GREY if k % 2 else DEEP)


def drowned_square():
	"""The square round the tower: rings of worn slabs, some of them missing."""
	for ring, n in ((3.0, 14), (4.3, 20), (5.6, 26), (6.9, 32)):
		for k in range(n):
			if (k * 7 + n) % 9 == 0:
				continue
			a = k * TAU / n
			B((TAU * ring / n - 0.08, 1.18, 0.14), (PALE, GREY, "b8b2cc", "8fb8c4")[(k + n // 3) % 4], (math.cos(a) * ring, math.sin(a) * ring, 0.02 + 0.015 * ((k * 3) % 4)), (rng.uniform(-1.5, 1.5), rng.uniform(-1.5, 1.5), math.degrees(a) + 90), 0.03)


def pearl_hall():
	"""The round hall at the end of the street: eight columns, a broken dome, tall shut doors toward -Y. 9 m across."""
	C(5.4, 5.2, 0.35, DEEP, (0, 0, -0.1), seg=32)
	C(4.9, 4.8, 0.25, GREY, (0, 0, 0.25), seg=32)
	for row in range(9):
		z = 0.78 + row * 0.56
		for k in range(22):
			a = (k + 0.5 * (row % 2)) * TAU / 22
			if abs(math.degrees(a) % 360 - 270) < 20 and row < 7:
				continue
			B((1.17, 0.40, 0.53), ("dcd6ea", PALE, "c6bfd8")[(k * 5 + row) % 3], (math.cos(a) * 4.0, math.sin(a) * 4.0, z), (0, 0, math.degrees(a) + 90), 0.04)
	for k in range(8):
		a = (k + 0.5) * TAU / 8
		C(0.36, 0.30, 5.0, "efeaf6", (math.cos(a) * 4.62, math.sin(a) * 4.62, 0.5), seg=14)
		C(0.44, 0.40, 0.25, GOLD, (math.cos(a) * 4.62, math.sin(a) * 4.62, 5.45), seg=14)
	C(5.0, 4.85, 0.40, "dcd6ea", (0, 0, 5.68), seg=32)
	for k in range(16):   # ribs of the dome, three of them gone
		if k in (5, 6, 12):
			continue
		a = k * TAU / 16
		for j in range(6):
			u, v = j * math.pi / 12, (j + 1) * math.pi / 12
			p = (math.cos(a) * math.cos(u) * 4.5, math.sin(a) * math.cos(u) * 4.5, 6.05 + math.sin(u) * 3.2)
			q = (math.cos(a) * math.cos(v) * 4.5, math.sin(a) * math.cos(v) * 4.5, 6.05 + math.sin(v) * 3.2)
			R(p, q, 0.20, "7cc8c0" if k % 2 else "5fa8a8", 7, 0.17)
	S(0.55, "c9b4e6", (0, 0, 9.35), (1, 1, 0.8), 14)
	S(0.34, "f6eaff*", (0, 0, 9.85), seg=14)
	B((2.9, 0.42, 0.42), "dcd6ea", (0, -4.0, 4.25), bev=0.05)
	for k in range(3):
		B((3.2 - 0.3 * k, 0.45, 0.18), GREY, (0, -5.35 + 0.35 * k, 0.05 + 0.15 * k), bev=0.03)
	for k in range(22):
		a = k * 1.3
		S(0.24, SEAWEED if k % 2 else "8cc46a", (math.cos(a) * 4.35, math.sin(a) * 4.35, 0.6 + (k * 0.61) % 4.6), (1.3, 1.2, 0.6), 7)


# ---- the White Garden (white_garden.gd) ----

def coral_brain():
	S(0.92, WHITE, (0, 0, 0.42), (1, 1, 0.80), 22)
	for ring in range(6):   # winding ridges
		z = 0.20 + ring * 0.19
		r = 0.96 * math.sqrt(max(1 - ((z - 0.42) / 0.76) ** 2, 0.02))
		n = max(int(26 * r), 7)
		for k in range(n):
			a, b = k * TAU / n, (k + 1) * TAU / n
			wob = lambda t: r + 0.035 * math.sin(t * 5 + ring * 1.7)
			R((math.cos(a) * wob(a), math.sin(a) * wob(a), z + 0.045 * math.sin(a * 7 + ring)), (math.cos(b) * wob(b), math.sin(b) * wob(b), z + 0.045 * math.sin(b * 7 + ring)), 0.062, WHITE, 6)


def coral_tubes():
	for k in range(15):
		a, d = k * 2.4, 0.10 + 0.052 * k
		x, y, h = math.cos(a) * d, math.sin(a) * d, 2.05 - d * 1.35 + 0.22 * ((k * 5) % 4)
		L([(0, 0), (0.12, 0), (0.105, h * 0.5), (0.155, h), (0.115, h * 1.0), (0.09, h * 0.86), (0, h * 0.84)], WHITE, (x, y, 0), (math.sin(a) * -9 * d, math.cos(a) * 9 * d, 0), 11)


def coral_bed():
	C(1.32, 1.22, 0.22, DEEP, seg=22)
	C(1.16, 1.08, 0.24, GREY, (0, 0, 0.20), seg=22)
	T(1.09, 0.045, GOLD, (0, 0, 0.44), seg=30)
	for k in range(9):
		a = k * TAU / 9
		S(0.075, SHELL if k % 2 else "fff3e0", (math.cos(a) * 1.25, math.sin(a) * 1.25, 0.22), (1, 1, 0.6), 8)
	for k in range(4):
		a = 0.6 + k * 1.7
		S(0.15, SEAWEED, (math.cos(a) * 1.28, math.sin(a) * 1.28, 0.10), (1.4, 1.2, 0.5), 7)


def mosaic_wall():
	"""Five medallions in a row. Each is laid in the colours its coral had: two halves, the same or not. Read from the front (-Y), left to right."""
	ROSE_, GOLD_, TIDE_ = "ff5c92*", "ffc53a*", "2fa4ea*"
	for k in range(9):
		for row in range(6):
			B((0.98, 0.42, 0.53), (PALE, GREY, "b8b2cc")[(k * 5 + row * 2) % 3], (-3.96 + k * 0.99, 0.05, 0.27 + row * 0.55), (0, 0, 0), 0.04)
	B((9.4, 0.75, 0.28), DEEP, (0, 0.05, 0.06), bev=0.05)
	B((9.3, 0.62, 0.22), DEEP, (0, 0.05, 3.42), bev=0.05)
	for s in (-1, 1):
		C(0.30, 0.26, 3.5, "dcd6ea", (s * 4.65, 0.05, 0.05), seg=14)
		S(0.30, "c9b4e6", (s * 4.65, 0.05, 3.72), seg=14)
	for i, (shape, one, two) in enumerate((("fan", GOLD_, ROSE_), ("cups", TIDE_, ROSE_), ("branch", GOLD_, GOLD_), ("tubes", GOLD_, TIDE_), ("brain", ROSE_, ROSE_))):
		x = -3.5 + i * 1.75
		T(0.80, 0.055, GOLD, (x, -0.18, 1.80), (90, 0, 0), 34)
		C(0.78, 0.78, 0.05, "f3eee6", (x, -0.14, 1.80), (90, 0, 0), seg=30)
		for j in range(-6, 7):   # small square tiles, one half in one colour and one in the other
			for k in range(-6, 7):
				u, v = j * 0.118, k * 0.118
				if u * u + v * v > 0.50:
					continue
				B((0.105, 0.05, 0.105), one if u + v * 0.0 < 0.0 or (j == 0 and k % 2) else two, (x + u, -0.19, 1.80 + v), (0, 0, 0), 0)
		ink = "fffaf0*"
		front = -0.245
		if shape == "fan":
			for k in range(9):
				a = math.pi * (0.12 + 0.76 * k / 8)
				R((x, front, 1.42), (x + math.cos(a) * 0.52, front, 1.42 + math.sin(a) * 0.66), 0.026, ink, 5)
			for ring in (0.5, 0.95):
				for k in range(8):
					a, b = math.pi * (0.12 + 0.095 * k), math.pi * (0.215 + 0.095 * k)
					R((x + math.cos(a) * 0.52 * ring, front, 1.42 + math.sin(a) * 0.66 * ring), (x + math.cos(b) * 0.52 * ring, front, 1.42 + math.sin(b) * 0.66 * ring), 0.020, ink, 5)
		if shape == "cups":
			for dx, s, dz in ((0, 1.0, 0), (-0.36, 0.62, -0.04), (0.36, 0.7, -0.02)):
				prism([(-0.10 * s, 0), (0.10 * s, 0), (0.26 * s, 0.62 * s), (-0.26 * s, 0.62 * s)], 0.05, ink, (x + dx, front + 0.03, 1.42 + dz))
		if shape == "branch":
			for sx in (-1, 0, 1):
				R((x, front, 1.36), (x + sx * 0.24, front, 1.80), 0.040, ink, 6)
				for t in (-1, 1):
					R((x + sx * 0.24, front, 1.80), (x + sx * 0.36 + t * 0.11, front, 2.18 - 0.05 * abs(sx)), 0.030, ink, 6)
		if shape == "tubes":
			for k, h in enumerate((0.42, 0.66, 0.86, 0.72, 0.48)):
				prism([(-0.055, 0), (0.055, 0), (0.085, h), (-0.085, h)], 0.05, ink, (x + (k - 2) * 0.20, front + 0.03, 1.38))
		if shape == "brain":
			for ring in range(4):
				rr = 0.14 + ring * 0.125
				for k in range(12):
					a, b = math.pi * k / 12, math.pi * (k + 1) / 12
					w = lambda t: rr + 0.022 * math.sin(t * 9 + ring)
					R((x + math.cos(a) * w(a), front, 1.52 + math.sin(a) * w(a)), (x + math.cos(b) * w(b), front, 1.52 + math.sin(b) * w(b)), 0.026, ink, 5)
			R((x - 0.54, front, 1.50), (x + 0.54, front, 1.50), 0.026, ink, 5)
	for k in range(16):
		S(0.20, SEAWEED if k % 2 else "8cc46a", (-4.6 + k * 0.62, -0.20 if k % 3 else 0.28, 0.25 + 0.30 * ((k * 3) % 4) * (k % 5 == 0)), (1.3, 0.8, 0.6), 7)


def find_diary_page():
	"""A leaf from a blue notebook, held down by a stone, with a pressed flower on it."""
	rock(0.0, 0.06, 0.30, 0.16, GREY)
	B((0.30, 0.40, 0.014), "8fb0ee*", (0.02, -0.02, 0.215), (-34, 6, 14), 0.004)
	B((0.265, 0.36, 0.010), "f3f6ff*", (0.02, -0.028, 0.226), (-34, 6, 14), 0.003)
	for k in range(5):
		B((0.19 - 0.03 * (k % 2), 0.008, 0.004), "6a7fc0", (0.015, -0.115 + k * 0.045, 0.176 + k * 0.030), (-34, 6, 14), 0)
	S(0.055, "b9b4c9", (0.10, 0.06, 0.315), (1.2, 1, 0.7), 10)
	for k in range(5):
		a = k * TAU / 5
		S(0.022, "ffb3d1*", (-0.07 + math.cos(a) * 0.026, 0.085 + math.sin(a) * 0.022, 0.318 + math.sin(a) * 0.014), (1, 1, 0.5), 8)


def find_lost_goods():
	for z in (0.10, 0.36, 0.62):
		for y in (-0.36, 0.36):
			B((0.86, 0.06, 0.20), OAK if z != 0.36 else PINE, (0, y, z), bev=0.015)
		for x in (-0.40, 0.40):
			B((0.06, 0.72, 0.20), PINE if z != 0.36 else OAK, (x, 0, z), bev=0.015)
	for sx in (-1, 1):
		for sy in (-1, 1):
			B((0.09, 0.09, 0.76), WALNUT, (sx * 0.41, sy * 0.36, 0.38), bev=0.02)
	B((0.80, 0.70, 0.05), OAK, (0, 0, 0.70), bev=0.01)
	R((-0.44, -0.40, 0.05), (0.44, -0.40, 0.68), 0.028, LINEN, 6)
	R((-0.44, 0.40, 0.68), (0.44, 0.40, 0.05), 0.028, LINEN, 6)
	T(0.13, 0.03, "ffc53a*", (0, -0.41, 0.38), (90, 0, 0), 16)   # M.F., more or less
	S(0.09, SEAWEED, (0.30, 0.20, 0.74), (1.5, 1.2, 0.5), 7)


# ---- the Tide Bells (tide_bells.gd) ----

def tide_post():
	C(0.52, 0.46, 0.20, DEEP, seg=16)
	C(0.38, 0.30, 0.18, GREY, (0, 0, 0.18), seg=16)
	C(0.085, 0.07, 1.45, "7a6a78", (0, 0, 0.30), seg=10)
	T(0.10, 0.03, GOLD, (0, 0, 1.70), seg=14)
	for k in range(5):
		a = k * 1.4
		S(0.12, SEAWEED, (math.cos(a) * 0.42, math.sin(a) * 0.42, 0.12 + 0.05 * k), (1.3, 1.1, 0.5), 7)


def tide_bell():
	"""Turns on its post like a weathervane; the fin points toward -Y."""
	L([(0, 0.50), (0.11, 0.48), (0.21, 0.32), (0.27, 0.08), (0.36, 0), (0.30, 0), (0, 0.10)], "d9b45a", seg=18)
	T(0.335, 0.025, "f0d68a", (0, 0, 0.03), seg=20)
	S(0.075, GOLD, (0, 0, 0.54), seg=10)
	S(0.07, "ffd75e*", (0, 0, -0.03), seg=9)
	prism([(0.0, 0.16), (0.30, 0.30), (0.62, 0.24), (1.02, 0.12), (0.62, 0.02), (0.30, -0.02)], 0.05, SHELL, (0.025, -0.12, 0.06), (0, 0, -90))
	prism([(0.62, 0.40), (1.18, 0.12), (0.62, -0.14), (0.74, 0.12)], 0.07, "ff8f7a", (0.035, -0.12, 0.05), (0, 0, -90))
	for sx in (-1, 0, 1):   # a small tail behind
		R((0, 0.22, 0.18), (sx * 0.20, 0.58, 0.24 + 0.10 * (sx == 0)), 0.045, SHELL, 6, 0.02)


def source_shell():
	rock(0, 0.25, 0.75, 0.75, GREY)
	rock(0.4, 0.45, 0.45, 0.5, DEEP)
	for k in range(11):
		a = math.radians(-78 + 15.6 * k)
		R((math.sin(a) * 0.12, 0.10, 1.38), (math.sin(a) * 0.86, 0.32, 1.42 + math.cos(a) * 0.86), 0.075, "c9b4e6" if k % 2 else "b39bd8", 7, 0.10)
	S(0.62, "f3c6d6", (0, 0.05, 1.42), (1.0, 0.62, 0.34), 16)
	S(0.26, "ffd75e*", (0, -0.22, 1.72), seg=16)


def sea_lamp():
	for k in range(5):
		a = k * TAU / 5
		rock(math.cos(a) * 0.42, math.sin(a) * 0.42, 0.26, 0.22 + 0.06 * (k % 2), GREY if k % 2 else DEEP)
	for x, y, h, r, tx, ty in ((0, 0, 2.35, 0.23, 0, 0), (0.24, 0.08, 1.45, 0.16, 0, 16), (-0.24, 0.05, 1.25, 0.15, 0, -18), (0.04, -0.24, 1.0, 0.13, 17, 0), (-0.03, 0.26, 1.15, 0.13, -16, 0)):
		L([(0, 0), (r, 0.05), (r * 0.88, h * 0.74), (0, h)], WHITE, (x, y, 0.05), (tx, ty, 20), 6, smooth=False)


def anemone_foot():
	C(1.05, 0.95, 0.20, DEEP, seg=20)
	C(0.85, 0.62, 0.30, GREY, (0, 0, 0.18), seg=20)
	T(0.66, 0.05, GOLD, (0, 0, 0.48), seg=26)
	S(0.44, "ffd9a8*", (0, 0, 0.72), (1, 1, 0.8), 16)
	for k in range(6):
		a = k * 1.1
		S(0.15, SEAWEED, (math.cos(a) * 0.98, math.sin(a) * 0.98, 0.12), (1.3, 1.1, 0.5), 7)


def anemone_petal():
	pts = [(0, 0.0, 0), (0, -0.05, 0.45), (0, -0.02, 0.95), (0, 0.06, 1.45), (0, 0.16, 1.85)]
	for k, (p, q) in enumerate(zip(pts, pts[1:])):
		w = (0.17, 0.22, 0.19, 0.12, 0.05)
		R(p, q, w[k], WHITE, 9, w[k + 1])
	S(0.10, WHITE, pts[-1], seg=9)


# ---- the Salt Gate (salt_gate.gd) ----

def hall_leaf():
	"""One leaf of the hall's doors, hung at x = 0 and reaching along +X; it swings about its edge."""
	B((1.14, 0.22, 3.55), "5f8fa0", (0.58, 0, 1.78), bev=0.03)
	for z in (0.7, 1.8, 2.9):
		B((1.0, 0.08, 0.12), GOLD, (0.58, -0.14, z), bev=0.01)
	for k in range(5):
		a = math.radians(10 + 18 * k)
		R((1.12, -0.15, 1.5), (1.12 - math.sin(a) * 0.62, -0.15, 1.5 + math.cos(a) * 0.62), 0.05, SHELL, 5, 0.07)
	S(0.07, GOLD, (1.0, -0.20, 1.35), seg=8)


def salt_stone():
	B((0.95, 0.75, 0.22), DEEP, (0, 0, 0.08), bev=0.05)
	B((0.78, 0.26, 1.15), PALE, (0, 0, 0.72), (-9, 0, 0), 0.07)
	for k in range(5):
		B((0.50 - 0.07 * (k % 2), 0.03, 0.045), "6a6284", (0, -0.20 + 0.017 * k, 1.05 - k * 0.14), (-9, 0, 0), 0)
	for k in range(7):
		a = k * 1.1
		L([(0, 0), (0.07, 0.02), (0.05, 0.14), (0, 0.24)], "f4f7ff", (math.cos(a) * 0.40, math.sin(a) * 0.30, 0.17), (12 * math.sin(a * 2), 12 * math.cos(a), 0), 5, smooth=False)
	S(0.12, SEAWEED, (0.36, -0.25, 0.20), (1.4, 1.1, 0.5), 7)


def salt_crust():
	"""A burst of salt, a metre and a half across, growing from the middle."""
	for k in range(26):
		a, up = k * 2.4, 0.95 - 1.55 * (k + 0.5) / 26
		h = 0.62 + 0.34 * ((k * 7) % 5) / 4
		d = (math.cos(a) * math.sqrt(max(1 - up * up, 0)), -abs(math.sin(a)) * math.sqrt(max(1 - up * up, 0)) * 0.75, up)
		R((0, 0, 0), (d[0] * h * 0.8, d[1] * h * 0.8, d[2] * h * 0.8), 0.17, ("f4f7ff", "e3e9f7", "d3def2")[k % 3], 6, 0.12)
		R((d[0] * h * 0.8, d[1] * h * 0.8, d[2] * h * 0.8), (d[0] * h * 1.12, d[1] * h * 1.12, d[2] * h * 1.12), 0.12, "ffffff", 6, 0.01)


def sea_cauldron():
	L([(0, 0.28), (0.9, 0.30), (1.55, 0.72), (1.72, 1.30), (1.52, 1.78), (1.66, 1.96), (1.54, 2.02), (1.34, 1.80), (1.48, 1.30), (1.30, 0.86), (0, 0.55)], "4c5f82", seg=34)
	T(1.60, 0.075, GOLD, (0, 0, 1.99), seg=44)
	T(1.735, 0.045, GOLD, (0, 0, 1.28), seg=44)
	for k in range(3):
		a = k * TAU / 3 + 0.5
		L([(0, 0), (0.22, 0), (0.16, 0.16), (0.26, 0.50), (0, 0.62)], GOLD, (math.cos(a) * 1.05, math.sin(a) * 1.05, 0), seg=12)
	C(1.36, 1.36, 0.05, "2a3a56", (0, 0, 1.62), seg=34)
	for k in range(8):   # a shell for each colour round its belly, all of them gone grey
		a = k * TAU / 8
		for j in range(5):
			b = math.radians(-50 + 25 * j)
			R((math.cos(a) * 1.73, math.sin(a) * 1.73, 0.98), (math.cos(a) * 1.70 - math.sin(a) * math.sin(b) * 0.24, math.sin(a) * 1.70 + math.cos(a) * math.sin(b) * 0.24, 0.98 + math.cos(b) * 0.24), 0.035, "c9c4d8", 5, 0.05)


# ---- the witch's cat (scripts/world/cat.gd): COAT, PATCH, IRIS and SASH take whatever colours she chose ------------

COAT, PATCH, IRIS, SASH = "ffffff", "ff00ff", "00ffff", "ff0000"


def fur(balls, col=COAT, voxel=0.011, soft=10):
	"""Round shapes run together into one smooth one: [(x, y, z), (rx, ry, rz)]."""
	import bmesh
	bm = bmesh.new()
	for at, r in balls:
		new = bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=14, radius=1.0)["verts"]
		bmesh.ops.scale(bm, verts=new, vec=r)
		bmesh.ops.translate(bm, verts=new, vec=at)
	me = bpy.data.meshes.new("fur")
	bm.to_mesh(me)
	bm.free()
	ob = bpy.data.objects.new("fur", me)
	bpy.context.scene.collection.objects.link(ob)
	m = ob.modifiers.new("r", "REMESH")
	m.mode, m.voxel_size = "VOXEL", voxel
	m = ob.modifiers.new("s", "SMOOTH")
	m.factor, m.iterations = 0.5, soft
	out = bmesh.new()
	out.from_mesh(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh())
	bpy.data.objects.remove(ob)
	return mi.keep(out, col)


def cat_body():
	fur([((0, -0.125, 0.232), (0.074, 0.085, 0.082)), ((0, -0.03, 0.232), (0.070, 0.11, 0.074)), ((0, 0.075, 0.232), (0.075, 0.095, 0.078)), ((0, 0.125, 0.235), (0.070, 0.070, 0.072)), ((0, -0.175, 0.272), (0.054, 0.052, 0.060))])
	fur([((0, -0.188, 0.222), (0.042, 0.036, 0.056)), ((0, -0.160, 0.184), (0.036, 0.048, 0.030))], PATCH, 0.009, 6)


def cat_sit():
	fur([((0, 0.055, 0.092), (0.098, 0.105, 0.092)), ((0, 0.005, 0.155), (0.082, 0.082, 0.095)), ((0, -0.045, 0.215), (0.068, 0.066, 0.085)), ((0, -0.062, 0.275), (0.052, 0.050, 0.055)),
		((0.078, 0.015, 0.068), (0.044, 0.080, 0.066)), ((-0.078, 0.015, 0.068), (0.044, 0.080, 0.066))])
	fur([((0, -0.092, 0.212), (0.042, 0.030, 0.066))], PATCH, 0.009, 5)
	for s in (-1, 1):
		fur([((s * 0.038, -0.082, 0.165), (0.026, 0.028, 0.055)), ((s * 0.038, -0.092, 0.085), (0.023, 0.024, 0.080)), ((s * 0.038, -0.094, 0.035), (0.022, 0.023, 0.032))], COAT, 0.009, 6)
		S(0.029, PATCH, (s * 0.038, -0.106, 0.022), (0.95, 1.35, 0.76), 14)
		S(0.030, PATCH, (s * 0.088, -0.066, 0.022), (0.95, 1.4, 0.72), 14)


def cat_curl():
	balls = []
	for k in range(13):   # round on itself, hips behind and shoulders in front
		a = math.radians(-60 + k * 23)
		r = 0.066 + 0.026 * math.sin(math.pi * k / 12)
		balls.append(((math.cos(a) * 0.098, math.sin(a) * 0.098 + 0.02, r * 0.95), (r, r, r)))
	balls.append(((0, 0.02, 0.055), (0.09, 0.09, 0.055)))
	fur(balls, COAT, 0.012, 10)
	for k in range(12):   # the tail laid round in front
		a = math.radians(200 + k * 11)
		S(0.030 - 0.0008 * k, COAT if k < 9 else PATCH, (math.cos(a) * 0.178, math.sin(a) * 0.178 + 0.03, 0.030), seg=12)


def cat_leg():
	"""Hung from the shoulder, straight down."""
	fur([((0, 0, -0.020), (0.036, 0.042, 0.046)), ((0, 0.002, -0.080), (0.026, 0.029, 0.056)), ((0, 0, -0.140), (0.023, 0.024, 0.050)), ((0, -0.002, -0.180), (0.022, 0.023, 0.030))], COAT, 0.009, 6)
	S(0.029, PATCH, (0, -0.012, -0.192), (0.95, 1.30, 0.80), 14)


def cat_tail_bit():
	"""One joint of the tail, going back from its root."""
	for y in (0, 0.054):
		S(0.0225, COAT, (0, y, 0), seg=16)
	R((0, 0, 0), (0, 0.054, 0), 0.0225, COAT, 16)


def cat_tail_tip():
	S(0.0225, PATCH, seg=16)
	R((0, 0, 0), (0, 0.045, 0), 0.0225, PATCH, 16, 0.021)
	S(0.021, PATCH, (0, 0.045, 0), (1, 1.45, 1), 16)


def cat_head():
	"""Its neck at the origin, looking toward -Y."""
	fur([((0, -0.030, 0.062), (0.100, 0.086, 0.082)), ((0.052, -0.052, 0.040), (0.050, 0.048, 0.042)), ((-0.052, -0.052, 0.040), (0.050, 0.048, 0.042)), ((0, 0.005, 0.02), (0.050, 0.050, 0.045))], COAT, 0.010, 8)
	fur([((0.020, -0.108, 0.030), (0.027, 0.022, 0.021)), ((-0.020, -0.108, 0.030), (0.027, 0.022, 0.021)), ((0, -0.098, 0.016), (0.026, 0.020, 0.018))], PATCH, 0.007, 3)
	S(0.0095, "f08aa0", (0, -0.131, 0.043), (1.25, 0.7, 0.8), 10)
	for s in (-1, 1):
		at = (s * 0.060, -0.018, 0.118)
		L([(0.046, 0), (0.036, 0.034), (0.017, 0.068), (0.004, 0.084), (0, 0.085)], COAT, at, (6, s * 17, 0), 18, (1, 0.50, 1))
		L([(0.030, 0), (0.023, 0.026), (0.010, 0.052), (0, 0.062)], "f3a9b8", (at[0] + s * 0.002, at[1] - 0.0165, at[2] + 0.008), (6, s * 17, 0), 14, (1, 0.34, 1))
		for k in range(3):
			R((s * 0.036, -0.118, 0.032 - k * 0.006), (s * 0.128, -0.112 + k * 0.008, 0.044 - k * 0.018), 0.0011, "e6e2ec", 4, 0.0004)


def cat_eyes_open():
	for s in (-1, 1):
		S(0.0275, "2b2230", (s * 0.043, -0.095, 0.066), (0.86, 0.50, 1.04), 18)
		S(0.0245, IRIS, (s * 0.043, -0.0985, 0.066), (0.86, 0.50, 1.04), 18)
		S(0.0165, "1c1622", (s * 0.042, -0.1062, 0.067), (0.62, 0.40, 1.12), 14)
		S(0.0062, "fffbe8*", (s * 0.042 + 0.006, -0.1132, 0.077), (1, 0.5, 1), 8)


def cat_eyes_shut():
	for s in (-1, 1):
		for k in range(6):
			a, b = (math.radians(200 + 28 * j) for j in (k, k + 1))
			R((s * 0.043 + math.cos(a) * 0.022, -0.113, 0.072 + math.sin(a) * 0.014), (s * 0.043 + math.cos(b) * 0.022, -0.113, 0.072 + math.sin(b) * 0.014), 0.0032, "2b2230", 6)


def cat_collar():
	T(0.055, 0.0085, SASH, (0, 0.006, -0.012), (12, 0, 0), 24)
	S(0.014, GOLD, (0, -0.056, -0.030), seg=12)
	B((0.004, 0.012, 0.010), "5a4030", (0, -0.064, -0.036), bev=0)


def cat_bow():
	T(0.055, 0.0075, SASH, (0, 0.006, -0.012), (12, 0, 0), 24)
	for s in (-1, 1):
		L([(0.010, 0), (0.026, 0.018), (0.030, 0.040), (0, 0.044)], SASH, (0, -0.060, -0.026), (0, s * 82, 0), 12, (1, 0.45, 1))
		R((s * 0.004, -0.062, -0.030), (s * 0.026, -0.068, -0.068), 0.008, SASH, 8, 0.013)
	S(0.012, GOLD, (0, -0.066, -0.026), seg=10)


def cat_hat():
	L([(0, 0), (0.092, 0.000), (0.095, 0.006), (0.050, 0.014), (0.046, 0.030), (0.034, 0.064), (0.018, 0.098), (0.006, 0.120), (0, 0.122)], SASH, (0, -0.020, 0.137), (-6, 0, 0), 26)
	L([(0.0495, 0), (0.0465, 0.014)], GOLD, (0, -0.021, 0.150), (-6, 0, 0), 26)


def cat_basket():
	"""Where it sleeps at home."""
	L([(0, 0.02), (0.24, 0.02), (0.29, 0.07), (0.305, 0.13), (0.285, 0.135), (0.255, 0.075), (0, 0.06)], "c99a5e", seg=28)
	for z, r in ((0.05, 0.275), (0.09, 0.298), (0.13, 0.300)):
		T(r, 0.014, "a87a44", (0, 0, z), seg=28)
	S(0.235, "c9b6f2", (0, 0, 0.075), (1, 1, 0.24), 24)


# ---- wild flowers (scripts/world/flowers_view.gd): one tuft each ------------------------------------------------

def stems(n, tall, spread, col="6fa05a", seed=3):
	"""Where the heads of a tuft are, with their stalks drawn: [(x, y, z, turn)]."""
	r = random.Random(seed)
	out = []
	for k in range(n):
		a = k * TAU / n + r.uniform(-0.3, 0.3)
		q = spread * (0.35 if k == 0 else r.uniform(0.7, 1.0))
		h = tall * r.uniform(0.80, 1.08)
		top = (math.cos(a) * q, math.sin(a) * q, h)
		R((top[0] * 0.25, top[1] * 0.25, 0), top, 0.0075, col, 6, 0.0055)
		out.append((*top, a))
	return out


def blades(n, size, col="7fb068", seed=4):
	r = random.Random(seed)
	for k in range(n):
		a = k * TAU / n + r.uniform(-0.3, 0.3)
		s = size * r.uniform(0.8, 1.15)
		S(s * 0.5, col, (math.cos(a) * s * 0.42, math.sin(a) * s * 0.42, s * 0.30), (0.85, 0.85, 0.42), 8)


def flower_lavender():
	blades(7, 0.12, "8fae8a")
	for x, y, z, a in stems(9, 0.40, 0.12, "7f9f78"):
		for k in range(6):
			S(0.024 - 0.0022 * k, ("9b84d8", "8a70cc", "b09ae6")[k % 3], (x * (1 + k * 0.05), y * (1 + k * 0.05), z + k * 0.026), (1, 1, 0.85), 8)


def flower_sunflower():
	for x, y, z, a in stems(3, 0.62, 0.15, "6a9a4a"):
		d = Vector((math.cos(a) * 0.35, -0.80, 0.50)).normalized()
		side = d.cross(Vector((0, 0, 1))).normalized()
		up = side.cross(d)
		c = Vector((x, y, z))
		for k in range(14):
			t = k * TAU / 14
			o = side * math.cos(t) + up * math.sin(t)
			p, q = c + o * 0.045, c + o * 0.128
			R(p, q, 0.017, ("ffc83c", "ffb52a")[k % 2], 6, 0.004)
		R(c - d * 0.012, c + d * 0.020, 0.054, "6a4028", 16, 0.044)
		S(0.05, "7fb068", (x * 0.6, y * 0.6 + 0.04, z * 0.45), (1.5, 0.9, 0.35), 8)


def flower_rose():
	blades(8, 0.17, "4f8a52")
	for x, y, z, a in stems(5, 0.34, 0.14, "5a7a48"):
		for ring, n, r, h in ((0, 5, 0.040, 0.0), (1, 4, 0.026, 0.014), (2, 1, 0.0, 0.026)):
			for k in range(n):
				t = k * TAU / n + ring * 0.6
				S(0.030 - 0.004 * ring, ("d8405c", "e8607a", "b82c4a")[ring], (x + math.cos(t) * r, y + math.sin(t) * r, z + h), (1, 1, 0.85), 10)
		S(0.020, "4f8a52", (x, y, z - 0.026), (1.2, 1.2, 0.6), 8)


def flower_snowdrop():
	for k in range(8):
		a = k * TAU / 8
		R((math.cos(a) * 0.02, math.sin(a) * 0.02, 0), (math.cos(a) * 0.10, math.sin(a) * 0.10, 0.17), 0.012, "7fae86", 5, 0.004)
	for x, y, z, a in stems(6, 0.24, 0.09, "7fae86"):
		o = (math.cos(a), math.sin(a))
		R((x, y, z), (x + o[0] * 0.030, y + o[1] * 0.030, z - 0.012), 0.005, "7fae86", 5)
		for k in range(3):
			t = a + k * TAU / 3
			S(0.021, "f6faff", (x + o[0] * 0.034 + math.cos(t) * 0.012, y + o[1] * 0.034 + math.sin(t) * 0.012, z - 0.044), (0.62, 0.62, 1.35), 8)
		S(0.010, "a6d08a", (x + o[0] * 0.034, y + o[1] * 0.034, z - 0.066), seg=6)


def flower_sea_thrift():
	blades(12, 0.12, "7aa67a")
	rock(0.10, 0.06, 0.07, 0.05, "a9a2c0")
	for x, y, z, a in stems(8, 0.25, 0.12, "9ab07a"):
		S(0.030, "f08ab8", (x, y, z), (1.1, 1.1, 0.75), 10)
		for k in range(7):
			t = k * TAU / 7
			S(0.0125, ("ffb0d0", "e8709f")[k % 2], (x + math.cos(t) * 0.024, y + math.sin(t) * 0.024, z + 0.012), seg=6)


def flower_forget_me_not():
	blades(9, 0.14, "6fa07a")
	r = random.Random(8)
	for x, y, z, a in stems(8, 0.21, 0.13, "6fa07a"):
		for j in range(3):
			c = (x + r.uniform(-0.035, 0.035), y + r.uniform(-0.035, 0.035), z + r.uniform(-0.01, 0.022))
			for k in range(5):
				t = k * TAU / 5
				S(0.0115, "6fa8f0", (c[0] + math.cos(t) * 0.0135, c[1] + math.sin(t) * 0.0135, c[2]), (1, 1, 0.5), 7)
			S(0.0065, "ffe27a", (c[0], c[1], c[2] + 0.005), seg=6)


def flower_poppy():
	blades(7, 0.13, "7a9a5a")
	for x, y, z, a in stems(6, 0.38, 0.14, "7a9a5a"):
		for k in range(4):
			t = k * TAU / 4 + a
			S(0.042, ("f0562e", "e04424")[k % 2], (x + math.cos(t) * 0.028, y + math.sin(t) * 0.028, z + 0.012 + 0.006 * (k % 2)), (1, 1, 0.42), 10)
		S(0.017, "2f2632", (x, y, z + 0.026), (1, 1, 0.8), 8)


SITES = {fn.__name__: fn for fn in (butterfly_wing, pond_bank, cache, cache_door, tablet, big_mushroom, big_cap, listening_stump, sundial, sun_tower, mirror, mirror_foot,
	step_stone, islet, bud_foot, bud_petal, quiet_stone, frog, lilypad, reed_bell, smithy, windmill, sails, watermill, waterwheel, stone_bridge, river_bridge, spout, wheat, wheat_far, cabbage, moonroot, pumpkin, scarecrow, hay_pile, soil,
	cable_cabin, cable_station, cable_deck, cable_bell, umbrella_rose, umbrella_teal, umbrella_honey, umbrella_lilac,
	pumpkin_carriage, carriage_wheel, cloud_pony, cargo_load, carriage_stop, lily_raft, raft_dock, moonrail_engine, moonrail_car, moonrail_post, moonrail_station, find_starshard, find_golden_sprout, wishing_well,
	hushcap_body, hushcap_cap, hushcap_eyes_open, hushcap_eyes_shut, wick_body, wick_wing, wick_eyes_open, wick_eyes_shut, wick_lamp, old_hush_body, old_hush_cap, old_hush_eyes_open, old_hush_eyes_shut,
	fish_minnow, fish_round, fish_ribbon, moss_clump, kelp, seagrass, coral_branch, coral_fan, coral_cups, starfish, find_moon_pearl, drowned_arch, arch_light, sunken_boat, sea_chest,
	palm, beach_hut, pier, shell_lamp, drowned_house_a, drowned_house_b, bell_tower, drowned_square, pearl_hall,
	coral_brain, coral_tubes, coral_bed, mosaic_wall, find_lost_goods, find_diary_page,
	tide_post, tide_bell, source_shell, sea_lamp, anemone_foot, anemone_petal,
	hall_leaf, salt_stone, salt_crust, sea_cauldron,
	umbrel_body, umbrel_bell, umbrel_eyes_open, umbrel_eyes_shut, long_tide_body, long_tide_tail, long_tide_fin, long_tide_eyes_open, long_tide_eyes_shut,
	flower_lavender, flower_sunflower, flower_rose, flower_snowdrop, flower_sea_thrift, flower_forget_me_not, flower_poppy,
	cat_body, cat_sit, cat_curl, cat_leg, cat_tail_bit, cat_tail_tip, cat_head, cat_eyes_open, cat_eyes_shut, cat_collar, cat_bow, cat_hat, cat_basket)}
SITES.update({f.__name__: f for f in bath_sites.ALL + camp_sites.ALL + caravan_sites.ALL + cook_sites.ALL + count_sites.ALL + fest_sites.ALL + old_sites.ALL + cloud_sites.ALL + gate_sites.ALL + hollow_sites.ALL + mere_sites.ALL + row_sites.ALL + school_sites.ALL + season_sites.ALL + ship_sites.ALL + snack_sites.ALL + stall_sites.ALL + tale_sites.ALL + way_sites.ALL + gift_sites.ALL})
# Creatures, petals and the like, which have no grain.
PLAIN = ("tale_gown", "tale_petal", "tale_cup", "tale_cake", "tale_hank", "hushcap", "wick_body", "wick_wing", "wick_eyes", "old_hush", "fish_", "umbrel_", "long_tide", "cat_body", "cat_sit", "cat_curl", "cat_leg", "cat_tail", "cat_head", "cat_eyes", "cat_bow", "cat_hat",
	"fluff_", "flower_", "mere_", "big_cap", "bud_petal", "butterfly", "frog", "starfish", "snack_", "anemone", "cloud_pony", "cloud_sun", "cloud_rain", "cloud_snow", "find_", "tablet", "way_flame", "light_eye", "umbrella_")
WHOLE = ("bath_house", "smithy", "windmill", "watermill")   # those that stand their own parts up


def build(name):
	bpy.ops.wm.read_factory_settings(use_empty=True)
	mi.HATS.clear()
	mi.FLIP = 1
	mi.marks = []
	mi.rng = random.Random(name)
	mi.DEPTH = school_sites.DEEP.get(name, 4.0)
	if name in WHOLE or name in school_sites.ROOMS:
		SITES[name]()
	else:
		put(SITES[name], solid=False)
	parts = mi.join(8, name.startswith(PLAIN))
	if name in school_sites.ROOMS and name != "school_glass":
		mi.shade(parts["Paint"], mi.DEPTH)
	elif "Paint" in parts and name not in ("butterfly_wing", "big_cap", "bud_petal", "wheat", "wheat_far", "sails", "waterwheel", "carriage_wheel", "wick_wing") and not name.startswith(("hushcap", "wick_", "old_hush", "fish_", "umbrel_", "long_tide", "cat_", "cloud_", "crust_", "mere_", "fluff_", "knob_", "gate_bell", "warm_wall", "falling_rock", "row_", "bath_house", "hopscotch", "stone_wall", "stone_hers", "stub_crack", "way_flame", "tale_", "cook_cloth", "camp_tent", "camp_line")):
		mi.shade(parts["Paint"], 20, False)
	for o in parts.values():
		o.data.color_attributes.active_color = o.data.color_attributes["Col"]
	path = OUT / f"{name}.glb"
	bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", export_yup=True, export_materials="EXPORT", export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_texcoords=True, export_animations=False)
	print("BUILT", name, {k: len(o.data.polygons) for k, o in parts.items()}, path.stat().st_size // 1000, "KB")


for name in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) or SITES:
	build(name)
