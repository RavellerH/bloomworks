# The cow, the goat, the cloud sheep and where they stand when it rains (scripts/build/pen_view.gd). Each comes in four: body, head on
# its neck (from the shoulders), a front leg and a hind leg (from where they turn). They look along -Y.
# Run: blender -b --python tools/blender/herd_sites.py -- <out folder> [<folder for the .blend files> [<only names with this in them>]]
import math
import random
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import craft
import magitech as mt
from craft import slab
from magitech import lamp, moon, paint, part, tube

mt.COLORS.update({"hide": "a4623c", "milk": "f2eadf", "muzzle": "d9a898", "horn": "d8c8a4", "hoof": "4c4040", "eye": "1d1820", "fleece": "e6dccb", "dusk": "7c6a62", "strap": "7a4e3a", "hay": "d8b76a", "shingle": "6d6f9e", "stoneg": "a8a2a6", "gleam": "ffffff", "inner": "c98d80", "fawn": "cfa270", "tan": "b98558", "cloud": "f6f3fa", "mist": "cfd6ea", "plum": "8b7b95", "slate": "707a96", "petal": "d8a8b0"})
craft.KINDS.update({k: craft.MATTE for k in ("hide", "milk", "muzzle", "horn", "hoof", "fleece", "dusk", "inner", "fawn", "tan", "plum", "slate", "petal")})
craft.KINDS.update({k: craft.MATTE for k in ("cloud", "mist")})
craft.KINDS.update({"eye": craft.GLAZE, "gleam": craft.GLOW, "strap": craft.WOOD, "hay": craft.CLOTH, "shingle": craft.WOOD, "stoneg": craft.STONE})
COW_NECK, COW_HIPS = (-0.62, 1.16), ((-0.52, 0.80), (0.56, 0.84))       # (y, z)
GOAT_NECK, GOAT_HIPS = (-0.33, 0.66), ((-0.27, 0.47), (0.29, 0.49))


def limb(bm, points):
	"""Balls strung close together along [(x, y, z, r or (rx, ry, rz))], to be grown into one."""
	for i in range(len(points) - 1):
		p, q = points[i], points[i + 1]
		far = (Vector(p[:3]) - Vector(q[:3])).length
		size = lambda a: Vector(a[3]) if isinstance(a[3], tuple) else Vector((a[3],) * 3)
		n = max(2, int(far / (min(size(p)) * 0.30)))
		for k in range(n + 1):
			t = k / n
			s = t * t * (3 - 2 * t)
			made = bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1.0)
			r, at = size(p).lerp(size(q), s), Vector(p[:3]).lerp(Vector(q[:3]), t)
			for v in made["verts"]:
				v.co = Vector((v.co.x * r.x, v.co.y * r.y, v.co.z * r.z)) + at


def flesh(name, limbs, fine, faces, colors, which):
	"""Grown together, smoothed, thinned to `faces`, and coloured face by face: which(p) -> index in colors."""
	bm = bmesh.new()
	for one in limbs:
		limb(bm, one)
	ob = part(name, bm, paint(colors[0]))
	bpy.context.view_layer.objects.active = ob
	bpy.ops.object.select_all(action="DESELECT")
	ob.select_set(True)
	mod = ob.modifiers.new("Grow", "REMESH")
	mod.mode, mod.voxel_size = "VOXEL", fine
	mod = ob.modifiers.new("Smooth", "SMOOTH")
	mod.factor, mod.iterations = 0.5, 9
	for m in [m.name for m in ob.modifiers]:
		bpy.ops.object.modifier_apply(modifier=m)
	mod = ob.modifiers.new("Thin", "DECIMATE")
	mod.ratio = min(1.0, faces / (len(ob.data.polygons) * 2))
	bpy.ops.object.modifier_apply(modifier=mod.name)
	edges(ob, which)
	ob.data.materials.clear()
	for c in colors:
		ob.data.materials.append(paint(c))
	for f in ob.data.polygons:
		f.material_index = which(f.center)
		f.use_smooth = True
	return ob


def edges(ob, which):
	"""Cuts the faces along the line where one colour meets the next, so the line is clean."""
	bm = bmesh.new()
	bm.from_mesh(ob.data)
	bmesh.ops.triangulate(bm, faces=bm.faces)
	new = []
	for e in list(bm.edges):
		a, b = (v.co.copy() for v in e.verts)
		ka = which(a)
		if ka == which(b):
			continue
		lo, hi = 0.0, 1.0
		for _ in range(12):
			t = (lo + hi) / 2
			lo, hi = (t, hi) if which(a.lerp(b, t)) == ka else (lo, t)
		new.append(bmesh.utils.edge_split(e, e.verts[0], min(0.96, max(0.04, hi)))[1])
	marked = set(new)
	for f in list(bm.faces):
		on = [v for v in f.verts if v in marked]
		if len(on) == 2:
			bmesh.utils.face_split(f, on[0], on[1])
		elif len(on) == 3:
			bmesh.ops.connect_verts(bm, verts=on)
	bmesh.ops.triangulate(bm, faces=bm.faces)
	bm.to_mesh(ob.data)
	bm.free()


def ball(name, at, size, color, rot=(0, 0, 0), sub=2):
	bm = bmesh.new()
	bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)
	return part(name, bm, paint(color), loc=at, rot=rot, scale=size)


def patch(p, seed, scale):
	return noise.noise(Vector((p.x * scale + seed, p.y * scale, p.z * scale * 0.8)))


def ear(s, root, long, wide, droop, color, inner):
	"""A leaf of an ear, hollow in front."""
	for c, off, k in ((color, 0.0, 1.0), (inner, -0.012, 0.72)):
		bm = bmesh.new()
		rows = []
		for i in range(7):
			t = i / 6
			w = wide * k * math.sin(math.pi * min(1.0, 0.16 + t * 0.84)) ** 0.75
			c0 = Vector((s * (long * (0.06 + 0.94 * t) * k), 0.02 * t, -droop * t * t))
			rows.append([bm.verts.new(c0 + Vector((0, off + abs(u) ** 2 * -0.030 * k, u * w))) for u in (-1, -0.5, 0, 0.5, 1)])
		for a, b in zip(rows, rows[1:]):
			for j in range(4):
				bm.faces.new((a[j], a[j + 1], b[j + 1], b[j]))
		ob = part("Ear", bm, paint(c), loc=root)
		if c == color:
			mod = ob.modifiers.new("Thick", "SOLIDIFY")
			mod.thickness = 0.014
		else:
			mod = ob.modifiers.new("Thick", "SOLIDIFY")
			mod.thickness = 0.004


def look(x, y, z, r, turn, lid):
	"""Two calm eyes, half under their lids."""
	for s in (-1, 1):
		ball("Eye", (s * x, y, z), (r * 0.62, r, r), "eye", (0, 0, s * turn))
		ball("Gleam", (s * (x + r * 0.50), y - r * 0.42, z + r * 0.42), (r * 0.18,) * 3, "gleam", sub=1)
		ball("Lid", (s * (x - r * 0.06), y + r * 0.04, z + r * 0.40), (r * 0.72, r * 1.16, r * 0.84), lid, (0, 0, s * turn))


def cow_body(hue="hide", seed=3.7):
	def coat(p):
		if p.z < 0.70 and 0.24 < p.y < 0.66 and abs(p.x) < 0.17:
			return 2
		return 0 if patch(p, seed, 1.7) + 0.05 > 0 and p.z > 0.74 else 1
	flesh("Body", [
		[(0, -0.66, 1.08, (0.20, 0.18, 0.27)), (0, -0.44, 1.04, (0.285, 0.26, 0.335)), (0, 0.02, 0.98, (0.345, 0.30, 0.345)), (0, 0.42, 1.02, (0.325, 0.27, 0.335)), (0, 0.70, 1.08, (0.24, 0.17, 0.25))],
		[(0, -0.46, 1.33, 0.07), (0, 0.10, 1.29, 0.06), (0, 0.72, 1.32, 0.07)],
		[(-0.21, -0.50, 0.92, (0.12, 0.15, 0.22)), (-0.20, -0.50, 0.80, 0.105)], [(0.21, -0.50, 0.92, (0.12, 0.15, 0.22)), (0.20, -0.50, 0.80, 0.105)],
		[(-0.20, 0.58, 1.00, (0.14, 0.20, 0.25)), (-0.20, 0.56, 0.84, 0.13)], [(0.20, 0.58, 1.00, (0.14, 0.20, 0.25)), (0.20, 0.56, 0.84, 0.13)],
		[(0, 0.40, 0.70, (0.15, 0.17, 0.11)), (0, 0.44, 0.67, (0.14, 0.16, 0.10))],
	], 0.030, 4200, [hue, "milk", "muzzle"], coat)
	tube("Tail", [(0, 0.83, 1.28), (0, 0.93, 1.22), (0, 0.96, 1.00), (0.01, 0.95, 0.78), (0.02, 0.94, 0.62)], 0.022, hue, 8)
	for k in range(7):
		a = k * math.tau / 7
		ball("Tuft", (0.02 + 0.022 * math.cos(a), 0.94 + 0.022 * math.sin(a), 0.54), (0.022, 0.022, 0.11), "milk", (0.12 * math.sin(a), -0.12 * math.cos(a), 0), 1)


def cow_head(hue="hide", blaze=0.055):
	"""From where the neck leaves the shoulders."""
	def coat(p):
		if p.y < -0.80 and p.z < 0.24:
			return 2
		return 1 if (abs(p.x) < blaze + 0.05 * max(0, -p.y - 0.62) * 4 and p.y < -0.47 and p.z > 0.02) or p.y < -0.76 else 0
	neck = flesh("Head", [
		[(0, 0.06, -0.06, (0.17, 0.16, 0.24)), (0, -0.16, 0.06, (0.145, 0.15, 0.205)), (0, -0.36, 0.20, (0.125, 0.13, 0.16))],
		[(0, -0.40, 0.27, (0.145, 0.14, 0.145)), (0, -0.56, 0.23, (0.135, 0.12, 0.135)), (0, -0.74, 0.135, (0.098, 0.10, 0.098)), (0, -0.86, 0.075, (0.112, 0.075, 0.088))],
		[(-0.075, -0.50, 0.13, 0.085), (-0.050, -0.70, 0.07, 0.055)], [(0.075, -0.50, 0.13, 0.085), (0.050, -0.70, 0.07, 0.055)],
	], 0.018, 3000, [hue, "milk", "muzzle"], coat)
	look(0.113, -0.545, 0.275, 0.034, 0.30, hue)
	for s in (-1, 1):
		ball("Nostril", (s * 0.052, -0.926, 0.098), (0.018, 0.010, 0.013), "eye", (0.3, 0, s * 0.4), 1)
		ear(s, (s * 0.115, -0.40, 0.325), 0.22, 0.062, 0.05, hue, "inner")
		tube("Horn", [(s * 0.075, -0.385, 0.385), (s * 0.135, -0.385, 0.425), (s * 0.165, -0.405, 0.485), (s * 0.150, -0.425, 0.535)], 0.022, "horn", 8, 0.006)
	tube("Smile", [(-0.075, -0.905, 0.030), (-0.040, -0.928, 0.018), (0.040, -0.928, 0.018), (0.075, -0.905, 0.030)], 0.0045, "dusk", 5)
	for k in range(9):       # a fringe
		x = (k - 4) * 0.021
		ball("Fringe", (x, -0.490 - 0.012 * (k % 2), 0.392 - abs(x) * 0.25), (0.017, 0.040, 0.055), hue, (0.75, x * 3.0, 0), 1)
	bpy.context.view_layer.update()      # the collar lies on her neck all the way round
	tree = BVHTree.FromObject(neck, bpy.context.evaluated_depsgraph_get())
	middle, up = Vector((0, -0.17, 0.06)), Vector((0, 0.42, 0.91))
	ring = []
	for k in range(25):
		way = Vector((1, 0, 0)) * math.cos(math.tau * k / 24) + up * math.sin(math.tau * k / 24)
		ring.append(tree.ray_cast(middle + way * 0.45, -way)[0] + way * 0.010)
	tube("Collar", ring, 0.016, "strap", 6)
	x, y, z = ring[18]
	y -= 0.012
	mt.rings("Bell", [[(r * math.cos(a), y + r * math.sin(a), z + h) for a in (math.tau * k / 14 for k in range(14))] for r, h in ((0.016, -0.010), (0.038, -0.022), (0.045, -0.066), (0.055, -0.102))], "brass")
	ball("Clapper", (0, y, z - 0.106), (0.016,) * 3, "strap", sub=1)


def fawn_body():
	cow_body("fawn", 11.3)


def fawn_head():
	cow_head("fawn", 0.012)


def cow_leg(front):
	coat = lambda p: 1 if p.z < -(0.72 if front else 0.75) else 0
	bend = -0.02 if front else 0.07
	low = -0.76 if front else -0.80
	flesh("Leg", [[(0, 0, 0.02, (0.095, 0.115, 0.13)), (0, bend * 0.2, -0.18, (0.080, 0.092, 0.11)), (0, bend, -0.37, (0.058, 0.064, 0.07)), (0, bend * 0.75, -0.58, (0.044, 0.046, 0.06)), (0, bend * 0.45 - 0.01, low + 0.12, (0.054, 0.058, 0.05)), (0, bend * 0.45 - 0.035, low + 0.045, (0.066, 0.076, 0.042))]],
		0.018, 700, ["milk", "hoof"], coat)


def cow_front():
	cow_leg(True)


def cow_hind():
	cow_leg(False)


def goat_body(hue="dusk", high=0.68):
	coat = lambda p: 1 if p.z > high - abs(p.x) * 0.35 + patch(p, 1.0, 5.0) * 0.05 or p.y < -0.36 and p.z > 0.55 else 0
	flesh("Body", [
		[(0, -0.35, 0.62, (0.115, 0.10, 0.145)), (0, -0.22, 0.59, (0.150, 0.14, 0.175)), (0, 0.02, 0.56, (0.180, 0.16, 0.185)), (0, 0.23, 0.58, (0.165, 0.14, 0.175)), (0, 0.36, 0.62, (0.115, 0.09, 0.125))],
		[(-0.10, -0.26, 0.54, (0.065, 0.08, 0.12)), (-0.10, -0.27, 0.47, 0.055)], [(0.10, -0.26, 0.54, (0.065, 0.08, 0.12)), (0.10, -0.27, 0.47, 0.055)],
		[(-0.10, 0.29, 0.57, (0.075, 0.10, 0.13)), (-0.10, 0.29, 0.49, 0.066)], [(0.10, 0.29, 0.57, (0.075, 0.10, 0.13)), (0.10, 0.29, 0.49, 0.066)],
	], 0.016, 2600, ["fleece", hue], coat)
	ball("Tail", (0, 0.45, 0.735), (0.032, 0.040, 0.066), hue, (-0.6, 0, 0))
	ball("Tail", (0, 0.475, 0.735), (0.022, 0.028, 0.055), "fleece", (-0.6, 0, 0))


def goat_head(hue="dusk"):
	def coat(p):
		if abs(abs(p.x) - 0.040) < 0.013 + 0.012 * (p.y > -0.32) and -0.42 < p.y < -0.26 and p.z > 0.22:
			return 0
		return 1 if p.y > -0.385 or p.z > 0.26 else 0
	flesh("Head", [
		[(0, 0.03, -0.03, (0.090, 0.085, 0.125)), (0, -0.07, 0.09, (0.070, 0.075, 0.10)), (0, -0.16, 0.22, (0.062, 0.065, 0.075))],
		[(0, -0.19, 0.285, (0.074, 0.072, 0.072)), (0, -0.28, 0.265, (0.066, 0.06, 0.064)), (0, -0.38, 0.215, (0.045, 0.045, 0.046)), (0, -0.435, 0.190, (0.047, 0.033, 0.040))],
		[(-0.035, -0.24, 0.225, 0.042), (-0.022, -0.36, 0.185, 0.026)], [(0.035, -0.24, 0.225, 0.042), (0.022, -0.36, 0.185, 0.026)],
	], 0.0095, 2400, ["fleece", hue], coat)
	look(0.056, -0.275, 0.300, 0.0185, 0.35, hue)
	for s in (-1, 1):
		ball("Nostril", (s * 0.020, -0.4645, 0.203), (0.008, 0.005, 0.006), "eye", (0.3, 0, s * 0.4), 1)
		ear(s, (s * 0.058, -0.185, 0.318), 0.135, 0.033, 0.055, hue, "inner")
		tube("Horn", [(s * 0.030, -0.205, 0.345), (s * 0.040, -0.185, 0.415), (s * 0.055, -0.130, 0.465), (s * 0.070, -0.065, 0.465)], 0.016, "horn", 8, 0.005)
	tube("Smile", [(-0.032, -0.455, 0.170), (-0.016, -0.467, 0.164), (0.016, -0.467, 0.164), (0.032, -0.455, 0.170)], 0.0024, "eye", 5)
	mt.rings("Beard", [[(w * math.cos(a), -0.392 + y + w * 0.8 * math.sin(a), z) for a in (math.tau * k / 10 for k in range(10))] for w, y, z in ((0.020, 0.0, 0.175), (0.026, 0.004, 0.150), (0.021, 0.008, 0.118), (0.012, 0.006, 0.085), (0.003, -0.002, 0.058))], "fleece")


def tan_body():
	goat_body("tan", 0.60)


def tan_head():
	goat_head("tan")


def goat_leg(front):
	bend = -0.012 if front else 0.045
	low = -0.445 if front else -0.465
	coat = lambda p: 2 if p.z < low + 0.040 else (1 if p.z < -0.23 else 0)
	flesh("Leg", [[(0, 0, 0.01, (0.050, 0.062, 0.075)), (0, bend * 0.2, -0.10, (0.042, 0.050, 0.06)), (0, bend, -0.22, (0.029, 0.033, 0.04)), (0, bend * 0.75, -0.34, (0.022, 0.024, 0.03)), (0, bend * 0.45 - 0.006, low + 0.065, (0.027, 0.030, 0.028)), (0, bend * 0.45 - 0.018, low + 0.024, (0.032, 0.040, 0.022))]],
		0.009, 520, ["fleece", "dusk", "hoof"], coat)


def goat_front():
	goat_leg(True)


def goat_hind():
	goat_leg(False)


def curls(middle, size, n, r, seed, keep=lambda p: True):
	"""Puffs all over an egg, as a summer cloud is made: [(x, y, z, r)] each by itself."""
	random.seed(seed)
	out = []
	for k in range(n):
		up = 1 - 2 * (k + 0.5) / n
		a = k * math.pi * (3 - math.sqrt(5)) + random.uniform(-0.2, 0.2)
		flat = math.sqrt(max(0.0, 1 - up * up))
		p = Vector((middle[0] + math.cos(a) * flat * size[0], middle[1] + math.sin(a) * flat * size[1], middle[2] + up * size[2]))
		if keep(p):
			q = r * random.uniform(0.80, 1.22)
			out.append([(p.x, p.y, p.z, q), (p.x, p.y, p.z + 0.004, q)])
	return out


def sheep_body(wool="cloud", seed=5):
	"""Fleece as light as the clouds she sleeps among, and two little legs' worth of thigh under it."""
	flesh("Body", [
		[(0, -0.24, 0.62, (0.20, 0.17, 0.20)), (0, 0.02, 0.61, (0.245, 0.20, 0.225)), (0, 0.27, 0.63, (0.21, 0.17, 0.205))],
	] + curls((0, 0.02, 0.63), (0.225, 0.40, 0.205), 74, 0.088, seed), 0.0125, 5200, [wool], lambda p: 0)
	for k, one in enumerate(((0, 0.475, 0.66, 0.062), (0.018, 0.520, 0.625, 0.048), (-0.012, 0.535, 0.580, 0.040))):
		ball("Tail", one[:3], (one[3],) * 3, wool)


def sheep_head(wool="cloud", face="plum", seed=9):
	flesh("Head", [
		[(0, 0.02, -0.02, (0.085, 0.085, 0.115)), (0, -0.09, 0.07, (0.072, 0.075, 0.095)), (0, -0.17, 0.16, (0.064, 0.065, 0.075))],
		[(0, -0.19, 0.205, (0.078, 0.076, 0.078)), (0, -0.28, 0.180, (0.068, 0.062, 0.066)), (0, -0.37, 0.130, (0.049, 0.046, 0.048)), (0, -0.415, 0.108, (0.047, 0.032, 0.039))],
		[(-0.036, -0.25, 0.145, 0.042), (-0.022, -0.35, 0.102, 0.026)], [(0.036, -0.25, 0.145, 0.042), (0.022, -0.35, 0.102, 0.026)],
	], 0.0095, 2200, [face], lambda p: 0)
	look(0.0585, -0.285, 0.212, 0.0205, 0.35, face)
	for s in (-1, 1):
		ball("Nostril", (s * 0.018, -0.4435, 0.118), (0.007, 0.004, 0.005), "petal", (0.3, 0, s * 0.4), 1)
		ear(s, (s * 0.062, -0.190, 0.232), 0.150, 0.036, 0.075, face, "petal")
	tube("Smile", [(-0.030, -0.434, 0.090), (-0.014, -0.446, 0.084), (0.014, -0.446, 0.084), (0.030, -0.434, 0.090)], 0.0022, "petal", 5)
	flesh("Ruff", curls((0, -0.02, 0.035), (0.105, 0.085, 0.120), 26, 0.058, seed) + curls((0, -0.115, 0.115), (0.085, 0.060, 0.085), 18, 0.046, seed + 1, lambda p: p.y > -0.17), 0.0110, 1900, [wool], lambda p: 0)
	flesh("Cap", curls((0, -0.195, 0.285), (0.060, 0.060, 0.030), 13, 0.040, seed + 2) + [[(0, -0.195, 0.275, 0.055), (0, -0.215, 0.285, 0.050)]], 0.0090, 900, [wool], lambda p: 0)


def mist_body():
	sheep_body("mist", 21)


def mist_head():
	sheep_head("mist", "slate", 31)


def sheep_leg(front):
	bend = -0.010 if front else 0.036
	low = -0.405 if front else -0.425
	coat = lambda p: 1 if p.z < low + 0.040 else 0
	flesh("Leg", [[(0, 0, 0.01, (0.050, 0.060, 0.070)), (0, bend * 0.2, -0.10, (0.042, 0.048, 0.055)), (0, bend, -0.21, (0.031, 0.034, 0.04)), (0, bend * 0.75, -0.31, (0.025, 0.027, 0.03)), (0, bend * 0.45 - 0.006, low + 0.065, (0.029, 0.032, 0.028)), (0, bend * 0.45 - 0.018, low + 0.024, (0.034, 0.042, 0.022))]],
		0.009, 520, ["plum", "hoof"], coat)


def sheep_front():
	sheep_leg(True)


def sheep_hind():
	sheep_leg(False)


def shed():
	"""Open in front: posts on stones, boards behind and at the sides, a roof that slopes back, hay in a rack and on the floor."""
	w, d = 3.6, 2.3
	for x in (-w / 2, 0, w / 2):
		for y, h in ((-d / 2, 2.40), (d / 2, 1.86)):
			slab("Foot stone", (x, y, -0.14), (0.32, 0.32, 0.86), paint("stoneg"), 0.03, (0, 0, random.uniform(-0.1, 0.1)))
			slab("Post", (x, y, h / 2 + 0.20), (0.15, 0.15, h - 0.20), paint("bark"), 0.016)
	slab("Beam", (0, -d / 2, 2.42), (w + 0.36, 0.15, 0.17), paint("bark"), 0.016)
	slab("Beam", (0, d / 2, 1.90), (w + 0.36, 0.15, 0.15), paint("bark"), 0.016)
	for s in (-1, 1):
		for x in (s * (w / 2 - 0.40),):
			slab("Brace", (x, -d / 2, 2.14), (0.72, 0.085, 0.085), paint("bark"), 0.010, (0, -s * -0.78, 0))
	for k in range(9):       # boards behind
		z = 0.36 + k * 0.170
		slab("Board", (random.uniform(-0.01, 0.01), d / 2 - 0.10, z), (w - 0.06, 0.035, 0.160), paint("honey"), 0.008, (0, random.uniform(-0.004, 0.004), 0))
	for s in (-1, 1):        # half a wall at each side
		for k in range(6):
			slab("Board", (s * (w / 2 - 0.02), 0, 0.36 + k * 0.170), (0.035, d - 0.17, 0.160), paint("honey"), 0.008)
		slab("Rail", (s * (w / 2 - 0.02), 0, 1.33), (0.10, d - 0.17, 0.06), paint("bark"), 0.010)
	slope = math.atan2(0.52, d)
	mid = 2.27
	slab("Roof", (0, 0, mid), (w + 0.56, (d + 0.70) / math.cos(slope), 0.05), paint("bark"), 0.006, (-slope, 0, 0))
	for r in range(9):
		t = (r + 0.5) / 9
		y = d / 2 + 0.36 - (d + 0.72) * t
		z = mid - y * math.tan(slope) + 0.055
		for k in range(18):
			x = -(w + 0.60) / 2 + (k + (0.5 if r % 2 else 0.25)) * (w + 0.60) / 18
			slab("Shingle", (x, y, z + random.uniform(-0.005, 0.005)), (0.228, 0.47, 0.026), paint("shingle"), 0.006, (-slope + 0.075, random.uniform(-0.02, 0.02), random.uniform(-0.03, 0.03)))
	for s in (-1, 1):
		moon("Moon", (s * (w / 2 + 0.05), -d / 2 - 0.30, 2.72), 0.12, "brass", 0.03, -40, math.pi / 2)
	lamp((0, -d / 2 - 0.16, 2.14), 0.06, "spark", 0.14)
	for x in [-1.1 + 0.2 * k for k in range(12)]:       # the rack
		tube("Bar", [(x, d / 2 - 0.20, 0.72), (x, d / 2 - 0.50, 1.28)], 0.016, "bark", 6)
	tube("Bar", [(-1.2, d / 2 - 0.50, 1.28), (1.2, d / 2 - 0.50, 1.28)], 0.026, "bark", 7)
	tube("Bar", [(-1.2, d / 2 - 0.19, 0.71), (1.2, d / 2 - 0.19, 0.71)], 0.026, "bark", 7)
	straw((0, d / 2 - 0.33, 1.10), (1.10, 0.13, 0.24), 190)
	straw((0, 0.05, 0.03), (1.55, 0.88, 0.05), 330)


def straw(at, size, n):
	"""A heap with its stalks showing."""
	ball("Hay", at, size, "hay", sub=3)
	bm = bmesh.new()
	for _ in range(n):
		a, up = random.uniform(0, math.tau), math.acos(random.uniform(0.0, 1.0))
		p = Vector((math.cos(a) * math.sin(up) * size[0], math.sin(a) * math.sin(up) * size[1], math.cos(up) * size[2]))
		way = Vector((random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(-0.15, 0.35))).normalized() * random.uniform(0.07, 0.15)
		side = way.cross(Vector((0, 0, 1))).normalized() * 0.005
		q = [bm.verts.new(p + o) for o in (-way + side, -way - side, way - side, way + side)]
		top = [bm.verts.new(p + o + Vector((0, 0, 0.007))) for o in (-way, way)]
		for f in ((q[0], q[3], top[1], top[0]), (q[2], q[1], top[0], top[1])):
			bm.faces.new(f)
	part("Stalks", bm, paint("hay"), loc=at)


if __name__ == "__main__":
	args = sys.argv[sys.argv.index("--") + 1:]
	out = Path(args[0])
	out.mkdir(parents=True, exist_ok=True)
	for build in (cow_body, cow_head, fawn_body, fawn_head, cow_front, cow_hind, goat_body, goat_head, tan_body, tan_head, goat_front, goat_hind, sheep_body, sheep_head, mist_body, mist_head, sheep_front, sheep_hind, shed):
		name = "pen_" + build.__name__
		if len(args) > 2 and not any(w in name for w in args[2].split(",")):
			continue
		mt.reset()
		random.seed(name)
		build()
		bpy.context.view_layer.update()
		if len(args) > 1:
			bpy.ops.wm.save_as_mainfile(filepath=str(Path(args[1]) / (name + ".blend")))
		for ob in [o for o in bpy.context.scene.objects if o.type == "MESH"]:
			bpy.context.view_layer.objects.active = ob
			for mod in list(ob.modifiers):
				bpy.ops.object.select_all(action="DESELECT")
				ob.select_set(True)
				bpy.ops.object.modifier_apply(modifier=mod.name)
		objects = [o for o in bpy.context.scene.objects if o.type == "MESH"]
		craft.finish(objects)
		craft.write(out / (name + ".glb"))
		print("MADE", name, sum(len(p.vertices) - 2 for o in objects for p in o.data.polygons), "triangles")
