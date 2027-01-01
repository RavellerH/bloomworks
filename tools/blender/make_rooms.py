# What fills a room: curtains, wall cupboards, counters and sofas that go round corners, shelves, a low wall,
# rugs of other shapes. Run: blender -b --python tools/blender/make_rooms.py -- <folder> [names]
# Things that join keep to the quarter metre of the furniture grid: a counter, a sofa piece and a shelf are 1.0
# wide, and a corner piece reaches 0.5 to each neighbour. Fronts face Blender -Y. Wall things: middle at the origin.
import math
import random
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import craft  # noqa: E402
import make_furniture as mf  # noqa: E402
from make_furniture import material, slab, part, cyl, lathe, sphere, torus, box, reset, palette  # noqa: E402

craft.KINDS.update({"Sage": craft.CLOTH, "Oat": craft.CLOTH, "Wine": craft.CLOTH, "Ochre": craft.CLOTH, "Dusk": craft.CLOTH, "PaintSage": craft.MATTE,
	"PaintPale": craft.MATTE, "Slab": craft.STONE, "Lime": craft.MATTE, "Seam": craft.CLOTH})
OUT = Path(".")


def colours():
	c = palette()
	for name, tone, rough in (("Sage", "a3ac95", 0.9), ("Oat", "e9dcc3", 0.9), ("Wine", "8d4a5b", 0.9), ("Ochre", "d3a24e", 0.9), ("Dusk", "666a84", 0.9), ("Seam", "cdbd9f", 0.9),
			("PaintSage", "abb8a6", 0.6), ("PaintPale", "f1e8d6", 0.6), ("Slab", "b9b4b0", 0.5), ("Lime", "f3e9d8", 0.95), ("Copper", "c9784a", 0.35), ("Iron", "3f3c46", 0.5), ("CaseGlass", "cfe3e6", 0.1)):
		c[name] = material(name, tone, roughness=rough)
	return c


def beam(name, a, b, r, mat, seg=12):
	a, b = Vector(a), Vector(b)
	ob = part(name, cyl(r, r, (b - a).length, seg), mat, loc=a)
	ob.rotation_mode = "QUATERNION"
	ob.rotation_quaternion = Vector((0, 0, 1)).rotation_difference((b - a).normalized())
	return ob


def save(name):
	craft.dress([ob for ob in bpy.context.scene.objects if ob.type == "MESH"])
	bpy.ops.wm.save_as_mainfile(filepath=str(OUT / f"{name}.blend"), compress=True)
	craft.write(OUT / f"{name}.glb")
	print("WROTE", name, sum(len(ob.data.polygons) for ob in bpy.context.scene.objects if ob.type == "MESH"))


def skin(name, rows, mat, thick=0.006):
	"""Cloth from rows of points."""
	bm = bmesh.new()
	made = [[bm.verts.new(p) for p in row] for row in rows]
	for a, b in zip(made, made[1:]):
		for k in range(len(a) - 1):
			bm.faces.new((a[k], a[k + 1], b[k + 1], b[k]))
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	ob = craft._object(name, bm, mat)
	mod = ob.modifiers.new("Thick", "SOLIDIFY")
	mod.thickness = thick
	mod.offset = 0
	ob.data.shade_smooth()
	return ob


def drape(name, edges, z1, z0, mat, folds, y=-0.10, deep=0.034, rows=22, seed=1):
	"""A hanging cloth: `edges` says for a share of the way down (0..1) where its two sides are. Its pleats are
	narrow and even at the top, and join into fewer, deeper ones toward the hem."""
	rng = random.Random(seed)
	lean = [rng.uniform(-0.5, 0.5) for _ in range(6)]
	many = folds * 10
	out = []
	for j in range(rows + 1):
		t = j / rows
		a, b = edges(t)
		tight = min(1.0, abs(b - a) / 0.42)
		row = []
		for i in range(many + 1):
			u = i / many
			p = u * folds * math.tau
			fine = math.sin(p + lean[0] * t)
			wide = math.sin(p * 0.5 + lean[1] + lean[2] * t * 2.0)
			swell = (0.55 + 0.45 * t) * deep
			d = swell * (fine * (1.0 - 0.45 * t) + wide * 0.55 * t) + 0.006 * math.sin(7.0 * t + 5.0 * u + lean[3])
			x = a + (b - a) * u + 0.007 * math.sin(p * 2.0 + lean[4]) * t
			row.append((x, y + d * (0.6 + 0.4 * tight), z1 + (z0 - z1) * t + 0.008 * math.sin(p * 0.5 + lean[5]) * t))
		out.append(row)
	return skin(name, out, mat)


def rod(c, half, z, y=-0.10):
	beam("Rod", (-half, y, z), (half, y, z), 0.014, c["Iron"], 14)
	for s in (-1, 1):
		part("End", sphere(0.030, 16), c["gold"], loc=(s * (half + 0.015), y, z))
		part("EndRing", torus(0.018, 0.006, 16, 8), c["gold"], loc=(s * (half - 0.015), y, z), rot=(0, 90, 0))
		beam("Hook", (s * (half - 0.07), 0, z), (s * (half - 0.07), y, z), 0.009, c["Iron"], 10)
		part("Plate", cyl(0.030, 0.026, 0.010, 16), c["Iron"], loc=(s * (half - 0.07), 0, z), rot=(90, 0, 0))


def rings(c, x0, x1, z, many, y=-0.10):
	for k in range(many):
		part("Ring", torus(0.021, 0.0035, 16, 6), c["gold"], loc=(x0 + (x1 - x0) * (k + 0.5) / many, y, z - 0.004), rot=(0, 90, 0))


def band(c, s, x0, x1, z, mat):
	"""What holds a curtain back: a sash round it, and its knob on the wall."""
	mid, half = (x0 + x1) / 2, abs(x1 - x0) / 2 + 0.018
	rows = []
	for dz in (-0.030, -0.010, 0.010, 0.030):
		rows.append([(mid + math.cos(a) * half, -0.10 + math.sin(a) * 0.062, z + dz + 0.05 * s * math.cos(a)) for a in (math.tau * k / 28 for k in range(29))])
	skin("Sash", rows, mat, 0.007)
	part("Knob", sphere(0.022, 14), c["gold"], loc=(s * (abs(x0) + 0.028), -0.045, z + 0.05))
	beam("KnobStem", (s * (abs(x0) + 0.028), 0, z + 0.05), (s * (abs(x0) + 0.028), -0.045, z + 0.05), 0.008, c["gold"], 10)


def curtains(name, half, tall, cloth, sash, tie, hem=None, folds=7):
	reset()
	c = colours()
	z1, z0 = tall / 2 - 0.05, -tall / 2 + 0.01
	rod(c, half, z1 + 0.026)
	for s in (-1, 1):
		inner, outer = half * 0.26, half - 0.10
		def sides(t):
			if tie is None:
				return (s * (outer + 0.02 * t), s * (inner * 1.28 + 0.03 * math.sin(t * 3)))
			k = min(1.0, t / tie)
			ease = k * k * (3 - 2 * k)
			if t <= tie:
				return (s * outer, s * (inner + (outer - 0.17 - inner) * ease))
			q = (t - tie) / (1 - tie)
			out = math.sin(min(1.0, q * 1.6) * math.pi / 2)
			return (s * (outer + 0.02 * out), s * (outer - 0.17 - 0.12 * out))
		drape("Curtain", sides, z1, z0, c[cloth], folds, rows=30, seed=3 if s > 0 else 8)
		rings(c, s * outer, s * (inner if tie else inner * 1.28), z1 + 0.026, folds)
		if tie is not None:
			a, b = sides(tie)
			band(c, s, a, b, z1 + (z0 - z1) * tie, c[sash])
	if hem:
		drape("Valance", lambda t: (-half + 0.11, half - 0.11), z1 + 0.012, z1 - 0.20, c[hem], folds * 2 + 2, y=-0.140, deep=0.016, rows=8, seed=5)
	save(name)


def curtain_short():
	curtains("curtain_short", 0.95, 1.50, "Oat", "Sage", None, "Sage", 6)


def curtain_short_wide():
	curtains("curtain_short_wide", 1.60, 1.50, "Oat", "Sage", None, "Sage", 10)


def curtain_long():
	curtains("curtain_long", 0.95, 2.44, "Sage", "Oat", 0.60)


def curtain_wide():
	curtains("curtain_wide", 1.60, 2.44, "Dusk", "Ochre", 0.60, folds=9)


# ---- kitchen ----

def door(c, x, y, z, wide, tall, paint, knob=0, glass=False, turn=0.0):
	"""A door with a frame of four boards round a sunken panel. `y` is where its back is."""
	made = []
	w, r = 0.062, 0.024
	for s in (-1, 1):
		made.append(slab("Stile", (w, r, tall), paint, (s * (wide - w) / 2, -r / 2, 0), width=0.005, segments=2))
		made.append(slab("Rail", (wide - 2 * w, r * 0.94, w), paint, (0, -r / 2, s * (tall - w) / 2), width=0.005, segments=2))
	if glass:
		made.append(slab("Pane", (wide - 2 * w + 0.01, 0.004, tall - 2 * w + 0.01), c["CaseGlass"], (0, -0.008, 0), width=0))
		made.append(slab("Bar", (0.016, 0.014, tall - 2 * w), paint, (0, -0.013, 0), width=0.003))
		made.append(slab("Bar", (wide - 2 * w, 0.014, 0.016), paint, (0, -0.0125, 0), width=0.003))
	else:
		made.append(slab("Panel", (wide - 2 * w + 0.01, 0.010, tall - 2 * w + 0.01), paint, (0, -0.007, 0), width=0))
		made.append(slab("Field", (wide - 2 * w - 0.05, 0.012, tall - 2 * w - 0.05), paint, (0, -0.013, 0), width=0.008, segments=2))
	if knob:
		x_ = knob * (wide / 2 - 0.032)
		made.append(part("Knob", lathe([(0, 0), (0.008, 0), (0.007, 0.014), (0.017, 0.022), (0.016, 0.032), (0, 0.036)], 16), c["gold"], loc=(x_, -r, 0.0), rot=(90, 0, 0)))
		for dz in (-0.34, 0.34):
			made.append(part("Hinge", cyl(0.006, 0.006, 0.05, 10), c["gold"], loc=(-knob * (wide / 2 + 0.002), -r * 0.7, dz * tall - 0.025)))
	bpy.context.view_layer.update()
	at = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(turn), 4, "Z")
	for ob in made:
		ob.matrix_world = at @ ob.matrix_world
	return made


def plate_row(c, x, y, z, many, tone):
	for k in range(many):
		part("Plate", lathe([(0, 0), (0.05, 0), (0.085, 0.012), (0.083, 0.016), (0.048, 0.006), (0, 0.006)], 24), c[tone], loc=(x + k * 0.030, y, z + 0.085), rot=(0, 82, 0))


def cupboard_box(c, paint, back):
	for s in (-1, 1):
		slab("Side", (0.024, 0.30, 0.70), paint, (s * 0.486, -0.15, 0), width=0.004)
	slab("Floor", (0.95, 0.296, 0.024), paint, (0, -0.15, -0.336), width=0.004)
	slab("Roof", (0.95, 0.296, 0.024), paint, (0, -0.15, 0.336), width=0.004)
	slab("Back", (0.95, 0.012, 0.66), back, (0, -0.008, 0), width=0)
	slab("Cornice", (1.0, 0.345, 0.026), c["wood"], (0, -0.1725, 0.362), width=0.008, segments=2)
	slab("CorniceFoot", (0.996, 0.326, 0.018), c["dark"], (0, -0.164, 0.342), width=0.005)
	slab("Light rail", (0.99, 0.022, 0.034), c["wood"], (0, -0.292, -0.362), width=0.006)


def wall_cupboard():
	reset()
	c = colours()
	cupboard_box(c, c["PaintSage"], c["wood"])
	for s in (-1, 1):
		door(c, s * 0.243, -0.300, 0, 0.472, 0.664, c["PaintSage"], -s)
	save("wall_cupboard")


def wall_cupboard_glass():
	reset()
	c = colours()
	paint = c["PaintSage"]
	cupboard_box(c, paint, c["dark"])
	slab("Shelf", (0.95, 0.24, 0.020), c["wood"], (0, -0.135, -0.02), width=0.004)
	plate_row(c, -0.42, -0.12, -0.318, 7, "PaintPale")
	for k, x in enumerate((-0.03, 0.09, 0.21, 0.35)):       # cups below, jars above
		part("Cup", lathe([(0, 0), (0.026, 0), (0.040, 0.03), (0.042, 0.07), (0.038, 0.07), (0.034, 0.03), (0, 0.012)], 20), c["Dusk" if k % 2 else "PaintPale"], loc=(x, -0.13, -0.322))
	for x, tone, h in ((-0.38, "Ochre", 0.17), (-0.25, "Wine", 0.14), (-0.12, "leaf", 0.19), (0.12, "Copper", 0.15), (0.26, "PaintPale", 0.18), (0.38, "Ochre", 0.13)):
		part("Jar", lathe([(0, 0), (0.044, 0), (0.048, 0.02), (0.048, h * 0.8), (0.034, h * 0.92), (0.034, h), (0, h)], 20), c[tone], loc=(x, -0.13, -0.009))
		part("Cork", cyl(0.030, 0.034, 0.022, 16), c["wood"], loc=(x, -0.13, -0.010 + h))
	for s in (-1, 1):
		slab("Post", (0.05, 0.022, 0.65), paint, (s * 0.455, -0.303, 0), width=0.005, segments=2)
	slab("Middle", (0.05, 0.022, 0.65), paint, (0, -0.303, 0), width=0.005, segments=2)
	for z in (-0.300, 0.300):
		slab("Frame", (0.95, 0.020, 0.05), paint, (0, -0.302, z), width=0.005, segments=2)
	for s in (-1, 1):
		slab("Bar", (0.014, 0.014, 0.56), paint, (s * 0.2275, -0.304, 0), width=0.003)
		part("Knob", sphere(0.015, 14), c["gold"], loc=(s * 0.030, -0.327, -0.05))
	save("wall_cupboard_glass")


def worktop(c, x0, x1, y0=-0.32, y1=0.32):
	slab("Top", (x1 - x0, y1 - y0, 0.06), c["wood"], ((x0 + x1) / 2, (y0 + y1) / 2, 0.87), width=0.014, segments=2)


def counter_drawers():
	reset()
	c = colours()
	slab("Body", (0.996, 0.57, 0.78), c["cream"], (0, 0.015, 0.47), width=0.004)
	slab("Plinth", (0.98, 0.54, 0.08), c["dark"], (0, 0.03, 0.04), width=0.004)
	worktop(c, -0.5, 0.5)
	for z, h in ((0.735, 0.15), (0.535, 0.20), (0.255, 0.30)):
		slab("Front", (0.94, 0.024, h), c["PaintSage"], (0, -0.281, z), width=0.006, segments=2)
		slab("Field", (0.84, 0.012, h - 0.07), c["PaintSage"], (0, -0.295, z), width=0.008, segments=2)
		for s in (-1, 1):                                   # a cup of brass to pull it by
			part("Pull", lathe([(0.0, 0), (0.040, 0), (0.038, 0.014), (0.026, 0.026), (0, 0.030)], 18), c["gold"], loc=(s * 0.24, -0.300, z + 0.005), rot=(90, 0, 0), scale=(1.2, 0.55, 1))
	save("counter_drawers")


def counter_sink():
	reset()
	c = colours()
	slab("Plinth", (0.98, 0.54, 0.08), c["dark"], (0, 0.03, 0.04), width=0.004)
	slab("Body", (0.996, 0.57, 0.545), c["cream"], (0, 0.015, 0.3525), width=0.004)
	for s in (-1, 1):
		slab("Shoulder", (0.158, 0.57, 0.26), c["cream"], (s * 0.419, 0.015, 0.72), width=0.004)
		door(c, s * 0.235, -0.270, 0.335, 0.455, 0.46, c["PaintSage"], -s)
		worktop(c, *sorted((s * 0.5, s * 0.335)))
	slab("TopBack", (0.67, 0.13, 0.06), c["wood"], (0, 0.255, 0.87), width=0.010, segments=2)
	# a deep stone basin whose front stands out
	x, y0, y1, z0, z1, t = 0.333, -0.345, 0.188, 0.62, 0.885, 0.038
	slab("Basin floor", (2 * x - 0.02, y1 - y0 - 0.02, 0.04), c["PaintPale"], (0, (y0 + y1) / 2, z0 + 0.026), width=0.008, segments=2)
	for s in (-1, 1):
		slab("Basin side", (t, y1 - y0, z1 - z0), c["PaintPale"], (s * (x - t / 2), (y0 + y1) / 2, (z0 + z1) / 2), width=0.012, segments=3)
	for y in (y0 + t / 2, y1 - t / 2):
		slab("Basin wall", (2 * x - 0.03, t, z1 - z0 - 0.002), c["PaintPale"], (0, y, (z0 + z1) / 2), width=0.012, segments=3)
	slab("Water", (2 * x - 2 * t, y1 - y0 - 2 * t, 0.004), c["sky"], (0, (y0 + y1) / 2, 0.765), width=0)
	part("Drain", torus(0.030, 0.006, 20, 8), c["gold"], loc=(0, -0.08, 0.768))
	craft.pipe("Tap", [(0, 0.255, 0.90), (0, 0.255, 1.10), (0, 0.235, 1.16), (0, 0.175, 1.19), (0, 0.105, 1.17), (0, 0.075, 1.12), (0, 0.073, 1.08)], 0.015, c["gold"], 16)
	part("TapFoot", lathe([(0, 0), (0.036, 0), (0.034, 0.014), (0.020, 0.024), (0.018, 0.05), (0, 0.05)], 20), c["gold"], loc=(0, 0.255, 0.898))
	for s in (-1, 1):
		part("Handle", cyl(0.014, 0.012, 0.06, 14), c["gold"], loc=(s * 0.12, 0.255, 0.898))
		for a in (0, 90):
			beam("Cross", (s * 0.12 - 0.034 * math.cos(math.radians(a)), 0.255 - 0.034 * math.sin(math.radians(a)), 0.962), (s * 0.12 + 0.034 * math.cos(math.radians(a)), 0.255 + 0.034 * math.sin(math.radians(a)), 0.962), 0.007, c["PaintPale"], 10)
	drape("Cloth", lambda t: (0.375, 0.475), 0.904, 0.60, c["Oat"], 3, y=-0.345, deep=0.008, rows=8)
	save("counter_sink")


def prism(name, outline, z0, z1, mat, width=0.006, segments=2):
	bm = bmesh.new()
	lo = [bm.verts.new((x, y, z0)) for x, y in outline]
	hi = [bm.verts.new((x, y, z1)) for x, y in outline]
	n = len(outline)
	bm.faces.new(lo)
	bm.faces.new(hi)
	for k in range(n):
		bm.faces.new((lo[k], lo[(k + 1) % n], hi[(k + 1) % n], hi[k]))
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	return mf.bevel(craft._object(name, bm, mat), width, segments)


def counter_corner():
	"""Walls behind it and on its left; a counter goes on to the right, and one toward the front. It is 1.4 wide, so
	that the counter next to it stands in the middle of a wall piece, under its window."""
	reset()
	c = colours()
	b, d = 0.70, 0.40
	f = b - 0.10 - 0.57                                     # where the next one's body has its front
	def shape(back, front, cut):
		return [(-back, back), (b, back), (b, front), (-front + cut, front), (-front, front - cut), (-front, -b), (-back, -b)]
	prism("Plinth", shape(b - 0.03, f + 0.04, d), 0, 0.08, c["dark"], 0)
	prism("Body", shape(b - 0.02, f, d), 0.08, 0.86, c["cream"], 0.004)
	prism("Top", shape(b, f - 0.065, d - 0.04), 0.84, 0.90, c["wood"], 0.012)
	door(c, -f + d / 2, f - d / 2, 0.47, d * math.sqrt(2) - 0.03, 0.72, c["PaintSage"], 1, turn=45)
	w = b + f - d - 0.05
	mid = (b - f + d) / 2
	door(c, mid + 0.01, f, 0.47, w, 0.72, c["PaintSage"])
	door(c, -f, -mid - 0.01, 0.47, w, 0.72, c["PaintSage"], turn=90)
	save("counter_corner")


def pan_rack():
	reset()
	c = colours()
	slab("Board", (1.0, 0.026, 0.11), c["dark"], (0, -0.013, 0.17), width=0.006, segments=2)
	beam("Rail", (-0.46, -0.075, 0.150), (0.46, -0.075, 0.150), 0.009, c["Iron"], 12)
	for s in (-1, 1):
		beam("Arm", (s * 0.44, -0.02, 0.150), (s * 0.44, -0.075, 0.150), 0.009, c["Iron"], 10)
	def hook(x):
		craft.pipe("Hook", [(x, -0.075, 0.164), (x, -0.090, 0.156), (x, -0.088, 0.135), (x, -0.078, 0.112), (x, -0.066, 0.106), (x, -0.058, 0.114)], 0.0035, c["gold"], 8)
	for x, r, tone in ((-0.32, 0.105, "Copper"), (-0.05, 0.085, "Iron")):       # pans, their backs to the wall
		hook(x)
		slab("Handle", (0.020, 0.008, 0.17), c["Iron"], (x, -0.068, 0.045), width=0.003)
		part("Pan", lathe([(0, 0), (r * 0.86, 0), (r, 0.036), (r * 0.97, 0.036), (r * 0.83, 0.005), (0, 0.005)], 32), c[tone], loc=(x, -0.030, -0.035 - r), rot=(90, 0, 0))
	hook(0.14)
	beam("Ladle", (0.14, -0.068, 0.105), (0.14, -0.068, -0.13), 0.006, c["gold"], 10)
	part("Bowl", lathe([(0, 0), (0.022, 0.004), (0.038, 0.026), (0.040, 0.034), (0.036, 0.034), (0.020, 0.008), (0, 0.004)], 20), c["gold"], loc=(0.14, -0.082, -0.155), rot=(25, 0, 0))
	hook(0.26)
	beam("Spoon", (0.26, -0.068, 0.105), (0.26, -0.068, -0.10), 0.007, c["wood"], 10)
	part("SpoonBowl", sphere(0.030, 16), c["wood"], loc=(0.26, -0.068, -0.13), scale=(0.9, 0.35, 1.35))
	hook(0.39)
	for k in range(9):                                      # a bunch of herbs, drying
		a = k * 2.4
		beam("Stalk", (0.39, -0.066, 0.10), (0.39 + 0.045 * math.cos(a), -0.066 + 0.022 * math.sin(a), -0.05), 0.0025, c["leaf"], 6)
		for q in range(3):
			part("Herb", sphere(0.017, 8), c["leaf" if (k + q) % 2 else "leaf2"], loc=(0.39 + (0.045 + 0.012 * q) * math.cos(a), -0.066 + 0.024 * math.sin(a), -0.04 - q * 0.034), scale=(0.8, 0.5, 1.5))
	part("String", torus(0.011, 0.005, 14, 6), c["Oat"], loc=(0.39, -0.066, 0.055))
	save("pan_rack")


# ---- shelves ----

def spines(c, x0, x1, y, z, high, seed, deep=0.20):
	rng = random.Random(seed)
	tones = ("Wine", "Dusk", "Sage", "Ochre", "Oat", "navy", "dark")
	x = x0
	while x < x1 - 0.022:
		w = rng.uniform(0.022, 0.046)
		if x + w > x1:
			break
		h = high * rng.uniform(0.70, 0.94)
		tone = c[rng.choice(tones)]
		slab("Book", (w - 0.003, deep * rng.uniform(0.82, 1.0), h), tone, (x + w / 2, y, z + h / 2), width=0.004)
		for k in (0.18, 0.80):
			slab("Gilt", (w - 0.001, 0.006, 0.006), c["gold"], (x + w / 2, y - deep * 0.40, z + h * k), width=0)
		x += w


def case(c, tall, shelves, wood="wood", deep=0.34):
	for s in (-1, 1):
		slab("Side", (0.030, deep, tall - 0.03), c[wood], (s * 0.485, 0, (tall - 0.03) / 2), width=0.005, segments=2)
	slab("Top", (1.0, deep + 0.02, 0.032), c[wood], (0, -0.008, tall - 0.016), width=0.007, segments=2)
	slab("Kick", (0.94, 0.02, 0.07), c["dark"], (0, -deep / 2 + 0.03, 0.035), width=0.003)
	for z in shelves:
		slab("Shelf", (0.942, deep - 0.02, 0.026), c[wood], (0, 0, z), width=0.004)


def bookcase_low():
	reset()
	c = colours()
	case(c, 0.90, (0.083, 0.475))
	slab("Back", (0.942, 0.012, 0.78), c["dark"], (0, 0.158, 0.48), width=0)
	spines(c, -0.46, 0.17, 0.02, 0.097, 0.34, 4)
	spines(c, -0.18, 0.46, 0.02, 0.489, 0.34, 9)
	part("Vase", lathe([(0, 0), (0.05, 0), (0.075, 0.06), (0.06, 0.13), (0.032, 0.17), (0.040, 0.20), (0.034, 0.20), (0.026, 0.17), (0, 0.15)], 24), c["PaintSage"], loc=(0.32, -0.01, 0.096))
	part("Basket", lathe([(0, 0), (0.085, 0), (0.105, 0.14), (0.098, 0.14), (0.078, 0.01), (0, 0.01)], 24), c["Seam"], loc=(-0.33, -0.01, 0.488))
	for k in range(5):
		part("Weave", torus(0.088 + k * 0.004, 0.006, 28, 6), c["Seam"], loc=(-0.33, -0.01, 0.503 + k * 0.028))
	part("Yarn", sphere(0.055, 16), c["Wine"], loc=(-0.36, -0.02, 0.62))
	part("Yarn", sphere(0.050, 16), c["Ochre"], loc=(-0.29, 0.01, 0.62))
	save("bookcase_low")


def shelf_open():
	"""No back: it parts a room, and looks well from either side."""
	reset()
	c = colours()
	levels = (0.083, 0.50, 0.93, 1.36)
	case(c, 1.90, levels)
	spines(c, -0.46, -0.08, 0, 0.096, 0.34, 21, 0.24)
	spines(c, 0.06, 0.46, 0, 0.943, 0.34, 33, 0.24)
	slab("Box", (0.34, 0.24, 0.24), c["wood"], (0.24, 0, 0.218), width=0.008, segments=2)
	for s in (-1, 1):
		slab("Strap", (0.03, 0.246, 0.246), c["dark"], (0.24 + s * 0.11, 0, 0.218), width=0.003)
	part("Pot", lathe([(0, 0), (0.07, 0), (0.095, 0.14), (0.10, 0.14), (0.10, 0.165), (0.088, 0.165), (0.085, 0.14), (0, 0.13)], 24), c["clay"], loc=(-0.24, 0, 0.513))
	rng = random.Random(2)
	for k in range(16):                                    # what grows in it hangs over the edge
		a = k * 2.4
		r = rng.uniform(0.07, 0.15)
		tip = (-0.24 + math.cos(a) * r, math.sin(a) * r * 0.9, 0.513 + rng.uniform(0.10, 0.30))
		beam("Vine", (-0.24, 0, 0.64), tip, 0.004, c["leaf"], 6)
		part("Leaf", sphere(0.036, 10), c["leaf" if k % 3 else "leaf2"], loc=tip, rot=(rng.uniform(-40, 40), rng.uniform(-40, 40), math.degrees(a)), scale=(1.3, 0.8, 0.22))
	for x, h, tone in ((0.12, 0.20, "Dusk"), (0.24, 0.15, "PaintPale"), (0.35, 0.18, "Copper")):
		part("Jug", lathe([(0, 0), (0.036, 0), (0.054, 0.04), (0.050, h * 0.6), (0.030, h * 0.82), (0.036, h), (0.030, h), (0.024, h * 0.82), (0, h * 0.7)], 22), c[tone], loc=(x, 0, 0.513))
	for k, w in enumerate((0.30, 0.27, 0.24)):              # some lie flat
		slab("Book", (w, 0.20 - k * 0.012, 0.038), c[("Wine", "Oat", "Sage")[k]], (-0.27, 0, 0.963 + k * 0.040), rot=(0, 0, (4, -7, 3)[k]), width=0.005)
	spines(c, -0.44, 0.02, 0, 1.373, 0.32, 41, 0.24)
	part("Globe", sphere(0.082, 20), c["Dusk"], loc=(0.27, 0, 1.50))
	part("Meridian", torus(0.094, 0.005, 28, 8), c["gold"], loc=(0.27, 0, 1.50), rot=(90, 0, 25))
	part("GlobeFoot", lathe([(0, 0), (0.05, 0), (0.046, 0.012), (0.012, 0.022), (0.010, 0.036), (0, 0.036)], 20), c["gold"], loc=(0.27, 0, 1.373))
	save("shelf_open")


def shelf_corner():
	"""Quarter-round boards in the corner of a room: walls behind it and on its left."""
	reset()
	c = colours()
	b = 0.25
	def quarter(r):
		return [(-b, b)] + [(-b + r * math.cos(a), b - r * math.sin(a)) for a in (math.pi / 2 * k / 14 for k in range(15))]
	for z in (0.10, 0.52, 0.94, 1.36, 1.74):
		prism("Board", quarter(0.48), z, z + 0.028, c["wood"], 0.006)
	slab("Stile", (0.05, 0.05, 1.86), c["dark"], (-b + 0.026, b - 0.026, 0.93), width=0.008, segments=2)
	for x, y in ((-b + 0.455, b - 0.024), (-b + 0.024, b - 0.455)):
		part("Post", lathe([(0, 0), (0.018, 0), (0.020, 0.06), (0.013, 0.12), (0.016, 0.9), (0.013, 1.70), (0.020, 1.79), (0.024, 1.83), (0, 1.86)], 14), c["dark"], loc=(x, y, 0))
	part("Bowl", lathe([(0, 0), (0.05, 0), (0.11, 0.05), (0.125, 0.085), (0.118, 0.085), (0.10, 0.052), (0, 0.012)], 26), c["Dusk"], loc=(-0.09, 0.09, 0.548))
	for k in range(5):
		part("Pear", lathe([(0, 0), (0.030, 0.012), (0.034, 0.03), (0.018, 0.058), (0.010, 0.072), (0, 0.076)], 14), c["Ochre" if k % 2 else "leaf2"], loc=(-0.09 + 0.05 * math.cos(k * 1.3), 0.09 + 0.05 * math.sin(k * 1.3), 0.585), rot=(12 * (k - 2), 9, 0))
	part("Bottle", lathe([(0, 0), (0.045, 0), (0.05, 0.02), (0.05, 0.12), (0.016, 0.17), (0.015, 0.22), (0.021, 0.225), (0.021, 0.235), (0, 0.235)], 20), c["Wine"], loc=(-0.13, 0.05, 0.968))
	part("Bottle", lathe([(0, 0), (0.034, 0), (0.04, 0.02), (0.036, 0.09), (0.014, 0.12), (0.013, 0.16), (0.018, 0.165), (0, 0.17)], 20), c["Sage"], loc=(0.00, 0.14, 0.968))
	for k in range(3):
		slab("Book", (0.17 - k * 0.012, 0.12, 0.032), c[("Dusk", "Ochre", "Oat")[k]], (-0.10, 0.10, 0.146 + k * 0.034), rot=(0, 0, 45 + (3, -8, 6)[k]), width=0.004)
	part("Candle", cyl(0.032, 0.032, 0.11, 18), c["white"], loc=(-0.10, 0.10, 1.388))
	part("Saucer", lathe([(0, 0), (0.05, 0), (0.062, 0.014), (0.058, 0.014), (0.045, 0.005), (0, 0.005)], 22), c["gold"], loc=(-0.10, 0.10, 1.388))
	save("shelf_corner")


# ---- walls and seats ----

def half_wall():
	reset()
	c = colours()
	slab("Lime", (2.0, 0.16, 0.86), c["Lime"], (0, 0, 0.47), width=0)
	slab("Cap", (2.0, 0.28, 0.055), c["wood"], (0, 0, 0.965), width=0.010, segments=2)
	slab("CapFoot", (2.0, 0.22, 0.036), c["dark"], (0, 0, 0.922), width=0.006)
	slab("Foot", (2.0, 0.215, 0.12), c["dark"], (0, 0, 0.06), width=0.008, segments=2)
	for y in (-1, 1):                                       # boards up to the cap, on both sides
		for k in range(16):
			slab("Board", (0.119, 0.016, 0.77), c["PaintPale"], (-0.9375 + k * 0.125, y * 0.086, 0.512), width=0.005, segments=2)
	save("half_wall")


def seat_base(c, x0, x1, y0=-0.40, y1=0.40):
	slab("Base", (x1 - x0, y1 - y0, 0.17), c["wood"], ((x0 + x1) / 2, (y0 + y1) / 2, 0.165), width=0.010, segments=2)


def pad(c, name, size, mat, loc, rot=(0, 0, 0)):
	"""A filled cushion: round, with a seam about it."""
	ob = part(name, box(*size), mat, loc=loc, rot=rot)
	bm = bmesh.new()
	bm.from_mesh(ob.data)
	bmesh.ops.subdivide_edges(bm, edges=bm.edges, cuts=7, use_grid_fill=True)
	h = [s / 2 for s in size]
	thin = min(range(3), key=lambda i: size[i])
	for v in bm.verts:
		u = [v.co[i] / h[i] for i in range(3)]
		wide = [i for i in range(3) if i != thin]
		puff = (1 - abs(u[wide[0]]) ** 4) * (1 - abs(u[wide[1]]) ** 4)
		v.co[thin] *= 0.74 + 0.34 * puff
		for i in wide:                                      # the sides belly out a little, and the corners are pulled in
			o = wide[0] if i == wide[1] else wide[1]
			v.co[i] *= 1.0 - 0.035 * abs(u[o]) ** 3 - 0.03 * abs(u[thin])
	bm.to_mesh(ob.data)
	bm.free()
	mod = ob.modifiers.new("Soft", "BEVEL")
	mod.width = min(size) * 0.20
	mod.segments = 3
	mod.limit_method = "ANGLE"
	mod.angle_limit = math.radians(40)
	return ob


def feet(c, spots):
	for x, y in spots:
		part("Foot", lathe([(0, 0), (0.022, 0), (0.032, 0.03), (0.026, 0.055), (0.036, 0.085), (0, 0.085)], 14), c["dark"], loc=(x, y, 0))


CLOTH, SEAT = "Sage", "Oat"


def sofa_middle():
	reset()
	c = colours()
	seat_base(c, -0.5, 0.5)
	feet(c, [(x, y) for x in (-0.42, 0.42) for y in (-0.33, 0.33)])
	pad(c, "Cushion", (0.985, 0.66, 0.21), c[SEAT], (0, -0.075, 0.345))
	slab("BackFrame", (1.0, 0.10, 0.56), c[CLOTH], (0, 0.36, 0.52), width=0.022, segments=3, smooth=True)
	pad(c, "Cushion", (0.985, 0.21, 0.50), c[CLOTH], (0, 0.225, 0.68), rot=(-9, 0, 0))
	save("sofa_middle")


def sofa_end(name, s):
	reset()
	c = colours()
	seat_base(c, -0.5, 0.5)
	feet(c, [(x, y) for x in (-0.42, 0.42) for y in (-0.33, 0.33)])
	inner = -s * 0.5
	mid = (inner + s * 0.29) / 2
	pad(c, "Cushion", (0.78, 0.66, 0.21), c[SEAT], (mid, -0.075, 0.345))
	slab("BackFrame", (1.0, 0.10, 0.56), c[CLOTH], (0, 0.36, 0.52), width=0.022, segments=3, smooth=True)
	pad(c, "Cushion", (0.78, 0.21, 0.50), c[CLOTH], (mid, 0.225, 0.68), rot=(-9, 0, 0))
	slab("Arm", (0.17, 0.72, 0.36), c[CLOTH], (s * 0.395, -0.04, 0.42), width=0.03, segments=3, smooth=True)     # rolled over at the top
	part("ArmRoll", cyl(0.105, 0.105, 0.735, 28), c[CLOTH], loc=(s * 0.395, 0.323, 0.585), rot=(90, 0, 0))
	part("ArmFace", torus(0.088, 0.008, 28, 8), c["Seam"], loc=(s * 0.395, -0.413, 0.585), rot=(90, 0, 0))
	part("ArmStud", sphere(0.018, 14), c["gold"], loc=(s * 0.395, -0.413, 0.585), scale=(1, 0.5, 1))
	pad(c, "Pillow", (0.34, 0.14, 0.34), c["Wine" if s < 0 else "Ochre"], (s * 0.135, 0.06, 0.615), rot=(-16, 0, s * 10))
	save(name)


def sofa_left():
	sofa_end("sofa_left", -1)


def sofa_right():
	sofa_end("sofa_right", 1)


def sofa_corner():
	"""Its backs are behind it and on its left; the seat goes on to the right, and toward the front."""
	reset()
	c = colours()
	seat_base(c, -0.40, 0.5, -0.5, 0.40)
	feet(c, [(-0.33, 0.33), (0.42, 0.33), (-0.33, -0.42), (0.42, -0.42)])
	pad(c, "Cushion", (0.76, 0.76, 0.21), c[SEAT], (0.12, -0.12, 0.345))
	slab("BackFrame", (0.91, 0.10, 0.56), c[CLOTH], (0.045, 0.36, 0.52), width=0.022, segments=3, smooth=True)
	slab("SideFrame", (0.10, 0.82, 0.556), c[CLOTH], (-0.36, -0.09, 0.519), width=0.022, segments=3, smooth=True)
	pad(c, "Cushion", (0.73, 0.21, 0.50), c[CLOTH], (0.135, 0.225, 0.68), rot=(-9, 0, 0))
	pad(c, "Cushion", (0.21, 0.63, 0.50), c[CLOTH], (-0.225, -0.185, 0.68), rot=(0, -9, 0))
	pad(c, "Pillow", (0.40, 0.15, 0.38), c["Dusk"], (-0.03, 0.03, 0.635), rot=(-16, 0, 45))
	save("sofa_corner")


def nightstand():
	reset()
	c = colours()
	for sx in (-1, 1):
		for sy in (-1, 1):
			mf.turned_leg("Leg", sx * 0.20, sy * 0.16, 0.26, c["dark"], 0.024)
	slab("Body", (0.46, 0.38, 0.30), c["wood"], (0, 0.005, 0.40), width=0.008, segments=2)
	slab("Top", (0.52, 0.44, 0.034), c["wood"], (0, 0, 0.567), width=0.012, segments=3)
	slab("Bead", (0.485, 0.405, 0.016), c["dark"], (0, 0, 0.543), width=0.004)
	for z in (0.468, 0.326):
		slab("Drawer", (0.40, 0.020, 0.122), c["wood"], (0, -0.192, z), width=0.006, segments=2)
		craft.pipe("Pull", [(-0.045, -0.202, z), (-0.043, -0.222, z - 0.006), (0, -0.226, z - 0.016), (0.043, -0.222, z - 0.006), (0.045, -0.202, z)], 0.005, c["gold"], 8)
		for s in (-1, 1):
			part("Rose", cyl(0.011, 0.009, 0.005, 14), c["gold"], loc=(s * 0.045, -0.202, z), rot=(90, 0, 0))
	save("nightstand")


def blanket_chest():
	reset()
	c = colours()
	for z in (0.115, 0.245, 0.375):
		slab("Plank", (1.06, 0.46, 0.127), c["wood"], (0, 0, z), width=0.006, segments=2)
	slab("Lid", (1.12, 0.52, 0.045), c["wood"], (0, 0, 0.466), width=0.012, segments=3)
	slab("Foot", (1.10, 0.50, 0.055), c["dark"], (0, 0, 0.0275), width=0.010, segments=2)
	for s in (-1, 1):
		slab("Band", (0.045, 0.472, 0.385), c["Iron"], (s * 0.36, 0, 0.250), width=0.003)
		slab("BandLid", (0.045, 0.530, 0.052), c["Iron"], (s * 0.36, 0, 0.4665), width=0.003)
		for z in (0.10, 0.25, 0.40):
			part("Rivet", sphere(0.009, 10), c["gold"], loc=(s * 0.36, -0.236, z), scale=(1, 0.6, 1))
	slab("Lock", (0.075, 0.012, 0.095), c["gold"], (0, -0.236, 0.392), width=0.005, segments=2)
	part("Keyhole", cyl(0.009, 0.009, 0.004, 12), c["Iron"], loc=(0, -0.242, 0.395), rot=(90, 0, 0))
	# a folded blanket, over one end
	rng = random.Random(6)
	for k, tone in enumerate(("Dusk", "Oat", "Wine")):
		h = 0.036
		pad(c, "Cushion", (0.40 - k * 0.012, 0.40 - k * 0.014, h + 0.012), c[tone], (0.26, 0.0, 0.512 + k * h), rot=(0, 0, rng.uniform(-3, 3)))
	save("blanket_chest")


# ---- rugs ----

def tassels(c, x, y0, y1, s, many, tone="Oat"):
	for k in range(many):
		y = y0 + (y1 - y0) * (k + 0.5) / many
		beam("Tassel", (x, y, 0.007), (x + s * 0.062, y + 0.006 * math.sin(k * 2.1), 0.005), 0.0045, c[tone], 6)
		part("Knot", sphere(0.0085, 8), c[tone], loc=(x + s * 0.010, y, 0.008))


def layer(name, outline, z, mat):
	return prism(name, outline, 0.0 if name == "Ground" else z - 0.004, z, mat, 0.0012, 1)


def rect(x, y, dx=0.0, dy=0.0):
	return [(-x + dx, -y + dy), (x + dx, -y + dy), (x + dx, y + dy), (-x + dx, y + dy)]


def diamond(x, y, dx, dy=0.0):
	return [(dx - x, dy), (dx, dy - y), (dx + x, dy), (dx, dy + y)]


def rug_runner():
	reset()
	c = colours()
	layer("Ground", rect(1.22, 0.45), 0.012, c["Wine"])
	layer("Border", rect(1.17, 0.40), 0.0145, c["Oat"])
	layer("Field", rect(1.13, 0.36), 0.017, c["Dusk"])
	for k in range(5):
		x = -0.90 + k * 0.45
		layer("Diamond", diamond(0.20, 0.27, x), 0.0195, c["Oat"])
		layer("Diamond", diamond(0.155, 0.21, x), 0.022, c["Wine"])
		layer("Diamond", diamond(0.075, 0.10, x), 0.0245, c["Ochre"])
	for k in range(6):
		for s in (-1, 1):
			layer("Notch", diamond(0.05, 0.065, -1.125 + k * 0.45, s * 0.265), 0.0195, c["Ochre"])
	for s in (-1, 1):
		tassels(c, s * 1.22, -0.44, 0.44, s, 22)
	save("rug_runner")


def rug_square():
	reset()
	c = colours()
	layer("Ground", rect(1.18, 0.95), 0.013, c["Sage"])
	layer("Border", rect(1.12, 0.89), 0.0155, c["Oat"])
	layer("Band", rect(1.08, 0.85), 0.018, c["Sage"])
	layer("Line", rect(0.90, 0.67), 0.0205, c["Ochre"])
	layer("Field", rect(0.88, 0.65), 0.023, c["Oat"])
	def leaf(x, y, a, long, wide, z, tone):                 # leaves round a middle, and along the band
		pts = []
		for k in range(12):
			t = math.tau * k / 12
			u, v = math.cos(t) * long, math.sin(t) * wide * (1 - 0.35 * math.cos(t))
			pts.append((x + u * math.cos(a) - v * math.sin(a), y + u * math.sin(a) + v * math.cos(a)))
		layer("Leafy", pts, z, c[tone])
	for k in range(12):
		a = math.tau * k / 12
		leaf(math.cos(a) * 0.34, math.sin(a) * 0.34, a, 0.15, 0.055, 0.0255, "Sage" if k % 2 else "Dusk")
	layer("Eye", [(0.15 * math.cos(math.tau * k / 28), 0.15 * math.sin(math.tau * k / 28)) for k in range(28)], 0.028, c["Wine"])
	layer("Eye", [(0.075 * math.cos(math.tau * k / 24), 0.075 * math.sin(math.tau * k / 24)) for k in range(24)], 0.0305, c["Ochre"])
	for sx in (-1, 1):
		for sy in (-1, 1):
			for d in (-0.5, 0.0, 0.5):
				a = math.atan2(-sy, -sx) + d * 1.5
				leaf(sx * 0.79 + 0.13 * math.cos(a), sy * 0.56 + 0.13 * math.sin(a), a, 0.085, 0.032, 0.0255 + 0.0008 * d, "Dusk" if d else "Wine")
	for k in range(10):
		for s in (-1, 1):
			leaf(-0.81 + k * 0.18, s * 0.76, 0.6 * (1 if k % 2 else -1), 0.060, 0.022, 0.0205, "Oat")
	for k in range(7):
		for s in (-1, 1):
			leaf(s * 0.99, -0.54 + k * 0.18, math.pi / 2 + 0.6 * (1 if k % 2 else -1), 0.060, 0.022, 0.0205, "Oat")
	for s in (-1, 1):
		tassels(c, s * 1.18, -0.93, 0.93, s, 40)
	save("rug_square")


def rug_half():
	"""For a doorstep or the foot of a bed: round in front, straight behind."""
	reset()
	c = colours()
	def half(r, up=0.0):
		return [(r * math.cos(a), 0.31 - up - r * 0.96 * math.sin(a)) for a in (math.pi * k / 40 for k in range(41))]
	layer("Ground", half(0.65), 0.014, c["Dusk"])
	layer("Ring", half(0.59, 0.025), 0.0165, c["Oat"])
	layer("Ring", half(0.55, 0.045), 0.019, c["Dusk"])
	layer("Moon", half(0.24, 0.045), 0.0215, c["Ochre"])
	for k in range(9):                                      # a moon, and beams from it
		a = math.pi * (k + 0.5) / 9
		n = (math.cos(a), -math.sin(a))
		x, y = n[0] * 0.40, 0.265 + n[1] * 0.385
		r = (0.095, 0.022) if k % 2 == 0 else (0.055, 0.016)
		layer("Beam", [(x - n[0] * r[0], y - n[1] * r[0]), (x - n[1] * r[1], y + n[0] * r[1]), (x + n[0] * r[0], y + n[1] * r[0]), (x + n[1] * r[1], y - n[0] * r[1])], 0.0215, c["Oat"])
	save("rug_half")


ALL = (curtain_short, curtain_short_wide, curtain_long, curtain_wide, wall_cupboard, wall_cupboard_glass, counter_drawers, counter_sink, counter_corner, pan_rack, bookcase_low, shelf_open,
	shelf_corner, half_wall, sofa_middle, sofa_left, sofa_right, sofa_corner, nightstand, blanket_chest, rug_runner, rug_square, rug_half)

if __name__ == "__main__":
	args = sys.argv[sys.argv.index("--") + 1:]
	OUT = Path(args[0])
	OUT.mkdir(parents=True, exist_ok=True)
	for make in ALL:
		if len(args) == 1 or make.__name__ in args[1:]:
			make()
