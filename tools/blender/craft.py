# What the machines are made with: parts with soft edges that lie the way real boards, stones and
# staves do, the way in and the way out that every machine has, and the finish: where each part's
# grain runs (UV, in metres) and, in the vertex colours, how deep in shade a spot lies (red), what
# it's made of (green) and how worn its edge is (blue). scripts/core/craft.gdshader draws from that.
# Blender +Y is Godot -Z: the way out.
import math
import random

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

MATTE, WOOD, METAL, STONE, CLOTH, GLAZE, LEAF, GLOW, GLASS = range(9)
KINDS = {
	"cedar": WOOD, "oak": WOOD, "ink": WOOD, "brass": METAL, "copper": METAL, "iron": METAL,
	"slate": STONE, "flag": STONE, "brick": STONE, "cream": MATTE, "rose": CLOTH, "violet": WOOD, "velvet": CLOTH,
	"mint": GLAZE, "blue": GLAZE, "glaze": GLAZE, "moss": LEAF, "fire": GLOW, "water": GLOW, "magic": GLOW,
	"pink": GLOW, "spark": GLOW, "straw": CLOTH, "yarn": CLOTH, "soot": STONE,
	# make_machines.py
	"Cream": MATTE, "CapGreen": GLAZE, "CapSpot": GLAZE, "Root": WOOD, "Door": WOOD, "Accent": GLAZE, "WindowGlow": GLOW,
	"Leaf": LEAF, "ArmMetal": METAL, "Soil": STONE, "Smoke": CLOTH, "Iron": METAL, "Rim": METAL, "Legs": METAL, "Brew": GLOW,
	"Log": WOOD, "Ember": GLOW, "HearthBrick": STONE, "Mortar": STONE, "CharmCyan": GLOW, "CharmPurple": GLOW,
	"Wood": WOOD, "Lid": WOOD, "Band": METAL, "Lock": METAL, "Velvet": CLOTH, "Potion": GLOW, "ScrollPaper": CLOTH,
	"TableWood": WOOD, "TableDark": WOOD, "TableGold": METAL, "Runes": GLOW, "CrystalCyan": GLOW, "CrystalPurple": GLOW,
	"GlassPotion": GLOW, "SplitterPosts": WOOD, "SplitterGold": METAL, "SplitterRibbon": CLOTH, "SplitterPink": GLOW,
	"SplitterCyan": CLOTH, "Posts": WOOD, "PostCaps": METAL, "Ribbon": CLOTH, "MagicThread": GLOW,
}


def soften(ob, width=0.012, segments=2):
	"""Rounds a part's hard edges a little, and shades it smooth but for what is still sharp."""
	if width:
		mod = ob.modifiers.new("Soft", "BEVEL")
		mod.width = width
		mod.segments = segments
		mod.limit_method = "ANGLE"
		mod.angle_limit = math.radians(38)
		bpy.context.view_layer.objects.active = ob
		bpy.ops.object.select_all(action="DESELECT")
		ob.select_set(True)
		bpy.ops.object.modifier_apply(modifier=mod.name)
	ob.data.shade_smooth()
	ob.data.set_sharp_from_angle(angle=math.radians(50))
	return ob


def grain(ob):
	"""UVs in metres, along the part for wood: each face laid flat, its length along V."""
	me = ob.data
	if not me.polygons:
		return
	uv = me.uv_layers.get("UVMap") or me.uv_layers.new(name="UVMap")
	size = [max(v.co[i] for v in me.vertices) - min(v.co[i] for v in me.vertices) for i in range(3)]
	size = [s * abs(k) for s, k in zip(size, ob.scale)]
	along = max(range(3), key=lambda i: size[i])
	shift = Vector((random.random() * 3, random.random() * 3))
	for face in me.polygons:
		n = face.normal
		across = max(range(3), key=lambda i: abs(n[i]))
		if across == along:
			u, v = [i for i in range(3) if i != across]
		else:
			v = along
			u = 3 - across - along
		for i in face.loop_indices:
			co = me.vertices[me.loops[i].vertex_index].co
			uv.data[i].uv = (co[u] * ob.scale[u] + shift.x, co[v] * ob.scale[v] + shift.y)


def _around(n, count=28):
	t = n.orthogonal().normalized()
	b = n.cross(t)
	for i in range(count):
		z = math.sqrt((i + 0.5) / count)
		r = math.sqrt(1 - z * z)
		a = i * 2.399963
		yield (t * math.cos(a) + b * math.sin(a)) * r + n * z


def shade(objects):
	"""Bakes shade, kind and wear into the vertex colours of everything there is."""
	verts, faces = [], []
	for ob in objects:
		base = len(verts)
		verts += [ob.matrix_world @ v.co for v in ob.data.vertices]
		faces += [[base + i for i in p.vertices] for p in ob.data.polygons]
	base = len(verts)
	verts += [Vector((x, y, 0)) for x, y in ((-3, -3), (3, -3), (3, 3), (-3, 3))]
	faces.append([base, base + 1, base + 2, base + 3])
	tree = BVHTree.FromPolygons(verts, faces)
	for ob in objects:
		me = ob.data
		turn = ob.matrix_world.to_3x3().inverted().transposed()
		bend = [0.0] * len(me.vertices)
		count = [0] * len(me.vertices)
		for e in me.edges:
			a, b = (me.vertices[i] for i in e.vertices)
			way = b.co - a.co
			if way.length > 1e-6:
				way.normalize()
				bend[a.index] += -way.dot(a.normal)
				bend[b.index] += way.dot(b.normal)
				count[a.index] += 1
				count[b.index] += 1
		old = me.color_attributes.get("Craft")
		if old:
			me.color_attributes.remove(old)
		layer = me.color_attributes.new("Craft", "FLOAT_COLOR", "CORNER")
		me.color_attributes.active_color = layer
		me.color_attributes.render_color_index = me.color_attributes.active_color_index
		seen = {}
		for face in me.polygons:
			name = ob.material_slots[face.material_index].material.name.split(".")[0]
			kind = KINDS[name]
			for i in face.loop_indices:
				v = me.loops[i].vertex_index
				n = (turn @ me.corner_normals[i].vector).normalized()
				key = (v, round(n.x, 1), round(n.y, 1), round(n.z, 1))
				if key not in seen:
					at = ob.matrix_world @ me.vertices[v].co + n * 0.006
					dark = 0.0
					for way in _around(n):
						hit = tree.ray_cast(at, way, 0.55)
						if hit[0]:
							dark += 1.0 - hit[3] / 0.55
					seen[key] = 1.0 - dark / 28.0
				wear = 0.5 + 0.5 * max(-1.0, min(1.0, bend[v] / max(count[v], 1) * 1.6))
				layer.data[i].color = (1.0 if ob.name.startswith(("Spot", "Cap spot", "LidEnd")) else seen[key], kind / 15.0, wear, 1.0)


def finish(objects):
	random.seed(7)
	for ob in objects:
		grain(ob)
	bpy.context.view_layer.update()
	shade(objects)


def write(path):
	bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", export_apply=True, export_yup=True,
		export_vertex_color="ACTIVE", export_all_vertex_colors=False)


# ---- The way in and the way out, the same on every machine ----

def _shell(name, rings, mat, thick):
	"""Square rings [(y, half width, bottom, top)] joined into an open horn with walls."""
	bm = bmesh.new()
	def loop(r, d):
		y, w, lo, hi = r
		return [bm.verts.new(p) for p in ((-w + d, y, lo + d), (w - d, y, lo + d), (w - d, y, hi - d), (-w + d, y, hi - d))]
	outer = [loop(r, 0) for r in rings]
	inner = [loop(r, thick) for r in rings]
	for side in (outer, inner):
		for a, b in zip(side, side[1:]):
			for k in range(4):
				bm.faces.new((a[k], a[(k + 1) % 4], b[(k + 1) % 4], b[k]))
	for end in (0, -1):
		for k in range(4):
			bm.faces.new((outer[end][k], outer[end][(k + 1) % 4], inner[end][(k + 1) % 4], inner[end][k]))
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	return _object(name, bm, mat)


def _object(name, bm, mat):
	me = bpy.data.meshes.new(name)
	bm.to_mesh(me)
	bm.free()
	ob = bpy.data.objects.new(name, me)
	bpy.context.scene.collection.objects.link(ob)
	me.materials.append(mat)
	return ob


def slab(name, pos, size, mat, soft=0.012, rot=(0, 0, 0)):
	bm = bmesh.new()
	bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Diagonal((*size, 1.0)))
	ob = _object(name, bm, mat)
	ob.location = pos
	ob.rotation_euler = rot
	return soften(ob, soft, 2 if min(size) > 0.13 and max(size) > 0.6 else 1)


def pipe(name, points, r, mat, seg=14):
	"""A bent pipe through some points."""
	points = [Vector(p) for p in points]
	bm = bmesh.new()
	rings = []
	up = Vector((0.13, 0.31, 0.94)).normalized()
	for i, p in enumerate(points):
		way = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
		s = way.cross(up).normalized()
		t = way.cross(s)
		rings.append([bm.verts.new(p + (s * math.cos(a) + t * math.sin(a)) * r) for a in (math.tau * k / seg for k in range(seg))])
	for a, b in zip(rings, rings[1:]):
		for k in range(seg):
			bm.faces.new((a[k], a[(k + 1) % seg], b[(k + 1) % seg], b[k]))
	bm.faces.new(rings[0])
	bm.faces.new(rings[-1])
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	return soften(_object(name, bm, mat), 0)


def way_in(paint, body=-0.55):
	"""A wide wooden horn at the back, its mouth open to the ribbon that feeds the machine."""
	horn = _shell("Horn", [(-0.99, 0.40, 0.30, 0.86), (-0.90, 0.385, 0.32, 0.84), (body, 0.22, 0.42, 0.72)], paint("cedar"), 0.035)
	soften(horn, 0.008)
	rim = _shell("Horn rim", [(-1.0, 0.43, 0.27, 0.89), (-0.945, 0.43, 0.27, 0.89)], paint("blue"), 0.06)
	soften(rim, 0.012)
	slab("Horn throat", (0, body - 0.05, 0.57), (0.42, 0.02, 0.28), paint("soot"), 0)
	for x in (-0.3, 0.3):
		slab("Horn leg", (x, -0.86, 0.15), (0.07, 0.07, 0.31), paint("cedar"), 0.01)


def way_out(paint, body=0.55):
	"""A brass slide at the front that lets things down on to the next ribbon, with the way worked in it."""
	length = 1.03 - body
	tilt = math.atan2(0.15, length)
	mid = (body + 1.03) / 2
	bm = bmesh.new()
	for y, w, z in ((body, 0.21, 0.60), (1.03, 0.31, 0.45)):
		for x, up in ((-w, 0.13), (-w, 0), (w, 0), (w, 0.13)):
			bm.verts.new((x, y, z + up))
	bm.verts.ensure_lookup_table()
	v = bm.verts
	for k in range(3):
		bm.faces.new((v[k], v[k + 1], v[k + 5], v[k + 4]))
	solid = bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.028)
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	soften(_object("Slide", bm, paint("brass")), 0.007)
	for i in range(3):
		y = body + length * (0.3 + 0.25 * i)
		z = 0.60 - 0.15 * (y - body) / length + 0.022
		for side in (-1, 1):
			slab("Slide chevron", (side * 0.055, y, z), (0.15, 0.034, 0.012), paint("spark"), 0, (-tilt, 0, -side * 0.75))
	slab("Slide bracket", (0, mid + 0.02, 0.24), (0.10, 0.10, 0.46), paint("cedar"), 0.012)
	slab("Slide foot", (0, mid + 0.02, 0.03), (0.24, 0.2, 0.06), paint("brass"), 0.012)
	slab("Slide mouth", (0, body - 0.03, 0.70), (0.50, 0.09, 0.26), paint("cedar"), 0.014)
	slab("Slide mouth dark", (0, body + 0.018, 0.69), (0.38, 0.012, 0.17), paint("soot"), 0)


def way_aside(paint):
	"""A thin copper pipe on the left, for what is left over."""
	pipe("Leftover pipe", [(-0.45, 0.12, 0.60), (-0.70, 0.12, 0.60), (-0.81, 0.12, 0.575), (-0.88, 0.12, 0.51), (-0.90, 0.12, 0.41)], 0.055, paint("copper"))
	for z, r in ((0.60, 0.075),):
		pipe("Pipe collar", [(-0.66, 0.12, z), (-0.60, 0.12, z)], r, paint("brass"))
	pipe("Pipe lip", [(-0.90, 0.12, 0.44), (-0.90, 0.12, 0.39)], 0.078, paint("rose"))
	slab("Pipe stay", (-0.72, 0.12, 0.28), (0.05, 0.05, 0.56), paint("cedar"), 0.008)


# ---- Things that are laid in courses ----

def course(name, z, h, r, count, mat, turn=0.0, deep=0.12, gap=0.012, lean=0.0, y=0.0, skip=None):
	"""One round of bricks: `lean` tips them in for a dome."""
	for k in range(count):
		a = math.tau * (k + turn) / count
		if skip and skip(a):
			continue
		wide = 2 * r * math.sin(math.pi / count) - gap + deep * 0.12
		grow = 1.0 + random.uniform(-0.05, 0.05)
		ob = slab(name, (r * math.cos(a), y + r * math.sin(a), z + h / 2), (deep * grow, wide, h - gap), mat, 0.012)
		ob.rotation_mode = "XYZ"
		ob.rotation_euler = (0, 0, 0)
		ob.matrix_world = Matrix.Translation((r * math.cos(a), y + r * math.sin(a), z + h / 2)) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Rotation(-lean, 4, "Y")


def staves(name, profile, count, mat, thick=0.045, at=(0, 0, 0)):
	"""A barrel of separate boards that bulge along `profile` [(radius, z)]."""
	for k in range(count):
		bm = bmesh.new()
		half = math.pi / count * 0.965
		rows = []
		for r, z in profile:
			row = []
			for d in (0, thick):
				for a in (-half, half):
					a += math.tau * k / count
					row.append(bm.verts.new(((r - d) * math.cos(a), (r - d) * math.sin(a), z)))
			rows.append(row)
		order = (0, 1, 3, 2)
		for a, b in zip(rows, rows[1:]):
			for i in range(4):
				p, q = order[i], order[(i + 1) % 4]
				bm.faces.new((a[p], a[q], b[q], b[p]))
		bm.faces.new([rows[0][i] for i in order])
		bm.faces.new([rows[-1][i] for i in order])
		bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
		ob = _object(name, bm, mat)
		ob.location = at
		soften(ob, 0.008, 1)
