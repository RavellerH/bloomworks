# Builds the magical production set in assets/machines/*.glb.
# Run: blender -b --python tools/blender/make_machines.py
# Each machine fills one 2 m grid cell, origin at floor centre.
# Output side is Blender +Y (glTF/Godot -Z, i.e. "north" at dir 0).
# Named parts the game animates: cauldron "Brew" + "Bubbles", gatherer "Sprout".
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

OUT = Path(__file__).resolve().parents[2] / "assets" / "machines"
SEG = 32


def material(name, color, emit=0.0, roughness=0.8):
	m = bpy.data.materials.get(name)
	if m:
		return m
	m = bpy.data.materials.new(name)
	m.use_nodes = True
	bsdf = m.node_tree.nodes["Principled BSDF"]
	rgb = tuple(int(color[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
	bsdf.inputs["Base Color"].default_value = (*rgb, 1.0)
	bsdf.inputs["Roughness"].default_value = roughness
	if emit:
		bsdf.inputs["Emission Color"].default_value = (*rgb, 1.0)
		bsdf.inputs["Emission Strength"].default_value = emit
	return m


def part(name, bm, mat, loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1), smooth=True, thickness=0.0):
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	mesh = bpy.data.meshes.new(name)
	bm.to_mesh(mesh)
	bm.free()
	if smooth:
		mesh.shade_smooth()
	else:
		mesh.shade_flat()
	ob = bpy.data.objects.new(name, mesh)
	bpy.context.scene.collection.objects.link(ob)
	ob.data.materials.append(mat)
	ob.location = loc
	ob.rotation_euler = [math.radians(a) for a in rot]
	ob.scale = scale
	if thickness:
		mod = ob.modifiers.new("Solidify", "SOLIDIFY")
		mod.thickness = thickness
		mod.offset = 0.0
	return ob


def lathe(profile, seg=SEG):
	"""Revolves (radius, z) points around Z. r == 0 makes a pole."""
	bm = bmesh.new()
	rings = []
	for r, z in profile:
		if r == 0:
			rings.append([bm.verts.new((0, 0, z))])
			continue
		rings.append([bm.verts.new((r * math.cos(2 * math.pi * k / seg), r * math.sin(2 * math.pi * k / seg), z)) for k in range(seg)])
	for lo, hi in zip(rings, rings[1:]):
		if len(lo) == 1 and len(hi) == 1:
			continue
		if len(lo) == 1:
			for k in range(seg):
				bm.faces.new((lo[0], hi[k], hi[(k + 1) % seg]))
		elif len(hi) == 1:
			for k in range(seg):
				bm.faces.new((lo[k], lo[(k + 1) % seg], hi[0]))
		else:
			for k in range(seg):
				bm.faces.new((lo[k], lo[(k + 1) % seg], hi[(k + 1) % seg], hi[k]))
	return bm


def sphere(r, seg=16):
	angles = [math.pi * (i / 8 - 0.5) for i in range(9)]
	return lathe([(0 if i in (0, 8) else r * math.cos(a), r * math.sin(a)) for i, a in enumerate(angles)], seg)


def cyl(r_bottom, r_top, h, seg=SEG):
	return lathe([(0, 0), (r_bottom, 0), (r_top, h), (0, h)], seg)


def box(sx, sy, sz):
	bm = bmesh.new()
	bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Diagonal((sx, sy, sz, 1.0)))
	return bm


def torus(major, minor, seg=24, tube=10):
	bm = bmesh.new()
	rings = []
	for i in range(seg):
		a = 2 * math.pi * i / seg
		ring = []
		for j in range(tube):
			b = 2 * math.pi * j / tube
			d = major + minor * math.cos(b)
			ring.append(bm.verts.new((d * math.cos(a), d * math.sin(a), minor * math.sin(b))))
		rings.append(ring)
	for i in range(seg):
		lo, hi = rings[i], rings[(i + 1) % seg]
		for j in range(tube):
			bm.faces.new((lo[j], lo[(j + 1) % tube], hi[(j + 1) % tube], hi[j]))
	return bm


def beam(name, start, end, radius, mat, seg=12):
	"""Cylinder between two points; useful for friendly, toy-like mechanisms."""
	start = Vector(start)
	end = Vector(end)
	delta = end - start
	ob = part(name, cyl(radius, radius, delta.length, seg), mat, loc=(start + end) * 0.5)
	ob.rotation_mode = "QUATERNION"
	ob.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(delta.normalized())
	return ob


def gem(name, radius, height, mat, loc=(0, 0, 0), rot=(0, 0, 0)):
	"""A faceted crystal with a broad middle and pointed ends."""
	return part(name, lathe([(0, 0), (radius, height * 0.28), (radius, height * 0.72), (0, height)], 6),
		mat, loc=loc, rot=rot, smooth=False)


def leaf_pair(name, loc, mat, scale=1.0, rot_z=0.0):
	stem = beam(name + "Stem", loc, (loc[0], loc[1], loc[2] + 0.22 * scale), 0.018 * scale, mat, 8)
	left = part(name + "Leaf", sphere(0.11 * scale, 10), mat,
		loc=(loc[0] - 0.07 * scale, loc[1], loc[2] + 0.15 * scale), scale=(1.0, 0.38, 0.26), smooth=False)
	right = part(name + "Leaf", sphere(0.11 * scale, 10), mat,
		loc=(loc[0] + 0.07 * scale, loc[1], loc[2] + 0.21 * scale), scale=(1.0, 0.38, 0.26), smooth=False)
	for ob in (stem, left, right):
		ob.rotation_euler.z += math.radians(rot_z)
	return (stem, left, right)


def arch(width, radius, z0, seg=20, thick_y=None):
	"""Half-cylinder along X: a chest lid or a strap over it."""
	bm = bmesh.new()
	left, right = [], []
	for i in range(seg + 1):
		a = math.pi * i / seg
		y, z = radius * math.cos(a), z0 + radius * math.sin(a)
		left.append(bm.verts.new((-width / 2, y, z)))
		right.append(bm.verts.new((width / 2, y, z)))
	for i in range(seg):
		bm.faces.new((left[i], left[i + 1], right[i + 1], right[i]))
	bm.faces.new(list(reversed(left)))
	bm.faces.new(right)
	bm.faces.new((left[0], right[0], right[-1], left[-1]))
	return bm


def reset():
	bpy.ops.wm.read_factory_settings(use_empty=True)


def export(name, ways="", flat=()):
	"""Soft edges, grain and shade for every part, and the way in and out that all machines share."""
	import craft
	colors = {"cedar": "a56c54", "brass": "e0ad6a", "spark": "fff1ac", "blue": "8bb8d9", "soot": "2c2433", "copper": "c07b5c", "rose": "d58eaa"}
	paint = lambda c: material(c, colors[c], emit=0.42 if c == "spark" else 0.0)
	parts = [ob for ob in bpy.context.scene.objects if ob.type == "MESH"]
	for ob in parts:
		bpy.context.view_layer.objects.active = ob
		for mod in list(ob.modifiers):
			bpy.ops.object.select_all(action="DESELECT")
			ob.select_set(True)
			bpy.ops.object.modifier_apply(modifier=mod.name)
		small = min(d for d in ob.dimensions)
		if small > 0.02 and not ob.name.startswith(flat):
			craft.soften(ob, min(0.014, small * 0.2), 2 if max(ob.dimensions) > 0.6 else 1)
	if "in" in ways:
		craft.way_in(paint)
	if "out" in ways:
		craft.way_out(paint, 0.62)
	bpy.context.view_layer.update()
	craft.finish([ob for ob in bpy.context.scene.objects if ob.type == "MESH"])
	OUT.mkdir(parents=True, exist_ok=True)
	craft.write(OUT / f"{name}.glb")
	print("MADE", name, sum(len(o.data.polygons) for o in bpy.context.scene.objects if o.type == "MESH"))


def make_gatherer():
	reset()
	cream = material("Cream", "fff4e0")
	cap = material("CapGreen", "9fd88a")
	spot = material("CapSpot", "fffaf0")
	root = material("Root", "8a5a3c")
	wood = material("Door", "c98b5a")
	pink = material("Accent", "ff9cc6")
	glow = material("WindowGlow", "ffe9a8", emit=1.5)
	leaf = material("Leaf", "7fcf6a")
	metal = material("ArmMetal", "9a6f72", roughness=0.45)
	soil = material("Soil", "704837")
	smoke = material("Smoke", "eadff0", emit=0.15)

	part("Roots", lathe([(0, 0), (0.78, 0), (0.8, 0.04), (0.66, 0.1), (0, 0.12)]), root)
	part("House", lathe([(0, 0.05), (0.6, 0.05), (0.63, 0.3), (0.56, 0.8), (0.5, 1.12), (0, 1.12)]), cream)
	for k in range(8):      # a timber frame in the plaster
		a = math.pi * (k + 0.5) / 4
		beam("FrameTimber", (0.60 * math.cos(a), 0.60 * math.sin(a), 0.1), (0.505 * math.cos(a), 0.505 * math.sin(a), 1.12), 0.04, root, 8)
	part("FrameRing", torus(0.62, 0.035, 32, 8), root, loc=(0, 0, 0.34))
	for k in range(28):     # gills under the cap
		a = 2 * math.pi * k / 28
		part("Gill", box(0.42, 0.012, 0.07), cream, loc=(0.70 * math.cos(a), 0.70 * math.sin(a), 0.985), rot=(0, 0, math.degrees(a)), smooth=False)
	part("Door", box(0.34, 0.1, 0.52), wood, loc=(0, 0.58, 0.36), smooth=False)
	part("DoorArch", cyl(0.17, 0.17, 0.1, 16), wood, loc=(0, 0.53, 0.62), rot=(-90, 0, 0))
	part("Knob", sphere(0.03, 8), pink, loc=(0.1, 0.64, 0.34))
	for z in (0.22, 0.37, 0.52):
		part("DoorPlank", box(0.3, 0.012, 0.018), root, loc=(0, 0.64, z), smooth=False)
	for side in (-1, 1):
		part("Window", cyl(0.11, 0.11, 0.06, 16), glow, loc=(side * 0.565, 0, 0.72), rot=(0, side * 90, 0))
		part("WindowFrame", torus(0.12, 0.025, 16, 6), pink, loc=(side * 0.59, 0, 0.72), rot=(0, 90, 0))
	dome = [(0, 1.0), (0.85, 1.0), (0.98, 1.06)]
	dome += [(0.98 * math.cos(math.radians(e)), 1.06 + 0.62 * math.sin(math.radians(e))) for e in range(10, 90, 10)]
	dome.append((0, 1.68))
	part("Cap", lathe(dome, 40), cap)
	for a, e in ((20, 30), (110, 45), (200, 25), (290, 40), (60, 65), (240, 62), (160, 70), (330, 20)):
		ar, er = math.radians(a), math.radians(e)
		p = (0.98 * math.cos(er) * math.cos(ar), 0.98 * math.cos(er) * math.sin(ar), 1.06 + 0.62 * math.sin(er))
		part("Spot", sphere(0.1, 12), spot, loc=p, scale=(1, 1, 0.45), rot=(0, 90 - e, a))
	# Crooked chimney and a soft puff make the building read as a working machine.
	part("Chimney", cyl(0.09, 0.075, 0.36, 12), metal, loc=(-0.42, -0.05, 1.45), rot=(0, -12, 0))
	part("ChimneyRim", torus(0.085, 0.022, 12, 6), pink, loc=(-0.49, -0.05, 1.8), rot=(0, -12, 0))
	for i, (x, z, r) in enumerate(((-0.51, 1.91, 0.10), (-0.44, 2.02, 0.13), (-0.31, 2.08, 0.1))):
		part("Smoke", sphere(r, 10), smoke, loc=(x, -0.05, z), smooth=False)
	sprout = [part("SproutStem", cyl(0.03, 0.025, 0.28, 8), leaf, loc=(0, 0, 1.64))]
	sprout.append(part("SproutLeaf", sphere(0.12, 12), leaf, loc=(0.1, 0, 1.92), scale=(1, 0.45, 0.18), rot=(0, -25, 0)))
	sprout.append(part("SproutLeaf", sphere(0.12, 12), leaf, loc=(-0.1, 0, 1.92), scale=(1, 0.45, 0.18), rot=(0, 25, 0)))
	pivot = bpy.data.objects.new("Sprout", None)
	bpy.context.scene.collection.objects.link(pivot)
	for ob in sprout:
		ob.parent = pivot
	# Two articulated gathering arms terminate in planted baskets, as in the study.
	basket = [(0, 0.02), (0.14, 0.02), (0.2, 0.16), (0.18, 0.2), (0.11, 0.06), (0, 0.06)]
	for side in (-1, 1):
		shoulder = (side * 0.55, 0.0, 0.92)
		elbow = (side * 0.86, 0.14, 1.13)
		hand = (side * 0.98, 0.48, 0.66)
		beam("GatherArm", shoulder, elbow, 0.055, wood)
		beam("GatherArm", elbow, hand, 0.052, wood)
		for joint in (shoulder, elbow, hand):
			part("ArmJoint", sphere(0.085, 12), metal, loc=joint, smooth=False)
		part("Basket", lathe(basket, 18), pink, loc=(side * 0.98, 0.48, 0.46))
		part("BasketSoil", cyl(0.12, 0.16, 0.025, 18), soil, loc=(side * 0.98, 0.48, 0.64))
		leaf_pair("BasketPlant", (side * 0.98, 0.48, 0.64), leaf, 0.75, side * 10)
	export("gatherer", "out")


def make_ribbon():
	reset()
	silk = material("Ribbon", "fff0f6", emit=0.25)
	pink = material("Accent", "ff9cc6", emit=0.8)
	wood = material("Posts", "8a5a3c")
	gold = material("PostCaps", "dda84a", roughness=0.35)
	bm = bmesh.new()
	rows = 24
	cols = 4
	grid = []
	for i in range(rows + 1):
		y = -1.0 + 2.0 * i / rows
		z = 0.3 + 0.05 * math.sin((y + 1.0) * math.pi)
		grid.append([bm.verts.new((-0.48 + 0.96 * j / cols, y, z + 0.015 * math.sin(j / cols * math.pi))) for j in range(cols + 1)])
	for lo, hi in zip(grid, grid[1:]):
		for j in range(cols):
			bm.faces.new((lo[j], lo[j + 1], hi[j + 1], hi[j]))
	part("Ribbon", bm, silk, thickness=0.04)
	for side in (-1, 1):
		edge = bmesh.new()
		pts = []
		for i in range(rows + 1):
			y = -1.0 + 2.0 * i / rows
			z = 0.3 + 0.05 * math.sin((y + 1.0) * math.pi)
			pts.append((edge.verts.new((side * 0.5, y, z - 0.03)), edge.verts.new((side * 0.5, y, z + 0.03))))
		for (a0, a1), (b0, b1) in zip(pts, pts[1:]):
			edge.faces.new((a0, b0, b1, a1))
		part("Trim", edge, pink, thickness=0.04)
	for y in (-0.55, 0.0, 0.55):
		z = 0.3 + 0.05 * math.sin((y + 1.0) * math.pi) + 0.04
		for side in (-1, 1):
			part("Chevron", box(0.3, 0.07, 0.03), pink, loc=(side * 0.1, y, z), rot=(0, 0, side * -40), smooth=False)
	for x in (-0.62, 0.62):
		for y in (-0.82, 0.82):
			part("Post", box(0.12, 0.12, 0.42), wood, loc=(x, y, 0.21), smooth=False)
			part("PostCap", box(0.17, 0.17, 0.09), gold, loc=(x, y, 0.45), rot=(0, 0, 45), smooth=False)
	export("ribbon")


def make_cauldron():
	reset()
	iron = material("Iron", "5b4b8a", roughness=0.6)
	rim = material("Rim", "dda84a", roughness=0.4)
	dark = material("Legs", "3a3058")
	brew = material("Brew", "8dffcf", emit=1.2)
	log = material("Log", "8a5a3c")
	ember = material("Ember", "ff9a4d", emit=2.5)
	pink = material("Accent", "ff9cc6")
	brick = material("HearthBrick", "c98169")
	mortar = material("Mortar", "f2c7ae")
	cyan = material("CharmCyan", "8ef4e8", emit=1.5)
	purple = material("CharmPurple", "cda5ff", emit=1.2)

	pot = [(0, 0.2), (0.42, 0.22), (0.68, 0.36), (0.8, 0.6), (0.77, 0.84), (0.68, 0.96),
		(0.62, 0.96), (0.68, 0.8), (0.66, 0.55), (0.5, 0.42), (0, 0.38)]
	part("Pot", lathe(pot, 40), iron)
	part("RimRing", torus(0.7, 0.05, 40, 10), rim, loc=(0, 0, 0.97))
	part("Brew", lathe([(0, 0.88), (0.66, 0.88), (0.66, 0.9), (0, 0.9)], 40), brew)
	bubbles = bpy.data.objects.new("Bubbles", None)
	bpy.context.scene.collection.objects.link(bubbles)
	for x, y, r in ((0.2, 0.1, 0.07), (-0.25, 0.2, 0.05), (0.05, -0.3, 0.06), (-0.1, -0.05, 0.04)):
		part("Bubble", sphere(r, 12), brew, loc=(x, y, 0.92)).parent = bubbles
	# Low octagonal brick hearth replaces spindly legs and gives the chunky concept silhouette.
	for k in range(12):
		a = 2 * math.pi * k / 12
		part("HearthBrick", box(0.33, 0.24, 0.19), brick,
			loc=(0.72 * math.cos(a), 0.72 * math.sin(a), 0.095), rot=(0, 0, math.degrees(a) + 90), smooth=False)
	for k in range(10):
		a = 2 * math.pi * (k + 0.5) / 10
		part("HearthBrick", box(0.33, 0.2, 0.12), mortar if k % 3 == 0 else brick,
			loc=(0.66 * math.cos(a), 0.66 * math.sin(a), 0.25), rot=(0, 0, math.degrees(a) + 90), smooth=False)
	for k in range(16):
		a = 2 * math.pi * k / 16
		part("PotRivet", sphere(0.022, 8), rim, loc=(0.772 * math.cos(a), 0.772 * math.sin(a), 0.84))
	part("PotBand", lathe([(0.75, 0.81), (0.785, 0.81), (0.775, 0.87), (0.75, 0.87)], 40), dark)
	for side in (-1, 1):
		part("Handle", torus(0.13, 0.03, 20, 8), rim, loc=(side * 0.82, 0, 0.78), rot=(90, 0, 0))
	# Gauge, pipes and dangling potion charms sell the magical-production language.
	beam("Pipe", (0.58, -0.05, 0.42), (0.88, -0.05, 0.42), 0.035, rim, 10)
	beam("Pipe", (0.88, -0.05, 0.42), (0.88, -0.05, 0.72), 0.035, rim, 10)
	part("Gauge", cyl(0.11, 0.11, 0.045, 20), mortar, loc=(0.88, -0.05, 0.79), rot=(0, 90, 0))
	part("GaugeFace", cyl(0.085, 0.085, 0.048, 20), dark, loc=(0.91, -0.05, 0.79), rot=(0, 90, 0))
	for x, mat in ((-0.4, purple), (0.0, cyan), (0.4, purple)):
		beam("CharmCord", (x, 0.7, 0.82), (x, 0.76, 0.62), 0.012, rim, 6)
		gem("PotionCharm", 0.055, 0.18, mat, loc=(x, 0.76, 0.48))
	beam("Ladle", (-0.2, -0.1, 0.93), (0.5, -0.38, 1.45), 0.025, dark, 10)
	part("LadleCup", sphere(0.1, 12), dark, loc=(-0.2, -0.1, 0.93), scale=(1, 1, 0.45), smooth=False)
	for k in range(3):
		part("Log", cyl(0.06, 0.06, 0.7, 10), log, loc=(0, 0, 0.07), rot=(0, 90, 60 * k + 15))
	part("Embers", sphere(0.16, 12), ember, loc=(0, 0, 0.08), scale=(1, 1, 0.5))
	export("cauldron", "in out")


def make_chest():
	reset()
	wood = material("Wood", "c98b5a")
	lid = material("Lid", "a96f48")
	band = material("Band", "5a4a6a", roughness=0.5)
	gold = material("Lock", "dda84a", emit=0.4, roughness=0.3)
	purple = material("Velvet", "6d477e")
	potion = material("Potion", "ff9cc6", emit=1.1)
	paper = material("ScrollPaper", "fff0c9")
	for k in range(4):
		part("Body", box(1.5, 1.0, 0.172), wood, loc=(0, 0, 0.15 + 0.18 * (k + 0.5)), smooth=False)
	for k in range(7):
		a = math.pi * (k + 0.5) / 7
		part("Lid", box(1.52, 2 * 0.5 * math.sin(math.pi / 14) - 0.004, 0.06), lid, loc=(0, 0.465 * math.cos(a), 0.785 + 0.465 * math.sin(a)), rot=(math.degrees(a) - 90, 0, 0), smooth=False)
	for side in (-1, 1):
		part("LidEnd", arch(0.05, 0.45, 0.78), lid, loc=(side * 0.742, 0, 0))
	part("Base", box(1.6, 1.08, 0.08), band, loc=(0, 0, 0.1), smooth=False)
	for x in (-0.5, 0.5):
		part("StrapLid", arch(0.12, 0.525, 0.78), band, loc=(x, 0, 0))
		for a in (20, 55, 90, 125, 160):
			part("StrapStud", sphere(0.022, 8), gold, loc=(x, 0.525 * math.cos(math.radians(a)), 0.78 + 0.525 * math.sin(math.radians(a))))
		part("StrapFront", box(0.12, 1.06, 0.72), band, loc=(x, 0, 0.42), smooth=False)
	for x in (-0.68, 0.68):
		for y in (-0.42, 0.42):
			part("Foot", box(0.16, 0.16, 0.1), band, loc=(x, y, 0.03), smooth=False)
	part("Lock", box(0.22, 0.08, 0.26), gold, loc=(0, 0.54, 0.78), smooth=False)
	part("Keyhole", cyl(0.03, 0.03, 0.02, 10), band, loc=(0, 0.585, 0.76), rot=(-90, 0, 0))
	for x in (-0.48, 0.48):
		part("MoonStud", sphere(0.055, 10), gold, loc=(x, 0.535, 0.56), scale=(1, 0.3, 1), smooth=False)
	# Side caddy with a potion and scroll echoes the prop sheet without changing collision size.
	part("SideCaddy", box(0.22, 0.62, 0.18), purple, loc=(0.84, 0.0, 0.26), smooth=False)
	part("PotionBottle", lathe([(0, 0), (0.07, 0), (0.09, 0.14), (0.045, 0.22), (0.04, 0.32), (0, 0.32)], 14), potion,
		loc=(0.84, 0.14, 0.34))
	part("BottleCork", cyl(0.045, 0.045, 0.06, 10), gold, loc=(0.84, 0.14, 0.66))
	part("Scroll", cyl(0.055, 0.055, 0.42, 12), paper,
		loc=(0.84, -0.17, 0.34), rot=(90, 0, 0))
	export("chest")


def make_alchemy_table():
	reset()
	wood = material("TableWood", "9b654f")
	dark = material("TableDark", "5a3d5c")
	gold = material("TableGold", "dda84a", roughness=0.35)
	rune = material("Runes", "ffc8ef", emit=1.6)
	cyan = material("CrystalCyan", "8ef4e8", emit=1.4)
	purple = material("CrystalPurple", "cda5ff", emit=1.4)
	glass = material("GlassPotion", "9fffea", emit=0.6, roughness=0.2)
	for k in range(6):
		part("TableTop", box(1.5, 1.15 / 6 - 0.008, 0.14 + 0.005 * (k % 2)), wood, loc=(0, -0.575 + 1.15 / 6 * (k + 0.5), 0.925), smooth=False)
	for x in (-0.8, 0.8):
		part("TableEnd", box(0.1, 1.17, 0.16), wood, loc=(x, 0, 0.92), smooth=False)
	for y in (-0.42, 0.42):
		part("TableRail", box(1.26, 0.05, 0.14), dark, loc=(0, y, 0.77), smooth=False)
	for x in (-0.69, 0.69):
		part("TableRail", box(0.05, 0.7, 0.14), dark, loc=(x, 0, 0.77), smooth=False)
	part("RuneInlay", cyl(0.34, 0.34, 0.012, 32), rune, loc=(0, 0, 1.01))
	part("RuneRing", torus(0.46, 0.018, 32, 6), gold, loc=(0, 0, 1.025))
	for x in (-0.69, 0.69):
		for y in (-0.42, 0.42):
			part("TableLeg", box(0.18, 0.18, 0.84), wood, loc=(x, y, 0.44), smooth=False)
			part("Foot", box(0.24, 0.24, 0.08), gold, loc=(x, y, 0.04), smooth=False)
	for x, y, mat, h in ((-0.45, 0.05, cyan, 0.32), (0.42, -0.12, purple, 0.42), (0.15, 0.34, cyan, 0.25)):
		gem("TableCrystal", 0.09, h, mat, loc=(x, y, 1.04))
	for x, y in ((-0.62, -0.25), (0.62, 0.25)):
		part("PotionFlask", lathe([(0, 0), (0.08, 0), (0.11, 0.13), (0.04, 0.22), (0.035, 0.36), (0, 0.36)], 16),
			glass, loc=(x, y, 1.02))
		part("FlaskCork", cyl(0.04, 0.04, 0.05, 10), gold, loc=(x, y, 1.38))
	# Drawer bank on the front/right.
	part("DrawerBank", box(0.36, 0.2, 0.62), dark, loc=(0.52, 0.49, 0.57), smooth=False)
	for z in (0.38, 0.58, 0.78):
		part("Drawer", box(0.29, 0.03, 0.15), wood, loc=(0.52, 0.61, z), smooth=False)
		part("DrawerPull", sphere(0.025, 8), gold, loc=(0.52, 0.64, z), smooth=False)
	export("alchemy_table", "in out")


def make_splitter():
	reset()
	wood = material("SplitterPosts", "8a5a3c")
	gold = material("SplitterGold", "dda84a", roughness=0.35)
	silk = material("SplitterRibbon", "c9b0e6")
	pink = material("SplitterPink", "ff9cc6", emit=0.9)
	cyan = material("SplitterCyan", "a9d8e6")
	# Compact X-shaped junction; separate from the gameplay ribbon until splitter logic lands.
	for angle, mat in ((0, cyan), (90, silk)):
		part("RibbonBranch", box(0.76, 1.7, 0.07), mat, loc=(0, 0, 0.34), rot=(0, 0, angle), smooth=False)
	for x in (-0.72, 0.72):
		for y in (-0.72, 0.72):
			part("Post", box(0.12, 0.12, 0.4), wood, loc=(x, y, 0.2), smooth=False)
			part("PostCap", box(0.17, 0.17, 0.08), gold, loc=(x, y, 0.44), rot=(0, 0, 45), smooth=False)
	part("JunctionGear", cyl(0.3, 0.3, 0.11, 12), gold, loc=(0, 0, 0.34))
	part("JunctionRune", torus(0.19, 0.035, 12, 6), pink, loc=(0, 0, 0.46))
	export("ribbon_splitter")


if __name__ == "__main__":
	sys.dont_write_bytecode = True
	sys.path.insert(0, str(Path(__file__).resolve().parent))
	make_gatherer()
	make_ribbon()
	make_cauldron()
	make_chest()
	make_alchemy_table()
	make_splitter()
