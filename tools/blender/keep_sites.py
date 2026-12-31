# What things are kept in in the castle's library (scripts/town/keeping_room.gd). keep_case: one bay of the case for
# the oldest things, three shelves under an arch; six stand side by side. keep_fish, keep_flowers: boards on the wall.
# keep_stones: a low case for under a window. keep_little_*: what she may have of each at home. Made with the machines' kit, wood and brass.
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


def crest(top, wide, y, big=1.0):
	"""The moon and the two sprays that stand on all of them."""
	moon("Case moon", (0, y, top + 0.080 * big), 0.075 * big, "brass", 0.022, -40)
	for s in (-1, 1):
		tube("Crest", curve((s * 0.09, y, top + 0.012), (s * wide * 0.20, y, top + 0.13 * big), (s * wide * 0.32, y, top - 0.01), (s * wide * 0.45, y, top + 0.014), 16), 0.012, "rosegold", 8, 0.006)
		dot("Crest bead", (s * wide * 0.45, y, top + 0.016), 0.015, "brass")


def board(cols, rows, w, h, foot, back):
	"""A shallow case that hangs on the wall, with a place for each thing in it."""
	wide, high = cols * w, rows * h
	mid = foot + high / 2
	slab("Back", (0, 0.055, mid), (wide + 0.10, 0.020, high + 0.10), paint(back), 0.0)
	for side in (-1, 1):
		slab("Frame", (side * (wide / 2 + 0.045), 0, mid), (0.09, 0.15, high + 0.18), paint("bark"), 0.012)
		tube("Frame bead", [(side * (wide / 2 + 0.006), -0.072, foot), (side * (wide / 2 + 0.006), -0.072, foot + high)], 0.008, "brass", 8)
		z = foot - 0.045 if side < 0 else foot + high + 0.045
		slab("Frame", (0, 0, z), (wide, 0.142, 0.09), paint("bark"), 0.012)
	slab("Cornice", (0, -0.012, foot + high + 0.110), (wide + 0.24, 0.19, 0.045), paint("honey"), 0.012)
	slab("Sill", (0, -0.012, foot - 0.105), (wide + 0.22, 0.18, 0.035), paint("honey"), 0.012)
	for c in range(1, cols):
		slab("Bar", (-wide / 2 + c * w, -0.008, mid), (0.022, 0.110, high), paint("honey"), 0.005)
	for r in range(1, rows):
		slab("Bar", (0, -0.008, foot + r * h), (wide, 0.110, 0.022), paint("honey"), 0.005)
	for c in range(cols):
		for r in range(rows):
			x, z = -wide / 2 + (c + 0.5) * w, foot + r * h + 0.034
			slab("Label", (x, -0.040, z), (min(0.17, w * 0.6), 0.008, 0.032), paint("brass"), 0.004)
			slab("Label line", (x, -0.0452, z), (min(0.11, w * 0.4), 0.003, 0.005), paint("ink"), 0.0)
	crest(foot + high + 0.135, wide, -0.01)


def keep_fish():
	board(4, 4, 0.50, 0.34, 0.66, "waterglaze")
	random.seed(4)
	for c in range(4):      # a few bubbles in each
		for r in range(4):
			for k in range(3):
				dot("Bubble", (-1.0 + c * 0.5 + random.choice((0.05, 0.09, 0.41, 0.45)), 0.040, 0.66 + r * 0.34 + random.uniform(0.09, 0.30)), random.uniform(0.006, 0.012), "pearl", (1, 0.4, 1))


def keep_flowers():
	board(5, 2, 0.32, 0.56, 0.84, "page")


def keep_stones():
	"""A low case for under a window: two shelves of five, each with a small round stand."""
	wide = 2.50
	slab("Foot", (0, 0, 0.05), (wide, 0.40, 0.10), paint("bark"), 0.010)
	slab("Back", (0, 0.185, 0.72), (wide, 0.022, 1.24), paint("night"), 0.0)
	for z in (0.30, 0.84):
		slab("Shelf", (0, 0.0, z - 0.018), (wide - 0.06, 0.38, 0.034), paint("honey"), 0.006)
		tube("Shelf lip", [(-wide / 2 + 0.03, -0.186, z - 0.016), (wide / 2 - 0.03, -0.186, z - 0.016)], 0.010, "brass", 8)
	slab("Chest", (0, 0.0, 0.19), (wide - 0.02, 0.38, 0.19), paint("honey"), 0.008)
	for k in range(6):
		x = -wide / 2 + 0.03 + k * (wide - 0.06) / 5
		slab("Side", (x, 0.0, 0.80), (0.036, 0.385, 1.06), paint("honey" if 0 < k < 5 else "bark"), 0.006)
		dot("Side knob", (x, -0.200, 1.32), 0.020, "brass")
	for k in range(5):
		x = -wide / 2 + 0.03 + (k + 0.5) * (wide - 0.06) / 5
		slab("Drawer", (x, -0.190, 0.19), (0.40, 0.018, 0.13), paint("bark"), 0.006)
		dot("Drawer knob", (x, -0.208, 0.19), 0.016, "brass")
		for z in (0.30, 0.84):
			soften(part("Stand", lathe([(0, 0), (0.135, 0), (0.140, 0.010), (0.120, 0.030), (0, 0.034)], 28), paint("satin"), loc=(x, 0.0, z)), 0)
			slab("Label", (x, -0.172, z + 0.018), (0.17, 0.008, 0.036), paint("brass"), 0.004, (math.radians(-24), 0, 0))
			slab("Label line", (x, -0.1772, z + 0.020), (0.11, 0.003, 0.005), paint("ink"), 0.0, (math.radians(-24), 0, 0))
	for z in (0.80, 1.31):
		slab("Case light", (0, -0.12, z), (wide - 0.4, 0.014, 0.008), paint("spark"), 0.003)
	slab("Lid", (0, 0, 1.345), (wide + 0.04, 0.42, 0.040), paint("bark"), 0.010)
	slab("Cornice", (0, -0.008, 1.385), (wide + 0.10, 0.45, 0.036), paint("honey"), 0.012)


def keep_little_fish():
	board(2, 2, 0.34, 0.25, -0.25, "waterglaze")


def keep_little_flowers():
	board(3, 1, 0.26, 0.42, -0.21, "page")


def keep_little_stones():
	"""Three stands on a board, each a little higher than the one before."""
	slab("Foot", (0, 0, 0.018), (0.78, 0.25, 0.036), paint("bark"), 0.008)
	tube("Foot bead", [(-0.375, -0.122, 0.030), (0.375, -0.122, 0.030)], 0.007, "brass", 8)
	for k, high in enumerate((0.030, 0.060, 0.030)):
		x = -0.25 + 0.25 * k
		slab("Step", (x, 0.0, 0.034 + high / 2), (0.215, 0.20, high), paint("honey"), 0.008)
		soften(part("Stand", lathe([(0, 0), (0.090, 0), (0.094, 0.007), (0.080, 0.018), (0, 0.020)], 24), paint("satin"), loc=(x, 0, 0.034 + high)), 0)


mt.COLORS.update({"waterglaze": "2f5f86", "page": "e9dcc0"})
craft.KINDS.update({"waterglaze": craft.GLAZE, "page": craft.CLOTH})
FINE = {"Case star", "Label line", "Drawer rose", "Bubble"}


if __name__ == "__main__":
	args = sys.argv[sys.argv.index("--") + 1:]
	out = Path(args[0])
	out.mkdir(parents=True, exist_ok=True)
	for build in (keep_case, keep_fish, keep_flowers, keep_stones, keep_little_fish, keep_little_flowers, keep_little_stones):
		name = build.__name__
		mt.reset()
		random.seed(name)
		build()
		bpy.context.view_layer.update()
		if len(args) > 1:
			bpy.ops.wm.save_as_mainfile(filepath=str(Path(args[1]) / (name + ".blend")))
		objects = [ob for ob in bpy.context.scene.objects if ob.type == "MESH"]
		for ob in objects:
			bpy.context.view_layer.objects.active = ob
			for mod in list(ob.modifiers):
				bpy.ops.object.select_all(action="DESELECT")
				ob.select_set(True)
				bpy.ops.object.modifier_apply(modifier=mod.name)
		fine = [ob for ob in objects if ob.name.split(".")[0] in FINE]
		if fine:
			join(fine, "Fine")
		objects = [ob for ob in bpy.context.scene.objects if ob.type == "MESH"]
		craft.finish(objects)
		craft.write(out / (name + ".glb"))
		print("MADE", name, sum(len(p.vertices) - 2 for o in objects for p in o.data.polygons), "triangles")
