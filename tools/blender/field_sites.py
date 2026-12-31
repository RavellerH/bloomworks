# What stands at the edge of a field (scripts/build/field_view.gd): the basket that fills, and the round of stone before it.
# Run: blender -b --python tools/blender/field_sites.py -- <out folder> [<folder for the .blend files>]
import math
import random
import sys
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import craft
import magitech as mt
from magitech import curve, lathe, paint, part, soften, tube

mt.COLORS.update({"stoneg": "a8a2a6", "inside": "7a5a34"})
craft.KINDS.update({"stoneg": craft.STONE, "inside": craft.CLOTH})


def field_basket():
	soften(part("Foot", lathe([(0, -0.10), (0.46, -0.10), (0.48, 0.02), (0.45, 0.055), (0, 0.060)], 28), paint("stoneg")), 0)
	rows = 8
	for r in range(rows):      # woven: every other round a little out
		z = 0.085 + r * 0.046
		rad = 0.27 + 0.085 * math.sin(math.pi * 0.5 * (r / rows))
		pts = []
		for k in range(21):
			a, out = math.tau * k / 20, rad + 0.011 * (1 if (k + r) % 2 else -1) * (0 if k in (0, 20) else 1)
			pts.append((out * math.cos(a), out * math.sin(a), z))
		tube("Weave", pts, 0.024, "honey", 5)
	part("Lining", lathe([(0, 0.075), (0.235, 0.075), (0.315, 0.44)], 20), paint("inside"))
	for k in range(10):
		a = math.tau * (k + 0.5) / 10
		tube("Stake", [(0.285 * math.cos(a), 0.285 * math.sin(a), 0.06), (0.366 * math.cos(a), 0.366 * math.sin(a), 0.45)], 0.012, "bark", 5)
	part("Rim", mt.torus(0.352, 0.028, 28, 6), paint("bark"), loc=(0, 0, 0.455))
	for s in (-1, 1):
		tube("Handle", curve((s * 0.35, -0.11, 0.45), (s * 0.49, -0.10, 0.63), (s * 0.49, 0.10, 0.63), (s * 0.35, 0.11, 0.45), 8), 0.018, "bark", 6)


def field_mark():
	soften(part("Round", lathe([(0, -0.12), (0.78, -0.12), (0.80, 0.02), (0.76, 0.05), (0, 0.055)], 36), paint("stoneg")), 0)
	part("Round wire", mt.torus(0.68, 0.013, 36, 6), paint("brass"), loc=(0, 0, 0.056))
	mt.runes("Letters", 0.56, 0.060, 12, "aurasky", 0.08)


if __name__ == "__main__":
	args = sys.argv[sys.argv.index("--") + 1:]
	out = Path(args[0])
	out.mkdir(parents=True, exist_ok=True)
	for build in (field_basket, field_mark):
		mt.reset()
		random.seed(build.__name__)
		build()
		bpy.context.view_layer.update()
		if len(args) > 1:
			bpy.ops.wm.save_as_mainfile(filepath=str(Path(args[1]) / (build.__name__ + ".blend")))
		for ob in [o for o in bpy.context.scene.objects if o.type == "MESH"]:
			bpy.context.view_layer.objects.active = ob
			for mod in list(ob.modifiers):
				bpy.ops.object.select_all(action="DESELECT")
				ob.select_set(True)
				bpy.ops.object.modifier_apply(modifier=mod.name)
		objects = [o for o in bpy.context.scene.objects if o.type == "MESH"]
		craft.finish(objects)
		craft.write(out / (build.__name__ + ".glb"))
		print("MADE", build.__name__, sum(len(p.vertices) - 2 for o in objects for p in o.data.polygons), "triangles")
