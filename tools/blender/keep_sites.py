# The case in the castle's library where the oldest things are kept (scripts/town/keeping_room.gd): one bay of it,
# three shelves under an arch. Six stand side by side. Made with the machines' kit, wood and brass.
# The front is -Y, metres, floor at 0, the wall at y = 0.22.
# Run: blender -b --python tools/blender/keep_sites.py -- <out folder> [folder for the .blend]
import math
import random
import sys
from pathlib import Path

import bmesh
import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import craft
import magitech as mt
from magitech import curve, dot, join, lamp, lathe, moon, paint, part, smooth, soften, tube
from craft import slab

WIDE = 1.02
SHELVES = (0.52, 1.04, 1.56)
TOP = 2.20


def arch(x, foot, high, n=26):
	return [(x * math.cos(a), foot + high * math.sin(a)) for a in (math.pi - math.pi * k / n for k in range(n + 1))]


def spandrels():
	"""The board over the arch: wood from the round of it up to the cornice."""
	bm = bmesh.new()
	line = arch(0.415, 1.90, 0.20)
	rows = []
	for y in (-0.215, -0.185):
		rows.append(([bm.verts.new((x, y, z)) for x, z in line], [bm.verts.new((x, y, TOP)) for x, _ in line]))
	(a, b), (c, d) = rows
	for k in range(len(line) - 1):
		bm.faces.new((a[k], a[k + 1], b[k + 1], b[k]))
		bm.faces.new((c[k + 1], c[k], d[k], d[k + 1]))
		bm.faces.new((a[k + 1], a[k], c[k], c[k + 1]))
	soften(part("Spandrel", bm, paint("honey")), 0)


def keep_case():
	slab("Foot", (0, 0.0, 0.05), (WIDE, 0.44, 0.10), paint("bark"), 0.010)
	slab("Chest", (0, 0.015, 0.29), (WIDE, 0.41, 0.38), paint("honey"), 0.008)
	for x in (-0.235, 0.235):      # two drawers, each a frame round a panel
		slab("Drawer", (x, -0.196, 0.29), (0.43, 0.022, 0.31), paint("bark"), 0.008)
		slab("Drawer face", (x, -0.208, 0.29), (0.36, 0.018, 0.24), paint("honey"), 0.010)
		dot("Drawer knob", (x, -0.232, 0.29), 0.020, "brass", (1, 0.8, 1))
		part("Drawer rose", lathe([(0, 0), (0.030, 0), (0.024, 0.006), (0, 0.008)], 16), paint("rosegold"), loc=(x, -0.216, 0.29), rot=(math.pi / 2, 0, 0))
	slab("Sill", (0, -0.005, SHELVES[0] - 0.022), (WIDE, 0.46, 0.036), paint("bark"), 0.010)
	slab("Back", (0, 0.205, 1.36), (WIDE, 0.022, 1.68), paint("night"), 0.0)
	random.seed(18)
	for k in range(26):      # a night sky behind them, small and far
		x, z = random.uniform(-0.40, 0.40), random.uniform(0.62, 2.02)
		if min(abs(z - s) for s in SHELVES) > 0.05:
			dot("Case star", (x, 0.192, z), random.choice((0.004, 0.006, 0.009)), "brass", (1, 0.4, 1))
	for side in (-1, 1):
		slab("Side", (side * 0.485, 0.01, 1.35), (0.05, 0.40, 1.68), paint("honey"), 0.006)
		post = [(0, 0.0), (0.040, 0.0), (0.040, 0.05), (0.026, 0.075), (0.034, 0.11), (0.026, 0.15), (0.024, 0.75), (0.032, 0.80), (0.024, 0.85), (0.022, 1.42), (0.034, 1.47), (0.026, 1.50), (0.040, 1.54), (0.040, 1.66), (0, 1.66)]
		soften(part("Column", lathe(post, 18), paint("bark"), loc=(side * 0.470, -0.200, SHELVES[0] - 0.004)), 0)
		for z in (0.80, 1.47):
			part("Column band", lathe([(0.026, -0.006), (0.036, -0.006), (0.036, 0.006), (0.026, 0.006)], 18), paint("brass"), loc=(side * 0.470, -0.200, SHELVES[0] + z))
	for k, z in enumerate(SHELVES):
		if k:
			slab("Shelf", (0, 0.01, z - 0.016), (0.92, 0.38, 0.030), paint("honey"), 0.006)
			tube("Shelf lip", [(-0.445, -0.186, z - 0.014), (0.445, -0.186, z - 0.014)], 0.010, "brass", 8)
		soften(part("Cushion", lathe(smooth([(0, 0.0), (0.22, 0.0), (0.245, 0.014), (0.215, 0.030), (0, 0.034)], 3), 26), paint("satin"), loc=(0, 0.02, z), scale=(1.25, 0.60, 1)), 0)
		slab("Label", (0, -0.176, z + 0.022), (0.20, 0.008, 0.044), paint("brass"), 0.004, (math.radians(-24), 0, 0))
		slab("Label line", (0, -0.1815, z + 0.026), (0.13, 0.004, 0.005), paint("ink"), 0.0, (math.radians(-24), 0, 0))
		slab("Label line", (-0.012, -0.1770, z + 0.016), (0.105, 0.004, 0.004), paint("ink"), 0.0, (math.radians(-24), 0, 0))
	for z in (SHELVES[1] - 0.034, SHELVES[2] - 0.034):      # a line of light under each board
		slab("Case light", (0, -0.13, z), (0.62, 0.016, 0.008), paint("spark"), 0.003)
	spandrels()
	tube("Arch bead", [(x, -0.219, z) for x, z in arch(0.415, 1.90, 0.20)], 0.011, "brass", 8)
	lamp((0, -0.02, 2.05), 0.040, "spark", 0.09)
	slab("Lid", (0, 0.0, TOP + 0.010), (WIDE, 0.44, 0.030), paint("bark"), 0.006)
	slab("Cornice", (0, -0.012, TOP + 0.050), (WIDE, 0.475, 0.050), paint("honey"), 0.014)
	slab("Cornice top", (0, -0.020, TOP + 0.090), (WIDE, 0.50, 0.032), paint("bark"), 0.010)
	moon("Case moon", (0, -0.215, TOP + 0.205), 0.085, "brass", 0.024, -40)
	for s in (-1, 1):
		tube("Crest", curve((s * 0.10, -0.215, TOP + 0.125), (s * 0.22, -0.215, TOP + 0.27), (s * 0.34, -0.215, TOP + 0.10), (s * 0.45, -0.215, TOP + 0.125), 16), 0.013, "rosegold", 8, 0.006)
		dot("Crest bead", (s * 0.45, -0.215, TOP + 0.128), 0.017, "brass")


FINE = {"Case star", "Label line", "Drawer rose"}


if __name__ == "__main__":
	args = sys.argv[sys.argv.index("--") + 1:]
	out = Path(args[0])
	out.mkdir(parents=True, exist_ok=True)
	mt.reset()
	random.seed("keep_case")
	keep_case()
	bpy.context.view_layer.update()
	if len(args) > 1:
		bpy.ops.wm.save_as_mainfile(filepath=str(Path(args[1]) / "keep_case.blend"))
	objects = [ob for ob in bpy.context.scene.objects if ob.type == "MESH"]
	for ob in objects:
		bpy.context.view_layer.objects.active = ob
		for mod in list(ob.modifiers):
			bpy.ops.object.select_all(action="DESELECT")
			ob.select_set(True)
			bpy.ops.object.modifier_apply(modifier=mod.name)
	join([ob for ob in objects if ob.name.split(".")[0] in FINE], "Fine")
	objects = [ob for ob in bpy.context.scene.objects if ob.type == "MESH"]
	craft.finish(objects)
	craft.write(out / "keep_case.glb")
	print("MADE keep_case", sum(len(p.vertices) - 2 for o in objects for p in o.data.polygons), "triangles")
