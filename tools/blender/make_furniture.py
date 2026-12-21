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
	bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", export_apply=True, export_yup=True)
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


if __name__ == "__main__":
	for make in (make_table, make_chair, make_stool, make_counter, make_bookshelf, make_bed, make_rug, make_plant,
			make_books, make_bread, make_candle, make_shelf, make_painting, make_clock, make_pendant, make_hanging_plant):
		make()
