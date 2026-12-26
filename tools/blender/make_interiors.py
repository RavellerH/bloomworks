# Fits out the town's shops: one model per shop (assets/interiors/<shop>.glb), all its furniture joined
# into three meshes (Paint, Glass, Glow) that carry their colours, with soft contact shadows baked in.
# scripts/town/shop_interiors.gd stands them in the buildings; empties say what is solid and what shines.
# Run: blender -b --python tools/blender/make_interiors.py [-- shop ...]
# A room is 8 m wide (x), its door in the front wall (-Y) at x = -2, windows at x = 2 in front and in
# every side tile but the last; the back wall is whole. Furniture faces -Y; keep the lane x -2.8..-1.2
# clear, and the strip behind each counter: townsfolk walk there (Town.COUNTERS).
import math
import random
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import craft  # noqa: E402
import make_furniture as fm  # noqa: E402
from make_machines import arch, box, lathe, torus  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "interiors"
OUT.mkdir(parents=True, exist_ok=True)
TAU = math.tau
CEIL = 2.76

OAK, WALNUT, PINE, CREAM, LINEN = "b98552", "7a4e36", "d6a873", "fff4e0", "fbf7f2"
GOLD, IRON, COPPER, STONE, SLATE = "e8c060", "4a4458", "c9784a", "bdb7cf", "6f6a8a"
LEAF, LEAF2, MOSS, PINK, ROSE = "7fae63", "9cc677", "5f8a4a", "f4b6cf", "d9668c"
LILAC, PLUM, NAVY, SKY, TEAL = "b8a3e3", "6a4a86", "3d3f6b", "a9dcef", "5fa8a0"
CLAY, RED, HONEY, BREAD, CRUST = "c46a4f", "a8434a", "ffc45c", "e8b26a", "b9733a"
WARM, FIRE, MINT, MOON = "ffe2a8*", "ffab52*", "9dffc8*", "bfe8ff*"
GLASS = "cfeeff~"
JEWELS = ["d9668c", "7fb0e0", "9a7fe0", "6fc3a0", "e8a04a", "d6d06a", "c9566a", "5f8fc0"]

fm.reset = lambda: None        # here its pieces are made straight into the room
fm.export = lambda name: None

rng = random.Random(1)
FLIP = 1
DEPTH = 4.0
marks = []


# ---- the smallest parts ------------------------------------------------------------------------
# A colour is a hex string; "*" at its end shines, "~" is glass.

def paint(col):
	return bpy.data.materials.get("c:" + col) or bpy.data.materials.new("c:" + col)


def keep(bm, col, loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1), smooth=True):
	return fm.part("p", bm, paint(col), loc=loc, rot=rot, scale=scale, smooth=smooth)


def B(size, col, loc=(0, 0, 0), rot=(0, 0, 0), bev=0.012, seg=1):
	ob = keep(box(*size), col, loc, rot, smooth=False)
	if bev:
		m = ob.modifiers.new("b", "BEVEL")
		m.width, m.segments, m.limit_method = min(bev, min(size) * 0.45), seg, "ANGLE"
	return ob


def L(profile, col, loc=(0, 0, 0), rot=(0, 0, 0), seg=16, scale=(1, 1, 1), smooth=True):
	return keep(lathe(profile, seg), col, loc, rot, scale, smooth)


def C(r0, r1, h, col, loc=(0, 0, 0), rot=(0, 0, 0), seg=14):
	return L([(0, 0), (r0, 0), (r1, h), (0, h)], col, loc, rot, seg, smooth=False)


GREENS = {LEAF, LEAF2, MOSS, "6fae8a", "7cc08a", "8cc46a", "4f7a40", "6a8f4c", "5f8a4a"}


def tuft(r, col, loc, scale):
	"""Something growing: a dark cushion with small folded leaves all over it."""
	import bmesh
	import colorsys
	import random
	rng = random.Random(round(loc[0] * 131 + loc[1] * 517 + loc[2] * 977 + r * 7919, 3))
	rgb = [int(col[i:i + 2], 16) / 255 for i in (0, 2, 4)]
	h, s, v = colorsys.rgb_to_hsv(*rgb)
	shade = lambda ds, dv: "".join("%02x" % round(255 * c) for c in colorsys.hsv_to_rgb(h, min(s * ds, 1), min(v * dv, 1)))
	keep(lathe([(0, -r * 0.8), (r * 0.7, -r * 0.4), (r * 0.78, r * 0.1), (r * 0.5, r * 0.6), (0, r * 0.78)], 6), shade(1.1, 0.55), loc, scale=scale)
	ob = None
	for part, tone in enumerate(((1.12, 0.74), (1.05, 0.92), (0.95, 1.08))):
		bm = bmesh.new()
		for i in range(15 if r >= 0.13 else 7):
			up = rng.uniform(-0.35, 1.0)
			a = rng.random() * TAU
			flat = math.sqrt(1 - up * up)
			out = Vector((math.cos(a) * flat, math.sin(a) * flat, up))
			at = Vector([out[k] * r * scale[k] * 0.74 for k in range(3)])
			side = out.cross(Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0.4))).normalized()
			along = (side.cross(out) + out * rng.uniform(0.25, 0.85) - Vector((0, 0, 0.25))).normalized()
			long = r * rng.uniform(0.42, 0.72)
			mid, tip = at + along * long * 0.45, at + along * long - Vector((0, 0, long * 0.18))
			wide = side * long * rng.uniform(0.24, 0.34)
			lift = along.cross(side) * long * 0.10
			pts = [at, mid + wide + lift, tip, mid - wide + lift]
			for order in ((0, 1, 2), (0, 2, 3), (2, 1, 0), (3, 2, 0)):
				bm.faces.new([bm.verts.new(pts[k]) for k in order])
		ob = keep(bm, shade(*tone), loc, smooth=False)
	return ob


def S(r, col, loc=(0, 0, 0), scale=(1, 1, 1), seg=12):
	if seg < 10 and col in GREENS:
		return tuft(r, col, loc, scale)
	return L([(0, -r)] + [(r * math.cos(a), r * math.sin(a)) for a in [math.pi * (i / 6 - 0.5) for i in range(1, 6)]] + [(0, r)], col, loc, seg=seg, scale=scale)


def T(major, minor, col, loc=(0, 0, 0), rot=(0, 0, 0), seg=20):
	return keep(torus(major, minor, seg, 6), col, loc, rot)


def R(a, b, r, col, seg=8, r1=None):
	a, b = Vector(a), Vector(b)
	ob = keep(lathe([(0, 0), (r, 0), (r if r1 is None else r1, (b - a).length), (0, (b - a).length)], seg), col, a)
	ob.rotation_mode = "QUATERNION"
	ob.rotation_quaternion = Vector((0, 0, 1)).rotation_difference((b - a).normalized())
	return ob


def prism(points, depth, col, loc=(0, 0, 0), rot=(0, 0, 0)):
	"""A flat shape drawn in x, z and pushed out along -Y."""
	import bmesh
	bm = bmesh.new()
	a = [bm.verts.new((x, 0, z)) for x, z in points]
	b = [bm.verts.new((x, -depth, z)) for x, z in points]
	bm.faces.new(a)
	bm.faces.new(b)
	for i in range(len(points)):
		j = (i + 1) % len(points)
		bm.faces.new((a[i], a[j], b[j], b[i]))
	return keep(bm, col, loc, rot, smooth=False)


# ---- putting things in the room ------------------------------------------------------------------

def loose():
	return [o for o in bpy.context.scene.objects if o.type == "MESH" and "set" not in o]


# What can be sat on: how high her hips go, and how far forward of the middle.
SEATS = {"chair": (0.62, 0.02), "stool": (0.62, 0), "sofa": (0.60, 0.05), "armchair": (0.60, 0.05), "long_bench": (0.60, 0), "high_chair": (0.60, 0)}


def put(fn, *args, x=0.0, y=0.0, z=0.0, yaw=0.0, solid=None, size=1.0, **kw):
	"""Makes something with fn and stands it at x, y. It is solid when it stands on the floor."""
	fn(*args, **kw)
	new = loose()
	lo, hi = Vector((9, 9, 9)), Vector((-9, -9, -9))
	for o in new:
		for c in o.bound_box:
			q = o.matrix_basis @ Vector(c)
			lo, hi = Vector(map(min, lo, q)), Vector(map(max, hi, q))
	lo, hi = lo * size, hi * size
	M = Matrix.Translation((x * FLIP, y, z)) @ Matrix.Rotation(math.radians(yaw) * FLIP, 4, "Z")
	for o in new:
		o.matrix_basis = M @ Matrix.Scale(size, 4) @ o.matrix_basis
		o["set"] = 1
	if solid is None:
		solid = z + lo.z < 0.2 and hi.z > 0.25 and z < 0.2
	if solid:
		sit = SEATS.get(getattr(fn, "kind", getattr(fn, "__name__", "")))
		e = bpy.data.objects.new(f"Solid_{len(marks)}" + (f"_{round(sit[0] * 100)}_{round(sit[1] * 100)}" if sit else ""), None)
		mid = (lo + hi) / 2
		e.matrix_basis = M @ Matrix.Translation(mid) @ Matrix.Diagonal((*(hi - lo), 1))
		bpy.context.scene.collection.objects.link(e)
		marks.append(e)


def wall(side, at, fn, *args, z=0.0, **kw):
	"""Stands something against a wall, `at` metres along it."""
	e = 0.1
	if side == "back":
		put(fn, *args, x=at, y=DEPTH - e, z=z, **kw)
	elif side == "front":
		put(fn, *args, x=at, y=-DEPTH + e, z=z, yaw=180, **kw)
	else:
		s = -1 if side == "left" else 1
		put(fn, *args, x=s * (4 - e), y=at, z=z, yaw=-90 * s, **kw)


def light(x, y, z, col="ffd9a0", reach=6.0, energy=1.0, flicker=False):
	e = bpy.data.objects.new(f"Light_{col}_{round(reach * 10)}_{round(energy * 10)}_{int(flicker)}_{len(marks)}", None)
	e.location = (x * FLIP, y, z)
	bpy.context.scene.collection.objects.link(e)
	marks.append(e)


def home(name, **kw):
	"""A piece from the furniture catalogue."""
	def make():
		getattr(fm, "make_" + name)()
		tints = kw.get("tint", {})
		for o in loose():
			m = o.data.materials[0]
			if m.name in tints:
				o.data.materials[0] = paint(tints[m.name])
	make.kind = name
	return make


HATS = {}


def hat(kind, col=None):
	if kind not in HATS:
		before = set(bpy.data.objects)
		path = ROOT / "assets/characters" / ("witch_hat.glb" if kind == "witch" else f"hats/{kind}.glb")
		bpy.ops.import_scene.gltf(filepath=str(path))
		new = [o for o in bpy.data.objects if o not in before]
		bpy.context.view_layer.update()
		HATS[kind] = [(o.data, o.matrix_world.copy()) for o in new if o.type == "MESH"]
		for o in new:
			bpy.data.objects.remove(o)
	for data, M in HATS[kind]:
		d = data.copy()
		o = bpy.data.objects.new("hat", d)
		o.matrix_basis = M
		bpy.context.scene.collection.objects.link(o)
		if col:
			for i in range(len(d.materials)):
				if i == 0:
					d.materials[i] = paint(col)


# ---- small goods -----------------------------------------------------------------------------------
# Each makes one thing standing at x, y, z.

def book(x, y, z, h=0.24, w=0.04, d=0.17, col=None, lean=0):
	col = col or rng.choice(["a8434a", "3d6b6b", "6a4a86", "c98b3a", "3d3f6b", "5f7a4a", "8a5a3c", "b0607a"])
	B((w, d, h), col, (x, y, z + h / 2), (0, lean, 0), 0.006)
	B((w * 1.04, d * 1.01, 0.014), GOLD, (x, y - 0.002, z + h * 0.78), (0, lean, 0), 0)


def books(x0, x1, y, z, h):
	x = x0
	while x < x1 - 0.05:
		if rng.random() < 0.10 and x1 - x > 0.30:
			for k in range(rng.randint(2, 4)):
				B((0.24, 0.17, 0.04), rng.choice(["a8434a", "3d6b6b", "6a4a86", "c98b3a", "8a5a3c"]), (x + 0.14, y, z + 0.022 + k * 0.042), (0, 0, rng.uniform(-8, 8)), 0.006)
			x += 0.30
			continue
		w = rng.uniform(0.035, 0.065)
		book(x + w / 2, y, z, min(rng.uniform(0.20, 0.29), h - 0.03), w)
		x += w + 0.004


def jar(x, y, z, col=None, h=0.17, r=0.055):
	col = col or rng.choice(JEWELS)
	C(r * 0.9, r * 0.9, h * 0.62, col, (x, y, z + 0.008), seg=10)
	L([(0, 0), (r, 0), (r, h * 0.8), (r * 0.7, h * 0.92), (r * 0.7, h)], GLASS, (x, y, z), seg=10)
	C(r * 0.8, r * 0.75, h * 0.16, OAK, (x, y, z + h * 0.95), seg=10)


def crock(x, y, z, col=None, h=0.18, r=0.07):
	col = col or rng.choice([CREAM, "e3b9a0", "a9c4c9", "d9c6e8"])
	L([(0, 0), (r * 0.8, 0), (r, h * 0.3), (r, h * 0.7), (r * 0.72, h * 0.9), (r * 0.8, h), (0, h)], col, (x, y, z), seg=12)
	C(r * 0.78, r * 0.5, 0.03, WALNUT, (x, y, z + h), seg=10)
	T(r * 0.98, 0.006, GOLD, (x, y, z + h * 0.62), seg=12)


def flask(x, y, z, col=None, h=0.22, r=0.055):
	col = col or rng.choice(["ff8fc0*", "9dffc8*", "bfe8ff*", "ffd27a*", "c9a8ff*"])
	S(r * 0.86, col, (x, y, z + r), seg=10)
	L([(0, 0), (r * 0.7, 0), (r, r * 0.8), (r * 0.75, r * 1.7), (r * 0.3, r * 2.2), (r * 0.3, h)], GLASS, (x, y, z), seg=10)
	C(r * 0.32, r * 0.36, 0.035, OAK, (x, y, z + h - 0.005), seg=8)


def mug(x, y, z, col=None, r=0.042):
	col = col or rng.choice([CREAM, PINK, "a9dcef", "c9e0a8", LILAC])
	L([(0, 0), (r * 0.85, 0), (r, 0.085), (r * 0.86, 0.085), (r * 0.8, 0.02), (0, 0.02)], col, (x, y, z), seg=12)
	T(0.024, 0.007, col, (x + r + 0.010, y, z + 0.045), (90, 0, 0), 10)


def cup(x, y, z, col=CREAM):
	C(0.075, 0.085, 0.012, col, (x, y, z))
	L([(0, 0), (0.03, 0), (0.05, 0.05), (0.044, 0.05), (0.03, 0.02), (0, 0.02)], col, (x, y, z + 0.012), seg=12)
	C(0.041, 0.041, 0.004, "6b432e", (x, y, z + 0.047))


def plate(x, y, z, r=0.11, col=LINEN):
	L([(0, 0), (r * 0.6, 0), (r, 0.018), (r * 0.94, 0.022), (r * 0.58, 0.008), (0, 0.008)], col, (x, y, z), seg=16)


def loaf(x, y, z, kind=None, yaw=0):
	kind = kind or rng.choice(["round", "long", "bun", "plait"])
	if kind == "round":
		S(0.11, BREAD, (x, y, z + 0.045), (1, 1, 0.62))
		for a in (-0.03, 0.03):
			B((0.14, 0.014, 0.012), CRUST, (x, y + a, z + 0.112), (0, 0, yaw), 0.004)
	elif kind == "long":
		o = S(0.062, BREAD, (x, y, z + 0.045), (2.7, 1, 0.85))
		o.rotation_euler.z = math.radians(yaw)
		for k in (-0.09, -0.03, 0.03, 0.09):
			a = math.radians(yaw)
			B((0.016, 0.08, 0.012), CRUST, (x + k * math.cos(a), y + k * math.sin(a), z + 0.095), (0, 0, yaw + 25), 0.004)
	elif kind == "bun":
		for dx, dy in ((-0.055, 0), (0.055, 0.02), (0, -0.05)):
			S(0.052, BREAD, (x + dx, y + dy, z + 0.03), (1, 1, 0.75), 10)
			S(0.016, ROSE, (x + dx, y + dy, z + 0.072), seg=8)
	else:
		for k in range(5):
			S(0.052, BREAD if k % 2 else "dca055", (x + (k - 2) * 0.052, y + (0.012 if k % 2 else -0.012), z + 0.04), (0.9, 1.1, 0.8), 10)


def cake(x, y, z, col=PINK, r=0.13, tall=0.11):
	C(r, r, tall, col, (x, y, z), seg=20)
	T(r * 0.98, 0.014, LINEN, (x, y, z + tall), seg=20)
	T(r * 0.99, 0.012, LINEN, (x, y, z + 0.012), seg=20)
	for k in range(6):
		S(0.016, ROSE, (x + math.cos(k * TAU / 6) * r * 0.7, y + math.sin(k * TAU / 6) * r * 0.7, z + tall + 0.016), seg=8)


def pie(x, y, z, r=0.13):
	L([(0, 0), (r * 0.8, 0), (r, 0.04), (0, 0.055)], CRUST, (x, y, z), seg=18)
	T(r * 0.93, 0.017, BREAD, (x, y, z + 0.045), seg=18)
	for k in (-1, 0, 1):
		B((r * 1.6, 0.018, 0.012), BREAD, (x, y + k * r * 0.45, z + 0.058), bev=0.004)
		B((0.018, r * 1.6, 0.012), BREAD, (x + k * r * 0.45, y, z + 0.062), bev=0.004)


def dome(x, y, z, r=0.17, inside=cake, **kw):
	L([(0, 0), (r * 0.5, 0), (r * 0.18, 0.03), (r * 0.18, 0.09), (r * 1.1, 0.105), (r * 1.1, 0.12), (0, 0.12)], LINEN, (x, y, z), seg=20)
	inside(x, y, z + 0.12, r=r * 0.75, **kw)
	L([(r, 0), (r, r * 0.6), (r * 0.72, r * 1.05), (0, r * 1.25)], GLASS, (x, y, z + 0.12), seg=18)
	S(0.02, GOLD, (x, y, z + 0.14 + r * 1.25), seg=8)


def pot(x, y, z, col=CLAY, size=1.0, bloom=None, trailing=False):
	s = size
	L([(0, 0), (0.07 * s, 0), (0.10 * s, 0.13 * s), (0.115 * s, 0.13 * s), (0.115 * s, 0.165 * s), (0, 0.155 * s)], col, (x, y, z), seg=12)
	for k in range(9):
		a = k * 2.4
		d = 0.02 + 0.085 * s * math.sqrt(k / 9)
		up = z + 0.21 * s + 0.11 * s * (1 - k / 9)
		S(0.062 * s, LEAF if k % 2 else LEAF2, (x + math.cos(a) * d, y + math.sin(a) * d, up), (1, 0.8, 0.75), 8)
		if bloom and k % 2 == 0:
			S(0.026 * s, bloom, (x + math.cos(a) * d * 1.3, y + math.sin(a) * d * 1.3, up + 0.05 * s), seg=8)
	if trailing:
		for k in range(4):
			a = -math.pi / 2 + (k - 1.5) * 0.55
			for j in range(5):
				S(0.030 * s, LEAF if j % 2 else MOSS, (x + math.cos(a) * 0.13 * s, y + math.sin(a) * 0.13 * s, z + 0.14 * s - j * 0.055), (1, 0.7, 0.9), 8)


def candle(x, y, z, h=0.12):
	C(0.05, 0.05, 0.012, GOLD, (x, y, z), seg=12)
	C(0.02, 0.018, h, LINEN, (x, y, z + 0.012), seg=10)
	S(0.013, FIRE, (x, y, z + h + 0.035), (1, 1, 1.8), 8)


def gear(x, y, z, r, col, axis="y", teeth=10, thick=0.04):
	rot = (90, 0, 0) if axis == "y" else (0, 0, 0)
	pts = []
	for k in range(teeth * 4):
		a = k * TAU / (teeth * 4)
		rr = r * (1.0 if k % 4 in (0, 1) else 0.82)
		pts.append((math.cos(a) * rr, math.sin(a) * rr))
	prism(pts, thick, col, (x, y, z), (0, 0, 0) if axis == "y" else (90, 0, 0))
	C(r * 0.28, r * 0.28, thick * 1.5, GOLD, (x, y + thick * 0.2, z), rot, 10)


def crystal(x, y, z, h=0.2, col=MOON):
	for dx, dy, k, t in ((0, 0, 1, 0), (0.05, 0.01, 0.65, 18), (-0.045, 0.02, 0.55, -20)):
		L([(0, 0), (h * 0.16 * k, h * 0.2 * k), (h * 0.14 * k, h * 0.75 * k), (0, h * k)], col, (x + dx, y + dy, z), (0, t, 0), 6, smooth=False)


# ---- fittings ------------------------------------------------------------------------------------------

def counter(w, body=CREAM, panel=PINK, top=OAK, foot=WALNUT, d=0.66, h=0.96):
	B((w, d - 0.08, h - 0.14), body, (0, 0.02, h / 2), bev=0.02)
	B((w - 0.04, d - 0.12, 0.10), foot, (0, 0.03, 0.05))
	B((w + 0.08, d + 0.04, 0.07), top, (0, 0, h - 0.035), bev=0.025, seg=2)
	B((w + 0.02, d - 0.04, 0.03), GOLD, (0, 0, h - 0.09), bev=0.008)
	n = max(round(w / 0.62), 1)
	for k in range(n):
		x = (k + 0.5) * w / n - w / 2
		B((w / n - 0.12, 0.03, h - 0.36), panel, (x, -d / 2 + 0.05, h / 2 - 0.02), bev=0.014)
		L([(0, 0), (0.05, 0.0), (0.0, 0.03)], GOLD, (x, -d / 2 + 0.036, h / 2 - 0.02), (90, 0, 0), 4, smooth=False)
	for x in (-w / 2 + 0.02, w / 2 - 0.02):
		C(0.045, 0.045, h - 0.2, top, (x, -d / 2 + 0.06, 0.1), seg=10)


def case(w, h, d, rows, fill, wood=OAK, back=WALNUT, crown=True, z0=0.12):
	"""A shelved case against a wall; fill(row, x0, x1, y, z, room) stocks each shelf."""
	B((w, 0.03, h), back, (0, -0.015, h / 2), bev=0)
	for x in (-w / 2 + 0.03, w / 2 - 0.03):
		B((0.06, d, h), wood, (x, -d / 2, h / 2), bev=0.012)
	B((w - 0.02, d - 0.02, z0), wood, (0, -d / 2 + 0.01, z0 / 2))
	step = (h - z0 - 0.05) / rows
	for r in range(rows + 1):
		z = z0 + r * step
		B((w - 0.08, d - 0.02, 0.035), wood, (0, -d / 2, z), bev=0.006)
		if r < rows:
			fill(r, -w / 2 + 0.09, w / 2 - 0.09, -d / 2, z + 0.018, step - 0.05)
	if crown:
		B((w + 0.10, d + 0.06, 0.06), wood, (0, -d / 2, h + 0.01), bev=0.02)
		B((w + 0.04, d + 0.03, 0.05), GOLD, (0, -d / 2, h - 0.04), bev=0.01)


def ledge(w, fill, d=0.24, wood=OAK):
	B((w, d, 0.04), wood, (0, -d / 2, 0), bev=0.01)
	for x in (-w / 2 + 0.12, w / 2 - 0.12):
		prism([(0, 0), (0, -0.20), (0.03, -0.20), (0.03, 0)], 0.03, wood, (x, 0, -0.01))
		R((x, -0.02, -0.17), (x, -d + 0.05, -0.02), 0.014, wood)
	fill(0, -w / 2 + 0.08, w / 2 - 0.08, -d / 2, 0.02, 0.4)


def spread(thing, gap, **kw):
	def fill(row, x0, x1, y, z, room):
		n = max(int((x1 - x0) / gap), 1)
		for k in range(n):
			thing(x0 + (k + 0.5) * (x1 - x0) / n, y + rng.uniform(-0.02, 0.02), z, **kw)
	return fill


def mixed(*fills):
	return lambda row, x0, x1, y, z, room: fills[row % len(fills)](row, x0, x1, y, z, room)


def full_books(row, x0, x1, y, z, room):
	books(x0, x1, y - 0.02, z, room)


def till():
	B((0.34, 0.30, 0.16), PLUM, (0, 0, 0.08), bev=0.03, seg=2)
	B((0.32, 0.20, 0.20), PLUM, (0, 0.04, 0.25), (18, 0, 0), 0.03, 2)
	for r in range(3):
		for k in range(4):
			C(0.018, 0.016, 0.018, CREAM, (-0.09 + k * 0.06, -0.075 + r * 0.045, 0.24 + r * 0.05), (30, 0, 0), 8)
	B((0.24, 0.03, 0.09), GOLD, (0, 0.08, 0.40), bev=0.02)
	S(0.02, GOLD, (0, -0.16, 0.08), seg=8)


def bell():
	L([(0, 0), (0.055, 0), (0.05, 0.02), (0.02, 0.045), (0, 0.05)], GOLD, seg=14)
	S(0.01, GOLD, (0, 0, 0.055), seg=8)


def round_table(cloth=PINK, r=0.42, h=0.74):
	L([(0, 0), (0.24, 0), (0.22, 0.04), (0.05, 0.09), (0.04, h - 0.1), (0.12, h - 0.04), (0, h - 0.04)], WALNUT)
	C(r, r, 0.045, OAK, (0, 0, h - 0.045), seg=26)
	L([(0, h + 0.006), (r * 0.97, h + 0.006), (r * 1.03, h - 0.02), (r * 1.05, h - 0.13)], cloth, seg=26)
	T(r * 1.05, 0.008, LINEN, (0, 0, h - 0.13), seg=26)


def seats(cloth, x, y, n=2, r=0.78, turn=0.0, tint=None, chair="chair"):
	for k in range(n):
		a = turn + k * TAU / n
		put(home(chair, tint=tint or {}), x=x + math.cos(a) * r, y=y + math.sin(a) * r, yaw=math.degrees(a) - 90)


def pendant(col=CREAM, drop=0.8, glow=WARM, r=0.17):
	R((0, 0, 0), (0, 0, -drop), 0.010, IRON)
	L([(0.03, 0), (0.05, -0.03), (r, -0.17), (r * 1.04, -0.19), (r * 0.98, -0.19), (0.04, -0.04)], col, (0, 0, -drop + 0.02), seg=18)
	T(r * 1.02, 0.010, GOLD, (0, 0, -drop - 0.17), seg=18)
	S(0.065, glow, (0, 0, -drop - 0.13), seg=12)


def lantern(col=GOLD, drop=0.5, glow=WARM):
	R((0, 0, 0), (0, 0, -drop), 0.008, IRON)
	L([(0, 0), (0.05, -0.03), (0.09, -0.06), (0.09, -0.075), (0, -0.075)], col, (0, 0, -drop), seg=8, smooth=False)
	L([(0.07, 0), (0.07, 0.16)], GLASS, (0, 0, -drop - 0.235), seg=8, smooth=False)
	C(0.08, 0.08, 0.02, col, (0, 0, -drop - 0.255), seg=8)
	S(0.045, glow, (0, 0, -drop - 0.155), (1, 1, 1.3), 10)


def mat(w=1.1, d=0.6, col="9a6a4a", edge="6b4a3a"):
	B((w, d, 0.02), col, (0, 0, 0.045), bev=0.008)
	for s in (-1, 1):
		B((w, 0.05, 0.023), edge, (0, s * (d / 2 - 0.05), 0.046), bev=0.006)


def rug(w, d, col, edge, mark=None):
	B((w, d, 0.018), edge, (0, 0, 0.040), bev=0.006)
	B((w - 0.16, d - 0.16, 0.018), col, (0, 0, 0.044), bev=0.004)
	B((w - 0.30, d - 0.30, 0.018), edge, (0, 0, 0.047), bev=0.004)
	B((w - 0.36, d - 0.36, 0.018), col, (0, 0, 0.050), bev=0.004)
	if mark:
		n = max(int((max(w, d) - 0.5) / 0.55), 1)
		for k in range(n):
			t = (k + 0.5) / n - 0.5
			L([(0, 0), (0.15, 0), (0, 0.006)], mark, ((max(w, d) - 0.5) * t if w >= d else 0, 0 if w >= d else (max(w, d) - 0.5) * t, 0.058), seg=4, smooth=False)


def round_rug(r, col, edge, mark):
	C(r, r, 0.016, edge, (0, 0, 0.032), seg=36)
	C(r - 0.10, r - 0.10, 0.016, col, (0, 0, 0.038), seg=36)
	for k in range(12):
		a = k * TAU / 12
		S(0.05, mark, (math.cos(a) * (r - 0.22), math.sin(a) * (r - 0.22), 0.050), (1, 1, 0.12), 8)
	L([(0, 0), (r * 0.34, 0), (0, 0.006)], mark, (0, 0, 0.056), seg=8, smooth=False)


def curtains(col, w=1.0, top=2.42, low=0.92, rod=WALNUT):
	R((-w, -0.12, top), (w, -0.12, top), 0.018, rod)
	for s in (-1, 1):
		S(0.035, GOLD, (s * w, -0.12, top), seg=8)
		for k in range(5):
			x = s * (w - 0.04 - k * 0.055)
			pull = 0.05 + 0.02 * k
			mid = low + (top - low) * 0.40
			R((x, -0.12, top), (s * (w - 0.03 - pull * 0.4), -0.12, mid), 0.034, col, 8, 0.024)
			R((s * (w - 0.03 - pull * 0.4), -0.12, mid), (s * (w - 0.02 - k * 0.045), -0.11, low - 0.05), 0.024, col, 8, 0.036)
		T(0.062, 0.014, GOLD, (s * (w - 0.075), -0.12, low + (top - low) * 0.40), seg=12)
	n = 9
	for k in range(n):
		x = (k + 0.5) / n * 2 * w - w
		S(w / n * 1.04, col, (x, -0.135, top - 0.03), (1, 0.45, 1.25), 8)


def frame(w, h, inner, col=GOLD):
	B((w, 0.04, h), col, (0, -0.02, 0), bev=0.014)
	B((w - 0.09, 0.02, h - 0.09), inner, (0, -0.036, 0), bev=0.002)


def landscape(w=0.7, h=0.5, sky="bfe0f0", land="8fbf6a", sun="ffe9a8"):
	frame(w, h, sky, WALNUT)
	iw, ih = w - 0.10, h - 0.10
	prism([(-iw / 2, -ih / 2), (iw / 2, -ih / 2), (iw / 2, -ih * 0.10), (iw * 0.2, ih * 0.10), (-iw * 0.15, -ih * 0.12), (-iw / 2, ih * 0.02)], 0.006, land, (0, -0.045, 0))
	prism([(-iw / 2, -ih / 2), (iw / 2, -ih / 2), (iw / 2, -ih * 0.30), (0, -ih * 0.18), (-iw / 2, -ih * 0.34)], 0.006, MOSS, (0, -0.049, 0))
	C(0.045, 0.045, 0.006, sun, (iw * 0.25, -0.046, ih * 0.24), (90, 0, 0), 14)


def slate_board(w=1.2, h=0.8, title=True):
	B((w, 0.05, h), OAK, (0, -0.025, 0), bev=0.016)
	B((w - 0.10, 0.02, h - 0.10), "3b3a4a", (0, -0.045, 0), bev=0.002)
	if title:
		B((w * 0.42, 0.004, 0.030), HONEY, (0, -0.057, h / 2 - 0.13), bev=0)
	for k in range(int((h - 0.32) / 0.09)):
		z = h / 2 - 0.23 - k * 0.09
		a = rng.uniform(0.28, 0.40) * w
		B((a, 0.004, 0.018), "e9e4f0", (-w / 2 + 0.11 + a / 2, -0.057, z), bev=0)
		B((0.09, 0.004, 0.018), PINK, (w / 2 - 0.15, -0.057, z), bev=0)


def back_door(col=OAK):
	"""The door to the rooms upstairs."""
	B((1.04, 0.07, 2.16), WALNUT, (0, -0.035, 1.08), bev=0.02)
	B((0.84, 0.05, 2.02), col, (0, -0.065, 1.01), bev=0.012)
	for z, h in ((0.52, 0.66), (1.45, 0.86)):
		B((0.60, 0.02, h), WALNUT, (0, -0.090, z), bev=0.01)
		B((0.50, 0.02, h - 0.10), col, (0, -0.098, z), bev=0.01)
	S(0.032, GOLD, (0.33, -0.125, 0.98), seg=10)
	L([(0, 0), (0.05, 0), (0, 0.02)], GOLD, (0, -0.108, 1.62), (90, 0, 0), 5, smooth=False)


def stool(col=LILAC, h=0.62):
	C(0.17, 0.17, 0.05, OAK, (0, 0, h - 0.05), seg=16)
	L([(0, 0), (0.16, 0), (0.15, 0.04), (0, 0.06)], col, (0, 0, h), seg=16)
	for k in range(4):
		a = k * TAU / 4 + 0.78
		R((math.cos(a) * 0.09, math.sin(a) * 0.09, h - 0.04), (math.cos(a) * 0.17, math.sin(a) * 0.17, 0), 0.02, WALNUT)
	T(0.13, 0.010, GOLD, (0, 0, 0.22), seg=16)


# ---- the cafe ---------------------------------------------------------------------------------------

def coffee_engine():
	B((0.74, 0.42, 0.10), WALNUT, (0, 0, 0.05), bev=0.03, seg=2)
	L([(0, 0), (0.19, 0), (0.21, 0.05), (0.21, 0.36), (0.17, 0.46), (0.06, 0.54), (0, 0.55)], COPPER, (-0.12, 0.02, 0.10), seg=22)
	for z in (0.16, 0.44):
		T(0.212, 0.012, GOLD, (-0.12, 0.02, z), seg=22)
	T(0.045, 0.016, GOLD, (-0.12, 0.02, 0.70), (90, 0, 0), 14)
	C(0.075, 0.075, 0.02, CREAM, (-0.12, -0.18, 0.34), (90, 0, 0), 16)
	T(0.075, 0.010, GOLD, (-0.12, -0.20, 0.34), (90, 0, 0), 16)
	R((-0.12, -0.21, 0.34), (-0.09, -0.21, 0.38), 0.005, RED)
	L([(0, 0), (0.12, 0), (0.13, 0.04), (0.13, 0.20), (0, 0.24)], COPPER, (0.24, 0.04, 0.10), seg=18)
	for x in (0.16, 0.30):
		R((x, -0.06, 0.26), (x, -0.17, 0.25), 0.018, GOLD)
		R((x, -0.17, 0.26), (x, -0.17, 0.20), 0.014, GOLD)
		R((x, -0.17, 0.27), (x + 0.02, -0.25, 0.30), 0.011, WALNUT)
	R((0.02, 0.02, 0.58), (0.24, 0.04, 0.36), 0.014, GOLD)
	cup(0.23, -0.16, 0.10)


def cafe():
	put(counter, 3.7, "8fc0b8", CREAM, OAK, x=1.35, y=1.25)
	put(coffee_engine, x=2.55, y=1.30, z=0.96)
	put(till, x=-0.10, y=1.32, z=0.96, solid=False)
	put(lambda: [dome(0, 0, 0), dome(0.44, 0.02, 0, inside=pie), dome(0.88, 0, 0, inside=cake, col="ffe9a8")], x=0.45, y=1.22, z=0.96)
	put(lambda: [cup(k * 0.16, 0, 0) for k in range(3)], x=1.85, y=1.10, z=0.96)
	wall("back", 0.05, case, 1.5, 2.3, 0.36, 4, mixed(spread(mug, 0.14), spread(crock, 0.20), spread(mug, 0.13), spread(jar, 0.17, col="6b432e")), OAK, "4f8a82")
	wall("back", 2.75, case, 1.9, 2.3, 0.36, 4, mixed(spread(jar, 0.17, col="7a4a2e"), spread(mug, 0.14), spread(crock, 0.19), spread(pot, 0.36, size=0.8, trailing=True)), OAK, "4f8a82")
	wall("back", 1.38, slate_board, 0.98, 1.15, z=1.70)
	wall("back", 1.38, lambda: crystal_moon(0.24), z=2.42)
	for (x, y, cloth, n, turn) in ((0.45, -1.55, "f2d2a0", 2, 0.2), (2.75, -2.55, "a9d6cf", 3, 0.6), (2.95, -0.45, PINK, 2, 1.7), (0.55, -3.10, "d9c6f0", 2, 0.0)):
		put(round_table, cloth, x=x, y=y)
		seats(cloth, x, y, n, 0.70, turn, {"Pink": cloth})
		put(lambda: [cup(-0.14, 0.10, 0), cup(0.16, -0.08, 0, "ffd6e6"), plate(0.0, 0.0 + 0.17, 0), loaf(0, 0.17, 0.01, "bun")] and vase(0.0, -0.02), x=x, y=y, z=0.75)
	wall("left", 2.0, lambda: sacks(["Bean", "Bean"], "8a6a4a"))
	wall("left", 0.6, home("barrel"))
	put(home("plant"), x=-3.55, y=-3.55, size=1.5)
	wall("left", 1.9, ledge, 1.5, spread(jar, 0.19, col="7a4a2e"), z=1.45)
	wall("left", 1.9, landscape, 0.9, 0.55, z=2.08)
	wall("right", 1.0, landscape, 0.8, 0.6, "ffd9c0", "c9a0d0", z=1.75)
	for x in (0.1, 1.35, 2.6):
		put(pendant, "5fa8a0", 0.62, x=x, y=1.2, z=CEIL)
	for x, y in ((0.45, -1.55), (2.75, -2.3)):
		put(pendant, "f2d2a0", 0.70, x=x, y=y, z=CEIL)
	light(1.3, 0.6, 2.0, reach=6.0, energy=1.1)
	light(1.4, -2.2, 1.9, reach=5.5, energy=0.9)


def crystal_moon(r):
	pts = []
	for k in range(17):
		a = math.radians(40 + 280 * k / 16)
		pts.append((math.cos(a) * r, math.sin(a) * r))
	for k in range(17):
		a = math.radians(320 - 280 * k / 16)
		q = Vector((math.cos(a) * r * 0.78 + r * 0.30, math.sin(a) * r * 0.80))
		pts.append((q.x, q.y))
	prism(pts, 0.04, GOLD, (0, 0, 0))
	L([(0, 0), (r * 0.30, 0), (0, 0.03)], HONEY + "*", (r * 0.45, -0.01, r * 0.1), (90, 0, 0), 5, smooth=False)


def vase(x, y, z=0.0):
	L([(0, 0), (0.03, 0), (0.045, 0.05), (0.02, 0.10), (0.028, 0.12), (0, 0.12)], LILAC, (x, y, z), seg=12)
	for k in range(3):
		a = k * 2.1
		R((x, y, z + 0.11), (x + math.cos(a) * 0.05, y + math.sin(a) * 0.05, z + 0.24), 0.004, LEAF)
		S(0.026, (PINK, HONEY, LINEN)[k], (x + math.cos(a) * 0.05, y + math.sin(a) * 0.05, z + 0.25), seg=8)
	return True


def sacks(names, col="d9c39a"):
	for k, (x, y, s, lean) in enumerate(((-0.26, -0.30, 1.0, 5), (0.28, -0.32, 0.9, -6), (0.0, -0.66, 0.78, 3))):
		L([(0, 0), (0.21, 0), (0.25, 0.12), (0.24, 0.36), (0.15, 0.50), (0.13, 0.54), (0.18, 0.60), (0.12, 0.61), (0, 0.55)], col if k != 1 else "e3d0aa", (x, y, 0), (0, lean, 0), 14, (s, s * 0.86, s))
		T(0.14 * s, 0.014, RED, (x, y, 0.52 * s), seg=14)
		B((0.18 * s, 0.01, 0.13 * s), CREAM, (x, y - 0.212 * s, 0.25 * s), (4, 0, 0), 0.01)


# ---- the bakery --------------------------------------------------------------------------------------

def oven():
	B((2.0, 0.95, 0.72), STONE, (0, -0.48, 0.36), bev=0.04)
	B((2.12, 1.05, 0.09), "8f88a6", (0, -0.50, 0.76), bev=0.025)
	L([(1.0, 0), (0.98, 0.30), (0.84, 0.64), (0.55, 0.90), (0.0, 1.0)], "d9a58a", (0, -0.42, 0.80), seg=28, scale=(1, 0.50, 1))
	n = 11
	for k in range(n):
		a = math.pi * (k + 0.5) / n
		B((0.15, 0.16, 0.17), (CLAY, "d98468", "b85c46")[k % 3], (math.cos(a) * 0.44, -0.93, 0.88 + math.sin(a) * 0.44), (0, 90 - math.degrees(a), 0), 0.02)
	pts = [(math.cos(math.pi * k / 14) * 0.36, math.sin(math.pi * k / 14) * 0.36) for k in range(15)]
	prism(pts, 0.05, "3a2a2a", (0, -0.90, 0.86))
	prism([(x * 0.80, z * 0.72) for x, z in pts], 0.02, "ff8a3c*", (0, -0.95, 0.87))
	for x in (-0.16, 0.02, 0.18):
		R((x - 0.10, -0.97, 0.89), (x + 0.08, -0.99, 0.93), 0.03, "5a3a2c")
	B((0.62, 0.50, 1.06), STONE, (0, -0.30, 2.24), bev=0.03)
	for z in (1.86, 2.30, 2.62):
		B((0.70, 0.58, 0.07), "8f88a6", (0, -0.30, z), bev=0.02)
	for x in (-0.62, 0.62):
		B((0.42, 0.02, 0.34), "3a2a2a", (x, -0.965, 0.34), bev=0)
		for k in range(4):
			C(0.05, 0.05, 0.12, (OAK, PINE)[k % 2], (x - 0.13 + (k % 2) * 0.13 + 0.06 * (k // 2), -0.94, 0.24 + (k // 2) * 0.10), (90, 0, 0), 9)
	R((0.92, -1.08, 0.02), (0.86, -0.86, 1.60), 0.018, OAK)
	B((0.22, 0.02, 0.26), PINE, (0.855, -0.85, 1.70), (-8, -3, 0), 0.03)


def bread_rack():
	def fill(row, x0, x1, y, z, room):
		kinds = ["long", "round", "plait", "bun"]
		n = int((x1 - x0) / (0.34 if row % 2 == 0 else 0.27))
		for k in range(n):
			loaf(x0 + (k + 0.5) * (x1 - x0) / n, y, z, kinds[(row + (k % 2 if row > 1 else 0)) % 4], 0)
	case(1.9, 2.1, 0.42, 5, fill, PINE, WALNUT)


def glass_case(w=1.9):
	B((w, 0.62, 0.52), "f7d9c4", (0, 0, 0.30), bev=0.02)
	B((w - 0.04, 0.56, 0.08), WALNUT, (0, 0.02, 0.04))
	n = 3
	for k in range(n):
		B((w / n - 0.10, 0.02, 0.34), "e9a58c", ((k + 0.5) * w / n - w / 2, -0.315, 0.31), bev=0.01)
	B((w + 0.04, 0.66, 0.05), OAK, (0, 0, 0.58), bev=0.015)
	B((w - 0.10, 0.40, 0.02), LINEN, (0, 0.05, 0.86), bev=0)
	B((w + 0.04, 0.50, 0.05), OAK, (0, 0.06, 1.14), bev=0.015)
	for x in (-w / 2 + 0.02, w / 2 - 0.02):
		for y in (-0.16, 0.28):
			B((0.035, 0.035, 0.54), GOLD, (x, y, 0.86), bev=0.006)
	B((w - 0.02, 0.012, 0.56), GLASS, (0, -0.22, 0.86), (-14, 0, 0), 0)
	for k in range(5):
		x = (k + 0.5) / 5 * (w - 0.2) - (w - 0.2) / 2
		(cake if k % 2 else pie)(x, 0.0, 0.605, r=0.115)
		plate(x, 0.05, 0.87, 0.13)
		loaf(x, 0.05, 0.88, "bun" if k % 2 == 0 else "plait")


def bakery():
	wall("back", 2.55, oven, solid=True)
	wall("back", 0.05, ledge, 1.9, spread(crock, 0.24), z=1.50)
	wall("back", 0.05, ledge, 1.9, spread(jar, 0.20, col="f3e2c0"), z=2.05)
	put(home("table"), x=0.15, y=2.5)      # where one cooks (scripts/story/kitchen.gd)
	put(glass_case, 2.0, x=0.30, y=1.15)
	put(counter, 1.75, "f7d9c4", "e9a58c", OAK, x=2.42, y=1.15)
	put(till, x=1.95, y=1.20, z=0.96, solid=False)
	put(lambda: [loaf(0, 0, 0.0, "round"), loaf(0.26, 0.02, 0, "round"), loaf(0.12, 0.03, 0.10, "round")], x=2.55, y=1.10, z=0.96)
	wall("left", 2.0, bread_rack)
	wall("left", 0.35, lambda: sacks(["Flour"], "f3ead6"))
	# a table of today's baking in the middle of the floor
	put(round_table, "f7d9c4", 0.62, 0.70, x=1.55, y=-1.55)
	put(lambda: [cake(0, 0, 0.14, "fff4e0", 0.17, 0.13), cake(0, 0, 0.27, PINK, 0.115, 0.10)] and L([(0, 0), (0.12, 0), (0.04, 0.03), (0.04, 0.11), (0.22, 0.125), (0.22, 0.14), (0, 0.14)], LINEN), x=1.55, y=-1.55, z=0.71)
	put(lambda: [basket(math.cos(a) * 0.42, math.sin(a) * 0.42, 0, k) for k, a in enumerate((0.5, 2.6, 4.7))], x=1.55, y=-1.55, z=0.71)
	put(round_table, "ffe9c9", 0.36, x=3.05, y=-2.95)
	seats(None, 3.05, -2.95, 2, 0.66, 1.9, {"Pink": "f2b49a"})
	put(lambda: [plate(0, 0, 0), loaf(0, 0, 0.01, "bun"), mug(0.18, 0.1, 0)], x=3.05, y=-2.95, z=0.75)
	wall("right", 0.35, landscape, 0.8, 0.55, "ffe2b8", "e8c060", z=1.75)
	put(home("plant"), x=0.35, y=-3.55, size=1.4)
	for x in (0.3, 2.4):
		put(pendant, CLAY, 0.60, x=x, y=1.1, z=CEIL)
	put(pendant, "f7d9c4", 0.62, x=1.55, y=-1.55, z=CEIL, r=0.24)
	put(utensils, x=0.15, y=3.55, z=CEIL)
	light(2.4, 2.4, 1.1, "ff9a4d", 4.5, 1.3, True)
	light(1.2, 0.2, 2.0, reach=6.5, energy=1.0)
	light(1.6, -2.4, 1.9, reach=5.0, energy=0.7)


def basket(x, y, z, k=0):
	L([(0, 0), (0.12, 0), (0.16, 0.09), (0.145, 0.09), (0.11, 0.02), (0, 0.02)], "c98b4a", (x, y, z), seg=14)
	T(0.155, 0.014, "a86b34", (x, y, z + 0.09), seg=14)
	for j in range(4):
		a = j * TAU / 4
		S(0.058, BREAD if j % 2 else CRUST, (x + math.cos(a) * 0.065, y + math.sin(a) * 0.065, z + 0.085), (1.1, 0.9, 0.8), 8)


def utensils():
	R((-0.75, 0, -0.42), (0.75, 0, -0.42), 0.015, IRON)
	for x in (-0.6, 0.6):
		R((x, 0, 0), (x, 0, -0.42), 0.010, IRON)
	for k in range(7):
		x = -0.6 + k * 0.2
		low = -0.70 - 0.05 * (k % 3)
		R((x, 0, -0.42), (x, 0, low), 0.009, (GOLD, OAK, IRON)[k % 3])
		if k % 3 == 0:
			L([(0.10, 0), (0.09, -0.05), (0, -0.09)], COPPER, (x, 0, low + 0.02), seg=14)
		elif k % 3 == 1:
			S(0.045, OAK, (x, 0, low - 0.03), (0.8, 0.35, 1.2), 10)
		else:
			C(0.09, 0.09, 0.03, COPPER, (x, 0.015, low - 0.06), (90, 0, 0), 16)


# ---- the tailor's --------------------------------------------------------------------------------------

def dress_form(main, trim, style=0):
	L([(0, 0), (0.20, 0), (0.18, 0.03), (0.03, 0.06), (0.025, 0.70), (0, 0.70)], WALNUT, seg=14)
	L([(0, 1.44), (0.035, 1.44), (0.05, 1.38), (0.045, 1.33), (0.15, 1.27), (0.165, 1.15), (0.115, 0.98), (0.13, 0.90)], main, seg=20, scale=(1, 0.72, 1))
	S(0.05, GOLD, (0, 0, 1.46), seg=10)
	low = (0.42, 0.18, 0.30)[style]
	r = (0.36, 0.44, 0.40)[style]
	seg = 40
	import bmesh
	bm = bmesh.new()
	rings = []
	for i in range(7):
		t = i / 6
		z = 0.94 + (low - 0.94) * t
		rr = 0.125 + (r - 0.125) * t ** 0.8
		rings.append([bm.verts.new((math.cos(a) * rr * (1 + 0.05 * t * math.sin(a * 10)), math.sin(a) * rr * 0.86 * (1 + 0.05 * t * math.sin(a * 10)), z)) for a in [k * TAU / seg for k in range(seg)]])
	for lo, hi in zip(rings, rings[1:]):
		for k in range(seg):
			bm.faces.new((lo[k], lo[(k + 1) % seg], hi[(k + 1) % seg], hi[k]))
	keep(bm, main)
	T(r * 0.95, 0.018, trim, (0, 0, low + 0.01), seg=30).scale = (1, 0.86, 1)
	T(0.128, 0.022, trim, (0, 0, 0.955), seg=20).scale = (1, 0.76, 1)
	for s in (-1, 1):
		S(0.075, trim if style else main, (s * 0.17, 0, 1.24), (1, 0.9, 1), 10)
	for k in range(3):
		S(0.012, GOLD, (0, -0.122 + 0.004 * k, 1.20 - k * 0.07), seg=8)
	if style == 1:
		S(0.06, trim, (-0.05, -0.10, 0.94), (1.3, 0.6, 0.8), 10)
		S(0.06, trim, (0.05, -0.10, 0.94), (1.3, 0.6, 0.8), 10)


def rolls(row, x0, x1, y, z, room):
	cols = ["d9668c", "7fb0e0", "f2d2a0", "9a7fe0", "6fc3a0", "e8b04a", "fff4e0", "5f6aa8", "f4b6cf", "a8434a", "8fb96a", "c9a27a"]
	n = int((x1 - x0) / 0.155)
	for k in range(n):
		x = x0 + (k + 0.5) * (x1 - x0) / n
		for j in range(max(int(room / 0.15), 1)):
			C(0.066, 0.066, 0.34, cols[(k * 5 + row * 3 + j * 7) % 12], (x, y + 0.17, z + 0.07 + j * 0.135), (90, 0, 0), 12)
			C(0.022, 0.022, 0.352, PINE, (x, y + 0.176, z + 0.07 + j * 0.135), (90, 0, 0), 8)


def sewing_machine():
	B((0.52, 0.22, 0.05), WALNUT, (0, 0, 0.025), bev=0.015)
	B((0.42, 0.10, 0.09), NAVY, (0.0, 0, 0.34), bev=0.03, seg=2)
	B((0.10, 0.11, 0.30), NAVY, (0.17, 0, 0.20), bev=0.03, seg=2)
	B((0.08, 0.11, 0.13), NAVY, (-0.17, 0, 0.29), bev=0.025, seg=2)
	R((-0.17, 0, 0.24), (-0.17, 0, 0.06), 0.009, GOLD)
	T(0.075, 0.014, GOLD, (0.25, 0, 0.32), (0, 90, 0), 16)
	C(0.022, 0.022, 0.07, ROSE, (0.02, 0, 0.385), seg=10)
	for k in (-1, 1):
		L([(0, 0), (0.02, 0), (0, 0.004)], GOLD, (k * 0.06, -0.052, 0.34), (90, 0, 0), 6, smooth=False)
	B((0.30, 0.34, 0.012), PINK, (-0.18, -0.10, 0.058), (0, 0, 6), 0.004)


def cutting_table():
	B((2.3, 1.0, 0.07), PINE, (0, 0, 0.88), bev=0.02, seg=2)
	for x in (-1.0, 1.0):
		for y in (-0.38, 0.38):
			B((0.09, 0.09, 0.85), WALNUT, (x, y, 0.425), bev=0.015)
	B((2.0, 0.76, 0.05), OAK, (0, 0, 0.26), bev=0.01)
	for k in range(4):
		crate_col = (LILAC, PINK, "a9d6cf", "f2d2a0")[k]
		B((0.40, 0.46, 0.28), crate_col, (-0.72 + k * 0.48, 0, 0.43), bev=0.02)
		B((0.14, 0.01, 0.06), CREAM, (-0.72 + k * 0.48, -0.235, 0.45), bev=0.005)
	B((1.15, 0.80, 0.012), "9a7fe0", (-0.42, 0.02, 0.922), (0, 0, 3), 0.004)
	B((0.02, 0.36, 0.30), "9a7fe0", (-1.17, 0.02, 0.78), bev=0.006)
	R((-0.98, 0.32, 0.99), (0.14, 0.36, 0.99), 0.062, "9a7fe0", 14)
	for a in (12, -14):
		B((0.26, 0.022, 0.008), "cfd3e0", (0.46, -0.20, 0.925), (0, 0, a), 0.003)
	T(0.032, 0.009, RED, (0.61, -0.16, 0.93), seg=12)
	T(0.032, 0.009, RED, (0.61, -0.245, 0.93), seg=12)
	T(0.07, 0.012, HONEY, (0.88, 0.24, 0.925), seg=16)
	T(0.045, 0.012, HONEY, (0.88, 0.24, 0.94), seg=16)
	B((0.55, 0.045, 0.012), PINE, (0.45, 0.30, 0.922), (0, 0, -8), 0.003)
	S(0.06, ROSE, (0.20, -0.32, 0.95), (1, 1, 0.75))
	for k in range(6):
		R((0.20 + 0.02 * math.cos(k), -0.32 + 0.02 * math.sin(k), 0.98), (0.20 + 0.045 * math.cos(k), -0.32 + 0.045 * math.sin(k), 1.045), 0.003, GOLD, 5)


def spool_rack():
	B((1.7, 0.05, 1.1), PINE, (0, -0.025, 0), bev=0.02)
	for r in range(5):
		for k in range(9):
			x, z = -0.68 + k * 0.17, 0.42 - r * 0.21
			C(0.030, 0.030, 0.025, OAK, (x, -0.05, z), (90, 0, 0), 10)
			C(0.040, 0.040, 0.085, (JEWELS + ["fff4e0", "f4b6cf", "3d3f6b"])[(k * 3 + r * 4) % 11], (x, -0.07, z), (90, 0, 0), 12)
			C(0.030, 0.030, 0.018, OAK, (x, -0.155, z), (90, 0, 0), 10)


def tall_mirror(w=0.72, h=1.9):
	pts = [(-w / 2, 0), (w / 2, 0), (w / 2, h - w / 2)] + [(math.cos(math.pi * k / 12) * w / 2, h - w / 2 + math.sin(math.pi * k / 12) * w / 2) for k in range(1, 12)] + [(-w / 2, h - w / 2)]
	prism(pts, 0.06, GOLD, (0, 0, 0.08))
	prism([(x * 0.86, 0.05 + z * 0.94) for x, z in pts], 0.012, "dcecf6", (0, -0.056, 0.08))
	for k, x in enumerate((-0.12, 0.02)):
		B((0.03, 0.004, h * 0.5), LINEN, (x, -0.071, h * 0.55), (0, 24, 0), 0)
	S(0.05, ROSE, (0, -0.05, h + 0.10), (1.4, 0.6, 0.9), 10)


def tailor():
	wall("back", 1.45, case, 3.6, 2.45, 0.42, 5, rolls, OAK, WALNUT)
	put(cutting_table, x=1.55, y=1.05)
	wall("left", 2.0, spool_rack, z=1.62)
	wall("left", 2.0, chest_of_drawers, 1.5, "f7e2ea", ROSE)
	wall("right", 1.85, tall_mirror)
	put(lambda: C(0.55, 0.52, 0.14, OAK, seg=28) and L([(0, 0.14), (0.50, 0.14), (0.49, 0.16), (0, 0.16)], ROSE, seg=28), x=3.05, y=-0.55)
	wall("right", -0.55, tall_mirror, 0.85, 2.05)
	for x, y, m, t, s, yaw in ((0.95, -3.05, "5f6aa8", GOLD, 1, 10), (2.05, -3.20, "f4b6cf", LINEN, 0, -8), (3.15, -2.85, "6fae8a", HONEY, 2, -35)):
		put(dress_form, m, t, s, x=x, y=y, yaw=yaw)
	put(sewing_desk, x=0.45, y=-1.15, yaw=0)
	put(home("chair"), x=0.45, y=-0.50, yaw=0)
	put(rug, 2.6, 1.7, "e9c6d6", ROSE, LINEN, x=1.9, y=-1.35)
	put(garment_rail, x=-3.45, y=-0.10, yaw=90)
	put(home("plant"), x=-3.5, y=-3.5, size=1.4)
	for x, y in ((0.8, 1.05), (2.3, 1.05), (1.6, -1.6)):
		put(pendant, "e58fb0", 0.62, x=x, y=y, z=CEIL)
	light(1.5, 0.6, 2.0, "ffe0c0", 6.5, 1.1)
	light(1.9, -2.2, 2.0, "ffe0c0", 5.0, 0.9)


def chest_of_drawers(w=1.3, body=CREAM, face=PINK, rows=3, h=0.92):
	B((w, 0.46, h - 0.06), body, (0, -0.23, h / 2), bev=0.02)
	B((w + 0.06, 0.50, 0.05), OAK, (0, -0.24, h - 0.025), bev=0.015)
	for r in range(rows):
		for k in range(2):
			x = (k - 0.5) * w / 2
			z = 0.13 + (r + 0.5) * (h - 0.22) / rows
			B((w / 2 - 0.08, 0.02, (h - 0.22) / rows - 0.05), face, (x, -0.465, z), bev=0.01)
			S(0.02, GOLD, (x, -0.49, z), seg=8)


def sewing_desk():
	B((1.15, 0.55, 0.05), OAK, (0, 0, 0.74), bev=0.015)
	for x in (-0.50, 0.50):
		for y in (-0.2, 0.2):
			R((x, y, 0.72), (x * 1.04, y * 1.1, 0), 0.025, IRON)
		R((x, -0.2, 0.2), (x, 0.2, 0.55), 0.012, IRON)
	T(0.22, 0.016, IRON, (0.40, 0.05, 0.36), (0, 90, 0), 20)
	B((0.42, 0.26, 0.03), IRON, (0, 0, 0.13), (10, 0, 0), 0.008)
	before = loose()
	sewing_machine()
	for o in loose():
		if o not in before:
			o.matrix_basis = Matrix.Translation((0, 0.02, 0.765)) @ o.matrix_basis


def garment_rail():
	for x in (-0.75, 0.75):
		R((x, 0, 0), (x, 0, 1.62), 0.022, GOLD)
		R((x, -0.25, 0.02), (x, 0.25, 0.02), 0.022, GOLD)
	R((-0.78, 0, 1.62), (0.78, 0, 1.62), 0.020, GOLD)
	cols = [ROSE, "5f6aa8", "f2d2a0", "6fae8a", LILAC, "a8434a", CREAM]
	for k in range(7):
		x = -0.60 + k * 0.20
		L([(0.02, 0), (0.05, -0.05), (0.09, -0.12), (0.085, -0.45), (0.13, -0.95), (0.12, -0.96), (0.03, -0.2)], cols[k], (x, 0, 1.58), seg=12, scale=(0.55, 1.75, 1))
		T(0.03, 0.005, IRON, (x, 0, 1.60), (90, 0, 90), 10)


# ---- the hat shop -----------------------------------------------------------------------------------------

def stand(h=1.0, kind="beret", col=None, size=1.15, tilt=-6):
	L([(0, 0), (0.15, 0), (0.13, 0.03), (0.025, 0.06), (0.02, h - 0.16), (0.05, h - 0.12), (0.085, h - 0.06), (0.07, h + 0.02), (0, h + 0.05)], OAK, seg=14)
	before = loose()
	hat(kind, col)
	for o in loose():
		if o not in before:
			o.matrix_basis = Matrix.Translation((0, 0, h - 0.02)) @ Matrix.Rotation(math.radians(tilt), 4, "X") @ Matrix.Scale(size, 4) @ o.matrix_basis


def hat_tree(kinds):
	L([(0, 0), (0.30, 0), (0.27, 0.05), (0.05, 0.10), (0.035, 1.95), (0.06, 2.0), (0, 2.03)], WALNUT, seg=16)
	for k, (kind, col) in enumerate(kinds):
		a = k * 2.2 + 0.5
		z = 0.80 + k * 0.29
		x, y = math.cos(a) * 0.36, math.sin(a) * 0.36
		R((0, 0, z - 0.08), (x, y, z), 0.016, WALNUT)
		S(0.055, OAK, (x, y, z), seg=10)
		before = loose()
		hat(kind, col)
		for o in loose():
			if o not in before:
				o.matrix_basis = Matrix.Translation((x, y, z - 0.03)) @ Matrix.Rotation(a + math.pi / 2, 4, "Z") @ Matrix.Scale(0.95, 4) @ o.matrix_basis


def hat_boxes():
	for (x, y, z, r, h, c, t) in ((0, 0, 0, 0.26, 0.24, PINK, ROSE), (0.02, 0.01, 0.25, 0.22, 0.20, "a9d6cf", TEAL), (-0.01, 0, 0.46, 0.17, 0.16, HONEY, CLAY), (0.50, 0.05, 0, 0.22, 0.22, LILAC, PLUM), (0.49, 0.04, 0.23, 0.17, 0.15, CREAM, ROSE)):
		C(r, r, h * 0.78, c, (x, y, z), seg=24)
		C(r * 1.05, r * 1.05, h * 0.24, t, (x, y, z + h * 0.74), seg=24)
		B((r * 2.02, 0.03, h * 0.80), t, (x, y, z + h * 0.40), bev=0)
		for s in (-1, 1):
			S(0.045, t, (x + s * 0.045, y, z + h + 0.015), (1.2, 0.7, 0.6), 8)


def hat_wall():
	kinds = [("beret", ROSE), ("straw_hat", None), ("top_hat", PLUM), ("witch", "6a4a86"), ("bonnet", None), ("flower_crown", None), ("beret", "5f8fc0"), ("witch", "3d6b6b"), ("top_hat", RED), ("straw_hat", None), ("beret", HONEY), ("witch", "a8434a")]
	B((3.4, 0.04, 2.3), "f3d3de", (0, -0.02, 1.25), bev=0.02)
	for r in range(3):
		z = 0.72 + r * 0.66
		B((3.3, 0.36, 0.045), OAK, (0, -0.20, z), bev=0.012)
		B((3.3, 0.03, 0.05), GOLD, (0, -0.385, z - 0.005), bev=0.008)
		for k in range(4):
			before = loose()
			stand(0.20 if r < 2 else 0.14, *kinds[(r * 4 + k) % 12], size=0.98)
			for o in loose():
				if o not in before:
					o.matrix_basis = Matrix.Translation((-1.22 + k * 0.81, -0.20, z + 0.02)) @ o.matrix_basis
	for x in (-1.70, 1.70):
		B((0.08, 0.40, 2.45), OAK, (x, -0.20, 1.225), bev=0.015)
	B((3.6, 0.46, 0.08), OAK, (0, -0.22, 2.48), bev=0.025)
	B((3.32, 0.36, 0.56), CREAM, (0, -0.19, 0.38), bev=0.015)
	for k in range(5):
		B((0.58, 0.02, 0.42), PINK, (-1.32 + k * 0.66, -0.375, 0.38), bev=0.01)
		S(0.02, GOLD, (-1.32 + k * 0.66, -0.40, 0.48), seg=8)


def feathers():
	L([(0, 0), (0.06, 0), (0.08, 0.12), (0.05, 0.20), (0.06, 0.22), (0, 0.22)], TEAL, seg=14)
	for k in range(7):
		a = k * 0.9
		x, y = math.cos(a) * 0.13, math.sin(a) * 0.10
		R((0, 0, 0.2), (x, y, 0.55), 0.004, CREAM, 5)
		S(0.045, (ROSE, SKY, HONEY, LILAC, CREAM)[k % 5], (x * 0.9, y * 0.9, 0.48), (0.6, 0.35, 2.2), 8)


def hats():
	wall("back", 1.60, hat_wall)
	put(counter, 2.9, "f7e2ea", ROSE, OAK, x=1.75, y=1.15)
	put(till, x=2.85, y=1.2, z=0.96, solid=False)
	put(feathers, x=0.65, y=1.2, z=0.96)
	put(stand, 0.26, "witch", "9a7fe0", 1.0, x=1.25, y=1.15, z=0.96)
	put(lambda: [T(0.06, 0.022, c, (k * 0.17, 0, 0.02)) for k, c in enumerate((ROSE, TEAL, HONEY))], x=1.75, y=1.0, z=0.96)
	put(hat_tree, [("straw_hat", None), ("beret", "5f8fc0"), ("witch", "3d3f6b"), ("bonnet", None)], x=0.55, y=-1.55)
	put(hat_tree, [("beret", ROSE), ("top_hat", None), ("straw_hat", None), ("witch", "a8434a")], x=3.20, y=-0.70)
	put(home("table", tint={"Wood": "f3d3de"}), x=2.0, y=-3.05, size=0.95)
	for k, (kind, col) in enumerate((("flower_crown", None), ("witch", "6a4a86"), ("top_hat", PLUM))):
		put(stand, 0.24 + 0.14 * (k == 1), kind, col, 1.0, x=1.50 + k * 0.50, y=-3.05, z=0.74)
	put(hat_boxes, x=3.35, y=-3.35, yaw=-90)
	wall("left", 2.0, tall_mirror, 0.8, 1.95)
	put(hat_boxes, x=-3.45, y=0.35, yaw=90)
	put(home("stool", tint={"Lilac": ROSE}), x=-3.45, y=3.3)
	put(home("armchair", tint={"Sky": "e58fb0", "Pink": "e58fb0"}), x=1.95, y=-1.35, yaw=20)
	put(round_rug, 1.25, "f3c6d6", PLUM, HONEY, x=1.9, y=-1.45)
	wall("right", 2.0, lambda: [frame(0.55, 0.7, "f7e2ea"), silhouette()], z=1.7)
	put(home("chandelier"), x=1.8, y=-1.3, z=CEIL, size=0.9)
	for x in (0.8, 2.7):
		put(pendant, ROSE, 0.60, x=x, y=1.15, z=CEIL)
	light(1.8, 0.4, 2.0, "ffe0c8", 6.5, 1.1)
	light(1.8, -2.0, 1.9, "ffe0c8", 5.0, 0.9, True)


def silhouette():
	S(0.10, PLUM, (0, -0.05, 0.02), (0.9, 0.12, 1.1), 14)
	prism([(-0.16, -0.27), (0.16, -0.27), (0.05, -0.10), (-0.05, -0.10)], 0.01, PLUM, (0, -0.045, 0))
	prism([(-0.19, 0.09), (0.19, 0.09), (0.09, 0.12), (0.02, 0.27), (-0.09, 0.12)], 0.014, NAVY, (0, -0.05, 0))


# ---- the apothecary -------------------------------------------------------------------------------------------

def drawer_wall(w=3.4):
	B((w, 0.40, 1.15), "6b4a3a", (0, -0.20, 0.575), bev=0.02)
	cols = 9
	for r in range(5):
		for k in range(cols):
			x, z = (k + 0.5) * (w - 0.1) / cols - (w - 0.1) / 2, 0.17 + r * 0.205
			B(((w - 0.1) / cols - 0.03, 0.025, 0.175), (OAK, "c49262", "ad7a4a")[(r + k) % 3], (x, -0.405, z), bev=0.01)
			B((0.12, 0.006, 0.045), CREAM, (x, -0.420, z + 0.035), bev=0)
			S(0.015, GOLD, (x, -0.43, z - 0.04), seg=8)
	B((w + 0.08, 0.48, 0.06), WALNUT, (0, -0.22, 1.17), bev=0.02)
	B((w, 0.03, 1.32), "4f5a4a", (0, -0.015, 1.86), bev=0)
	for z, fill in ((1.20, spread(crock, 0.21, r=0.075, h=0.22)), (1.58, spread(jar, 0.16)), (1.92, spread(flask, 0.165)), (2.22, spread(jar, 0.18, h=0.2))):
		if z > 1.3:
			B((w, 0.26, 0.035), OAK, (0, -0.14, z), bev=0.008)
		fill(0, -w / 2 + 0.05, w / 2 - 0.05, -0.15, z + 0.02, 0.3)
	for x in (-w / 2, 0, w / 2):
		B((0.06, 0.28, 1.34), OAK, (x, -0.14, 1.86), bev=0.012)
	B((w + 0.12, 0.36, 0.07), OAK, (0, -0.16, 2.54), bev=0.025)


def scales():
	L([(0, 0), (0.12, 0), (0.10, 0.03), (0.02, 0.05), (0.014, 0.36), (0, 0.37)], GOLD, seg=14)
	R((-0.20, 0, 0.35), (0.20, 0, 0.33), 0.010, GOLD)
	S(0.022, GOLD, (0, 0, 0.38), seg=8)
	for x, z in ((-0.20, 0.35), (0.20, 0.33)):
		for a in range(3):
			R((x, 0, z), (x + math.cos(a * 2.1) * 0.075, math.sin(a * 2.1) * 0.075, z - 0.19), 0.003, GOLD, 5)
		L([(0, 0), (0.05, 0.005), (0.08, 0.03), (0.074, 0.03), (0, 0.012)], GOLD, (x, 0, z - 0.215), seg=14)
	S(0.03, LEAF, (-0.20, 0, 0.165), (1.2, 1, 0.7), 8)


def mortar():
	L([(0, 0), (0.06, 0), (0.05, 0.03), (0.09, 0.13), (0.078, 0.13), (0.05, 0.05), (0, 0.045)], STONE, seg=16)
	R((0.0, 0, 0.06), (0.09, -0.03, 0.24), 0.016, "8f88a6", 8, 0.024)
	C(0.07, 0.07, 0.006, LEAF2, (0, 0, 0.095), seg=14)


def herbs(col=LEAF, bloom=None, n=9, drop=0.55):
	R((0, 0, 0), (0, 0, -0.18), 0.006, PINE)
	T(0.028, 0.012, RED, (0, 0, -0.20), seg=10)
	for k in range(n):
		a = k * 2.4
		r = 0.03 + 0.07 * (k / n)
		q = (math.cos(a) * r, math.sin(a) * r, -drop + 0.05 * (k % 3))
		R((0, 0, -0.17), q, 0.006, MOSS, 5)
		S(0.040, bloom if bloom and k % 2 else col, q, (0.8, 0.8, 1.5), 8)


def cauldron(brew=MINT):
	L([(0, 0.12), (0.22, 0.14), (0.38, 0.30), (0.42, 0.50), (0.36, 0.70), (0.40, 0.76), (0.34, 0.76), (0.31, 0.68), (0, 0.66)], IRON, seg=24)
	C(0.32, 0.32, 0.02, brew, (0, 0, 0.67), seg=22)
	for k in range(5):
		S(0.035 + 0.015 * (k % 2), brew, (math.cos(k * 1.3) * 0.17, math.sin(k * 1.3) * 0.17, 0.70), seg=8)
	for k in range(3):
		a = k * TAU / 3
		R((math.cos(a) * 0.25, math.sin(a) * 0.25, 0.20), (math.cos(a) * 0.33, math.sin(a) * 0.33, 0), 0.035, IRON)
	for k in range(6):
		a = k * TAU / 6
		R((math.cos(a) * 0.05, math.sin(a) * 0.05, 0.05), (math.cos(a) * 0.30, math.sin(a) * 0.30, 0.04), 0.035, "6b4a3a")
	S(0.13, FIRE, (0, 0, 0.09), (1.2, 1.2, 0.5), 10)
	R((0.05, 0.1, 0.62), (0.34, 0.20, 1.10), 0.018, OAK)


def terrarium():
	home("table")()
	B((1.36, 0.70, 0.10), "6b4a3a", (0, 0, 0.83), bev=0.015)
	for x, y, k in ((-0.45, 0.10, 0), (-0.12, -0.12, 1), (0.22, 0.12, 2), (0.50, -0.10, 0), (0.05, 0.20, 1), (-0.50, -0.20, 2)):
		if k == 0:
			C(0.018, 0.024, 0.14, CREAM, (x, y, 0.87), seg=8)
			L([(0.10, 0), (0.09, 0.05), (0.05, 0.09), (0, 0.10)], "9fd8ff*", (x, y, 0.98), seg=14)
		elif k == 1:
			for j in range(6):
				a = j * 1.05
				R((x, y, 0.87), (x + math.cos(a) * 0.10, y + math.sin(a) * 0.10, 1.06), 0.012, LEAF, 6, 0.002)
		else:
			R((x, y, 0.87), (x, y, 1.08), 0.008, MOSS)
			for j in range(5):
				S(0.030, "ffb7dd", (x + math.cos(j * 1.26) * 0.035, y + math.sin(j * 1.26) * 0.035, 1.10), (1, 1, 0.6), 8)
			S(0.018, HONEY + "*", (x, y, 1.115), seg=8)
	for x in (-0.68, 0.68):
		for y in (-0.35, 0.35):
			B((0.03, 0.03, 0.46), COPPER, (x, y, 1.06), bev=0.006)
	for y in (-0.35, 0.35):
		B((1.36, 0.03, 0.03), COPPER, (0, y, 1.29), bev=0.006)
		B((1.34, 0.008, 0.42), GLASS, (0, y, 1.07), bev=0)
	for x in (-0.68, 0.68):
		B((0.03, 0.70, 0.03), COPPER, (x, 0, 1.29), bev=0.006)
		B((0.008, 0.68, 0.42), GLASS, (x, 0, 1.07), bev=0)


def apothecary():
	wall("back", 1.55, drawer_wall)
	put(counter, 3.4, "5a6a58", "8fae7a", WALNUT, x=1.50, y=1.15)
	put(scales, x=0.55, y=1.15, z=0.96, size=1.1)
	put(mortar, x=1.10, y=1.05, z=0.96, size=1.15)
	put(lambda: [flask(k * 0.16, 0.05 * (k % 2), 0) for k in range(5)], x=1.55, y=1.10, z=0.96)
	put(till, x=2.75, y=1.2, z=0.96, solid=False)
	wall("left", 2.0, case, 1.9, 2.35, 0.36, 5, mixed(spread(crock, 0.21), spread(flask, 0.17), spread(jar, 0.16), full_books, spread(flask, 0.18)), WALNUT, "4f5a4a")
	put(terrarium, x=1.35, y=-1.75)
	put(cauldron, x=3.20, y=-0.75, size=0.95)
	put(home("armchair", tint={"Sky": "8fae7a", "Pink": "c9dcae"}), x=3.15, y=-3.10, yaw=-35)
	put(home("floor_lamp"), x=2.20, y=-3.55)
	put(home("plant"), x=0.45, y=-3.55, size=1.5)
	put(lambda: pot(0, 0, 0, "8f88a6", 2.4, LILAC), x=-3.5, y=-3.5)
	put(lambda: sacks(["Herbs"], "b9b48a"), x=-3.8, y=0.35, yaw=90)
	wall("right", 2.05, plant_chart, z=1.75)
	put(rug, 2.4, 1.5, "a9c29a", "4f5a4a", CREAM, x=1.35, y=-1.75)
	for k, (x, y) in enumerate(((-0.3, 0.55), (0.3, 0.50), (0.9, 0.55), (1.6, 0.5), (2.2, 0.55), (2.9, 0.5), (0.0, -1.0), (2.6, -1.9), (-0.6, -2.9))):
		put(herbs, (LEAF, MOSS, LEAF2)[k % 3], (LILAC, None, HONEY, ROSE)[k % 4], 9, 0.50 + 0.08 * (k % 2), x=x, y=y, z=CEIL - 0.14)
	put(lantern, COPPER, 0.42, "c8ffb0*", x=1.35, y=-1.75, z=CEIL)
	put(lantern, COPPER, 0.42, x=0.7, y=1.35, z=CEIL)
	put(lantern, COPPER, 0.42, x=2.4, y=1.35, z=CEIL)
	light(1.5, 0.7, 1.9, "ffdca8", 6.0, 1.0)
	light(3.0, -0.8, 1.2, "8dffb0", 3.5, 0.9, True)
	light(1.3, -1.9, 1.8, "d8ffc0", 5.0, 0.7)


def plant_chart():
	B((0.72, 0.02, 0.95), "f3e6c8", (0, -0.015, 0), bev=0.004)
	for z in (-0.48, 0.48):
		R((-0.40, -0.02, z), (0.40, -0.02, z), 0.020, WALNUT)
	R((0, -0.03, -0.30), (0, -0.03, 0.20), 0.010, MOSS)
	for k in range(6):
		s = 1 if k % 2 else -1
		S(0.07, LEAF, (s * 0.10, -0.028, -0.18 + k * 0.06), (1.2, 0.1, 0.5), 8)
	for k in range(6):
		S(0.045, LILAC, (math.cos(k * 1.05) * 0.065, -0.032, 0.27 + math.sin(k * 1.05) * 0.065), (1, 0.15, 1), 8)
	S(0.03, HONEY, (0, -0.038, 0.27), (1, 0.2, 1), 8)


# ---- the inn -----------------------------------------------------------------------------------------------------

def key_rack():
	B((1.3, 0.05, 0.62), OAK, (0, -0.025, 0), bev=0.02)
	prism([(-0.70, 0.31), (0.70, 0.31), (0, 0.50)], 0.06, WALNUT, (0, 0, 0))
	for r in range(2):
		for k in range(5):
			x, z = -0.50 + k * 0.25, 0.17 - r * 0.28
			S(0.015, GOLD, (x, -0.06, z), seg=8)
			if (r, k) != (1, 3):
				T(0.026, 0.007, GOLD, (x, -0.07, z - 0.035), (90, 0, 0), 10)
				R((x, -0.07, z - 0.06), (x, -0.07, z - 0.14), 0.006, GOLD, 6)
				B((0.030, 0.006, 0.014), GOLD, (x + 0.014, -0.07, z - 0.13), bev=0)
			B((0.05, 0.006, 0.03), CREAM, (x, -0.053, z + 0.055), bev=0)


def hearth(w=2.1):
	for s in (-1, 1):
		for r in range(5):
			B((0.40, 0.55, 0.245), (STONE, "a9a2c0", "c9c4d8")[(r + s) % 3], (s * (w / 2 - 0.20), -0.275, 0.125 + r * 0.25), bev=0.03)
	B((w - 0.7, 0.08, 1.2), "3a3038", (0, -0.04, 0.6), bev=0)
	B((w + 0.10, 0.80, 0.09), "8f88a6", (0, -0.40, 0.045), bev=0.02)
	B((w + 0.24, 0.66, 0.13), WALNUT, (0, -0.33, 1.32), bev=0.03, seg=2)
	for k in range(9):
		y = 1.42 + 0.15 * k
		wd = (w - 0.2) * (1 - 0.045 * k)
		B((wd, 0.42, 0.146), (STONE, "b1abc6")[k % 2], (0, -0.21, y + 0.03), bev=0.025)
	for k, (x, y, r) in enumerate(((-0.28, -0.32, 20), (0.22, -0.34, -14), (0.0, -0.28, 4))):
		a = math.radians(r)
		R((x - 0.30 * math.cos(a), y - 0.1, 0.17 + 0.10 * (k == 2)), (x + 0.30 * math.cos(a), y + 0.1, 0.17 + 0.10 * (k == 2) + 0.05), 0.065, ("6b4a3a", "5a3a2c")[k % 2], 9)
	for x, h, c in ((-0.22, 0.34, FIRE), (0.0, 0.48, "ff8a3c*"), (0.20, 0.36, FIRE), (0.08, 0.28, "ffe08a*"), (-0.10, 0.30, "ffe08a*")):
		L([(0, 0), (0.09, 0.06), (0.07, h * 0.5), (0, h)], c, (x, -0.34 - 0.03 * (h < 0.32), 0.24), seg=8, smooth=False)
	for x in (-0.75, 0.75):
		candle(x, -0.42, 1.385, 0.16)
	home_clock(0, -0.42, 1.385)


def home_clock(x, y, z):
	B((0.30, 0.16, 0.34), WALNUT, (x, y, z + 0.17), bev=0.04, seg=2)
	C(0.105, 0.105, 0.02, CREAM, (x, y - 0.075, z + 0.19), (90, 0, 0), 18)
	T(0.105, 0.010, GOLD, (x, y - 0.09, z + 0.19), (90, 0, 0), 18)
	R((x, y - 0.10, z + 0.19), (x, y - 0.10, z + 0.27), 0.004, NAVY, 5)
	R((x, y - 0.10, z + 0.19), (x + 0.05, y - 0.10, z + 0.17), 0.005, NAVY, 5)


def long_table(w=2.4):
	B((w, 0.86, 0.08), OAK, (0, 0, 0.74), bev=0.025, seg=2)
	for x in (-w / 2 + 0.3, w / 2 - 0.3):
		B((0.10, 0.62, 0.66), WALNUT, (x, 0, 0.35), bev=0.02)
		B((0.16, 0.76, 0.08), WALNUT, (x, 0, 0.04), bev=0.02)
	B((w - 0.6, 0.07, 0.09), WALNUT, (0, 0, 0.30), bev=0.015)
	B((w * 0.98, 0.30, 0.008), RED, (0, 0, 0.783), bev=0)
	for x in (-w * 0.32, 0.0, w * 0.32):
		for y in (-0.27, 0.27):
			plate(x, y, 0.782, 0.12, "e6d3bd")
			mug(x + 0.19, y, 0.782)
			S(0.05, (BREAD, CLAY, LEAF2)[int(x * 3) % 3], (x, y, 0.805), (1.1, 1, 0.5), 8)
	candle(-0.28, 0, 0.785, 0.15)
	candle(0.28, 0, 0.785, 0.12)
	L([(0, 0), (0.12, 0), (0.18, 0.10), (0.16, 0.16), (0.14, 0.16), (0.14, 0.13), (0, 0.13)], COPPER, (0, 0, 0.785), seg=18)
	C(0.14, 0.14, 0.01, "d98a4a", (0, 0, 0.905), seg=16)


def long_bench(w=2.2):
	B((w, 0.32, 0.06), OAK, (0, 0, 0.43), bev=0.02)
	for x in (-w / 2 + 0.25, w / 2 - 0.25):
		B((0.07, 0.28, 0.40), WALNUT, (x, 0, 0.20), bev=0.015)


def keg_rack():
	for r in range(2):
		for k in range(3 - r):
			x = (k - (2 - r) / 2) * 0.62
			z = 0.36 + r * 0.54
			L([(0, 0), (0.24, 0), (0.29, 0.18), (0.295, 0.34), (0.29, 0.50), (0.24, 0.68), (0, 0.68)], OAK, (x, -0.02, z), (90, 0, 0), 18)
			for y in (0.12, 0.56):
				T(0.275, 0.016, IRON, (x, -0.02 - y, z), (90, 0, 0), 18)
			R((x, -0.70, z - 0.12), (x, -0.80, z - 0.12), 0.018, GOLD)
			R((x, -0.77, z - 0.08), (x, -0.77, z - 0.18), 0.012, GOLD)
	B((1.95, 0.10, 0.12), WALNUT, (0, -0.14, 0.06), bev=0.02)
	B((1.95, 0.10, 0.12), WALNUT, (0, -0.58, 0.06), bev=0.02)


def ledger():
	B((0.44, 0.30, 0.03), WALNUT, (0, 0, 0.02), bev=0.008)
	for s in (-1, 1):
		B((0.20, 0.27, 0.03), LINEN, (s * 0.103, 0, 0.045), (0, s * -4, 0), 0.006)
		for k in range(5):
			B((0.14, 0.006, 0.003), "8f88a6", (s * 0.103, 0.08 - k * 0.04, 0.066), (0, s * -4, 0), 0)
	L([(0, 0), (0.035, 0), (0.03, 0.05), (0, 0.055)], NAVY, (0.32, 0.06, 0), seg=10)
	R((0.32, 0.06, 0.04), (0.40, 0.12, 0.26), 0.012, CREAM, 6, 0.002)


def inn():
	# Moira's room takes the back third (story_props.gd): its wall is at y = 1.9, its door at x = 0.
	put(counter, 2.6, "b9805a", "d9a878", WALNUT, x=2.40, y=0.45)
	put(ledger, x=1.75, y=0.40, z=0.96)
	put(bell, x=2.35, y=0.30, z=0.96)
	put(lambda: vase(0, 0), x=3.35, y=0.45, z=0.96, size=1.5)
	put(key_rack, x=1.75, y=1.90, z=1.62)
	put(ledge, 1.3, spread(mug, 0.15), x=3.10, y=1.90, z=1.35)
	put(ledge, 1.3, spread(crock, 0.21), x=3.10, y=1.90, z=1.85)
	put(coat_hooks, x=-2.75, y=1.90, z=1.65)
	put(boots, x=-2.95, y=1.90)
	wall("right", -2.0, hearth)
	put(home("sofa", tint={"Lilac": "b0607a", "Pink": "f2c6b0"}), x=0.75, y=-1.95, yaw=90)
	put(home("armchair", tint={"Sky": "5f7a9a", "Pink": "d9c6a0"}), x=2.10, y=-0.75, yaw=0)
	put(home("coffee_table"), x=1.95, y=-2.0, yaw=90)
	put(lambda: [mug(0.1, 0.1, 0), book(-0.15, 0, 0.0, 0.03, 0.22, 0.17, RED)], x=1.95, y=-2.0, z=0.45)
	put(rug, 2.3, 2.5, "c9707a", "6b3a4a", HONEY, x=1.80, y=-1.90)
	put(long_table, 2.5, x=1.65, y=-4.55)
	put(long_bench, x=1.65, y=-5.22, yaw=180)
	put(long_bench, x=1.65, y=-3.88)
	put(home("plant"), x=3.55, y=-5.5, size=1.5)
	wall("left", -2.0, keg_rack)
	wall("left", 1.15, landscape, 0.9, 0.65, "ffd9a8", "c98b6a", z=1.75)
	wall("front", 0.2, lambda: crystal_moon(0.30), z=1.75)
	put(rug, 1.3, 5.6, "a8434a", "5a2a34", HONEY, x=-1.95, y=-2.2)
	for x, y in ((1.65, -4.55), (1.7, -1.9)):
		put(home("chandelier"), x=x, y=y, z=CEIL)
	for x in (1.6, 3.1):
		put(lantern, GOLD, 0.45, x=x, y=0.50, z=CEIL)
	light(3.0, -2.0, 0.9, "ff9a4d", 6.0, 1.7, True)
	light(1.6, -4.4, 1.9, "ffd08a", 6.0, 1.0, True)
	light(0.8, 0.5, 2.0, "ffd9a0", 5.5, 1.0)


def coat_hooks():
	B((1.5, 0.04, 0.12), OAK, (0, -0.02, 0.25), bev=0.015)
	for k, col in enumerate(("5f7a9a", None, "a8434a", None, MOSS)):
		x = -0.60 + k * 0.30
		R((x, -0.04, 0.25), (x, -0.12, 0.28), 0.012, GOLD)
		if col:
			L([(0.02, 0.0), (0.09, -0.08), (0.12, -0.60), (0.15, -0.80), (0.02, -0.5)], col, (x, -0.13, 0.28), seg=12, scale=(1, 0.55, 1))
	before = loose()
	hat("straw_hat")
	for o in loose():
		if o not in before:
			o.matrix_basis = Matrix.Translation((-0.30, -0.10, 0.22)) @ Matrix.Rotation(math.radians(80), 4, "X") @ Matrix.Scale(0.85, 4) @ o.matrix_basis


def boots():
	B((1.3, 0.34, 0.05), OAK, (0, -0.20, 0.03), bev=0.012)
	for k, c in enumerate(("6b4a3a", "8a5a3c", "4a4458")):
		for s in (-0.07, 0.07):
			x = -0.42 + k * 0.42 + s
			C(0.05, 0.055, 0.24, c, (x, -0.16, 0.055), seg=10)
			S(0.055, c, (x, -0.24, 0.09), (0.9, 1.5, 0.7), 10)


# ---- odds and ends --------------------------------------------------------------------------------------------------

def globe(col="7fb8d6"):
	L([(0, 0), (0.18, 0), (0.15, 0.04), (0.03, 0.08), (0.03, 0.42), (0, 0.42)], WALNUT, seg=14)
	T(0.27, 0.014, GOLD, (0, 0, 0.70), (90, 0, 20), 26)
	S(0.24, col, (0, 0, 0.70), seg=20)
	for x, y, z, s in ((0.10, -0.20, 0.78, 0.09), (-0.12, -0.19, 0.66, 0.08), (0.02, -0.22, 0.58, 0.06), (0.19, 0.05, 0.62, 0.10), (-0.17, 0.12, 0.80, 0.09)):
		q = Vector((x, y, z - 0.70)).normalized() * 0.222
		S(s, LEAF, (q.x, q.y, 0.70 + q.z), (1, 1, 0.8), 8)
	S(0.02, GOLD, (0, 0, 0.955), seg=8)


def warm_box():
	"""Somebody sold her a box marked M. It is locked, it is warm, and it is not for sale."""
	B((0.42, 0.28, 0.20), WALNUT, (0, 0, 0.10), bev=0.02)
	L([(0.14, 0), (0.135, 0.05), (0.08, 0.12), (0, 0.145)], WALNUT, (0, 0, 0.20), seg=16, scale=(1.5, 1, 0.7))
	for x in (-0.13, 0.13):
		B((0.035, 0.295, 0.21), GOLD, (x, 0, 0.105), bev=0.004)
	B((0.42, 0.284, 0.012), "ffb86a*", (0, 0, 0.202), bev=0)
	for a, b in (((-0.035, 0.05), (-0.035, 0.13)), ((-0.035, 0.13), (0, 0.08)), ((0, 0.08), (0.035, 0.13)), ((0.035, 0.13), (0.035, 0.05))):
		R((a[0], -0.146, a[1]), (b[0], -0.146, b[1]), 0.007, GOLD, 6)


def curios(row, x0, x1, y, z, room):
	x = x0 + 0.10
	while x < x1 - 0.06:
		k = rng.randint(0, 9)
		if k == 0:
			S(0.07, rng.choice(JEWELS), (x, y, z + 0.075), seg=14)
			C(0.05, 0.03, 0.02, GOLD, (x, y, z))
		elif k == 1:
			teapot(x, y, z, rng.choice([PINK, "a9d6cf", HONEY]))
			x += 0.07
		elif k == 2:
			candle(x, y, z, 0.14)
		elif k == 3:
			home_clock(x + 0.04, y, z)
			x += 0.12
		elif k == 4:
			crystal(x, y, z, 0.2, rng.choice([MOON, "ffb8e8*", "c9ffb8*"]))
		elif k == 5:
			for j in range(3):
				B((0.17, 0.14, 0.035), rng.choice(JEWELS), (x + 0.02, y, z + 0.02 + j * 0.037), (0, 0, rng.uniform(-12, 12)), 0.005)
			x += 0.06
		elif k == 6:
			crock(x, y, z)
		elif k == 7:
			cat(x, y, z, rng.choice([NAVY, CREAM, CLAY]))
		elif k == 8:
			flask(x, y, z)
		else:
			B((0.15, 0.12, 0.11), rng.choice([OAK, CLAY, TEAL]), (x, y, z + 0.055), bev=0.015)
			B((0.155, 0.125, 0.02), GOLD, (x, y, z + 0.09), bev=0.004)
		x += rng.uniform(0.17, 0.22)


def teapot(x, y, z, col):
	S(0.075, col, (x, y, z + 0.07), (1, 1, 0.85), 14)
	C(0.045, 0.03, 0.02, col, (x, y, z + 0.13), seg=12)
	S(0.014, GOLD, (x, y, z + 0.16), seg=8)
	R((x + 0.06, y, z + 0.06), (x + 0.125, y, z + 0.13), 0.018, col, 8, 0.010)
	T(0.04, 0.009, col, (x - 0.085, y, z + 0.075), (90, 0, 0), 12)


def cat(x, y, z, col):
	L([(0, 0), (0.055, 0), (0.06, 0.05), (0.035, 0.12), (0, 0.13)], col, (x, y, z), seg=12)
	S(0.042, col, (x, y - 0.012, z + 0.155), seg=12)
	for s in (-1, 1):
		L([(0.016, 0), (0, 0.035)], col, (x + s * 0.024, y - 0.010, z + 0.185), seg=5, smooth=False)
		S(0.006, GOLD, (x + s * 0.016, y - 0.052, z + 0.160), seg=6)


def spoon_wall():
	B((1.5, 0.04, 0.85), "4f6a7a", (0, -0.02, 0), bev=0.02)
	for r in range(2):
		for k in range(10):
			x, z = -0.65 + k * 0.145, 0.32 - r * 0.40
			c = (GOLD, "cfd3e0", COPPER, OAK)[(k + r) % 4]
			S(0.032, c, (x, -0.05, z), (0.8, 0.3, 1.25), 10)
			R((x, -0.05, z - 0.03), (x, -0.05, z - 0.24), 0.007, c, 6)


def umbrella_stand():
	L([(0, 0), (0.15, 0), (0.17, 0.45), (0.16, 0.45), (0.14, 0.03), (0, 0.03)], TEAL, seg=16)
	T(0.165, 0.014, GOLD, (0, 0, 0.42), seg=16)
	for k, c in enumerate((ROSE, NAVY, HONEY, LEAF)):
		a = k * 1.6
		q = (math.cos(a) * 0.12, math.sin(a) * 0.12)
		R((q[0] * 0.3, q[1] * 0.3, 0.05), (q[0], q[1], 0.72), 0.05, c, 8, 0.025)
		R((q[0], q[1], 0.70), (q[0] * 1.2, q[1] * 1.2, 0.92), 0.010, OAK)
		T(0.035, 0.010, OAK, (q[0] * 1.2 + 0.035, q[1] * 1.2, 0.92), (90, 0, 0), 10)


def suit():
	"""Half a suit of armour, wearing somebody's scarf."""
	L([(0, 0), (0.24, 0), (0.22, 0.05), (0.05, 0.08), (0.04, 0.85), (0, 0.85)], WALNUT, seg=14)
	L([(0.14, 0.80), (0.16, 0.95), (0.23, 1.20), (0.21, 1.38), (0.08, 1.44), (0, 1.44)], "b9bfd0", seg=18, scale=(1, 0.72, 1))
	for s in (-1, 1):
		S(0.12, "9aa2b8", (s * 0.25, 0, 1.34), (1, 1, 0.8), 12)
		R((s * 0.29, 0, 1.28), (s * 0.33, -0.05, 0.92), 0.05, "b9bfd0")
	L([(0.12, 0), (0.13, 0.12), (0.10, 0.24), (0, 0.29)], "b9bfd0", (0, 0, 1.46), seg=16)
	B((0.19, 0.03, 0.03), NAVY, (0, -0.12, 1.60), bev=0.008)
	S(0.05, RED, (0, 0.02, 1.80), (0.6, 1.3, 1.2), 8)
	T(0.13, 0.045, ROSE, (0, 0, 1.45), seg=16)
	R((0.08, -0.13, 1.42), (0.10, -0.19, 1.05), 0.045, ROSE)


def old_chest():
	B((0.80, 0.50, 0.36), OAK, (0, 0, 0.18), bev=0.025)
	keep(arch(0.80, 0.25, 0.37), PINE, smooth=False)
	for x in (-0.28, 0.0, 0.28):
		B((0.06, 0.52, 0.37), GOLD, (x, 0, 0.185), bev=0.006)
		keep(arch(0.06, 0.262, 0.37), GOLD, (x, 0, 0), smooth=False)
	B((0.13, 0.03, 0.14), GOLD, (0, -0.265, 0.36), bev=0.01)
	S(0.02, NAVY, (0, -0.285, 0.36), seg=8)


def store():
	wall("back", 0.55, case, 2.0, 2.4, 0.42, 5, curios, OAK, "4f6a7a")
	wall("back", 2.80, case, 2.0, 2.4, 0.42, 5, curios, PINE, PLUM)
	put(counter, 3.1, "7fa8b0", HONEY, OAK, x=1.65, y=1.20)
	put(warm_box, x=1.15, y=1.18, z=0.96, solid=False)
	put(till, x=2.55, y=1.24, z=0.96, solid=False)
	put(lambda: [cat(0, 0, 0, NAVY), teapot(0.30, 0, 0, HONEY)], x=1.70, y=1.15, z=0.96, size=1.1)
	wall("left", 2.0, spoon_wall, z=1.80)
	wall("left", 2.0, chest_of_drawers, 1.6, "7fa8b0", HONEY)
	put(lambda: curios(0, -0.75, 0.75, 0, 0, 0.4), x=-3.64, y=2.0, z=0.93, yaw=90)
	put(suit, x=-3.4, y=0.55, yaw=70)
	put(globe, x=0.10, y=-1.15, size=1.15)
	put(umbrella_stand, x=-3.55, y=-3.55)
	put(home("table", tint={"Wood": PINE}), x=1.75, y=-1.55)
	put(lambda: [curios(0, -0.70, 0.70, 0.18, 0, 0.4), curios(1, -0.70, 0.70, -0.18, 0, 0.4)], x=1.75, y=-1.55, z=0.78)
	put(home("crate"), x=3.35, y=-0.45)
	put(home("barrel"), x=3.40, y=-1.20)
	put(lambda: rolled_maps(), x=3.40, y=-1.20, z=0.72)
	put(home("armchair", tint={"Sky": CLAY, "Pink": HONEY}), x=3.10, y=-3.10, yaw=-30)
	put(old_chest, x=0.60, y=-3.35, yaw=175)
	put(rug, 2.6, 1.6, CLAY, NAVY, HONEY, x=1.75, y=-1.55)
	wall("right", 2.0, clock_wall, z=1.75)
	for k, (x, y, c) in enumerate(((0.2, -0.2, TEAL), (1.1, -0.35, ROSE), (2.0, -0.15, HONEY), (2.9, -0.35, PLUM), (0.6, -2.4, LEAF), (2.5, -2.5, CLAY))):
		put(lantern if k % 2 else pendant, c, 0.45 + 0.14 * (k % 3), x=x, y=y, z=CEIL)
	light(1.6, 0.5, 1.9, "ffd9a0", 6.5, 1.1)
	light(1.15, 1.0, 1.25, "ffb060", 2.2, 0.8, True)
	light(1.8, -2.0, 1.9, "ffd9a0", 5.0, 0.8)


def rolled_maps():
	for k in range(6):
		a = k * 1.05
		R((math.cos(a) * 0.08, math.sin(a) * 0.08, 0), (math.cos(a) * 0.17, math.sin(a) * 0.17, 0.42 + 0.06 * (k % 3)), 0.028, ("f3e6c8", "e3cfa0", "d9e3d0")[k % 3])


def clock_wall():
	for k, (x, z, r, c) in enumerate(((-0.45, 0.20, 0.20, OAK), (0.10, 0.35, 0.15, TEAL), (0.52, 0.10, 0.22, WALNUT), (0.02, -0.12, 0.17, ROSE), (-0.50, -0.30, 0.15, GOLD), (0.42, -0.40, 0.14, PLUM))):
		C(r, r, 0.06, c, (x, 0, z), (90, 0, 0), 20)
		C(r * 0.82, r * 0.82, 0.01, CREAM, (x, -0.06, z), (90, 0, 0), 20)
		for h, l in ((k * 1.7 + 0.4, 0.62), (k * 2.9 + 1.1, 0.42)):
			R((x, -0.075, z), (x + math.sin(h) * r * l, -0.075, z + math.cos(h) * r * l), 0.007, NAVY, 5)
		S(0.012, GOLD, (x, -0.08, z), seg=6)


# ---- the bookshop ----------------------------------------------------------------------------------------------------

def ladder(h=2.35, lean=0.55):
	for x in (-0.22, 0.22):
		R((x, -lean, 0), (x, 0, h), 0.024, PINE)
	for k in range(7):
		t = (k + 0.7) / 7.4
		R((-0.22, -lean * (1 - t), h * t), (0.22, -lean * (1 - t), h * t), 0.017, OAK)


def low_shelf(w=1.7):
	for s in (0, 1):
		before = loose()
		case(w, 1.05, 0.28, 3, full_books, OAK, WALNUT, False)
		if s:
			for o in loose():
				if o not in before:
					o.matrix_basis = Matrix.Rotation(math.pi, 4, "Z") @ o.matrix_basis
	B((w + 0.08, 0.64, 0.05), OAK, (0, 0, 1.07), bev=0.018)


def pile(n=6):
	z = 0.0
	for k in range(n):
		h = rng.uniform(0.035, 0.06)
		B((rng.uniform(0.24, 0.31), rng.uniform(0.18, 0.23), h), rng.choice(["a8434a", "3d6b6b", "6a4a86", "c98b3a", "3d3f6b", "8a5a3c"]), (0, 0, z + h / 2), (0, 0, rng.uniform(-18, 18)), 0.006)
		z += h + 0.002


def flying_book(col=PLUM):
	for s in (-1, 1):
		B((0.17, 0.24, 0.014), col, (s * 0.075, 0, 0.03), (0, s * -28, 0), 0.004)
		B((0.155, 0.22, 0.014), LINEN, (s * 0.070, 0, 0.044), (0, s * -28, 0), 0.004)
	for k in range(3):
		S(0.010, HONEY + "*", (math.cos(k * 2.1) * 0.10, math.sin(k * 2.1) * 0.10, -0.06 - 0.05 * k), seg=6)


def books_shop():
	wall("back", 1.50, case, 3.9, 2.55, 0.36, 6, full_books, OAK, WALNUT)
	wall("left", 2.0, case, 2.0, 2.55, 0.36, 6, full_books, OAK, WALNUT)
	put(ladder, x=2.55, y=3.47)
	put(counter, 2.5, "6a4a3e", "8a6a86", WALNUT, x=1.55, y=1.15)
	put(ledger, x=1.15, y=1.10, z=0.96)
	put(pile, 5, x=2.40, y=1.20, z=0.96)
	put(lambda: candle(0, 0, 0, 0.16), x=0.55, y=1.15, z=0.96)
	put(lambda: candle(0, 0, 0, 0.10), x=0.68, y=1.05, z=0.96)
	put(low_shelf, x=1.05, y=-1.05)
	put(pile, 4, x=0.65, y=-1.05, z=1.10)
	put(lambda: pot(0, 0, 0, TEAL, 1.0, None, True), x=1.55, y=-1.05, z=1.10)
	put(globe, "c9b48a", x=3.30, y=0.05, size=1.1)
	put(home("armchair", tint={"Sky": PLUM, "Pink": LILAC}), x=3.00, y=-2.95, yaw=-35)
	put(home("armchair", tint={"Sky": "8a4a5a", "Pink": PINK}), x=1.35, y=-3.10, yaw=35)
	put(home("stool", tint={"Lilac": HONEY}), x=2.15, y=-2.55)
	put(home("floor_lamp"), x=2.20, y=-3.60)
	put(round_rug, 1.35, "8a6aa8", NAVY, HONEY, x=2.15, y=-2.75)
	for x, y, n in ((-3.50, 0.55, 9), (-3.35, 0.15, 5), (-3.60, -0.15, 7), (3.55, -1.25, 8), (3.25, -1.45, 4), (-3.45, -3.55, 6)):
		put(pile, n, x=x, y=y, size=1.15)
	wall("right", 1.7, case, 1.5, 2.55, 0.36, 6, full_books, OAK, WALNUT)
	for k, (x, y, z, r) in enumerate(((0.2, 0.0, 2.05, 20), (1.3, -0.2, 2.30, -30), (2.6, -0.9, 2.05, 60), (0.4, -2.3, 2.15, 10))):
		put(flying_book, (PLUM, TEAL, RED, NAVY)[k], x=x, y=y, z=z, yaw=r, solid=False)
	put(home("chandelier"), x=1.2, y=-1.2, z=CEIL, size=0.9)
	for x in (0.8, 2.4):
		put(lantern, GOLD, 0.42, x=x, y=1.3, z=CEIL)
	light(1.4, 0.4, 2.0, "ffd9a0", 7.0, 1.5, True)
	light(2.2, -2.7, 1.8, "ffd9a0", 5.5, 1.3)
	light(-2.0, 0.5, 2.1, "ffd9a0", 5.0, 0.8)


# ---- the workshop of Fennick Brasswhistle -------------------------------------------------------------------------------

def still():
	"""The copper kettle the lab is named for."""
	for k in range(4):
		a = k * TAU / 4 + 0.78
		R((math.cos(a) * 0.40, math.sin(a) * 0.40, 0.35), (math.cos(a) * 0.48, math.sin(a) * 0.48, 0), 0.04, IRON)
	L([(0, 0.30), (0.40, 0.32), (0.56, 0.50), (0.60, 0.80), (0.52, 1.10), (0.30, 1.34), (0.16, 1.44), (0.13, 1.66), (0, 1.68)], COPPER, seg=30)
	for z, r in ((0.52, 0.575), (1.08, 0.54), (1.44, 0.17)):
		T(r, 0.022, GOLD, (0, 0, z), seg=30)
	for k in range(12):
		a = k * TAU / 12
		S(0.016, GOLD, (math.cos(a) * 0.60, math.sin(a) * 0.60, 0.80), seg=6)
	C(0.13, 0.13, 0.04, CREAM, (-0.10, -0.55, 0.86), (84, 0, -10), 18)
	T(0.13, 0.018, GOLD, (-0.10, -0.59, 0.865), (84, 0, -10), 18)
	R((-0.10, -0.605, 0.865), (-0.03, -0.60, 0.94), 0.008, RED)
	C(0.10, 0.10, 0.05, "ff8a3c*", (0.22, -0.50, 0.56), (80, 0, 22), 14)
	T(0.10, 0.018, IRON, (0.24, -0.54, 0.565), (80, 0, 22), 14)
	pts = [(0, 0, 1.62), (0, 0, 1.92), (-0.30, 0, 2.08), (-0.75, 0, 2.02), (-0.92, 0, 1.75), (-0.92, 0, 1.15)]
	for a, b in zip(pts, pts[1:]):
		R(a, b, 0.05, COPPER, 12)
		S(0.056, COPPER, b, seg=12)
	L([(0, 0), (0.17, 0), (0.19, 0.10), (0.19, 0.50), (0.06, 0.62), (0, 0.62)], GLASS, (-0.92, 0, 0.55), seg=18)
	C(0.165, 0.165, 0.30, "8fe8ff*", (-0.92, 0, 0.57), seg=16)
	C(0.24, 0.22, 0.55, WALNUT, (-0.92, 0, 0), seg=16)


def pegboard():
	B((2.0, 0.04, 1.15), "c9a27a", (0, -0.02, 0), bev=0.015)
	for r in range(6):
		for k in range(12):
			C(0.010, 0.010, 0.004, WALNUT, (-0.90 + k * 0.164, -0.038, 0.46 - r * 0.18), (90, 0, 0), 6)
	R((-0.80, -0.06, 0.35), (-0.80, -0.06, -0.05), 0.020, OAK)
	B((0.24, 0.07, 0.09), IRON, (-0.80, -0.07, 0.38), bev=0.02)
	R((-0.45, -0.06, 0.38), (-0.45, -0.06, -0.10), 0.018, "9aa2b8")
	T(0.055, 0.018, "9aa2b8", (-0.45, -0.06, 0.43), (90, 0, 0), 12)
	T(0.045, 0.016, "9aa2b8", (-0.45, -0.06, -0.14), (90, 0, 0), 12)
	prism([(-0.22, 0.30), (0.20, 0.40), (0.20, 0.24), (-0.22, 0.26)], 0.012, "cfd3e0", (0, -0.05, 0))
	B((0.14, 0.03, 0.18), OAK, (0.26, -0.055, 0.32), bev=0.02)
	for k, (x, z, r, c) in enumerate(((0.62, 0.30, 0.17, GOLD), (0.80, 0.05, 0.11, COPPER), (0.52, -0.06, 0.12, "9aa2b8"), (0.72, -0.25, 0.14, COPPER))):
		gear(x, -0.05, z, r, c, teeth=8 + k * 2, thick=0.03)
	for k in range(5):
		R((-0.20 + k * 0.10, -0.06, 0.05), (-0.20 + k * 0.10, -0.06, -0.12 - 0.03 * k), 0.009, "cfd3e0")
		R((-0.20 + k * 0.10, -0.06, 0.12), (-0.20 + k * 0.10, -0.06, 0.04), 0.018, (RED, HONEY, TEAL)[k % 3])
	for k in range(3):
		T(0.07, 0.014, (COPPER, RED, TEAL)[k], (-0.72 + k * 0.22, -0.06, -0.38), (90, 0, 0), 14)


def blueprint(w=0.9, h=0.65):
	B((w, 0.015, h), "4a6fa8", (0, -0.01, 0), bev=0.002)
	line = "dcecff"
	for a, b in (((-0.30, -0.12), (0.30, -0.12)), ((-0.30, -0.12), (-0.18, 0.10)), ((0.30, -0.12), (0.18, 0.10)), ((-0.18, 0.10), (0.18, 0.10)), ((0, 0.10), (0, 0.24)), ((-0.36, -0.24), (0.10, -0.24))):
		R((a[0], -0.02, a[1]), (b[0], -0.02, b[1]), 0.005, line, 5)
	for x in (-0.18, 0.18):
		T(0.06, 0.005, line, (x, -0.02, -0.14), (90, 0, 0), 14)
	for x in (-w / 2 + 0.03, w / 2 - 0.03):
		S(0.014, RED, (x, -0.022, h / 2 - 0.03), seg=6)


def coil():
	L([(0, 0), (0.30, 0), (0.28, 0.10), (0.18, 0.16), (0.16, 0.30), (0, 0.30)], WALNUT, seg=20)
	C(0.09, 0.07, 1.10, IRON, (0, 0, 0.28), seg=14)
	for k in range(9):
		T(0.115 - 0.003 * k, 0.016, COPPER, (0, 0, 0.40 + k * 0.10), seg=18)
	T(0.20, 0.030, GOLD, (0, 0, 1.40), seg=22)
	crystal(0, 0, 1.42, 0.36, "b8f0ff*")
	for k in range(3):
		a = k * 2.1
		R((0, 0, 1.40), (math.cos(a) * 0.20, math.sin(a) * 0.20, 1.40), 0.012, GOLD)


def broom_engine():
	"""It did not explode. It arrived early in several directions."""
	for x in (-0.55, 0.55):
		for y in (-0.20, 0.20):
			R((x, y, 0), (x, 0, 0.72), 0.026, OAK)
	R((-0.95, 0, 0.80), (0.70, 0, 0.80), 0.030, OAK, 10)
	for k in range(12):
		a = k * TAU / 12
		R((0.66, 0, 0.80), (1.08, math.cos(a) * 0.15, 0.80 + math.sin(a) * 0.15), 0.022, "d6a14a", 6, 0.010)
	T(0.065, 0.020, RED, (0.72, 0, 0.80), (0, 90, 0), 12)
	L([(0, 0), (0.13, 0), (0.15, 0.08), (0.15, 0.34), (0.10, 0.42), (0, 0.42)], COPPER, (0.28, 0, 0.98), (0, -90, 0), 18)
	for x in (0.18, -0.02):
		T(0.152, 0.014, GOLD, (x, 0, 0.98), (0, 90, 0), 18)
	for y in (-0.07, 0.07):
		R((0.20, y, 1.10), (0.34, y, 1.32), 0.022, IRON, 8, 0.030)
	gear(-0.24, -0.06, 0.97, 0.13, GOLD, teeth=10)
	gear(-0.42, -0.06, 0.88, 0.09, "9aa2b8", teeth=8)
	S(0.05, "ff8a3c*", (0.30, -0.13, 0.98), seg=10)
	B((0.36, 0.20, 0.05), RED, (-0.32, 0, 0.845), bev=0.02, seg=2)


def workbench(w=3.2):
	B((w, 0.78, 0.09), OAK, (0, 0, 0.90), bev=0.02)
	for x in (-w / 2 + 0.14, w / 2 - 0.14):
		for y in (-0.28, 0.28):
			B((0.12, 0.12, 0.86), WALNUT, (x, y, 0.43), bev=0.015)
	B((w - 0.2, 0.60, 0.05), WALNUT, (0, 0, 0.30), bev=0.01)
	B((w - 0.24, 0.03, 0.22), "7a8a9a", (0, -0.33, 0.74), bev=0.01)
	for k in range(4):
		B((0.60, 0.02, 0.16), "9ab0bf", (-1.05 + k * 0.70, -0.35, 0.74), bev=0.008)
		R((-1.13 + k * 0.70, -0.38, 0.74), (-0.97 + k * 0.70, -0.38, 0.74), 0.010, GOLD)
	for k in range(5):
		B((0.42, 0.42, 0.24), (OAK, CLAY, TEAL, PINE, "7a8a9a")[k], (-1.20 + k * 0.58, 0, 0.45), bev=0.015)
		gear(-1.20 + k * 0.58, -0.05, 0.60, 0.10, (GOLD, COPPER, "9aa2b8")[k % 3], teeth=8)


def clockbird():
	S(0.09, COPPER, (0, 0, 0.16), (1.35, 0.9, 1), 14)
	S(0.058, GOLD, (-0.12, 0, 0.26), seg=12)
	R((-0.17, 0, 0.26), (-0.23, 0, 0.25), 0.014, IRON, 6, 0.002)
	S(0.012, "8fe8ff*", (-0.15, -0.045, 0.275), seg=8)
	for s in (-1, 1):
		B((0.17, 0.012, 0.09), GOLD, (0.03, s * 0.085, 0.19), (0, 18, 0), 0.02)
		R((0, s * 0.03, 0.09), (0, s * 0.03, 0), 0.006, IRON)
	for k in (-1, 0, 1):
		B((0.13, 0.04, 0.008), COPPER, (0.17, k * 0.030, 0.19), (0, -20, k * 12), 0.004)
	T(0.03, 0.009, GOLD, (0.02, 0, 0.28), (90, 0, 0), 10)


def lab():
	wall("back", 0.55, pegboard, z=1.72)
	wall("back", 0.55, chest_of_drawers, 2.0, "7a8a9a", "b9c8d0")
	put(still, x=2.95, y=3.08)
	put(workbench, 3.1, x=1.60, y=1.10)
	put(clockbird, x=0.55, y=1.05, z=0.95, size=1.2)
	put(lambda: [gear(0, 0, 0.14, 0.13, GOLD, teeth=12), gear(0.22, 0.02, 0.10, 0.10, COPPER, teeth=9), gear(0.10, 0, 0.02, 0.09, "9aa2b8", "z", 8, 0.02)], x=1.05, y=1.20, z=0.95)
	put(lambda: [B((0.50, 0.36, 0.008), "4a6fa8", (0, 0, 0.004), (0, 0, 6), 0), candle(0.36, 0.12, 0, 0.09), flask(-0.36, 0.1, 0, "8fe8ff*")], x=1.95, y=1.05, z=0.95)
	put(lens, x=2.75, y=1.10, z=0.95)
	wall("left", 2.0, case, 1.9, 2.2, 0.40, 4, mixed(lambda *a: gears_row(*a), curios, spread(flask, 0.17), lambda *a: gears_row(*a)), WALNUT, "4a5a66")
	put(broom_engine, x=1.55, y=-1.65, yaw=12)
	put(coil, x=3.30, y=-0.45)
	put(home("barrel"), x=-3.5, y=0.45)
	put(rolled_maps, x=-3.5, y=0.45, z=0.72)
	put(home("crate"), x=-3.45, y=-3.45, yaw=10)
	put(home("table"), x=3.35, y=-3.05, yaw=-90, size=0.9)
	put(lambda: [flask(0, k * 0.17 - 0.3, 0) for k in range(4)] + [crystal(0.1, 0.45, 0, 0.22)], x=3.35, y=-3.05, z=0.71)
	put(home("stool", tint={"Lilac": CLAY}), x=2.45, y=-3.0)
	put(rug, 2.7, 1.5, "7a8a9a", COPPER, HONEY, x=1.55, y=-1.65)
	wall("right", 1.55, blueprint, z=1.85)
	wall("front", 0.25, blueprint, 0.8, 0.6, z=1.70)
	# pipes along the ceiling to the still
	put(lambda: [R((-2.6, 0, 0), (2.9, 0, 0), 0.055, COPPER, 12), R((-2.6, 0.18, 0), (2.4, 0.18, 0), 0.035, "9aa2b8", 10)] + [T(0.062, 0.016, GOLD, (x, 0, 0), (0, 90, 0), 14) for x in (-2, -0.7, 0.6, 1.9)], x=0.9, y=2.55, z=CEIL - 0.22)
	put(lambda: [R((0, -5.6, 0), (0, 0.9, 0), 0.045, COPPER, 12)] + [T(0.055, 0.014, GOLD, (0, y, 0), (90, 0, 0), 14) for y in (-4.6, -3, -1.4, 0)], x=3.72, y=2.0, z=CEIL - 0.25)
	for x, y in ((0.7, 1.05), (2.4, 1.05), (1.5, -1.65)):
		put(pendant, "5f8a96", 0.66, "ffd98a*", x=x, y=y, z=CEIL)
	light(1.6, 0.5, 2.0, "ffd9a0", 6.5, 1.1)
	light(3.2, -0.4, 1.6, "9fe8ff", 3.8, 1.0, True)
	light(1.5, -2.2, 1.9, "ffd9a0", 5.0, 0.7)


def lens():
	L([(0, 0), (0.10, 0), (0.08, 0.03), (0.015, 0.05), (0.012, 0.28), (0, 0.28)], IRON, seg=12)
	T(0.12, 0.014, GOLD, (0, 0, 0.40), (75, 0, 0), 20)
	C(0.115, 0.115, 0.008, GLASS, (0, 0, 0.40), (75, 0, 0), 20)


def gears_row(row, x0, x1, y, z, room):
	n = int((x1 - x0) / 0.24)
	for k in range(n):
		r = 0.08 + 0.03 * (k % 3) / 2
		gear(x0 + (k + 0.5) * (x1 - x0) / n, y + 0.02 * (k % 2), z + r, r, (GOLD, COPPER, "9aa2b8", CLAY)[(k + row) % 4], teeth=8 + k % 3 * 2)


# ---- the guild hall --------------------------------------------------------------------------------------------------------

def banner(col, mark, w=0.62, h=1.7):
	R((-w / 2 - 0.08, -0.06, 0), (w / 2 + 0.08, -0.06, 0), 0.020, GOLD)
	prism([(-w / 2, 0), (w / 2, 0), (w / 2, -h + 0.22), (0, -h), (-w / 2, -h + 0.22)], 0.018, col, (0, -0.045, 0))
	prism([(-w / 2 + 0.05, -0.05), (-w / 2 + 0.08, -0.05), (-w / 2 + 0.08, -h + 0.26), (-w / 2 + 0.05, -h + 0.24)], 0.006, GOLD, (0, -0.063, 0))
	prism([(w / 2 - 0.08, -0.05), (w / 2 - 0.05, -0.05), (w / 2 - 0.05, -h + 0.24), (w / 2 - 0.08, -h + 0.26)], 0.006, GOLD, (0, -0.063, 0))
	before = loose()
	mark()
	for o in loose():
		if o not in before:
			o.matrix_basis = Matrix.Translation((0, -0.062, -h * 0.42)) @ o.matrix_basis


def notice_board(w=2.1, h=1.35):
	B((w, 0.06, h), OAK, (0, -0.03, 0), bev=0.02)
	B((w - 0.14, 0.02, h - 0.14), "c9a27a", (0, -0.055, 0), bev=0)
	prism([(-w / 2 - 0.08, h / 2), (w / 2 + 0.08, h / 2), (0, h / 2 + 0.30)], 0.09, WALNUT, (0, 0, 0))
	for k in range(13):
		x = -w / 2 + 0.24 + (k % 5) * (w - 0.48) / 4 + rng.uniform(-0.04, 0.04)
		z = h / 2 - 0.27 - (k // 5) * 0.38 + rng.uniform(-0.03, 0.03)
		sw, sh = rng.uniform(0.20, 0.28), rng.uniform(0.24, 0.32)
		tilt = rng.uniform(-7, 7)
		B((sw, 0.006, sh), ("fff4e0", "f3e2c0", "ffe3ee", "e3f0dc")[k % 4], (x, -0.070 - 0.002 * (k % 3), z), (0, tilt, 0), 0)
		for j in range(4):
			B((sw * 0.66, 0.003, 0.010), "9a8aa0", (x, -0.079, z + sh * 0.22 - j * 0.042), (0, tilt, 0), 0)
		S(0.014, (RED, NAVY, HONEY)[k % 3], (x, -0.084, z + sh * 0.42), seg=6)


def map_table(w=2.6, d=1.25):
	B((w, d, 0.09), OAK, (0, 0, 0.78), bev=0.03, seg=2)
	B((w - 0.14, d - 0.14, 0.10), WALNUT, (0, 0, 0.69), bev=0.01)
	for x in (-w / 2 + 0.24, w / 2 - 0.24):
		for y in (-d / 2 + 0.20, d / 2 - 0.20):
			L([(0, 0), (0.08, 0), (0.06, 0.10), (0.10, 0.28), (0.05, 0.50), (0.08, 0.66), (0, 0.66)], WALNUT, (x, y, 0), seg=14)
	B((1.75, 0.92, 0.010), "9ccfe0", (0, 0, 0.828), bev=0)
	import bmesh
	for z, k, c in ((0.834, 1.0, "f0dfae"), (0.840, 0.88, "a8d08a"), (0.850, 0.30, "8fb36e")):
		bm = bmesh.new()
		ring = [bm.verts.new((math.cos(a) * 0.62 * k * (1 + 0.14 * math.sin(3 * a) + 0.08 * math.sin(5 * a + 1)), math.sin(a) * 0.36 * k * (1 + 0.12 * math.sin(2 * a + 1)), z)) for a in [j * TAU / 40 for j in range(40)]]
		bm.faces.new(ring)
		keep(bm, c, smooth=False)
	for x, y, h in ((0.10, 0.17, 0.12), (0.20, 0.12, 0.08), (0.0, 0.20, 0.07)):
		L([(h * 0.7, 0), (h * 0.3, h * 0.6), (0, h)], "d9dfee", (x, y, 0.845), seg=6, smooth=False)
	for x, y, c in ((-0.25, -0.05, RED), (0.30, -0.12, NAVY), (-0.05, -0.18, HONEY)):
		R((x, y, 0.84), (x, y, 0.97), 0.005, GOLD, 5)
		prism([(0, 0), (0.07, -0.022), (0, -0.045)], 0.005, c, (x, y, 0.97))
	candle(-1.05, 0.35, 0.825, 0.16)
	candle(1.05, -0.38, 0.825, 0.13)
	mug(1.02, 0.30, 0.825)
	book(-1.05, -0.32, 0.825, 0.045, 0.24, 0.18, RED)


def trophies(row, x0, x1, y, z, room):
	n = int((x1 - x0) / 0.27)
	for k in range(n):
		x = x0 + (k + 0.5) * (x1 - x0) / n
		if (k + row) % 3 == 0:
			B((0.12, 0.12, 0.05), WALNUT, (x, y, z + 0.025), bev=0.01)
			L([(0, 0), (0.04, 0), (0.012, 0.03), (0.012, 0.08), (0.07, 0.15), (0.075, 0.24), (0.065, 0.24), (0, 0.14)], GOLD, (x, y, z + 0.05), seg=14)
			for s in (-1, 1):
				T(0.032, 0.007, GOLD, (x + s * 0.085, y, z + 0.23), (90, 0, 0), 10)
		elif (k + row) % 3 == 1:
			crystal(x, y, z, 0.24, rng.choice([MOON, "ffd98a*", "ffb8e8*"]))
		else:
			books(x - 0.10, x + 0.11, y, z, room)


def crest():
	pts = [(-0.42, 0.45), (0.42, 0.45), (0.42, 0.0), (0.24, -0.34), (0, -0.52), (-0.24, -0.34), (-0.42, 0.0)]
	prism([(x * 1.12, z * 1.12) for x, z in pts], 0.05, GOLD)
	prism(pts, 0.03, NAVY, (0, -0.045, 0))
	before = loose()
	crystal_moon(0.25)
	for o in loose():
		if o not in before:
			o.matrix_basis = Matrix.Translation((0, -0.07, 0.02)) @ o.matrix_basis
	for s in (-1, 1):
		R((s * 0.75, -0.02, -0.55), (s * -0.62, -0.02, 0.75), 0.022, OAK)
		for k in range(8):
			a = k * TAU / 8
			R((s * 0.70, -0.02, -0.50), (s * 0.92 + 0.07 * math.cos(a), -0.05 - 0.03 * math.sin(a), -0.80 + 0.07 * math.sin(a)), 0.02, "d6a14a", 6, 0.008)


def pillar():
	B((0.44, 0.44, 0.20), STONE, (0, 0, 0.10), bev=0.03)
	L([(0.19, 0.18), (0.16, 0.24), (0.145, 1.3), (0.155, 2.36), (0.20, 2.46), (0.20, 2.5)], "d9d4e6", seg=20)
	B((0.46, 0.46, 0.18), STONE, (0, 0, 2.58), bev=0.03)
	T(0.165, 0.016, GOLD, (0, 0, 0.32), seg=20)
	T(0.170, 0.016, GOLD, (0, 0, 2.28), seg=20)


def high_chair(col=RED):
	B((0.62, 0.58, 0.12), WALNUT, (0, 0, 0.42), bev=0.02)
	B((0.52, 0.48, 0.10), col, (0, -0.02, 0.51), bev=0.04, seg=2)
	for x in (-0.26, 0.26):
		for y in (-0.24, 0.24):
			B((0.08, 0.08, 0.40), WALNUT, (x, y, 0.20), bev=0.015)
		B((0.08, 0.50, 0.07), WALNUT, (x, 0, 0.74), bev=0.02)
		B((0.07, 0.07, 0.24), WALNUT, (x, -0.21, 0.60), bev=0.015)
		B((0.08, 0.08, 1.15), WALNUT, (x, 0.24, 1.02), bev=0.015)
		S(0.06, GOLD, (x, 0.24, 1.64), seg=10)
	B((0.46, 0.06, 0.92), WALNUT, (0, 0.25, 1.06), bev=0.02)
	B((0.38, 0.06, 0.74), col, (0, 0.21, 1.06), bev=0.03, seg=2)


def guild():
	star = lambda: L([(0, 0), (0.17, 0), (0, 0.02)], GOLD, (0, 0, 0), (90, 0, 0), 5, smooth=False)
	moon = lambda: crystal_moon(0.17)
	put(rug, 1.5, 9.6, "7a3a4a", "4a2a3a", GOLD, x=-2.0, y=-0.6)
	put(counter, 2.9, "5a4a6a", "8a7aa8", WALNUT, x=1.65, y=3.40)
	put(ledger, x=1.10, y=3.35, z=0.96)
	put(lambda: candle(0, 0, 0, 0.18), x=0.45, y=3.45, z=0.96)
	put(pile, 4, x=2.70, y=3.40, z=0.96)
	put(bell, x=1.75, y=3.25, z=0.96)
	put(high_chair, x=2.75, y=4.75, yaw=0)
	wall("back", 1.60, crest, z=1.75)
	wall("back", 0.25, case, 1.2, 2.3, 0.36, 4, trophies, WALNUT, NAVY)
	wall("back", 3.12, case, 1.3, 2.3, 0.36, 4, trophies, WALNUT, NAVY)
	wall("left", 3.9, notice_board, z=1.55)
	put(map_table, x=1.55, y=0.20)
	for x in (0.85, 1.55, 2.25):
		put(home("chair", tint={"Pink": RED}), x=x, y=-0.78, yaw=180)
		put(home("chair", tint={"Pink": RED}), x=x, y=1.18, yaw=0)
	wall("right", -2.0, hearth, 1.9)
	put(home("armchair", tint={"Sky": "7a3a4a", "Pink": GOLD}), x=2.0, y=-1.95 - 1.0, yaw=125)
	put(home("armchair", tint={"Sky": "7a3a4a", "Pink": GOLD}), x=1.75, y=-1.85, yaw=80)
	put(round_rug, 1.15, "5a5a8a", NAVY, GOLD, x=2.15, y=-2.35)
	for y in (-2.0, 2.0):
		wall("left", y, banner, (NAVY, "7a3a4a")[y > 0], (moon, star)[y > 0], z=2.50)
	wall("right", 2.0, banner, "7a3a4a", star, z=2.50)
	wall("right", 4.6, banner, NAVY, moon, z=2.50)
	wall("front", 0.25, banner, NAVY, star, 0.55, 1.5, z=2.45)
	put(pillar, x=0.15, y=-4.9)
	put(globe, x=1.45, y=-4.95, size=1.2)
	put(home("plant"), x=3.4, y=-5.4, size=1.7)
	put(suit, x=-3.45, y=-5.35, yaw=150)
	for x, y in ((1.55, 0.20), (1.9, -3.2)):
		put(home("chandelier"), x=x, y=y, z=CEIL, size=1.1)
	for x in (0.8, 2.6):
		put(lantern, GOLD, 0.45, x=x, y=3.45, z=CEIL)
	light(3.0, -2.0, 0.9, "ff9a4d", 5.5, 1.5, True)
	light(1.5, 0.2, 1.9, "ffcf8a", 6.0, 1.1, True)
	light(1.6, 4.0, 2.0, "ffd9a0", 5.0, 0.9)
	light(-1.6, -3.6, 2.1, "ffd9a0", 5.0, 0.6)


# ---- the mayor's room, in the east tower ------------------------------------------------------------------------------------

def curtained_bed(w=1.62, d=2.10):
	"""Its head to the wall; curtains tied back at the posts."""
	B((w, d, 0.16), WALNUT, (0, -d / 2, 0.24), bev=0.03)
	B((w - 0.10, d - 0.10, 0.22), CREAM, (0, -d / 2, 0.42), bev=0.08, seg=3)
	B((w - 0.02, d * 0.66, 0.15), PLUM, (0, -d * 0.63, 0.49), bev=0.06, seg=3)
	B((w - 0.01, 0.24, 0.155), LINEN, (0, -d * 0.31, 0.495), bev=0.05, seg=3)
	for k in range(3):
		B((w + 0.002, 0.025, 0.152), GOLD, (0, -d * (0.45 + 0.20 * k), 0.492), bev=0.01)
	for s in (-1, 1):
		B((0.62, 0.36, 0.17), LINEN, (s * 0.37, -0.28, 0.63), (-22, 0, 0), 0.07, 3)
	B((0.38, 0.26, 0.14), HONEY, (0, -0.47, 0.64), (-26, 0, 0), 0.06, 3)
	prism([(-w / 2, 0.1), (w / 2, 0.1), (w / 2, 1.12), (w * 0.30, 1.30), (0, 1.40), (-w * 0.30, 1.30), (-w / 2, 1.12)], 0.07, WALNUT, (0, 0, 0))
	T(0.15, 0.016, GOLD, (0, -0.075, 1.12), (90, 0, 0), 24)
	S(0.09, MOON, (0, -0.075, 1.12), (1, 0.4, 1), 14)
	for sx in (-1, 1):
		for y in (-0.05, -d + 0.05):
			x = sx * (w / 2 - 0.02)
			L([(0.055, 0), (0.055, 0.34), (0.035, 0.42), (0.048, 0.72), (0.032, 0.95), (0.036, 2.34)], WALNUT, (x, y, 0), seg=14)
			S(0.05, GOLD, (x, y, 2.40), seg=10)
			for k in range(5):                      # tied back
				t = (k / 4 - 0.5) * 0.30
				inn = -1 if y < -1 else 1
				a, m, b = (x, y + inn * -(0.02 + 0.10 * k), 2.26), (x + sx * 0.012, y - inn * (0.03 + 0.018 * k), 1.12), (x + sx * 0.01, y - inn * (0.02 + 0.045 * k), 0.30)
				R(a, m, 0.040, "7a5a9a", 8, 0.026)
				R(m, b, 0.026, "7a5a9a", 8, 0.044)
			T(0.066, 0.013, GOLD, (x + sx * 0.012, y - (-1 if y < -1 else 1) * 0.065, 1.12), seg=12)
	B((w + 0.04, d + 0.02, 0.05), WALNUT, (0, -d / 2, 2.29), bev=0.012)
	B((w - 0.08, d - 0.10, 0.012), "f0e4f8", (0, -d / 2, 2.258), bev=0)
	for k in range(11):
		x = -w / 2 + (k + 0.5) * w / 11
		S(w / 21, "7a5a9a", (x, -d - 0.005, 2.235), (1, 0.4, 1.3), 8)
		R((x - w / 22, -d - 0.02, 2.275), (x + w / 22, -d - 0.02, 2.275), 0.012, GOLD, 6)
	for k in range(14):
		for sx in (-1, 1):
			S(d / 27, "7a5a9a", (sx * (w / 2 + 0.005), -(k + 0.5) * d / 14, 2.235), (0.4, 1, 1.3), 8)


def mayors_desk():
	"""Its back to the window: she looks up from it, over the town."""
	B((1.90, 0.80, 0.06), WALNUT, (0, 0, 0.77), bev=0.02)
	B((1.60, 0.56, 0.008), "5a7a5a", (0, -0.04, 0.803), bev=0)
	for s in (-1, 1):
		B((0.46, 0.70, 0.72), OAK, (s * 0.68, 0, 0.38), bev=0.015)
		for k in range(3):
			B((0.38, 0.03, 0.19), PINE, (s * 0.68, -0.355, 0.17 + k * 0.22), bev=0.01)
			S(0.020, GOLD, (s * 0.68, -0.385, 0.17 + k * 0.22), seg=8)
	B((1.0, 0.03, 0.40), OAK, (0, 0.32, 0.55), bev=0.01)
	for k in range(5):                              # the papers that she's putting off
		B((0.23, 0.31, 0.004), ("fff4e0", "f6e8cc", "fffaf0")[k % 3], (-0.05 + 0.01 * k, -0.10, 0.812 + k * 0.004), (0, 0, (-7, 4, -2, 9, 1)[k]), 0)
	for k in range(6):
		B((0.15 - 0.03 * (k % 3), 0.003, 0.002), "8a7a90", (-0.02, -0.02 - k * 0.028, 0.831), bev=0)
	inkwell = [(0, 0), (0.045, 0), (0.045, 0.045), (0.02, 0.06), (0.02, 0.075), (0, 0.075)]
	L(inkwell, NAVY, (0.30, 0.06, 0.806), seg=12)
	R((0.30, 0.06, 0.86), (0.40, 0.13, 1.10), 0.005, CREAM, 5)
	B((0.05, 0.004, 0.17), LINEN, (0.385, 0.12, 1.06), (0, 22, 35), 0.002)
	C(0.03, 0.03, 0.07, WALNUT, (0.48, -0.10, 0.806), seg=10)
	C(0.034, 0.034, 0.02, RED, (0.48, -0.10, 0.80), seg=10)
	lamp = [(0, 0), (0.09, 0), (0.07, 0.03), (0.018, 0.05), (0.018, 0.27), (0, 0.27)]
	L(lamp, GOLD, (-0.70, 0.12, 0.80), seg=16)
	L([(0.15, 0.25), (0.07, 0.40), (0.06, 0.40), (0.13, 0.25)], WARM, (-0.70, 0.12, 0.80), seg=18)
	cup(0.72, -0.12, 0.80, "e3f0f4")


def town_plan(w=1.45, h=1.05):
	"""Moonwell from above, in ink and water: the ring of the plaza, the terraces, and a light for every house."""
	B((w + 0.12, 0.05, h + 0.12), GOLD, (0, -0.025, 0), bev=0.02)
	B((w, 0.02, h), "f3e4c0", (0, -0.045, 0), bev=0)
	for rx, rz, z, c in ((0.60, 0.42, 0.0, "cfe0b0"), (0.48, 0.24, 0.12, "bcd498"), (0.32, 0.12, 0.26, "a8c586")):
		C(1, 1, 0.006, c, (0, -0.056 - 0.002 * rx, z), (90, 0, 0), 36)
		loose()[-1].matrix_basis = Matrix.Translation((0, -0.056 - (0.62 - rx) * 0.012, z)) @ Matrix.Diagonal((rx, 1, rz, 1)) @ Matrix.Rotation(math.radians(90), 4, "X")
	T(0.115, 0.010, "c8a06a", (0, -0.070, -0.16), (90, 0, 0), 28)
	S(0.030, "8fc8e0", (0, -0.070, -0.16), (1, 0.3, 1), 12)
	R((0, -0.068, -0.27), (0, -0.068, -0.42), 0.008, "c8a06a", 6)
	R((0, -0.066, -0.05), (0, -0.068, 0.26), 0.008, "c8a06a", 6)
	for x, z in ((-0.30, -0.08), (-0.34, -0.22), (-0.22, -0.30), (0.24, -0.06), (0.30, -0.18), (0.22, -0.30), (-0.22, 0.10), (-0.36, 0.14), (0.16, 0.10), (0.28, 0.12), (0.38, 0.18), (-0.18, 0.29), (0.0, 0.32), (0.19, 0.29)):
		B((0.050, 0.02, 0.038), "b0705a", (x, -0.072, z), bev=0.004)
		prism([(-0.032, 0), (0.032, 0), (0, 0.030)], 0.012, "8a4a4a", (x, -0.066, z + 0.018))
		S(0.008, FIRE, (x, -0.085, z), seg=6)
	for s in (-1, 1):
		C(0.018, 0.018, w * 0.10, GOLD, (s * (w / 2 + 0.05), -0.05, 0), (0, 90, 0), 8)


def gifts(row, x0, x1, y, z, room):
	"""One thing from everybody, on the shelf that she won't let anyone dust."""
	at = lambda k, n: x0 + (k + 0.5) * (x1 - x0) / n
	if row == 0:
		B((0.30, 0.20, 0.16), "8a6a4a", (at(0, 3), y, z + 0.08), bev=0.02)                     # the mine's first lamp-box
		T(0.055, 0.016, IRON, (at(0, 3), y - 0.11, z + 0.09), (90, 0, 0), 14)
		sacks_at = at(1, 3)
		L([(0, 0), (0.10, 0.01), (0.12, 0.09), (0.05, 0.17), (0.07, 0.21), (0, 0.20)], "d9c39a", (sacks_at, y, z), seg=12)     # seeds for two bad years
		books(at(2, 3) - 0.14, at(2, 3) + 0.14, y, z, room)
	elif row == 1:
		dome(at(0, 4), y, z, 0.11, lambda a, b, c, **k: loaf(a, b, c))
		jar(at(1, 4), y, z, "9dc48a", 0.2, 0.06)
		C(0.05, 0.05, 0.10, ROSE, (at(2, 4), y, z + 0.05), (90, 0, 0), 14)
		C(0.062, 0.062, 0.012, OAK, (at(2, 4), y - 0.05, z + 0.062), (90, 0, 0), 14)
		mug(at(3, 4), y, z, HONEY, 0.055)
	elif row == 2:
		before = loose()
		clockbird()
		put_small([o for o in loose() if o not in before], at(0, 4), y, z, 0.2)
		R((at(1, 4) - 0.12, y, z + 0.035), (at(1, 4) + 0.12, y, z + 0.035), 0.030, "f3dfb2", 12)
		T(0.032, 0.006, RED, (at(1, 4), y, z + 0.035), (0, 90, 0), 12)
		crystal(at(2, 4), y, z, 0.20, MOON)
		C(0.05, 0.07, 0.02, GOLD, (at(3, 4), y, z))
		L([(0, 0.14), (0.02, 0.13), (0.035, 0.09), (0.06, 0.03), (0.06, 0.02), (0, 0.02)], GOLD, (at(3, 4), y, z), seg=14)
	elif row == 3:
		pot(at(0, 3), y, z, CLAY, 0.55, "f4b6cf")
		candle(at(1, 3), y, z, 0.14)
		for k, c in enumerate(("9aa8b8", "d9b8a0", "b8c8a8")):
			S(0.035 - 0.004 * k, c, (at(2, 3) - 0.07 + k * 0.065, y - 0.03, z + 0.025), (1, 0.8, 0.7), 9)
	else:
		# the lantern that she held for a friend, once. It's never been lit since
		x = (x0 + x1) / 2
		C(0.075, 0.075, 0.02, IRON, (x, y, z))
		C(0.055, 0.055, 0.15, GLASS, (x, y, z + 0.02), seg=10)
		for k in range(4):
			R((x + 0.062 * math.cos(k * TAU / 4 + 0.8), y + 0.062 * math.sin(k * TAU / 4 + 0.8), z + 0.02), (x + 0.062 * math.cos(k * TAU / 4 + 0.8), y + 0.062 * math.sin(k * TAU / 4 + 0.8), z + 0.17), 0.006, IRON, 5)
		C(0.080, 0.02, 0.06, IRON, (x, y, z + 0.17), seg=10)
		T(0.035, 0.006, IRON, (x, y, z + 0.255), (90, 0, 0), 12)


def put_small(parts, x, y, z, high):
	lo, hi = Vector((9, 9, 9)), Vector((-9, -9, -9))
	for o in parts:
		for c in o.bound_box:
			q = o.matrix_basis @ Vector(c)
			lo, hi = Vector(map(min, lo, q)), Vector(map(max, hi, q))
	k = high / (hi.z - lo.z)
	M = Matrix.Translation((x - (lo.x + hi.x) / 2 * k, y - (lo.y + hi.y) / 2 * k, z - lo.z * k)) @ Matrix.Scale(k, 4)
	for o in parts:
		o.matrix_basis = M @ o.matrix_basis


def mayor():
	put(mayors_desk, x=1.95, y=-2.95, yaw=180)
	put(high_chair, PLUM, x=1.95, y=-2.02, yaw=0)
	wall("back", 2.55, curtained_bed)
	put(home("stool", tint={"Lilac": HONEY}), x=1.35, y=3.55)
	put(lambda: candle(0, 0, 0, 0.12), x=1.35, y=3.55, z=0.62)
	wall("back", -0.35, town_plan, z=1.72)
	wall("back", -0.35, chest_of_drawers, 1.5, WALNUT, OAK, 3, 0.86)
	put(lambda: pot(0, 0, 0, TEAL, 0.7, "f4b6cf"), x=-0.85, y=3.62, z=0.87)
	put(lambda: teapot(0, 0, 0, "e3f0f4"), x=0.10, y=3.62, z=0.87)
	put(lambda: cup(0, 0, 0, "e3f0f4"), x=-0.18, y=3.55, z=0.87)
	wall("left", 1.05, hearth, 1.9)
	wall("right", 0.10, case, 1.5, 2.50, 0.34, 5, gifts, WALNUT, PLUM)
	put(round_rug, 1.30, PLUM, NAVY, HONEY, x=0.55, y=0.35)
	put(home("armchair", tint={"Sky": PLUM, "Pink": HONEY}), x=1.35, y=0.45, yaw=-80)
	put(home("armchair", tint={"Sky": "5a7a8a", "Pink": CREAM}), x=-0.35, y=0.35, yaw=75)
	put(round_table, "e8dcf4", 0.30, 0.56, x=0.50, y=0.40)
	put(lambda: cake(0, 0, 0, PINK, 0.09, 0.07), x=0.50, y=0.40, z=0.57)
	put(home("chandelier"), x=0.5, y=0.3, z=CEIL, size=1.0)
	put(home("plant"), x=3.45, y=-3.45, size=1.2)
	put(pile, 5, x=0.62, y=-3.45)
	light(-3.0, 1.05, 0.9, "ff9a4d", 5.0, 1.3, True)
	light(0.5, 0.2, 2.0, "ffd9a0", 6.0, 1.2, True)
	light(1.5, -2.6, 1.5, "ffcf8a", 3.6, 0.9)
	light(2.4, 2.2, 1.7, "ffd9c0", 4.0, 0.7)


# ---- the rooms themselves ---------------------------------------------------------------------------------------------------
# shop: [fit-out, half its depth, mirrored (its door is on the other side), ceiling, beams, curtains]
SHOPS = {
	"cafe": [cafe, 4, True, "fbeed6", "a06a4a", "e58f6a"],
	"bakery": [bakery, 4, False, "fff1dc", "c08258", "f2b49a"],
	"tailor": [tailor, 4, False, "fbeaf0", "b98fa0", ROSE],
	"hats": [hats, 4, True, "f3e8fa", "a383b0", PLUM],
	"apothecary": [apothecary, 4, False, "e9eedc", "8a7355", "6f9a6a"],
	"inn": [inn, 6, True, "f7e2c6", "a06a4a", RED],
	"store": [store, 4, True, "f3ead6", "96805f", TEAL],
	"books": [books_shop, 4, False, "efe2cc", "8a5f4c", "6a4a86"],
	"lab": [lab, 4, False, "e3e8ea", "82828f", "5f8a96"],
	"guild": [guild, 6, False, "ece6f3", "7a6078", "7a3a4a"],
	"tower_e": [mayor, 4, True, "f3eafa", "7a5a78", PLUM],
}


def shell(fit, half, plaster, wood, cloth):
	"""Ceiling, beams, crown moulding, corner posts, curtains, the mat and the door upstairs."""
	put(lambda: B((7.8, half * 2 - 0.2, 0.03), plaster, (0, 0, CEIL + 0.015), bev=0), solid=False)
	n = round(half * 2 / 2) - 1
	for k in range(n):
		y = (k + 1) * half * 2 / (n + 1) - half
		put(lambda: B((7.8, 0.18, 0.15), wood, (0, 0, CEIL - 0.07), bev=0.02), y=y, solid=False)
	for s in (-1, 1):
		put(lambda: [B((0.14, half * 2 - 0.2, 0.16), wood, (0, 0, CEIL - 0.08), bev=0.03), B((0.08, half * 2 - 0.2, 0.05), GOLD, (-0.02 * s, 0, CEIL - 0.18), bev=0.01)], x=s * 3.83 , solid=False)
		put(lambda: [B((7.8, 0.14, 0.16), wood, (0, 0, CEIL - 0.08), bev=0.03), B((7.8, 0.08, 0.05), GOLD, (0, 0, CEIL - 0.18), bev=0.01)], y=s * (half - 0.17), solid=False)
		for t in (-1, 1):
			put(lambda: B((0.16, 0.16, CEIL), wood, (0, 0, CEIL / 2), bev=0.025), x=s * 3.83, y=t * (half - 0.17), solid=False)
	wall("front", 2.0, curtains, cloth, solid=False)
	for y in [-half + 2 + 4 * k for k in range(round(half / 2) - 1)]:
		for side in ("left", "right"):
			wall(side, y, curtains, cloth, solid=False)
	put(mat, x=-2.0, y=-half + 0.75, solid=False)
	if fit is not inn:
		wall("back", -2.75, back_door, solid=False)
	if half == 4:
		put(rug, 1.15, 5.0, cloth, wood, CREAM, x=-2.0, y=-0.25, solid=False)


def srgb(c):
	return [x * 12.92 if x <= 0.0031308 else 1.055 * x ** (1 / 2.4) - 0.055 for x in c]


def look_of(m):
	"""(colour, kind) of a material: kind is Paint, Glass or Glow."""
	if m.name.startswith("c:"):
		h = m.name[2:].split(".")[0]
		return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], {"*": "Glow", "~": "Glass"}.get(h[-1], "Paint")
	b = m.node_tree.nodes.get("Principled BSDF") if m.node_tree else None
	if b is None:
		return srgb(m.diffuse_color[:3]), "Paint"
	return srgb(b.inputs["Base Color"].default_value[:3]), "Glow" if b.inputs["Emission Strength"].default_value > 0 and max(b.inputs["Emission Color"].default_value[:3]) > 0 else "Paint"


def join(half, plain=False):
	"""Everything in the room as one mesh of each kind, coloured by its corners; the alpha says what
	each part is made of and the UVs which way its grain runs (craft.py), but for `plain` things."""
	loose_ends = random.Random(3)
	bpy.context.view_layer.update()
	deps = bpy.context.evaluated_depsgraph_get()
	kinds = {k: [[], [], [], [], [], []] for k in ("Paint", "Glass", "Glow")}   # verts, faces, colours, normals, count
	for o in [o for o in bpy.context.scene.objects if o.type == "MESH"]:
		e = o.evaluated_get(deps)
		m = e.to_mesh()
		M = o.matrix_world
		turn = M.to_3x3().inverted_safe().transposed()
		mirrored = M.determinant() < 0
		mats = [look_of(x) for x in o.data.materials] or [([1, 1, 1], "Paint")]
		what = [craft.kind_of(x.name) for x in o.data.materials] or [0]
		size = [(max(v.co[i] for v in m.vertices) - min(v.co[i] for v in m.vertices)) * M.col[i].to_3d().length if m.vertices else 0 for i in range(3)]
		grow = [M.col[i].to_3d().length for i in range(3)]
		along = max(range(3), key=lambda i: size[i])
		shift = (loose_ends.random() * 3, loose_ends.random() * 3)
		at = {}
		for p in m.polygons:
			face = max(range(3), key=lambda i: abs(p.normal[i]))
			ua, va = [i for i in range(3) if i != face] if face == along else (3 - face - along, along)
			stuff = 15 if plain else what[min(p.material_index, len(what) - 1)]   # fish are as big as their alpha (deep.gd)
			col, kind = mats[min(p.material_index, len(mats) - 1)]
			K = kinds[kind]
			if kind == "Glow":   # shining things wash out, so they start deeper
				col = [x ** 2.0 for x in col]
			f = []
			loops = list(p.loop_indices)
			if mirrored:
				loops.reverse()
			for li in loops:
				v = m.loops[li].vertex_index
				if (kind, v) not in at:
					at[(kind, v)] = len(K[0])
					K[0].append(tuple(M @ m.vertices[v].co))
				f.append(at[(kind, v)])
				K[2].append([*col, stuff / 15.0])
				co = m.vertices[v].co
				K[4].append((co[ua] * grow[ua] + shift[0], co[va] * grow[va] + shift[1]))
				K[3].append(tuple((turn @ m.corner_normals[li].vector).normalized()))
			K[1].append(f)
		e.to_mesh_clear()
	for o in [o for o in bpy.context.scene.objects if o.type == "MESH"]:
		bpy.data.objects.remove(o)
	out = {}
	for kind, (v, f, c, n, uv, _) in kinds.items():
		if not f:
			continue
		m = bpy.data.meshes.new(kind)
		m.from_pydata(v, [], f)
		m.polygons.foreach_set("use_smooth", [True] * len(f))
		m.normals_split_custom_set(n)
		a = m.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
		a.data.foreach_set("color", np.array(c if kind == "Paint" else [[*x[:3], 1.0] for x in c], dtype=np.float32).ravel())
		if kind == "Paint" and not plain:
			m.uv_layers.new(name="UVMap").data.foreach_set("uv", np.array(uv, dtype=np.float32).ravel())
		mat = bpy.data.materials.new(kind)
		mat.use_nodes = True
		m.materials.append(mat)
		o = bpy.data.objects.new(kind, m)
		bpy.context.scene.collection.objects.link(o)
		out[kind] = o
	return out


def shade(o, half, indoors=True):
	"""Bakes how much of the room each corner can see into its colour."""
	walls = []
	for size, loc in (((8, half * 2, 0.1), (0, 0, -0.02)), ((8, 0.1, 3), (0, half - 0.05, 1.5)), ((8, 0.1, 3), (0, -half + 0.05, 1.5)), ((0.1, half * 2, 3), (-3.95, 0, 1.5)), ((0.1, half * 2, 3), (3.95, 0, 1.5))):
		bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
		w = bpy.context.object
		w.scale = size
		walls.append(w)
		if not indoors:   # only the ground
			break
	m = o.data
	n = len(m.loops)
	base = np.empty(n * 4, dtype=np.float32)
	m.color_attributes["Col"].data.foreach_get("color", base)
	ao = m.color_attributes.new("AO", "FLOAT_COLOR", "CORNER")
	m.color_attributes.active_color = ao
	s = bpy.context.scene
	s.render.engine = "CYCLES"
	s.cycles.samples = 24
	s.world = s.world or bpy.data.worlds.new("w")
	s.world.light_settings.distance = 0.55
	s.render.bake.target = "VERTEX_COLORS"
	bpy.ops.object.select_all(action="DESELECT")
	o.select_set(True)
	bpy.context.view_layer.objects.active = o
	bpy.ops.object.bake(type="AO")
	got = np.empty(n * 4, dtype=np.float32)
	m.color_attributes["AO"].data.foreach_get("color", got)
	got = got.reshape(-1, 4)[:, 0]
	# one shade per point, so flat cloth does not go blotchy
	vi = np.empty(n, dtype=np.int32)
	m.loops.foreach_get("vertex_index", vi)
	k = 0.58 + 0.42 * np.clip(got, 0, 1) ** 0.8
	base = base.reshape(-1, 4)
	tint = np.stack([k ** 1.0, k ** 1.12, k ** 0.92], axis=1)   # shadows lean to plum, like the rest of the game
	base[:, :3] *= tint
	m.color_attributes["Col"].data.foreach_set("color", base.ravel())
	m.color_attributes.remove(m.color_attributes["AO"])
	m.color_attributes.active_color = m.color_attributes["Col"]
	for w in walls:
		bpy.data.objects.remove(w)
	return got


def build(shop):
	global FLIP, DEPTH, marks, rng
	bpy.ops.wm.read_factory_settings(use_empty=True)
	HATS.clear()
	fit, half, mirrored, plaster, wood, cloth = SHOPS[shop]
	FLIP = -1 if mirrored else 1
	DEPTH = half
	marks = []
	rng = random.Random(shop)
	shell(fit, half, plaster, wood, cloth)
	fit()
	parts = join(half)
	shade(parts["Paint"], half)
	for o in parts.values():
		o.data.color_attributes.active_color = o.data.color_attributes["Col"]
		o.data.color_attributes.render_color_index = 0
	path = OUT / f"{shop}.glb"
	bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", export_yup=True, export_materials="EXPORT", export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_texcoords=True, export_animations=False)
	print("FITTED", shop, {k: len(o.data.polygons) for k, o in parts.items()}, len(marks), "marks", path.stat().st_size // 1000, "KB")


if __name__ == "__main__":
	chosen = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
	for shop in chosen or SHOPS:
		build(shop)
