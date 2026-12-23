# Builds what the town's shops sell patterns for: assets/furniture/*.glb and four hats.
# Run: blender -b --python tools/blender/make_shop_goods.py [-- name ...]
# Same conventions as make_furniture.py and make_npc_hats.py. Parts named "Grow*" are scaled by the
# game as a planted bed comes up, each from its own foot.
import math
import random
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from make_machines import box, cyl, lathe, part, reset, sphere, torus  # noqa: E402
from make_furniture import export, material, palette, slab, turned_leg  # noqa: E402

HATS = Path(__file__).resolve().parents[2] / "assets" / "characters" / "hats"
TAU = 2 * math.pi


def rod(name, a, b, r, mat, r2=None, seg=10):
	a, b = Vector(a), Vector(b)
	ob = part(name, cyl(r, r if r2 is None else r2, (b - a).length, seg), mat, loc=a)
	ob.rotation_mode = "QUATERNION"
	ob.rotation_quaternion = Vector((0, 0, 1)).rotation_difference((b - a).normalized())
	return ob


def curve(name, points, r, mat, seg=8):
	for a, b in zip(points, points[1:]):
		rod(name, a, b, r, mat, seg=seg)
		part(name, sphere(r, seg), mat, loc=b)


def join(name, obs):
	"""Makes one object of several, standing on the origin."""
	bpy.ops.object.select_all(action="DESELECT")
	for ob in obs:
		ob.select_set(True)
	bpy.context.view_layer.objects.active = obs[0]
	bpy.ops.object.convert(target="MESH")
	bpy.ops.object.join()
	ob = bpy.context.view_layer.objects.active
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	ob.name = name
	return ob


def bead(r):
	"""A rounded speck, for things there are hundreds of."""
	return lathe([(0, -r), (r * 0.8, -r * 0.45), (r * 0.85, r * 0.4), (0, r)], 6)


# ---- furnishings ----

def tea_set():
	c = palette()
	china = material("China", "b9dcd6", roughness=0.35)
	tea = material("Tea", "c98a5a", roughness=0.3)
	part("Tray", lathe([(0, 0), (0.2, 0), (0.22, 0.025), (0.21, 0.025), (0.19, 0.012), (0, 0.012)], 28), c["wood"], scale=(1, 0.72, 1))
	part("Pot", lathe([(0, 0), (0.05, 0), (0.085, 0.045), (0.08, 0.09), (0.045, 0.12), (0, 0.12)], 24), china, loc=(-0.05, 0.03, 0.012))
	part("Lid", lathe([(0, 0), (0.05, 0), (0.035, 0.02), (0, 0.026)], 20), c["cream"], loc=(-0.05, 0.03, 0.128))
	part("Knob", sphere(0.012, 10), c["gold"], loc=(-0.05, 0.03, 0.162))
	rod("Spout", (-0.12, 0.03, 0.06), (-0.175, 0.03, 0.125), 0.02, china, 0.011)
	part("Handle", torus(0.034, 0.008, 18, 8), china, loc=(0.045, 0.03, 0.072), rot=(90, 0, 0))
	for x, y in ((0.115, 0.05), (0.06, -0.085)):
		part("Saucer", cyl(0.042, 0.052, 0.008, 20), c["cream"], loc=(x, y, 0.012))
		part("Cup", lathe([(0, 0), (0.022, 0), (0.038, 0.045), (0.034, 0.045), (0.02, 0.008), (0, 0.008)], 20), china, loc=(x, y, 0.02))
		part("Tea", cyl(0.031, 0.031, 0.002, 16), tea, loc=(x, y, 0.056))
		part("CupHandle", torus(0.014, 0.004, 14, 6), china, loc=(x + 0.045, y, 0.042), rot=(90, 0, 0))


def parasol():
	c = palette()
	teal = material("Teal", "5fb0a5")
	part("Foot", lathe([(0, 0), (0.26, 0), (0.24, 0.05), (0.08, 0.09), (0, 0.09)], 28), c["dark"])
	part("Pole", cyl(0.028, 0.024, 2.2, 12), c["wood"], loc=(0, 0, 0.05))
	n = 12
	for k in range(n):
		bm = bmesh.new()
		a, b = TAU * k / n, TAU * (k + 1) / n
		m = (a + b) / 2
		top = bm.verts.new((0, 0, 2.34))
		rim = [bm.verts.new((r * math.cos(t), r * math.sin(t), z)) for t, r, z in ((a, 1.08, 1.92), (m, 1.03, 1.9), (b, 1.08, 1.92))]
		mid = [bm.verts.new((0.6 * math.cos(t), 0.6 * math.sin(t), z)) for t, z in ((a, 2.16), (m, 2.14), (b, 2.16))]
		hem = [bm.verts.new((v.co.x * 1.01, v.co.y * 1.01, z)) for v, z in zip(rim, (1.84, 1.76, 1.84))]
		bm.faces.new((top, mid[0], mid[1]))
		bm.faces.new((top, mid[1], mid[2]))
		for p, q in ((0, 1), (1, 2)):
			bm.faces.new((mid[p], rim[p], rim[q], mid[q]))
			bm.faces.new((rim[p], hem[p], hem[q], rim[q]))
		part("Cloth", bm, teal if k % 2 == 0 else c["cream"], thickness=0.012, smooth=False)
		rod("Rib", (0.03 * math.cos(a), 0.03 * math.sin(a), 1.85), (0.62 * math.cos(a), 0.62 * math.sin(a), 2.12), 0.008, c["wood"], seg=6)
	part("Finial", sphere(0.045, 14), c["gold"], loc=(0, 0, 2.36))


def cake_stand():
	c = palette()
	icing = material("Icing", "ffd1e0")
	jam = material("Jam", "b8344e", roughness=0.3)
	part("Foot", lathe([(0, 0), (0.09, 0), (0.075, 0.015), (0.02, 0.03), (0.015, 0.09), (0, 0.09)], 24), c["cream"])
	part("Plate", lathe([(0, 0), (0.17, 0.0), (0.18, 0.02), (0.165, 0.014), (0, 0.012)], 32), c["cream"], loc=(0, 0, 0.09))
	part("Upper", lathe([(0, 0), (0.115, 0.0), (0.125, 0.016), (0.112, 0.012), (0, 0.01)], 28), c["cream"], loc=(0, 0, 0.3))
	rod("Stem", (0, 0, 0.1), (0, 0, 0.44), 0.01, c["gold"])
	part("Loop", torus(0.03, 0.006, 18, 8), c["gold"], loc=(0, 0, 0.46), rot=(90, 0, 0))
	for k in range(6):
		a = TAU * k / 6
		x, y = 0.115 * math.cos(a), 0.115 * math.sin(a)
		part("Case", cyl(0.028, 0.036, 0.035, 14), c["bread"], loc=(x, y, 0.103))
		part("Swirl", lathe([(0, 0), (0.038, 0), (0.038, 0.012), (0.022, 0.03), (0, 0.045)], 14), icing if k % 2 else c["cream"], loc=(x, y, 0.138))
		part("Berry", sphere(0.011, 10), jam, loc=(x, y, 0.184))
	for k in range(5):
		a = TAU * k / 5 + 0.3
		x, y = 0.072 * math.cos(a), 0.072 * math.sin(a)
		part("Tart", cyl(0.026, 0.032, 0.02, 14), c["bread"], loc=(x, y, 0.311))
		part("Filling", cyl(0.025, 0.022, 0.006, 14), jam if k % 2 else c["gold"], loc=(x, y, 0.33))


def bread_oven():
	c = palette()
	c["flame"] = material("Embers", "ff8a2e", emit=1.4)
	brick, brick2 = material("Brick", "c47a62"), material("BrickPale", "d8977c")
	black = material("Soot", "2c2226")
	slab("Hearth", (1.4, 1.1, 0.5), material("Stone", "b9b0b8"), (0, 0, 0.25), width=0.04, segments=2)
	slab("Slab", (1.44, 1.14, 0.08), c["cream"], (0, 0, 0.54), width=0.025, segments=2)
	part("Dome", lathe([(0.62, 0), (0.62, 0.18), (0.56, 0.42), (0.4, 0.6), (0.2, 0.68), (0, 0.7)], 32), c["cream"], loc=(0, 0.04, 0.58), scale=(1.05, 0.8, 1))
	slab("Face", (0.86, 0.16, 0.6), brick, (0, -0.44, 0.86), width=0.02)
	slab("Mouth", (0.5, 0.06, 0.26), black, (0, -0.505, 0.76))
	part("Arch", cyl(0.25, 0.25, 0.06, 28), black, loc=(0, -0.475, 0.88), rot=(90, 0, 0))
	for k in range(9):
		a = math.pi * k / 8
		slab("Stone", (0.09, 0.1, 0.13), brick2 if k % 2 else brick, (math.cos(a) * 0.32, -0.5, 0.88 + math.sin(a) * 0.32), rot=(0, 90 - math.degrees(a), 0), width=0.012)
	part("Flame", sphere(0.1, 12), c["flame"], loc=(-0.06, -0.53, 0.73), scale=(1, 0.35, 1.2))
	part("Flame", sphere(0.075, 12), c["flame"], loc=(0.08, -0.53, 0.71), scale=(1, 0.35, 1.3))
	slab("Chimney", (0.3, 0.3, 0.5), brick, (0, 0.18, 1.4), width=0.02)
	slab("Cap", (0.38, 0.38, 0.07), c["cream"], (0, 0.18, 1.66), width=0.015)
	for x in (-0.45, 0.0, 0.45):
		part("Log", cyl(0.075, 0.075, 0.12, 14), c["dark"], loc=(x, -0.5, 0.16), rot=(90, 0, 0))
		part("LogEnd", cyl(0.06, 0.06, 0.01, 14), c["wood"], loc=(x, -0.615, 0.16), rot=(90, 0, 0))
	for x in (-0.56, 0.58):
		part("Loaf", sphere(0.09, 14), c["bread"], loc=(x, -0.42, 0.63), scale=(1.1, 0.8, 0.7))


def dress_form():
	c = palette()
	for k in range(3):
		a = TAU * k / 3 + math.pi / 2
		rod("Leg", (0, 0, 0.26), (0.22 * math.cos(a), 0.22 * math.sin(a), 0.03), 0.018, c["dark"])
		part("Toe", sphere(0.025, 10), c["gold"], loc=(0.22 * math.cos(a), 0.22 * math.sin(a), 0.025))
	part("Pole", cyl(0.02, 0.02, 0.62, 12), c["dark"], loc=(0, 0, 0.22))
	part("Body", lathe([(0, 0), (0.15, 0.0), (0.165, 0.1), (0.115, 0.27), (0.15, 0.42), (0.155, 0.5), (0.09, 0.58), (0.045, 0.62), (0.042, 0.68), (0, 0.68)], 28), c["cream"], loc=(0, 0, 0.8), scale=(1, 0.75, 1))
	part("Cap", lathe([(0, 0), (0.05, 0), (0.05, 0.015), (0.02, 0.05), (0, 0.055)], 20), c["dark"], loc=(0, 0, 1.475), scale=(1, 0.8, 1))
	part("Skirt", lathe([(0.12, 0.27), (0.175, 0.12), (0.24, -0.16), (0.235, -0.17), (0.165, 0.11), (0.11, 0.26)], 28), c["pink"], loc=(0, 0, 0.81), scale=(1, 0.8, 1))
	part("Hem", torus(0.238, 0.012, 32, 6), c["gold"], loc=(0, 0, 0.645), scale=(1, 0.8, 1))
	part("Sash", torus(0.118, 0.018, 28, 8), c["lilac"], loc=(0, 0, 1.075), scale=(1, 0.78, 1.2))
	for s in (-1, 1):
		part("Bow", sphere(0.045, 12), c["lilac"], loc=(s * 0.045, -0.105, 1.08), scale=(1.1, 0.45, 0.75))
		slab("TapeEnd", (0.018, 0.006, 0.2), c["gold"], (s * 0.06, -0.122, 1.29), width=0.002)
	part("Knot", sphere(0.02, 10), c["gold"], loc=(0, -0.125, 1.08))
	part("Tape", torus(0.092, 0.01, 26, 6), c["gold"], loc=(0, 0, 1.385), scale=(1, 0.8, 0.8))


def folding_screen():
	c = palette()
	tints = [c["pink"], c["cream"], c["lilac"], c["cream"]]
	random.seed(4)
	for k in range(4):
		turn = 24 if k % 2 == 0 else -24
		x = (k - 1.5) * 0.41

		def at(dx, dy, z):
			a = math.radians(turn)
			return (x + dx * math.cos(a) - dy * math.sin(a), dx * math.sin(a) + dy * math.cos(a), z)
		slab("Panel", (0.41, 0.02, 1.5), tints[k], at(0, 0, 0.88), rot=(0, 0, turn), width=0.004)
		for s in (-1, 1):
			slab("Stile", (0.035, 0.04, 1.62), c["dark"], at(s * 0.215, 0, 0.83), rot=(0, 0, turn), width=0.008)
			part("Knob", sphere(0.026, 10), c["gold"], loc=at(s * 0.215, 0, 1.67))
		for z in (0.1, 0.62, 1.62):
			slab("Rail", (0.42, 0.034, 0.045), c["dark"], at(0, 0, z), rot=(0, 0, turn), width=0.008)
		for side in (-1, 1):
			slab("Branch", (0.012, 0.008, 0.76), c["leaf"], at(0.02, side * 0.011, 1.08), rot=(0, 6, turn), width=0.002)
			for m in range(5):
				dx, z = random.uniform(-0.12, 0.12), 0.76 + m * 0.16
				for p in range(5):
					a = TAU * p / 5
					part("Petal", bead(0.026), c["pink"] if tints[k] != c["pink"] else c["white"], loc=at(dx + 0.028 * math.cos(a), side * 0.015, z + 0.028 * math.sin(a)), scale=(1, 0.3, 1), rot=(0, 0, turn))
				part("Eye", sphere(0.013, 8), c["gold"], loc=at(dx, side * 0.021, z), scale=(1, 0.5, 1))


def hat_stand():
	c = palette()
	part("Foot", lathe([(0, 0), (0.24, 0), (0.22, 0.03), (0.05, 0.07), (0, 0.07)], 28), c["dark"])
	part("Pole", lathe([(0, 0), (0.028, 0), (0.022, 0.5), (0.034, 0.55), (0.022, 0.6), (0.022, 1.6), (0, 1.6)], 14), c["wood"], loc=(0, 0, 0.05))
	part("Top", sphere(0.045, 14), c["gold"], loc=(0, 0, 1.68))

	def tip(k, up=0.0):
		a = TAU * k / 4 + 0.4
		return (0.24 * math.cos(a), 0.24 * math.sin(a), (1.58 if k % 2 == 0 else 1.26) + up)
	for k in range(4):
		rod("Arm", (0, 0, tip(k)[2] - 0.08), tip(k), 0.014, c["wood"])
		part("Peg", sphere(0.026, 10), c["gold"], loc=tip(k))
	for k, main, trim, tall in ((0, c["lilac"], c["gold"], 0.24), (1, c["bread"], c["pink"], 0.09), (2, c["navy"], c["gold"], 0.2)):
		at = tip(k, 0.02)
		part("Brim", lathe([(0.0, 0.0), (0.17, -0.012), (0.175, 0.0), (0.09, 0.012), (0, 0.012)], 26), main, loc=at)
		part("Crown", lathe([(0.088, 0), (0.07, tall * 0.55), (0.03, tall), (0, tall)], 22), main, loc=at)
		part("Band", lathe([(0.093, 0.004), (0.088, 0.035), (0.084, 0.035), (0.089, 0.004)], 22), trim, loc=at)
	part("Scarf", lathe([(0, 0.02), (0.035, 0.0), (0.05, -0.1), (0.035, -0.45), (0.05, -0.5), (0, -0.5)], 12), c["pink"], loc=tip(3), scale=(1, 0.6, 1))


# ---- beds of flowers ----

def bed_of(plant, spots, wood="b98552"):
	c = palette()
	plank = material("BedWood", wood)
	for sy in (-1, 1):
		slab("Side", (1.5, 0.05, 0.2), plank, (0, sy * 0.375, 0.1), width=0.012)
	for sx in (-1, 1):
		slab("End", (0.05, 0.75, 0.2), plank, (sx * 0.725, 0, 0.1), width=0.012)
		for sy in (-1, 1):
			slab("Post", (0.08, 0.08, 0.26), c["dark"], (sx * 0.715, sy * 0.365, 0.13), width=0.012)
	slab("Soil", (1.42, 0.72, 0.14), c["soil"], (0, 0, 0.09), width=0.03, segments=2)
	random.seed(11)
	for k in range(9):
		part("Clod", sphere(random.uniform(0.02, 0.035), 7), c["soil"], loc=(random.uniform(-0.62, 0.62), random.uniform(-0.28, 0.28), 0.16), smooth=False)
	for k, (x, y) in enumerate(spots):
		before = set(bpy.data.objects)
		plant(c, k)
		ob = join(f"Grow{k}", [o for o in bpy.data.objects if o not in before])
		ob.location = (x, y, 0.155)
		ob.rotation_euler.z = random.uniform(-0.3, 0.3) if plant is sunflower else random.uniform(0, TAU)


def leaves(n, length, z, tilt, mat):
	for k in range(n):
		a = TAU * k / n + z * 3
		part("Leaf", sphere(length / 2, 10), mat, loc=(length * 0.42 * math.cos(a), length * 0.42 * math.sin(a), z + length * 0.25), rot=(0, -tilt, math.degrees(a)), scale=(1, 0.36, 0.1))


def moonpetal(c, k):
	petal, core = material("Moonpetal", "c9b6ff"), material("MoonCore", "fff2c1", emit=1.2)
	h = 0.22 + 0.05 * (k % 3)
	rod("Stem", (0, 0, 0), (0, 0, h), 0.009, c["leaf"], seg=7)
	leaves(3, 0.15, 0.0, 35, c["leaf"])
	for p in range(6):
		a = TAU * p / 6
		part("Petal", sphere(0.05, 10), petal, loc=(0.046 * math.cos(a), 0.046 * math.sin(a), h + 0.012), rot=(0, -28, math.degrees(a)), scale=(1.1, 0.6, 0.22))
	part("Core", sphere(0.022, 10), core, loc=(0, 0, h + 0.016))


def sunflower(c, k):
	yellow, brown = material("SunPetal", "ffc83d"), material("SunCore", "6b4426")
	h = [1.12, 0.92, 1.02, 0.84][k % 4]
	rod("Stem", (0, 0, 0), (0, 0, h), 0.017, c["leaf"], 0.012, seg=8)
	for z in (0.16, 0.42, 0.62):
		leaves(2, 0.24, z, 20, c["leaf2"] if z > 0.3 else c["leaf"])
	y, up = -0.03, h + 0.01
	for ring, count, r, size in ((0, 13, 0.115, 0.062), (1, 11, 0.092, 0.05)):
		for p in range(count):
			a = TAU * p / count + ring * 0.2
			part("Petal", bead(size * 1.1), yellow, loc=(r * math.cos(a), y - 0.012 * ring, up + r * math.sin(a)), rot=(0, -math.degrees(a), 0), scale=(1.0, 0.18, 0.42))
	part("Core", sphere(0.075, 14), brown, loc=(0, y - 0.012, up), scale=(1, 0.38, 1))
	part("Eye", sphere(0.036, 12), material("SunEye", "8f6233"), loc=(0, y - 0.036, up), scale=(1, 0.3, 1))


def lavender(c, k):
	bloom, pale = material("Lavender", "9a7fe0"), material("LavenderPale", "bda6f2")
	grey = material("LavenderLeaf", "8fae8a")
	for s in range(7):
		a = TAU * s / 7
		lean = 0.0 if s == 0 else 0.1
		tip = Vector((lean * math.cos(a), lean * math.sin(a), 0.36 + 0.05 * ((s + k) % 3)))
		rod("Stem", (0, 0, 0), tip, 0.006, grey, seg=6)
		for b in range(5):
			part("Bud", bead(0.025 - b * 0.0022), pale if b % 2 else bloom, loc=tip * (0.72 + b * 0.075), smooth=False)
	leaves(6, 0.17, 0.0, 50, grey)


def toadstool(c, k):
	red = material("Toadstool%d" % (k % 3), ["d8475a", "e8875a", "b37fd6"][k % 3])
	glow = material("Spot", "fff6dc", emit=0.5)
	h, r = [0.24, 0.15, 0.2, 0.12, 0.27][k % 5], [0.13, 0.09, 0.11, 0.08, 0.14][k % 5]
	part("Stalk", lathe([(0, 0), (r * 0.36, 0), (r * 0.24, h * 0.5), (r * 0.28, h), (0, h)], 14), c["cream"])
	part("Cap", lathe([(0, 0.0), (r, -0.012), (r * 0.98, r * 0.18), (r * 0.7, r * 0.55), (r * 0.3, r * 0.75), (0, r * 0.78)], 22), red, loc=(0, 0, h))
	for s in range(6):
		a, up, d = TAU * s / 6 + k, 0.3 if s % 2 else 0.63, r * (0.89 if s % 2 else 0.52)
		part("Dot", sphere(r * 0.13, 8), glow, loc=(d * math.cos(a), d * math.sin(a), h + r * up), scale=(1, 1, 0.7))
	for s in range(3):
		a = TAU * s / 3 + k
		part("Moss", sphere(0.045, 8), c["leaf2"], loc=(0.07 * math.cos(a), 0.07 * math.sin(a), 0.0), scale=(1, 1, 0.45), smooth=False)


def grid(nx, ny, w, d):
	return [((i / (nx - 1) - 0.5) * w + (0.04 if j % 2 else -0.04), (j / (ny - 1) - 0.5) * d) for j in range(ny) for i in range(nx)]


def bed_moonpetal():
	bed_of(moonpetal, grid(5, 3, 1.2, 0.5))


def bed_sunflower():
	bed_of(sunflower, grid(4, 2, 1.1, 0.34), "a9744f")


def bed_lavender():
	bed_of(lavender, grid(5, 2, 1.12, 0.36), "c9b9a5")


def bed_toadstool():
	bed_of(toadstool, grid(5, 2, 1.1, 0.36), "8a6a52")


# ---- the rest of the shops ----

def wood_stove():
	c = palette()
	c["flame"] = material("Embers", "ff8a2e", emit=1.4)
	iron, iron2 = material("Iron", "4a4452", roughness=0.5), material("IronLight", "625a6c", roughness=0.5)
	copper = material("Copper", "d08a52", roughness=0.35)
	slab("Tile", (0.8, 0.7, 0.05), material("Brick", "c47a62"), (0, 0, 0.025), width=0.01)
	for sx in (-1, 1):
		for sy in (-1, 1):
			part("Foot", lathe([(0, 0), (0.035, 0), (0.025, 0.1), (0.045, 0.16), (0, 0.16)], 12), c["gold"], loc=(sx * 0.24, sy * 0.18, 0.05))
	slab("Body", (0.62, 0.5, 0.62), iron, (0, 0.02, 0.51), width=0.05, segments=3)
	slab("Top", (0.72, 0.6, 0.05), iron2, (0, 0.02, 0.84), width=0.02, segments=2)
	slab("Door", (0.42, 0.04, 0.38), iron2, (0, -0.24, 0.55), width=0.02, segments=2)
	slab("Fire", (0.3, 0.02, 0.24), c["flame"], (0, -0.258, 0.56), width=0.01)
	for x in (-0.09, 0, 0.09):
		slab("Bar", (0.018, 0.02, 0.26), iron, (x, -0.27, 0.56), width=0.004)
	slab("Bar", (0.32, 0.02, 0.018), iron, (0, -0.27, 0.56), width=0.004)
	part("Latch", sphere(0.022, 10), c["gold"], loc=(0.185, -0.275, 0.55))
	part("Pipe", cyl(0.085, 0.085, 0.95, 20), iron, loc=(0, 0.12, 0.86))
	for z in (0.9, 1.32, 1.78):
		part("Collar", torus(0.088, 0.014, 22, 8), c["gold"], loc=(0, 0.12, z))
	part("Kettle", lathe([(0, 0), (0.09, 0), (0.105, 0.05), (0.07, 0.11), (0, 0.13)], 22), copper, loc=(-0.17, -0.06, 0.865))
	part("KettleKnob", sphere(0.014, 8), c["gold"], loc=(-0.17, -0.06, 1.0))
	rod("KettleSpout", (-0.25, -0.06, 0.91), (-0.31, -0.06, 0.985), 0.017, copper, 0.01)
	part("KettleHandle", torus(0.065, 0.007, 20, 6), c["dark"], loc=(-0.17, -0.06, 0.985), rot=(90, 0, 0))


def bunting():
	c = palette()
	tints = [c["pink"], c["cream"], material("Teal", "5fb0a5"), c["gold"], c["lilac"]]

	def z(t):
		return 0.18 - 0.2 * (1 - (2 * t - 1) ** 2)
	curve("Cord", [(-1 + k / 10, -0.03, z(k / 20)) for k in range(21)], 0.008, c["dark"], 6)
	for k in range(9):
		t0, t1 = (k + 0.12) / 9, (k + 0.88) / 9
		bm = bmesh.new()
		bm.faces.new((bm.verts.new((-1 + 2 * t0, -0.03, z(t0))), bm.verts.new((-1 + 2 * t1, -0.03, z(t1))), bm.verts.new((-1 + t0 + t1, -0.035, z((t0 + t1) / 2) - 0.21))))
		part("Flag", bm, tints[k % 5], thickness=0.008, smooth=False)
		part("Dot", sphere(0.022, 10), c["white"] if k % 5 != 1 else c["pink"], loc=(-1 + t0 + t1, -0.038, z((t0 + t1) / 2) - 0.07), scale=(1, 0.3, 1))
	for x in (-1, 1):
		part("Nail", sphere(0.022, 10), c["gold"], loc=(x * 0.99, -0.03, 0.18))


def grandfather_clock():
	c = palette()
	slab("Plinth", (0.6, 0.42, 0.22), c["dark"], (0, 0, 0.11), width=0.02)
	slab("Trunk", (0.44, 0.32, 1.1), c["wood"], (0, 0, 0.76), width=0.02)
	slab("Window", (0.26, 0.02, 0.86), material("CaseGlass", "2f2747", roughness=0.2), (0, -0.165, 0.78), width=0.008)
	for s in (-1, 1):
		slab("Frame", (0.025, 0.03, 0.92), c["dark"], (s * 0.145, -0.165, 0.78), width=0.006)
	for z in (0.33, 1.23):
		slab("Frame", (0.31, 0.03, 0.03), c["dark"], (0, -0.165, z), width=0.006)
	rod("Rod", (0.03, -0.18, 1.18), (0.05, -0.18, 0.56), 0.007, c["gold"])
	part("Bob", cyl(0.07, 0.07, 0.015, 26), c["gold"], loc=(0.052, -0.175, 0.52), rot=(90, 0, 0))
	rod("Chain", (-0.07, -0.18, 1.18), (-0.07, -0.18, 0.82), 0.004, c["gold"], seg=6)
	part("Weight", cyl(0.022, 0.022, 0.13, 14), c["gold"], loc=(-0.07, -0.18, 0.7))
	slab("Hood", (0.56, 0.4, 0.5), c["dark"], (0, 0, 1.54), width=0.02)
	part("Face", cyl(0.2, 0.2, 0.02, 36), c["cream"], loc=(0, -0.195, 1.54), rot=(90, 0, 0))
	part("Bezel", torus(0.205, 0.016, 36, 8), c["gold"], loc=(0, -0.21, 1.54), rot=(90, 0, 0))
	for k in range(12):
		a = TAU * k / 12
		part("Mark", sphere(0.011 if k % 3 else 0.018, 8), c["navy"], loc=(0.165 * math.sin(a), -0.217, 1.54 + 0.165 * math.cos(a)), scale=(1, 0.3, 1))
	rod("Hour", (0, -0.222, 1.54), (-0.075, -0.222, 1.6), 0.008, c["navy"], 0.004)
	rod("Minute", (0, -0.224, 1.54), (0.075, -0.224, 1.655), 0.006, c["navy"], 0.003)
	slab("Cornice", (0.62, 0.44, 0.05), c["wood"], (0, 0, 1.81), width=0.015)
	part("Crest", cyl(0.2, 0.2, 0.1, 30), c["dark"], loc=(0, -0.1, 1.83), rot=(90, 0, 0))
	part("Moon", sphere(0.06, 16), c["gold"], loc=(0, -0.21, 1.93), scale=(1, 0.4, 1))
	for s in (-1, 1):
		part("Finial", lathe([(0, 0), (0.025, 0), (0.035, 0.04), (0.012, 0.09), (0, 0.13)], 14), c["gold"], loc=(s * 0.25, -0.12, 1.83))


def gramophone():
	c = palette()
	slab("Foot", (0.42, 0.42, 0.03), c["dark"], (0, 0.02, 0.015), width=0.01)
	slab("Box", (0.38, 0.38, 0.16), c["wood"], (0, 0.02, 0.1), width=0.015)
	slab("Lid", (0.4, 0.4, 0.02), c["dark"], (0, 0.02, 0.185), width=0.008)
	part("Record", cyl(0.15, 0.15, 0.01, 32), c["navy"], loc=(0, 0.0, 0.196))
	part("Label", cyl(0.05, 0.05, 0.004, 24), c["pink"], loc=(0, 0.0, 0.206))
	curve("Crank", [(0.19, 0.04, 0.11), (0.25, 0.04, 0.11), (0.25, 0.04, 0.05)], 0.008, c["gold"])
	curve("Arm", [(0.1, 0.17, 0.2), (0.1, 0.17, 0.28), (0.06, 0.08, 0.27), (0.03, -0.02, 0.215)], 0.01, c["gold"])
	curve("Neck", [(-0.08, 0.18, 0.19), (-0.08, 0.18, 0.3), (-0.05, 0.14, 0.37)], 0.02, c["gold"])
	horn = part("Horn", lathe([(0.02, 0), (0.035, 0.08), (0.065, 0.16), (0.13, 0.23), (0.2, 0.26), (0.19, 0.262), (0.12, 0.236), (0.055, 0.165), (0.025, 0.08), (0.012, 0.0)], 16), material("Horn", "e58fb0", roughness=0.4), loc=(-0.05, 0.14, 0.36), rot=(52, 0, 12), smooth=False)
	part("Rim", torus(0.2, 0.009, 16, 6), c["gold"], loc=horn.location + horn.rotation_euler.to_matrix() @ Vector((0, 0, 0.26)), rot=(52, 0, 12))


def see_through(name, color, alpha):
	m = material(name, color, roughness=0.05)
	m.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = alpha
	m.surface_render_method = "BLENDED"
	return m


def snow_globe():
	c = palette()
	snow = material("Snow", "f7fbff")
	part("Base", lathe([(0, 0), (0.1, 0), (0.1, 0.03), (0.08, 0.05), (0.075, 0.07), (0, 0.07)], 26), c["dark"])
	part("Band", torus(0.09, 0.007, 28, 6), c["gold"], loc=(0, 0, 0.045))
	part("Drift", sphere(0.085, 18), snow, loc=(0, 0, 0.09), scale=(1, 1, 0.35))
	slab("House", (0.05, 0.045, 0.045), c["pink"], (0.01, 0, 0.135), width=0.003)
	part("Roof", lathe([(0, 0), (0.048, 0), (0, 0.04)], 4), c["clay"], loc=(0.01, 0, 0.156), rot=(0, 0, 45), smooth=False)
	slab("Door", (0.012, 0.004, 0.022), c["dark"], (0.01, -0.024, 0.124), width=0.001)
	for x, y, s in ((-0.045, -0.01, 1), (0.055, 0.03, 0.7)):
		for k in range(3):
			r = 0.024 * s * (1 - k * 0.25)
			part("Fir", lathe([(0, 0), (r, 0), (0, 0.03 * s)], 10), c["leaf"], loc=(x, y, 0.108 + k * 0.017 * s))
	random.seed(3)
	for _ in range(30):
		v = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 1))).normalized() * random.uniform(0.045, 0.088)
		if v.z > -0.02:
			part("Flake", bead(0.004), snow, loc=(v.x, v.y, 0.165 + v.z))
	part("Glass", sphere(0.1, 26), see_through("GlobeGlass", "dff4ff", 0.2), loc=(0, 0, 0.165))


def writing_desk():
	c = palette()
	slab("Top", (1.3, 0.7, 0.05), c["wood"], (0, 0, 0.775), width=0.018, segments=2)
	slab("Blotter", (0.6, 0.4, 0.006), material("Leather", "5f8a72"), (0, -0.08, 0.802), width=0.003)
	slab("Apron", (1.18, 0.56, 0.12), c["dark"], (0, 0.02, 0.69), width=0.01)
	for x in (-0.38, 0, 0.38):
		slab("Drawer", (0.34, 0.03, 0.09), c["wood"], (x, -0.27, 0.69), width=0.008)
		part("Knob", sphere(0.016, 10), c["gold"], loc=(x, -0.292, 0.69))
	for sx in (-1, 1):
		for sy in (-1, 1):
			turned_leg("Leg", sx * 0.56, sy * 0.27, 0.64, c["dark"], 0.032)
	slab("Rail", (1.1, 0.03, 0.03), c["dark"], (0, 0.27, 0.16), width=0.006)


def globe():
	c = palette()
	for k in range(3):
		a = TAU * k / 3 + math.pi / 2
		curve("Leg", [(0.24 * math.cos(a), 0.24 * math.sin(a), 0.02), (0.17 * math.cos(a), 0.17 * math.sin(a), 0.1), (0.03 * math.cos(a), 0.03 * math.sin(a), 0.2)], 0.018, c["dark"])
	part("Pole", lathe([(0, 0), (0.045, 0), (0.025, 0.12), (0.04, 0.2), (0.022, 0.28), (0.03, 0.42), (0, 0.42)], 16), c["dark"], loc=(0, 0, 0.17))
	mid = Vector((0, 0, 0.86))
	part("Ball", sphere(0.235, 32), material("Sea", "7fc4d6", roughness=0.4), loc=mid)
	random.seed(8)
	for k in range(16):
		v = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 0.8))).normalized()
		ob = part("Isle", sphere(random.uniform(0.04, 0.095), 9), c["leaf2"] if k % 3 else c["bread"], loc=mid + v * 0.229, smooth=False, scale=(1, random.uniform(0.6, 1.2), 0.16))
		ob.rotation_mode = "QUATERNION"
		ob.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(v)
	part("Meridian", torus(0.265, 0.012, 40, 8), c["gold"], loc=mid, rot=(90, 0, 20))
	part("Horizon", torus(0.285, 0.018, 40, 6), c["wood"], loc=mid, scale=(1, 1, 0.8))
	for s in (-1, 1):
		part("Pin", sphere(0.02, 10), c["gold"], loc=mid + Vector((0, 0, s * 0.262)))


def orrery():
	c = palette()
	part("Foot", lathe([(0, 0), (0.3, 0), (0.28, 0.05), (0.09, 0.1), (0.05, 0.2), (0.07, 0.3), (0.035, 0.4), (0.035, 0.85), (0, 0.85)], 30), c["dark"])
	for z, r in ((0.05, 0.285), (0.3, 0.075), (0.62, 0.042)):
		part("Ring", torus(r, 0.012, 32, 8), c["gold"], loc=(0, 0, z))
	part("Gear", cyl(0.14, 0.14, 0.03, 30), c["gold"], loc=(0, 0, 0.8))
	for k in range(16):
		a = TAU * k / 16
		slab("Tooth", (0.03, 0.025, 0.03), c["gold"], (0.148 * math.cos(a), 0.148 * math.sin(a), 0.815), rot=(0, 0, math.degrees(a)), width=0.003)
	rod("Axle", (0, 0, 0.82), (0, 0, 1.37), 0.012, c["gold"])
	part("Bulb", sphere(0.1, 22), c["glow"], loc=(0, 0, 1.08))
	worlds = [(0.2, 0.4, 0.035, c["clay"]), (0.31, 2.3, 0.05, material("Sea", "7fc4d6")), (0.42, 4.1, 0.045, c["pink"]), (0.53, 5.5, 0.065, c["lilac"])]
	for k, (r, a, size, mat) in enumerate(worlds):
		x, y, z = r * math.cos(a), r * math.sin(a), 0.86 + k * 0.012
		part("Orbit", torus(r, 0.004, 48, 6), c["gold"], loc=(0, 0, z))
		rod("Arm", (0, 0, z), (x, y, z), 0.006, c["gold"], seg=8)
		rod("Pin", (x, y, z), (x, y, 1.08 - size), 0.005, c["gold"], seg=8)
		part("World", sphere(size, 18), mat, loc=(x, y, 1.08))
		if k == 1:
			part("Moon", sphere(0.016, 10), c["cream"], loc=(x + 0.075, y, 1.1))
		if k == 3:
			part("Halo", torus(size * 1.6, 0.007, 30, 6), c["gold"], loc=(x, y, 1.08), rot=(24, 10, 0), scale=(1, 1, 0.4))
	part("Star", sphere(0.024, 10), c["gold"], loc=(0, 0, 1.38))


def bubble_lamp():
	c = palette()
	blob = material("Blob", "8fe8ff", emit=2.5)
	part("Base", lathe([(0, 0), (0.09, 0), (0.06, 0.1), (0.068, 0.13), (0, 0.13)], 24), c["gold"])
	part("Cap", lathe([(0, 0), (0.052, 0), (0.035, 0.07), (0, 0.075)], 22), c["gold"], loc=(0, 0, 0.42))
	for x, y, z, r in ((0.0, 0, 0.17, 0.036), (0.015, -0.01, 0.235, 0.024), (-0.016, 0.008, 0.28, 0.018), (0.008, 0.0, 0.33, 0.027), (-0.008, 0, 0.385, 0.013)):
		part("Bulb", sphere(r, 14), blob, loc=(x, y, z), scale=(1, 1, 1.15))
	part("Glass", lathe([(0.064, 0.13), (0.078, 0.2), (0.072, 0.32), (0.05, 0.425)], 26), see_through("LampGlass", "a9d8ff", 0.3))


def guild_banner():
	c = palette()
	violet = material("Violet", "5a4a8a")
	rod("Bar", (-0.4, -0.04, 0.7), (0.4, -0.04, 0.7), 0.018, c["wood"])
	for s in (-1, 1):
		part("End", sphere(0.032, 12), c["gold"], loc=(s * 0.4, -0.04, 0.7))

	def cloth(w, side, tip, y, mat):
		bm = bmesh.new()
		cols = [bm.verts.new((-w + 2 * w * k / 6, y, 0.7)) for k in range(7)]
		low = [bm.verts.new((-w + 2 * w * k / 6, y, side + (tip - side) * (1 - abs(k - 3) / 3))) for k in range(7)]
		for k in range(6):
			bm.faces.new((cols[k], cols[k + 1], low[k + 1], low[k]))
		part("Cloth", bm, mat, thickness=0.006)
	cloth(0.34, -0.5, -0.74, -0.03, c["gold"])
	cloth(0.315, -0.47, -0.7, -0.042, violet)
	part("Moon", torus(0.15, 0.03, 36, 8), c["gold"], loc=(0, -0.052, 0.2), rot=(90, 0, 0), scale=(1, 1, 0.4))
	slab("Handle", (0.03, 0.02, 0.26), c["bread"], (0, -0.06, 0.18), rot=(0, 35, 0), width=0.006)
	slab("Head", (0.14, 0.03, 0.07), c["white"], (0.075, -0.065, 0.285), rot=(0, 35, 0), width=0.01)
	for x in (-0.16, 0, 0.16):
		for k in range(5):
			a = TAU * k / 5
			part("Star", sphere(0.022, 8), c["gold"], loc=(x + 0.02 * math.sin(a), -0.05, -0.16 + 0.02 * math.cos(a)), scale=(0.8, 0.3, 0.8))
	for k in range(7):
		x, z = -0.34 + 0.68 * k / 6, -0.5 - 0.24 * (1 - abs(k - 3) / 3)
		rod("Tassel", (x, -0.035, z), (x, -0.035, z - 0.05), 0.006, c["gold"], 0.014, seg=8)


def guild_lamp():
	c = palette()
	violet = material("Violet", "5a4a8a")
	part("Foot", lathe([(0, 0), (0.24, 0), (0.22, 0.06), (0.1, 0.12), (0, 0.12)], 6), c["navy"], smooth=False)
	part("Pole", lathe([(0, 0), (0.05, 0), (0.032, 0.1), (0.032, 0.6), (0.05, 0.65), (0.032, 0.7), (0.032, 1.22), (0, 1.22)], 16), violet, loc=(0, 0, 0.1))
	for z in (0.14, 0.75, 1.3):
		part("Ring", torus(0.05, 0.012, 24, 8), c["gold"], loc=(0, 0, z))
	part("Tray", cyl(0.08, 0.17, 0.07, 6), c["gold"], loc=(0, 0, 1.34), smooth=False)
	part("Bulb", lathe([(0, 0), (0.07, 0.07), (0.075, 0.2), (0, 0.33)], 6), material("VioletGlow", "d8c9ff", emit=3.0), loc=(0, 0, 1.42), smooth=False)
	for k in range(6):
		a = TAU * k / 6
		rod("Bar", (0.155 * math.cos(a), 0.155 * math.sin(a), 1.4), (0.14 * math.cos(a), 0.14 * math.sin(a), 1.74), 0.01, c["gold"], seg=8)
	part("Roof", lathe([(0, 0), (0.2, 0), (0.09, 0.09), (0.03, 0.15), (0, 0.16)], 6), c["navy"], loc=(0, 0, 1.73), smooth=False)
	part("Finial", sphere(0.026, 12), c["gold"], loc=(0, 0, 1.9))


# ---- hats: they sit at the origin, looking along -Y ----

def tricorn():
	main, gold, plume = material("Main", "2f3a66"), material("Trim", "e8bd62", roughness=0.4), material("Plume", "ff9cc6")
	n = 72

	def edge(k):
		a = TAU * k / n
		corner = 0.5 + 0.5 * math.cos(3 * (a + math.pi / 2))
		r = 0.19 + 0.085 * corner ** 1.5
		return Vector((r * math.cos(a), r * math.sin(a), 0.135 - 0.115 * corner))
	part("Crown", lathe([(0.142, -0.03), (0.148, 0.03), (0.146, 0.09), (0.12, 0.135), (0.06, 0.155), (0, 0.16)], 32), main)
	bm = bmesh.new()
	rows = []
	for t in (0.0, 0.5, 1.0):
		row = []
		for k in range(n):
			a, e = TAU * k / n, edge(k)
			p = Vector((0.13 * math.cos(a), 0.13 * math.sin(a), 0.0)).lerp(e, t)
			p.z = e.z * t ** 1.7
			row.append(bm.verts.new(p))
		rows.append(row)
	for lo, hi in zip(rows, rows[1:]):
		for k in range(n):
			bm.faces.new((lo[k], lo[(k + 1) % n], hi[(k + 1) % n], hi[k]))
	part("Brim", bm, main, thickness=0.01)
	for k in range(n):
		rod("Braid", edge(k), edge(k + 1), 0.008, gold, seg=6)
	part("Rosette", sphere(0.028, 12), gold, loc=(0.125, -0.13, 0.11), scale=(1, 0.6, 1))
	for k in range(9):
		t = k / 8
		part("Feather", sphere(0.036 * (1 - 0.55 * t), 10), plume, loc=(0.13 + 0.05 * math.sin(t * 2.6), -0.11 + 0.23 * t, 0.12 + 0.11 * math.sin(t * 2.2)), scale=(0.5, 1.2, 1))


def acorn():
	cap, dark, leaf, stem = material("Main", "a9713f"), material("Scale", "8a5830"), material("Leaf", "8fb95a"), material("Stem", "6b4426")
	part("Cap", lathe([(0.0, 0.0), (0.15, -0.03), (0.172, -0.01), (0.168, 0.045), (0.13, 0.11), (0.06, 0.15), (0, 0.155)], 32), cap)
	for row, (r, z, n) in enumerate(((0.171, 0.01, 18), (0.158, 0.055, 16), (0.13, 0.098, 13), (0.088, 0.13, 9))):
		for k in range(n):
			a = TAU * (k + 0.5 * (row % 2)) / n
			part("Scale", bead(0.034), dark if (k + row) % 2 else cap, loc=(r * math.cos(a), r * math.sin(a), z), rot=(0, 0, math.degrees(a)), scale=(0.35, 0.95, 0.75))
	curve("Stem", [(0, 0, 0.14), (0.005, 0, 0.19), (0.03, 0.01, 0.23)], 0.014, stem)
	for s, t in ((1, 30), (-1, -40)):
		part("Leaf", sphere(0.06, 12), leaf, loc=(0.045 * s, 0.02, 0.175), rot=(0, -18 * s, t), scale=(1.1, 0.5, 0.12))


def nightcap():
	cloth, stripe, fur = material("Main", "8f9fe0"), material("Stripe", "dfe6ff"), material("Trim", "ffffff")
	path = [Vector(p) for p in ((0, 0, 0.0), (0, 0.003, 0.07), (0.012, 0.015, 0.14), (0.065, 0.055, 0.19), (0.13, 0.10, 0.18), (0.185, 0.13, 0.115), (0.215, 0.15, 0.04), (0.225, 0.155, -0.03))]
	radii = [0.15, 0.156, 0.142, 0.105, 0.07, 0.045, 0.03, 0.014]
	fine = [(path[k].lerp(path[k + 1], s / 3), radii[k] + (radii[k + 1] - radii[k]) * s / 3) for k in range(7) for s in range(3)] + [(path[-1], radii[-1])]
	rings = []
	for k, (p, r) in enumerate(fine):
		q = Vector((0, 0, 1)).rotation_difference((fine[min(k + 1, len(fine) - 1)][0] - fine[max(k - 1, 0)][0]).normalized())
		rings.append([p + q @ Vector((r * math.cos(TAU * j / 24), r * math.sin(TAU * j / 24), 0)) for j in range(24)])
	for k in range(len(rings) - 1):
		bm = bmesh.new()
		lo, hi = [bm.verts.new(v) for v in rings[k]], [bm.verts.new(v) for v in rings[k + 1]]
		for j in range(24):
			bm.faces.new((lo[j], lo[(j + 1) % 24], hi[(j + 1) % 24], hi[j]))
		part("Cloth", bm, stripe if (k // 2) % 2 else cloth, thickness=0.004)
	for k in range(20):
		a = TAU * k / 20
		part("Fur", sphere(0.033, 7), fur, loc=(0.15 * math.cos(a), 0.15 * math.sin(a), 0.0))
	part("Pompom", sphere(0.045, 14), fur, loc=(0.226, 0.156, -0.055))


def frog():
	green, belly, black, pink, white = material("Main", "8fcf7a"), material("Pale", "e6f7c9"), material("Eye", "2b2238"), material("Blush", "ff9cb8"), material("White", "ffffff")
	part("Cap", lathe([(0.148, -0.03), (0.155, 0.02), (0.14, 0.085), (0.09, 0.13), (0, 0.145)], 32), green)
	part("Band", torus(0.15, 0.018, 36, 8), belly, loc=(0, 0, -0.02))
	for s in (-1, 1):
		part("Lid", sphere(0.052, 18), green, loc=(s * 0.082, -0.055, 0.135))
		part("White", sphere(0.04, 16), white, loc=(s * 0.084, -0.082, 0.142))
		part("Pupil", sphere(0.023, 12), black, loc=(s * 0.084, -0.109, 0.144), scale=(1, 0.6, 1.15))
		part("Glint", sphere(0.007, 8), white, loc=(s * 0.084 - 0.008, -0.123, 0.153))
		part("Blush", sphere(0.02, 10), pink, loc=(s * 0.105, -0.107, 0.055), scale=(1, 0.5, 0.6))
	curve("Mouth", [(x, -math.sqrt(0.153 ** 2 - x * x), 0.045 + 3.0 * x * x) for x in [-0.07 + 0.14 * k / 12 for k in range(13)]], 0.0045, black, 6)


# ---- what only the Wishing Well gives ----

def starlet(mat, loc, r, depth=0.4, tilt=0.0, turn=0.0):
	"""A plump five-pointed star, facing -Y."""
	bm = bmesh.new()
	rim = [bm.verts.new((r * (1.0 if k % 2 == 0 else 0.48) * math.sin(TAU * k / 10), 0, r * (1.0 if k % 2 == 0 else 0.48) * math.cos(TAU * k / 10))) for k in range(10)]
	front, back = bm.verts.new((0, -r * depth, 0)), bm.verts.new((0, r * depth, 0))
	for k in range(10):
		bm.faces.new((front, rim[k], rim[(k + 1) % 10]))
		bm.faces.new((back, rim[(k + 1) % 10], rim[k]))
	return part("Star", bm, mat, loc=loc, rot=(tilt, 0, turn), smooth=False)


def moonlet(mat, loc, r, w=0.24, start=50, sweep=260, seg=22, rot=0):
	"""A crescent drawn in x, z."""
	pts = []
	for k in range(seg + 1):
		a = math.radians(start + rot + sweep * k / seg)
		pts.append((Vector(loc) + Vector((math.cos(a) * r, 0, math.sin(a) * r)), r * w * math.sin(math.pi * k / seg) + 0.006))
	for (a, ra), (b, rb) in zip(pts, pts[1:]):
		rod("Moon", a, b, ra, mat, rb, seg=10)


def star_tree():
	c = palette()
	bark, shine = material("NightBark", "5a4a7a"), material("StarGlow", "ffd66e", emit=0.8)
	part("Foot", lathe([(0, 0), (0.34, 0), (0.30, 0.10), (0.16, 0.16), (0, 0.16)], 9), c["soil"], smooth=False)
	trunk = [(0, 0, 0.1), (0.05, 0.02, 0.55), (-0.04, 0, 1.0), (0.02, -0.02, 1.4)]
	for k, (a, b) in enumerate(zip(trunk, trunk[1:])):
		rod("Trunk", a, b, 0.10 - 0.022 * k, bark, 0.078 - 0.022 * k)
		part("Knot", sphere(0.078 - 0.022 * k, 10), bark, loc=b)
	random.seed(6)
	for k in range(9):
		a = TAU * k / 9 + 0.3
		base = Vector(trunk[2]).lerp(Vector(trunk[3]), (k % 3) / 2.2)
		reach = 0.42 + 0.22 * (k % 3) / 2
		mid = base + Vector((math.cos(a) * reach * 0.6, math.sin(a) * reach * 0.6, 0.38))
		tip = base + Vector((math.cos(a) * reach, math.sin(a) * reach, 0.62 + 0.3 * (k % 2)))
		rod("Branch", base, mid, 0.032, bark, 0.022)
		rod("Branch", mid, tip, 0.022, bark, 0.010)
		starlet(shine, tip + Vector((0, 0, 0.08)), 0.10, turn=math.degrees(a) + 90)
		low = mid + Vector((math.cos(a) * 0.12, math.sin(a) * 0.12, -0.25))
		rod("Thread", mid, low, 0.004, c["gold"], seg=5)
		starlet(shine if k % 2 else c["gold"], low - Vector((0, 0, 0.05)), 0.055, turn=math.degrees(a) + 90)
	starlet(shine, (0.02, -0.02, 2.45), 0.16)
	rod("Top", trunk[3], (0.02, -0.02, 2.35), 0.034, bark, 0.012)


def moon_arch():
	c = palette()
	stone, shine = material("PaleStone", "c9c4d8"), material("MoonGlow", "c9d6ff", emit=0.6)
	for s in (-1, 1):
		part("Foot", lathe([(0, 0), (0.24, 0), (0.22, 0.12), (0.15, 0.18), (0, 0.18)], 8), stone, loc=(s * 1.08, 0, 0), smooth=False)
		part("Post", lathe([(0, 0), (0.10, 0), (0.085, 1.5), (0, 1.5)], 12), stone, loc=(s * 1.08, 0, 0.16))
		part("Ring", torus(0.10, 0.02, 20, 8), c["gold"], loc=(s * 1.08, 0, 1.62))
	n = 16
	pts = [Vector((-math.cos(math.pi * k / n) * 1.08, 0, 1.66 + math.sin(math.pi * k / n) * 1.0)) for k in range(n + 1)]
	for k, (a, b) in enumerate(zip(pts, pts[1:])):
		rod("Arch", a, b, 0.085, stone, seg=12)
		part("Joint", sphere(0.085, 12), stone, loc=b)
	moonlet(shine, (0, -0.02, 2.05), 0.33, rot=0)
	rod("Chain", (0, 0, 2.62), (0, 0, 2.40), 0.008, c["gold"])
	random.seed(9)
	for k in range(26):   # moonflowers climbing it
		t = k / 25
		p = pts[int(t * n)] if 0.12 < t < 0.88 else Vector(((-1 if t < 0.5 else 1) * 1.08, 0, 0.3 + 1.3 * (t / 0.12 if t < 0.5 else (1 - t) / 0.12)))
		off = Vector((random.uniform(-0.08, 0.08), random.uniform(-0.11, -0.05) * random.choice((1, -1)), random.uniform(-0.05, 0.05)))
		part("Leaf", sphere(0.075, 8), c["leaf"] if k % 2 else c["leaf2"], loc=p + off, scale=(1.3, 0.5, 0.8), smooth=False)
		if k % 2:
			for q in range(5):
				a = TAU * q / 5
				part("Petal", bead(0.035), c["lilac"] if k % 4 == 1 else c["white"], loc=p + off * 1.5 + Vector((math.cos(a) * 0.035, 0, math.sin(a) * 0.035)))


def star_fountain():
	c = palette()
	stone, water = material("PaleStone", "c9c4d8"), material("StarWater", "8fd0ff", emit=0.35)
	shine = material("StarGlow", "ffd66e", emit=0.8)
	part("Basin", lathe([(0, 0), (0.80, 0), (0.88, 0.10), (0.84, 0.34), (0.90, 0.42), (0.78, 0.42), (0.74, 0.30), (0, 0.28)], 10), stone, smooth=False)
	part("Water", cyl(0.76, 0.76, 0.02, 30), water, loc=(0, 0, 0.34))
	part("Stem", lathe([(0, 0), (0.17, 0), (0.09, 0.2), (0.12, 0.42), (0.08, 0.55), (0, 0.55)], 14), stone, loc=(0, 0, 0.3))
	part("Dish", lathe([(0, 0), (0.12, 0), (0.42, 0.14), (0.45, 0.20), (0.38, 0.19), (0, 0.13)], 26), stone, loc=(0, 0, 0.82))
	part("Upper", cyl(0.37, 0.37, 0.015, 24), water, loc=(0, 0, 0.99))
	for k in range(8):
		a = TAU * k / 8
		pts = [Vector((math.cos(a) * r, math.sin(a) * r, z)) for r, z in ((0.42, 1.0), (0.52, 0.94), (0.58, 0.72), (0.60, 0.36))]
		for p, q in zip(pts, pts[1:]):
			rod("Fall", p, q, 0.016, water, seg=6)
	rod("Rod", (0, 0, 0.95), (0, 0, 1.28), 0.02, c["gold"])
	starlet(shine, (0, 0, 1.46), 0.20)
	for k in range(5):
		a = TAU * k / 5 + 0.3
		starlet(shine if k % 2 else c["gold"], (math.cos(a) * 0.5, math.sin(a) * 0.5, 0.38), 0.06, tilt=80, turn=k * 50)
	for k in range(10):
		a = TAU * (k + 0.5) / 10
		part("Stud", sphere(0.035, 8), c["gold"], loc=(math.cos(a) * 0.85, math.sin(a) * 0.85, 0.22))


def gold_cauldron():
	c = palette()
	gold, stone = material("RichGold", "f0be4a", roughness=0.25), material("PaleStone", "c9c4d8")
	part("Plinth", lathe([(0, 0), (0.48, 0), (0.48, 0.10), (0.36, 0.16), (0.34, 0.50), (0.44, 0.56), (0.44, 0.64), (0, 0.64)], 8), stone, smooth=False)
	slab("Plate", (0.34, 0.02, 0.14), gold, (0, -0.335, 0.34), width=0.006)
	starlet(stone, (0, -0.35, 0.34), 0.05)
	for k in range(3):
		a = TAU * k / 3 + 0.5
		part("Leg", lathe([(0, 0), (0.04, 0), (0.03, 0.12), (0, 0.13)], 10), gold, loc=(math.cos(a) * 0.2, math.sin(a) * 0.2, 0.63))
	part("Pot", lathe([(0, 0), (0.16, 0.0), (0.31, 0.12), (0.34, 0.26), (0.28, 0.40), (0.32, 0.45), (0.27, 0.45), (0.24, 0.38), (0, 0.36)], 30), gold, loc=(0, 0, 0.72))
	part("Rim", torus(0.30, 0.03, 34, 8), gold, loc=(0, 0, 1.17))
	for s in (-1, 1):
		part("Ear", torus(0.075, 0.018, 18, 8), gold, loc=(s * 0.36, 0, 1.02), rot=(90, 0, 0))
	random.seed(2)
	for k in range(12):
		a, r = TAU * k / 12, 0.05 + 0.17 * (k % 3) / 2
		starlet(gold if k % 2 else c["lilac"], (math.cos(a) * r, math.sin(a) * r, 1.14 + 0.10 * (1 - r * 4) + 0.03 * (k % 2)), 0.07, tilt=random.uniform(20, 90), turn=random.uniform(0, 360))


def comet_lamp():
	c = palette()
	shine = material("StarGlow", "ffd66e", emit=0.8)
	part("Rose", lathe([(0, 0), (0.10, 0), (0.07, -0.05), (0, -0.05)], 20), c["gold"])
	rod("Cord", (0, 0, -0.03), (0, 0, -0.38), 0.008, c["navy"])
	starlet(shine, (0.24, 0, -0.60), 0.22, depth=0.5)
	tails = [("ffd1e0", 0.10, 0.0), ("bfe6ff", 0.0, 0.03), ("d9c6ff", -0.10, -0.03)]
	for k, (col, dz, dy) in enumerate(tails):
		mat = material("Tail%d" % k, col, emit=0.3)
		pts = [Vector((0.16 - t * 0.76, dy, -0.60 + dz * (0.4 + t) + 0.22 * t * t)) for t in [i / 7 for i in range(8)]]
		for i, (a, b) in enumerate(zip(pts, pts[1:])):
			rod("Tail", a, b, 0.055 * (1 - i / 7.5), mat, 0.055 * (1 - (i + 1) / 7.5) + 0.002, seg=8)
	rod("Yoke", (0, 0, -0.38), (0.14, 0, -0.52), 0.01, c["gold"])
	rod("Yoke", (0, 0, -0.38), (-0.16, 0, -0.56), 0.01, c["gold"])
	for k in range(4):
		x = -0.42 + 0.2 * k
		rod("Thread", (x, 0, -0.55), (x, 0, -0.74 - 0.04 * (k % 2)), 0.003, c["gold"], seg=5)
		starlet(shine, (x, 0, -0.79 - 0.04 * (k % 2)), 0.045)


def moon_swing():
	c = palette()
	shine = material("MoonCream", "ffe9b5", emit=0.35)
	n = 26   # a big crescent lying on its back, to sit in
	pts = []
	for k in range(n + 1):
		a = math.radians(150 + 245 * k / n)
		pts.append((Vector((math.cos(a) * 0.62 + 0.0, 0, math.sin(a) * 0.62 + 0.86)), 0.02 + 0.20 * abs(math.sin(math.pi * k / n)) ** 0.8))
	for (a, ra), (b, rb) in zip(pts, pts[1:]):
		rod("Moon", a, b, ra, shine, rb, seg=14)
		part("Joint", sphere(rb, 14), shine, loc=b)
	slab("Cushion", (0.62, 0.42, 0.10), c["lilac"], (-0.05, -0.02, 0.50), width=0.04, segments=3, smooth=True)
	for s in (-1, 1):
		part("Foot", lathe([(0, 0), (0.18, 0), (0.10, 0.10), (0, 0.12)], 14), c["gold"], loc=(s * 0.30, 0, 0), scale=(1, 1.3, 1))
	for x, z, r in ((0.32, 1.52, 0.10), (-0.18, 1.72, 0.07), (0.10, 1.80, 0.05)):
		starlet(material("StarGlow", "ffd66e", emit=0.8), (x, 0, z), r)
		rod("Wire", (x, 0, z - r * 0.8), (x * 0.75 + 0.25, 0, 1.18), 0.006, c["gold"], seg=6)


def halo():
	gold, shine = material("Trim", "ffd56b", roughness=0.3), material("Main", "fff0b0")
	part("Band", torus(0.135, 0.008, 40, 8), gold, loc=(0, 0, 0.0))
	for k in range(9):
		a = TAU * k / 9 - math.pi / 2
		starlet(shine if k % 2 else gold, (0.17 * math.cos(a), 0.17 * math.sin(a), 0.10 + 0.035 * (k % 2)), 0.042 if k else 0.06, turn=math.degrees(a) + 90)
		rod("Wire", (0.135 * math.cos(a), 0.135 * math.sin(a), 0), (0.168 * math.cos(a), 0.168 * math.sin(a), 0.075 + 0.035 * (k % 2)), 0.003, gold, seg=5)


def crescent():
	silver, night = material("Main", "dfe6ff", roughness=0.3), material("Trim", "6f7fd0")
	part("Band", torus(0.138, 0.012, 40, 8), silver, loc=(0, 0, 0.0))
	moonlet(silver, (0, -0.135, 0.13), 0.095, w=0.22, start=-240, sweep=300)
	starlet(material("Glow", "fff0b0"), (0, -0.14, 0.13), 0.035)
	for s in (-1, 1):
		for k in range(3):
			a = -math.pi / 2 + s * (0.55 + 0.42 * k)
			part("Gem", lathe([(0, 0), (0.016, 0.02), (0.012, 0.05), (0, 0.075 - 0.012 * k)], 6), night, loc=(0.138 * math.cos(a), 0.138 * math.sin(a), 0.008), smooth=False)


def pearl():
	"""A tiara for the Moon Pearls: a scallop at the front, strings of pearls to either side."""
	silver, shell, inside = material("Trim", "f3e2c4", roughness=0.3), material("Main", "ffd3de", roughness=0.35), material("Shell", "fff3ec", roughness=0.3)
	pearl_ = material("Pearl", "fdf8ff", roughness=0.12)
	arc = [-math.pi / 2 + math.radians(-104 + 8 * k) for k in range(27)]   # a half hoop, its ends in her hair
	curve("Band", [(0.138 * math.cos(a) * (1 - 0.10 * max(abs(k - 13) - 8, 0) / 5), 0.138 * math.sin(a), 0) for k, a in enumerate(arc)], 0.008, silver)
	for k in range(9):   # the ribs of the scallop
		a = math.radians(-64 + 16 * k)
		n = 0.105 - 0.026 * abs(k - 4) / 4
		tip = (math.sin(a) * n, -0.150 + 0.018 * (1 - math.cos(a)), 0.022 + math.cos(a) * n)
		rod("Rib", (math.sin(a) * 0.012, -0.143, 0.020), tip, 0.007, shell if k % 2 else inside, 0.0145, seg=8)
		part("Lip", sphere(0.0147, 10), shell if k % 2 else inside, loc=tip)
	part("Foot", sphere(0.020, 12), silver, loc=(0, -0.146, 0.016), scale=(1.5, 0.7, 0.7))
	part("Heart", sphere(0.023, 16), pearl_, loc=(0, -0.164, 0.040))
	for s in (-1, 1):
		for k in range(9):
			a = -math.pi / 2 + s * (0.44 + 0.185 * k)
			r = 0.0135 - 0.0007 * k
			part("Bead", sphere(r, 12), pearl_, loc=(0.140 * math.cos(a), 0.140 * math.sin(a), 0.014 + 0.004 * (k % 2)))
		for k in range(3):   # and points that stand up between them
			a = -math.pi / 2 + s * (0.60 + 0.36 * k)
			h = 0.062 - 0.013 * k
			rod("Point", (0.139 * math.cos(a), 0.139 * math.sin(a), 0.006), (0.146 * math.cos(a), 0.146 * math.sin(a), h), 0.0035, silver, 0.002, seg=6)
			part("Drop", sphere(0.0095 - 0.001 * k, 12), pearl_, loc=(0.146 * math.cos(a), 0.146 * math.sin(a), h + 0.006))


def wand():
	"""The witch's own: held at the origin, its star 27 cm up."""
	bark, gold, vine = material("WandWood", "7a4e36"), material("WandGold", "e8bd62", roughness=0.35), material("WandVine", "b8a3e3")
	pts = [Vector((0.004 * math.sin(k * 1.1), 0.004 * math.cos(k * 1.4), -0.075 + 0.030 * k)) for k in range(12)]
	for k, (a, b) in enumerate(zip(pts, pts[1:])):
		r = 0.0125 - 0.00065 * k
		rod("Wood", a, b, r, bark, r - 0.00065, seg=9)
		part("Knot", sphere(r - 0.0005, 8), bark, loc=b)
	part("Pommel", sphere(0.017, 12), gold, loc=pts[0])
	for z in (-0.045, 0.048):
		part("Band", torus(0.0125, 0.0035, 18, 6), gold, loc=(0, 0, z))
	spiral = [Vector((math.cos(t * 9.5) * (0.0125 - 0.004 * t), math.sin(t * 9.5) * (0.0125 - 0.004 * t), 0.06 + 0.17 * t)) for t in [i / 26 for i in range(27)]]
	for a, b in zip(spiral, spiral[1:]):
		rod("Vine", a, b, 0.0028, vine, seg=5)
	moonlet(gold, (0, 0, 0.292), 0.026, w=0.17, start=-215, sweep=250, seg=16)
	starlet(material("WandStar", "fff0a8", emit=1.2), (0, 0, 0.292), 0.021, depth=0.5)


def vanity():
	"""A dressing table with a tall mirror, and the stool to sit on before it. She faces the glass (+Y)."""
	c = palette()
	glow = material("BulbGlow", "ffe2a8", emit=1.6)
	slab("Top", (1.24, 0.46, 0.05), c["cream"], (0, 0.36, 0.78), width=0.02, segments=2)
	slab("Rim", (1.18, 0.40, 0.05), c["gold"], (0, 0.36, 0.735), width=0.01)
	for sx in (-1, 1):
		slab("Drawers", (0.34, 0.40, 0.44), c["cream"], (sx * 0.42, 0.36, 0.50), width=0.02, segments=2)
		for z in (0.39, 0.60):
			slab("Front", (0.28, 0.02, 0.17), c["lilac"], (sx * 0.42, 0.155, z), width=0.01)
			part("Knob", sphere(0.018, 10), c["gold"], loc=(sx * 0.42, 0.135, z))
		for y in (0.20, 0.52):
			part("Leg", lathe([(0, 0), (0.022, 0), (0.018, 0.06), (0.036, 0.22), (0.028, 0.30), (0, 0.30)], 12), c["gold"], loc=(sx * 0.42, y, 0), smooth=True)
	part("Frame", torus(0.40, 0.035, 40, 8), c["gold"], loc=(0, 0.50, 1.32), rot=(90, 0, 0), scale=(0.94, 1.22, 1))
	part("Back", cyl(0.40, 0.40, 0.02, 40), c["lilac"], loc=(0, 0.53, 1.32), rot=(90, 0, 0), scale=(0.94, 1.22, 1))
	for sx in (-1, 1):
		rod("Post", (sx * 0.30, 0.50, 0.78), (sx * 0.27, 0.50, 1.0), 0.020, c["gold"])
	part("Moon", torus(0.055, 0.016, 20, 8), c["gold"], loc=(0, 0.48, 1.88), rot=(90, 0, 0))
	for k in range(7):   # little lights round the glass
		a = math.pi * (0.06 + 0.88 * k / 6)
		part("Bulb", sphere(0.022, 10), glow, loc=(math.cos(a) * 0.42, 0.455, 1.32 + math.sin(a) * 0.54))
	for i, (x, col) in enumerate(((-0.50, "pink"), (-0.40, "lilac"), (0.50, "gold"))):   # scent bottles
		glass = material(f"Scent{i}", ["ff9cc6", "b79cf0", "ffd27a"][i], roughness=0.1)
		part("Bottle", lathe([(0, 0), (0.030, 0), (0.038, 0.03), (0.030, 0.07), (0.010, 0.085), (0.010, 0.10), (0, 0.10)], 12), glass, loc=(x, 0.40 + 0.05 * (i % 2), 0.805), smooth=True)
		part("Stopper", sphere(0.016, 10), c["gold"], loc=(x, 0.40 + 0.05 * (i % 2), 0.915))
	part("Bowl", lathe([(0, 0), (0.05, 0), (0.075, 0.035), (0.068, 0.035), (0, 0.012)], 16), c["pink"], loc=(0.33, 0.30, 0.805), smooth=True)
	part("Puff", sphere(0.042, 12), c["cream"], loc=(0.33, 0.30, 0.845), scale=(1, 1, 0.7))
	rod("Handle", (-0.24, 0.22, 0.818), (-0.12, 0.28, 0.818), 0.010, c["gold"])
	slab("Brush", (0.09, 0.045, 0.025), c["wood"], (-0.075, 0.302, 0.820), rot=(0, 0, 27), width=0.01)
	part("Seat", cyl(0.22, 0.22, 0.09, 24), c["pink"], loc=(0, -0.34, 0.45), smooth=True)
	part("Band", torus(0.215, 0.014, 28, 8), c["gold"], loc=(0, -0.34, 0.46))
	for k in range(4):
		a = math.pi / 4 + k * TAU / 4
		rod("Foot", (math.cos(a) * 0.15, -0.34 + math.sin(a) * 0.15, 0.45), (math.cos(a) * 0.19, -0.34 + math.sin(a) * 0.19, 0), 0.022, c["cream"], r2=0.015)


def bubble_bath():
	"""A tub on claw feet, long from side to side, with taps, a tray and a towel."""
	c = palette()
	white = material("Enamel", "fdf8f4", roughness=0.2)
	part("Tub", lathe([(0, 0.10), (0.30, 0.10), (0.42, 0.22), (0.47, 0.46), (0.50, 0.62), (0.53, 0.65), (0.50, 0.68), (0.46, 0.64), (0.42, 0.44), (0.34, 0.26), (0, 0.20)], 32), white, scale=(1.62, 1.0, 1), smooth=True)
	part("Side", lathe([(0.440, 0.24), (0.478, 0.46), (0.500, 0.57), (0.478, 0.57), (0.440, 0.24)], 32), c["lilac"], scale=(1.62, 1.0, 1), smooth=True)
	part("Rim", torus(0.515, 0.022, 40, 8), c["gold"], loc=(0, 0, 0.665), scale=(1.60, 1.0, 1))
	for sx in (-1, 1):
		for sy in (-1, 1):
			part("Claw", sphere(0.055, 10), c["gold"], loc=(sx * 0.46, sy * 0.24, 0.05))
			rod("Ankle", (sx * 0.46, sy * 0.24, 0.05), (sx * 0.40, sy * 0.20, 0.20), 0.028, c["gold"])
	curve("Tap", [(0.90, 0, 0.0), (0.90, 0, 0.86), (0.86, 0, 0.95), (0.78, 0, 0.97), (0.72, 0, 0.92), (0.71, 0, 0.86)], 0.020, c["gold"])
	for sy in (-1, 1):
		rod("Turn", (0.90, 0, 0.74), (0.90, sy * 0.10, 0.76), 0.014, c["gold"])
		part("Knob", sphere(0.026, 10), c["pink"], loc=(0.90, sy * 0.11, 0.76))
	slab("Tray", (0.20, 1.10, 0.025), c["wood"], (0.44, 0, 0.70), width=0.01)
	flame = material("TrayFlame", "ffd27a", emit=2.0)
	part("Candle", cyl(0.032, 0.032, 0.09, 12), c["cream"], loc=(0.44, -0.34, 0.712))
	part("Flame", sphere(0.016, 8), flame, loc=(0.44, -0.34, 0.825), scale=(1, 1, 1.7))
	part("Duck", sphere(0.055, 12), c["gold"], loc=(0.44, 0.32, 0.762), scale=(1.2, 0.9, 0.85))
	part("DuckHead", sphere(0.034, 10), c["gold"], loc=(0.40, 0.32, 0.825))
	part("Beak", sphere(0.014, 8), c["clay"], loc=(0.362, 0.32, 0.820))
	slab("Towel", (0.34, 0.05, 0.36), c["pink"], (-0.30, -0.535, 0.52), width=0.02, segments=2)
	slab("Hem", (0.34, 0.056, 0.03), c["cream"], (-0.30, -0.537, 0.40), width=0.008)


def bath_foam():
	"""Bubbles heaped up to the chin (not in the catalogue: rituals.gd puts it in the tub)."""
	foam = material("Foam", "ffffff", roughness=0.55)
	blush = material("FoamBlush", "ffe6f2", roughness=0.55)
	rng = random.Random(4)
	for k in range(150):
		a, d = k * 2.39996, math.sqrt((k + 0.5) / 150)
		x, y = math.cos(a) * d * 0.70, math.sin(a) * d * 0.41
		near = max(0.0, 1.0 - math.hypot((x + 0.22) / 0.46, y / 0.40))   # heaped round her, at the high end
		z = 0.62 + 0.23 * near ** 0.7 + rng.uniform(-0.02, 0.03)
		part("Foam", sphere(rng.uniform(0.055, 0.105), 10), blush if k % 5 == 0 else foam, loc=(x, y, z), smooth=True)


def ever_hearth():
	"""A fire of its own: old stone round a Hearthgem that never goes out."""
	c = palette()
	stone, pale = material("OldStone", "a199b4"), material("OldStone2", "bdb5cc")
	inlay, ember, gem = material("Inlay", "d8b36a", roughness=0.35), material("Ember", "ff9a4a", emit=2.2), material("Hearthgem", "ffb070", emit=2.6)
	slab("Base", (1.60, 0.72, 0.14), stone, (0, 0, 0.07), width=0.03, segments=2)
	for s in (-1, 1):
		for k in range(4):
			slab("Side", (0.30, 0.52, 0.245), pale if (k + (s > 0)) % 2 else stone, (s * 0.60, 0.06, 0.265 + 0.25 * k), width=0.03, segments=2)
		part("Curl", torus(0.10, 0.018, 24, 8), inlay, loc=(s * 0.60, -0.22, 0.86), rot=(90, 0, 0))
	slab("Back", (0.95, 0.08, 1.0), material("Soot", "4a3a44"), (0, 0.28, 0.64), width=0.0)
	slab("Mantel", (1.66, 0.66, 0.13), pale, (0, 0.02, 1.21), width=0.03, segments=2)
	slab("Line", (1.52, 0.02, 0.03), inlay, (0, -0.31, 1.21), width=0.005)
	part("Bowl", lathe([(0, 0), (0.20, 0.02), (0.30, 0.13), (0.27, 0.13), (0, 0.06)], 20), inlay, loc=(0, 0.0, 0.14), smooth=True)
	for k in range(9):
		a = k * 2.4
		part("Coal", sphere(0.055, 8), ember if k % 2 else material("Coal", "5a3a3c"), loc=(math.cos(a) * 0.15, math.sin(a) * 0.15, 0.27))
	part("Gem", lathe([(0, 0), (0.10, 0.12), (0.07, 0.26), (0, 0.36)], 6), gem, loc=(0, 0, 0.26), smooth=False)
	for s in (-1, 1):
		part("GemSide", lathe([(0, 0), (0.05, 0.06), (0.03, 0.15), (0, 0.20)], 6), gem, loc=(s * 0.11, 0.02, 0.27), rot=(0, s * 24, 0), smooth=False)


def copper_lamp():
	"""A bracket for the wall by Garrick, with the curl that holds no weight."""
	copper, dark = material("Copper", "d8764a", roughness=0.35), material("CopperDark", "9a4a32")
	glow = material("LampGlow", "ffd08a", emit=1.8)
	slab("Plate", (0.09, 0.03, 0.42), dark, (0, 0.13, 0.0), width=0.01)
	curve("Arm", [(0, 0.12, -0.10), (0, 0.02, 0.02), (0, -0.10, 0.10), (0, -0.22, 0.12)], 0.013, copper)
	pts = []
	for k in range(22):
		t = k / 21
		a = math.pi * (0.9 - 2.7 * t)
		r = 0.10 * (1 - 0.68 * t)
		pts.append((0, -0.14 - math.cos(a) * r, 0.22 + math.sin(a) * r))
	curve("Curl", pts, 0.009, copper)
	part("End", sphere(0.017, 10), copper, loc=pts[-1])
	rod("Hang", (0, -0.22, 0.12), (0, -0.22, 0.04), 0.005, dark)
	part("Cap", lathe([(0, 0.05), (0.03, 0.04), (0.085, 0), (0, 0)], 10), copper, loc=(0, -0.22, 0.0))
	part("Light", cyl(0.055, 0.045, 0.14, 12), glow, loc=(0, -0.22, -0.14))
	for k in range(4):
		a = math.pi / 4 + k * TAU / 4
		rod("Bar", (math.cos(a) * 0.068, -0.22 + math.sin(a) * 0.068, 0), (math.cos(a) * 0.060, -0.22 + math.sin(a) * 0.060, -0.15), 0.006, copper)
	part("Foot", cyl(0.07, 0.05, 0.02, 12), copper, loc=(0, -0.22, -0.17))


def music_box():
	"""It hums back. Its lid is up, and a small witch turns on a Singing Lens."""
	c = palette()
	lens = material("SingingLens", "a6f2ec", emit=0.9)
	slab("Box", (0.34, 0.26, 0.14), c["lilac"], (0, 0, 0.07), width=0.02, segments=2)
	slab("Edge", (0.36, 0.28, 0.02), c["gold"], (0, 0, 0.145), width=0.006)
	slab("Lid", (0.34, 0.03, 0.24), c["lilac"], (0, 0.15, 0.26), rot=(-14, 0, 0), width=0.015, segments=2)
	slab("Glass", (0.26, 0.012, 0.17), c["cream"], (0, 0.128, 0.265), rot=(-14, 0, 0), width=0.004)
	part("Lens", cyl(0.075, 0.075, 0.012, 24), lens, loc=(0, -0.01, 0.155))
	part("Ring", torus(0.078, 0.008, 24, 6), c["gold"], loc=(0, -0.01, 0.162))
	part("Skirt", lathe([(0, 0), (0.040, 0), (0.016, 0.055), (0, 0.055)], 14), c["pink"], loc=(0, -0.01, 0.166))
	part("Bodice", sphere(0.016, 10), c["cream"], loc=(0, -0.01, 0.228))
	part("Head", sphere(0.015, 10), c["cream"], loc=(0, -0.01, 0.254))
	part("Hat", lathe([(0, 0), (0.030, 0), (0.028, 0.004), (0.013, 0.007), (0, 0.045)], 12), material("SmallHat", "5b3f86"), loc=(0, -0.01, 0.262))
	rod("Crank", (0.17, 0, 0.07), (0.215, 0, 0.07), 0.007, c["gold"])
	rod("Crank2", (0.215, 0, 0.07), (0.215, 0, 0.11), 0.007, c["gold"])
	part("Knob", sphere(0.012, 8), c["gold"], loc=(0.215, 0, 0.115))


def moonsilver():
	"""Odile's diadem: three fine arcs that cross over the brow, a drop of light, and leaves to either side."""
	silver, pale = material("Trim", "e4e9fa", roughness=0.16), material("Main", "c3cdf0", roughness=0.2)
	drop = material("Drop", "bfe0ff", emit=0.5, roughness=0.1)
	arc = [-math.pi / 2 + math.radians(-106 + 8 * k) for k in range(28)]
	curve("Band", [(0.139 * math.cos(a), 0.139 * math.sin(a), 0) for a in arc], 0.0055, silver)
	for s in (-1, 1):
		curve("Arc", [(0.140 * math.cos(-math.pi / 2 + s * t), 0.140 * math.sin(-math.pi / 2 + s * t), 0.052 * math.sin(max(0.0, 1 - abs(t - 0.10) / 1.05) * math.pi / 2)) for t in [-0.30 + 0.09 * k for k in range(17)]], 0.004, silver)
		for k in range(6):   # leaves
			a = -math.pi / 2 + s * (0.46 + 0.20 * k)
			h = 0.058 - 0.007 * k
			part("Leaf", lathe([(0, 0), (0.008, h * 0.45), (0, h)], 6), pale if k % 2 else silver, loc=(0.140 * math.cos(a), 0.140 * math.sin(a), 0.006), rot=(0, s * 26, math.degrees(a) + 90), scale=(1.3, 0.5, 1), smooth=False)
	part("Star", lathe([(0, -0.028), (0.013, 0), (0, 0.040)], 4), silver, loc=(0, -0.146, 0.066), smooth=False)
	part("Drop", lathe([(0, -0.030), (0.012, -0.010), (0.007, 0.006), (0, 0.018)], 12), drop, loc=(0, -0.150, 0.018), smooth=True)
	rod("Thread", (0, -0.147, 0.045), (0, -0.150, 0.034), 0.002, silver, seg=5)


GOODS = [ever_hearth, copper_lamp, music_box, tea_set, vanity, bubble_bath, bath_foam, parasol, cake_stand, bread_oven, dress_form, folding_screen, hat_stand, bed_moonpetal, bed_sunflower, bed_lavender, bed_toadstool,
	wood_stove, bunting, grandfather_clock, gramophone, snow_globe, writing_desk, globe, orrery, bubble_lamp, guild_banner, guild_lamp, star_tree, moon_arch, star_fountain, gold_cauldron, comet_lamp, moon_swing]

if __name__ == "__main__":
	only = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
	for make in GOODS + [tricorn, acorn, nightcap, frog, halo, crescent, pearl, moonsilver, wand]:
		if only and make.__name__ not in only:
			continue
		reset()
		make()
		still = [o for o in bpy.data.objects if not o.name.startswith("Grow")]   # one mesh, one draw a colour
		join("Body", still)
		if make in GOODS:
			export(make.__name__)
		else:
			bpy.ops.export_scene.gltf(filepath=str((HATS.parent if make is wand else HATS) / f"{make.__name__}.glb"), export_format="GLB", export_apply=True, export_yup=True)
			print("WROTE", make.__name__)
