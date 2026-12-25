# Builds the furniture set in assets/furniture/*.glb (Decor items).
# Run: blender -b --python tools/blender/make_furniture.py
# Sizes match Decor.ITEMS so seats, colliders and stacking line up.
# Floor items: origin at floor centre. Wall items: origin on the wall face, sticking out along
# Godot +Z (Blender -Y). Ceiling items: origin on the ceiling, hanging down.
# Fronts face Godot +Z, i.e. Blender -Y. Named parts the game lights: "Flame", "Bulb".
import math
import sys
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import craft  # noqa: E402
import make_machines as mm  # noqa: E402
from make_machines import box, cyl, lathe, part, reset, sphere, torus, beam  # noqa: E402

OUT = Path(__file__).resolve().parents[2] / "assets" / "furniture"


def material(name, color, emit=0.0, roughness=0.8):
	"""Like make_machines.material, but hex colours are sRGB: convert to Blender's linear values."""
	m = bpy.data.materials.get(name)
	if m:
		return m
	m = bpy.data.materials.new(name)
	m.use_nodes = True
	bsdf = m.node_tree.nodes["Principled BSDF"]
	srgb = [int(color[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
	rgb = tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in srgb)
	bsdf.inputs["Base Color"].default_value = (*rgb, 1.0)
	bsdf.inputs["Roughness"].default_value = roughness
	if emit:
		bsdf.inputs["Emission Color"].default_value = (*rgb, 1.0)
		bsdf.inputs["Emission Strength"].default_value = emit
	return m


def bevel(ob, width=0.015, segments=1):
	mod = ob.modifiers.new("Bevel", "BEVEL")
	mod.width = width
	mod.segments = segments
	mod.limit_method = "ANGLE"
	return ob


def slab(name, size, mat, loc, rot=(0, 0, 0), width=0.015, segments=1, smooth=False):
	return bevel(part(name, box(*size), mat, loc=loc, rot=rot, smooth=smooth), width, segments)


def export(name):
	OUT.mkdir(parents=True, exist_ok=True)
	path = OUT / f"{name}.glb"
	craft.dress([ob for ob in bpy.context.scene.objects if ob.type == "MESH"])
	craft.write(path)
	print("WROTE", path)


def palette():
	return {
		"wood": material("Wood", "b98552", roughness=0.85),
		"dark": material("DarkWood", "8a5a3c", roughness=0.85),
		"cream": material("Cream", "fff4e0"),
		"pink": material("Pink", "f4b6cf"),
		"lilac": material("Lilac", "b8a3e3"),
		"leaf": material("Leaf", "7fae63"),
		"leaf2": material("LeafLight", "9cc677"),
		"gold": material("Gold", "e8c060", roughness=0.4),
		"navy": material("Navy", "3d3350"),
		"clay": material("Clay", "c46a4f"),
		"white": material("Linen", "fbf7f2"),
		"sky": material("Sky", "bfe6ff"),
		"soil": material("Soil", "6b4a3a"),
		"bread": material("Bread", "e3a85e"),
		"glow": material("Glow", "ffe7b8", emit=3.0),
		"flame": material("FlameGlow", "ffc977", emit=6.0),
	}


def turned_leg(name, x, y, height, mat, r=0.045):
	profile = [(0, 0), (r, 0), (r * 0.85, height * 0.12), (r * 1.2, height * 0.4), (r * 0.75, height * 0.7), (r, height * 0.88), (r, height), (0, height)]
	return part(name, lathe(profile, 12), mat, loc=(x, y, 0))


def make_table():
	reset()
	c = palette()
	slab("Top", (1.5, 0.9, 0.08), c["wood"], (0, 0, 0.74), width=0.025, segments=2)
	slab("Apron", (1.36, 0.76, 0.1), c["dark"], (0, 0, 0.65))
	for sx in (-1, 1):
		for sy in (-1, 1):
			turned_leg("Leg", sx * 0.64, sy * 0.36, 0.7, c["dark"])
	export("table")


def make_chair():
	reset()
	c = palette()
	slab("Seat", (0.48, 0.48, 0.06), c["wood"], (0, 0, 0.45), width=0.02)
	slab("Cushion", (0.42, 0.42, 0.07), c["pink"], (0, -0.01, 0.51), width=0.03, segments=3, smooth=True)
	for sx in (-1, 1):
		for sy in (-1, 1):
			turned_leg("Leg", sx * 0.2, sy * 0.2, 0.42, c["dark"], 0.03)
		part("BackPost", cyl(0.028, 0.024, 0.56, 10), c["dark"], loc=(sx * 0.21, 0.21, 0.42))
	slab("TopRail", (0.5, 0.05, 0.12), c["wood"], (0, 0.21, 0.92), width=0.02)
	for x in (-0.1, 0, 0.1):
		slab("Slat", (0.05, 0.03, 0.3), c["wood"], (x, 0.21, 0.71))
	part("Heart", sphere(0.035, 10), c["pink"], loc=(0, 0.18, 0.92), scale=(1, 0.4, 1))
	export("chair")


def make_stool():
	reset()
	c = palette()
	part("Seat", cyl(0.21, 0.21, 0.07), c["wood"], loc=(0, 0, 0.43))
	part("Cushion", lathe([(0, 0), (0.18, 0), (0.17, 0.03), (0.1, 0.055), (0, 0.06)]), c["lilac"], loc=(0, 0, 0.5))
	for i in range(3):
		a = i * 2 * math.pi / 3
		beam("Leg", (math.cos(a) * 0.1, math.sin(a) * 0.1, 0.44), (math.cos(a) * 0.18, math.sin(a) * 0.18, 0), 0.022, c["dark"], 8)
	part("Ring", torus(0.135, 0.012, 20, 6), c["dark"], loc=(0, 0, 0.18))
	export("stool")


def make_counter():
	reset()
	c = palette()
	slab("Body", (1.0, 0.58, 0.78), c["cream"], (0, 0.01, 0.47), width=0.02)
	slab("Plinth", (0.96, 0.54, 0.08), c["dark"], (0, 0.02, 0.04))
	slab("Top", (1.04, 0.64, 0.06), c["wood"], (0, 0, 0.87), width=0.02, segments=2)
	for x in (-0.25, 0.25):
		slab("Drawer", (0.44, 0.03, 0.2), c["cream"], (x, -0.29, 0.72), width=0.012)
		part("Knob", sphere(0.022, 10), c["gold"], loc=(x, -0.315, 0.72))
		slab("Door", (0.44, 0.03, 0.46), c["cream"], (x, -0.29, 0.34), width=0.012)
		slab("DoorPanel", (0.34, 0.02, 0.34), c["pink"], (x, -0.305, 0.34), width=0.008)
		part("DoorKnob", sphere(0.02, 10), c["gold"], loc=(x - 0.17 * (1 if x < 0 else -1), -0.32, 0.46))
	export("counter")


def make_bookshelf():
	reset()
	c = palette()
	for x in (-0.48, 0.48):
		slab("Side", (0.04, 0.4, 1.9), c["wood"], (x, 0, 0.95))
	slab("Back", (1.0, 0.03, 1.9), c["dark"], (0, 0.185, 0.95))
	slab("Crown", (1.08, 0.44, 0.05), c["wood"], (0, -0.01, 1.875), width=0.012)
	spines = [c["pink"], c["lilac"], c["sky"], c["leaf"], c["gold"], c["clay"], c["cream"]]
	for shelf in range(4):
		z = 0.04 + shelf * 0.46
		slab("Shelf", (0.96, 0.38, 0.04), c["wood"], (0, 0, z))
		x = -0.42
		n = 0
		while x < 0.36:
			w = 0.05 + 0.03 * ((shelf * 7 + n * 3) % 3)
			h = 0.26 + 0.04 * ((shelf + n * 5) % 4)
			tilt = 8 if (shelf + n) % 6 == 5 else 0
			slab("Book", (w, 0.26, h), spines[(shelf * 3 + n) % len(spines)], (x + w / 2, -0.02, z + 0.02 + h / 2), rot=(0, tilt, 0), width=0.006)
			x += w + 0.012
			n += 1
	export("bookshelf")


def make_bed():
	reset()
	c = palette()
	slab("Frame", (1.1, 2.1, 0.26), c["wood"], (0, 0, 0.17), width=0.02)
	for sx in (-1, 1):
		for sy in (-1, 1):
			part("Leg", cyl(0.05, 0.045, 0.06, 10), c["dark"], loc=(sx * 0.48, sy * 0.98, 0))
	slab("Mattress", (1.0, 2.0, 0.18), c["white"], (0, 0, 0.39), width=0.05, segments=3, smooth=True)
	slab("Blanket", (1.06, 1.3, 0.05), c["lilac"], (0, -0.36, 0.5), width=0.02, segments=2, smooth=True)
	for sx in (-1, 1):
		slab("Drape", (0.03, 1.3, 0.24), c["lilac"], (sx * 0.535, -0.36, 0.38), width=0.01)
	slab("Fold", (1.07, 0.16, 0.07), c["pink"], (0, 0.26, 0.51), width=0.025, segments=2, smooth=True)
	part("Pillow", sphere(0.5, 16), c["white"], loc=(0, 0.76, 0.54), scale=(0.7, 0.3, 0.13))
	slab("Headboard", (1.14, 0.08, 0.7), c["dark"], (0, 1.03, 0.6), width=0.02)
	part("HeadArch", mm.arch(0.08, 0.57, 0.0, 24), c["dark"], loc=(0, 1.03, 0.95), rot=(0, 0, 90), scale=(1, 1, 0.45))
	part("Moon", cyl(0.12, 0.12, 0.02, 24), c["gold"], loc=(0, 0.985, 0.9), rot=(90, 0, 0))
	part("MoonBite", cyl(0.1, 0.1, 0.022, 24), c["dark"], loc=(0.05, 0.983, 0.93), rot=(90, 0, 0))
	slab("Footboard", (1.14, 0.06, 0.34), c["dark"], (0, -1.03, 0.4), width=0.02)
	export("bed")


def make_rug():
	reset()
	c = palette()
	part("Outer", cyl(1.0, 1.0, 0.02, 48), c["pink"])
	part("Middle", cyl(0.78, 0.78, 0.024, 48), c["cream"])
	part("Inner", cyl(0.5, 0.5, 0.028, 48), c["lilac"])
	for i in range(8):
		a = i * math.pi / 4
		part("Petal", sphere(0.09, 10), c["pink"], loc=(math.cos(a) * 0.64, math.sin(a) * 0.64, 0.02), scale=(1, 1, 0.12))
	for i in range(40):
		a = i * 2 * math.pi / 40
		part("Tassel", box(0.025, 0.07, 0.01), c["cream"], loc=(math.cos(a) * 1.03, math.sin(a) * 1.03, 0.005), rot=(0, 0, math.degrees(a) + 90))
	export("rug")


def make_plant():
	reset()
	c = palette()
	part("Pot", lathe([(0, 0), (0.11, 0), (0.15, 0.22), (0.165, 0.22), (0.165, 0.27), (0.14, 0.27), (0.13, 0.25), (0, 0.25)]), c["clay"])
	part("Soil", cyl(0.135, 0.135, 0.02), c["soil"], loc=(0, 0, 0.24))
	for i in range(7):
		a = i * 2 * math.pi / 7
		tip = (math.cos(a) * 0.17, math.sin(a) * 0.17, 0.42 + 0.06 * (i % 3))
		beam("Stem", (0, 0, 0.25), tip, 0.008, c["leaf"], 6)
		leaf = part("Leaf", sphere(0.09, 12), c["leaf2"] if i % 2 else c["leaf"], loc=tip, scale=(1.0, 0.55, 0.18))
		leaf.rotation_euler = (math.radians(25), 0, a)
	part("Bud", sphere(0.05, 10), c["pink"], loc=(0, 0, 0.55))
	export("plant")


def make_books():
	reset()
	c = palette()
	covers = [c["lilac"], c["pink"], c["sky"]]
	for i in range(3):
		w, d = 0.28 - i * 0.03, 0.2 - i * 0.02
		z = 0.03 + i * 0.062
		slab("Cover", (w, d, 0.06), covers[i], (0, 0, z), rot=(0, 0, 10 * (i - 1)), width=0.008)
		slab("Pages", (w - 0.02, d - 0.012, 0.045), c["cream"], (0.008, 0, z), rot=(0, 0, 10 * (i - 1)), width=0.004)
	export("books")


def make_bread():
	reset()
	c = palette()
	part("Basket", lathe([(0, 0), (0.15, 0), (0.2, 0.1), (0.205, 0.11), (0.19, 0.11), (0.14, 0.015), (0, 0.015)]), c["wood"])
	part("Cloth", box(0.3, 0.3, 0.01), c["pink"], loc=(0, 0, 0.09), rot=(0, 0, 45))
	for i in range(3):
		part("Loaf", sphere(0.08, 14), c["bread"], loc=(-0.08 + i * 0.08, 0.015 * (i % 2), 0.12), scale=(1.4, 0.85, 0.75))
	export("bread")


def make_candle():
	reset()
	c = palette()
	part("Dish", lathe([(0, 0), (0.05, 0), (0.07, 0.02), (0.065, 0.025), (0, 0.012)]), c["gold"])
	part("Handle", torus(0.03, 0.008, 12, 6), c["gold"], loc=(0.08, 0, 0.02), rot=(90, 0, 0))
	part("Wax", cyl(0.035, 0.033, 0.2, 16), c["cream"], loc=(0, 0, 0.015))
	part("Drip", sphere(0.012, 8), c["cream"], loc=(0.034, 0, 0.17), scale=(1, 1, 2.4))
	part("Flame", sphere(0.022, 10), c["flame"], loc=(0, 0, 0.25), scale=(1, 1, 1.7))
	export("candle")


def make_shelf():
	reset()
	c = palette()
	slab("Board", (1.0, 0.28, 0.05), c["wood"], (0, -0.14, 0), width=0.012)
	for x in (-0.36, 0.36):
		slab("Bracket", (0.04, 0.03, 0.18), c["dark"], (x, -0.015, -0.1))
		slab("Brace", (0.035, 0.2, 0.035), c["dark"], (x, -0.09, -0.11), rot=(-40, 0, 0))
	export("shelf")


def make_painting():
	reset()
	c = palette()
	for z in (-0.28, 0.28):
		slab("FrameH", (0.8, 0.05, 0.06), c["gold"], (0, -0.025, z), width=0.012)
	for x in (-0.37, 0.37):
		slab("FrameV", (0.06, 0.05, 0.62), c["gold"], (x, -0.025, 0), width=0.012)
	part("Sky", box(0.68, 0.01, 0.5), c["sky"], loc=(0, -0.012, 0))
	part("HillBack", sphere(0.3, 16), c["leaf2"], loc=(-0.14, -0.018, -0.24), scale=(1.1, 0.05, 0.55))
	part("HillFront", sphere(0.3, 16), c["leaf"], loc=(0.17, -0.022, -0.27), scale=(1.0, 0.05, 0.45))
	part("Sun", cyl(0.065, 0.065, 0.01, 20), c["pink"], loc=(0.17, -0.02, 0.12), rot=(90, 0, 0))
	part("Cottage", box(0.07, 0.01, 0.06), c["cream"], loc=(-0.1, -0.03, -0.08))
	part("CottageRoof", box(0.09, 0.01, 0.03), c["clay"], loc=(-0.1, -0.031, -0.035))
	export("painting")


def make_clock():
	reset()
	c = palette()
	part("Face", cyl(0.21, 0.21, 0.05, 40), c["navy"], loc=(0, 0, 0), rot=(90, 0, 0))
	part("Rim", torus(0.215, 0.018, 40, 8), c["gold"], loc=(0, -0.05, 0), rot=(90, 0, 0))
	part("Moon", cyl(0.12, 0.12, 0.015, 32), c["gold"], loc=(-0.03, -0.05, 0.02), rot=(90, 0, 0))
	part("MoonBite", cyl(0.1, 0.1, 0.017, 32), c["navy"], loc=(0.03, -0.051, 0.05), rot=(90, 0, 0))
	for i in range(12):
		a = i * math.pi / 6
		part("Tick", sphere(0.012, 6), c["cream"], loc=(math.cos(a) * 0.18, -0.055, math.sin(a) * 0.18))
	slab("HourHand", (0.018, 0.01, 0.11), c["cream"], (0, -0.065, 0.05), width=0.004)
	slab("MinuteHand", (0.14, 0.01, 0.014), c["cream"], (0.06, -0.068, 0), width=0.004)
	export("clock")


def make_pendant():
	reset()
	c = palette()
	part("Canopy", cyl(0.06, 0.03, 0.03, 16), c["navy"], loc=(0, 0, -0.03))
	part("Cord", cyl(0.008, 0.008, 0.42, 6), c["navy"], loc=(0, 0, -0.45))
	part("Shade", lathe([(0.025, 0.0), (0.06, -0.03), (0.13, -0.12), (0.2, -0.2), (0.215, -0.22), (0.19, -0.215), (0.11, -0.13), (0.05, -0.05), (0.02, -0.02)], 32), c["cream"], loc=(0, 0, -0.45))
	part("Trim", torus(0.207, 0.012, 32, 6), c["gold"], loc=(0, 0, -0.665))
	part("Bulb", sphere(0.065, 14), c["glow"], loc=(0, 0, -0.64))
	export("pendant")


def make_hanging_plant():
	reset()
	c = palette()
	part("Hook", torus(0.03, 0.007, 12, 6), c["gold"], loc=(0, 0, -0.03), rot=(90, 0, 0))
	for i in range(3):
		a = i * 2 * math.pi / 3
		beam("Cord", (0, 0, -0.05), (math.cos(a) * 0.15, math.sin(a) * 0.15, -0.52), 0.007, c["cream"], 6)
	part("Pot", lathe([(0, 0), (0.1, 0), (0.16, 0.16), (0.17, 0.18), (0, 0.17)]), c["clay"], loc=(0, 0, -0.68))
	for i in range(7):
		a = i * 2 * math.pi / 7
		part("Leaf", sphere(0.08, 10), c["leaf"] if i % 2 else c["leaf2"], loc=(math.cos(a) * 0.12, math.sin(a) * 0.12, -0.47), scale=(1, 0.6, 0.45))
	for i in range(4):
		a = i * math.pi / 2 + 0.4
		for k in range(4):
			r = 0.17 + 0.01 * k
			part("Vine", sphere(0.035, 8), c["leaf2"] if k % 2 else c["leaf"], loc=(math.cos(a) * r, math.sin(a) * r, -0.6 - k * 0.07 - 0.03 * (i % 2)), scale=(1, 0.6, 1))
	export("hanging_plant")


def cushion(name, size, mat, loc):
	return slab(name, size, mat, loc, width=min(size) * 0.35, segments=3, smooth=True)


def make_sofa():
	reset()
	c = palette()
	slab("Base", (1.8, 0.8, 0.3), c["wood"], (0, 0, 0.22), width=0.03, segments=2)
	for sx in (-1, 1):
		for sy in (-1, 1):
			part("Foot", cyl(0.045, 0.035, 0.08, 10), c["dark"], loc=(sx * 0.8, sy * 0.32, 0))
		cushion("Arm", (0.22, 0.82, 0.46), c["lilac"], (sx * 0.8, 0.01, 0.5))
	cushion("Back", (1.6, 0.24, 0.5), c["lilac"], (0, 0.29, 0.66))
	for x in (-0.39, 0.39):
		cushion("Seat", (0.76, 0.6, 0.16), c["pink"], (x, -0.08, 0.44))
	for x, m in ((-0.5, "cream"), (0.52, "gold")):
		part("Pillow", sphere(0.5, 14), c[m], loc=(x, 0.1, 0.66), rot=(-15, 0, 0), scale=(0.34, 0.12, 0.3))
	export("sofa")


def make_armchair():
	reset()
	c = palette()
	slab("Base", (0.9, 0.8, 0.3), c["wood"], (0, 0, 0.22), width=0.03, segments=2)
	for sx in (-1, 1):
		for sy in (-1, 1):
			part("Foot", cyl(0.04, 0.03, 0.08, 10), c["dark"], loc=(sx * 0.36, sy * 0.32, 0))
		cushion("Arm", (0.18, 0.8, 0.42), c["sky"], (sx * 0.36, 0.01, 0.5))
	cushion("Back", (0.86, 0.22, 0.6), c["sky"], (0, 0.3, 0.7))
	cushion("Seat", (0.56, 0.6, 0.16), c["cream"], (0, -0.08, 0.44))
	part("Pillow", sphere(0.5, 14), c["pink"], loc=(0, 0.14, 0.68), rot=(-15, 0, 0), scale=(0.3, 0.1, 0.26))
	export("armchair")


def make_coffee_table():
	reset()
	c = palette()
	slab("Top", (1.1, 0.6, 0.06), c["wood"], (0, 0, 0.42), width=0.025, segments=2)
	slab("Shelf", (0.96, 0.46, 0.03), c["dark"], (0, 0, 0.12))
	for sx in (-1, 1):
		for sy in (-1, 1):
			turned_leg("Leg", sx * 0.48, sy * 0.24, 0.4, c["dark"], 0.03)
	export("coffee_table")


def make_floor_lamp():
	reset()
	c = palette()
	part("Base", lathe([(0, 0), (0.18, 0), (0.17, 0.03), (0.06, 0.05), (0, 0.05)], 24), c["gold"])
	part("Pole", cyl(0.018, 0.018, 1.3, 10), c["gold"], loc=(0, 0, 0.04))
	part("Bulb", sphere(0.07, 14), c["glow"], loc=(0, 0, 1.36))
	part("Shade", lathe([(0.21, 0.0), (0.2, 0.01), (0.12, 0.28), (0.13, 0.29), (0.22, 0.01)], 28), c["pink"], loc=(0, 0, 1.26))
	part("Fringe", torus(0.21, 0.012, 28, 6), c["cream"], loc=(0, 0, 1.26))
	export("floor_lamp")


def make_fireplace():
	reset()
	c = palette()
	brick = material("Brick", "c47a62")
	soot = material("Soot", "3a2e3a")
	ember = material("Ember", "ff9a4d", emit=5.0)
	slab("Body", (1.4, 0.5, 1.12), brick, (0, 0.05, 0.56), width=0.02)
	slab("Hearth", (1.5, 0.62, 0.08), c["cream"], (0, 0, 0.04), width=0.02)
	slab("Mantel", (1.56, 0.6, 0.08), c["wood"], (0, 0, 1.16), width=0.025, segments=2)
	slab("Opening", (0.7, 0.06, 0.52), soot, (0, -0.22, 0.36))
	part("OpeningArch", mm.arch(0.06, 0.35, 0.0, 20), soot, loc=(0, -0.22, 0.62), rot=(0, 0, 90), scale=(1, 1, 0.5))
	for i, x in enumerate((-0.16, 0.0, 0.16)):
		beam("Log", (x - 0.12, -0.3, 0.12 + 0.02 * i), (x + 0.12, -0.27, 0.1), 0.04, c["dark"], 8)
	part("Flame", sphere(0.11, 12), ember, loc=(0, -0.29, 0.22), scale=(1.3, 0.35, 1.4))
	part("FlameTip", sphere(0.06, 10), c["flame"], loc=(0.04, -0.3, 0.36), scale=(1, 0.4, 1.6))
	for x in (-0.6, 0.6):
		slab("Pillar", (0.12, 0.1, 1.08), c["cream"], (x, -0.22, 0.58), width=0.015)
	export("fireplace")


def make_wardrobe():
	reset()
	c = palette()
	slab("Body", (1.2, 0.58, 1.86), c["cream"], (0, 0.01, 1.01), width=0.025)
	slab("Plinth", (1.16, 0.54, 0.08), c["dark"], (0, 0.02, 0.04))
	slab("Crown", (1.3, 0.66, 0.08), c["wood"], (0, 0, 1.96), width=0.02, segments=2)
	for x in (-0.29, 0.29):
		slab("Door", (0.54, 0.03, 1.6), c["cream"], (x, -0.29, 1.0), width=0.015)
		slab("Panel", (0.42, 0.02, 0.6), c["lilac"], (x, -0.305, 1.32), width=0.01)
		slab("Panel", (0.42, 0.02, 0.6), c["lilac"], (x, -0.305, 0.6), width=0.01)
		part("Knob", sphere(0.025, 10), c["gold"], loc=(x - 0.2 * (1 if x > 0 else -1), -0.32, 1.0))
	part("Moon", cyl(0.09, 0.09, 0.02, 24), c["gold"], loc=(0, -0.3, 1.76), rot=(90, 0, 0))
	part("MoonBite", cyl(0.075, 0.075, 0.022, 24), c["cream"], loc=(0.04, -0.302, 1.79), rot=(90, 0, 0))
	export("wardrobe")


def potion_bottle(name, loc, mat, h=0.2, r=0.05, glass=None):
	x, y, z = loc
	part(name, lathe([(0, 0), (r, 0), (r, h * 0.55), (r * 0.35, h * 0.75), (r * 0.3, h * 0.88), (0, h * 0.88)], 14), mat, loc=(x, y, z))
	part(name + "Cork", cyl(r * 0.32, r * 0.36, h * 0.16, 10), material("Cork", "a8774f"), loc=(x, y, z + h * 0.86))


def potion_colors():
	return [material("PotionPink", "ff7fb6", emit=0.6), material("PotionTeal", "6fe0d2", emit=0.6),
		material("PotionViolet", "a785ff", emit=0.6), material("PotionGold", "ffd36b", emit=0.6)]


def make_potion_shelf():
	reset()
	c = palette()
	potions = potion_colors()
	for x in (-0.48, 0.48):
		slab("Side", (0.05, 0.35, 1.6), c["dark"], (x, 0, 0.8))
	slab("Back", (1.0, 0.03, 1.6), c["wood"], (0, 0.16, 0.8))
	for i in range(4):
		z = 0.04 + i * 0.5
		slab("Shelf", (0.96, 0.33, 0.04), c["dark"], (0, 0, min(z, 1.58)))
		if i < 3:
			for k in range(5):
				h = 0.16 + 0.05 * ((i + k * 2) % 3)
				potion_bottle("Potion", (-0.36 + k * 0.18, -0.03 * (k % 2), z + 0.02), potions[(i + k) % 4], h, 0.045 + 0.01 * (k % 2))
	part("Skull", sphere(0.07, 12), c["cream"], loc=(0.3, 0, 1.62), scale=(1, 0.9, 0.85))
	export("potion_shelf")


def make_cauldron_deco():
	reset()
	c = palette()
	iron = material("Iron", "4a4060", roughness=0.5)
	brew = material("Brew", "8dffb0", emit=2.0)
	part("Pot", lathe([(0, 0.1), (0.2, 0.1), (0.36, 0.25), (0.39, 0.42), (0.33, 0.58), (0.35, 0.6), (0.38, 0.62), (0.31, 0.62), (0.29, 0.58), (0, 0.5)], 32), iron)
	part("Brew", cyl(0.3, 0.3, 0.02, 28), brew, loc=(0, 0, 0.55))
	for i in range(3):
		a = i * 2 * math.pi / 3
		beam("Leg", (math.cos(a) * 0.22, math.sin(a) * 0.22, 0.16), (math.cos(a) * 0.3, math.sin(a) * 0.3, 0), 0.035, iron, 8)
	for i, (x, y) in enumerate(((0.08, 0.05), (-0.1, -0.06), (0.0, -0.12))):
		part("Bubble", sphere(0.035 + 0.01 * i, 10), brew, loc=(x, y, 0.6 + 0.02 * i))
	beam("Ladle", (0.12, 0.1, 0.45), (0.3, 0.25, 0.9), 0.015, c["wood"], 8)
	export("cauldron_deco")


def make_crystal():
	reset()
	c = palette()
	quartz = material("Quartz", "c9a8ff", emit=1.2, roughness=0.2)
	quartz2 = material("QuartzPink", "ffb3d9", emit=1.0, roughness=0.2)
	part("Rock", sphere(0.13, 10), material("Stone", "8f88a6"), loc=(0, 0, 0.02), scale=(1.1, 1, 0.4))
	mm.gem("Gem", 0.06, 0.32, quartz, loc=(0, 0, 0.02))
	mm.gem("Gem", 0.04, 0.2, quartz2, loc=(0.07, 0.02, 0.02), rot=(0, 25, 20))
	mm.gem("Gem", 0.035, 0.18, quartz, loc=(-0.06, -0.03, 0.02), rot=(-15, -25, 0))
	export("crystal")


def make_potion():
	reset()
	potions = potion_colors()
	potion_bottle("Potion", (0, 0, 0), potions[2], 0.24, 0.065)
	part("Label", cyl(0.067, 0.067, 0.05, 16), material("Cream", "fff4e0"), loc=(0, 0, 0.05))
	export("potion")


def make_vase():
	reset()
	c = palette()
	part("Vase", lathe([(0, 0), (0.07, 0), (0.09, 0.08), (0.08, 0.16), (0.04, 0.22), (0.05, 0.25), (0.04, 0.25), (0, 0.2)], 20), c["sky"])
	for i in range(5):
		a = i * 2 * math.pi / 5
		tip = (math.cos(a) * 0.08, math.sin(a) * 0.08, 0.38 + 0.04 * (i % 2))
		beam("Stem", (0, 0, 0.2), tip, 0.006, c["leaf"], 6)
		part("Bloom", sphere(0.035, 10), c["pink"] if i % 2 else c["cream"], loc=tip)
	export("vase")


def make_wall_lamp():
	reset()
	c = palette()
	slab("Plate", (0.14, 0.03, 0.24), c["gold"], (0, -0.015, 0), width=0.01)
	beam("Arm", (0, -0.03, -0.05), (0, -0.2, 0.02), 0.012, c["gold"], 8)
	part("Cup", lathe([(0, 0), (0.04, 0), (0.05, 0.03), (0, 0.03)], 14), c["gold"], loc=(0, -0.2, 0.0))
	part("Bulb", sphere(0.04, 12), c["glow"], loc=(0, -0.2, 0.08))
	part("Shade", lathe([(0.1, 0.0), (0.09, 0.01), (0.05, 0.14), (0.055, 0.15), (0.11, 0.01)], 24), c["cream"], loc=(0, -0.2, 0.06))
	export("wall_lamp")


def make_mirror():
	reset()
	c = palette()
	glass = material("Mirror", "dcefff", roughness=0.05)
	part("Frame", mm.arch(0.04, 0.3, 0.0, 24), c["gold"], loc=(0, -0.02, 0.15), rot=(90, 0, 0), scale=(1, 1, 1))
	slab("FrameBody", (0.6, 0.04, 0.6), c["gold"], (0, -0.02, -0.15), width=0.015)
	slab("Glass", (0.5, 0.01, 0.55), glass, (0, -0.042, -0.12), width=0.004)
	part("GlassTop", cyl(0.25, 0.25, 0.01, 24), glass, loc=(0, -0.037, 0.15), rot=(90, 0, 0), scale=(1, 1, 1))
	export("mirror")


def make_moon_ornament():
	reset()
	c = palette()
	moon = material("MoonGlow", "ffe08a", emit=1.5)
	part("Moon", cyl(0.3, 0.3, 0.06, 40), moon, loc=(0, -0.01, 0), rot=(90, 0, 0))
	part("Bite", cyl(0.26, 0.26, 0.08, 40), c["navy"], loc=(0.13, -0.0, 0.07), rot=(90, 0, 0))
	for i, (x, z, r) in enumerate(((0.18, -0.2, 0.06), (0.24, 0.22, 0.045), (0.06, 0.32, 0.035))):
		part("Star", lathe([(0, 0), (r, 0.0), (0, 0.02)], 5), moon, loc=(x, -0.06, z), rot=(90, 0, 18 * i), smooth=False)
	export("moon_ornament")


def make_signboard():
	reset()
	c = palette()
	iron = material("Iron", "3d3350", roughness=0.5)
	slab("Plate", (0.12, 0.03, 0.2), iron, (0, -0.015, 0.25))
	beam("Rod", (0, -0.02, 0.3), (0, -0.85, 0.3), 0.015, iron, 8)
	part("Curl", torus(0.06, 0.012, 16, 6), iron, loc=(0, -0.08, 0.2), rot=(0, 90, 0))
	for y in (-0.25, -0.75):
		beam("Chain", (0, y, 0.3), (0, y, 0.2), 0.008, iron, 6)
	slab("Board", (0.05, 0.62, 0.42), c["wood"], (0, -0.5, -0.02), width=0.015)
	slab("Inset", (0.06, 0.52, 0.32), c["cream"], (0, -0.5, -0.02), width=0.01)
	for side in (-1, 1):
		potion_bottle("Potion", (side * 0.04, -0.5, -0.12), potion_colors()[2], 0.18, 0.05)
	export("signboard")


def make_flower_box():
	reset()
	c = palette()
	slab("Box", (1.0, 0.26, 0.2), c["wood"], (0, -0.14, -0.05), width=0.02)
	slab("Band", (1.02, 0.27, 0.04), c["dark"], (0, -0.14, 0.04))
	part("Soil", box(0.94, 0.2, 0.02), c["soil"], loc=(0, -0.14, 0.05))
	blooms = [c["pink"], c["cream"], c["lilac"], material("Coral", "ff8a65")]
	for i in range(9):
		x = -0.42 + i * 0.105
		part("Leaf", sphere(0.06, 10), c["leaf"] if i % 2 else c["leaf2"], loc=(x, -0.14 + 0.03 * (i % 2), 0.09), scale=(1.2, 1, 0.7))
		part("Bloom", sphere(0.04, 10), blooms[i % 4], loc=(x + 0.02, -0.16, 0.16 + 0.03 * (i % 3)))
	for i in range(3):
		x = -0.35 + i * 0.35
		for k in range(3):
			part("Vine", sphere(0.03, 8), c["leaf"], loc=(x + 0.02 * k, -0.27, -0.06 - k * 0.07))
	export("flower_box")


def make_chandelier():
	reset()
	c = palette()
	part("Canopy", cyl(0.08, 0.04, 0.04, 16), c["gold"], loc=(0, 0, -0.04))
	part("Chain", cyl(0.012, 0.012, 0.4, 6), c["gold"], loc=(0, 0, -0.44))
	part("Hub", sphere(0.07, 14), c["gold"], loc=(0, 0, -0.5))
	part("Ring", torus(0.38, 0.018, 40, 8), c["gold"], loc=(0, 0, -0.72))
	for i in range(6):
		a = i * math.pi / 3
		x, y = math.cos(a) * 0.38, math.sin(a) * 0.38
		beam("Spoke", (0, 0, -0.52), (x, y, -0.72), 0.012, c["gold"], 6)
		part("Cup", cyl(0.035, 0.045, 0.03, 12), c["gold"], loc=(x, y, -0.72))
		part("Wax", cyl(0.022, 0.022, 0.12, 10), c["cream"], loc=(x, y, -0.69))
		part("Flame", sphere(0.018, 8), c["flame"], loc=(x, y, -0.55), scale=(1, 1, 1.7))
	part("Drop", lathe([(0, 0), (0.04, 0.05), (0, 0.12)], 8), material("Crystal", "e6d9ff", emit=0.6), loc=(0, 0, -0.68), smooth=False)
	export("chandelier")


def make_hanging_star():
	reset()
	c = palette()
	star = material("StarGlow", "ffd36b", emit=0.8)
	part("Hook", torus(0.025, 0.006, 12, 6), c["gold"], loc=(0, 0, -0.025), rot=(90, 0, 0))
	part("Cord", cyl(0.004, 0.004, 0.3, 6), c["cream"], loc=(0, 0, -0.33))
	part("Star", lathe([(0, -0.04), (0.16, 0.0), (0, 0.04)], 5), star, loc=(0, 0, -0.45), rot=(90, 0, 0), smooth=False)
	export("hanging_star")


def make_bench():
	reset()
	c = palette()
	iron = material("Iron", "3d3350", roughness=0.5)
	for x in (-0.7, 0.7):
		slab("Side", (0.06, 0.55, 0.44), iron, (x, 0, 0.22), width=0.02)
		slab("ArmRest", (0.1, 0.5, 0.05), c["wood"], (x, -0.02, 0.62), width=0.015)
		beam("ArmPost", (x, -0.2, 0.44), (x, -0.2, 0.6), 0.02, iron, 8)
		beam("BackPost", (x, 0.25, 0.4), (x, 0.29, 0.85), 0.025, iron, 8)
	for i in range(4):
		slab("SeatSlat", (1.5, 0.11, 0.04), c["wood"], (0, -0.2 + i * 0.13, 0.46), width=0.01)
	for i in range(3):
		slab("BackSlat", (1.5, 0.04, 0.1), c["wood"], (0, 0.27, 0.56 + i * 0.12), width=0.01)
	export("bench")


def make_garden_lamp():
	reset()
	c = palette()
	iron = material("Iron", "3d3350", roughness=0.5)
	part("Base", lathe([(0, 0), (0.15, 0), (0.14, 0.06), (0.06, 0.12), (0, 0.12)], 16), iron)
	part("Post", cyl(0.04, 0.03, 1.8, 10), iron, loc=(0, 0, 0.1))
	part("Collar", torus(0.05, 0.012, 14, 6), c["gold"], loc=(0, 0, 1.75))
	part("Lantern", lathe([(0, 0), (0.1, 0.0), (0.13, 0.18), (0.12, 0.26), (0, 0.26)], 6), material("LanternGlass", "fff0b3", emit=2.5), loc=(0, 0, 1.86), smooth=False)
	part("Cap", lathe([(0, 0), (0.17, 0.0), (0.03, 0.14), (0, 0.16)], 6), iron, loc=(0, 0, 2.11), smooth=False)
	part("Finial", sphere(0.025, 8), c["gold"], loc=(0, 0, 2.28))
	export("garden_lamp")


def make_mailbox():
	reset()
	c = palette()
	slab("Post", (0.08, 0.08, 0.9), c["wood"], (0, 0, 0.45), width=0.01)
	slab("Floor", (0.26, 0.42, 0.04), c["pink"], (0, -0.04, 0.92))
	part("Body", mm.arch(0.26, 0.13, 0.0, 16), c["pink"], loc=(0, -0.04, 0.94), rot=(0, 0, 90), scale=(1.6, 1, 1))
	slab("Front", (0.26, 0.02, 0.24), c["cream"], (0, -0.25, 1.0), width=0.008)
	slab("Flag", (0.02, 0.12, 0.07), material("Coral", "ff8a65"), (0.15, 0.02, 1.1))
	beam("FlagPost", (0.15, 0.08, 0.96), (0.15, 0.08, 1.1), 0.01, c["dark"], 6)
	export("mailbox")


def make_barrel():
	reset()
	c = palette()
	iron = material("Iron", "3d3350", roughness=0.5)
	part("Staves", lathe([(0, 0), (0.24, 0), (0.29, 0.2), (0.3, 0.38), (0.29, 0.56), (0.24, 0.76), (0, 0.76)], 20), c["wood"], smooth=False)
	for z, r in ((0.08, 0.258), (0.68, 0.258), (0.26, 0.297), (0.5, 0.297)):
		part("Hoop", torus(r, 0.014, 24, 6), iron, loc=(0, 0, z))
	part("Lid", cyl(0.23, 0.23, 0.02, 20), c["dark"], loc=(0, 0, 0.75))
	export("barrel")


def make_crate():
	reset()
	c = palette()
	slab("Box", (0.6, 0.6, 0.56), c["wood"], (0, 0, 0.3), width=0.01)
	for sy in (-1, 1):
		for z in (0.08, 0.52):
			slab("Rail", (0.62, 0.03, 0.07), c["dark"], (0, sy * 0.3, z), width=0.008)
		slab("Brace", (0.72, 0.03, 0.06), c["dark"], (0, sy * 0.305, 0.3), rot=(0, 37, 0), width=0.008)
	for i, (x, y, m) in enumerate(((-0.12, -0.1, "pink"), (0.1, 0.05, "leaf2"), (0.0, 0.14, "gold"), (0.14, -0.14, "clay"))):
		part("Fruit", sphere(0.075, 12), c[m], loc=(x, y, 0.6))
	export("crate")


def make_sack():
	reset()
	c = palette()
	burlap = material("Burlap", "d9bf8c")
	part("Sack", lathe([(0, 0), (0.18, 0.0), (0.22, 0.12), (0.2, 0.32), (0.12, 0.42), (0.06, 0.45), (0.1, 0.52), (0, 0.5)], 14), burlap, scale=(1, 0.85, 1))
	part("Tie", torus(0.065, 0.014, 14, 6), c["dark"], loc=(0, 0, 0.45))
	part("Stamp", cyl(0.06, 0.06, 0.01, 5), c["pink"], loc=(0, -0.19, 0.22), rot=(90, 0, 0), smooth=False)
	export("sack")


def make_fence():
	reset()
	c = palette()
	paint = material("FenceCream", "fff4e0")
	for x in (-0.95, 0.95):
		slab("Post", (0.1, 0.1, 1.0), c["wood"], (x, 0, 0.5), width=0.012)
		part("Cap", sphere(0.06, 10), c["wood"], loc=(x, 0, 1.02))
	for z in (0.3, 0.68):
		slab("Rail", (1.9, 0.04, 0.07), c["wood"], (0, 0.04, z), width=0.008)
	for i in range(9):
		x = -0.8 + i * 0.2
		slab("Picket", (0.12, 0.025, 0.74), paint, (x, -0.0, 0.42), width=0.006)
		part("Tip", lathe([(0, 0), (0.06, 0.0), (0, 0.07)], 4), paint, loc=(x, 0, 0.79), rot=(0, 0, 45), scale=(1, 0.2, 1), smooth=False)
	export("fence")


def make_market_cart():
	reset()
	c = palette()
	awning = material("Awning", "ff9cc6")
	slab("Bed", (1.6, 0.9, 0.1), c["wood"], (0, 0, 0.6), width=0.015)
	for sy in (-1, 1):
		slab("Side", (1.6, 0.05, 0.22), c["dark"], (0, sy * 0.45, 0.76), width=0.01)
		part("Wheel", torus(0.34, 0.04, 24, 8), c["dark"], loc=(-0.25, sy * 0.52, 0.36), rot=(90, 0, 0))
		part("Hub", cyl(0.07, 0.07, 0.08, 12), c["gold"], loc=(-0.25, sy * 0.48, 0.36), rot=(90, 0, 0))
		for k in range(6):
			a = k * math.pi / 3
			beam("Spoke", (-0.25, sy * 0.52, 0.36), (-0.25 + math.cos(a) * 0.32, sy * 0.52, 0.36 + math.sin(a) * 0.32), 0.015, c["dark"], 6)
	for x in (-0.75, 0.75):
		for sy in (-1, 1):
			part("Pole", cyl(0.03, 0.03, 1.4, 8), c["dark"], loc=(x, sy * 0.42, 0.6))
	part("Leg", cyl(0.035, 0.035, 0.55, 8), c["dark"], loc=(0.7, 0, 0.05))
	for sy in (-1, 1):
		beam("Handle", (0.8, sy * 0.3, 0.62), (1.35, sy * 0.3, 0.7), 0.025, c["wood"], 8)
	for i in range(6):
		slab("Stripe", (0.3, 1.04, 0.04), awning if i % 2 == 0 else c["cream"], (-0.75 + i * 0.3, 0, 2.02), width=0.008)
	goods = [c["pink"], c["gold"], c["leaf2"], c["clay"], c["lilac"]]
	for i in range(10):
		part("Goods", sphere(0.08, 10), goods[i % 5], loc=(-0.6 + (i % 5) * 0.28, -0.18 + 0.3 * (i // 5), 0.73))
	export("market_cart")


BATCH_1 = (make_table, make_chair, make_stool, make_counter, make_bookshelf, make_bed, make_rug, make_plant,
	make_books, make_bread, make_candle, make_shelf, make_painting, make_clock, make_pendant, make_hanging_plant)
BATCH_2 = (make_sofa, make_armchair, make_coffee_table, make_floor_lamp, make_fireplace, make_wardrobe, make_potion_shelf,
	make_cauldron_deco, make_crystal, make_potion, make_vase, make_wall_lamp, make_mirror, make_moon_ornament,
	make_signboard, make_flower_box, make_chandelier, make_hanging_star, make_bench, make_garden_lamp, make_mailbox,
	make_barrel, make_crate, make_sack, make_fence, make_market_cart)


if __name__ == "__main__":
	only = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
	for make in BATCH_1 + BATCH_2:
		if not only or make.__name__[5:] in only:
			make()
