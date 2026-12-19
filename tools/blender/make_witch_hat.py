# Builds assets/characters/witch_hat.glb: crooked witch hat with wavy brim, band and buckle.
# Run: blender -b --python tools/blender/make_witch_hat.py
# Front is Blender -Y (glTF +Z, the way the VRM faces); the tip bends back toward +Y.
# Origin sits at the brim, centred on the head.
import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

OUT = Path(__file__).resolve().parents[2] / "assets" / "characters" / "witch_hat.glb"

CROWN_RADIUS = 0.125
CROWN_HEIGHT = 0.36
BRIM_RADIUS = 0.30
BAND_HEIGHT = 0.04
RING = 40


def material(name, color, metallic=0.0, roughness=0.8):
	m = bpy.data.materials.new(name)
	bsdf = m.node_tree.nodes["Principled BSDF"]
	bsdf.inputs["Base Color"].default_value = (*color, 1.0)
	bsdf.inputs["Metallic"].default_value = metallic
	bsdf.inputs["Roughness"].default_value = roughness
	return m


def finish(bm, name, mat, thickness=0.0):
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	mesh = bpy.data.meshes.new(name)
	bm.to_mesh(mesh)
	bm.free()
	mesh.shade_smooth()
	ob = bpy.data.objects.new(name, mesh)
	bpy.context.scene.collection.objects.link(ob)
	ob.data.materials.append(mat)
	if thickness:
		mod = ob.modifiers.new("Solidify", "SOLIDIFY")
		mod.thickness = thickness
		mod.offset = 0.0
	return ob


def crown_radius(t):
	return CROWN_RADIUS * (1.0 - t) ** 0.85 + 0.003


def build_crown(mat):
	bm = bmesh.new()
	steps = 32
	ds = CROWN_HEIGHT / steps
	pos = Vector((0.0, 0.0, 0.0))
	rings = []
	for i in range(steps + 1):
		t = i / steps
		bend = math.radians(115.0) * max(0.0, (t - 0.45) / 0.55) ** 1.6
		axis = Vector((0.0, math.sin(bend), math.cos(bend)))
		side = Vector((1.0, 0.0, 0.0))
		other = axis.cross(side).normalized()
		r = crown_radius(t) * (1.0 + 0.05 * t * math.sin(t * math.pi * 2.5))
		ring = []
		for k in range(RING):
			a = 2.0 * math.pi * k / RING
			ring.append(bm.verts.new(pos + r * (math.cos(a) * side + math.sin(a) * other)))
		rings.append(ring)
		pos = pos + axis * ds
	for lo, hi in zip(rings, rings[1:]):
		for k in range(RING):
			bm.faces.new((lo[k], lo[(k + 1) % RING], hi[(k + 1) % RING], hi[k]))
	tip = bm.verts.new(pos)
	for k in range(RING):
		bm.faces.new((rings[-1][k], rings[-1][(k + 1) % RING], tip))
	return finish(bm, "Crown", mat, 0.004)


def build_brim(mat):
	bm = bmesh.new()
	radial = 8
	segments = 64
	r_in = CROWN_RADIUS * 0.92
	grid = []
	for j in range(radial + 1):
		s = j / radial
		r = r_in + (BRIM_RADIUS - r_in) * s
		row = []
		for k in range(segments):
			a = 2.0 * math.pi * k / segments
			back = max(0.0, math.sin(a))
			front = max(0.0, -math.sin(a))
			z = s * s * (0.010 * math.sin(5.0 * a) + 0.030 * back - 0.012 * front)
			row.append(bm.verts.new((r * math.cos(a), r * math.sin(a), z)))
		grid.append(row)
	for lo, hi in zip(grid, grid[1:]):
		for k in range(segments):
			bm.faces.new((lo[k], lo[(k + 1) % segments], hi[(k + 1) % segments], hi[k]))
	return finish(bm, "Brim", mat, 0.008)


def build_band(mat):
	bm = bmesh.new()
	r0 = crown_radius(0.0) * 1.03
	r1 = crown_radius(BAND_HEIGHT / CROWN_HEIGHT) * 1.03
	lo, hi = [], []
	for k in range(RING):
		a = 2.0 * math.pi * k / RING
		lo.append(bm.verts.new((r0 * math.cos(a), r0 * math.sin(a), 0.004)))
		hi.append(bm.verts.new((r1 * math.cos(a), r1 * math.sin(a), 0.004 + BAND_HEIGHT)))
	for k in range(RING):
		bm.faces.new((lo[k], lo[(k + 1) % RING], hi[(k + 1) % RING], hi[k]))
	return finish(bm, "Band", mat, 0.004)


def build_buckle(mat):
	bm = bmesh.new()
	w, h, bar, depth = 0.046, 0.036, 0.008, 0.006
	y = -(crown_radius(0.5 * BAND_HEIGHT / CROWN_HEIGHT) * 1.03 + 0.005)
	zc = 0.004 + BAND_HEIGHT * 0.5
	for cx, cz, sx, sz in (
		(0.0, zc + (h - bar) / 2, w, bar),
		(0.0, zc - (h - bar) / 2, w, bar),
		(-(w - bar) / 2, zc, bar, h),
		((w - bar) / 2, zc, bar, h),
	):
		m = Matrix.Translation((cx, y, cz)) @ Matrix.Diagonal((sx, depth, sz, 1.0))
		bmesh.ops.create_cube(bm, size=1.0, matrix=m)
	ob = finish(bm, "Buckle", mat)
	ob.data.shade_flat()
	return ob


bpy.ops.wm.read_factory_settings(use_empty=True)
felt = material("HatFelt", (0.36, 0.29, 0.54))
band = material("HatBand", (0.16, 0.12, 0.25))
gold = material("HatBuckle", (1.0, 0.78, 0.35), metallic=1.0, roughness=0.3)
build_crown(felt)
build_brim(felt)
build_band(band)
build_buckle(gold)

OUT.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.export_scene.gltf(filepath=str(OUT), export_format="GLB", export_apply=True, export_yup=True)
print("WROTE", OUT)
