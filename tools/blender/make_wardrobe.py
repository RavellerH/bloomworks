# Makes the player's wardrobe: separate garments, hair and accessories, each skinned to the witch's
# own bones (assets/characters/wear/wardrobe.glb), plus the grey fabric pictures they are dyed
# through (fabric_*.png, hair_*.png). Clothing is measured off her body and what she already wears.
# Materials are named "<role>:<picture>": role is main, trim, gold or glow; scripts/player/wardrobe.gd
# dyes them. Hair comes from CC0 VRoid samples (https://github.com/madjin/vrm-samples, vroid/beta).
# Needs the "VRM format" extension. Run: blender -b --python tools/blender/make_wardrobe.py -- <samples dir>
import math
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.interpolate import poly_3d_calc

SRC = Path(sys.argv[sys.argv.index("--") + 1])
ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "characters" / "wear"
OUT.mkdir(parents=True, exist_ok=True)
TAU = math.tau
SKIN, CAP, SHOES, DRESS, JACKET, TIGHTS = range(6)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.preferences.addon_enable(module="bl_ext.user_default.vrm")
bpy.ops.import_scene.vrm(filepath=str(ROOT / "assets" / "characters" / "witch.vrm"))
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
body = bpy.data.objects["Body"]
face = bpy.data.objects["Face"]
mesh = body.data
names = {g.index: g.name for g in body.vertex_groups}
P = np.array([v.co for v in mesh.vertices])
N = np.array([v.normal for v in mesh.vertices])
W = [{names[g.group]: g.weight for g in v.groups if g.weight > 0.001} for v in mesh.vertices]
part = {k: sorted({v for p in mesh.polygons if p.material_index == k for v in p.vertices}) for k in range(6)}
made = []


def bone(n):
	return arm.data.bones[n].head_local


# What she already wears, as surfaces to read weights off.
class Cloth:
	def __init__(self, parts, keep=lambda q: True):
		self.faces = [tuple(p.vertices) for p in mesh.polygons if p.material_index in parts and all(keep(P[v]) for v in p.vertices)]
		self.tree = BVHTree.FromPolygons([tuple(q) for q in P], self.faces)

	# The weights at the point of the surface nearest `q`, blended across its face.
	def at(self, q):
		spot, _, face, _ = self.tree.find_nearest(Vector(q))
		corners = self.faces[face]
		out = {}
		for v, k in zip(corners, poly_3d_calc([Vector(P[v]) for v in corners], spot)):
			for b, w in W[v].items():
				out[b] = out.get(b, 0) + w * k
		s = sum(out.values())
		return {b: w / s for b, w in out.items()}


near = {TIGHTS: Cloth([TIGHTS])}
upper = Cloth([DRESS, JACKET])
dress_top = Cloth([DRESS], lambda q: q[2] > 1.05)
skirt_ids = [i for i in part[DRESS] if P[i][2] < 0.94]
skirt = Cloth([DRESS], lambda q: q[2] < 0.97)
HEM = min(P[i][2] for i in skirt_ids)


# Weights for something worn: like the clothes under it above the waist, like the skirt below.
def worn(p):
	if p[2] > 1.15 and abs(p[0]) < 0.115:   # close on the dress there, so it has to move just as that does
		return dress_top.at(p)
	if p[2] > 0.95:
		return upper.at(p)
	return hung(p)


def hung(p):
	q = Vector((p[0], p[1], max(p[2], HEM + 0.01)))
	return skirt.at(q)


# Where cloth down the back lies at (x, z): off her back, then clear of any skirt or coat below.
def behind(x, z, gap):
	y = 0.0
	if z > 0.93:
		for dz in (0.0, 0.03):
			cloud = CLOTHED[(np.abs(CLOTHED[:, 2] - z - dz) < 0.03) & (np.abs(CLOTHED[:, 0] - x) < 0.035)]
			if len(cloud):
				y = max(y, float(cloud[:, 1].max()))
		y += gap
	if z < 1.02:
		over = gap + (0.086 - gap) * min((1.02 - z) / 0.14, 1)
		low = max(z, HEM)
		R = 0.2
		for _ in range(4):
			a = math.pi - math.asin(min(max(x / R, -0.98), 0.98))
			R = flare(a % TAU, min(low, 0.94)) + over + 0.10 * (low - z)
		y = max(y, math.sqrt(max(R * R - x * x, 0.0004)) + 0.004) if z < 0.96 else max(y, 0)
	return y


# Cloth down the back: from the chest, then with the skirt under it.
def draped(p):
	if p[2] < 1.02:
		t = min((1.02 - p[2]) / 0.12, 1)
		out = {b: w * t for b, w in hung(p).items()}
		for b, w in (("J_Bip_C_Spine", 0.5), ("J_Bip_C_UpperChest", 0.5)):
			out[b] = out.get(b, 0) + w * (1 - t)
		return out
	t = min(max((1.20 - p[2]) / 0.30, 0), 1)
	low = {"J_Bip_C_Hips": 1.0}
	if p[2] < 0.90:
		k = min((0.90 - p[2]) / 0.35, 1) * 0.85
		side = min(max(0.5 + p[0] / 0.24, 0), 1)
		low = {"J_Bip_C_Hips": 1 - k, "J_Sec_L_SkirtBack2_01": k * side, "J_Sec_R_SkirtBack2_01": k * (1 - side)}
	out = {"J_Bip_C_UpperChest": 1 - t}
	for b, w in low.items():
		out[b] = out.get(b, 0) + w * t
	return out


def limb(p):
	s = "L" if p[0] > 0 else "R"
	x = abs(p[0])
	elbow = abs(bone("J_Bip_L_LowerArm").x)
	t = min(max((x - elbow + 0.03) / 0.06, 0), 1)
	top = min(max((0.135 - x) / 0.05, 0), 1) * 0.6
	return {f"J_Bip_{s}_Shoulder": top * (1 - t), f"J_Bip_{s}_UpperArm": (1 - top) * (1 - t), f"J_Bip_{s}_LowerArm": t}


def shin(p):
	s = "L" if p[0] > 0 else "R"
	return near[TIGHTS].at(p) if p[2] > 0.02 else {f"J_Bip_{s}_Foot": 1.0}


def head(p):
	return {"J_Bip_C_Head": 1.0}


def chest(p):
	return {"J_Bip_C_UpperChest": 1.0}


def material(role):
	return bpy.data.materials.get(role) or bpy.data.materials.new(role)


LONG_TOPS = ("top_coat", "top_tunic", "top_kebaya", "top_tails")


class Piece:
	"""One garment: patches of cloth in different roles, joined into one skinned mesh."""

	def __init__(self, name):
		self.name = name
		self.v, self.f, self.uv, self.m, self.w = [], [], [], [], []
		self.roles = []
		self.legs = []   # the same cloth hanging with her legs, for wearing over trousers and long skirts

	def add(self, verts, faces, uvs, role, weights):
		if role not in self.roles:
			self.roles.append(role)
		base = len(self.v)
		self.v += [tuple(map(float, p)) for p in verts]
		self.w += [weights(tuple(p)) if callable(weights) else weights for p in verts]
		self.legs += [robed(tuple(p)) for p in verts] if (self.name in LONG_TOPS or self.name.endswith("_slim")) and weights is worn else self.w[base:]
		for f, u in zip(faces, uvs):
			self.f.append([base + i for i in f])
			self.uv.append(u)
			self.m.append(self.roles.index(role))

	# Rows of points, joined into cloth. wide/tall: how often the picture repeats.
	def sheet(self, rows, role, weights, closed=False, wide=1.0, tall=1.0):
		n = len(rows[0])
		verts = [p for r in rows for p in r]
		faces, uvs = [], []
		cols = n if closed else n - 1
		for r in range(len(rows) - 1):
			for c in range(cols):
				d = (c + 1) % n
				faces.append((r * n + c, (r + 1) * n + c, (r + 1) * n + d, r * n + d))
				u0, u1 = c / cols * wide, (c + 1) / cols * wide
				v0, v1 = 1 - r / (len(rows) - 1) * tall, 1 - (r + 1) / (len(rows) - 1) * tall
				uvs.append([(u0, v0), (u0, v1), (u1, v1), (u1, v0)])
		self.add(verts, faces, uvs, role, weights)

	def tube(self, points, radius, role, weights, closed=False, sides=8, taper=False, flat=1.0):
		pts = [Vector(p) for p in points]
		n = len(pts)
		rows = []
		for i, p in enumerate(pts):
			ahead = (pts[(i + 1) % n] if closed or i < n - 1 else p) - (pts[i - 1] if closed or i > 0 else p)
			ahead.normalize()
			u = ahead.cross(Vector((0, 0, 1)) if abs(ahead.z) < 0.9 else Vector((1, 0, 0))).normalized()
			q = ahead.cross(u)
			r = radius(i / max(n - 1, 1)) if callable(radius) else radius
			if taper:
				r *= math.sin(math.pi * (0.1 + 0.8 * i / (n - 1)))
			rows.append([p + (u * math.cos(TAU * s / sides) * flat + q * math.sin(TAU * s / sides)) * r for s in range(sides)])
		if closed:
			rows.append(rows[0])
		self.sheet(rows, role, weights, True, 2, 1)

	def ball(self, at, radius, role, weights, squash=(1, 1, 1), seg=12):
		rows = []
		for i in range(seg // 2 + 1):
			a = math.pi * i / (seg // 2)
			rows.append([(at[0] + math.sin(a) * math.cos(TAU * s / seg) * radius * squash[0], at[1] + math.sin(a) * math.sin(TAU * s / seg) * radius * squash[1], at[2] + math.cos(a) * radius * squash[2]) for s in range(seg)])
		self.sheet(rows, role, weights, True)

	def star(self, at, size, out, role, weights, thick=0.006):
		at, out = Vector(at), Vector(out).normalized()
		u = out.cross(Vector((0, 0, 1))).normalized() if abs(out.z) < 0.95 else Vector((1, 0, 0))
		q = u.cross(out)
		ring = [at + (u * math.sin(TAU * k / 10) + q * math.cos(TAU * k / 10)) * size * (1 if k % 2 == 0 else 0.45) for k in range(10)]
		verts = [at + out * thick] + ring + [at - out * thick]
		faces = [(0, 1 + k, 1 + (k + 1) % 10) for k in range(10)] + [(11, 1 + (k + 1) % 10, 1 + k) for k in range(10)]
		self.add(verts, faces, [[(0.5, 0.5)] * 3] * 20, role, weights)

	# Faces of what she already wears, lifted `out` metres off it. keep: which corners count (or, with
	# middle, where the face's middle is, so two copies meet without a gap).
	def copy(self, k, out, role, keep=lambda p: True, own_uv=False, middle=False):
		layer = mesh.uv_layers.active.data
		seen, verts, faces, uvs, w = {}, [], [], [], []
		for p in mesh.polygons:
			if p.material_index != k or not (keep(np.mean([P[v] for v in p.vertices], axis=0)) if middle else all(keep(P[v]) for v in p.vertices)):
				continue
			f = []
			for v in p.vertices:
				if v not in seen:
					seen[v] = len(verts)
					verts.append(P[v] + N[v] * out)
					w.append(W[v])
				f.append(seen[v])
			faces.append(f)
			uvs.append([tuple(layer[i].uv) for i in p.loop_indices] if own_uv else [(P[v][0] * 4, P[v][2] * 4) for v in p.vertices])
		it = iter(w)
		self.add(verts, faces, uvs, role, lambda p: next(it))

	def done(self, smooth=True):
		self.make(self.name, self.legs if self.name.endswith("_slim") else self.w, smooth)
		if self.name in LONG_TOPS:
			self.make(self.name + "_legs", self.legs, smooth)

	def make(self, name, weights, smooth):
		m = bpy.data.meshes.new(name)
		m.from_pydata(self.v, [], self.f)
		for r in self.roles:
			m.materials.append(material(r))
		layer = m.uv_layers.new(name="UVMap")
		i = 0
		for p, u, k in zip(m.polygons, self.uv, self.m):
			p.material_index = k
			p.use_smooth = smooth
			for c in u:
				layer.data[i].uv = c
				i += 1
		o = bpy.data.objects.new(name, m)
		bpy.context.scene.collection.objects.link(o)
		for v, w in enumerate(weights):
			top = sorted(w.items(), key=lambda e: -e[1])[:4]
			s = sum(x for _, x in top)
			for b, x in top:
				g = o.vertex_groups.get(b) or o.vertex_groups.new(name=b)
				g.add([v], x / s, "REPLACE")
		o.parent = arm
		o.modifiers.new("Armature", "ARMATURE").object = arm
		made.append(o)
		print("PIECE", name, len(self.v), self.roles)


# ---- measuring --------------------------------------------------------------------------------
# How far out her clothes reach at height z toward angle a (0 = front). Arms are left out.
CLOTHED = np.array([P[i] for k in (SKIN, DRESS, JACKET) for i in part[k] if abs(P[i][0]) < 0.15 or P[i][2] < 1.0])
BODICE = np.array([P[i] for i in part[DRESS] if P[i][2] > 0.9])


def reach(a, z, cloud=CLOTHED, band=0.02):
	d = np.array([math.sin(a), -math.cos(a)])
	near_z = cloud[np.abs(cloud[:, 2] - z) < band]
	if len(near_z) == 0:
		return 0.05
	along = near_z[:, :2] @ d
	off = np.abs(near_z[:, :2] @ np.array([d[1], -d[0]]))
	pick = along[(off < 0.03) & (along > 0)]
	return float(pick.max()) if len(pick) else float(along.max())


def ringed(z, gap, a0=0.0, a1=TAU, n=72, cloud=CLOTHED, floor=None):
	closed = a1 - a0 > TAU - 0.01
	angles = [a0 + (a1 - a0) * i / (n if closed else n - 1) for i in range(n)]
	r = np.array([reach(a, z, cloud) + gap for a in angles])
	for _ in range(4):
		s = (np.roll(r, 1) + 2 * r + np.roll(r, -1)) / 4
		if not closed:
			s[0], s[-1] = r[0], r[-1]
		r = np.maximum(s, r - 0.006)
	if floor is not None:
		r = np.maximum(r, floor)
	return angles, r


def polar(a, r, z):
	return (math.sin(a) * r, -math.cos(a) * r + 0.004, z)


# High on the chest cloth lies close: a hand's breadth under the collar it stops standing off her.
ON_HER = Cloth([DRESS, SKIN], lambda q: 1.0 < q[2] < 1.40 and abs(q[0]) < 0.16)
DRESS_ON = Cloth([DRESS], lambda q: q[2] > 1.0)
ease = lambda t: (lambda k: k * k * (3 - 2 * k))(min(max(t, 0.0), 1.0))


def settled(a, z, x):
	if z < 1.16:
		return x
	d = Vector((math.sin(a), -math.cos(a), 0))
	hit = DRESS_ON.tree.ray_cast(Vector((0, 0.004, z)) + d * 0.5, -d)[3]
	return x if hit is None else x + (min(0.5 - hit + 0.0065 + 0.004 * max(-math.cos(a), 0), x) - x) * ease((z - 1.16) / 0.07)


# Rows of cloth made finer and creased: gathered above and below the waist, and drawn from under the arm. Creases
# only ever stand out, so nothing under them comes through.
def creased(rows, finer=2, waist=0.0070, pull=0.0060, until=0.90):
	out = []
	for i in range((len(rows) - 1) * finer + 1):
		k = i / finer
		j = min(int(k), len(rows) - 2)
		p0, p1, p2, p3 = (rows[min(max(j + d, 0), len(rows) - 1)] for d in (-1, 0, 1, 2))
		t = k - j
		row = []
		for c in range(len(rows[0])):
			q = [0.5 * (2 * p1[c][e] + (p2[c][e] - p0[c][e]) * t + (2 * p0[c][e] - 5 * p1[c][e] + 4 * p2[c][e] - p3[c][e]) * t * t + (3 * p1[c][e] - p0[c][e] - 3 * p2[c][e] + p3[c][e]) * t ** 3) for e in range(3)]
			a = math.atan2(q[0], -(q[1] - 0.004))
			side, z = abs(a), q[2]
			d = 0.0
			if z > until:
				d += waist * ease(1 - abs(z - 1.005) / 0.095) * max(math.sin(a * 17 + 1.6 * math.sin(a * 5 + 1) + (z - 1) * 9), 0)
				d += pull * math.exp(-((z - 1.125) / 0.045) ** 2 - ((side - 1.15) / 0.34) ** 2) * max(math.sin((z - 1.12) * 118 + side * 7.5), 0)
			r = math.hypot(q[0], q[1] - 0.004)
			row.append((q[0] * (1 + d / r), 0.004 + (q[1] - 0.004) * (1 + d / r), z))
		out.append(row)
	return out


# The edge of the neck of what she wears, as one smooth line all the way round. The V of it is cut in the picture, not
# in the cloth, so it is looked for there: outward from her neck to the first thread.
def neckline(n=96):
	mat = body.material_slots[DRESS].material
	pic = max((k.image for k in mat.node_tree.nodes if k.type == "TEX_IMAGE" and k.image), key=lambda i: ("MToon" not in i.name, i.size[0]))
	w, h = pic.size
	alpha = np.array(pic.pixels[:], dtype=np.float32).reshape(h, w, 4)[:, :, 3]
	polys = [p for p in mesh.polygons if p.material_index == DRESS]
	tree = BVHTree.FromPolygons([tuple(q) for q in P], [tuple(p.vertices) for p in polys])
	layer = mesh.uv_layers.active.data
	ring = []
	for i in range(n):
		a = TAU * i / n
		for k in range(120):
			r = 0.040 + 0.001 * k
			spot, _, face, _ = tree.ray_cast(Vector((math.sin(a) * r, 0.022 - math.cos(a) * r, 1.6)), Vector((0, 0, -1)))
			if spot is None or spot.z < 1.25 - 0.03 * max(math.cos(a), 0):
				continue
			corners = polys[face]
			at = [0.0, 0.0]
			for loop, k2 in zip(corners.loop_indices, poly_3d_calc([Vector(P[v]) for v in corners.vertices], spot)):
				at = [at[0] + layer[loop].uv[0] * k2, at[1] + layer[loop].uv[1] * k2]
			if alpha[int(at[1] % 1 * h) % h, int(at[0] % 1 * w) % w] > 0.5:
				ring.append(tuple(spot))
				break
	ring = np.array(ring)
	print("NECK", pic.name, pic.size[0], len(ring), ring.min(0).round(3), ring.max(0).round(3))
	ring = np.median([np.roll(ring, k, 0) for k in (-2, -1, 0, 1, 2)], axis=0) * (np.abs(np.arange(n) - n / 2) < n / 2 - 3)[:, None] + ring * (np.abs(np.arange(n) - n / 2) >= n / 2 - 3)[:, None]
	return (np.roll(ring, 1, 0) + 4 * ring + np.roll(ring, -1, 0)) / 6


NECK = neckline()
V_END = Vector(NECK[0])


def piping(p, radius, role, lumps=0, amp=0.0):
	mid = NECK.mean(0)
	pts = []
	for i, q in enumerate(NECK):
		out = Vector((q[0] - mid[0], q[1] - mid[1], 0)).normalized()
		pts.append(Vector(q) + out * radius * 0.45 * (1 + amp * math.sin(TAU * i / len(NECK) * lumps)) + Vector((0, 0, radius * 0.2)))
	p.tube(pts, radius, role, dress_top.at, True, 8)


# Cloth over her shoulders, front to back: from `inner` out to the armhole, both edges cut clean.
def shoulders(p, role, inner, edge=None, low=1.165, gap=0.0045):
	for s in (1, -1):
		rows = []
		for i in range(31):
			t = i / 30
			b = -math.pi / 2 + 0.42 + (math.pi - 0.42) * t   # from the yoke in front, up and over, to straight behind
			row, last = [], None
			for c in range(9):
				x = inner(t) + (0.112 - inner(t)) * c / 8
				d = Vector((0, math.sin(b), math.cos(b)))
				mid = Vector((s * x, 0.010, low + 0.012 * c / 8))
				hit = DRESS_ON.tree.ray_cast(mid + d * 0.4, -d)
				if hit[0] is not None and (mid + d * 0.4 - hit[0]).length < 0.4:
					last = hit[0] + d * gap
				row.append(last.copy() if last else mid + d * 0.10)
				if hit[0] is None and last:
					row[-1].x = s * x
			rows.append(row)
		rows = np.array(rows)
		for _ in range(2):
			rows[1:-1] = (rows[:-2] + 2 * rows[1:-1] + rows[2:]) / 4
		p.sheet(rows, role, worn, False, 1, 2)
		if edge:
			p.tube(rows[:, 0], 0.0040, edge, worn, sides=6)


# A piece of cloth inside, across the armhole, so there is no looking in through it at the back of the other side.
def lining(p, role):
	for s in (1, -1):
		rows = []
		for i in range(13):
			z = 1.085 + 0.205 * i / 12
			ends = [DRESS_ON.tree.ray_cast(Vector((s * 0.076, y, z)), Vector((0, -math.copysign(1, y), 0)))[0] for y in (-0.4, 0.4)]
			if None in ends:
				continue
			y0, y1 = ends[0].y + 0.005, ends[1].y - 0.005
			rows.append([(s * 0.076, y0 + (y1 - y0) * k / 6, z) for k in range(7)])
		p.sheet(rows, role, dress_top.at, False, 1, 1)


# The line of stitching where a yoke meets what hangs from it, front and back.
def yoke_seam(p, row, weights):
	for back in (0, 1):
		run = [q for q in row if abs(math.atan2(q[0], -(q[1] - 0.004))) < 0.80] if not back else [q for q in row if abs(math.atan2(q[0], q[1] - 0.004)) < 0.80]
		left, right = [q for q in run if q[0] < 0], [q for q in run if q[0] >= 0]
		for side in (left, right):
			if len(side) > 2:
				p.tube(sorted(side, key=lambda q: q[0]), 0.0016, "main:plain", weights, sides=5)


SKIRT = np.array([P[i] for i in skirt_ids])
WAIST = 0.955


# The outline of her own skirt at height z, carried on below its hem.
def flare(a, z):
	if z >= HEM + 0.02:
		return reach(a, z, SKIRT, 0.03) if z < 0.93 else reach(a, 0.955, BODICE, 0.02)
	low = reach(a, HEM + 0.02, SKIRT, 0.03)
	return low + (HEM + 0.02 - z) * 0.30


FLARE = {}


def skirt_rows(z0, z1, rows, n=96, gap=0.004, shape=lambda a, t: 0.0, a0=0.0, a1=TAU):
	closed = a1 - a0 > TAU - 0.01
	out = []
	for i in range(rows + 1):
		t = i / rows
		z = z0 + (z1 - z0) * t
		r = []
		angles = [a0 + (a1 - a0) * c / (n if closed else n - 1) for c in range(n)]
		for a in angles:
			key = (round(a, 3), round(z, 3))
			if key not in FLARE:
				FLARE[key] = flare(a, z)
			r.append(FLARE[key])
		r = np.array(r)
		for _ in range(5):
			s = (np.roll(r, 1) + 2 * r + np.roll(r, -1)) / 4
			if not closed:
				s[0], s[-1] = r[0], r[-1]
			r = s
		out.append([polar(a, x + gap + shape(a, t), z) for a, x in zip(angles, r)])
	return out


def above(rows):   # how far out a lower skirt is at (a, z), so that nothing of it comes through the one over it
	under = [[(math.hypot(q[0], q[1] - 0.004), q[2]) for q in row] for row in rows]
	n = len(rows[0])

	def over(a, z):
		c = (a % TAU) / TAU * n
		best = []
		for k in (int(c) % n, (int(c) + 1) % n):
			line = [row[k] for row in under]
			at_ = next((m for m in range(len(line) - 1) if line[m + 1][1] <= z), len(line) - 2)
			(r0, z0), (r1, z1) = line[at_], line[at_ + 1]
			best.append(r0 + (r1 - r0) * min(max((z0 - z) / max(z0 - z1, 1e-6), 0), 1))
		return max(best)
	return over


def hem_band(p, row, role, tall=0.018, out=0.004, closed=True, weights=hung):
	def shift(q, dz):
		k = 1 + out / max(math.hypot(q[0], q[1]), 1e-6)
		return (q[0] * k, q[1] * k, q[2] + dz)
	p.sheet([[shift(q, tall) for q in row], [shift(q, -0.002) for q in row]], role, weights, closed, 10, 1)


# Loose cloth below the waist that has to go where her legs go: each half with its own leg, the
# middle with both, bending a little less than the knee does.
HIP_Z, KNEE_Z = bone("J_Bip_L_UpperLeg").z, bone("J_Bip_L_LowerLeg").z


def strided(p, bend=1.0, blend=0.11):
	t = ease((0.93 - p[2]) / 0.17)
	left = ease((p[0] + blend) / (2 * blend))
	low = ease((KNEE_Z + 0.09 - p[2]) / 0.18) * bend
	out = {b: w * (1 - t) for b, w in hung(p).items()} if t < 1 else {}
	for s, k in (("L", left), ("R", 1 - left)):
		for b, w in ((f"J_Bip_{s}_UpperLeg", 1 - low), (f"J_Bip_{s}_LowerLeg", low)):
			out[b] = out.get(b, 0) + w * k * t
	return out


def close(p):
	return strided(p, 1.0, 0.065)


def robed(p):
	return upper.at(p) if p[2] > 0.95 else strided(p)


# ---- skirts -----------------------------------------------------------------------------------

def below(p):
	return p[2] < 0.955


p = Piece("skirt_plain")
p.copy(DRESS, 0.0, "main:own_dress", below, True, True)
p.done()

p = Piece("skirt_stars")
p.copy(DRESS, 0.0, "main:own_dress", below, True, True)
rows = skirt_rows(0.80, HEM - 0.004, 6, gap=0.006)
p.sheet(rows, "main:stars", hung, True, 5, 1)
hem_band(p, rows[-1], "gold:plain", 0.014)
p.done()

p = Piece("skirt_tiers")
wave = lambda k, amp, n: lambda a, t: amp * t * t * (math.sin(a * n + k) + 0.4 * math.sin(a * (n + 7) + k * 2)) + 0.012 * t
for k, (z0, z1, role) in enumerate([(0.74, 0.565, "main:folds"), (0.86, 0.67, "trim:folds"), (WAIST, 0.785, "main:folds")]):
	rows = skirt_rows(z0, z1, 8, 128, 0.002 + k * 0.010, wave(k * 1.7, 0.010, 19))
	p.sheet(rows, role, hung, True, 4, 1)
	hem_band(p, rows[-1], "trim:lace" if k != 1 else "main:lace", 0.020, 0.003)
p.done()

p = Piece("skirt_petals")
p.copy(DRESS, -0.004, "trim:own_dress", below, True, True)
for layer, (count, low, gap, role) in enumerate([(9, 0.555, 0.012, "trim:petal"), (9, 0.63, 0.028, "main:petal")]):
	for c in range(count):
		mid = TAU * (c + 0.5 * layer) / count
		rows = []
		for i in range(11):
			t = i / 10
			wide = (0.40 + 0.10 * math.sin(t * math.pi)) * (1 - max(t - 0.62, 0) ** 2 * 6.6)
			z = WAIST + (low - WAIST) * t
			row = []
			for s in range(9):
				u = s / 8 * 2 - 1
				a = mid + u * wide
				zz = z + 0.030 * abs(u) ** 2 * t
				r = flare(a % TAU, max(zz, 0.5)) + gap + 0.010 * (1 - u * u) + 0.020 * t * t
				row.append(polar(a, r, zz))
			rows.append(row)
		p.sheet(rows, role, hung, False, 1, 1)
p.done()

p = Piece("skirt_pleats")
fold = lambda a, t: 0.011 * (0.25 + 0.75 * t) * (abs(((a * 28 / TAU) % 1) * 2 - 1) - 0.5) * 2
rows = skirt_rows(WAIST, 0.60, 9, 224, 0.012, fold)
p.sheet(rows, "main:plain", hung, True, 1, 1)
for z in (1, 2):
	hem_band(p, [tuple(a + (b - a) * (0.35 if z == 1 else 0.0) for a, b in zip(q1, q0)) for q1, q0 in zip(rows[-1], rows[-2])], "trim:plain", 0.012 if z == 1 else 0.006, 0.0025)
p.done()

p = Piece("skirt_train")
p.copy(DRESS, 0.0, "trim:own_dress", below, True, True)
rows = []
base = {}
for i in range(15):
	t = i / 14
	row = []
	for c in range(81):
		u = c / 80 * 2 - 1
		open_at = 0.30 + 0.34 * t
		a = math.pi + u * (math.pi - open_at)
		low = 0.30 + 0.34 * abs(u) ** 2.2
		z = WAIST + (low - WAIST) * t
		r = flare(a % TAU, max(z, 0.42)) + 0.010 + 0.012 * min(t * 5, 1) + 0.008 * t + 0.010 * t * math.sin(a * 15)
		row.append(polar(a, r, z))
	rows.append(row)
p.sheet(rows, "main:vines", hung, False, 4, 1)
hem_band(p, rows[-1], "gold:plain", 0.012, 0.003, False)
for c in (0, -1):
	p.tube([r[c] for r in rows], 0.0045, "gold:plain", hung, sides=6)
p.done()

# ---- bodice and tops --------------------------------------------------------------------------

p = Piece("top_tied")
p.copy(JACKET, 0.0, "main:own_jacket", own_uv=True)
p.done()

ARM_Y, ARM_Z = bone("J_Bip_L_UpperArm").y, bone("J_Bip_L_UpperArm").z


ELBOW = bone("J_Bip_L_LowerArm").x


# A sleeve along the arm: size(t) is its half-thickness, from x0 (inside the armhole) to x1. It creases under the
# arm, in the bend of the elbow and, with a cuff to hold it, above that; `gather`: how much is taken in at both ends.
def sleeve(p, x0, x1, size, role, folds=0, amp=0.0, rows=16, wide=2, tall=1, drop=lambda t: 0.0, weights=limb, held=False, gather=0.0, crease=1.0):
	last = {}
	rows = max(rows, round((x1 - x0) / 0.0085))
	n = 56 if gather else 40
	for s in (1, -1):
		grid = []
		for i in range(rows + 1):
			t = i / rows
			x = x0 + (x1 - x0) * t
			r = size(t)
			row = []
			for c in range(n):
				a = TAU * c / n * s
				b = TAU * c / n
				front = 0.5 - 0.5 * math.sin(a)
				k = r + amp * math.sin(b * folds) * math.sin(math.pi * min(t * 1.02, 1))
				k += crease * 0.0080 * math.exp(-((x - ELBOW) / 0.042) ** 2) * (0.25 + 0.75 * front) * max(math.sin((x - ELBOW) * 165 + 1.5 * math.cos(b) + s * 0.7), 0)
				k += crease * 0.0058 * math.exp(-((x - x0 - 0.075) / 0.045) ** 2) * max(math.sin(b * 4 + x * 75 + s), 0) * (0.4 + 0.6 * front)
				if held:
					k += crease * 0.0068 * math.exp(-((x1 - x) / 0.045) ** 2) * max(math.sin((x1 - x) * 190 + 1.7 * math.sin(b + 0.7 + s)), 0)
				if gather:
					k += gather * (math.exp(-(t / 0.22) ** 2) + math.exp(-((1 - t) / 0.24) ** 2)) * math.sin(b * 14 + 1.3 * math.sin(b * 3))
				up = 1.0 + (max(0.0575 / k - 1, 0.06) * ease(1 - t / 0.2) if t < 0.2 else 0)
				row.append((s * (x - (0.030 * (1 - t / 0.2) * -math.cos(a) if t < 0.2 else 0)), ARM_Y + math.sin(a) * k, ARM_Z + math.cos(a) * k * up - drop(t)))
			grid.append(row)
		c = np.mean(grid[0], axis=0)   # drawn in at the shoulder, so there is no looking down it
		p.sheet([[tuple(c + (np.array(q) - c) * 0.40 - np.array([s * 0.044, 0, 0.010])) for q in grid[0]]] + [[tuple(c + (np.array(q) - c) * 0.84 - np.array([s * 0.024, 0, 0.003])) for q in grid[0]]] + grid, role, weights, True, wide, tall)
		last[s] = grid[-1]
	return last


def cuff(p, x, r, wide, role, thick=0.005):
	for s in (1, -1):
		h = wide / 2
		rows = [[(s * (x + dx), ARM_Y + math.sin(TAU * c / 32 * s) * (r + dr), ARM_Z + math.cos(TAU * c / 32 * s) * (r + dr)) for c in range(32)] for dx, dr in ((-h + 0.002, -0.006), (-h, thick * 0.35), (-h + 0.0015, thick * 0.85), (-h + 0.004, thick), (h - 0.004, thick), (h - 0.0015, thick * 0.85), (h, thick * 0.35), (h - 0.002, -0.006))]
		p.sheet(rows, role, limb, True, 6, 1)


def neck_ring(p, radius, role, z=1.300, lift=0.012, lumps=0, amp=0.0, back=0.0):
	pts = []
	for i in range(48):
		a = TAU * i / 48
		r = 0.058 + 0.014 * abs(math.sin(a))
		k = 1 + amp * math.sin(a * lumps) if lumps else 1
		pts.append((math.sin(a) * r * k, 0.022 - math.cos(a) * r * k, z - math.cos(a) * lift * (1 if math.cos(a) > 0 else 0.35) + (back if math.cos(a) < 0 else 0)))
	p.tube(pts, radius, role, chest, True)


def torso_rows(z0, z1, rows, gap, a0=0.0, a1=TAU, n=72, cloud=BODICE):
	out = []
	for i in range(rows + 1):
		z = z0 + (z1 - z0) * i / rows
		angles, r = ringed(z, gap(z) if callable(gap) else gap, a0, a1, n, cloud)
		out.append([polar(a, x, z) for a, x in zip(angles, r)])
	return out


# A band round her with its upper edge turned in to her, so there is no looking down behind it.
def lidded(z0, z1, rows, gap, tuck=None):
	body_ = torso_rows(z0, z1, rows, gap)
	inside = torso_rows(z0 - 0.003, z0 - 0.003, 1, -0.010 if tuck is None else tuck)[0]
	rim = [tuple(np.array(q) * 0.80 + np.array(w) * 0.20 + np.array([0, 0, 0.0025])) for q, w in zip(body_[0], inside)]
	return [inside, rim] + body_


p = Piece("bodice")
p.copy(DRESS, 0.0, "trim:own_dress", lambda q: q[2] >= 0.955, True, True)
p.sheet(lidded(1.062, 0.938, 7, lambda z: 0.005 + 0.005 * ease((1.03 - z) / 0.04)), "trim:plain", worn, True, 1, 1)
p.done()


def corset(p, role, lace):
	rows = torso_rows(1.095, 0.937, 8, 0.016)
	p.sheet(lidded(1.095, 0.937, 8, 0.016), role, worn, True, 6, 1)
	hem_band(p, rows[0], "gold:plain", 0.004, 0.003, True, worn)
	hem_band(p, rows[-1], "gold:plain", 0.006, 0.003, True, worn)
	for i in range(4):
		z = 1.075 - i * 0.034
		w = 0.018
		for s in (1, -1):
			a = [polar(math.atan2(x, 0.09), reach(0, zz, BODICE) + 0.022, zz) for x, zz in ((-w * s, z), (0, z - 0.017), (w * s, z - 0.034))]
			p.tube(a, 0.0028, lace, worn, sides=5)


p = Piece("top_puff")
puff = lambda t: 0.045 + 0.026 * math.sin(math.pi * min(t * 1.08, 1)) ** 0.8 - 0.002 * t
sleeve(p, 0.082, 0.375, puff, "main:folds", gather=0.0034, crease=0.7)
cuff(p, 0.378, 0.046, 0.026, "trim:lace")
corset(p, "main:diamonds", "gold:plain")
piping(p, 0.0042, "main:lace", 24, 0.5)
p.done()

p = Piece("top_bell")
bell = lambda t: 0.045 - 0.006 * min(t / 0.45, 1) + (0.052 * ((t - 0.45) / 0.55) ** 1.6 if t > 0.45 else 0)
ends = sleeve(p, 0.082, 0.515, bell, "main:folds", 5, 0.002, 20)
for s in (1, -1):
	p.tube(ends[s], 0.005, "gold:plain", limb, True, 6)
rows = []
for i in range(9):   # a pointed mantle over the shoulders
	t = i / 8
	row = []
	for c in range(72):
		a = TAU * c / 72
		point = 0.055 * max(math.cos(a * 2), 0) * t * t
		wide = 0.060 + 0.012 * abs(math.sin(a)) + t * (0.075 + 0.055 * abs(math.sin(a)) ** 1.5)
		z = 1.302 + 0.010 * -math.cos(a) - 0.030 * t - (0.085 * t * t) * (0.35 + 0.65 * abs(math.cos(a))) - point
		hold = reach(a, z, BODICE, 0.02) + 0.016 + 0.014 * max(math.cos(a), 0) if z < 1.25 else 0
		x, y = math.sin(a) * max(wide, hold if abs(math.sin(a)) < 0.8 else 0), 0.018 - math.cos(a) * max(wide * 0.92, hold)
		hit = DRESS_ON.tree.ray_cast(Vector((x, y, 1.6)), Vector((0, 0, -1)))[0]
		row.append((x, y, max(z, hit.z + 0.008) if hit and t < 0.5 else z))
	rows.append(row)
mantle = lambda q: {"J_Bip_C_UpperChest": 1 - min(max((abs(q[0]) - 0.07) / 0.09, 0), 1) * 0.55, ("J_Bip_L_Shoulder" if q[0] > 0 else "J_Bip_R_Shoulder"): min(max((abs(q[0]) - 0.07) / 0.09, 0), 1) * 0.55}
p.sheet(rows, "main:stars", mantle, True, 4, 1)
p.tube(rows[-1], 0.0045, "gold:plain", mantle, True, 6)
neck_ring(p, 0.013, "trim:plain", 1.300, 0.012)
p.star((0, rows[2][0][1] - 0.012, rows[2][0][2] - 0.004), 0.020, (0, -1, 0.2), "gold:plain", chest)
p.done()

p = Piece("top_vest")
p.copy(DRESS, 0.0030, "main:plain", lambda q: 1.06 < q[2] < 1.32 and abs(q[0]) > 0.070, middle=True)   # what shows under the arm
lining(p, "main:plain")
shoulders(p, "main:plain", lambda t: 0.058, "gold:plain")
sleeve(p, 0.082, 0.370, lambda t: 0.045 - 0.003 * t, "trim:folds", 6, 0.0015, held=True)
cuff(p, 0.368, 0.045, 0.034, "trim:plain", 0.007)
rows = []
for i in range(13):
	t = i / 12
	z = 1.235 - 0.300 * t
	gape = 0.55 * (1 - min(t / 0.62, 1)) ** 1.2 + 0.05 + (0.25 * max(t - 0.8, 0) / 0.2)
	angles, r = ringed(z, 0.013 + 0.005 * ease((1.09 - z) / 0.05), gape, TAU - gape, 72, BODICE)
	row = []
	for a, x in zip(angles, r):   # in at the armholes, over the shoulder blades
		side = abs(math.sin(a)) ** 6
		row.append(polar(a, min(x, 0.122) if z > 1.15 and abs(math.sin(a)) > 0.86 else settled(a, z, x), z - (0.045 * side * max(1 - t / 0.25, 0))))
	rows.append(row)
rows = creased(rows, waist=0.0025)
p.sheet(rows, "main:vines", worn, False, 5, 1)
for c in (0, -1):
	p.tube([r[c] for r in rows], 0.0045, "gold:plain", worn, sides=6)
p.tube(rows[-1], 0.004, "gold:plain", worn, sides=6)
for i in range(4):
	q = rows[14 + i * 2][0]
	p.ball((q[0] + 0.010, q[1] - 0.006, q[2]), 0.0065, "gold:plain", worn, seg=8)
piping(p, 0.0032, "trim:plain")
bow = (0, V_END.y - 0.006, V_END.z + 0.002)
for s in (1, -1):
	p.ball((s * 0.022, bow[1] - 0.004, bow[2]), 0.020, "main:plain", chest, (1.1, 0.45, 0.75))
	p.tube([(s * 0.004, bow[1] - 0.004, bow[2]), (s * 0.014, bow[1] - 0.008, bow[2] - 0.035), (s * 0.018, bow[1] - 0.006, bow[2] - 0.065)], 0.007, "main:plain", chest, flat=0.5)
p.ball((bow[0], bow[1] - 0.008, bow[2]), 0.009, "gold:plain", chest)
p.done()

p = Piece("top_coat")
p.copy(DRESS, 0.0030, "main:plain", lambda q: 1.17 < q[2] < 1.335 and q[1] > 0.045, middle=True)
p.copy(DRESS, 0.0030, "main:plain", lambda q: 1.06 < q[2] < 1.32 and abs(q[0]) > 0.070, middle=True)   # what shows under the arm
lining(p, "main:plain")
shoulders(p, "main:plain", lambda t: 0.050)
ends = sleeve(p, 0.082, 0.505, lambda t: 0.048 - 0.007 * t, "main:folds", 6, 0.0012, 18)
fur = lambda q, r: None


def fluffy(p, ring, radius, role, weights):
	p.tube(ring, radius, role, weights, True, 7)
	for i, q in enumerate(ring):
		if i % 2 == 0:
			p.ball(q, radius * 1.18, role, weights, seg=8)


for s in (1, -1):
	fluffy(p, [ends[s][i] for i in range(0, 40, 2)], 0.013, "trim:fur", limb)
rows = []
for i in range(19):
	t = i / 18
	z = 1.255 - 0.735 * t
	gape = 0.34 * (1 - min(t / 0.30, 1)) + 0.10 + 0.40 * max(t - 0.42, 0)
	a0, a1 = gape, TAU - gape
	if z > 0.95:
		angles, r = ringed(z, 0.016 + 0.008 * max(1 - abs(z - 0.965) / 0.07, 0), a0, a1, 81, BODICE)
		r = [min(x, 0.130) if z > 1.15 and abs(math.sin(a)) > 0.86 else settled(a, z, x) for a, x in zip(angles, r)]
	else:
		angles = [a0 + (a1 - a0) * c / 80 for c in range(81)]
		r = [flare(a % TAU, z) + 0.014 + 0.036 * min((0.95 - z) / 0.10, 1) + 0.004 * math.sin(a * 13) * t for a in angles]
	rows.append([polar(a, x, z) for a, x in zip(angles, r)])
rows = creased(rows, waist=0.003)
p.sheet(rows, "main:diamonds", worn, False, 5, 1)
for c in (0, -1):
	p.tube([r[c] for r in rows], 0.007, "trim:fur", worn, sides=7)
fluffy(p, rows[-1][::3], 0.012, "trim:fur", worn) if False else p.tube(rows[-1], 0.010, "trim:fur", worn, sides=7)
collar = []
for q in NECK[::3]:
	out = Vector((q[0], q[1] - 0.012, 0)).normalized()
	collar.append(tuple(Vector(q) + out * 0.014 + Vector((0, 0, 0.004))))
fluffy(p, collar, 0.016, "trim:fur", chest)
for i in range(3):
	z = 1.075 - i * 0.045
	w = reach(0, z, BODICE) + 0.018
	p.tube([(-0.032, -w + 0.010, z), (0, -w, z - 0.004), (0.032, -w + 0.010, z)], 0.0035, "gold:plain", worn, sides=6)
	for s in (1, -1):
		p.ball((s * 0.033, -w + 0.010, z), 0.0075, "gold:plain", worn, seg=8)
p.done()

# ---- trousers and long things -------------------------------------------------------------------
LEGS = np.array([P[i] for k in (SKIN, TIGHTS) for i in part[k] if P[i][2] < 1.03 and abs(P[i][0]) < 0.25])
SIDE = {s: Cloth([SKIN, TIGHTS], lambda q, s=s: q[0] * s > -0.012 and q[2] < 1.04 and abs(q[0]) < 0.25) for s in (1, -1)}


def leg_axis(s, z):
	side = "L" if s > 0 else "R"
	a, b, c = (bone(f"J_Bip_{side}_{n}") for n in ("UpperLeg", "LowerLeg", "Foot"))
	hi, lo = (a, b) if z > b.z else (b, c)
	k = min(max((hi.z - z) / (hi.z - lo.z), 0), 1)
	return hi.lerp(lo, k)


# One trouser leg as a tube from the waist to z1. Above the fork it is half her hips.
def leg_rows(s, z0, z1, rows, room, n=56):
	cloud = LEGS[LEGS[:, 0] * s > -0.004]
	out = []
	for i in range(rows + 1):
		z = z0 + (z1 - z0) * i / rows
		c = leg_axis(s, z)
		local = cloud - np.array([c.x, c.y, 0])
		angles = [TAU * k / n for k in range(n)]
		r = np.array([reach(a, z, local, 0.018) for a in angles])
		for _ in range(3):
			r = np.maximum((np.roll(r, 1) + 2 * r + np.roll(r, -1)) / 4, r - 0.003)
		row = []
		for a, x in zip(angles, r):
			inner = -math.sin(a) * s
			k = x + room(z, a) * (1 - 0.45 * max(inner, 0) * (z < 0.84))
			px = c.x + math.sin(a) * k
			row.append((s * max(px * s, 0.0015), c.y - math.cos(a) * k, z))
		out.append(row)
	return out


def trousers(p, z1, rows, room, role="main:folds", wide=2, tall=1):
	ends = {}
	for s in (1, -1):
		grid = leg_rows(s, WAIST + 0.004, z1, rows, room)
		p.sheet(grid, role, SIDE[s].at, True, wide, tall)
		ends[s] = grid[-1]
	return ends


def round_leg(p, s, z0, z1, gap, role, bulge=0.004):
	rows = [leg_rows(s, z, z - 0.001, 1, lambda *_: g, 40)[0] for z, g in ((z0, gap - 0.004), (z0 - 0.004, gap + bulge), (z1 + 0.004, gap + bulge), (z1, gap - 0.004))]
	p.sheet(rows, role, SIDE[s].at, True, 6, 1)


p = Piece("legs_breeches")
trousers(p, 0.372, 26, lambda z, a: 0.0045 + 0.008 * math.sin(math.pi * min(max((z - 0.43) / 0.50, 0), 1)) ** 1.2, "main:plain")
for s in (1, -1):
	round_leg(p, s, 0.392, 0.366, 0.0035, "trim:plain", 0.002)
	for k in range(3):
		z = 0.50 - k * 0.036
		row = leg_rows(s, z, z - 0.001, 1, lambda *_: 0.013, 40)[0]
		p.ball(row[10 if s > 0 else 30], 0.0065, "gold:plain", SIDE[s].at, seg=8)
p.done()

p = Piece("legs_wide")
ends = trousers(p, 0.055, 30, lambda z, a: 0.005 + 0.072 * min(max((0.90 - z) / 0.84, 0), 1) ** 1.15 + 0.006 * math.sin(a * 9) * min(max((0.86 - z) / 0.5, 0), 1), wide=3)
for s in (1, -1):
	c = leg_axis(s, 0.06)
	p.sheet([[(c.x + (q[0] - c.x) * k, c.y + (q[1] - c.y) * k, z) for q in ends[s]] for z, k in ((0.090, 1.012), (0.054, 1.030))], "trim:diamonds", SIDE[s].at, True, 3, 1)
p.done()

p = Piece("legs_balloon")
trousers(p, 0.235, 30, lambda z, a: 0.005 + (0.066 + 0.008 * math.sin(a * 11)) * math.sin(math.pi * min(max((0.925 - z) / 0.69, 0), 1)) ** 0.75, wide=3)
for s in (1, -1):
	round_leg(p, s, 0.246, 0.212, 0.011, "gold:plain", 0.003)
rows = torso_rows(0.962, 0.900, 4, 0.013, cloud=CLOTHED)
rows = [[polar(a, reach(a, z, LEGS, 0.02) + 0.018, z) for a in [TAU * k / 72 for k in range(72)]] for z in (0.950, 0.930, 0.905, 0.885)]
p.sheet(rows, "trim:stripes", hung, True, 2, 0.4)
tail = [polar(0.75, reach(0.75, max(z, 0.62), LEGS) + g, z) for z, g in ((0.915, 0.022), (0.86, 0.050), (0.78, 0.066), (0.70, 0.072), (0.63, 0.074))]
for d in (0, 0.028):
	p.tube([(q[0] - d, q[1] - d * 0.2, q[2] + d * 0.8) for q in tail], lambda t: 0.008 + 0.012 * t, "trim:stripes", lambda q: SIDE[1].at((max(q[0], 0.02), q[1], q[2])), sides=7)
p.ball(tail[0], 0.017, "trim:plain", hung, (1.2, 0.8, 1))
p.done()

p = Piece("legs_shorts")
trousers(p, 0.690, 16, lambda z, a: 0.005 + (0.046 + 0.007 * math.sin(a * 10)) * math.sin(math.pi * min(max((0.945 - z) / 0.27, 0), 1)) ** 0.7, "main:stripes", 1, 0.0)
for s in (1, -1):
	round_leg(p, s, 0.700, 0.668, 0.010, "trim:plain", 0.004)
p.done()

p = Piece("skirt_long")
slim = lambda k: lambda a, t: -k * max(HEM + 0.02 - (WAIST + (0.075 - WAIST) * t), 0)
rows = skirt_rows(WAIST, 0.075, 26, 128, 0.006, lambda a, t: slim(0.17)(a, t) + 0.015 * t * math.sin(a * 14))
p.sheet(rows, "main:vines", strided, True, 5, 1)
hem_band(p, rows[-1], "gold:plain", 0.012, 0.003, True, strided)
low = rows[17]
hem_band(p, low, "trim:lace", 0.020, 0.004, True, strided)
p.done()

p = Piece("skirt_gown")
for k, (z0, z1, role) in enumerate([(0.34, 0.070, "trim:folds"), (0.52, 0.225, "main:folds"), (0.70, 0.390, "trim:folds"), (WAIST, 0.560, "main:stars")]):
	at = lambda t, z0=z0, z1=z1: -0.11 * max(HEM + 0.02 - (z0 + (z1 - z0) * t), 0)
	rows = skirt_rows(z0, z1, 12, 144, 0.004 + 0.012 * k, lambda a, t, k=k, at=at: at(t) + 0.016 * t * t * (math.sin(a * 17 + k * 1.9) + 0.4 * math.sin(a * 25 + k)) + 0.010 * t)
	p.sheet(rows, role, strided, True, 5, 1)
	hem_band(p, rows[-1], "gold:plain" if k == 3 else ("main:lace" if k % 2 == 0 else "trim:lace"), 0.016, 0.003, True, strided)
p.done()

# One long fall of cloth to the ground, with petals laid over it from the waist, and flowers where they end.
p = Piece("skirt_bloom")
at = lambda t: -0.11 * max(HEM + 0.02 - (WAIST + (0.070 - WAIST) * t), 0)
rows = skirt_rows(WAIST, 0.070, 22, 144, 0.004, lambda a, t: at(t) + 0.016 * t * t * (math.sin(a * 13) + 0.4 * math.sin(a * 21 + 1)) + 0.012 * t)
p.sheet(rows, "trim:folds", strided, True, 5, 2)
hem_band(p, rows[-1], "main:lace", 0.022, 0.003, True, strided)
for layer, (count, low, gap, role) in enumerate([(8, 0.215, 0.012, "main:petal"), (8, 0.330, 0.026, "trim:petal"), (8, 0.470, 0.040, "main:petal")]):
	for c in range(count):
		mid = TAU * (c + 0.5 * layer) / count
		rows = []
		for i in range(15):
			t = i / 14
			wide = (0.42 + 0.10 * math.sin(t * math.pi)) * (1 - max(t - 0.62, 0) ** 2 * 6.6)
			z = WAIST + (low - WAIST) * t
			row = []
			for s in range(9):
				u = s / 8 * 2 - 1
				a = mid + u * wide
				zz = z + 0.034 * abs(u) ** 2 * t
				r = flare(a % TAU, max(zz, 0.42)) - 0.11 * max(HEM + 0.02 - zz, 0) + gap + 0.012 * (1 - u * u) + 0.026 * t * t
				row.append(polar(a, r, zz))
			rows.append(row)
		p.sheet(rows, role, strided, False, 1, 1)
		q = Vector(rows[-1][4])
		out = Vector((q.x, q.y, 0)).normalized()
		for k in range(5):
			b = TAU * k / 5
			side = out.cross(Vector((0, 0, 1)))
			p.ball(q + out * 0.010 + (side * math.cos(b) + Vector((0, 0, 1)) * math.sin(b)) * 0.013, 0.010, "trim:plain" if layer != 1 else "main:plain", strided, (1, 1, 1), 7)
		p.ball(q + out * 0.017, 0.008, "gold:plain", strided, seg=7)
p.done()

# What the great tree gave: leaves from the waist to the ground, each with a gold vein.
p = Piece("skirt_leaf")
at = lambda t: -0.11 * max(HEM + 0.02 - (WAIST + (0.066 - WAIST) * t), 0)
rows = skirt_rows(WAIST, 0.066, 22, 144, 0.004, lambda a, t: at(t) + 0.016 * t * t * (math.sin(a * 10) + 0.4 * math.sin(a * 17 + 1)) + 0.012 * t)
p.sheet(rows, "trim:folds", strided, True, 5, 2)
hem_band(p, rows[-1], "gold:plain", 0.012, 0.003, True, strided)
for layer in range(6):
	count, low = 11 + layer, 0.80 - 0.125 * layer
	for c in range(count):
		mid = TAU * (c + 0.5 * (layer % 2)) / count
		rows, vein = [], []
		for i in range(11):
			t = i / 10
			wide = 0.40 * math.sin(math.pi * (0.10 + 0.90 * t) ** 0.75) * (11 / count) + 0.004
			z = min(low + 0.185 - 0.245 * t, WAIST)
			r = flare(mid % TAU, max(z, 0.42)) - 0.11 * max(HEM + 0.02 - z, 0) + 0.010 + 0.004 * (5 - layer) + 0.030 * t * t
			rows.append([polar(mid + u * wide, r + 0.012 * (1 - u * u), z + 0.018 * u * u * t) for u in (-1, -0.6, -0.25, 0, 0.25, 0.6, 1)])
			vein.append(polar(mid, r + 0.0145, z))
		p.sheet(rows, "main:petal" if (c + layer) % 3 else "trim:petal", strided, False, 1, 1)
		p.tube(vein[1:], 0.0022, "gold:plain", strided, sides=5)
p.done()

# An engineer's idea of a gown: two skirts, the upper one cut in scallops and edged in brass, a cog like a
# daisy at every point, and pockets.
p = Piece("skirt_quince")
at = lambda t: -0.11 * max(HEM + 0.02 - (WAIST + (0.068 - WAIST) * t), 0)
rows = skirt_rows(WAIST, 0.068, 22, 144, 0.004, lambda a, t: at(t) + 0.015 * t * t * (math.sin(a * 12) + 0.4 * math.sin(a * 19 + 1)) + 0.012 * t)
p.sheet(rows, "trim:folds", strided, True, 5, 2)
hem_band(p, rows[-1], "main:lace", 0.020, 0.003, True, strided)
over = above(rows)
rows = []
for i in range(19):
	t = i / 18
	row = []
	for c in range(144):
		a = TAU * c / 144
		dip = abs(math.sin(a * 4))
		low = 0.375 - 0.105 * dip ** 0.7
		z = WAIST + (low - WAIST) * t
		r = over(a, z) + 0.006 + 0.012 * min(t * 4, 1) + 0.007 * t * (1 + math.sin(a * 16 + 0.8)) + 0.016 * t * t
		row.append(polar(a, r, z))
	rows.append(row)
p.sheet(rows, "main:folds", strided, True, 4, 1)
p.tube(rows[-1], 0.0048, "gold:plain", strided, True, 6)
for k in range(8):   # where the scallops meet
	q = Vector(rows[-1][(k * 18) % 144])
	out = Vector((q.x, q.y, 0)).normalized()
	side = out.cross(Vector((0, 0, 1)))
	for j in range(9):
		b = TAU * j / 9
		p.ball(q + out * 0.012 + (side * math.cos(b) + Vector((0, 0, 1)) * math.sin(b)) * 0.021, 0.0085, "gold:plain", strided, (1, 1, 1), 7)
	p.ball(q + out * 0.016, 0.013, "trim:plain", strided, seg=8)
	for s in (-1, 1):
		p.tube([q + out * 0.012, q + out * 0.016 + side * 0.012 * s + Vector((0, 0, -0.045)), q + out * 0.012 + side * 0.026 * s + Vector((0, 0, -0.095))], 0.0045, "trim:plain", strided, sides=6)
for mid, z0 in [(m, z) for m in (0.55, math.pi - 0.55, -0.62, math.pi + 0.62) for z in (0.80,)] + [(0.95, 0.60), (math.pi - 0.95, 0.60)]:   # pockets
	rows, mouth = [], []
	for i in range(9):
		t = i / 8
		row = []
		for s in range(9):
			u = s / 8 * 2 - 1
			z = z0 + 0.012 * u * u - (0.115 * (1 - 0.35 * u ** 4)) * t
			r = over(mid + u * 0.20, z) + 0.034 + 0.015 * math.sin(math.pi * min(t + 0.15, 1)) * (1 - u * u)
			row.append(polar(mid + u * 0.20, r, z))
		rows.append(row)
	p.sheet(rows, "trim:plain", strided, False, 1, 1)
	p.tube(rows[0], 0.0045, "gold:plain", strided, sides=6)
	p.ball(Vector(rows[2][4]) * 1.0, 0.0085, "gold:plain", strided, seg=8)
p.done()

# A night gown in the old sense: a sky, from the waist to the ground, cut in points and hung with small lights.
p = Piece("skirt_dusk")
at = lambda t: -0.11 * max(HEM + 0.02 - (WAIST + (0.066 - WAIST) * t), 0)
rows = skirt_rows(WAIST, 0.066, 22, 144, 0.004, lambda a, t: at(t) + 0.018 * t * t * (math.sin(a * 11) + 0.4 * math.sin(a * 19 + 1)) + 0.012 * t)
p.sheet(rows, "main:stars", strided, True, 4, 3)
hem_band(p, rows[-1], "glow:plain", 0.012, 0.003, True, strided)
over = above(rows)
rows = []
for i in range(17):
	t = i / 16
	row = []
	for c in range(144):
		a = TAU * c / 144
		low = 0.40 + 0.085 * abs(((a * 9 / TAU) % 1) * 2 - 1)
		z = WAIST + (low - WAIST) * t
		r = over(a, z) + 0.006 + 0.012 * min(t * 4, 1) + 0.007 * t * (1 + math.sin(a * 9 + 1.5)) + 0.016 * t * t
		row.append(polar(a, r, z))
	rows.append(row)
p.sheet(rows, "trim:folds", strided, True, 4, 1)
p.tube(rows[-1], 0.0045, "gold:plain", strided, True, 6)
for k in range(9):
	q = Vector(rows[-1][int((k + 0.0) * 16 + 8) % 144])
	p.star(q + Vector((q.x, q.y, 0)).normalized() * 0.006 + Vector((0, 0, -0.020)), 0.019, Vector((q.x, q.y, 0)).normalized(), "glow:plain", strided)
p.done()

# For riding anything at all: a long coat-skirt over breeches, open down the front, laid with scales from
# the hips to the hem, each a little longer than the last.
p = Piece("skirt_rider")
trousers(p, 0.372, 26, lambda z, a: 0.0045 + 0.007 * math.sin(math.pi * min(max((z - 0.43) / 0.50, 0), 1)) ** 1.2, "trim:plain")
def tail(u, t, more=0.0):
	open_at = 0.20 + 0.62 * t
	a = math.pi + u * (math.pi - open_at)
	low = 0.200 + 0.30 * abs(u) ** 2.6
	z = WAIST + (low - WAIST) * t
	r = flare(a % TAU, max(z, 0.42)) - 0.05 * max(HEM + 0.02 - z, 0) + 0.014 + 0.014 * min(t * 5, 1) + 0.016 * t + 0.011 * t * math.sin(a * 9) + more
	return polar(a, r, z)
rows = [[tail(c / 80 * 2 - 1, i / 20) for c in range(81)] for i in range(21)]
p.sheet(rows, "main:folds", strided, False, 4, 1)
hem_band(p, rows[-1], "gold:plain", 0.012, 0.003, False, strided)
for c in (0, -1):
	p.tube([r[c] for r in rows], 0.0048, "gold:plain", strided, sides=6)
for ring in range(7):
	t0 = 0.10 + ring * 0.118
	count = 17 + ring
	for k in range(count):
		mid = (k + 0.5 * (ring % 2) + 0.25) / (count - 0.25) * 2 - 1
		if abs(mid) > 0.97:
			continue
		scale = []
		for i in range(7):
			t = i / 6
			wide = 1.08 / count * (1 - max(t - 0.35, 0) ** 2 * 2.25)
			scale.append([tail(min(max(mid + (s / 4 * 2 - 1) * wide, -0.995), 0.995), t0 + t * 0.165, 0.004 + 0.007 * t * (1 - (s / 4 * 2 - 1) ** 2 * 0.5)) for s in range(5)])
		p.sheet(scale, "main:petal" if ring % 2 else "trim:petal", strided, False, 1, 1)
p.done()

# What a falling star would wear, if it were asked out: night at the waist and light at the hem, with three
# long trails wound round it from hip to ground, and a star at the end of each.
p = Piece("skirt_fall")
at = lambda t: -0.11 * max(HEM + 0.02 - (WAIST + (0.062 - WAIST) * t), 0)
rows = skirt_rows(WAIST, 0.062, 24, 144, 0.004, lambda a, t: at(t) + 0.020 * t * t * (math.sin(a * 9) + 0.4 * math.sin(a * 16 + 1)) + 0.016 * t)
p.sheet(rows[:15], "main:stars", strided, True, 4, 2)
p.sheet(rows[14:], "trim:stars", strided, True, 5, 1)
hem_band(p, rows[-1], "glow:plain", 0.014, 0.003, True, strided)
for k in range(3):
	path = []
	for i in range(34):
		t = i / 33
		a = TAU * k / 3 + 0.5 + 2.5 * t ** 0.9
		z = WAIST - 0.02 + (0.17 - WAIST) * t
		r = flare(a % TAU, max(z, 0.42)) - 0.11 * max(HEM + 0.02 - z, 0) + 0.018 + 0.034 * t
		path.append((a, r, z))
	band = []
	for a, r, z in path:
		t = (WAIST - 0.02 - z) / (WAIST - 0.17)
		wide = 0.018 + 0.060 * t
		band.append([polar(a, r + 0.004 * math.sin(s / 6 * math.pi), z + (s / 6 * 2 - 1) * wide) for s in range(7)])
	p.sheet(band, "trim:folds", strided, False, 1, 4)
	p.tube([b[6] for b in band], 0.0036, "gold:plain", strided, sides=6)
	p.tube([b[0] for b in band], 0.0036, "gold:plain", strided, sides=6)
	for i in range(6, 33, 5):
		q = Vector(band[i][3])
		out = Vector((q.x, q.y, 0)).normalized()
		p.star(q + out * 0.007, 0.010 + 0.012 * i / 33, out, "glow:plain", strided)
	q = Vector(band[-1][3])
	out = Vector((q.x, q.y, 0)).normalized()
	p.star(q + out * 0.012, 0.046, out, "gold:plain", strided)
p.done()

# A length of batik wound close round her, the end folded into narrow pleats down the front.
p = Piece("skirt_kain")


def wound(a, z):
	c = LEGS[np.abs(LEGS[:, 2] - z) < 0.02]
	ease_in = 0.014 * ease((0.95 - z) / 0.06)
	rx, ry, cy = np.abs(c[:, 0]).max() + 0.016 + ease_in, (c[:, 1].max() - c[:, 1].min()) / 2 + 0.018 + ease_in, (c[:, 1].max() + c[:, 1].min()) / 2
	if z < KNEE_Z:
		k = (KNEE_Z - z) / KNEE_Z
		rx, ry = max(rx, 0.150 + 0.010 * k), max(ry, 0.092 + 0.012 * k)
	return math.sin(a) * rx, cy - math.cos(a) * ry


def kain(z0, z1, n, a0, a1, cols, out=lambda a, t: 0.0):
	rows = []
	for i in range(n + 1):
		t = i / n
		z = z0 + (z1 - z0) * t
		row = []
		for c in range(cols):
			a = a0 + (a1 - a0) * c / (cols if a1 - a0 > 6.2 else cols - 1)
			x, y = wound(a, z)
			k = 1 + out(a, t) / max(math.hypot(x, y), 0.01)
			row.append((x * k, y * k, z))
		rows.append(row)
	for c in range(cols):   # ease the outline down its length
		for _ in range(4):
			for i in range(1, n):
				rows[i][c] = tuple((rows[i - 1][c][j] + 2 * rows[i][c][j] + rows[i + 1][c][j]) / 4 for j in range(2)) + (rows[i][c][2],)
	return rows


rows = kain(WAIST, 0.085, 28, 0, TAU, 96)
p.sheet(rows, "main:kawung", close, True, 5, 5)
hem_band(p, rows[-1], "trim:plain", 0.022, 0.002, True, close)
rows = kain(WAIST - 0.004, 0.070, 28, -0.62, 0.22, 33, lambda a, t: 0.008 + 0.006 * (abs((((a + 0.62) / 0.84 * 6) % 1) * 2 - 1)) + 0.006 * t)
p.sheet(rows, "main:kawung", close, False, 1.6, 5)
p.tube([r[-1] for r in rows], 0.0035, "gold:plain", close, sides=5)
p.tube(rows[-1], 0.0035, "gold:plain", close, sides=5)
p.done()

# ---- more tops ----------------------------------------------------------------------------------


# Cloth from the shoulders down, open at the front by gape(t) and ending at low(a).
def robe_rows(top, low, n, gape, gap=0.014, swing=0.036, slope=0.0, wave=lambda a, t: 0.0, cols=81, narrow=0.0):
	out = []
	for i in range(n + 1):
		t = i / n
		g = gape(t)
		angles = [g + (TAU - 2 * g) * c / (cols - 1) for c in range(cols)]
		zs = [top + (low(a) - top) * t for a in angles]
		r = []
		for a, z in zip(angles, zs):
			side = abs(math.sin(a))
			if z > 0.95:
				x = reach(a, z, BODICE) + gap + 0.010 * ease(1 - abs(z - 0.965) / 0.07)
				if side > 0.86 and z > 1.15:
					x = min(x, 0.126)
				else:
					x = settled(a, z, x)
			else:
				x = flare(a % TAU, z) + gap + 0.010 * ease(1 - abs(z - 0.965) / 0.07) + swing * min((0.95 - z) / 0.10, 1) - slope * max(HEM + 0.02 - z, 0)
				if narrow:
					x = min(x, max(reach(a, z, LEGS), reach(a, 0.90, LEGS)) + narrow)
				if z > 0.915:
					x = max(x, reach(a, max(z, 0.936), BODICE) + gap + 0.008)
			r.append(x + wave(a, t))
		r = np.array(r)
		for _ in range(4):
			q = (np.roll(r, 1) + 2 * r + np.roll(r, -1)) / 4
			q[0], q[-1] = r[0], r[-1]
			r = np.maximum(q, r - 0.004)
		out.append([polar(a, x, z - 0.040 * abs(math.sin(a)) ** 6 * max(1 - t * n / 4, 0)) for a, x, z in zip(angles, r, zs)])
	return out


def edged(p, rows, role, radius, weights, sides=6):
	for c in (0, -1):
		p.tube([r[c] for r in rows], radius, role, weights, sides=sides)
	p.tube(rows[-1], radius, role, weights, sides=sides)


def sash(p, role, z0=1.010, z1=0.930, gap=0.034, wide=6):
	p.sheet(lidded(z0, z1, 4, gap), role, worn, True, wide, 1)


p = Piece("top_shirt")
bishop = lambda t: 0.044 + 0.017 * math.sin(math.pi * min(max((t - 0.30) / 0.74, 0), 1)) ** 1.1 - 0.003 * t
sleeve(p, 0.082, 0.488, bishop, "main:folds", 8, 0.002, 22, held=True)
cuff(p, 0.500, 0.039, 0.040, "trim:plain", 0.006)
rows = robe_rows(1.240, lambda a: 0.938, 12, lambda t: 0.012, 0.016, wave=lambda a, t: 0.004 * math.sin(a * 16) * math.sin(math.pi * t))
rows = creased(rows)
p.sheet(rows, "main:folds", worn, False, 3, 1)
yoke_seam(p, rows[0], worn)
for c in (0, -1):
	p.tube([r[c] for r in rows], 0.0040, "main:plain", worn, sides=6)
for k in range(2, 21, 3):
	q = (np.array(rows[k][0]) + np.array(rows[k][-1])) / 2
	p.ball((0, q[1] - 0.0045, q[2]), 0.0062, "trim:plain", worn, (1, 0.55, 1), 10)
collar = []   # turned down, with points
for i in range(6):
	t = i / 5
	row = []
	for c in range(49):
		a = 0.42 + (TAU - 0.84) * c / 48
		side = min(a, TAU - a)
		fall = 0.020 + 0.017 * math.exp(-((side - 0.42) / 0.34) ** 2)
		r = 0.058 + 0.016 * abs(math.sin(a)) + [0.0, 0.003, 0.009, 0.009 + fall * 0.35, 0.009 + fall * 0.7, 0.009 + fall][i]
		x, y = math.sin(a) * r, 0.022 - math.cos(a) * r
		hit = DRESS_ON.tree.ray_cast(Vector((x, y, 1.6)), Vector((0, 0, -1)))[0]
		low = hit.z if hit else ON_HER.tree.find_nearest(Vector((x, y, 1.30)))[0].z
		row.append((x, y, max(low, 1.262) + [0.001, 0.019, 0.022, 0.017, 0.012, 0.0075][i]))
	collar.append(row)
p.sheet(collar, "main:plain", upper.at, False, 2, 1)
p.tube(collar[-1], 0.0022, "main:plain", upper.at, sides=6)
sash(p, "trim:folds", gap=0.052)
q = polar(-0.95, reach(TAU - 0.95, 0.965, BODICE) + 0.040, 0.968)
p.ball(q, 0.019, "trim:plain", worn, (1, 0.8, 1.1))
for d in (0.0, 0.022):
	p.tube([q, polar(-1.05 - d * 4, reach(TAU - 1.05, 0.93, CLOTHED) + 0.062, 0.915), polar(-1.10 - d * 5, flare(TAU - 1.1, 0.84) + 0.052, 0.845 + d)], lambda t: 0.008 + 0.009 * t, "trim:folds", hung, sides=7)
p.done()

for cut in ("top_tunic", "top_tunic_slim"):   # the slim one is worn over trousers
	p = Piece(cut)
	slim_cut = cut.endswith("slim")
	sleeve(p, 0.082, 0.430, lambda t: 0.046 + 0.010 * t, "main:folds", 6, 0.0012, 18)
	cuff(p, 0.428, 0.057, 0.030, "trim:diamonds", 0.004)
	rows = robe_rows(1.245, lambda a: (0.745 if slim_cut else 0.700) - 0.050 * abs(math.cos(a)) ** 3, 26, lambda t: 0.22 * (1 - min(t / 0.30, 1)) + 0.012, 0.015, 0.030, wave=lambda a, t: 0.006 * math.sin(a * 12) * max(t - 0.5, 0) * 2, narrow=0.070 if slim_cut else 0.0)
	rows = creased(rows)
	p.sheet(rows, "main:vines", worn, False, 4, 1)
	yoke_seam(p, rows[0], worn)
	p.tube(rows[-1], 0.0055, "gold:plain", worn, sides=6)
	for c in (0, -1):
		p.tube([r[c] for r in rows[:17]], 0.0045, "gold:plain", worn, sides=6)
	sash(p, "trim:plain", 0.992, 0.944, 0.043)
	f = polar(0, reach(0, 0.968, BODICE) + 0.048, 0.968)
	p.tube([(f[0] + math.sin(TAU * k / 20) * 0.026, f[1], f[2] + math.cos(TAU * k / 20) * 0.022) for k in range(20)], 0.0045, "gold:plain", worn, True, 6)
	piping(p, 0.0030, "gold:plain")
	p.done()

p = Piece("top_robe")
ends = sleeve(p, 0.082, 0.520, lambda t: 0.047 + 0.050 * max(t - 0.25, 0) ** 1.3 / 0.75 ** 1.3, "main:folds", 5, 0.002, 22, drop=lambda t: 0.030 * max(t - 0.3, 0) ** 1.5)
for s in (1, -1):
	p.tube(ends[s], 0.008, "trim:plain", limb, True, 6)
rows = robe_rows(1.255, lambda a: 0.070, 34, lambda t: 0.16 * (1 - min(t / 0.22, 1)) + 0.008, 0.016, 0.018, 0.17, lambda a, t: 0.013 * math.sin(a * 13) * max(t - 0.3, 0), 113)
rows = creased(rows)
p.sheet(rows, "main:stars", robed, False, 4, 3)
yoke_seam(p, rows[0], robed)
for c in (0, -1):
	p.tube([(r[c][0] * 1.0, r[c][1] - 0.002, r[c][2]) for r in rows], 0.0085, "trim:plain", robed, sides=6)
p.tube(rows[-1], 0.009, "trim:plain", robed, sides=6)
sash(p, "trim:diamonds", 0.990, 0.946, 0.045, 4)
at = polar(0, reach(0, 0.968, BODICE) + 0.053, 0.968)
moon = [(at[0] + math.sin(a) * 0.022, at[1], at[2] + math.cos(a) * 0.022) for a in [TAU * (0.10 + 0.80 * k / 16) for k in range(17)]]
p.tube(moon, 0.0075, "gold:plain", worn, sides=7, taper=True)
piping(p, 0.0040, "trim:plain")
collar = []
for i in range(6):   # a stand-up collar, open in front
	t = i / 5
	collar.append([(math.sin(a) * (0.078 + 0.014 * abs(math.sin(a)) + 0.020 * t), 0.020 - math.cos(a) * (0.072 + 0.026 * t), 1.292 + 0.050 * t * (0.35 + 0.65 * (1 - math.cos(a)) / 2)) for a in [0.75 + (TAU - 1.5) * c / 36 for c in range(37)]])
p.sheet(collar, "main:plain", chest, False, 2, 1)
p.tube(collar[-1], 0.0035, "gold:plain", chest, sides=5)
p.done()

p = Piece("top_kebaya")
p.copy(DRESS, 0.0030, "main:flowers", lambda q: 1.06 < q[2] < 1.32 and abs(q[0]) > 0.070, middle=True)   # what shows under the arm
lining(p, "main:plain")
p.copy(DRESS, 0.0035, "main:flowers", lambda q: q[2] > 1.19 and (q[2] < 1.312 or abs(q[0]) > 0.045) and (abs(q[0]) > 0.052 or q[1] > 0.02), middle=True)
ends = sleeve(p, 0.082, 0.500, lambda t: 0.044 - 0.005 * min(t / 0.7, 1) + 0.012 * max(t - 0.85, 0) / 0.15, "main:flowers", 0, 0.0, 18, 2, 3)
for s in (1, -1):
	p.tube(ends[s], 0.0040, "trim:lace", limb, True, 6)
rows = robe_rows(1.245, lambda a: 0.850 - 0.050 * max(math.cos(a), 0) ** 6, 24, lambda t: 0.40 * (1 - min(t / 0.62, 1)) ** 0.9 + 0.012 + 0.12 * max(t - 0.80, 0), 0.012, 0.020)
rows = creased(rows, waist=0.002)
p.sheet(rows, "main:flowers", worn, False, 5, 3)
for c, d in ((0, 1), (-1, -1)):
	p.tube([r[c] for r in rows], 0.0065, "trim:lace", worn, sides=6)
p.tube(rows[-1], 0.0055, "trim:lace", worn, sides=6)
for k, z in enumerate((1.070, 1.025, 0.985)):
	q = polar(0, reach(0, z, BODICE) + 0.022, z)
	p.star(q, 0.013, (0, -1, 0), "gold:plain", worn)
	if k:
		p.tube([(0, last[1], last[2]), (0.006, (last[1] + q[1]) / 2 - 0.004, (last[2] + z) / 2 - 0.006), (0, q[1], z)], 0.0016, "gold:plain", worn, sides=5)
	last = q
p.done()

p = Piece("top_bib")
sleeve(p, 0.082, 0.330, lambda t: 0.045 + 0.005 * t, "trim:stripes", 0, 0.0, 14, 1, 1.4, held=True)
cuff(p, 0.330, 0.051, 0.030, "trim:plain", 0.005)
front = lambda x, z, g: -(reach(math.atan2(x, 0.09), z, BODICE) * math.cos(math.atan2(x, 0.09))) - g
rows = []
for i in range(10):
	z = 1.165 - 0.225 * i / 9
	half = 0.066 + 0.030 * ease((i / 9 - 0.35) / 0.65)
	rows.append([(half * u, max(front(x, z, 0.016) for x in (half * u * 0.9, half * u)) if abs(u) < 0.2 else front(half * u, z, 0.016), z) for u in [k / 12 * 2 - 1 for k in range(13)]])
p.sheet(rows, "main:plain", worn, False, 1, 1)
edged(p, rows, "main:plain", 0.0045, worn)
p.tube(rows[0], 0.0045, "main:plain", worn, sides=6)
pocket = [[(q[0] * 0.62, q[1] - 0.006, q[2] - 0.006) for q in r[1:-1]] for r in rows[2:6]]
p.sheet(pocket, "main:diamonds", worn, False, 0.6, 0.4)
sash(p, "main:plain", 0.990, 0.936, 0.021)
for s in (1, -1):
	top = rows[0][-1 if s > 0 else 0]
	strap = [(s * 0.060, top[1] + 0.000, 1.158), (s * 0.066, front(s * 0.066, 1.205, 0.014), 1.205), (s * 0.074, -0.050, 1.268), (s * 0.080, 0.012, 1.306), (s * 0.074, 0.070, 1.268)]
	strap += [(s * x, reach(math.pi, z, BODICE) + 0.013, z) for x, z in ((0.060, 1.20), (0.044, 1.12), (0.030, 1.04), (0.024, 0.985))]
	p.tube(strap, 0.0095, "main:plain", worn, sides=6)
	p.ball((s * 0.058, top[1] - 0.008, 1.152), 0.0095, "gold:plain", worn, (1, 0.5, 1), 10)
piping(p, 0.0032, "main:plain")
p.done()

p = Piece("top_tails")
p.copy(DRESS, 0.0030, "main:plain", lambda q: 1.17 < q[2] < 1.335 and q[1] > 0.045, middle=True)
p.copy(DRESS, 0.0030, "main:plain", lambda q: 1.06 < q[2] < 1.32 and abs(q[0]) > 0.070, middle=True)   # what shows under the arm
lining(p, "main:plain")
shoulders(p, "main:plain", lambda t: 0.047, "gold:plain")
sleeve(p, 0.082, 0.500, lambda t: 0.047 - 0.006 * t, "main:plain", 0, 0.0, 18)
cuff(p, 0.488, 0.042, 0.044, "trim:plain", 0.008)
tails = lambda a: 0.925 - 0.460 * ease((abs(a - math.pi) * -1 + 1.45) / 0.75) + 0.10 * max(1 - abs(a - math.pi) / 0.10, 0)
rows = robe_rows(1.250, tails, 22, lambda t: 0.40 * (1 - min(t / 0.50, 1)) + 0.05 + 0.55 * max(t - 0.62, 0), 0.015, 0.040, cols=97)
rows = creased(rows, waist=0.002)
p.sheet(rows, "main:plain", worn, False, 2, 2)
edged(p, rows, "gold:plain", 0.0042, worn)
for s in (1, -1):
	for k in range(3):
		q = rows[18 + k * 4][5 if s > 0 else -6]
		p.ball((q[0], q[1] - 0.004, q[2]), 0.0085, "gold:plain", worn, (1, 0.6, 1), 10)
for i in range(4):   # a jabot of lace
	z = 1.262 - i * 0.026
	y = -(reach(0, min(z, 1.24), BODICE) + 0.018 + 0.004 * i) if z < 1.25 else -0.070
	w = 0.020 + 0.007 * i
	p.sheet([[(w * k * u, y - 0.010 * k - 0.005 * math.sin(u * 9), z - 0.036 * k) for u in [c / 12 * 2 - 1 for c in range(13)]] for k in (0.3, 0.7, 1.0)], "cotton:lace", chest, False, 1, 1)
piping(p, 0.0050, "cotton:plain")
p.done()

# ---- capes ------------------------------------------------------------------------------------


# Down the back from the shoulders. low(u): where it ends across its width (-1..1).
def cape(p, low, role, rows=18, cols=41, half0=0.115, half1=0.235, gap=0.022, wave=0.010, wide=4, top=1.288, tall=1):
	grid = []
	held = [0.0] * cols
	for i in range(rows + 1):
		t = i / rows
		row = []
		for c in range(cols):
			u = c / (cols - 1) * 2 - 1
			z = top - 0.012 * abs(u) + (low(u) - top) * t
			half = half0 + (half1 - half0) * min(t * 1.3, 1) ** 0.8
			x = half * u
			y = max(behind(x, z, gap), held[c] * 0.998 if t > 0 else 0)
			held[c] = y
			curl = 0.055 * abs(u) ** 3 * min(t * 3, 1)
			row.append((x, y - curl + wave * t * math.sin(u * 13), z))
		grid.append(row)
	for i in range(1, len(grid)):   # ease the cloth so it doesn't step over what is under it
		for _ in range(3):
			ys = [q[1] for q in grid[i]]
			grid[i] = [(q[0], max((ys[max(k - 1, 0)] + 2 * ys[k] + ys[min(k + 1, cols - 1)]) / 4, ys[k] - 0.004), q[2]) for k, q in enumerate(grid[i])]
	p.sheet(grid, role, draped, False, wide, tall)
	return grid


def yoke(p, role="main:plain", clasp=True, radius=0.017):
	neck_ring(p, radius, role, 1.302, 0.016)
	if clasp:
		p.ball((0, 0.022 - 0.074 - radius * 0.7, 1.284), 0.013, "gold:plain", chest, (1, 0.6, 1))
		p.ball((0, 0.022 - 0.074 - radius * 0.7 - 0.008, 1.284), 0.007, "glow:plain", chest, seg=8)


p = Piece("cape_short")
grid = cape(p, lambda u: 0.93 + 0.03 * u * u, "main:vines", 12, 41, 0.092, 0.150, 0.042)
p.tube(grid[-1], 0.0045, "gold:plain", draped, sides=6)
yoke(p)
p.done()

p = Piece("cape_stars")
grid = cape(p, lambda u: 0.34 + 0.06 * u * u, "main:stars", 24, 49, 0.115, 0.290, wide=3, tall=4)
p.tube(grid[-1], 0.0055, "gold:plain", draped, sides=6)
for c in (0, -1):
	p.tube([r[c] for r in grid], 0.004, "gold:plain", draped, sides=6)
yoke(p, "trim:plain")
p.done()

p = Piece("cape_leaves")
for layer in range(4):
	low = 1.10 - 0.155 * layer
	count = 5 + layer
	base = []
	for c in range(count):
		mid = (c + 0.5) / count * 2 - 1
		half = (0.125 + 0.038 * layer)
		rows = []
		for i in range(9):
			t = i / 8
			w = 0.066 * math.sin(math.pi * (0.16 + 0.84 * (1 - t)) ** 0.8) + 0.002
			z = low + 0.150 - 0.215 * t
			row = []
			for s in range(7):
				u = s / 6 * 2 - 1
				x = mid * half * (0.86 + 0.14 * t) + u * w
				row.append((x, behind(x, z, 0.022) + 0.009 * (3 - layer) + 0.010 * (1 - u * u) + 0.012 * t, z))
			rows.append(row)
		p.sheet(rows, "main:petal" if (c + layer) % 2 else "trim:petal", draped, False, 1, 1)
yoke(p, "main:plain")
p.done()

# A shawl out of the sky: down the back in one long point, hung with lights.
p = Piece("cape_shawl")
grid = cape(p, lambda u: 0.44 + 0.34 * abs(u) ** 1.35 + 0.012 * math.cos(u * 22), "main:stars", 24, 57, 0.122, 0.262, 0.034, 0.012, 3, 1.288, 3)
p.tube(grid[-1], 0.0050, "trim:plain", draped, sides=6)
for c in range(2, 57, 4):
	q = Vector(grid[-1][c])
	drop = 0.026 + 0.018 * (1 - abs(c / 28 - 1))
	p.tube([q, q + Vector((0, 0.002, -drop))], 0.0016, "gold:plain", draped, sides=5)
	p.ball(q + Vector((0, 0.002, -drop - 0.007)), 0.0085, "glow:plain", draped, (0.8, 0.8, 1.4), 8)
yoke(p, "trim:plain")
p.done()

# A little cape for the wind to have, cut like a pair of folded wings.
p = Piece("cape_rider")
grid = cape(p, lambda u: 0.60 - 0.20 * abs(abs(u) - 0.52) ** 0.8 + 0.26 * max(0.30 - abs(u), 0) + 0.014 * abs(math.sin(u * 17)), "main:folds", 20, 57, 0.120, 0.250, 0.026, 0.010)
p.tube(grid[-1], 0.0046, "gold:plain", draped, sides=6)
for c in (5, 14, 23, 33, 42, 51):
	p.tube([r[c] for r in grid[2:]], 0.0042, "trim:plain", draped, sides=6)
yoke(p, "trim:plain")
p.done()

# A capelet, and paper birds along the edge of it that have only just landed.
p = Piece("cape_quince")
grid = cape(p, lambda u: 0.965 + 0.045 * u * u, "main:folds", 12, 41, 0.092, 0.150, 0.042)
p.tube(grid[-1], 0.0045, "gold:plain", draped, sides=6)
for c in (3, 11, 20, 29, 37):
	q = Vector(grid[-1][c]) + Vector((0, 0.014, 0.004))
	for s in (-1, 1):
		p.sheet([[q + Vector((0, 0.0, 0.016)), q + Vector((0.040 * s, 0.018, 0.036))], [q + Vector((0, 0.004, -0.014)), q + Vector((0.034 * s, 0.020, 0.010))]], "trim:plain", draped, False, 1, 1)
		p.sheet([[q + Vector((0, -0.002, -0.012)), q + Vector((0.012 * s, 0.008, -0.040))], [q + Vector((0, 0.004, -0.010)), q + Vector((0.004 * s, 0.010, -0.044))]], "trim:plain", draped, False, 1, 1)
	p.tube([q + Vector((0, 0.004, 0.012)), q + Vector((0, 0.014, 0.034)), q + Vector((0, 0.026, 0.036))], lambda t: 0.006 * (1 - t * 0.7), "trim:plain", draped, sides=6)
	p.ball(q + Vector((0, 0.028, 0.036)), 0.004, "gold:plain", draped, seg=6)
yoke(p)
p.done()

# Feathers, laid from the shoulder down, each row a little longer: as if somebody had lent her theirs.
p = Piece("cape_feather")
for layer in range(5):
	low, count = 1.135 - 0.112 * layer, 5 + layer
	for c in range(count):
		mid = (c + 0.5) / count * 2 - 1
		half = 0.112 + 0.026 * layer
		rows, quill = [], []
		for i in range(10):
			t = i / 9
			w = 0.054 * math.sin(math.pi * (0.16 + 0.84 * (1 - t)) ** 0.8) + 0.002
			z = low + 0.145 - (0.215 + 0.012 * layer) * t - 0.030 * (1 - abs(mid)) * t
			x = mid * half * (0.88 + 0.12 * t)
			back = lambda q: behind(q, max(z, 0.86), 0.022) + 0.16 * max(0.86 - z, 0) + 0.008 * (4 - layer) + 0.010 * t
			rows.append([(x + u * w, back(x + u * w) + 0.007 * (1 - u * u), z + 0.006 * abs(u)) for u in (-1, -0.5, 0, 0.5, 1)])
			quill.append((x, back(x) + 0.0085, z))
		p.sheet(rows, "main:petal", draped, False, 1, 1)
		p.tube(quill[1:], 0.0017, "gold:plain", draped, sides=5)
yoke(p, "trim:plain")
p.done()

# What the stars gave her: a train of light from the shoulders, in five long points.
p = Piece("cape_fall")
grid = cape(p, lambda u: 0.20 + 0.20 * abs(u) ** 1.4 + 0.075 * abs(((u + 1) * 2.5 % 1) * 2 - 1), "main:stars", 26, 81, 0.118, 0.270, 0.036, 0.012, 3, 1.288, 3)
p.tube(grid[-1], 0.0048, "gold:plain", draped, sides=6)
for c in range(8, 81, 16):
	q = Vector(grid[-1][c])
	p.star(q + Vector((0, 0.006, -0.012)), 0.024, Vector((0, 1, 0)), "glow:plain", draped)
yoke(p, "trim:plain")
p.done()

p = Piece("cape_hood")
grid = cape(p, lambda u: 0.60 + 0.05 * u * u, "main:folds", 18, 45, 0.118, 0.225)
p.tube(grid[-1], 0.010, "trim:fur", draped, sides=7)
for c in (0, -1):
	p.tube([r[c] for r in grid], 0.008, "trim:fur", draped, sides=7)
rows = []
for i in range(9):   # the hood, let down behind the neck
	t = i / 8
	a = math.pi * (0.15 + 1.0 * t)
	rows.append([(math.sin(u) * (0.085 + 0.030 * math.sin(a)), 0.050 - math.cos(u) * (0.060 + 0.050 * math.sin(a)) + 0.022, 1.270 + 0.040 * math.cos(a) * (0.4 - math.cos(u) * 0.6) + 0.012) for u in [math.pi * (0.42 + 1.16 * k / 24) for k in range(25)]])
p.sheet(rows, "main:folds", chest, False, 2, 1)
p.tube(rows[0], 0.011, "trim:fur", chest, sides=7)
yoke(p, "trim:fur", True, 0.015)
p.done()

# ---- legs, feet and hands ---------------------------------------------------------------------

# Cotton bloomers she always has on under the skirt, gathered above the knee.
p = Piece("bloomers")
LOW, HIGH = 0.625, 0.985
p.copy(SKIN, 0.0, "main:plain", lambda q: LOW < q[2] < HIGH and abs(q[0]) < 0.25, middle=True)
p.v = [tuple(Vector(q) + Vector((q[0] - math.copysign(0.080, q[0]) * (1 if q[2] < 0.86 else 0), q[1], 0)).normalized() * (0.005 + 0.011 * math.sin(math.pi * min(max((q[2] - LOW) / 0.24, 0), 1)))) for q in p.v]
for s in (1, -1):
	ids = [i for i in part[SKIN] + part[TIGHTS] if P[i][0] * s > 0 and abs(P[i][2] - LOW - 0.012) < 0.02]
	c = P[ids].mean(axis=0)
	r = max(np.hypot(P[ids][:, 0] - c[0], P[ids][:, 1] - c[1]))
	ring = lambda dr, dz: [(c[0] + math.sin(TAU * k / 48) * (r + dr + 0.003 * math.sin(k * 1.6)), c[1] - math.cos(TAU * k / 48) * (r + dr + 0.003 * math.sin(k * 1.6)), LOW + dz) for k in range(48)]
	leg = {f"J_Bip_{'L' if s > 0 else 'R'}_UpperLeg": 1.0}
	p.sheet([ring(0.004, 0.030), ring(0.008, 0.012), ring(0.007, 0.004), ring(0.014, -0.014)], "main:lace", leg, True, 8, 1)
p.done()

p = Piece("legs_garters")
for s in (1, -1):
	ids = [i for i in part[TIGHTS] if P[i][0] * s > 0 and abs(P[i][2] - 0.575) < 0.02]
	c = P[ids].mean(axis=0)
	r = max(np.hypot(P[ids][:, 0] - c[0], P[ids][:, 1] - c[1]))
	ring = lambda dr, dz: [(c[0] + math.sin(TAU * k / 36) * (r + dr), c[1] - math.cos(TAU * k / 36) * (r + dr), 0.565 + dz + 0.004 * math.sin(k * 2.1)) for k in range(36)]
	leg = {f"J_Bip_{'L' if s > 0 else 'R'}_UpperLeg": 1.0}
	p.sheet([ring(0.003, 0.012), ring(0.010, 0.0), ring(0.004, -0.014)], "trim:lace", leg, True, 8, 1)
	p.ball((c[0], c[1] - r - 0.010, 0.562), 0.008, "gold:plain", leg, seg=8)
p.done()


def last(p, role):
	"""The foot of a boot, made on a last: one smooth shell round the whole foot, with a toe and no toes."""
	ids = [i for k in (TIGHTS, SHOES) for i in part[k]]
	for s in (1, -1):
		foot = np.array([P[i] for i in ids if P[i][0] * s > 0 and P[i][2] < 0.16])
		y0, y1 = foot[:, 1].max(), foot[:, 1].min()       # heel, toe
		n, around = 26, 28
		ys = [y0 + 0.004 + (y1 - 0.012 - y0 - 0.004) * (1 - math.cos(math.pi * i / (n - 1))) / 2 for i in range(n)]
		left, right, high, low = [], [], [], []
		for y in ys:
			q = foot[(np.abs(foot[:, 1] - min(max(y, y1 + 0.012), y0 - 0.010)) < 0.014) & (foot[:, 2] < 0.13)]
			left.append(q[:, 0].min()), right.append(q[:, 0].max()), high.append(q[:, 2].max()), low.append(max(q[:, 2].min(), 0.0))
		even = lambda a, k=2: np.convolve(np.pad(np.array(a), k, "edge"), np.ones(2 * k + 1) / (2 * k + 1), "valid")
		left, right, high, low = even(left), even(right), even(high, 3), even(low)
		rows = []
		for i, y in enumerate(ys):
			t = i / (n - 1)
			close = min(1.0, math.sin(min(t / 0.12, 1) * math.pi / 2) ** 0.6, math.sin(min((1 - t) / 0.16, 1) * math.pi / 2) ** 0.62)     # rounded off at the heel and the toe
			cx, wide = (left[i] + right[i]) / 2, (right[i] - left[i]) / 2 + 0.008
			top_, bottom = high[i] + 0.008, max(low[i] - 0.004, 0.0)
			cz, tall = (top_ + bottom) / 2, (top_ - bottom) / 2
			row = []
			for k in range(around):
				a = TAU * k / around
				c, d = math.sin(a), math.cos(a)
				e = 0.72 if d < 0 else 0.92         # flat underneath, round on top
				row.append((cx + math.copysign(abs(c) ** e, c) * wide * max(close, 0.05), y, max(cz + math.copysign(abs(d) ** e, d) * tall * (close if d > 0 else 1.0) - (tall * (1 - close) * 0.35 if d > 0 else 0), 0.001)))
			rows.append(row)
		p.sheet(rows, role, worn_foot, True, 2, 2)


def worn_foot(q):
	"""The weights of the foot under it."""
	near = min((i for i in part[TIGHTS]), key=lambda i: (P[i][0] - q[0]) ** 2 + (P[i][1] - q[1]) ** 2 + (P[i][2] - q[2]) ** 2)
	return W[near]


def boots(name, top, turn):
	p = Piece(name)
	p.copy(TIGHTS, 0.0075, "main:plain", lambda q: 0.085 < q[2] < top)
	last(p, "main:plain")
	for s in (1, -1):
		ids = [i for i in part[TIGHTS] if P[i][0] * s > 0 and abs(P[i][2] - top + 0.02) < 0.018]
		c = P[ids].mean(axis=0)
		r = max(np.hypot(P[ids][:, 0] - c[0], P[ids][:, 1] - c[1])) + 0.006
		ring = lambda dr, z: [(c[0] + math.sin(TAU * k / 32) * (r + dr), c[1] - math.cos(TAU * k / 32) * (r + dr), z) for k in range(32)]
		if turn == "fur":
			q = ring(0.004, top - 0.022)
			p.tube(q, 0.014, "trim:fur", shin, True, 7)
			for k in range(0, 32, 3):
				p.ball(q[k], 0.016, "trim:fur", shin, seg=8)
		else:
			p.sheet([ring(0.000, top - 0.012), ring(0.008, top - 0.006), ring(0.012, top - 0.050), ring(0.003, top - 0.052)], "trim:diamonds", shin, True, 4, 1)
			front = c[1] - r - 0.002
			for k in range(3):
				z = top - 0.085 - k * 0.045
				near_front = min(P[i][1] for i in part[TIGHTS] if P[i][0] * s > 0 and abs(P[i][2] - z) < 0.012)
				p.tube([(c[0] - 0.020, near_front - 0.006, z + 0.006), (c[0], near_front - 0.012, z), (c[0] + 0.020, near_front - 0.006, z + 0.006)], 0.003, "gold:plain", shin, sides=5)
	p.done()


boots("feet_boots", 0.40, "cuff")
boots("feet_ankle", 0.21, "fur")

p = Piece("hands_gloves")
p.copy(SKIN, 0.0028, "main:plain", lambda q: abs(q[0]) > 0.485 and q[2] > 1.0)
for s in (1, -1):
	ids = [i for i in part[SKIN] if P[i][0] * s > 0.48 and P[i][0] * s < 0.51 and P[i][2] > 1.0]
	c = P[ids].mean(axis=0)
	r = max(np.hypot(P[ids][:, 1] - c[1], P[ids][:, 2] - c[2]))
	rows = [[(s * x, c[1] + math.sin(TAU * k / 28 * s) * (r + d), c[2] + math.cos(TAU * k / 28 * s) * (r + d)) for k in range(28)] for x, d in ((0.505, 0.003), (0.480, 0.010), (0.462, 0.016))]
	p.sheet(rows, "main:plain", limb, True, 4, 1)
	p.tube(rows[-1], 0.0035, "gold:plain", limb, True, 6)
p.done()

# ---- little things ----------------------------------------------------------------------------

EYE = Vector((abs(bone("J_Adj_L_FaceEye").x), bone("J_Adj_L_FaceEye").y, bone("J_Adj_L_FaceEye").z))
F = np.array([v.co for v in face.data.vertices])


def face_front(x, z):
	n = F[(np.abs(F[:, 2] - z) < 0.012) & (np.abs(F[:, 0] - x) < 0.012)]
	return float(n[:, 1].min())


# ---- glasses ----------------------------------------------------------------------------------
# outline(a) -> (across, up) from the middle of an eye, across away from her nose. low: how far down her nose they sit.
def spectacles(name, outline, wire=0.0020, n=48, low=0.0, lens=False, sides_=(1, -1), arms=True):
	p = Piece("eyes_" + name)
	z = EYE.z - 0.008 - low
	y0 = face_front(0.033, z) - 0.012 - low * 0.25
	lie = lambda across, up: (0.033 + across, y0 + 0.008 * max(across / 0.026, 0) ** 1.3, z + up)
	for s in sides_:
		ring = [lie(*outline(TAU * k / n)) for k in range(n)]
		ring = [(s * q[0], q[1], q[2]) for q in ring]
		p.tube(ring, wire, "frame:plain", head, True, 7)
		if lens:
			mid = tuple(np.mean(ring, axis=0) + np.array([0, -0.0015, 0]))
			p.sheet([[mid] * n, [tuple((np.array(mid) + np.array(q)) / 2 + np.array([0, -0.0008, 0])) for q in ring], ring], "lens:plain", head, True)
		if arms:
			hinge = max(ring, key=lambda q: abs(q[0]) + 0.25 * q[2])
			p.ball(hinge, wire * 1.5, "frame:plain", head, seg=8)
			p.tube([hinge, (s * 0.074, y0 + 0.057, EYE.z - 0.002), (s * 0.080, y0 + 0.112, EYE.z - 0.008)], 0.0018, "frame:plain", head, sides=6)
	if len(sides_) == 2:
		near = min((lie(*outline(TAU * k / n)) for k in range(n)), key=lambda q: q[0] - 0.12 * q[2])
		p.tube([(-near[0], near[1], near[2]), (-near[0] * 0.5, near[1] - 0.003, near[2] + 0.004), (0, near[1] - 0.004, near[2] + 0.0052), (near[0] * 0.5, near[1] - 0.003, near[2] + 0.004), near], wire, "frame:plain", head, sides=6)
	return p, lie


def rounded(w, h, power):   # between a circle and a box
	return lambda a: (w * math.copysign(abs(math.sin(a)) ** (2 / power), math.sin(a)), h * math.copysign(abs(math.cos(a)) ** (2 / power), math.cos(a)))


def cat_eye(a):
	x, y = rounded(0.0265, 0.0205, 2.6)(a)
	wing = max(x / 0.0265, 0) ** 2 * max(y / 0.0205 + 0.35, 0)
	return x + 0.0055 * wing, y + 0.0085 * wing


def heart(a):
	return 0.0270 * math.sin(a) ** 3, 0.00176 * (13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a)) + 0.003


def star(a):
	k = (a * 5 / TAU) % 1
	r = 0.0330 - 0.0135 * (1 - abs(2 * k - 1)) ** 0.85
	return r * math.sin(a), r * math.cos(a) - 0.001


def half_moon(a):
	x, y = rounded(0.0235, 0.0190, 2.2)(a)
	return x, min(y, 0.0035 + 0.0012 * math.cos(x / 0.0235 * 1.5))


for name, outline, wire, more in (("round", rounded(0.026, 0.024, 2), 0.0020, {}), ("half", half_moon, 0.0018, {"low": 0.012}), ("cat", cat_eye, 0.0027, {}), ("square", rounded(0.0265, 0.0215, 5), 0.0026, {}),
		("heart", heart, 0.0024, {"lens": True, "n": 60}), ("star", star, 0.0022, {"lens": True, "n": 60}), ("dark", rounded(0.0270, 0.0250, 2.3), 0.0022, {"lens": True})):
	p, _ = spectacles(name, outline, wire, **more)
	p.done()

p, lie = spectacles("monocle", rounded(0.0240, 0.0240, 2), 0.0024, sides_=(1,), arms=False)
at = lie(0.0215, -0.0125)
p.ball(at, 0.0034, "frame:plain", head, seg=8)
p.tube([at, (at[0] + 0.006, at[1] + 0.010, at[2] - 0.022), (at[0] + 0.015, at[1] + 0.040, at[2] - 0.026), (0.079, at[1] + 0.085, EYE.z - 0.018), (0.080, at[1] + 0.100, EYE.z)], 0.0011, "frame:plain", head, sides=5)
p.done()

p = Piece("extra_moon")
pts = []
for i in range(72):   # round her neck and down to the hollow of her throat, lying on whatever is there
	a = TAU * i / 72
	low = ease(math.cos(a) * 0.5 + 0.5) ** 2.2
	want = Vector((math.sin(a) * (0.066 + 0.004 * low), 0.022 - math.cos(a) * 0.066 - 0.020 * low, 1.335 - 0.070 * low))
	spot, out, _, _ = ON_HER.tree.find_nearest(want)
	out = (want - spot).normalized() if (want - spot).dot(out) > 0 else out
	pts.append(np.array(spot + out * (0.0035 + 0.0050 * low)))
pts = np.array(pts)
for _ in range(3):
	pts = (np.roll(pts, 1, 0) + 2 * pts + np.roll(pts, -1, 0)) / 4
p.tube(pts, 0.0021, "gold:plain", upper.at, True, 6)
at = Vector(pts[0]) + Vector((0, 0, -0.0185))
at.y = -min(0.5 - DRESS_ON.tree.ray_cast(Vector((0, -0.496, at.z - 0.012)), Vector((0, 1, 0)))[3], 0.2) - 0.001
moon = [(at.x + math.sin(a) * 0.015, at.y, at.z + math.cos(a) * 0.015) for a in [TAU * (0.30 + 0.76 * k / 24) for k in range(25)]]
p.tube(moon, 0.0052, "gold:plain", chest, sides=9, taper=True)
p.ball(Vector(pts[0]) + Vector((0, -0.002, -0.003)), 0.0032, "gold:plain", chest, seg=8)
p.ball((at.x + 0.003, at.y - 0.001, at.z), 0.0052, "glow:plain", chest, seg=10)
p.done()

p = Piece("extra_satchel")
strap = []
for i in range(25):
	t = i / 24
	a = lerp = 0.75 * math.pi * 0 + (-0.95 + 1.9 * t)
	z = 1.285 - 0.36 * t
	x = -0.085 + 0.245 * t
	front = reach(math.atan2(x, 0.10), min(z, 1.22), BODICE if z > 0.95 else CLOTHED, 0.02)
	strap.append((x, -math.sqrt(max((front + 0.012) ** 2 - min(x * x, front * front * 0.9), 0.0016)), z))
back = [(q[0], 0.0 + reach(math.pi, min(max(q[2], 0.95), 1.22), BODICE, 0.02) + 0.014 - 0.35 * max(q[0] - 0.05, 0), q[2]) for q in strap]
p.tube(strap, 0.010, "main:plain", worn, sides=6, flat=1.0)
p.tube(back, 0.010, "main:plain", worn, sides=6)
p.tube([strap[0], (-0.090, 0.03, 1.300), back[0]], 0.010, "main:plain", worn, sides=6)
hip = Vector((0.200, 0.010, 0.880))
bag = {"J_Bip_C_Hips": 0.7, "J_Sec_L_SkirtSide0_01": 0.3}
box = lambda sx, sy, sz, dy=0.0, dz=0.0: [[(hip.x + dx * sx, hip.y + dy + ddy * sy, hip.z + dz + e * sz) for dx, ddy in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for e in (1, -1)]
rows = []
for e in range(9):
	t = e / 8 * 2 - 1
	k = (1 - abs(t) ** 6) ** 0.35 if abs(t) < 1 else 0.02
	rows.append([(hip.x + 0.026 * k * math.copysign(abs(math.cos(a)) ** 0.5, math.cos(a)), hip.y + 0.062 * k * math.copysign(abs(math.sin(a)) ** 0.5, math.sin(a)), hip.z - 0.050 * t) for a in [TAU * c / 28 for c in range(28)]])
p.sheet(rows, "main:folds", bag, True, 1, 1)
flap = [[(hip.x + 0.0285 + 0.004 * math.sin(math.pi * t), hip.y + 0.060 * u * (1 - 0.25 * t * t), hip.z + 0.048 - 0.062 * t + 0.012 * u * u * t) for u in [k / 8 * 2 - 1 for k in range(9)]] for t in [i / 5 for i in range(6)]]
p.sheet(flap, "trim:diamonds", bag, False, 1, 1)
p.ball((hip.x + 0.034, hip.y, hip.z - 0.008), 0.008, "gold:plain", bag, seg=8)
p.done()

p = Piece("extra_scarf")
for lift, wide, turn in ((0.0, 0.024, 0.0), (0.020, 0.021, 1.1)):   # twice round, soft and a little uneven
	ring = []
	for i in range(56):
		a = TAU * i / 56
		r = 0.074 + 0.012 * abs(math.sin(a)) - lift * 0.35 + 0.003 * math.sin(a * 3 + turn)
		x, y = math.sin(a) * r, 0.022 - math.cos(a) * r
		hit = DRESS_ON.tree.ray_cast(Vector((x, y, 1.6)), Vector((0, 0, -1)))[0]
		ring.append((x, y, max(hit.z if hit else 0, 1.285) + 0.012 + lift + 0.004 * math.sin(a * 2 + turn)))
	for _ in range(4):
		ring = [tuple((np.array(ring[k - 1]) + 2 * np.array(ring[k]) + np.array(ring[(k + 1) % 56])) / 4) for k in range(56)]
	p.tube(ring, lambda t, wide=wide, turn=turn: wide * (1 + 0.07 * math.sin(t * TAU * 7 + turn)), "main:stripes", chest, True, 12)
rows = []
for i in range(27):
	z = 1.300 - 0.225 * i / 26
	x0 = 0.050 + 0.014 * ease(i / 14)
	row = []
	for c in range(20):
		b = TAU * c / 20
		x = x0 + math.cos(b) * (0.026 + 0.002 * math.sin(i * 0.7))
		y = -(reach(math.atan2(x, 0.09), min(z, 1.24), BODICE) * math.cos(math.atan2(x, 0.09)) + 0.021)
		row.append((x, y - 0.0085 * math.sin(b) - 0.0018 * math.sin((x - x0) * 210 + 0.5) * ease(i / 8), z))
	rows.append(row)
for _ in range(3):
	rows = [rows[0]] + [[tuple((np.array(rows[i - 1][c]) + 2 * np.array(rows[i][c]) + np.array(rows[i + 1][c])) / 4) for c in range(20)] for i in range(1, 26)] + [rows[26]]
p.sheet([[tuple(np.mean(rows[0], axis=0))] * 20] + rows + [[tuple(np.mean(rows[-1], axis=0))] * 20], "main:stripes", worn, True, 1, 0.8)
for k in range(9):
	x = 0.041 + k * 0.0057
	y = float(np.mean([q[1] for q in rows[-1]]))
	p.tube([(x, y, 1.079), (x - 0.001, y - 0.001, 1.062), (x + 0.001 * (k % 3 - 1), y - 0.002, 1.044)], 0.0026, "trim:plain", worn, sides=5)
p.done()

p = Piece("extra_wings")
for s in (1, -1):
	for big, (tip, w, z0) in enumerate([((0.290, 0.230, 1.040), 0.062, 1.165), ((0.430, 0.215, 1.430), 0.105, 1.190)]):
		root = Vector((s * 0.022, reach(math.pi, 1.18, BODICE) + 0.030, z0))
		end = Vector((s * tip[0], tip[1], tip[2]))
		ahead = end - root
		side = Vector((0, 0, 1)).cross(ahead).normalized().cross(ahead).normalized()
		rows = []
		for i in range(13):
			t = i / 12
			k = w * math.sin(math.pi * (0.04 + 0.92 * t) ** 0.75) + 0.002
			m = root + ahead * t + Vector((0, 0.045 * math.sin(math.pi * t), 0))
			rows.append([m + side * k * u for u in (-1, -0.5, 0, 0.5, 1)])
		p.sheet(rows, "glow:wing", chest, False, 1, 1)
		p.tube([r[0] for r in rows], 0.0022, "gold:plain", chest, sides=5)
		p.tube([r[-1] for r in rows], 0.0022, "gold:plain", chest, sides=5)
p.done()

p = Piece("extra_belt")
rows = torso_rows(0.985, 0.945, 2, 0.021)
p.sheet(rows, "main:plain", worn, True, 8, 1)
f = rows[1][0]
p.tube([(f[0] + math.sin(TAU * k / 20) * 0.024, f[1] - 0.006, f[2] + math.cos(TAU * k / 20) * 0.021) for k in range(20)], 0.0042, "gold:plain", worn, True, 6)
for k, (a, role) in enumerate(((0.95, "glow:plain"), (1.35, "trim:plain"), (-1.15, "glow:plain"))):
	r = reach(a, 0.955, BODICE) + 0.052
	q = polar(a, r, 0.905)
	keep = hung(q)
	p.ball(q, 0.021, role, keep, (1, 1, 1.05))
	p.tube([(q[0], q[1], q[2] + 0.016), (q[0], q[1], q[2] + 0.036)], 0.0085, role, keep)
	p.ball((q[0], q[1], q[2] + 0.040), 0.0095, "main:plain", keep, seg=8)
p.done()

p = Piece("extra_bow")
y = reach(math.pi, 0.965, BODICE) + 0.020
for s in (1, -1):
	rows = []
	for i in range(9):
		t = i / 8
		k = 0.012 + 0.052 * math.sin(math.pi * min(t * 0.9 + 0.05, 1)) ** 0.8
		rows.append([(s * (0.006 + 0.105 * t), y + 0.016 * math.cos(TAU * c / 14) * (1 - 0.4 * t) + 0.018 * math.sin(math.pi * t), 0.975 + math.sin(TAU * c / 14) * k + 0.010 * t) for c in range(14)])
	p.sheet(rows, "main:folds", {"J_Bip_C_Hips": 0.6, "J_Bip_C_Spine": 0.4}, True, 1, 1)
	rows = []
	for i in range(9):
		t = i / 8
		z = 0.965 - 0.300 * t
		yy = max(behind(0.0, z, 0.020), y)
		rows.append([(s * (0.012 + 0.055 * t) + u * (0.014 + 0.020 * t), yy, z + 0.018 * abs(u) * (1 if i == 8 else 0)) for u in (-1, -0.5, 0, 0.5, 1)])
	p.sheet(rows, "main:folds", draped, False, 1, 1)
p.ball((0, y + 0.012, 0.975), 0.020, "trim:plain", {"J_Bip_C_Hips": 0.6, "J_Bip_C_Spine": 0.4}, (1, 0.8, 1.1))
p.done()

# ---- hats (the plain witch hat and the older ones are their own files) --------------------------

HEAD = bone("J_Bip_C_Head")
CROWN = max(v.co.z for v in bpy.data.objects["Hair"].data.vertices)
MID = Vector((0, HEAD.y - 0.012, CROWN - 0.052))


def tilt(q, a=-0.20, about=None):
	c = about or MID
	y, z = q[1] - c.y, q[2] - c.z
	return (q[0], c.y + y * math.cos(a) - z * math.sin(a), c.z + y * math.sin(a) + z * math.cos(a))


def lathe(p, profile, role, bend=lambda t: (0, 0), n=48, wave=0.0, wide=6, a=-0.20, tall=1):
	rows = []
	for i, (r, h) in enumerate(profile):
		t = i / (len(profile) - 1)
		bx, by = bend(t)
		rows.append([tilt((MID.x + bx + math.sin(TAU * c / n) * r, MID.y + by - math.cos(TAU * c / n) * r, MID.z + h + wave * r * math.sin(TAU * c / n * 3 + 0.8)), a) for c in range(n)])
	p.sheet(rows, role, head, True, wide, tall)
	return rows


p = Piece("hat_moon")
curl = lambda t: (0.075 * t ** 3, 0.045 * t ** 2)
lathe(p, [(0.112, -0.006), (0.200, -0.012), (0.270, 0.004), (0.274, 0.010), (0.200, 0.000), (0.112, 0.006)], "main:plain", wave=0.10)
cone = lathe(p, [(0.114 * (1 - t) ** 0.85 + 0.010, 0.004 + 0.330 * t - 0.060 * max(t - 0.7, 0) ** 1.2) for t in [i / 14 for i in range(15)]], "main:stars", curl, wide=3, tall=2)
lathe(p, [(0.119, 0.006), (0.117, 0.046)], "trim:diamonds")
tip = Vector(cone[-1][0]) + Vector((0.008, 0, 0))
p.tube([tip, tip + Vector((0.012, 0, -0.020)), tip + Vector((0.014, 0, -0.040))], 0.0015, "gold:plain", head, sides=5)
p.star(tip + Vector((0.014, 0, -0.058)), 0.020, (0, -1, 0), "gold:plain", head)
c = Vector(tilt((0, MID.y - 0.122, MID.z + 0.030)))
p.tube([(c.x + math.sin(a) * 0.024, c.y - 0.004, c.z + math.cos(a) * 0.024) for a in [TAU * (0.10 + 0.80 * k / 16) for k in range(17)]], 0.0085, "gold:plain", head, sides=7, taper=True)
p.done()

p = Piece("hat_mushroom")
cap = [(0.004, 0.128), (0.060, 0.120), (0.112, 0.094), (0.150, 0.054), (0.166, 0.012), (0.158, -0.010), (0.112, 0.000)]
rows = lathe(p, cap, "main:plain", n=48, a=-0.14)
lathe(p, [(0.112, 0.001), (0.104, -0.014)], "trim:folds", a=-0.14)
for k in range(11):
	a = k * 2.39996
	i = 1 + (k % 4)
	q = Vector(rows[i][int(a / TAU * 48) % 48])
	out = (q - Vector((MID.x, MID.y, MID.z + 0.01))).normalized()
	size = 0.020 - 0.0012 * k
	u = out.cross(Vector((0, 0, 1))).normalized()
	v = u.cross(out)
	disc = [[q + out * h + (u * math.cos(TAU * c / 14) + v * math.sin(TAU * c / 14)) * size * r for c in range(14)] for r, h in ((1, -0.004), (0.9, 0.004), (0.05, 0.006))]
	p.sheet(disc, "trim:plain", head, True)
p.done()

p = Piece("hat_circlet")
ring = []
for i in range(60):
	a = TAU * i / 60
	H = np.array([v.co for v in bpy.data.objects["Hair"].data.vertices]) if i == 0 else H
	z = EYE.z + 0.066 + 0.018 * (1 - math.cos(a)) / 2
	d = np.array([math.sin(a), -math.cos(a)])
	band = H[np.abs(H[:, 2] - z) < 0.012]
	along = (band[:, :2] - np.array([0, MID.y])) @ d
	ring.append((math.sin(a) * (along.max() + 0.003), MID.y - math.cos(a) * (along.max() + 0.003), z))
p.tube(ring, 0.0036, "gold:plain", head, True, 6)
for i, big in ((0, 0.016), (4, 0.010), (-4, 0.010), (8, 0.008), (-8, 0.008)):
	q = Vector(ring[i])
	out = (q - Vector((0, MID.y, q.z))).normalized()
	p.star(q + out * 0.004 + Vector((0, 0, big * 0.7)), big, out, "gold:plain", head)
p.ball(Vector(ring[0]) + Vector((0, -0.007, -0.012)), 0.007, "glow:plain", head, (0.8, 0.6, 1.4), 8)
p.done()

p = Piece("hat_ears")
band = [(math.cos(a) * 0.094, MID.y + 0.002, MID.z - 0.028 + math.sin(a) * 0.088) for a in [math.pi * (0.04 + 0.92 * k / 24) for k in range(25)]]
p.tube(band, 0.0055, "trim:plain", head, sides=6)
for s in (1, -1):
	root = Vector((s * 0.058, MID.y + 0.002, MID.z + 0.036))
	for scale, role, fwd in ((1.0, "main:plain", 0.0), (0.68, "trim:plain", -0.0075)):
		rows = []
		for i in range(9):
			t = i / 8
			w = 0.036 * scale * (1 - t) ** 0.72
			m = root + Vector((s * 0.026 * t, fwd, (0.074 * scale) * t + (1 - scale) * 0.010))
			rows.append([(m.x + math.cos(TAU * c / 12) * w, m.y + math.sin(TAU * c / 12) * (0.013 * scale * (1 - t) + 0.001), m.z) for c in range(12)])
		p.sheet(rows, role, head, True)
p.ball((0.084, MID.y - 0.004, MID.z + 0.012), 0.010, "gold:plain", head, seg=8)
p.done()

# ---- hair -------------------------------------------------------------------------------------


def grey(image, out):
	w, h = image.size
	px = np.empty(w * h * 4, dtype=np.float32)
	image.pixels.foreach_get(px)
	px = px.reshape(-1, 4)
	lum = px[:, :3] @ np.array([0.299, 0.587, 0.114])
	solid = lum[px[:, 3] > 0.1]
	lo, hi = np.percentile(solid, 2), np.percentile(solid, 97)
	k = 0.46 + 0.54 * np.clip((lum - lo) / max(hi - lo, 1e-4), 0, 1)
	px[:, 0] = px[:, 1] = px[:, 2] = k
	new = bpy.data.images.new(out, w, h, alpha=True)
	new.pixels.foreach_set(px.ravel())
	if max(w, h) > 1024:
		new.scale(w * 1024 // max(w, h), h * 1024 // max(w, h))
	new.filepath_raw = str(OUT / f"{out}.png")
	new.file_format = "PNG"
	new.save()


def base_picture(m):
	t = m.vrm_addon_extension.mtoon1.pbr_metallic_roughness.base_color_texture.index.source
	return t


def rounded(verts, faces, uvs, weights, below):   # locks below a height, each edge bent the way the hair curves there
	at = [Vector(v) for v in verts]
	spot = [tuple(round(c, 5) for c in v) for v in verts]
	out = {}
	for f in faces:
		n = (at[f[1]] - at[f[0]]).cross(at[f[2]] - at[f[0]])
		for i in f:
			out[spot[i]] = out.get(spot[i], Vector((0, 0, 0))) + n
	out = {k: n.normalized() for k, n in out.items()}
	weights = list(weights)
	mids = {}

	def middle(i, j):
		key = (min(i, j), max(i, j))
		if key not in mids:
			a, b, m, n = at[i], at[j], out[spot[i]], out[spot[j]]
			bend = ((b - a).dot(m) * m - (b - a).dot(n) * n) * 0.125
			if bend.length > (b - a).length * 0.2:
				bend *= (b - a).length * 0.2 / bend.length
			mids[key] = len(at)
			at.append((a + b) / 2 - bend)
			names = set(weights[i]) | set(weights[j])
			weights.append({k: (weights[i].get(k, 0) + weights[j].get(k, 0)) / 2 for k in names})
		return mids[key]

	low = [v[2] < below for v in verts]
	new_f, new_uv = [], []
	for f, u in zip(faces, uvs):
		cut = [low[f[k]] and low[f[(k + 1) % 3]] for k in range(3)]
		half = [tuple((p + q) / 2 for p, q in zip(u[k], u[(k + 1) % 3])) for k in range(3)]
		if all(cut):
			m = [middle(f[k], f[(k + 1) % 3]) for k in range(3)]
			new_f += [(f[0], m[0], m[2]), (m[0], f[1], m[1]), (m[2], m[1], f[2]), (m[0], m[1], m[2])]
			new_uv += [(u[0], half[0], half[2]), (half[0], u[1], half[1]), (half[2], half[1], u[2]), half]
		elif any(cut):
			k = cut.index(True)
			a, b, c = (k, (k + 1) % 3, (k + 2) % 3)
			m = middle(f[a], f[b])
			new_f += [(f[a], m, f[c]), (m, f[b], f[c])]
			new_uv += [(u[a], half[k], u[c]), (half[k], u[b], u[c])]
		else:
			new_f.append(f)
			new_uv.append(u)
	return [tuple(v) for v in at], new_f, new_uv, weights


def hair(name, source, objects, eye, scale=1.0, lift=(0, 0, 0), more=None, shape=None, picture=None):
	o = next(x for x in objects if x.type == "MESH" and "air" in x.name)
	p = Piece("hair_" + name)
	pics = {}
	for i, sl in enumerate(o.material_slots):
		pic = base_picture(sl.material)
		if pic is not None and pic.name not in pics:
			pics[pic.name] = f"hair_{picture or name}{len(pics) if pics else ''}"
			grey(pic, pics[pic.name])
	layer = o.data.uv_layers.active.data
	M = o.matrix_world
	verts = []
	for v in o.data.vertices:
		q = (M @ v.co - eye) * scale + Vector((0, EYE.y, EYE.z)) + Vector(lift)
		verts.append(tuple(shape(q) if shape else q))
	groups = {g.index: g.name for g in o.vertex_groups}
	by_role = {}
	for f in o.data.polygons:
		pic = base_picture(o.material_slots[f.material_index].material)
		by_role.setdefault("hair:" + (pics[pic.name] if pic else "plain"), []).append(f)
	for role, faces in by_role.items():
		used = sorted({v for f in faces for v in f.vertices})
		at = {v: i for i, v in enumerate(used)}
		if source == "own":
			w = [{groups[g.group]: g.weight for g in o.data.vertices[v].groups if g.weight > 0.001} for v in used]
			vs, fs, us = [verts[v] for v in used], [[at[v] for v in f.vertices] for f in faces], [[tuple(layer[i].uv) for i in f.loop_indices] for f in faces]
			for below in (1.40, 1.32):
				vs, fs, us, w = rounded(vs, fs, us, w, below)
			print("ROUNDED", len(faces), "to", len(fs))
			it = iter(w)
			p.add(vs, fs, us, role, lambda q: next(it))
			continue
		else:
			weights = long_hair if shape else head
		p.add([verts[v] for v in used], [[at[v] for v in f.vertices] for f in faces], [[tuple(layer[i].uv) for i in f.loop_indices] for f in faces], role, weights)
	if more:
		more(p)
	p.done()


# What can be done with a neat bob and an evening: plaits, a tail, a knot, each with a ribbon.
def hangs(p):   # held at the head, and lying on the shoulders further down
	t = min(max((1.36 - p[2]) / 0.12, 0), 1)
	return {"J_Bip_C_Head": 1 - t, "J_Bip_C_UpperChest": t}


def outside(x, z, front=True, gap=0.020):   # just off whatever she has on, there
	cloud = CLOTHED[(np.abs(CLOTHED[:, 2] - z) < 0.035) & (np.abs(CLOTHED[:, 0] - x) < 0.04)]
	if not len(cloud):
		return -0.04 if front else 0.05
	return float(cloud[:, 1].min()) - gap if front else float(cloud[:, 1].max()) + gap


def plait(p, path, thick, weights, turns, ends=True):
	pts = [Vector(q) for q in path]
	fine = []
	for i in range(len(pts) - 1):   # eased, so that there isn't a corner in it
		a, b, c, d = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
		for k in range(12):
			s = k / 12
			fine.append(0.5 * (2 * b + (c - a) * s + (2 * a - 5 * b + 4 * c - d) * s * s + (3 * b - a - 3 * c + d) * s ** 3))
	fine.append(pts[-1])
	n = len(fine)
	for strand in range(3):
		line = []
		for i, q in enumerate(fine):
			ahead = (fine[min(i + 1, n - 1)] - fine[max(i - 1, 0)]).normalized()
			side = ahead.cross(Vector((0, 1, 0.15))).normalized()
			out = ahead.cross(side).normalized()
			t = i / (n - 1)
			fat = thick * (0.80 + 0.35 * math.sin(math.pi * min(t * 1.2, 1)) - 0.30 * t)
			b = turns * TAU * t + strand * TAU / 3
			line.append(q + side * math.sin(b) * fat * 0.85 + out * math.sin(b * 2) * fat * 0.42)
		p.tube(line, lambda t: thick * (0.72 - 0.22 * t), "hair:plain", weights, sides=8, flat=1.0)
	if ends:
		tail_ = fine[-1]
		down = (fine[-1] - fine[-4]).normalized()
		for k in range(7):
			b = TAU * k / 7
			away = Vector((math.cos(b), math.sin(b), 0)) * thick
			p.tube([tail_ - down * 0.006, tail_ + down * 0.022 + away * 0.55, tail_ + down * 0.055 + away * 0.30], lambda t: thick * 0.45 * (1 - t * 0.92), "hair:plain", weights, sides=6)
	return fine


def bow(p, at, size, weights, out=Vector((0, -1, 0)), hang=1.0):
	at, out = Vector(at), Vector(out).normalized()
	side = out.cross(Vector((0, 0, 1))).normalized()
	up = side.cross(out).normalized()
	for s in (-1, 1):
		rows = []
		for i in range(7):
			t = i / 6
			w = size * (0.10 + 0.52 * math.sin(math.pi * min(t * 0.72 + 0.10, 1)))
			mid = at + side * s * size * t * 1.05 + up * size * 0.16 * math.sin(t * math.pi) + out * size * 0.22 * math.sin(t * math.pi)
			rows.append([mid + up * w * math.cos(TAU * k / 8) * 0.9 + out * w * 0.42 * math.sin(TAU * k / 8) for k in range(8)])
		p.sheet(rows, "trim:plain", weights, True, 1, 1)
		p.sheet([[at + side * s * size * (0.10 + 0.34 * t) - up * size * (0.05 + 1.25 * hang * t) + side * q * size * (0.10 + 0.12 * t) + out * size * (0.10 + 0.05 * math.sin(t * 5)) for q in (-1, 0, 1)] for t in (0, 0.25, 0.5, 0.75, 1)], "trim:plain", weights, False, 1, 1)
	p.ball(at + out * size * 0.12, size * 0.20, "trim:plain", weights, seg=10)


def nape(p, z):   # how far back the hair itself goes, there
	return max(q[1] for q in p.v if abs(q[2] - z) < 0.02 and abs(q[0]) < 0.03)


def twins(p):
	for s in (-1, 1):
		path = [(0.088 * s, 0.020, 1.395), (0.104 * s, -0.004, 1.335), (0.104 * s, min(outside(0.10 * s, 1.27), -0.030), 1.270), (0.098 * s, outside(0.095 * s, 1.19), 1.190), (0.092 * s, outside(0.09 * s, 1.11), 1.110), (0.090 * s, outside(0.09 * s, 1.04), 1.040)]
		fine = plait(p, path, 0.0225, hangs, 4.2)
		bow(p, fine[-3] + Vector((0, -0.016, 0)), 0.034, hangs)


def braid(p):
	y = nape(p, 1.40)
	path = [(-0.066, y - 0.024, 1.425), (-0.012, y + 0.006, 1.378), (0.060, 0.072, 1.335), (0.108, 0.010, 1.305), (0.106, min(outside(0.10, 1.25), -0.035), 1.245), (0.092, outside(0.09, 1.16), 1.160), (0.080, outside(0.08, 1.07), 1.070), (0.074, outside(0.075, 0.99), 0.990)]
	fine = plait(p, path, 0.0285, hangs, 6.0)
	bow(p, fine[-3] + Vector((0, -0.020, 0)), 0.042, hangs)


def ponytail(p):
	root = Vector((0, nape(p, 1.525) - 0.004, 1.525))
	for k in range(15):   # locks, out from the tie and down
		b = (k / 14 - 0.5) * 2.2
		long = 0.34 - 0.035 * abs(b)
		line = []
		for i in range(11):
			t = i / 10
			line.append(root + Vector((math.sin(b) * (0.018 + 0.062 * math.sin(t * 2.2)), 0.030 + 0.075 * math.sin(min(t * 1.9, 1.6)) - 0.018 * t + 0.012 * math.cos(b * 3), 0.040 * math.sin(t * 3.0) * (1 - t) - long * t ** 1.25 + 0.010 * math.sin(k * 2.0) * t)))
		p.tube(line, lambda t: 0.0175 * (0.55 + 0.75 * math.sin(math.pi * min(t * 0.75 + 0.18, 1))) * (1 - 0.75 * max(t - 0.7, 0) / 0.3), "hair:plain", head, sides=7, flat=1.0)
	p.ball(root + Vector((0, 0.012, 0.006)), 0.030, "hair:plain", head, (1.1, 0.9, 1.0))
	bow(p, root + Vector((0, 0.040, 0.018)), 0.062, head, Vector((0, 1, 0.25)), 1.5)


def knot(p):
	c = Vector((0, nape(p, 1.478) + 0.006, 1.478))
	for ring, (rad, back, thick) in enumerate([(0.040, 0.000, 0.0195), (0.018, 0.020, 0.0180)]):
		loop = [c + Vector((math.cos(TAU * i / 18) * rad, back, math.sin(TAU * i / 18) * rad)) for i in range(19)]
		for strand in range(3):
			line = []
			for i, q in enumerate(loop):
				b = (4 - ring) * TAU * i / 18 + strand * TAU / 3
				away = (q - c - Vector((0, back, 0))).normalized()
				line.append(q + away * math.sin(b) * thick * 0.55 + Vector((0, 1, 0)) * math.sin(b * 2) * thick * 0.35)
			p.tube(line, thick * 0.66, "hair:plain", head, sides=8)
	p.ball(c + Vector((0, -0.004, 0)), 0.040, "hair:plain", head, (1, 0.6, 1))
	bow(p, c + Vector((0, 0.010, -0.058)), 0.044, head, Vector((0, 1, -0.1)), 1.3)
	for s, z in ((-1, 0.030), (1, 0.034), (1, -0.004)):   # and three pearls on pins
		p.ball(c + Vector((0.046 * s, 0.022, z)), 0.0075, "gold:plain", head, seg=8)


# And what can be done with a great deal more of it.
def long_hair(p):   # with the head, then with her back, and with the skirt by the time it gets that far
	if p[2] > 1.24:
		return hangs(p)
	k = min((1.24 - p[2]) / 0.10, 1)
	out = {"J_Bip_C_UpperChest": 1 - k}
	for b, w in (draped(p) if p[1] > 0 else {"J_Bip_C_UpperChest": 1.0}).items():
		out[b] = out.get(b, 0) + w * k
	return out


LONG_FROM = 1.40
backs = {}


def clear_of(x, z):   # how far back her back is, felt out on a grid because there's a great deal of hair
	key = (round(x / 0.012), round(z / 0.02))
	if key not in backs:
		backs[key] = behind(key[0] * 0.012, max(key[1] * 0.02, 0.60), 0.024)
	return backs[key]


def longer(q, to, curl=0.0):
	x, y, z = q
	if z >= LONG_FROM:
		return q
	low = 1.165                                          # about where it came to
	t = min((LONG_FROM - z) / (LONG_FROM - low), 1.12)
	down = LONG_FROM - (LONG_FROM - to) * t - 0.25 * (z - LONG_FROM + (LONG_FROM - low) * t)
	if y > -0.005:                                       # down her back
		x *= 1 + 0.10 * t
		soft = min(max((1.36 - down) / 0.10, 0), 1)
		y = y + (max(y * 0.55 + 0.012, clear_of(x, down) + max(y - 0.055, 0) * 0.30) - y) * soft
	else:                                                # or over the front of her shoulders, and not so far
		down = LONG_FROM - (LONG_FROM - z) * 1.55
		soft = min(max((1.34 - down) / 0.08, 0), 1)
		y = y + (min(y, outside(x, max(down, 1.0), True, 0.016)) - y) * soft
	if curl:
		turn = (LONG_FROM - down) * 34 + round(x / 0.030) * 2.1
		much = curl * min(t * 1.6, 1)
		x += math.sin(turn) * much
		y += (math.cos(turn) * 0.6 + 0.6) * much * (1 if y > -0.005 else -1)
	return Vector((x, y, down))


def gathered(q):   # everything behind drawn in to the nape, for a plait
	x, y, z = q
	loose = q if z >= 1.27 else Vector((x, y, 1.27 + (z - 1.27) * 0.4))
	much = min(max((y + 0.025) / 0.040, 0), 1)
	if z >= 1.47 or much == 0:
		return loose
	t = min((1.47 - z) / 0.305, 1)
	back = Vector((x * (1 - 0.88 * t ** 1.3), y + (0.080 - y) * t ** 1.3, 1.47 - 0.14 * t))
	return loose.lerp(back, much * much * (3 - 2 * much))


def half_up(p):
	c = Vector((0, nape(p, 1.490) + 0.002, 1.490))
	for s in (-1, 1):   # two twists, from the temples round to the back
		pts = [(0.100 * s, -0.012, 1.500), (0.112 * s, 0.034, 1.498), (0.078 * s, c.y - 0.030, 1.494), tuple(c + Vector((0.010 * s, 0.004, 0)))]
		plait(p, pts, 0.0125, head, 3.0, False)
	p.ball(c, 0.024, "hair:plain", head, (1.15, 0.8, 1.0))
	bow(p, c + Vector((0, 0.018, 0.0)), 0.060, head, Vector((0, 1, 0.1)), 1.9)


def back_plait(p):
	path = [(0, 0.082, 1.375), (0, max(clear_of(0, 1.30), 0.085) + 0.012, 1.300)] + [(0.006 * math.sin(k), clear_of(0, z) + 0.022, z) for k, z in enumerate((1.22, 1.13, 1.04, 0.95, 0.86, 0.78))]
	fine = plait(p, path, 0.034, long_hair, 7.0)
	bow(p, Vector(path[0]) + Vector((0, 0.036, 0.0)), 0.046, hangs, Vector((0, 1, 0)), 1.2)
	bow(p, fine[-3] + Vector((0, 0.024, 0)), 0.044, long_hair, Vector((0, 1, 0)), 1.0)


hair("long", "own", [bpy.data.objects["Hair"]], Vector((0, EYE.y, EYE.z)))
for name, sample in (("bob", "Sendagaya_Shibu"), ("straight", "Sendagaya_Shino"), ("cat", "HairSample_Female"), ("bangs", "Vivi"), ("side", "Victoria_Rubin"), ("short", "HairSample_Male")):
	before = set(bpy.data.objects)
	bpy.ops.import_scene.vrm(filepath=str(SRC / f"{sample}.vrm"))
	new = [o for o in bpy.data.objects if o not in before]
	a = next(o for o in new if o.type == "ARMATURE")
	e = a.data.bones["J_Adj_L_FaceEye"].head_local
	h = a.data.bones["J_Bip_C_Head"].head_local
	k = (EYE.z - HEAD.z) / (e.z - h.z)
	print("HAIR", name, "eye", [round(x, 3) for x in e], "scale", round(k, 3))
	hair(name, sample, new, Vector((0, e.y, e.z)), min(max(k, 0.94), 1.08))
	if name == "bob":
		for style, how in (("twins", twins), ("braid", braid), ("tail", ponytail), ("knot", knot)):
			hair(style, sample, new, Vector((0, e.y, e.z)), min(max(k, 0.94), 1.08), more=how, picture="bob")
	if name == "straight":
		for style, how, ends in (("flow", lambda q: longer(q, 0.93), None), ("curls", lambda q: longer(q, 1.00, 0.016), None), ("halfup", lambda q: longer(q, 0.97), half_up), ("plait", lambda q: gathered(q), back_plait)):
			hair(style, sample, new, Vector((0, e.y, e.z)), min(max(k, 0.94), 1.08), more=ends, shape=how, picture="straight")
	for o in new:
		bpy.data.objects.remove(o)

# ---- fabric pictures: red = light and folds, green = where the pattern takes the second colour -----


def picture(name, light, pattern=None, n=512, alpha=None):
	u, v = np.meshgrid((np.arange(n) + 0.5) / n, (np.arange(n) + 0.5) / n)
	px = np.ones((n, n, 4), dtype=np.float32)
	px[:, :, 0] = np.clip(light(u, v) if callable(light) else np.full_like(u, light), 0, 1)
	px[:, :, 1] = np.clip(pattern(u, v), 0, 1) if pattern else 0
	px[:, :, 2] = 0
	if alpha:
		px[:, :, 3] = alpha(u, v)
	img = bpy.data.images.new("fabric_" + name, n, n, alpha=True, is_data=True)
	img.pixels.foreach_set(px.ravel())
	img.filepath_raw = str(OUT / f"fabric_{name}.png")
	img.file_format = "PNG"
	img.save()


edge = lambda d, w=0.012: np.clip(0.5 - d / w, 0, 1)
cell = lambda x: (x % 1.0) - 0.5
# Two broad soft folds that wander as they fall, not a row of ribs: cloth is read by its colour first.
folded = lambda u, v: 0.95 - 0.10 * np.clip(np.sin(u * TAU * 2 + np.sin(v * 4.2) * 0.9), 0, 1) ** 2 * (0.35 + 0.65 * (1 - v)) + 0.03 * np.sin(u * TAU + 1.1 + v * 2.0) - 0.05 * (1 - v)


def star5(x, y, r):
	a = np.arctan2(x, y)
	k = np.cos(((a + math.pi / 5) % (TAU / 5)) - math.pi / 5)
	k2 = np.cos(((a) % (TAU / 5)) - math.pi / 5)
	d = np.hypot(x, y)
	return d - r * (0.45 + 0.55 * np.clip((k - 0.809) / 0.191, 0, 1) ** 1.6)


def stars(u, v):
	out = np.zeros_like(u)
	rng = np.random.default_rng(4)
	for i in range(16):
		cx, cy, r = rng.random(), 0.10 + 0.86 * rng.random(), rng.uniform(0.016, 0.046) * (1.0 if i % 3 else 1.3)
		x = ((u - cx + 0.5) % 1.0) - 0.5
		out = np.maximum(out, edge(star5(x, v - cy, r)))
	return out


def diamonds(u, v):
	x, y = cell(u * 6), cell(v * 6)
	lines = edge(np.abs(np.abs(x) + np.abs(y) - 0.47) - 0.022, 0.03)
	return np.maximum(lines, edge(np.abs(x) + np.abs(y) - 0.11, 0.03))


def vines(u, v):
	out = np.zeros_like(u)
	for k in range(2):
		row = 0.115 + k * 0.0
	y = v - 0.12 - 0.035 * np.sin(u * TAU * 4)
	out = np.maximum(out, edge(np.abs(y) - 0.006, 0.006))
	for i in range(16):
		cx = (i + 0.5) / 16
		s = 1 if i % 2 else -1
		cy = 0.12 + 0.035 * math.sin(cx * TAU * 4) + s * 0.040
		x = ((u - cx + 0.5) % 1.0) - 0.5
		a = 0.9 * s
		dx, dy = x * math.cos(a) - (v - cy) * math.sin(a), x * math.sin(a) + (v - cy) * math.cos(a)
		out = np.maximum(out, edge(np.hypot(dx / 0.011, dy / 0.030) - 1, 0.25))
	for i in range(8):
		cx = (i + 0.25) / 8
		x = ((u - cx + 0.5) % 1.0) - 0.5
		cy = 0.12 + 0.035 * math.sin(cx * TAU * 4)
		a = np.arctan2(x, v - cy)
		out = np.maximum(out, edge(np.hypot(x, v - cy) - 0.020 * (0.65 + 0.35 * np.cos(a * 5)), 0.006))
	for y0 in (0.026, 0.046, 0.222):
		out = np.maximum(out, edge(np.abs(v - y0) - 0.004, 0.005))
	return out


picture("plain", lambda u, v: 0.95 + 0.03 * np.sin(u * TAU * 2) * np.sin(v * TAU), n=128)
picture("folds", folded)
picture("stars", folded, stars)
picture("diamonds", lambda u, v: 0.94 + 0.0 * u, diamonds)
picture("vines", folded, vines)
picture("stripes", lambda u, v: 0.93 + 0.0 * u, lambda u, v: edge(np.abs(cell(v * 7)) - 0.25, 0.04), 256)
picture("petal", lambda u, v: 0.98 - 0.30 * v ** 1.6 - 0.06 * np.abs(np.sin((u - 0.5) * 30 * (0.4 + v))), lambda u, v: np.maximum(edge(np.abs(u - 0.5) - 0.012, 0.01), edge(np.minimum(np.minimum(u, 1 - u), v) - 0.055, 0.02) * 0.9), 256)


def kawung(u, v):
	x, y = cell(u * 4), cell(v * 4)
	a, b = (x + y) * 0.7071, (x - y) * 0.7071
	out = np.zeros_like(u)
	for p, q in ((a, b), (b, a)):
		for s in (1, -1):
			d = np.hypot((p - s * 0.255) / 0.205, q / 0.125)
			out = np.maximum(out, edge(d - 1, 0.12) - edge(np.hypot((p - s * 0.255) / 0.075, q / 0.022) - 1, 0.5))
	return np.maximum(out, edge(np.abs(x) + np.abs(y) - 0.055, 0.03))


def flowers(u, v):
	out = np.zeros_like(u)
	for k in range(2):
		x, y = cell(u * 5 + 0.5 * k), cell(v * 5 + 0.5 * k)
		a, d = np.arctan2(x, y), np.hypot(x, y)
		out = np.maximum(out, edge(d - 0.19 * (0.62 + 0.38 * np.cos(a * 5 + k)), 0.05) - edge(d - 0.045, 0.03))
	return out


picture("kawung", 0.95, kawung)
picture("flowers", 0.95, flowers)
picture("lace", lambda u, v: 0.97 - 0.25 * (np.abs(cell(u * 8)) < 0.10) * (np.abs(cell(v * 2)) < 0.22), None, 256)
picture("fur", lambda u, v: 0.90 + 0.10 * np.sin(u * 90 + 6 * np.sin(v * 40)) * np.sin(v * 60 + 5 * np.sin(u * 33)), None, 256)
picture("wing", lambda u, v: 0.86 + 0.14 * np.sin(v * math.pi), lambda u, v: np.maximum(edge(np.abs(np.sin(u * 9.42 + v * 2)) - 0.08, 0.06), edge(np.abs(cell(v * 5 + np.abs(u - 0.5) * 1.6)) - 0.03, 0.03)) * 0.8, 256)

# ---- write ------------------------------------------------------------------------------------
bpy.ops.object.select_all(action="DESELECT")
for o in made + [arm]:
	o.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.export_scene.gltf(filepath=str(OUT / "wardrobe.glb"), use_selection=True, export_format="GLB", export_yup=True, export_skins=True, export_animations=False, export_materials="EXPORT", export_image_format="NONE", export_tangents=False, export_def_bones=False)
print("WROTE", len(made), "pieces", (OUT / "wardrobe.glb").stat().st_size // 1000, "KB")
