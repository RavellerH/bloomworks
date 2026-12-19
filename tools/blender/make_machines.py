# Builds assets/machines/{gatherer,ribbon,cauldron,chest}.glb.
# Run: blender -b --python tools/blender/make_machines.py
# Each machine fills one 2 m grid cell, origin at floor centre.
# Output side is Blender +Y (glTF/Godot -Z, i.e. "north" at dir 0).
# Named parts the game animates: cauldron "Brew" + "Bubbles", gatherer "Sprout".
import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix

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


def export(name):
	OUT.mkdir(parents=True, exist_ok=True)
	path = OUT / f"{name}.glb"
	bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", export_apply=True, export_yup=True)
	print("WROTE", path)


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

	part("Roots", lathe([(0, 0), (0.78, 0), (0.8, 0.04), (0.66, 0.1), (0, 0.12)]), root)
	part("House", lathe([(0, 0.05), (0.6, 0.05), (0.63, 0.3), (0.56, 0.8), (0.5, 1.12), (0, 1.12)]), cream)
	part("Door", box(0.34, 0.1, 0.52), wood, loc=(0, 0.58, 0.36), smooth=False)
	part("DoorArch", cyl(0.17, 0.17, 0.1, 16), wood, loc=(0, 0.53, 0.62), rot=(-90, 0, 0))
	part("Knob", sphere(0.03, 8), pink, loc=(0.1, 0.64, 0.34))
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
	sprout = [part("SproutStem", cyl(0.03, 0.025, 0.28, 8), leaf, loc=(0, 0, 1.64))]
	sprout.append(part("SproutLeaf", sphere(0.12, 12), leaf, loc=(0.1, 0, 1.92), scale=(1, 0.45, 0.18), rot=(0, -25, 0)))
	sprout.append(part("SproutLeaf", sphere(0.12, 12), leaf, loc=(-0.1, 0, 1.92), scale=(1, 0.45, 0.18), rot=(0, 25, 0)))
	pivot = bpy.data.objects.new("Sprout", None)
	bpy.context.scene.collection.objects.link(pivot)
	for ob in sprout:
		ob.parent = pivot
	basket = [(0, 0.02), (0.15, 0.02), (0.22, 0.16), (0.2, 0.17), (0.13, 0.05), (0, 0.05)]
	part("Basket", lathe(basket, 20), pink, loc=(0, 0.78, 0))
	export("gatherer")


def make_ribbon():
	reset()
	silk = material("Ribbon", "fff0f6", emit=0.25)
	pink = material("Accent", "ff9cc6", emit=0.8)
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
	export("ribbon")


def make_cauldron():
	reset()
	iron = material("Iron", "5b4b8a", roughness=0.6)
	rim = material("Rim", "ffd56b", roughness=0.4)
	dark = material("Legs", "3a3058")
	brew = material("Brew", "8dffcf", emit=1.2)
	log = material("Log", "8a5a3c")
	ember = material("Ember", "ff9a4d", emit=2.5)
	pink = material("Accent", "ff9cc6")

	pot = [(0, 0.2), (0.42, 0.22), (0.68, 0.36), (0.8, 0.6), (0.77, 0.84), (0.68, 0.96),
		(0.62, 0.96), (0.68, 0.8), (0.66, 0.55), (0.5, 0.42), (0, 0.38)]
	part("Pot", lathe(pot, 40), iron)
	part("RimRing", torus(0.7, 0.05, 40, 10), rim, loc=(0, 0, 0.97))
	part("Brew", lathe([(0, 0.88), (0.66, 0.88), (0.66, 0.9), (0, 0.9)], 40), brew)
	bubbles = bpy.data.objects.new("Bubbles", None)
	bpy.context.scene.collection.objects.link(bubbles)
	for x, y, r in ((0.2, 0.1, 0.07), (-0.25, 0.2, 0.05), (0.05, -0.3, 0.06), (-0.1, -0.05, 0.04)):
		part("Bubble", sphere(r, 12), brew, loc=(x, y, 0.92)).parent = bubbles
	for k in range(3):
		a = math.radians(90 + 120 * k)
		part("Leg", cyl(0.06, 0.1, 0.3, 12), dark, loc=(0.48 * math.cos(a), 0.48 * math.sin(a), 0))
	for side in (-1, 1):
		part("Handle", torus(0.13, 0.03, 20, 8), rim, loc=(side * 0.82, 0, 0.78), rot=(90, 0, 0))
	part("Spout", cyl(0.1, 0.07, 0.3, 16), pink, loc=(0, 0.72, 0.68), rot=(-90, 0, 0))
	for k in range(3):
		part("Log", cyl(0.06, 0.06, 0.7, 10), log, loc=(0, 0, 0.07), rot=(0, 90, 60 * k + 15))
	part("Embers", sphere(0.16, 12), ember, loc=(0, 0, 0.08), scale=(1, 1, 0.5))
	export("cauldron")


def make_chest():
	reset()
	wood = material("Wood", "c98b5a")
	lid = material("Lid", "a96f48")
	band = material("Band", "5a4a6a", roughness=0.5)
	gold = material("Lock", "ffd56b", emit=0.4, roughness=0.3)
	part("Body", box(1.5, 1.0, 0.72), wood, loc=(0, 0, 0.42), smooth=False)
	part("Lid", arch(1.52, 0.5, 0.78), lid)
	part("Base", box(1.6, 1.08, 0.08), band, loc=(0, 0, 0.1), smooth=False)
	for x in (-0.5, 0.5):
		part("StrapLid", arch(0.12, 0.53, 0.78), band, loc=(x, 0, 0))
		part("StrapFront", box(0.12, 1.06, 0.72), band, loc=(x, 0, 0.42), smooth=False)
	for x in (-0.68, 0.68):
		for y in (-0.42, 0.42):
			part("Foot", box(0.16, 0.16, 0.1), band, loc=(x, y, 0.03), smooth=False)
	part("Lock", box(0.22, 0.08, 0.26), gold, loc=(0, 0.54, 0.78), smooth=False)
	part("Keyhole", cyl(0.03, 0.03, 0.02, 10), band, loc=(0, 0.585, 0.76), rot=(-90, 0, 0))
	export("chest")


if __name__ == "__main__":
	make_gatherer()
	make_ribbon()
	make_cauldron()
	make_chest()
