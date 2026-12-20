# Blender: blender -b --python tools/blender/make_mine_kit.py -- --preview
# Omit --preview to export only. Blender +Y is Godot -Z; +Y points into the mine.
import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "world" / "mine"


def material(name, hex_color, emission=0.0, roughness=0.82):
	old = bpy.data.materials.get(name)
	if old:
		return old
	mat = bpy.data.materials.new(name)
	mat.use_nodes = True
	bsdf = mat.node_tree.nodes.get("Principled BSDF")
	def linear(value):
		return value / 12.92 if value < 0.04045 else ((value + 0.055) / 1.055) ** 2.4
	rgb = tuple(linear(int(hex_color[i:i + 2], 16) / 255) for i in (0, 2, 4))
	bsdf.inputs["Base Color"].default_value = (*rgb, 1)
	bsdf.inputs["Roughness"].default_value = roughness
	bsdf.inputs["Emission Color"].default_value = (*rgb, 1)
	bsdf.inputs["Emission Strength"].default_value = emission
	return mat


def mesh(name, vertices, faces, materials, indices=None):
	data = bpy.data.meshes.new(name)
	data.from_pydata(vertices, [], faces)
	data.update()
	obj = bpy.data.objects.new(name, data)
	bpy.context.collection.objects.link(obj)
	for mat in materials:
		data.materials.append(mat)
	if indices:
		for face, index in zip(data.polygons, indices):
			face.material_index = index
	return obj


def box(name, location, size, mat, bevel=0.03):
	bpy.ops.mesh.primitive_cube_add(size=1, location=location)
	obj = bpy.context.object
	obj.name = name
	obj.dimensions = size
	bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
	obj.data.materials.append(mat)
	if bevel:
		modifier = obj.modifiers.new("Soft edges", "BEVEL")
		modifier.width = bevel
		modifier.segments = 1
		bpy.ops.object.modifier_apply(modifier=modifier.name)
	return obj


def timber(start, end, width):
	start, end = Vector(start), Vector(end)
	axis = end - start
	obj = box("Timber brace", (start + end) / 2, (width, width, axis.length), material("Cedar", "91634e"))
	obj.rotation_euler = axis.to_track_quat("Z", "Y").to_euler()


def stone(location, scale, color, angle=0):
	bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=1, location=location)
	obj = bpy.context.object
	obj.name = "Rock"
	obj.scale = scale
	obj.rotation_euler.z = angle
	obj.data.materials.append(color)


def crystal(location, radius, height, lean):
	mats = [material("Rose quartz", "ef8fb8", 0.11), material("Quartz light", "ffd0db", 0.19),
		material("Quartz violet", "bc629d", 0.05), material("Quartz tip", "ffdde6", 0.24)]
	verts = []
	for z, width in ((0, 0.65), (height * 0.23, 1.0), (height * 0.77, 0.87)):
		for side in range(6):
			a = side * math.tau / 6
			verts.append((width * radius * math.cos(a), width * radius * math.sin(a), z))
	verts.append((radius * 0.18, 0, height))
	faces = [tuple(reversed(range(6)))]
	indices = [2]
	for ring in range(2):
		for i in range(6):
			a, b = ring * 6 + i, ring * 6 + (i + 1) % 6
			faces.append((a, b, b + 6, a + 6))
			indices.append((0, 1, 0, 2, 2, 0)[i])
	for i in range(6):
		faces.append((12 + i, 12 + (i + 1) % 6, 18))
		indices.append(3 if i < 3 else 1)
	obj = mesh("Faceted sugar crystal", verts, faces, mats, indices)
	obj.location = location
	obj.rotation_euler = lean


def cluster():
	stone((0, 0, 0.17), (0.74, 0.57, 0.31), material("Mauve slate", "70566d"))
	stone((0.39, -0.23, 0.12), (0.32, 0.28, 0.2), material("Slate edge", "9a7889"), 1.0)
	for x, y, radius, height, rx, ry in (
		(0, 0.12, 0.25, 1.44, -0.15, -0.14), (-0.31, 0.02, 0.18, 0.96, 0.09, -0.45),
		(0.26, 0.04, 0.18, 1.08, -0.19, 0.4), (0.29, -0.21, 0.13, 0.62, 0.39, 0.48),
		(-0.19, -0.24, 0.13, 0.55, 0.48, -0.24), (0.1, -0.31, 0.1, 0.42, 0.55, 0.12),
	):
		crystal((x, y, 0.23), radius, height, (rx, ry, x * 4))


def lantern():
	brass = material("Antique brass", "936042", roughness=0.5)
	glass = material("Honey glass", "ffcc7d", 0.8)
	box("Lantern foot", (0, 0, 0.045), (0.35, 0.35, 0.09), brass)
	box("Lantern glass", (0, 0, 0.26), (0.25, 0.25, 0.36), glass)
	for x in (-0.13, 0.13):
		for y in (-0.13, 0.13):
			box("Lantern corner", (x, y, 0.25), (0.035, 0.035, 0.38), brass, 0.006)
	box("Lantern cap", (0, 0, 0.46), (0.37, 0.37, 0.09), brass)
	bpy.ops.mesh.primitive_torus_add(major_segments=12, minor_segments=6, major_radius=0.072,
		minor_radius=0.017, location=(0, 0, 0.56), rotation=(math.pi / 2, 0, 0))
	bpy.context.object.data.materials.append(brass)


def entrance():
	rng = random.Random(490)
	slate = [material(name, color) for name, color in (
		("Mauve slate", "70566d"), ("Slate edge", "9a7889"), ("Plum shadow", "493b54"),
		("Weathered slate", "82677e"), ("Peach seam", "ad8393"))]
	# A true opening survives the export. The rear ring can meet a cliff or a future tunnel.
	sections = 14
	verts = []
	for y, outer in ((-0.22, False), (-0.38, True), (1.1, True), (2.5, True), (2.5, False), (0.9, False)):
		for i in range(sections + 1):
			a = i * math.pi / sections
			spread = rng.uniform(0.84, 1.13) if outer else rng.uniform(0.94, 1.05)
			x = math.cos(a) * (3.35 if outer else 1.57) * spread
			z = math.sin(a) * (4.15 if outer else 3.06) * spread
			verts.append((x, y + rng.uniform(-0.19, 0.19), z))
	faces, indices = [], []
	n = sections + 1
	for ring in range(6):
		for i in range(sections):
			a, b = ring * n + i, ((ring + 1) % 6) * n + i
			faces.extend(((a, b, a + 1), (a + 1, b, b + 1)))
			choices = (0, 1, 3, 3, 4) if ring < 3 else (0, 2, 2, 3)
			indices.extend(rng.choices(choices, k=2))
	mesh("Faceted rock arch", verts, faces, slate, indices)
	for side in (-1, 1):
		for x, y, z, size in ((2.76, -0.65, 0.52, (0.94, 0.85, 0.88)), (2.84, 0.12, 1.48, (0.67, 0.88, 1.04)), (3.04, 1.05, 0.77, (0.75, 1.04, 0.99))):
			stone((side * x, y, z), size, rng.choice(slate[:4]), rng.random() * math.tau)
		timber((side * 1.47, -0.52, 0.0), (side * 1.36, -0.52, 2.61), 0.25)
		timber((side * 1.37, -0.54, 1.98), (side * 0.88, -0.54, 2.61), 0.16)
		stone((side * 2.38, -1.49, 0.11), (0.62, 0.4, 0.2), slate[0], 0.4)
		crystal((side * 2.38, -1.51, 0.15), 0.22, 1.32, (0.19, 0.17 * side, 0))
		crystal((side * 2.10, -1.53, 0.15), 0.15, 0.83, (0.3, -0.22 * side, 0.4))
		crystal((side * 2.64, -1.54, 0.15), 0.15, 0.76, (0.29, 0.48 * side, 0.8))
	timber((-1.63, -0.52, 2.64), (1.63, -0.52, 2.64), 0.3)
	for x in (-1.37, 1.37):
		box("Brace plate", (x, -0.675, 2.64), (0.22, 0.06, 0.23), material("Antique brass", "936042"))
		for z in (2.58, 2.7):
			box("Brace stud", (x, -0.72, z), (0.065, 0.065, 0.065), material("Polished brass", "e1ae70"), 0.014)
	# A glowing mineral crest doubles as a wordless wayfinding sign.
	box("Crest plaque", (0, -0.71, 2.67), (0.64, 0.1, 0.42), material("Dark cedar", "513847"), 0.06)
	crystal((0, -0.79, 2.49), 0.12, 0.37, (0.04, 0.04, 0.4))


def rail():
	cedar = material("Cedar", "91634e")
	steel = material("Lavender steel", "66627f", roughness=0.47)
	for y in (-0.8, -0.4, 0, 0.4, 0.8):
		box("Sleeper", (0, y, 0.045), (1.12, 0.15, 0.09), cedar)
	for x in (-0.37, 0.37):
		box("Rail", (x, 0, 0.12), (0.07, 2.0, 0.08), steel, 0.01)


def cart():
	wood = material("Cedar", "91634e")
	steel = material("Lavender steel", "66627f", roughness=0.47)
	brass = material("Polished brass", "e1ae70", roughness=0.5)
	box("Underframe", (0, 0, 0.29), (0.81, 1.06, 0.13), steel)
	box("Cart floor", (0, 0, 0.39), (0.76, 0.99, 0.13), wood)
	for side in (-1, 1):
		for i in range(3):
			z = 0.47 + 0.105 * i
			box("Side board", (side * (0.37 + 0.026 * i), 0, z), (0.085, 1.05 + 0.045 * i, 0.105), wood, 0.009)
			box("End board", (0, side * (0.49 + 0.026 * i), z), (0.78 + 0.06 * i, 0.085, 0.105), wood, 0.009)
		for y in (-0.35, 0.35):
			brace = box("Cart strap", (side * 0.44, y, 0.56), (0.055, 0.085, 0.36), brass)
			brace.rotation_euler.y = side * 0.23
			bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.17, depth=0.10,
				location=(side * 0.37, y, 0.17), rotation=(0, math.pi / 2, 0))
			bpy.context.object.data.materials.append(steel)
			bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.068, depth=0.035,
				location=(side * 0.43, y, 0.17), rotation=(0, math.pi / 2, 0))
			bpy.context.object.data.materials.append(brass)
	box("Pull lug", (0, -0.63, 0.29), (0.20, 0.18, 0.10), steel)


def export(name, build):
	bpy.ops.wm.read_factory_settings(use_empty=True)
	build()
	objects = list(bpy.context.scene.objects)
	bpy.ops.object.select_all(action="SELECT")
	bpy.context.view_layer.objects.active = objects[0]
	bpy.ops.object.join()
	obj = bpy.context.object
	obj.name = name
	bpy.context.scene.cursor.location = (0, 0, 0)
	bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
	# Apply rotation and scale after joining so the imported root is placement-ready.
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	bpy.ops.export_scene.gltf(filepath=str(OUT / (name + ".glb")), export_format="GLB")


def preview():
	bpy.ops.wm.read_factory_settings(use_empty=True)
	scene = bpy.context.scene
	for name, offset, yaw in (
		("mooncrystal_entrance", (0, 1.0, 0), 0), ("mine_rail_2m", (0, -0.65, 0), 0),
		("mine_rail_2m", (0, -2.65, 0), 0), ("mine_cart", (0, -1.73, 0.16), 0),
		("sugar_crystal_cluster", (-2.55, -2.55, 0), 0.2), ("sugar_crystal_cluster", (2.3, -2.33, 0), -0.7),
		("mine_lantern", (1.42, -1.26, 0), 0), ("mine_lantern", (-1.42, -1.26, 0), 0),
	):
		bpy.ops.import_scene.gltf(filepath=str(OUT / (name + ".glb")))
		for obj in bpy.context.selected_objects:
			if obj.parent is None:
				obj.location += Vector(offset)
				obj.rotation_euler.z += yaw
	box("Preview ground", (0, 0, -0.14), (200, 200, 0.2), material("Lavender ground", "78718b"), 0)
	scene.world = bpy.data.worlds.new("Mine studio")
	scene.world.color = (0.24, 0.20, 0.28)
	for pos, power, color in (((-4, -5, 8), 1600, (1, 0.78, 0.72)), ((4, 1, 7), 1300, (0.75, 0.72, 1))):
		bpy.ops.object.light_add(type="AREA", location=pos)
		light = bpy.context.object
		light.rotation_euler = (-light.location).to_track_quat("-Z", "Y").to_euler()
		light.data.energy = power
		light.data.color = color
		light.data.size = 5
	bpy.ops.object.camera_add(location=(6, -11, 7.3))
	camera = bpy.context.object
	camera.rotation_euler = (Vector((0, 0, 1.55)) - camera.location).to_track_quat("-Z", "Y").to_euler()
	camera.data.type = "ORTHO"
	camera.data.ortho_scale = 11
	scene.camera = camera
	scene.render.engine = "BLENDER_EEVEE_NEXT"
	scene.render.resolution_x = 1200
	scene.render.resolution_y = 900
	scene.render.resolution_percentage = 100
	scene.render.filepath = str(ROOT / "docs" / "img" / "mooncrystal_mine_preview.png")
	bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
	OUT.mkdir(parents=True, exist_ok=True)
	for asset_name, builder in (("mooncrystal_entrance", entrance), ("sugar_crystal_cluster", cluster),
		("mine_lantern", lantern), ("mine_rail_2m", rail), ("mine_cart", cart)):
		export(asset_name, builder)
	if "--preview" in sys.argv:
		preview()
