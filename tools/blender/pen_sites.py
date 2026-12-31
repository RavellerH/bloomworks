# Who lives in a pen of her own and what stands in it (scripts/build/pen_view.gd). A hen comes in three: her body, her
# head on its neck (from where it turns), and one leg (from the hip).
# Run: blender -b --python tools/blender/pen_sites.py -- <out folder> [<folder for the .blend files>]
import math
import random
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import craft
import magitech as mt
from craft import slab
from magitech import lamp, moon, paint, part, tube

mt.COLORS.update({"straw": "d8b76a", "cream": "efe2cc", "russet": "a9623c", "coal": "4a3c44", "comb": "c4483f", "beak": "dba03e", "stoneg": "a8a2a6", "shingle": "6d6f9e", "eye": "1d1820", "white": "f4efe6", "down": "f3d672"})
craft.KINDS.update({"straw": craft.MATTE, "cream": craft.MATTE, "russet": craft.MATTE, "white": craft.MATTE, "down": craft.MATTE, "coal": craft.MATTE, "comb": craft.MATTE, "beak": craft.GLAZE, "stoneg": craft.STONE, "shingle": craft.WOOD, "eye": craft.GLAZE})
NECK = (-0.105, 0.285)      # y and z of where her neck turns
HIP = 0.165


def ball(name, at, size, color, rot=(0, 0, 0), sub=2):
	bm = bmesh.new()
	bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)
	return part(name, bm, paint(color), loc=at, rot=rot, scale=size)


def sweep(name, path, color, n=14):
	"""Rings along a way in the plane x = 0: [(y, z, half across, half up)]."""
	fine = []
	for i in range(len(path) - 1):
		a, b, c, d = (Vector(path[max(0, min(len(path) - 1, i + k))]) for k in (-1, 0, 1, 2))
		for j in range(3):
			t = j / 3
			fine.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
	fine.append(Vector(path[-1]))
	loops = []
	for i, p in enumerate(fine):
		q, r = fine[max(i - 1, 0)], fine[min(i + 1, len(fine) - 1)]
		along = Vector((r[0] - q[0], r[1] - q[1])).normalized()
		up = Vector((-along.y, along.x))
		w, h = max(p[2], 0.003), max(p[3], 0.003)
		loops.append([(w * math.cos(a), p[0] + up.x * h * math.sin(a), p[1] + up.y * h * math.sin(a)) for a in (math.tau * k / n for k in range(n))])
	return mt.rings(name, loops, color)


def hen_body(body="russet", neck="straw", tail="coal"):
	sweep("Body", [(0.215, 0.335, 0.02, 0.02), (0.16, 0.315, 0.075, 0.075), (0.08, 0.265, 0.118, 0.120), (-0.02, 0.240, 0.132, 0.130), (-0.10, 0.265, 0.108, 0.112), (-0.142, 0.315, 0.070, 0.072), (-0.150, 0.330, 0.010, 0.010)], body)
	for s in (-1, 1):
		ball("Wing", (s * 0.122, 0.035, 0.262), (0.026, 0.115, 0.074), body, (0.28, 0, s * 0.10))
		for k in range(4):
			ball("Wing feather", (s * (0.134 - 0.005 * k), 0.085 + 0.020 * k, 0.225 + 0.022 * k), (0.012, 0.075, 0.018), tail if k < 2 else neck, (0.30 + 0.06 * k, 0, s * 0.10), 1)
		ball("Thigh", (s * 0.055, 0.0, 0.165), (0.045, 0.055, 0.050), body, sub=1)
	for a in (-0.42, -0.22, 0.0, 0.22, 0.42):
		ball("Tail feather", (0.075 * math.sin(a), 0.225, 0.385 + 0.030 * math.cos(a * 2)), (0.011, 0.034, 0.100), tail, (-0.62, 0, -a * 0.9), 1)


def hen_head(neck="straw"):
	y0, z0 = NECK
	sweep("Neck", [(0.030, -0.030, 0.095, 0.100), (-0.012, 0.010, 0.098, 0.102), (-0.040, 0.060, 0.070, 0.074), (-0.056, 0.112, 0.050, 0.054), (-0.066, 0.156, 0.044, 0.047), (-0.085, 0.187, 0.034, 0.034), (-0.098, 0.205, 0.004, 0.004)], neck)
	for s in (-1, 1):
		ball("Eye", (s * 0.036, -0.186 - y0, 0.452 - z0), (0.007, 0.009, 0.009), "eye", sub=1)
		ball("Wattle", (s * 0.012, -0.212 - y0, 0.414 - z0), (0.009, 0.011, 0.020), "comb", sub=1)
	for y, z, r in ((-0.150, 0.500, 0.015), (-0.172, 0.510, 0.019), (-0.194, 0.503, 0.015)):
		ball("Comb", (0, y - y0, z - z0), (0.007, r * 0.85, r * 1.5), "comb", (-0.15, 0, 0), 1)
	bm = bmesh.new()
	bmesh.ops.create_cone(bm, segments=8, radius1=0.018, radius2=0.001, depth=0.05, cap_ends=True)
	part("Beak", bm, paint("beak"), loc=(0, -0.232 - y0, 0.444 - z0), rot=(math.radians(100), 0, 0), scale=(0.8, 1, 1))


def hen_leg():
	tube("Leg", [(0, 0, 0.0), (0, 0.012, 0.085 - HIP), (0, -0.002, 0.012 - HIP)], 0.009, "beak", 5)
	for t in (-0.5, 0.0, 0.5):
		tube("Toe", [(0, -0.002, 0.010 - HIP), (0.045 * math.sin(t), -0.002 - 0.052 * math.cos(t), 0.006 - HIP)], 0.0065, "beak", 4)
	tube("Toe", [(0, 0, 0.010 - HIP), (0, 0.032, 0.006 - HIP)], 0.006, "beak", 4)


def pale_body():
	hen_body("white", "cream", "straw")


def pale_head():
	hen_head("cream")


def chick():
	ball("Down", (0, 0.01, 0.075), (0.045, 0.056, 0.047), "down")
	ball("Down", (0, -0.032, 0.125), (0.031, 0.032, 0.031), "down")
	for s in (-1, 1):
		ball("Eye", (s * 0.024, -0.050, 0.132), (0.005, 0.006, 0.006), "eye", sub=1)
		ball("Wing", (s * 0.043, 0.012, 0.078), (0.010, 0.032, 0.022), "straw", sub=1)
		tube("Leg", [(s * 0.018, 0.0, 0.035), (s * 0.019, 0.0, 0.004), (s * 0.019, -0.022, 0.003)], 0.004, "beak", 5)
	ball("Beak", (0, -0.066, 0.123), (0.007, 0.014, 0.006), "beak", sub=1)


def coop():
	"""A small house on stone feet: boards, a shingle roof with a lantern, a ramp, and nests that open outside."""
	w, d = 2.3, 1.7
	for x in (-0.95, 0.95):
		for y in (-0.65, 0.65):
			slab("Foot stone", (x, y, -0.12), (0.30, 0.30, 0.90), paint("stoneg"), 0.03, (0, 0, random.uniform(-0.1, 0.1)))
	slab("Floor", (0, 0, 0.38), (w + 0.10, d + 0.10, 0.10), paint("bark"), 0.012)
	n = 12
	for side in (-1, 1):
		for k in range(n):      # upright boards, each a little its own
			x = -w / 2 + (k + 0.5) * w / n
			if side == -1 and abs(x + 0.55) < 0.24:
				slab("Board", (x, side * d / 2, 1.29), (w / n - 0.008, 0.045, 0.32), paint("cream"), 0.006)
				continue
			slab("Board", (x, side * d / 2 + random.uniform(-0.004, 0.004), 0.94), (w / n - 0.008, 0.045, 1.02), paint("cream"), 0.006)
		for k in range(9):
			y = -d / 2 + (k + 0.5) * d / 9
			top = 1.44 + (1 - abs(y) / (d / 2)) * 0.62
			slab("Board", (side * w / 2, y, (0.43 + top) / 2), (0.045, d / 9 - 0.008, top - 0.43), paint("cream"), 0.006)
	for x in (-w / 2, w / 2):
		for y in (-d / 2, d / 2):
			slab("Corner", (x, y, 0.95), (0.11, 0.11, 1.08), paint("bark"), 0.012)
	for y in (-d / 2 - 0.02, d / 2 + 0.02):
		slab("Rail", (0, y, 1.46), (w + 0.1, 0.09, 0.10), paint("bark"), 0.010)
	slab("Dark", (-0.55, -d / 2 + 0.05, 0.78), (0.46, 0.02, 0.72), paint("ink"), 0)
	for x in (-0.80, -0.30):
		slab("Door post", (x, -d / 2 - 0.02, 0.79), (0.055, 0.08, 0.74), paint("bark"), 0.008)
	slab("Door head", (-0.55, -d / 2 - 0.02, 1.16), (0.56, 0.08, 0.06), paint("bark"), 0.008)
	slab("Window", (0.45, -d / 2 - 0.026, 1.02), (0.52, 0.03, 0.44), paint("spark"), 0.004)
	for x in (0.18, 0.45, 0.72):
		slab("Window bar", (x, -d / 2 - 0.045, 1.02), (0.04 if x != 0.45 else 0.025, 0.04, 0.50), paint("bark"), 0.006)
	for z in (0.79, 1.02, 1.25):
		slab("Window bar", (0.45, -d / 2 - 0.045, z), (0.58, 0.04, 0.04 if z != 1.02 else 0.025), paint("bark"), 0.006)
	slope = math.atan2(0.72, d / 2 + 0.22)
	long = math.hypot(0.72, d / 2 + 0.22)
	for side in (-1, 1):
		slab("Roof", (0, side * (d / 2 + 0.22) / 2, 1.42 + 0.36), (w + 0.42, long, 0.05), paint("bark"), 0.006, (-side * slope, 0, 0))
		for r in range(7):
			t = (r + 0.5) / 7
			y, z = side * (d / 2 + 0.24) * (1 - t), 1.43 + 0.72 * t + 0.045
			for k in range(13):
				x = -(w + 0.46) / 2 + (k + (0.5 if r % 2 else 0.25)) * (w + 0.46) / 13
				slab("Shingle", (x, y, z + random.uniform(-0.006, 0.006)), (0.196, long / 7 * 1.45, 0.024), paint("shingle"), 0.006, (-side * (slope - 0.10), random.uniform(-0.02, 0.02), random.uniform(-0.03, 0.03)))
	tube("Ridge", [(-(w + 0.5) / 2, 0, 2.21), ((w + 0.5) / 2, 0, 2.21)], 0.048, "bark", 10)
	for s in (-1, 1):
		moon("Ridge moon", (s * (w + 0.42) / 2, 0, 2.36), 0.11, "brass", 0.03, -40, math.pi / 2)
	lamp((-0.55, -d / 2 - 0.16, 1.30), 0.055, "spark", 0.10)
	tilt = math.atan2(0.42, 0.95)
	slab("Ramp", (-0.55, -d / 2 - 0.50, 0.215), (0.42, 1.04, 0.035), paint("honey"), 0.006, (tilt, 0, 0))
	for k in range(6):
		t = (k + 0.5) / 6
		slab("Tread", (-0.55, -d / 2 - 0.02 - 0.95 * t, 0.43 - 0.42 * t + 0.022), (0.40, 0.030, 0.026), paint("bark"), 0.004, (tilt, 0, 0))
	slab("Nest box", (w / 2 + 0.22, 0, 0.72), (0.42, 1.24, 0.42), paint("honey"), 0.012)
	slab("Nest lid", (w / 2 + 0.24, 0, 0.98), (0.52, 1.34, 0.04), paint("shingle"), 0.010, (0, 0.24, 0))
	for y in (-0.31, 0.31):
		slab("Nest rib", (w / 2 + 0.437, y * 2, 0.72), (0.02, 0.05, 0.42), paint("bark"), 0.004)
	slab("Nest rib", (w / 2 + 0.437, 0, 0.72), (0.02, 0.05, 0.42), paint("bark"), 0.004)


def trough():
	slab("Trough", (0, 0, 0.13), (1.0, 0.26, 0.04), paint("honey"), 0.006)
	for s in (-1, 1):
		slab("Trough side", (0, s * 0.145, 0.20), (1.04, 0.03, 0.17), paint("honey"), 0.006, (s * -0.22, 0, 0))
		slab("Trough end", (s * 0.51, 0, 0.17), (0.045, 0.36, 0.26), paint("bark"), 0.010)
	ball("Feed", (0, 0, 0.20), (0.47, 0.115, 0.045), "straw")


if __name__ == "__main__":
	args = sys.argv[sys.argv.index("--") + 1:]
	out = Path(args[0])
	out.mkdir(parents=True, exist_ok=True)
	for build in (hen_body, hen_head, hen_leg, pale_body, pale_head, chick, coop, trough):
		name = "pen_" + build.__name__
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
