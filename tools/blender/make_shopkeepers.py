# Builds the named townsfolk, the lantern caravan and the unnamed Folk (assets/characters/npcs/<name>.vrm) from CC0 VRoid samples:
# a base body, another sample's hair, recoloured cloth/hair/eyes, and new skinned clothing (robes,
# coats, aprons, capes, glasses...) wrapped round the body's measured shape. Textures are cut to 1K.
# Needs the "VRM format" extension and the CC0 samples from https://github.com/madjin/vrm-samples
# (vroid/beta) in SRC.
# Run: blender -b --python tools/blender/make_shopkeepers.py -- <SRC> [preview dir] [name ...]
import math
import sys
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

ARGS = sys.argv[sys.argv.index("--") + 1:]
SRC = Path(ARGS[0])
PREVIEW = Path(ARGS[1]) if len(ARGS) > 1 else None
ONLY = [n for n in ARGS[2:] if not n.startswith("+")]
TAG = next((n[1:] for n in ARGS[2:] if n.startswith("+")), "")      # +_b: beside the one that is there
OUT = Path(__file__).resolve().parents[2] / "assets" / "characters" / "npcs"
GOLD = "e8b84a"


def rgb(h):
	return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])


def linear(c):
	return tuple(float(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4) for x in c)


def mtoon(m):
	return m.vrm_addon_extension.mtoon1


def textures(m):
	e = mtoon(m)
	found = []
	for tex in (e.pbr_metallic_roughness.base_color_texture, e.extensions.vrmc_materials_mtoon.shade_multiply_texture):
		if tex.index.source and tex.index.source not in found:
			found.append(tex.index.source)
	return found


def load(name):
	before = set(bpy.data.objects)
	path = SRC / f"{name}.vrm"
	bpy.ops.import_scene.vrm(filepath=str(path))
	new = [o for o in bpy.data.objects if o not in before]
	return {o.name.split(".")[0]: o for o in new if o.type in ("MESH", "ARMATURE")}


# Repaints an image along a dark-to-light ramp of `colour`, keeping its folds and strands.
# `part` limits it to the picture's dark or light cloth.
def repaint(image, colour, depth=0.5, part=None):
	px = np.empty(len(image.pixels), dtype=np.float32)
	image.pixels.foreach_get(px)
	px = px.reshape(-1, 4)
	lum = px[:, :3] @ np.array([0.299, 0.587, 0.114])
	mask = px[:, 3] > 0.05
	if part == "dark":
		mask &= lum < 0.42
	elif part == "light":
		mask &= lum >= 0.42
	if mask.sum() < 10:
		return
	lo, hi = np.percentile(lum[mask], 3), np.percentile(lum[mask], 97)
	t = np.clip((lum[mask] - lo) / max(hi - lo, 0.05), 0, 1)[:, None]
	c = rgb(colour)
	dark = c * depth * np.array([0.92, 0.88, 1.08])
	px[mask, :3] = np.clip(dark + (c * 1.06 + 0.02 - dark) * t, 0, 1)
	image.pixels.foreach_set(px.ravel())
	image.pack()


def plain(m, shade=0.72):
	e = mtoon(m)
	a = e.pbr_metallic_roughness.base_color_factor[3]
	e.pbr_metallic_roughness.base_color_factor = (1, 1, 1, a)
	e.extensions.vrmc_materials_mtoon.shade_color_factor = (shade, shade * 0.95, shade * 1.06)


def colour_materials(obj, fragment, colour, depth=0.5, part=None, done=None):
	done = set() if done is None else done
	for slot in obj.material_slots:
		if fragment in slot.material.name:
			for image in textures(slot.material):
				if image.name not in done:
					done.add(image.name)
					repaint(image, colour, depth, part)
			plain(slot.material)


def tint_iris(obj, colour):
	for slot in obj.material_slots:
		if "EyeIris" in slot.material.name:
			for image in textures(slot.material):
				repaint(image, colour, 0.35)
			plain(slot.material, 0.85)
		elif "FaceBrow" in slot.material.name or "Eyeline" in slot.material.name:
			pass


# A painted cloth picture: soft vertical folds deepening toward the hem, and a stitched border.
def fabric(colour, stitch, folds):
	key = f"Cloth_{colour}_{stitch}_{folds}"
	if key in bpy.data.images:
		return bpy.data.images[key]
	n = 512
	u, v = np.meshgrid(np.arange(n) / n, np.arange(n) / n)
	t = 1 - v
	wave = np.sin(u * math.tau * folds) * 0.5 + np.sin(u * math.tau * (folds * 2 - 3) + 1.3) * 0.3 + np.sin(u * math.tau * (folds + 5) + 4) * 0.2
	crease = np.clip(-wave, 0, 1) ** 1.5
	ridge = np.clip(wave, 0, 1) ** 2
	deep = 0.25 + 0.75 * np.clip(t * 1.5, 0, 1)
	light = 1.0 - 0.42 * crease * deep + 0.12 * ridge * deep - 0.10 * t
	c = rgb(colour)
	px = np.ones((n, n, 4), dtype=np.float32)
	px[:, :, :3] = np.clip(c * light[:, :, None] * np.array([1, 1, 1]) + crease[:, :, None] * deep[:, :, None] * np.array([0.0, 0.0, 0.03]), 0, 1)
	if stitch:
		gold = rgb(stitch)
		x = (u * folds * 3) % 1 - 0.5
		y = (t - 0.87) * 16
		motif = (np.abs(np.abs(x) * 2 + np.abs(y) - 0.62) < 0.13) | (np.abs(x) * 2 + np.abs(y) < 0.2) | (np.abs(t - 0.815) < 0.005) | (np.abs(t - 0.925) < 0.005)
		px[motif, :3] = gold * np.clip(light[motif], 0.6, 1)[:, None]
	image = bpy.data.images.new(key, n, n)
	image.pixels.foreach_set(px.ravel())
	image.pack()
	return image


class Body:
	"""The base character: bone heights and the measured outline that clothing wraps around."""

	def __init__(self, parts):
		self.arm = parts["Armature"]
		self.body = parts["Body"]
		self.face = parts["Face"]
		self.hair = parts.get("Hair001")
		self.verts = np.array([self.body.matrix_world @ v.co for v in self.body.data.vertices])
		self.gear = []

	def bone(self, name):
		return self.arm.matrix_world @ self.arm.data.bones[name].head_local

	# Outline radius at height z toward angle a (0 = front, -Y), ignoring the T-posed arms.
	def radius(self, a, z, band=0.03):
		neck = self.bone("J_Bip_C_Neck").z
		reach = abs(self.bone("J_Bip_L_UpperArm").x) * (1.05 if z > neck - 0.28 else 3.0)
		v = self.verts
		near = v[(np.abs(v[:, 2] - z) < band) & (np.abs(v[:, 0]) < reach)]
		if len(near) == 0:
			return 0.0
		d = np.array([math.sin(a), -math.cos(a)])
		along = near[:, :2] @ d
		return float(along.max())

	def add(self, name, verts, faces, colour, weights, smooth=True, glow=False, uv=None, picture=None):
		mesh = bpy.data.meshes.new(name)
		mesh.from_pydata([tuple(v) for v in verts], [], faces)
		mesh.update()
		o = bpy.data.objects.new(name, mesh)
		bpy.context.scene.collection.objects.link(o)
		for p in mesh.polygons:
			p.use_smooth = smooth
		key = f"Gear_{colour}" + ("_glow" if glow else "") + (picture.name if picture else "")
		m = bpy.data.materials.get(key)
		if m is None:
			m = bpy.data.materials.new(key)
			e = mtoon(m)
			e.enabled = True
			c = rgb(colour)
			e.pbr_metallic_roughness.base_color_factor = (*linear(c), 1.0)
			e.extensions.vrmc_materials_mtoon.shade_color_factor = linear(c * np.array([0.66, 0.6, 0.74]))
			e.extensions.vrmc_materials_mtoon.shading_toony_factor = 0.75
			e.extensions.vrmc_materials_mtoon.shading_shift_factor = 0.0
			e.double_sided = True
			if picture:
				e.pbr_metallic_roughness.base_color_factor = (1, 1, 1, 1)
				e.pbr_metallic_roughness.base_color_texture.index.source = picture
				e.extensions.vrmc_materials_mtoon.shade_multiply_texture.index.source = picture
				e.extensions.vrmc_materials_mtoon.shade_color_factor = (0.62, 0.56, 0.72)
			if glow:
				e.emissive_factor = linear(c * 0.6)
		mesh.materials.append(m)
		layer = mesh.uv_layers.new(name="UVMap")
		if uv:
			i = 0
			for p in mesh.polygons:
				for corner in uv(p.index):
					layer.data[i].uv = corner
					i += 1
		for i, v in enumerate(verts):
			w = weights(Vector(v)) if callable(weights) else {weights: 1.0}
			total = sum(w.values())
			for bone, amount in w.items():
				if amount > 0.001:
					g = o.vertex_groups.get(bone) or o.vertex_groups.new(name=bone)
					g.add([i], amount / total, "REPLACE")
		self.gear.append(o)
		return o

	# Cloth hangs from the spine above the hips and follows each thigh below them.
	def cloth(self, v):
		hips = self.bone("J_Bip_C_Hips").z
		spine = self.bone("J_Bip_C_Spine").z
		chest = self.bone("J_Bip_C_UpperChest").z
		knee = self.bone("J_Bip_L_LowerLeg").z
		if v.z >= spine:
			t = min(max((v.z - spine) / (chest - spine), 0), 1)
			return {"J_Bip_C_Spine": 1 - t, "J_Bip_C_UpperChest": t}
		down = min(max((hips + 0.02 - v.z) / (hips - knee), 0), 1)
		side = min(max(0.5 + v.x / 0.14, 0), 1)
		legs = 0.92 * down
		shin = 0.55 * legs * min(max((knee - v.z) / (knee * 0.7), 0), 1)
		legs -= shin
		return {"J_Bip_C_Hips": 1 - legs - shin, "J_Bip_L_UpperLeg": legs * side, "J_Bip_R_UpperLeg": legs * (1 - side),
			"J_Bip_L_LowerLeg": shin * side, "J_Bip_R_LowerLeg": shin * (1 - side)}

	# A panel of cloth from z0 (top) to z1 between two angles, never tighter than the body above it.
	def wrap(self, name, colour, z0, z1, a0, a1, gap=0.012, flare=0.0, hem=None, cols=72, rows=18, taper=0.0, stitch=None, folds=9):
		closed = a1 - a0 > 2 * math.pi - 0.01
		n = cols if closed else cols + 1
		grid = []
		held = [0.0] * n
		for r in range(rows + 1):
			t = r / rows
			z = z0 + (z1 - z0) * t
			ring = []
			for c in range(n):
				f = c / cols
				a = a0 + (a1 - a0) * f
				if taper and not closed:
					mid = (a0 + a1) / 2
					a = mid + (a - mid) * (1 - taper * (1 - t))
				rad = max(self.radius(a, z) + gap, held[c] * 0.995)
				held[c] = rad
				rad += flare * t * t
				if hem:
					rad += hem * min(t * 1.6, 1) * (math.sin(a * 11 + 0.6) + 0.45 * math.sin(a * 17))
				ring.append((math.sin(a) * rad, -math.cos(a) * rad, z))
			grid.append(ring)
		for ring in grid:
			radii = np.array([math.hypot(p[0], p[1]) for p in ring])
			for _ in range(3):
				soft = (np.roll(radii, 1) + radii * 2 + np.roll(radii, -1)) / 4
				if not closed:
					soft[0], soft[-1] = radii[0], radii[-1]
				radii = np.maximum(soft, radii - 0.01)
			for c, p in enumerate(ring):
				k = radii[c] / max(math.hypot(p[0], p[1]), 1e-6)
				ring[c] = (p[0] * k, p[1] * k, p[2])
		verts = [p for ring in grid for p in ring]
		faces = []
		for r in range(rows):
			for c in range(cols if closed else n - 1):
				d = (c + 1) % n
				faces.append((r * n + c, r * n + d, (r + 1) * n + d, (r + 1) * n + c))
		wide = cols if closed else n - 1

		def uv(face):
			r, c = divmod(face, wide)
			return [(c / wide, 1 - r / rows), ((c + 1) / wide, 1 - r / rows), ((c + 1) / wide, 1 - (r + 1) / rows), (c / wide, 1 - (r + 1) / rows)]
		self.add(name, verts, faces, colour, self.cloth, uv=uv, picture=fabric(colour, stitch, folds))
		self.verts = np.vstack([self.verts, np.array(verts)])
		return grid

	# Cuts away the base dress below `z`, where a robe takes its place, and the legs it hides down
	# to a little above the hem: what isn't there can't poke through.
	def cut_skirt(self, z, hem):
		mesh = self.body.data
		cloth = {i for i, sl in enumerate(self.body.material_slots) if "Tops" in sl.material.name or "Bottoms" in sl.material.name}
		bm = bmesh.new()
		bm.from_mesh(mesh)
		world = self.body.matrix_world
		gone = []
		for f in bm.faces:
			points = [world @ v.co for v in f.verts]
			if max(q.z for q in points) > z or max(abs(q.x) for q in points) > 0.32:
				continue
			if f.material_index in cloth or min(q.z for q in points) > hem + 0.17:
				gone.append(f)
		bmesh.ops.delete(bm, geom=gone, context="FACES")
		bm.to_mesh(mesh)
		bm.free()
		used = {v for p in mesh.polygons for v in p.vertices}
		self.verts = np.array([world @ mesh.vertices[v].co for v in sorted(used)])

	# A flat band following one row of a wrapped grid.
	def band(self, name, colour, ring, height, closed, out=0.006, weights=None):
		n = len(ring)
		verts, faces = [], []
		for dz in (height / 2, -height / 2):
			for x, y, z in ring:
				k = 1 + out / max(math.hypot(x, y), 1e-6)
				verts.append((x * k, y * k, z + dz))
		for c in range(n if closed else n - 1):
			d = (c + 1) % n
			faces.append((c, d, n + d, n + c))
		self.add(name, verts, faces, colour, weights or self.cloth)

	def edge(self, name, colour, grid, column, width):
		verts, faces = [], []
		for ring in grid:
			x, y, z = ring[column]
			k = 1 + 0.006 / max(math.hypot(x, y), 1e-6)
			a = math.atan2(x, -y)
			r = math.hypot(x, y) * k
			for off in (0, width / r):
				verts.append((math.sin(a + off) * r, -math.cos(a + off) * r, z))
		for i in range(len(grid) - 1):
			faces.append((i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2))
		self.add(name, verts, faces, colour, self.cloth)

	def solid(self, name, colour, build, bone, at, rot=(0, 0, 0), scale=(1, 1, 1), glow=False):
		build()
		o = bpy.context.object
		o.location, o.rotation_euler, o.scale = at, rot, scale
		bpy.context.view_layer.update()
		verts = [o.matrix_world @ v.co for v in o.data.vertices]
		faces = [tuple(p.vertices) for p in o.data.polygons]
		bpy.data.objects.remove(o)
		self.add(name, verts, faces, colour, bone, glow=glow)

	# A tube through points, for chains, frames and moustaches.
	def tube(self, name, colour, points, radius, bone, taper=False, closed=False, sides=8):
		pts = [Vector(p) for p in points]
		verts, faces = [], []
		n = len(pts)
		for i, p in enumerate(pts):
			ahead = (pts[(i + 1) % n] if closed or i < n - 1 else p) - (pts[i - 1] if closed or i > 0 else p)
			ahead.normalize()
			u = ahead.cross(Vector((0, 0, 1)) if abs(ahead.z) < 0.9 else Vector((1, 0, 0))).normalized()
			w = ahead.cross(u)
			r = radius * (math.sin(math.pi * (0.12 + 0.76 * i / (n - 1))) if taper else 1)
			for s in range(sides):
				a = 2 * math.pi * s / sides
				verts.append(p + (u * math.cos(a) + w * math.sin(a)) * r)
		for i in range(n if closed else n - 1):
			j = (i + 1) % n
			for s in range(sides):
				q = (s + 1) % sides
				faces.append((i * sides + s, i * sides + q, j * sides + q, j * sides + s))
		self.add(name, verts, faces, colour, bone)

	def face_front(self, z, half=0.05):
		v = np.array([self.face.matrix_world @ p.co for p in self.face.data.vertices])
		near = v[(np.abs(v[:, 2] - z) < 0.012) & (np.abs(v[:, 0]) < half)]
		return float(near[:, 1].min())

	def eyes(self):
		return self.bone("J_Adj_L_FaceEye")


# ---- garments ---------------------------------------------------------------------------------

def robe(b, colour, trim, open_front=0.0, flare=0.13, bottom=0.10, top=None, stitch=True):
	top = top or b.bone("J_Bip_C_Spine").z + 0.03
	full = open_front == 0
	if full:
		b.cut_skirt(top - 0.02, bottom)
	a0, a1 = (0, 2 * math.pi) if full else (open_front, 2 * math.pi - open_front)
	grid = b.wrap("Robe", colour, top, bottom, a0, a1, 0.014, flare, 0.011 if full else 0.006, stitch=trim if stitch else None, folds=11)
	b.band("Hem", trim, grid[-1], 0.035, full)
	if not full:
		b.edge("EdgeL", trim, grid, 0, 0.022)
		b.edge("EdgeR", trim, grid, -1, -0.022)
	return grid


def belt(b, colour, buckle=GOLD, z=None, height=0.05, gap=0.024):
	z = z or b.bone("J_Bip_C_Spine").z + 0.03
	ring = []
	for i in range(36):
		a = 2 * math.pi * i / 36
		r = b.radius(a, z, 0.02) + gap * 0.45
		ring.append((math.sin(a) * r, -math.cos(a) * r, z))
	b.band("Belt", colour, ring, height, True, 0.004)
	y = ring[0][1] - 0.012
	b.solid("Buckle", buckle, lambda: bpy.ops.mesh.primitive_cube_add(size=1), "J_Bip_C_Spine", (0, y, z), scale=(0.055, 0.012, height * 1.05))
	return ring


def pouch(b, colour, side, z=None):
	z = z or b.bone("J_Bip_C_Hips").z + 0.03
	a = side * 1.15
	r = b.radius(a, z, 0.05) + 0.02
	b.solid("Pouch", colour, lambda: bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=8, radius=1), "J_Bip_C_Hips",
		(math.sin(a) * r, -math.cos(a) * r, z), (0, 0, a), (0.05, 0.03, 0.055))
	b.solid("Flap", GOLD, lambda: bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=6, radius=0.009), "J_Bip_C_Hips",
		(math.sin(a) * (r + 0.03), -math.cos(a) * (r + 0.03), z + 0.005))


def apron(b, colour, trim, bottom, bib=True):
	waist = b.bone("J_Bip_C_Spine").z + 0.03
	grid = b.wrap("Apron", colour, waist, bottom, -0.95, 0.95, 0.008, 0.02, 0.003, 24, 12, folds=4)
	b.band("ApronHem", trim, grid[-2], 0.03, False)
	if bib:
		b.wrap("Bib", colour, b.bone("J_Bip_C_UpperChest").z + 0.06, waist, -0.55, 0.55, 0.01, 0, None, 12, 8, 0.2, folds=1)
		neck = b.bone("J_Bip_C_Neck").z
		for s in (-1, 1):
			pts = []
			for i in range(8):
				t = i / 7
				a = s * (0.44 + t * 1.9)
				z = b.bone("J_Bip_C_UpperChest").z + 0.055 + (neck - b.bone("J_Bip_C_UpperChest").z - 0.06) * math.sin(t * math.pi * 0.5)
				r = min(b.radius(a, z, 0.015) + 0.01, 0.15 - 0.07 * t)
				pts.append((math.sin(a) * r, -math.cos(a) * r, z))
			b.tube("Strap", trim, pts, 0.008, "J_Bip_C_UpperChest")
	go_with(b, ("Apron", "ApronHem"))
	belt(b, trim, trim, waist, 0.035, 0.03)


# A cape down the back from a shoulder yoke; the yoke rides the chest and shoulders.
def cape(b, colour, trim, bottom, spread=0.10):
	neck = b.bone("J_Bip_C_Neck").z
	top = neck + 0.005
	half = abs(b.bone("J_Bip_L_UpperArm").x)
	rows, cols = 16, 20
	verts, faces, grid = [], [], []
	back = 0.0
	for r in range(rows + 1):
		t = r / rows
		z = top + (bottom - top) * t
		back = max(back, b.radius(math.pi, z, 0.04) + 0.03)
		wide = half * (0.55 + 0.75 * min(t * 5, 1)) + spread * t
		ring = []
		for c in range(cols + 1):
			f = c / cols * 2 - 1
			x = wide * f
			y = back + 0.06 * t - 0.07 * abs(f) ** 2.5 + 0.012 * math.sin(f * 11) * t
			ring.append((x, y, z))
		grid.append(ring)
		verts += ring
	n = cols + 1
	for r in range(rows):
		for c in range(cols):
			faces.append((r * n + c, r * n + c + 1, (r + 1) * n + c + 1, (r + 1) * n + c))
	hips = b.bone("J_Bip_C_Hips").z

	def weights(v):
		t = min(max((top - v.z) / (top - hips), 0), 1)
		return {"J_Bip_C_UpperChest": 1 - t * 0.7, "J_Bip_C_Hips": t * 0.7}

	def uv(face):
		r, c = divmod(face, cols)
		return [(c / cols, 1 - r / rows), ((c + 1) / cols, 1 - r / rows), ((c + 1) / cols, 1 - (r + 1) / rows), (c / cols, 1 - (r + 1) / rows)]
	b.add("Cape", verts, faces, colour, weights, uv=uv, picture=fabric(colour, trim, 6))
	b.band("CapeHem", trim, grid[-1], 0.035, False, 0.005, weights)
	collar(b, trim)


def collar(b, colour, radius=0.022, drop=0.0):
	z = b.bone("J_Bip_C_Neck").z + 0.012 - drop
	pts = []
	for i in range(28):
		a = 2 * math.pi * i / 28
		r = max(b.radius(a, z, 0.02), 0.05)
		r = min(r, 0.066) + 0.01
		pts.append((math.sin(a) * r, -math.cos(a) * r + 0.004, z + 0.018 * -math.cos(a) * 0.9))
	b.tube("Collar", colour, pts, radius, "J_Bip_C_UpperChest", closed=True)


def chain(b, colour=GOLD, gem="6fd8ff", drop=0.13):
	neck = b.bone("J_Bip_C_Neck").z
	pts = []
	for i in range(21):
		f = i / 20 * 2 - 1
		z = neck - 0.01 - drop * (1 - abs(f) ** 1.8)
		x = f * 0.085
		a = math.atan2(x, 0.1)
		y = -(b.radius(a, z, 0.02) * math.cos(a)) - 0.02
		pts.append((x, min(y, -0.05), z))
	b.tube("Chain", colour, pts, 0.0065, "J_Bip_C_UpperChest")
	x, y, z = pts[10]
	b.solid("Medal", colour, lambda: bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.032, depth=0.01), "J_Bip_C_UpperChest", (0, y - 0.006, z - 0.025), (math.pi / 2, 0, 0))
	b.solid("Gem", gem, lambda: bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=0.016), "J_Bip_C_UpperChest", (0, y - 0.013, z - 0.025), glow=True)


def glasses(b, colour, radius=0.029):
	eye = b.eyes()
	z = eye.z - 0.004
	y = b.face_front(z, 0.03) - 0.012
	x = abs(eye.x) + 0.012
	for s in (-1, 1):
		ring = [(s * x + math.cos(a) * radius, y + 0.006 * abs(math.cos(a)), z + math.sin(a) * radius * 0.92) for a in (2 * math.pi * i / 24 for i in range(24))]
		b.tube("Lens", colour, ring, 0.0022, "J_Bip_C_Head", closed=True, sides=6)
		b.tube("Arm", colour, [(s * (x + radius), y + 0.006, z + 0.004), (s * (x + radius + 0.014), y + 0.05, z + 0.006), (s * (x + radius + 0.012), y + 0.1, z + 0.004)], 0.002, "J_Bip_C_Head", sides=6)
	b.tube("Bridge", colour, [(-x + radius, y, z + 0.004), (0, y - 0.003, z + 0.009), (x - radius, y, z + 0.004)], 0.0022, "J_Bip_C_Head", sides=6)


def head_ring(b, z, gap, tilt=0.0, count=32):
	v = np.array([b.hair.matrix_world @ p.co for p in b.hair.data.vertices])
	centre = b.bone("J_Bip_C_Head")
	pts = []
	for i in range(count):
		a = 2 * math.pi * i / count
		d = np.array([math.sin(a), -math.cos(a)])
		zz = z + tilt * -math.cos(a)
		near = v[np.abs(v[:, 2] - zz) < 0.009]
		along = (near[:, :2] - np.array([0, centre.y])) @ d
		side = np.abs((near[:, :2] - np.array([0, centre.y])) @ np.array([d[1], -d[0]])) < 0.03
		r = np.percentile(along[side], 80) if side.sum() > 3 else 0.085
		r = min(r, 0.112) + gap
		pts.append((d[0] * r, centre.y + d[1] * r, zz))
	return pts


def goggles(b, strap="5a4032", metal="c98a4a", lens="8fe0d8"):
	z = b.eyes().z + 0.085
	ring = head_ring(b, z, 0.004, -0.02)
	b.band("Strap", strap, ring, 0.026, True, 0.002, "J_Bip_C_Head")
	front = ring[0]
	for s in (-1, 1):
		at = Vector((s * 0.036, front[1] - 0.008, front[2]))
		turn = (math.pi / 2 - 0.25, 0, s * 0.22)
		b.solid("Rim", metal, lambda: bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.032, depth=0.03), "J_Bip_C_Head", at, turn)
		b.solid("Glass", lens, lambda: bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.025, depth=0.034), "J_Bip_C_Head", at, turn, glow=True)


def circlet(b, colour=GOLD, gem="6fd8ff"):
	ring = head_ring(b, b.eyes().z + 0.075, 0.004, -0.018)
	b.tube("Circlet", colour, ring, 0.005, "J_Bip_C_Head", closed=True)
	x, y, z = ring[0]
	b.solid("Jewel", gem, lambda: bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.016), "J_Bip_C_Head", (0, y - 0.008, z + 0.004), scale=(0.8, 0.6, 1.3), glow=True)
	for s in (-1, 1):
		for k in range(1, 4):
			p = ring[(s * k * 1) % len(ring)]
			b.solid("Point", colour, lambda: bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=0.007, depth=0.034 - k * 0.006), "J_Bip_C_Head", (p[0], p[1], p[2] + 0.014))


def kerchief(b, colour, dots):
	ring = head_ring(b, b.eyes().z + 0.095, 0.006, 0.02)
	b.band("Kerchief", colour, ring, 0.034, True, 0.003, "J_Bip_C_Head")
	b.tube("KerchiefEdge", dots, [(x, y, z - 0.017) for x, y, z in ring], 0.004, "J_Bip_C_Head", closed=True)
	p = ring[3]
	for s in (-1, 1):
		b.solid("Bow", colour, lambda: bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=1), "J_Bip_C_Head", (p[0] + s * 0.032, p[1] - 0.01, p[2] + 0.03), (0, s * 0.5, 0), (0.036, 0.014, 0.022))


def whiskers(b, colour, beard=True):
	eye = b.eyes().z
	v = np.array([b.face.matrix_world @ p.co for p in b.face.data.vertices])
	chin = float(v[np.abs(v[:, 0]) < 0.01][:, 2].min())
	mouth = chin + (eye - chin) * 0.34
	for s in (-1, 1):
		pts = []
		for i in range(8):
			t = i / 7
			x = s * (0.002 + t * 0.042)
			z = mouth + 0.013 - 0.014 * math.sin(t * 2.6) + 0.012 * t * t
			pts.append((x, b.face_front(z, 0.012 + abs(x)) - 0.003 + 0.018 * t * t, z))
		b.tube("Moustache", colour, pts, 0.0085, "J_Bip_C_Head", taper=True)
	if beard:
		for k in range(7):
			f = (k - 3) / 3
			x = f * 0.034
			z0 = chin + 0.012 + 0.018 * f * f
			y = b.face_front(z0 + 0.008, 0.05) + 0.012 + 0.03 * f * f
			b.solid("Beard", colour, lambda: bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=1), "J_Bip_C_Head", (x, y, z0 - 0.008 - 0.012 * (1 - abs(f))), (0.2, f * 0.4, 0), (0.017, 0.016, 0.032 - 0.008 * abs(f)))


def stubble(b, colour, deep=0.68, full=0.0):
	"""A short, neat beard, painted into the skin itself: along the jaw from ear to ear, round the mouth, thinner at its edges."""
	eye = b.eyes().z
	mesh, world = b.face.data, b.face.matrix_world
	at = np.array([world @ p.co for p in mesh.vertices])
	chin = float(at[np.abs(at[:, 0]) < 0.01][:, 2].min())
	slot = next(i for i, s in enumerate(b.face.material_slots) if "SKIN" in s.material.name)
	side = 1024
	where = np.full((side, side, 3), np.nan)
	uv = mesh.uv_layers.active.data
	mesh.calc_loop_triangles()
	for tri in mesh.loop_triangles:
		if tri.material_index != slot:
			continue
		t = np.array([uv[i].uv for i in tri.loops]) * side
		p = at[list(tri.vertices)]
		lo, hi = np.floor(t.min(0)).astype(int) - 1, np.ceil(t.max(0)).astype(int) + 1
		lo, hi = np.maximum(lo, 0), np.minimum(hi, side - 1)
		gx, gy = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
		d = (t[1][1] - t[2][1]) * (t[0][0] - t[2][0]) + (t[2][0] - t[1][0]) * (t[0][1] - t[2][1])
		if abs(d) < 1e-9:
			continue
		u = ((t[1][1] - t[2][1]) * (gx + 0.5 - t[2][0]) + (t[2][0] - t[1][0]) * (gy + 0.5 - t[2][1])) / d
		v = ((t[2][1] - t[0][1]) * (gx + 0.5 - t[2][0]) + (t[0][0] - t[2][0]) * (gy + 0.5 - t[2][1])) / d
		w = 1 - u - v
		inside = (u > -0.05) & (v > -0.05) & (w > -0.05)
		where[gy[inside], gx[inside]] = (u[..., None] * p[0] + v[..., None] * p[1] + w[..., None] * p[2])[inside]
	ease = lambda x, lo, hi: (lambda t: t * t * (3 - 2 * t))(np.clip((x - lo) / (hi - lo), 0, 1))
	x, h = np.abs(where[..., 0]), (where[..., 2] - chin) / (eye - chin)
	line = 0.19 + full + 0.50 * np.clip(x / 0.066, 0, 1.15) ** 4.0
	jaw = 1 - ease(h, line - 0.05, line + 0.09)
	lip = 1 - ease(np.hypot(x / 0.024, (h - 0.335) / 0.088), 0.86, 1.12)
	arch = 0.452 - 1.9 * x      # it comes down toward the corners of the mouth
	above = ease(h, arch - 0.055, arch - 0.030) * (1 - ease(h, arch + 0.004, arch + 0.040)) * (1 - ease(x, 0.018, 0.030)) * (0.35 + 0.65 * ease(x, 0.001, 0.007)) * 0.72
	beside = 0.85 * ease(x, 0.018, 0.025) * (1 - ease(x, 0.026, 0.036)) * (1 - ease(h, 0.33, 0.42))
	much = np.nan_to_num(np.maximum(np.maximum(jaw, beside) * (1 - lip), above))
	rough = np.random.default_rng(7).random((side, side))
	hairs = sum(np.roll(rough, k, 0) for k in range(5)) / 5     # short strokes, all one way
	much = np.clip(much * (0.80 + 0.75 * (hairs - 0.5)), 0, 1) * deep
	ink = rgb(colour)
	for image in textures(b.face.material_slots[slot].material):
		w, tall = image.size
		px = np.empty(len(image.pixels), dtype=np.float32)
		image.pixels.foreach_get(px)
		px = px.reshape(tall, w, 4)
		rows, cols = (np.arange(tall) * side // tall), (np.arange(w) * side // w)
		k = much[rows][:, cols][..., None]
		px[..., :3] = px[..., :3] * (1 - k) + (px[..., :3] * 0.25 + ink * 0.75) * k
		image.pixels.foreach_set(px.ravel())
		image.pack()


def sweep(b, far=1.0):
	"""The fringe lifted off his brow and laid to one side."""
	eye, world = b.eyes(), b.hair.matrix_world
	back = world.inverted()
	top, front = eye.z + 0.088, b.face_front(eye.z + 0.04, 0.02)
	ease = lambda x, lo, hi: (lambda t: t * t * (3 - 2 * t))(min(max((x - lo) / (hi - lo), 0.0), 1.0))
	for v in b.hair.data.vertices:
		q = world @ v.co
		k = (1 - ease(q.y, front + 0.030, front + 0.062)) * (1 - ease(q.x if q.x > 0 else -q.x * 1.25, 0.062, 0.100))
		k *= far
		if q.z < top and k > 0:
			under = top - q.z
			q.x += k * under * 0.55
			q.z += k * under * 0.60
			q.y -= k * 0.004 * min(under / 0.04, 1)
			v.co = back @ q
	b.hair.data.update()


def fork(b, cord, metal):
	"""A small tuning fork on a cord."""
	neck, on = b.bone("J_Bip_C_Neck").z, np.array([o.matrix_world @ v.co for o in b.gear for v in o.data.vertices] + [Vector(q) for q in b.verts])
	def lies(x, z):
		near = on[(np.abs(on[:, 0] - x) < 0.018) & (np.abs(on[:, 2] - z) < 0.018)]
		return float(near[:, 1].min()) - 0.006
	pts = [(f * 0.052, z, 0) for f, z in ((k / 8 - 1, neck + 0.004 - 0.125 * (1 - abs(k / 8 - 1) ** 1.6)) for k in range(17))]
	deep = [lies(x, z) for x, z, _ in pts]
	for _ in range(6):
		deep = [min(deep[i], (deep[max(i - 1, 0)] + deep[i] + deep[min(i + 1, 16)]) / 3) for i in range(17)]
	pts = [(x, y, z) for (x, z, _), y in zip(pts, deep)]
	b.tube("Cord", cord, pts, 0.0022, "J_Bip_C_UpperChest", sides=6)
	_, y, z = pts[8]
	y -= 0.004
	b.tube("Stem", metal, [(0, y, z), (0, y, z - 0.022)], 0.0030, "J_Bip_C_UpperChest", sides=8)
	b.tube("Fork", metal, [(-0.0085, y, z - 0.068), (-0.0085, y, z - 0.034), (-0.006, y, z - 0.025), (0, y, z - 0.022), (0.006, y, z - 0.025), (0.0085, y, z - 0.034), (0.0085, y, z - 0.068)], 0.0030, "J_Bip_C_UpperChest", sides=8)


def tail(b, colour, ribbon):
	"""Hair tied low at the back, short enough to stay off the collar."""
	head = b.bone("J_Bip_C_Head")
	v = np.array([b.hair.matrix_world @ p.co for p in b.hair.data.vertices])
	z = head.z + 0.035
	back = float(v[np.abs(v[:, 2] - z) < 0.02][:, 1].max())
	for k, (dx, length, r) in enumerate(((0, 0.135, 0.021), (-0.012, 0.115, 0.015), (0.013, 0.120, 0.015), (0.004, 0.095, 0.013))):
		pts = [(dx * math.sin(t * 2.4) * 1.6, back - 0.012 + 0.052 * math.sin(min(t * 1.9, 1.9)) - 0.012 * t + 0.003 * k, z + 0.012 - length * t ** 1.25) for t in np.linspace(0, 1, 9)]
		b.tube("Tail", colour, pts, r, "J_Bip_C_Head", taper=True)
	b.tube("TailTie", ribbon, [(math.sin(a) * 0.020, back + 0.014, z + 0.006 + math.cos(a) * 0.020) for a in (2 * math.pi * i / 16 for i in range(16))], 0.0055, "J_Bip_C_Head", closed=True)


def gloves(b, colour, cuff):
	"""Leather over the hands, and a turned cuff at the wrist."""
	names = {g.index: g.name for g in b.body.vertex_groups}
	mesh, world = b.body.data, b.body.matrix_world
	hand = lambda v: sum(g.weight for g in v.groups if kind_of(names[g.group]) not in ("LowerArm", "UpperArm", "Shoulder") and names[g.group].split("_")[2:3] in (["L"], ["R"]) and any(k in names[g.group] for k in ("Hand", "Thumb", "Index", "Middle", "Ring", "Little")))
	on = [hand(v) > 0.45 for v in mesh.vertices]
	leather = bpy.data.materials.new("Glove")
	keep = [p for p in mesh.polygons if all(on[i] for i in p.vertices)]
	order = sorted({i for p in keep for i in p.vertices})
	at = {i: k for k, i in enumerate(order)}
	new = bpy.data.meshes.new("Gloves")
	normal = world.to_3x3()
	new.from_pydata([tuple(world @ mesh.vertices[i].co + (normal @ mesh.vertices[i].normal).normalized() * 0.0016) for i in order], [], [tuple(at[i] for i in p.vertices) for p in keep])
	o = bpy.data.objects.new("Gloves", new)
	bpy.context.scene.collection.objects.link(o)
	new.materials.append(cloth_material("main", "plain", colour, colour))
	layer = new.uv_layers.new(name="UVMap")
	for p in new.polygons:
		p.use_smooth = True
		for l in p.loop_indices:
			q = new.vertices[new.loops[l].vertex_index].co
			layer.data[l].uv = (q.x * 3, q.y * 3)
	for i in order:
		for g in mesh.vertices[i].groups:
			(o.vertex_groups.get(names[g.group]) or o.vertex_groups.new(name=names[g.group])).add([at[i]], g.weight, "REPLACE")
	b.gear.append(o)
	for s in (-1, 1):
		wrist = b.bone(f"J_Bip_{'L' if s > 0 else 'R'}_Hand")
		b.tube("Cuff", cuff, [(wrist.x - s * 0.012, wrist.y + math.sin(a) * 0.036, wrist.z + math.cos(a) * 0.031) for a in (2 * math.pi * i / 20 for i in range(20))], 0.0065, f"J_Bip_{'L' if s > 0 else 'R'}_LowerArm", closed=True)


# Age: soft creases at the eyes, cheeks and brow, half-moon spectacles low on the nose, a bun.
def elder(b, crease, hair):
	eye = b.eyes()
	v = np.array([b.face.matrix_world @ p.co for p in b.face.data.vertices])
	chin = float(v[np.abs(v[:, 0]) < 0.01][:, 2].min())
	span = eye.z - chin

	def line(pts, r=0.0011):
		b.tube("Crease", crease, [(x, b.face_front(z, 0.008 + abs(x)) if abs(x) < 0.012 else skin(x, z), z) for x, z in pts], r, "J_Bip_C_Head", taper=True, sides=5)

	def skin(x, z):
		near = v[(np.abs(v[:, 2] - z) < 0.012) & (np.abs(v[:, 0] - x) < 0.01)]
		return float(near[:, 1].min()) + 0.0004 if len(near) else 0.0

	for s in (-1, 1):
		line([(s * (0.017 + 0.011 * t + 0.004 * t * t), eye.z - span * (0.42 + 0.26 * t)) for t in np.linspace(0, 1, 7)])
		line([(s * (0.018 + 0.026 * t), eye.z - 0.021 - 0.004 * math.sin(t * math.pi)) for t in np.linspace(0, 1, 7)], 0.0009)
	z = eye.z - 0.024
	y = b.face_front(z, 0.02) - 0.01
	for s in (-1, 1):
		arc = [(s * 0.027 + math.cos(a) * 0.021, y + 0.006 * abs(math.cos(a)), z + math.sin(a) * 0.017) for a in np.linspace(math.pi, 2 * math.pi, 14)]
		b.tube("HalfMoon", GOLD, arc + arc[:1], 0.0018, "J_Bip_C_Head", sides=6)
	b.tube("Bridge", GOLD, [(-0.006, y, z), (0, y - 0.003, z + 0.004), (0.006, y, z)], 0.0018, "J_Bip_C_Head", sides=6)
	top = np.array([b.hair.matrix_world @ p.co for p in b.hair.data.vertices])
	crown = float(top[:, 2].max())
	back = b.bone("J_Bip_C_Head").y + 0.055
	b.solid("Bun", hair, lambda: bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=1), "J_Bip_C_Head", (0, back, crown + 0.012), scale=(0.058, 0.055, 0.045))
	b.tube("BunBraid", hair, [(math.sin(a) * 0.05, back + math.cos(a) * 0.048, crown - 0.012 + 0.006 * math.sin(a * 9)) for a in (2 * math.pi * i / 40 for i in range(40))], 0.014, "J_Bip_C_Head", closed=True)
	b.tube("Pin", GOLD, [(-0.085, back, crown + 0.03), (0.085, back - 0.01, crown + 0.012)], 0.004, "J_Bip_C_Head")


def scarf(b, colour, tail):
	collar(b, colour, 0.03, 0.01)
	z = b.bone("J_Bip_C_Neck").z
	# The end of it lies on whatever they have on, and goes where that goes.
	on = np.array([o.matrix_world @ v.co for o in b.gear for v in o.data.vertices] + [Vector(q) for q in b.verts])
	verts, faces, sides, n = [], [], 10, 10
	was = None
	for i in range(n):
		zz = z - 0.015 - 0.235 * i / (n - 1)
		near = on[(np.abs(on[:, 0] - 0.05) < 0.032) & (np.abs(on[:, 2] - zz) < 0.022)]
		y = (near[:, 1].min() if len(near) else was) - 0.013
		was = y + 0.013
		y = y if i == 0 else min(y, verts[-sides][1] + 0.016)      # it falls from the chest, it doesn't cling to the waist
		wide = 0.030 + 0.006 * i / (n - 1)
		for k in range(sides):
			a = 2 * math.pi * k / sides
			verts.append(Vector((0.05 + math.cos(a) * wide, y - math.sin(a) * 0.011, zz)))
	for i in range(n - 1):
		for k in range(sides):
			q = (k + 1) % sides
			faces.append((i * sides + k, i * sides + q, (i + 1) * sides + q, (i + 1) * sides + k))
	faces += [tuple(range(sides))[::-1], tuple(range((n - 1) * sides, n * sides))]
	b.add("ScarfTail", verts, faces, tail, b.cloth)


def stars(b, grid, colour="ffe9a0"):
	rng = np.random.default_rng(5)
	for _ in range(26):
		r, c = rng.integers(2, len(grid) - 1), rng.integers(1, len(grid[0]) - 1)
		x, y, z = grid[r][c]
		k = 1 + 0.008 / max(math.hypot(x, y), 1e-6)
		p = Vector((x * k, y * k, z))
		s = rng.uniform(0.006, 0.013)
		b.solid("Star", colour, lambda: bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=s), lambda v, q=p: b.cloth(q), p, glow=True)


# ---- the wardrobe, let out and taken in ---------------------------------------------------------
# The player's garments (assets/characters/wear/wardrobe.glb, sewn for the witch) refitted to anyone:
# every point moves with its bones from her rest pose to theirs, scaled along each limb by its length
# and across it by its girth, then is held clear of the skin by as much as it was clear of hers.
WEAR = OUT.parent / "wear"
WITCH = {}
ALONG = {"Hips": "C_Spine", "Spine": "C_Chest", "Chest": "C_UpperChest", "UpperChest": "C_Neck", "Neck": "C_Head", "Head": None,
	"Shoulder": "UpperArm", "UpperArm": "LowerArm", "LowerArm": "Hand", "Hand": "Middle1", "UpperLeg": "LowerLeg", "LowerLeg": "Foot", "Foot": None}


def kind_of(bone):
	return bone.split("_")[-1]


def outline(arm, body, keep):
	"""Joints, and per bone how thick the body is round it."""
	world = arm.matrix_world
	joints = {b.name: np.array(world @ b.head_local) for b in arm.data.bones}
	names = {g.index: g.name for g in body.vertex_groups}
	used = sorted({v for p in body.data.polygons if keep(body.material_slots[p.material_index].material.name, p) for v in p.vertices})
	thick = {}
	for v in used:
		vert = body.data.vertices[v]
		if not vert.groups:
			continue
		top = max(vert.groups, key=lambda g: g.weight)
		bone = names[top.group]
		if top.weight < 0.6 or not bone.startswith("J_Bip"):
			continue
		q = np.array(body.matrix_world @ vert.co) - joints[bone]
		arms = kind_of(bone) in ("Shoulder", "UpperArm", "LowerArm", "Hand")
		thick.setdefault(bone, []).append(math.hypot(q[1], q[2]) if arms else math.hypot(q[0], q[1]))
	return joints, {b: float(np.mean(d)) for b, d in thick.items() if len(d) > 12}


def measure_witch():
	bpy.ops.wm.read_factory_settings(use_empty=True)
	bpy.ops.preferences.addon_enable(module="bl_ext.user_default.vrm")
	bpy.ops.import_scene.vrm(filepath=str(OUT.parent / "witch.vrm"))
	arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
	body = bpy.data.objects["Body"]
	P = np.array([body.matrix_world @ v.co for v in body.data.vertices])
	fits = lambda name, p: p.material_index in (0, 5) or (p.material_index == 3 and min(P[v][2] for v in p.vertices) > 0.95)
	WITCH["joints"], WITCH["thick"] = outline(arm, body, fits)
	faces = [tuple(p.vertices) for p in body.data.polygons if fits("", p)]
	WITCH["tree"] = BVHTree.FromPolygons([tuple(q) for q in P], faces)


def outside(tree, q):
	"""How far a point is outside a surface (negative inside), and the way out."""
	at, normal, _, d = tree.find_nearest(q)
	inside = (q - at).dot(normal) < 0 and d < 0.05   # further in than that it is only near an edge
	return -d if inside else d, at, normal


def dyed(picture, first, second):
	key = f"Dye_{picture}_{first}_{second}"
	if key in bpy.data.images:
		return bpy.data.images[key]
	path = WEAR / f"fabric_{'plain' if picture.startswith('own') else picture}.png"
	src = bpy.data.images.load(str(path))
	src.colorspace_settings.name = "Non-Color"
	w, h = src.size
	px = np.empty(w * h * 4, dtype=np.float32)
	src.pixels.foreach_get(px)
	bpy.data.images.remove(src)
	px = px.reshape(-1, 4)
	light, k = px[:, :1].copy(), px[:, 1:2].copy()
	px[:, :3] = np.clip((rgb(first) * (1 - k) + rgb(second) * k) * light, 0, 1)
	new = bpy.data.images.new(key, w, h)
	new.pixels.foreach_set(px.ravel())
	new.pack()
	return new


def cloth_material(role, picture, first, second):
	a, c = {"main": (first, second), "trim": (second, first), "gold": (GOLD, GOLD), "cotton": ("fff3e2", "fff3e2")}.get(role, ("bdf3ff", "bdf3ff"))
	key = f"Wear_{role}_{picture}_{a}_{c}"
	m = bpy.data.materials.get(key)
	if m:
		return m
	m = bpy.data.materials.new(key)
	e = mtoon(m)
	e.enabled = True
	image = dyed(picture, a, c)
	e.pbr_metallic_roughness.base_color_factor = (1, 1, 1, 1)
	e.pbr_metallic_roughness.base_color_texture.index.source = image
	e.extensions.vrmc_materials_mtoon.shade_multiply_texture.index.source = image
	e.extensions.vrmc_materials_mtoon.shade_color_factor = (0.62, 0.56, 0.74)
	e.extensions.vrmc_materials_mtoon.shading_toony_factor = 0.75
	e.extensions.vrmc_materials_mtoon.shading_shift_factor = 0.0
	e.double_sided = True
	if role == "glow":
		e.emissive_factor = linear(rgb(a) * 0.6)
	return m


def undress(b, shoes=False):
	"""Takes off what the sample came in, down to the skin."""
	mesh = b.body.data
	off = {i for i, sl in enumerate(b.body.material_slots) if any(k in sl.material.name for k in ("Tops", "Bottoms", "Accessory") + (("Shoes",) if shoes else ()))}
	bm = bmesh.new()
	bm.from_mesh(mesh)
	bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index in off], context="FACES")
	bm.to_mesh(mesh)
	bm.free()
	skin = lambda name, p: "SKIN" in name
	b.joints, b.thick = outline(b.arm, b.body, skin)
	world = b.body.matrix_world
	P = [world @ v.co for v in mesh.vertices]
	b.skin_faces = [tuple(p.vertices) for p in mesh.polygons if "SKIN" in b.body.material_slots[p.material_index].material.name]
	b.skin = BVHTree.FromPolygons(P, b.skin_faces)
	used = {v for p in mesh.polygons for v in p.vertices}
	b.verts = np.array([P[v] for v in sorted(used)])
	b.garments = []
	b.worn = []
	b.lining = None
	b.booted = shoes


def brawn(b, much=1.0):
	"""Makes the body of somebody who has swung a pick since he was twelve: arms, shoulders, chest and neck."""
	mesh, world = b.body.data, b.body.matrix_world
	back = world.inverted()
	names = {g.index: g.name for g in b.body.vertex_groups}
	at = {n: b.bone(n) for n in names.values() if n in b.arm.data.bones}
	hump = lambda t, mid, wide: math.exp(-((t - mid) / wide) ** 2)
	for v in mesh.vertices:
		q = world @ v.co
		move, total = Vector((0, 0, 0)), 0.0
		for g in v.groups:
			bone = names[g.group]
			total += g.weight
			if bone not in at or not bone.startswith("J_Bip"):
				continue
			kind = kind_of(bone)
			side = bone.split("_")[2]
			o = at[bone]
			if kind in ("UpperArm", "LowerArm", "Shoulder"):
				end = at.get(f"J_Bip_{side}_" + {"UpperArm": "LowerArm", "LowerArm": "Hand", "Shoulder": "UpperArm"}[kind])
				k = min(max((q.x - o.x) / (end.x - o.x), 0), 1)
				off = Vector((0, q.y - o.y, q.z - o.z))
				if kind == "UpperArm":
					grow = 0.26 + 0.30 * hump(k, 0.12, 0.20) + 0.24 * hump(k, 0.55, 0.20) * (1.0 if off.z > 0 or off.y < 0 else 0.7)
				elif kind == "LowerArm":
					grow = 0.10 + 0.34 * hump(k, 0.22, 0.24)
				else:
					grow = 0.20
				move += off * grow * g.weight
			elif kind in ("UpperChest", "Chest"):
				front = max(-(q.y - o.y), 0) > 0.03
				pec = hump(abs(q.x), 0.065, 0.045) * hump(q.z, at["J_Bip_C_UpperChest"].z + 0.075, 0.05) if front else 0.0
				move += (Vector((q.x * 0.10, (q.y - o.y) * 0.08, 0)) + Vector((0, -0.008 * pec, 0))) * g.weight
			elif kind == "Neck":
				move += Vector((q.x * 0.22, (q.y - o.y) * 0.16, 0)) * g.weight
			elif kind in ("UpperLeg", "LowerLeg"):
				move += Vector(((q.x - o.x) * 0.08, (q.y - o.y) * 0.08, 0)) * g.weight
		if total:
			v.co = back @ (q + move * (much / total))
	mesh.update()
	b.verts = np.array([world @ v.co for v in mesh.vertices])


# The grown men. Their clothes are cut on the witch, and the samples under them are slight.
MEN = ("Marlow", "Vesper", "Barnaby", "Fennick", "Orin", "Kito", "Garrick", "Rowan", "Alaric", "Osbert", "Hollis", "Tavren", "Corwin", "Pell", "Folk_C", "Folk_D")


def manly(b, objects):
	"""A handsome leading man, tall and neat: broad above, slim at the waist and hip, straight in the leg. Everything they wear and the skin under it is
	bent by the same rule, by where it is, so nothing comes through anything else."""
	ease = lambda x, lo, hi: (lambda t: t * t * (3 - 2 * t))(min(max((x - lo) / (hi - lo), 0.0), 1.0))

	def along(z, marks):
		if z <= marks[0][0]:
			return marks[0][1]
		for (z0, k0), (z1, k1) in zip(marks, marks[1:]):
			if z <= z1:
				return k0 + (k1 - k0) * ease(z, z0, z1)
		return marks[-1][1]

	at = lambda n: b.bone("J_Bip_" + n)
	hip, knee, ankle = at("L_UpperLeg"), at("L_LowerLeg"), at("L_Foot")
	hips, chest, arm, neck, hand, elbow = at("C_Hips"), at("C_UpperChest"), at("L_UpperArm"), at("C_Neck"), at("L_Hand"), at("L_LowerArm")
	thigh, shin = hip.z - knee.z, knee.z - ankle.z
	leg = [(0.0, 1.05), (ankle.z, 1.06), (ankle.z + shin * 0.55, 1.05), (knee.z - shin * 0.34, 0.97), (knee.z - shin * 0.20, 0.90), (knee.z - shin * 0.02, 0.93), (knee.z + thigh * 0.18, 1.02), (knee.z + thigh * 0.50, 0.93), (hip.z - thigh * 0.18, 0.84), (hip.z, 0.86)]
	wide = [(hip.z - 0.05, 0.88), (hips.z, 0.92), (hips.z + (chest.z - hips.z) * 0.42, 1.10), (chest.z, 1.11), (arm.z - 0.03, 1.13), (arm.z + 0.05, 1.08)]
	deep = [(hips.z, 0.92), (hips.z + (chest.z - hips.z) * 0.42, 0.97), (chest.z + 0.03, 1.09), (arm.z + 0.03, 1.05)]
	middle = lambda z: hips.y + (chest.y - hips.y) * min(max((z - hips.z) / (chest.z - hips.z), 0), 1)
	# The front is not hers made smaller: what he has on is laid flat from the belt up to the collarbones, with a man's chest in it.
	low_z, high_z = hips.z + (chest.z - hips.z) * 0.30, arm.z - 0.005
	rows, cols = 25, 17
	reach = arm.x * 0.96
	tops = [g for g, n in zip(b.garments, b.worn) if n.startswith("top_") or n == "bodice"]
	every, faces = [], []
	for vs, polys in tops:
		k = len(every)
		every += vs
		faces += [tuple(k + i for i in p) for p in polys]
	cloth = BVHTree.FromPolygons(every, faces)
	depth = np.full((rows, cols), np.nan)
	for i in range(rows):
		z = low_z + (high_z - low_z) * i / (rows - 1)
		for j in range(cols):
			hits = [cloth.ray_cast(Vector((s * reach * j / (cols - 1), -1.0, z)), Vector((0, 1, 0)))[0] for s in (1, -1)]
			hits = [middle(z) - h.y for h in hits if h is not None and h.y < middle(z)]
			if hits:
				depth[i, j] = max(hits)
	for i in range(rows):
		good = ~np.isnan(depth[i])
		depth[i] = np.interp(np.arange(cols), np.arange(cols)[good], depth[i][good]) if good.any() else 0.08
	for _ in range(2):
		p = np.pad(depth, 1, mode="edge")
		depth = (p[1:-1, 1:-1] * 2 + p[:-2, 1:-1] + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:]) / 6
	flat = np.zeros((rows, cols))
	for i in range(rows):
		t = i / (rows - 1)
		for j in range(cols):
			u = j / (cols - 1)
			line = depth[0, j] * (1 - t) + depth[-1, j] * t
			pecs = 0.010 * math.exp(-((t - 0.70) / 0.20) ** 2) * math.exp(-((u - 0.42) / 0.34) ** 2)
			flat[i, j] = max(depth[i, j] - line - pecs, 0.0)

	def front(q):
		i = min(max((q.z - low_z) / (high_z - low_z), 0), 1) * (rows - 1)
		j = min(abs(q.x) / reach, 1) * (cols - 1)
		i0, j0 = min(int(i), rows - 2), min(int(j), cols - 2)
		di, dj = i - i0, j - j0
		over = lambda g: (g[i0, j0] * (1 - di) + g[i0 + 1, j0] * di) * (1 - dj) + (g[i0, j0 + 1] * (1 - di) + g[i0 + 1, j0 + 1] * di) * dj
		out = max(middle(q.z) - q.y, 1e-4)
		return 1 - over(flat) * min(out / (over(depth) * 0.75), 1) / out   # what lies on top of something stays as far off it as it was

	# The waist sits lower: jacket hem, belt and trouser top all come down together, and the seat with them.
	drop = lambda z: 0.080 * min(1.0 - ease(z, hips.z + (chest.z - hips.z) * 0.30, chest.z), ease(z, knee.z + thigh * 0.45, hip.z - 0.02))
	for o in objects:
		world, back = o.matrix_world, o.matrix_world.inverted()
		for v in o.data.vertices:
			q = world @ v.co
			side = 1 if q.x >= 0 else -1
			out = abs(q.x)
			new = q.copy()
			if out > arm.x * 0.98 and q.z > hips.z + 0.15:   # the arms, held straight out: stouter toward the hand
				k = 1.0 + 0.10 * ease(out, elbow.x * 0.9, elbow.x + 0.08) + 0.02 * ease(out, hand.x - 0.02, hand.x + 0.03)
				t = min(max((out - arm.x) / (hand.x - arm.x), 0), 1)
				axis = arm.lerp(hand, t)
				new.y, new.z = axis.y + (q.y - axis.y) * k, axis.z + (q.z - axis.z) * k
			elif q.z < neck.z + 0.02:
				low = 1.0 - ease(q.z, hip.z - 0.12, hip.z + 0.02)   # 1 in the legs, 0 in the trunk
				t = min(max((hip.z - q.z) / (hip.z - knee.z), 0), 1)
				axis = hip.lerp(knee, t) if q.z > knee.z else knee.lerp(ankle, min(max((knee.z - q.z) / shin, 0), 1))
				k = along(q.z, leg)
				limb = Vector((side * (axis.x + (out - axis.x) * k), axis.y + (q.y - axis.y) * k, q.z))
				if out < 0.02:   # where the legs meet stays where it is
					limb.x = q.x
				near = 1.0 - ease(out, arm.x * 0.80, arm.x * 1.02) if q.z > chest.z else 1.0
				m = middle(q.z)
				trunk = Vector((q.x * (1 + (along(q.z, wide) - 1) * near), m + (q.y - m) * (1 + ((front(q) if q.y < m else along(q.z, deep)) - 1) * near), q.z))
				new = trunk.lerp(limb, low)
			elif q.z < neck.z + 0.10 and out < 0.09:   # the neck
				k = 1.0 + 0.10 * (1.0 - ease(q.z, neck.z + 0.03, neck.z + 0.09))
				new.x, new.y = q.x * k, neck.y + (q.y - neck.y) * k
			if out < arm.x * 1.02 or q.z < hips.z + 0.15:
				new.z -= drop(q.z)
			v.co = back @ new
		o.data.update()


def fit_of(b, bone):
	"""Scale of a bone's flesh, theirs over hers, as x, y, z."""
	W = WITCH
	side = bone.split("_")[2]
	kind = kind_of(bone)
	nxt = ALONG.get(kind)
	long = 1.0
	if nxt:
		other = "J_Bip_" + (nxt if nxt.startswith("C_") else f"{side}_{nxt}")
		if other in b.joints and other in W["joints"]:
			long = np.linalg.norm(b.joints[other] - b.joints[bone]) / max(np.linalg.norm(W["joints"][other] - W["joints"][bone]), 1e-4)
	if kind == "UpperChest":   # up to the shoulders, not the neck: necks differ
		rise = lambda j: j["J_Bip_L_UpperArm"][2] - j[bone][2]
		long = rise(b.joints) / rise(W["joints"])
	if kind in ("UpperChest", "Chest", "Spine", "Hips", "Neck"):
		long = min(max(long, 0.8), 1.3)
	girth = b.thick.get(bone, 1) / W["thick"][bone] if bone in b.thick and bone in W["thick"] else 1.0
	girth = min(max(girth, 0.75), 1.5)
	if kind in ("Shoulder", "UpperArm", "LowerArm", "Hand"):
		return np.array([long, girth, girth])
	return np.array([girth, girth, long])


def wear(b, *pieces):
	"""Puts garments on: (piece, colour, second colour), innermost first."""
	if not hasattr(b, "rack"):
		before = set(bpy.data.objects)
		bpy.ops.import_scene.gltf(filepath=str(WEAR / "wardrobe.glb"))
		b.rack = [o for o in bpy.data.objects if o not in before]
		b.scale_of = {}
	for name, first, second in pieces:
		if name == "feet_boots" and getattr(b, "man", False):   # tall boots of one leather, no coloured cuff
			second = first
		src = next(o for o in b.rack if o.type == "MESH" and o.name.split(".")[0] == name)
		groups = {g.index: g.name for g in src.vertex_groups}
		world = src.matrix_world
		verts, weights, clear = [], [], []
		for v in src.data.vertices:
			q = np.array(world @ v.co)
			w = {}
			for g in v.groups:
				bone = groups[g.group]
				if "Bust" in bone:      # what lies on the chest stays with it
					w["J_Bip_C_UpperChest"] = w.get("J_Bip_C_UpperChest", 0) + g.weight
				elif bone.startswith("J_Sec"):   # the witch's skirt bones: their thighs carry it instead
					w["J_Bip_C_Hips"] = w.get("J_Bip_C_Hips", 0) + g.weight * 0.4
					bone = f"J_Bip_{bone.split('_')[2]}_UpperLeg"
					w[bone] = w.get(bone, 0) + g.weight * 0.6
				else:
					w[bone] = w.get(bone, 0) + g.weight
			# The front of a waistcoat belongs to the chest. An arm that swings may only take what is by the armhole.
			reach = abs(WITCH["joints"]["J_Bip_L_UpperArm"][0])
			keep = min(max((abs(q[0]) - reach * 0.66) / (reach * 0.30), 0), 1) if q[2] > WITCH["joints"]["J_Bip_C_Spine"][2] else 1
			if keep < 1 and abs(q[0]) < reach:
				given = 0
				for bone in [k for k in w if kind_of(k) in ("UpperArm", "LowerArm", "Hand")]:
					given += w[bone] * (1 - keep)
					w[bone] *= keep
				w["J_Bip_C_UpperChest"] = w.get("J_Bip_C_UpperChest", 0) + given
			total = sum(w.values()) or 1
			out = np.zeros(3)
			for bone, k in w.items():
				if bone not in b.scale_of:
					b.scale_of[bone] = fit_of(b, bone)
				off, by = q - WITCH["joints"][bone], b.scale_of[bone]
				across = [1, 2] if kind_of(bone) in ("Shoulder", "UpperArm", "LowerArm", "Hand") else [0, 1]
				wide = np.linalg.norm(off[across])
				moved = off * by
				if wide > 1e-4:   # stout limbs push loose cloth out by as much as they are stouter, no more
					grown = wide + (by[across[0]] - 1) * min(wide, WITCH["thick"].get(bone, 0.1) * 1.25)
					moved[across] = off[across] * grown / wide
				out += (b.joints[bone] + moved) * (k / total)
			if abs(q[0]) < 0.004:   # the middle seam stays in the middle
				out[0] = q[0]
			verts.append(Vector(out))
			weights.append(w)
			d, _, _ = outside(WITCH["tree"], Vector(q))
			clear.append(min(max(d * 0.6, 0.004), 0.014))
		near = [[] for _ in verts]
		for e in src.data.edges:
			near[e.vertices[0]].append(e.vertices[1])
			near[e.vertices[1]].append(e.vertices[0])
		for turn in range(3):   # out of the skin, then ease the cloth round what moved
			push = []
			for q, gap in zip(verts, clear):
				d, at, normal = outside(b.skin, q)
				move = (at + normal * gap - q) if d < gap else Vector((0, 0, 0))
				if b.lining and name != "bodice":
					d, at, normal = outside(b.lining, q + move)
					if d < 0.005:
						move = at + normal * 0.005 - q
				push.append(move)
			if turn < 2:
				push = [(p * 2 + sum((push[j] for j in near[i]), Vector((0, 0, 0)))) / (2 + len(near[i])) if p.length < 0.001 and near[i] else p for i, p in enumerate(push)]
			verts = [q + p for q, p in zip(verts, push)]
		kept = list(src.data.polygons)
		if name == "legs_breeches" and getattr(b, "man", False):   # plain trousers, no gilt buttons down the side
			gilt = {i for i, sl in enumerate(src.material_slots) if sl.material.name.startswith("gold")}
			kept = [p for p in kept if p.material_index not in gilt]
		if not getattr(b, "sleeves", True):   # cut off at the shoulder
			arm = lambda i: sum(k for bone, k in weights[i].items() if kind_of(bone) in ("UpperArm", "LowerArm", "Hand")) / (sum(weights[i].values()) or 1)
			bare = [arm(i) > 0.16 for i in range(len(verts))]
			near_arm = [sum(k for bone, k in w.items() if kind_of(bone) in ("UpperArm", "LowerArm", "Hand", "Shoulder")) / (sum(w.values()) or 1) > 0.16 for w in weights]
			cotton = {i for i, sl in enumerate(src.material_slots) if sl.material.name.startswith("cotton")}
			kept = [p for p in kept if not any(bare[i] for i in p.vertices) and not (name != "bodice" and p.material_index in cotton and any(near_arm[i] for i in p.vertices))]
		if getattr(b, "rolled", None) and (name == "bodice" or name.startswith("top_")):   # turned up to the elbow, and the turn-up sits there
			for s in (-1, 1):
				upper, elbow = b.bone(f"J_Bip_{'L' if s > 0 else 'R'}_UpperArm"), b.bone(f"J_Bip_{'L' if s > 0 else 'R'}_LowerArm")
				end = abs(elbow.x) - 0.012
				kept = [p for p in kept if s * sum(verts[i].x for i in p.vertices) / len(p.vertices) < end]
				ring = [q for q in verts if end - 0.035 < s * q.x < end + 0.005 and q.z > elbow.z - 0.12]
				if ring and name != "bodice":
					r = float(np.percentile([math.hypot(q.y - elbow.y, q.z - elbow.z) for q in ring], 70))
					for k, (dx, more) in enumerate(((-0.030, 0.002), (-0.016, 0.005), (-0.002, 0.003))):
						b.tube("TurnUp", b.rolled, [(s * (end + dx), elbow.y + math.sin(a) * (r + more), elbow.z + math.cos(a) * (r + more)) for a in (2 * math.pi * i / 24 for i in range(24))], 0.0115, f"J_Bip_{'L' if s > 0 else 'R'}_UpperArm", closed=True)
		mesh = bpy.data.meshes.new(name)
		mesh.from_pydata([tuple(v) for v in verts], [], [tuple(p.vertices) for p in kept])
		o = bpy.data.objects.new(name, mesh)
		bpy.context.scene.collection.objects.link(o)
		for sl in src.material_slots:
			role, picture = sl.material.name.split(".")[0].split(":")
			mesh.materials.append(cloth_material(role, picture, first, second))
		layer = mesh.uv_layers.new(name="UVMap")
		old = src.data.uv_layers.active.data
		for p, was in zip(mesh.polygons, kept):
			p.material_index = was.material_index
			p.use_smooth = True
			for i, j in zip(p.loop_indices, was.loop_indices):
				layer.data[i].uv = old[j].uv
		for i, w in enumerate(weights):
			top = sorted(w.items(), key=lambda e: -e[1])[:4]
			s = sum(x for _, x in top)
			for bone, x in top:
				g = o.vertex_groups.get(bone) or o.vertex_groups.new(name=bone)
				g.add([i], x / s, "REPLACE")
		if name == "bodice" and getattr(b, "back", None):   # a waistcoat is all one cloth behind, and its edge in front is cut straight
			mesh.materials.append(cloth_material("main", "plain", b.back, b.back))
			bm = bmesh.new()
			bm.from_mesh(mesh)
			for side in (1, -1):
				bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(side * 0.062, 0, 0), plane_no=(1, 0, 0), dist=0.0004)
			behind = b.bone("J_Bip_C_UpperChest").y - 0.01
			for p in bm.faces:
				at = p.calc_center_median()
				if at.y > behind or abs(at.x) > 0.062:
					p.material_index = len(mesh.materials) - 1
			bm.to_mesh(mesh)
			bm.free()
			verts = [v.co.copy() for v in mesh.vertices]
		b.gear.append(o)
		if name == "bodice":
			b.lining = BVHTree.FromPolygons(verts, [tuple(p.vertices) for p in mesh.polygons])
		b.garments.append((verts, [tuple(p.vertices) for p in mesh.polygons]))
		b.worn.append(name)
		b.verts = np.vstack([b.verts, np.array(verts)])


def stockings(b, colour, top=0.0, stripe=None):
	"""Colours the legs below `top` (default: mid-thigh) as stockings."""
	knee, hip = b.bone("J_Bip_L_LowerLeg").z, b.bone("J_Bip_L_UpperLeg").z
	top = top or knee + (hip - knee) * 0.45
	mesh = b.body.data
	world = b.body.matrix_world
	b.body.data.materials.append(cloth_material("main", "plain", colour, colour))
	n = len(b.body.material_slots) - 1
	if stripe:
		b.body.data.materials.append(cloth_material("main", "plain", stripe, stripe))
	for p in mesh.polygons:
		if "SKIN" not in b.body.material_slots[p.material_index].material.name:
			continue
		z = sum((world @ mesh.vertices[v].co).z for v in p.vertices) / len(p.vertices)
		x = abs((world @ mesh.vertices[p.vertices[0]].co).x)
		if z < top and x < 0.3:
			p.material_index = n + (1 if stripe and int(z / 0.055) % 2 else 0)


def beneath(cloth, q, reach):
	"""Whether cloth lies flat against q on either side of it, and not merely ends nearby."""
	at, normal, _, d = cloth.find_nearest(q, reach)
	return at is not None and (d < 0.002 or abs((q - at).normalized().dot(normal)) > 0.92)


def tuck_lining(b):
	"""The bodice goes too wherever something is worn over it."""
	bell = next((o for o in b.gear if o.name.split(".")[0] == "top_bell"), None)
	if bell:   # a dress with a capelet of its own: what that hides goes, or draws in well under it
		tree = BVHTree.FromPolygons([v.co.copy() for v in bell.data.vertices], [tuple(p.vertices) for p in bell.data.polygons])
		for o in b.gear:
			if o.name.split(".")[0] not in ("top_bell", "bodice"):
				continue
			bm = bmesh.new()
			bm.from_mesh(o.data)
			hidden = set()
			for v in bm.verts:
				out = Vector((v.co.x, v.co.y, 0)).normalized()
				at = tree.ray_cast(v.co + out * 0.012, out, 0.14)[0]
				if abs(v.co.x) < abs(b.bone("J_Bip_L_UpperArm").x) and v.co.z < b.bone("J_Bip_L_UpperArm").z - 0.03 and at is not None:
					hidden.add(v.index)
			edge = {e.other_vert(v).index for v in bm.verts if v.index in hidden for e in v.link_edges} - hidden
			for v in bm.verts:
				if v.index in hidden or (v.index in edge and v.co.z < b.bone("J_Bip_C_UpperChest").z + 0.02):
					v.co -= Vector((v.co.x, v.co.y, 0)).normalized() * (0.045 if v.index in hidden else 0.022)
			bmesh.ops.delete(bm, geom=[f for f in bm.faces if all(v.index in hidden for v in f.verts)], context="FACES")
			bm.to_mesh(o.data)
			bm.free()
	lining = next((o for o in b.gear if o.name.split(".")[0] == "bodice"), None)
	if lining is None:
		return
	every, faces = [], []
	for (verts, polys), name in zip(b.garments, b.worn):
		if name != "bodice":
			k = len(every)
			every += verts
			faces += [tuple(k + i for i in f) for f in polys]
	if not faces:
		return
	cloth = BVHTree.FromPolygons(every, faces)
	bm = bmesh.new()
	bm.from_mesh(lining.data)
	rim = {v.index for v in bm.verts if not beneath(cloth, v.co, 0.035)}
	rim |= {e.other_vert(v).index for v in bm.verts if v.index in rim for e in v.link_edges}
	bmesh.ops.delete(bm, geom=[f for f in bm.faces if all(v.index not in rim for v in f.verts)], context="FACES")
	bm.to_mesh(lining.data)
	bm.free()


def go_with(b, names, gap=0.014):
	"""Lays what is worn over a skirt on top of it and has it move just as the skirt does."""
	skirt = next((o for o in b.gear if o.name.startswith("skirt")), None)
	if skirt is None:   # over breeches: each half goes with its own thigh
		hips, knee = b.bone("J_Bip_C_Hips").z, b.bone("J_Bip_L_LowerLeg").z
		left = math.copysign(1, b.bone("J_Bip_L_UpperLeg").x)
		for o in b.gear:
			if o.name.split(".")[0] not in names:
				continue
			o.vertex_groups.clear()
			for v in o.data.vertices:
				leg = min(max((hips + 0.02 - v.co.z) / (hips - knee) * 2.4, 0), 1)
				side = min(max(0.5 + v.co.x * left / 0.16, 0), 1)
				v.co.y -= 0.012 * leg
				for bone, x in (("J_Bip_C_Hips", 1 - leg), ("J_Bip_L_UpperLeg", leg * side), ("J_Bip_R_UpperLeg", leg * (1 - side))):
					if x > 0:
						(o.vertex_groups.get(bone) or o.vertex_groups.new(name=bone)).add([v.index], x, "REPLACE")
		return
	mesh = skirt.data
	polys = [tuple(p.vertices) for p in mesh.polygons]
	tree = BVHTree.FromPolygons([v.co.copy() for v in mesh.vertices], polys)
	called = {g.index: g.name for g in skirt.vertex_groups}
	for o in b.gear:
		if o.name.split(".")[0] not in names:
			continue
		o.vertex_groups.clear()
		for v in o.data.vertices:
			at, normal, face, _ = tree.find_nearest(v.co)
			out = Vector((at.x, at.y, 0)).normalized()
			if normal.dot(out) < 0:
				normal = -normal
			lift = (v.co - at).dot(normal)
			if lift < gap:
				v.co += normal * (gap - lift)
			pull = {}
			for i in polys[face]:
				near = 1 / ((mesh.vertices[i].co - at).length + 1e-4)
				for g in mesh.vertices[i].groups:
					pull[called[g.group]] = pull.get(called[g.group], 0) + g.weight * near
			top = sorted(pull.items(), key=lambda e: -e[1])[:4]
			s = sum(x for _, x in top)
			for bone, x in top:
				(o.vertex_groups.get(bone) or o.vertex_groups.new(name=bone)).add([v.index], x / s, "REPLACE")


def tuck(b):
	"""Drops the skin nobody will see, so it can never show through."""
	every, faces = [], []
	for verts, polys in b.garments:
		k = len(every)
		every += verts
		faces += [tuple(k + i for i in f) for f in polys]
	if not faces:
		return
	cloth = BVHTree.FromPolygons(every, faces)
	mesh = b.body.data
	world = b.body.matrix_world
	turn = world.to_3x3()
	covered, bare = set(), set()
	names = {g.index: g.name for g in b.body.vertex_groups}
	for v in mesh.vertices:
		if not getattr(b, "sleeves", True) and sum(g.weight for g in v.groups if any(k in names[g.group] for k in ("UpperArm", "LowerArm", "Shoulder"))) > 0.12:
			bare.add(v.index)
			continue
		q, n = world @ v.co, (turn @ v.normal).normalized()
		if cloth.ray_cast(q - n * 0.004, n, 0.055)[0] is not None or beneath(cloth, q, 0.03):
			covered.add(v.index)
	bm = bmesh.new()
	bm.from_mesh(mesh)
	bm.verts.ensure_lookup_table()
	rim = {v.index for v in bm.verts if v.index not in covered}
	for _ in range(2):
		rim |= {e.other_vert(v).index for v in bm.verts if v.index in rim for e in v.link_edges}
	# Under a bodice there is no telling how the chest will bend: everything below the collar goes.
	arm, hips = b.bone("J_Bip_L_UpperArm"), b.bone("J_Bip_C_Hips").z
	if "bodice" in b.worn:
		for v in bm.verts:
			q = world @ v.co
			if v.index not in bare and abs(q.x) < abs(arm.x) * 1.05 and hips < q.z < arm.z + 0.02 and (cloth.find_nearest(q, 0.06)[0] is not None if q.z < arm.z - 0.035 else beneath(cloth, q, 0.045)):
				rim.discard(v.index)
	gone = [f for f in bm.faces if all(v.index not in rim for v in f.verts) and "Shoes" not in b.body.material_slots[f.material_index].material.name]
	if b.booted:   # her boots, their feet: the feet stay home
		ankle = b.bone("J_Bip_L_Foot").z + 0.02
		gone = list(set(gone) | {f for f in bm.faces if max((world @ v.co).z for v in f.verts) < ankle})
	bmesh.ops.delete(bm, geom=gone, context="FACES")
	bm.to_mesh(mesh)
	bm.free()


LONG = ("skirt_long", "skirt_gown", "skirt_train", "skirt_stars")


def under_hem(b):
	"""Below a long skirt only her feet are ever seen, and what isn't there can't step through the cloth."""
	cloth = [o for o in b.gear if o.name.split(".")[0] in LONG]
	if not cloth:
		return
	hem = min((o.matrix_world @ v.co).z for o in cloth for v in o.data.vertices)
	hips = b.bone("J_Bip_C_Hips").z
	for o in [b.body] + [o for o in b.gear if o.name.startswith("feet")]:
		bm = bmesh.new()
		bm.from_mesh(o.data)
		points = {v.index: o.matrix_world @ v.co for v in bm.verts}
		gone = [f for f in bm.faces if all(hem + 0.07 < points[v.index].z < hips - 0.12 and abs(points[v.index].x) < 0.28 for v in f.verts)]
		bmesh.ops.delete(bm, geom=gone, context="FACES")
		bm.to_mesh(o.data)
		bm.free()
		print("UNDER", o.name, round(hem, 3), len(gone))


# ---- people -----------------------------------------------------------------------------------

def lute(b, wood="b9753c", dark="4a2f22"):
	z = b.bone("J_Bip_C_UpperChest").z - 0.04
	y = b.radius(math.pi, z, 0.05) + 0.055
	tilt = (0, 0.6, 0)
	b.solid("LuteBowl", wood, lambda: bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=1), "J_Bip_C_UpperChest", (-0.05, y, z - 0.07), tilt, (0.105, 0.05, 0.14))
	b.solid("LuteFace", "f0d9a8", lambda: bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=1, depth=0.02), "J_Bip_C_UpperChest", (-0.05, y + 0.035, z - 0.07), (math.pi / 2, 0, 0), (0.08, 0.11, 1))
	b.solid("LuteHole", dark, lambda: bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.026, depth=0.026), "J_Bip_C_UpperChest", (-0.045, y + 0.036, z - 0.05), (math.pi / 2, 0, 0))
	b.tube("LuteNeck", dark, [(0.01, y + 0.01, z + 0.03), (0.17, y + 0.005, z + 0.27)], 0.014, "J_Bip_C_UpperChest")
	b.solid("LuteHead", wood, lambda: bpy.ops.mesh.primitive_cube_add(size=1), "J_Bip_C_UpperChest", (0.185, y + 0.02, z + 0.295), (0.4, 0.6, 0), (0.05, 0.018, 0.07))
	b.tube("LuteStrap", dark, [(math.sin(a) * (b.radius(a, z + 0.02 + 0.09 * math.sin(a), 0.02) + 0.012), -math.cos(a) * (b.radius(a, z + 0.02 + 0.09 * math.sin(a), 0.02) + 0.012), z + 0.02 + 0.09 * math.sin(a)) for a in np.linspace(-1.5, 1.5, 14)], 0.009, "J_Bip_C_UpperChest")


def scrolls(b):
	z = b.bone("J_Bip_C_UpperChest").z - 0.05
	y = b.radius(math.pi, z, 0.06) + 0.05
	for i, colour in enumerate(("f3e3bd", "e8cf9a", "f7ecd2")):
		b.solid("Scroll", colour, lambda: bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=0.026, depth=0.4), "J_Bip_C_UpperChest", ((i - 1) * 0.05, y + 0.012 * (i % 2), z + 0.03 * i), (0, 0.25, 0))
		b.solid("Ribbon", "c8503f", lambda: bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=0.0285, depth=0.03), "J_Bip_C_UpperChest", ((i - 1) * 0.05, y + 0.012 * (i % 2), z + 0.03 * i), (0, 0.25, 0))
	belt(b, "6b4a32", GOLD, z, 0.035, 0.018)


def outfit(b, top, tops, bottom, bottoms, *more, socks=None, stripe=None, boots=None, strong=0.0, sleeves=True, shirt=None):
	"""A top, a bottom (each a piece and its two colours) and whatever goes over them."""
	if strong:
		brawn(b, strong)
	b.sleeves = sleeves
	b.back = tops[0] if shirt else None
	undress(b, bool(boots))
	if boots:
		more = (("feet_boots", *boots), *more)
	if socks:
		stockings(b, socks, stripe=stripe)
	whole = any(k in top for k in ("shirt", "tunic", "robe"))
	under = shirt or (tops[0] if whole else "fff3e2" if "tails" in top else tops[1])
	if bottom:
		wear(b, (bottom, *bottoms))
	wear(b, ("bodice", under, under), (top, *tops), *more)


def isolde(b):
	outfit(b, "top_robe", ("2f4a86", GOLD), None, None, ("cape_short", "7a2f55", GOLD))
	chain(b)
	circlet(b)
	elder(b, "b98a80", "f0eef6")


def moira(b):
	outfit(b, "top_coat_legs", ("5b3468", "f3dfe8"), "skirt_long", ("2f5f66", "f0c9d8"))
	chain(b, GOLD, "ffd98a")
	elder(b, "b98a80", "f0dde6")


def barnaby(b):
	outfit(b, "top_vest", ("6e3222", "4a2018"), "legs_breeches", ("5a4636", "8a5a3c"), boots=("4a3426", "7a5236"), strong=0.7, shirt="f2e6cf")
	collar(b, "5f7a3a", 0.024, 0.012)
	whiskers(b, "6b3f26")


def sorrel(b):
	outfit(b, "top_tunic_slim", ("6f9a63", "f2e2b0"), "legs_balloon", ("7a5a40", "d9b56a"), ("cape_leaves", "7fae5a", "4f7a4a"))
	pouch(b, "9a6a42", 1)
	pouch(b, "9a6a42", -1)


def fennick(b):
	outfit(b, "top_bib", ("7a5236", "f0b04a"), "legs_breeches", ("6a4a38", "c98a4a"), ("extra_belt", "4a3426", "8fe0d8"), boots=("4a3426", "c98a4a"))
	scarf(b, "3f8f8a", "3f8f8a")
	goggles(b)


def thessaly(b):
	outfit(b, "top_shirt", ("e6dcf6", "5c4280"), "skirt_long", ("5c4280", "c9b6ff"), ("cape_short", "3a2a56", GOLD))
	glasses(b, GOLD)


def orin(b):
	outfit(b, "top_vest", ("27315f", "18204a"), "legs_breeches", ("23284a", "18204a"), ("cape_short", "1d2450", "8f9cc8"), boots=("2a2438", "3a4270"), strong=0.4, shirt="dfe4f4")
	scarf(b, "44528f", "44528f")
	glasses(b, "cfd6e8", 0.031)


def nettie(b):
	outfit(b, "top_puff", ("d98a3a", "fff2d0"), "skirt_tiers", ("4f9a9a", "ffd98a"), socks="fff2d0", stripe="c8503f", boots=("7a4a32", "c8503f"))
	kerchief(b, "c8503f", "ffe08a")
	wear(b, ("extra_satchel", "6b4a32", "4f9a9a"))


def zahra(b):
	outfit(b, "top_kebaya_legs", ("a8324a", GOLD), "legs_balloon", ("1f6f78", GOLD), ("cape_short", "1f6f78", GOLD))
	chain(b, GOLD, "ff9a3c", 0.10)
	kerchief(b, "1f6f78", GOLD)
	e = b.eyes()
	for s in (-1, 1):
		b.solid("Earring", GOLD, lambda: bpy.ops.mesh.primitive_torus_add(major_radius=0.014, minor_radius=0.0025), "J_Bip_C_Head", (s * 0.082, b.bone("J_Bip_C_Head").y - 0.005, e.z - 0.055), (0, math.pi / 2, 0))


def kito(b):
	outfit(b, "top_vest", ("8a4a2e", "5a2e1c"), "legs_breeches", ("5a4c3a", "3a2f24"), boots=("4a3424", "7a4a30"), strong=0.3, shirt="efe3c4")
	scarf(b, "c8503f", "c8503f")
	scrolls(b)


def lumi(b):
	outfit(b, "top_bell", ("6f5fd0", "ffe9a0"), "skirt_petals", ("ff9cc6", "6f5fd0"), socks="efe6ff", boots=("4b3f9a", "ffe9a0"))
	lute(b)


def pim(b):
	outfit(b, "top_shirt", ("fff4e0", "e58a5a"), "skirt_long", ("f0a878", "fff4e0"))
	apron(b, "fff8ea", "e58a5a", b.bone("J_Bip_L_LowerLeg").z + 0.02, False)


def marlow(b):
	outfit(b, "top_vest", ("3f5a38", "2a3f28"), "legs_breeches", ("5a4433", "3a2a20"), ("cape_short", "6a4630", "4a3020"), boots=("4a3424", "6a4630"), strong=0.4, shirt="efe2c8")
	scarf(b, "c98a3a", "c98a3a")
	pouch(b, "8a5a3c", 1, b.bone("J_Bip_C_Hips").z + 0.01)


def vesper(b):
	outfit(b, "top_vest", ("262b4e", "1a1f3a"), "legs_breeches", ("2f3348", "1f2336"), ("extra_belt", "1f2336", "b8964a"), boots=("20233f", "b8964a"), strong=0.5, shirt="e6e8f0")
	scarf(b, "e8e2d2", "e8e2d2")


def wren(b):
	outfit(b, "top_puff", ("d987a8", "fff4e0"), "skirt_train", ("8a4a6a", "f6cfdc"), ("extra_bow", "d987a8", GOLD), socks="fff0e4", boots=("6a3a52", "f6cfdc"))


def odile(b):
	outfit(b, "top_bell", ("8a3f66", "f6d9a8"), "skirt_stars", ("5f3a6a", "f6d9a8"), socks="6a4470", boots=("4a2a44", "f6d9a8"))
	scarf(b, "f2c75c", "f2c75c")


def juniper(b):
	outfit(b, "top_bib", ("7fa35a", "fff0dc"), "skirt_long", ("a9c97a", "fff4d8"))
	pouch(b, "9a6a42", 1)


def bramble(b):
	outfit(b, "top_shirt", ("fbeedd", "8a3f5a"), "skirt_gown", ("a8506a", "f3d9c0"))
	apron(b, "fff8ea", "c96a7a", b.bone("J_Bip_L_LowerLeg").z + 0.02, False)
	elder(b, "b98a80", "f3ece6")
	kerchief(b, "c96a7a", "fff4e0")


def garrick(b):
	outfit(b, "top_vest", ("4a3a34", "5c483d"), "legs_breeches", ("4a4448", "2f2a2e"), ("extra_belt", "3a2a24", "ff9a4d"), boots=("2f2624", "6a5040"), strong=1.0, sleeves=False)
	collar(b, "8a3a2c", 0.024, 0.012)
	stubble(b, "211c1e", 1.0, 0.055)
	sweep(b, 0.42)
	for s in (-1, 1):   # leather over the shoulders, from the days when he carried the timbers
		arm = f"J_Bip_{'L' if s > 0 else 'R'}_UpperArm"
		at = b.bone(arm)
		b.solid("Leather", "5a3b2a", lambda: bpy.ops.mesh.primitive_uv_sphere_add(segments=22, ring_count=12, radius=1), arm, (at.x + s * 0.006, at.y, at.z + 0.006), (0, s * 0.35, 0), (0.066, 0.078, 0.066))
		b.solid("Strap", "3a2a24", lambda: bpy.ops.mesh.primitive_torus_add(major_radius=0.066, minor_radius=0.008, major_segments=24, minor_segments=8), arm, (at.x + s * 0.050, at.y, at.z - 0.004), (0, math.pi / 2, 0))


def rowan(b):
	outfit(b, "top_vest", ("7a2f3a", "4a1c26"), "legs_breeches", ("3a3444", "2a2530"), ("extra_belt", "2a2530", GOLD), boots=("2a2530", "7a2f3a"), strong=0.7, shirt="d8cdbd")
	scarf(b, "2f3a5c", "2f3a5c")
	for s in (-1, 1):   # the captain's shoulder plates
		at = b.bone(f"J_Bip_{'L' if s > 0 else 'R'}_UpperArm")
		for k in range(2):
			b.solid("Plate", "aeb6c8", lambda: bpy.ops.mesh.primitive_uv_sphere_add(segments=18, ring_count=10, radius=1), f"J_Bip_{'L' if s > 0 else 'R'}_UpperArm", (at.x + s * (0.012 + 0.045 * k), at.y, at.z + 0.030 - 0.010 * k), (0, s * 0.25, 0), (0.060 - 0.006 * k, 0.076 - 0.008 * k, 0.046))
		b.solid("Stud", GOLD, lambda: bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=6, radius=0.012), f"J_Bip_{'L' if s > 0 else 'R'}_UpperArm", (at.x + s * 0.02, at.y - 0.060, at.z + 0.045))


def alaric(b):
	b.rolled = "24365c"
	outfit(b, "top_tails", ("24365c", "b8924a"), "legs_breeches", ("3a3a46", "2a2a34"), boots=("2c2422", "4a3a30"), strong=0.92, shirt="efe6d6")
	stubble(b, "2a211f")
	sweep(b)
	collar(b, "24365c", 0.027, 0.006)
	tail(b, "2a262c", "24365c")
	gloves(b, "4a3428", "5e4433")
	fork(b, "4a3428", "d8c08a")


def elowen(b):
	outfit(b, "top_robe", ("dfe9f2", "8fc8e0"), None, None, ("extra_belt", "7a8aa8", "8fc8e0"))
	chain(b, "c8d4f0", "8fe8ff", 0.10)
	circlet(b, "c8d4f0", "8fe8ff")


def pippa(b):
	outfit(b, "top_puff", ("f0b04a", "fff4e0"), "skirt_tiers", ("d9566a", "ffe0a8"), socks="fff4e0", stripe="d9566a")


def tobin(b):
	outfit(b, "top_vest", ("3f7f8a", "fff0d8"), "legs_breeches", ("7a5a40", "4a3426"), socks="fff0d8", stripe="3f7f8a")
	scarf(b, "e0a03a", "e0a03a")


def celandine(b):
	outfit(b, "top_robe", ("5a4192", GOLD), None, None, ("cape_short", "f6eee0", GOLD))
	chain(b)
	glasses(b, GOLD)
	elder(b, "b98a80", "f0eef6")


def frill(b, colour, band):
	"""A maid's cap: a band over the hair with a gathered frill standing up from it."""
	top = max((b.hair.matrix_world @ v.co for v in b.hair.data.vertices), key=lambda q: q.z)
	head = b.bone("J_Bip_C_Head")
	verts, faces = [], []
	n = 72
	for i in range(n + 1):
		a = math.pi * (0.10 + 0.80 * i / n)
		x, z = math.cos(a) * 0.112, head.z + 0.045 + math.sin(a) * (top.z - head.z - 0.036)
		wave = 0.010 * math.sin(i * 1.9)
		out = Vector((math.cos(a), 0, math.sin(a)))
		for r, y in ((0.0, 0.0), (0.020, wave * 0.6), (0.046, wave * 1.5)):
			verts.append((x + out.x * r, head.y - 0.030 + y, z + out.z * r))
	for i in range(n):
		for k in range(2):
			faces.append((i * 3 + k, i * 3 + k + 1, i * 3 + k + 4, i * 3 + k + 3))
	b.add("Frill", verts, faces, colour, "J_Bip_C_Head")
	b.tube("FrillBand", band, [Vector(verts[i * 3]) for i in range(0, n + 1, 3)], 0.007, "J_Bip_C_Head")


def tansy(b):
	outfit(b, "top_puff", ("3a2f4e", "fbf7f2"), "skirt_long", ("3a2f4e", "fbf7f2"))
	apron(b, "fdfaf5", "d9c6f2", b.bone("J_Bip_L_LowerLeg").z + 0.02, True)
	collar(b, "fdfaf5", 0.017, 0.006)
	frill(b, "fdfaf5", "7a5fb8")
	pouch(b, "8a5a3c", 1)


def hesper(b):
	outfit(b, "top_shirt", ("efe3cf", "6f8a5a"), "skirt_long", ("5f7a5a", "e8c98a"), ("cape_short", "8a5a6a", "e8c98a"))
	apron(b, "f3ead6", "8fae7a", b.bone("J_Bip_L_LowerLeg").z + 0.02, False)
	elder(b, "b98a80", "e9dccb")
	pouch(b, "8a6a42", 1)


def ottoline(b):
	outfit(b, "top_robe", ("232a5e", "c9d4ff"), None, None, ("cape_stars", "2b2d5c", "dfe6ff"))
	chain(b, "dfe6ff", "bdf3ff", 0.10)
	circlet(b, "dfe6ff", "bdf3ff")


def osbert(b):
	outfit(b, "top_vest", ("5a4a52", "43363e"), "legs_breeches", ("4a4350", "36303c"), ("extra_belt", "36303c", GOLD), boots=("3a2f2a", "5a4a3a"), strong=1.0, shirt="f0ebe2")
	apron(b, "f4efe6", "7a5fb8", b.bone("J_Bip_L_LowerLeg").z + 0.10, False)
	whiskers(b, "5a3a28")


def hollis(b):
	outfit(b, "top_vest", ("4f5f3a", "384528"), "legs_breeches", ("5a4a38", "443828"), ("extra_belt", "443828", "a8885a"), boots=("4a3a28", "6a5538"), strong=0.6, shirt="e0d6bd")
	scarf(b, "8a4a3a", "8a4a3a")
	pouch(b, "8a5a3c", 1, b.bone("J_Bip_C_Hips").z + 0.01)


def linnet(b):
	outfit(b, "top_puff", ("7a5fb8", "f6eee0"), "skirt_pleats", ("5a4192", GOLD), ("extra_bow", "f4b6cf", GOLD), socks="f6eee0")
	collar(b, "f6eee0", 0.017, 0.006)


def basil(b):
	outfit(b, "top_vest", ("6a4fa8", "f6eee0"), "legs_breeches", ("4a3a7a", "382c60"), socks="f6eee0", stripe="7a5fb8")
	scarf(b, "e8b84a", "e8b84a")


def posy(b):
	outfit(b, "top_puff", ("7a5fb8", "f6eee0"), "skirt_tiers", ("5a4192", "c9b6f2"), socks="c9b6f2")
	collar(b, "f6eee0", 0.017, 0.006)
	glasses(b, GOLD)


def amabel(b):
	outfit(b, "top_vest", ("b8607a", "f6dcb0"), "skirt_long", ("6f5a8c", "e8bd62"), ("extra_belt", "6a4632", GOLD), shirt="fff4e6")
	glasses(b, GOLD, 0.036)
	pouch(b, "8a5a3c", 1)
	pouch(b, "8a5a3c", -1)


def corwin(b):
	outfit(b, "top_tails", ("2f3750", "c9a24e"), "legs_breeches", ("4a4658", "36323f"), ("extra_belt", "36323f", GOLD), boots=("2a2530", "4a4250"), strong=0.7)
	whiskers(b, "9a9ca8", False)
	glasses(b, "c9a24e", 0.024)


def pell(b):
	outfit(b, "top_tails", ("31558f", "e8bd62"), "legs_breeches", ("6a5a4a", "4c4036"), ("extra_belt", "5a3a28", GOLD), boots=("4a3022", "6a4a34"), strong=0.65)
	whiskers(b, "cfcdd8")
	scarf(b, "b8434f", "b8434f")
	shoulder_bag(b, "8a5a3c", "5a3a28")


def mirelle(b):
	outfit(b, "top_bell", ("c8506e", "ffd9a8"), "skirt_long", ("5a2f58", "ffd9a8"))
	lute(b)


def linnea(b):
	outfit(b, "top_puff", ("9fcab0", "fff6ea"), "skirt_petals", ("6fa890", "ffd3e0"), socks="fff6ea")
	scarf(b, "f0a8bc", "f0a8bc")
	pouch(b, "a8764a", 1)


def sunniva(b):
	outfit(b, "top_shirt", ("f2dcb8", "c8764a"), "skirt_tiers", ("c8764a", "f2dcb8"), socks="7a4a3a")
	kerchief(b, "7a9ac0", "fff6ea")


def dot(b):
	outfit(b, "top_puff", ("f0b84a", "fff6ea"), "skirt_pleats", ("5a7ab0", "f0b84a"), ("extra_bow", "e8708a", GOLD), socks="fff6ea")
	collar(b, "fff6ea", 0.017, 0.006)


def ears(b, long=1.0):
	"""The ears she was born with, drawn out to a point: up, and back. Every face she can make keeps them."""
	eye = b.arm.matrix_world @ b.arm.data.bones["J_Adj_L_FaceEye"].head_local
	step = lambda x, lo, hi: (lambda t: t * t * (3 - 2 * t))(min(max((x - lo) / (hi - lo), 0.0), 1.0))
	mesh = b.face.data
	world, back = b.face.matrix_world, b.face.matrix_world.inverted()
	skin = {v for p in mesh.polygons if "SKIN" in b.face.material_slots[p.material_index].name for v in p.vertices}
	moves = {}
	for i in skin:
		q = world @ mesh.vertices[i].co
		if q.y < eye.y + 0.012:
			continue
		much = step(abs(q.x), 0.082, 0.100) * (0.10 + 0.90 * step(q.z, eye.z - 0.030, eye.z + 0.034)) * 0.94
		if much > 0:
			side = 1 if q.x > 0 else -1
			tip = Vector((side * (0.103 + 0.040 * long), eye.y + 0.050 + 0.034 * long, eye.z + 0.036 + 0.048 * long))
			moves[i] = (back.to_3x3() @ (tip - q)) * much
	for i, d in moves.items():
		mesh.vertices[i].co += d
	if mesh.shape_keys:
		for block in mesh.shape_keys.key_blocks:
			for i, d in moves.items():
				block.data[i].co += d


def maelis(b):
	ears(b, 1.15)
	outfit(b, "top_robe", ("4c6547", "d9b86a"), None, None, ("cape_leaves", "7c9448", "c9b46a"))
	circlet(b, GOLD, "8fe0a0")


def tavren(b):
	ears(b, 1.0)
	outfit(b, "top_vest", ("2f4a5e", "c9b07a"), "legs_breeches", ("6a5a44", "4a3e30"), ("extra_belt", "4a3426", GOLD), boots=("4a3426", "6a5038"), strong=0.6, shirt="d8ccb0")
	scarf(b, "3f8a94", "3f8a94")


def fenna(b):
	ears(b, 1.2)
	outfit(b, "top_puff", ("8aa05a", "f1e6cc"), "skirt_petals", ("5f7a4a", "d9c07a"), socks="f1e6cc")
	collar(b, "c8683a", 0.019, 0.006)
	pouch(b, "8a5a3c", 1)


def shoulder_bag(b, colour, strap):
	"""A strap from the right shoulder to the left hip, drawn tight round whatever they have on, and the bag behind the hip."""
	z = b.bone("J_Bip_C_Neck").z
	top = Vector((-0.062, 0, z - 0.01))
	low = Vector((0.15, 0, b.bone("J_Bip_C_Hips").z + 0.05))
	mid, up = (top + low) / 2, (top - low).normalized()
	across = Vector((0, 1, 0))
	side = up.cross(across)
	trees = []
	for o in [b.body] + b.gear:
		world = o.matrix_world
		trees.append(BVHTree.FromPolygons([world @ v.co for v in o.data.vertices], [tuple(p.vertices) for p in o.data.polygons]))
	points = []
	for i in range(96):
		a = 2 * math.pi * i / 96
		way = up * math.cos(a) + across * math.sin(a)
		far = 0.0
		for shift in (-0.015, 0.0, 0.015):
			for tree in trees:
				hit = tree.ray_cast(mid + side * shift + way * 0.7, -way, 0.7)
				if hit[0] is not None:
					far = max(far, (hit[0] - mid - side * shift).dot(way))
		if math.cos(a) < -0.01:      # no lower than the hip, however wide the skirt
			far = min(far, (mid - low).length / -math.cos(a))
		points.append((math.cos(a) * (far + 0.009), math.sin(a) * (far + 0.009)))
	hull = []
	for turn in (1, -1):
		row = []
		for p in sorted(points)[::turn]:
			while len(row) > 1 and (row[-1][0] - row[-2][0]) * (p[1] - row[-2][1]) - (row[-1][1] - row[-2][1]) * (p[0] - row[-2][0]) <= 0:
				row.pop()
			row.append(p)
		hull += row[:-1]
	path = []
	for p, q in zip(hull, hull[1:] + hull[:1]):
		steps = max(1, round(math.dist(p, q) / 0.02))
		path += [(p[0] + (q[0] - p[0]) * k / steps, p[1] + (q[1] - p[1]) * k / steps) for k in range(steps)]
	verts, faces, n = [], [], len(path)
	for u, w in path:
		out = (up * u + across * w).normalized()
		at = mid + up * u + across * w
		verts += [at - side * 0.016, at - side * 0.013 + out * 0.005, at + side * 0.013 + out * 0.005, at + side * 0.016]
	for i in range(n):
		j = (i + 1) % n
		faces += [(i * 4 + k, i * 4 + k + 1, j * 4 + k + 1, j * 4 + k) for k in range(3)]
	b.add("BagStrap", verts, faces, strap, b.cloth)
	a, h = 2.05, b.bone("J_Bip_C_Hips").z - 0.02
	r = b.radius(a, h, 0.09) + 0.045
	at = Vector((math.sin(a) * r, -math.cos(a) * r, h))

	def sack():
		bpy.ops.mesh.primitive_cube_add(size=1)
		o = bpy.context.object
		o.data.transform(Matrix.Diagonal((0.20, 0.062, 0.155, 1)))
		mod = o.modifiers.new("round", "BEVEL")
		mod.width, mod.segments = 0.022, 3
		bpy.ops.object.modifier_apply(modifier="round")

	def flap():
		bpy.ops.mesh.primitive_cube_add(size=1)
		o = bpy.context.object
		o.data.transform(Matrix.Diagonal((0.206, 0.070, 0.085, 1)))
		mod = o.modifiers.new("round", "BEVEL")
		mod.width, mod.segments = 0.022, 3
		bpy.ops.object.modifier_apply(modifier="round")
	b.solid("Bag", colour, sack, "J_Bip_C_Hips", at, (0, 0, a))
	b.solid("BagFlap", strap, flap, "J_Bip_C_Hips", at + Vector((0, 0, 0.042)), (0, 0, a))
	b.solid("BagClasp", GOLD, lambda: bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=6, radius=0.009), "J_Bip_C_Hips",
		at + Vector((math.sin(a) * 0.036, -math.cos(a) * 0.036, 0.008)))


# What a passer-by may have with them, one thing at a time: each a mesh of its own, for the game to show or not.
SPARES = {
	"Scarf": lambda b: scarf(b, "e8dfd0", "e8dfd0"),
	"Bag": lambda b: shoulder_bag(b, "e0d4c0", "b8a890"),
	"Apron": lambda b: apron(b, "fbf6ea", "b8a890", b.bone("J_Bip_L_LowerLeg").z + 0.06, False),
}


def spares(b):
	out = []
	for name, make in SPARES.items():
		gear, verts = list(b.gear), b.verts.copy()
		make(b)
		own = b.gear[len(gear):]
		b.gear, b.verts = gear, verts
		bpy.ops.object.select_all(action="DESELECT")
		for o in own:
			o.select_set(True)
		bpy.context.view_layer.objects.active = own[0]
		bpy.ops.object.join()
		own[0].name = own[0].data.name = "Spare" + name
		out.append(own[0])
	return out


def folk_girl(b):
	outfit(b, "top_puff", ("efe8da", "fbf6ea"), "skirt_tiers", ("e4dac8", "fbf6ea"), socks="fbf6ea")


def folk_boy(b):
	outfit(b, "top_vest", ("d9cdb8", "fbf6ea"), "legs_breeches", ("c4b8a4", "8a7a68"), socks="fbf6ea")


def folk_dress(b):
	outfit(b, "top_puff", ("efe8da", "fbf6ea"), "skirt_long", ("e4dac8", "a89a86"))


def folk_apron(b):
	outfit(b, "top_shirt", ("f7f1e4", "c9bda6"), "skirt_long", ("efe8da", "b8a890"))
	apron(b, "fbf6ea", "b8a890", b.bone("J_Bip_L_LowerLeg").z + 0.03, False)


def folk_vest(b):
	outfit(b, "top_vest", ("d9cdb8", "fbf6ea"), "legs_breeches", ("c4b8a4", "8a7a68"), boots=("8a7a68", "c4b8a4"))


def folk_coat(b):
	outfit(b, "top_bib", ("efe8da", "d8ccb6"), "legs_wide", ("c4b8a4", "a89a86"))


# base body, hair donor, hair colour, iris, cloth paints [(material fragment, colour, part)], garments
PEOPLE = {
	"Isolde": ("HairSample_Female", "Sendagaya_Shino", "e6e4ee", "7f8fb0", [("Tops", "3a5796", None), ("Shoes", "3a3350", None)], isolde),
	"Moira": ("HairSample_Female", "Sendagaya_Shibu", "ecd6e0", "b06fc8", [("Tops", "5b3468", None), ("Shoes", "4a3426", None)], moira),
	"Barnaby": ("Sakurada_Fumiriya", "HairSample_Male", "7a4a2c", "6b8f4e", [("Tops", "a8502f", "dark"), ("AccessoryNeck", "5f7a3a", None), ("Bottoms", "5a4636", None), ("Shoes", "4a3426", None)], barnaby),
	"Sorrel": ("HairSample_Female", "Vivi", "c8623a", "5fae6a", [("Tops", "6f9a63", None), ("Shoes", "7a5236", None)], sorrel),
	"Fennick": ("HairSample_Male", "Sakurada_Fumiriya", "d9763a", "3f9fa8", [("Tops", "d9a441", None), ("Bottoms", "5c4a3c", None), ("Shoes", "4a3426", None)], fennick),
	"Thessaly": ("Sendagaya_Shibu", "Sendagaya_Shino", "3f5a4a", "8a6fd0", [("Tops", "5c4280", "dark"), ("AccessoryNeck", "c9a24a", None), ("Bottoms", "4a3566", None), ("Shoes", "3a2f45", None)], thessaly),
	"Orin": ("Sakurada_Fumiriya", "Sakurada_Fumiriya", "aebfe0", "6f8fff", [("Tops", "343f7a", "dark"), ("AccessoryNeck", "ffe08a", None), ("Bottoms", "2a2f52", None), ("Shoes", "2a2438", None)], orin),
	"Nettie": ("HairSample_Female", "Darkness_Shibu", "8a4a2e", "c98a2e", [("Tops", "e8a24a", None), ("Shoes", "8a4a3c", None)], nettie),
	"Zahra": ("HairSample_Female", "Victoria_Rubin", "4a2438", "d98a2e", [("Tops", "c0405a", None), ("Shoes", "6b3a2a", None)], zahra),
	"Kito": ("HairSample_Male", "HairSample_Male", "2c2430", "7a5a34", [("Tops", "e6dcc0", None), ("Bottoms", "6a5a44", None), ("Shoes", "5a3d28", None)], kito),
	"Lumi": ("HairSample_Female", "Vita", "ffb0c8", "7a6fe0", [("Tops", "efe6ff", None), ("Shoes", "4b3f9a", None)], lumi),
	"Pim": ("HairSample_Female", "Sendagaya_Shibu", "5a3a30", "c98a3a", [("Tops", "fff0dc", None), ("Shoes", "8a5a3c", None)], pim),
	"Marlow": ("Sakurada_Fumiriya", "Sakurada_Fumiriya", "c79a5a", "5f8fae", [("Tops", "a5653a", "dark"), ("AccessoryNeck", "4f6b3f", None), ("Bottoms", "6a5440", None), ("Shoes", "4a3426", None)], marlow),
	"Vesper": ("Sakurada_Fumiriya", "HairSample_Male", "dfe6f4", "6fc8d8", [("Shoes", "2a2f4c", None)], vesper),
	"Wren": ("HairSample_Female", "Sendagaya_Shino", "4a3444", "a86fc0", [("Tops", "f6dde6", None), ("Shoes", "8a4a6a", None)], wren),
	"Odile": ("Victoria_Rubin", "Victoria_Rubin", "e9c98e", "5f8fc0", [("Shoes", "5a3348", None)], odile),
	"Juniper": ("Sendagaya_Shibu", "Vivi", "8a5f3f", "6fae5a", [("Shoes", "7a5236", None)], juniper),
	"Bramble": ("HairSample_Female", "Sendagaya_Shibu", "f3ece6", "8a6a4a", [("Shoes", "6a4236", None)], bramble),
	"Garrick": ("Sakurada_Fumiriya", "HairSample_Male", "4a4650", "8a6a3a", [("Shoes", "2f2624", None)], garrick),
	"Alaric": ("Sakurada_Fumiriya", "Sakurada_Fumiriya", "2f2a30", "9a6a3a", [("Shoes", "2c2422", None)], alaric),
	"Rowan": ("Sakurada_Fumiriya", "Sakurada_Fumiriya", "8a3f28", "4f8a6a", [("Shoes", "2a2530", None)], rowan),
	"Elowen": ("HairSample_Female", "Sendagaya_Shino", "dcebf2", "6fc8e8", [("Shoes", "8a94ac", None)], elowen),
	"Pippa": ("Vivi", "HairSample_Female", "e8894a", "6fae5a", [("Shoes", "7a3f36", None)], pippa),
	"Tobin": ("Vivi", "HairSample_Male", "6a4a34", "5f8fc0", [("Shoes", "5a4030", None)], tobin),
	"Celandine": ("HairSample_Female", "Sendagaya_Shino", "e2e3ea", "8a6fd0", [("Tops", "5a4192", None), ("Shoes", "3a3350", None)], celandine),
	"Tansy": ("HairSample_Female", "Sendagaya_Shibu", "8a4a32", "6a8a5a", [("Shoes", "3a2f3a", None)], tansy),
	"Hesper": ("HairSample_Female", "Sendagaya_Shibu", "d9cbb8", "7a8a4a", [("Shoes", "5a4236", None)], hesper),
	"Ottoline": ("HairSample_Female", "Sendagaya_Shino", "565c92", "a8c8ff", [("Shoes", "2a2f52", None)], ottoline),
	"Osbert": ("Sakurada_Fumiriya", "HairSample_Male", "5a3a28", "7a5a3a", [("Shoes", "3a2f2a", None)], osbert),
	"Hollis": ("HairSample_Male", "Sakurada_Fumiriya", "b8864a", "5f8a4a", [("Shoes", "4a3a28", None)], hollis),
	"Linnet": ("Vivi", "Vivi", "d9b06a", "6f9fd0", [("Shoes", "4a3a6a", None)], linnet),
	"Basil": ("Vivi", "Sakurada_Fumiriya", "2f2830", "6fae5a", [("Shoes", "3a3050", None)], basil),
	"Posy": ("Vivi", "Sendagaya_Shino", "4a2f28", "a86fc0", [("Shoes", "4a3a6a", None)], posy),
	"Amabel": ("HairSample_Female", "Darkness_Shibu", "b8705a", "5fa8a0", [("Shoes", "5a3a30", None)], amabel),
	"Corwin": ("Sakurada_Fumiriya", "HairSample_Male", "9a9ca8", "6a86b0", [("Shoes", "2a2530", None)], corwin),
	"Pell": ("Sakurada_Fumiriya", "HairSample_Male", "eeeae6", "5a7a8a", [("Shoes", "3a2a20", None)], pell),
	"Mirelle": ("HairSample_Female", "Victoria_Rubin", "33243a", "b0703a", [("Shoes", "4a2438", None)], mirelle),
	"Linnea": ("HairSample_Female", "Sendagaya_Shino", "ecd58e", "6fa8d0", [("Shoes", "7a5236", None)], linnea),
	"Sunniva": ("HairSample_Female", "Sendagaya_Shibu", "6a3a2a", "7a8a4a", [("Shoes", "5a3a2a", None)], sunniva),
	"Dot": ("Vivi", "Vivi", "7a4430", "7a8a4a", [("Shoes", "4a3a5a", None)], dot),
	"Maelis": ("HairSample_Female", "Sendagaya_Shino", "b9c0a4", "6fae5a", [("Shoes", "5a4632", None)], maelis),
	"Tavren": ("Sakurada_Fumiriya", "Sakurada_Fumiriya", "4a4038", "4f9fae", [("Shoes", "4a3426", None)], tavren),
	"Fenna": ("Vivi", "Sendagaya_Shino", "b5603a", "5f9fb0", [("Shoes", "5a4030", None)], fenna),
	"Folk_A": ("HairSample_Female", "Sendagaya_Shibu", "7a5238", "7a6a4a", [("Tops", "f4eee2", None), ("Shoes", "c8b8a8", None)], folk_dress),
	"Folk_B": ("HairSample_Female", "Victoria_Rubin", "a8683a", "5f8a6a", [("Tops", "f4eee2", None), ("Shoes", "c8b8a8", None)], folk_apron),
	"Folk_C": ("HairSample_Male", "Sakurada_Fumiriya", "4a3a34", "5a7a9a", [("Tops", "f4eee2", None), ("Bottoms", "b8ab98", None), ("Shoes", "c8b8a8", None)], folk_vest),
	"Folk_D": ("Sakurada_Fumiriya", "HairSample_Male", "9a9298", "7a6048", [("Tops", "f4eee2", None), ("AccessoryNeck", "b0785a", None), ("Bottoms", "b8ab98", None), ("Shoes", "c8b8a8", None)], folk_coat),
	"Folk_E": ("Vivi", "Vivi", "8a5f3f", "6fae5a", [("Shoes", "c8b8a8", None)], folk_girl),
	"Folk_F": ("Vivi", "HairSample_Male", "5c4030", "7a5a3a", [("Shoes", "c8b8a8", None)], folk_boy),
}


# skin multiplier (linear) and resting expression baked into the face
LOOKS = {
	"Isolde": ((0.94, 0.88, 0.85), {"EYE_Sorrow": 0.35, "MTH_Fun": 0.4}),
	"Moira": ((0.94, 0.88, 0.85), {"EYE_Sorrow": 0.35, "MTH_Fun": 0.4}),
	"Barnaby": ((0.86, 0.68, 0.55), {"MTH_Fun": 0.5}),
	"Sorrel": ((0.62, 0.40, 0.28), {"MTH_Fun": 0.6, "EYE_Joy": 0.12}),
	"Fennick": ((0.90, 0.74, 0.62), {"MTH_Fun": 0.8, "BRW_Fun": 0.5}),
	"Thessaly": ((1, 1, 1), {"MTH_Fun": 0.25}),
	"Orin": ((0.46, 0.28, 0.20), {"MTH_Fun": 0.4, "EYE_Sorrow": 0.2}),
	"Nettie": ((0.80, 0.60, 0.46), {"MTH_Fun": 0.8, "EYE_Joy": 0.12}),
	"Zahra": ((0.52, 0.33, 0.23), {"MTH_Fun": 0.6}),
	"Kito": ((0.66, 0.46, 0.34), {"MTH_Fun": 0.9, "BRW_Fun": 0.4}),
	"Lumi": ((1, 0.94, 0.92), {"MTH_Fun": 0.6, "EYE_Joy": 0.15}),
	"Pim": ((0.92, 0.78, 0.68), {"MTH_Fun": 0.8, "EYE_Joy": 0.15}),
	"Marlow": ((0.88, 0.72, 0.6), {"MTH_Fun": 0.5}),
	"Vesper": ((1, 0.95, 0.93), {"MTH_Fun": 0.2}),
	"Wren": ((0.97, 0.88, 0.83), {"MTH_Fun": 0.5}),
	"Bramble": ((0.90, 0.78, 0.70), {"EYE_Joy": 0.2, "MTH_Fun": 0.7}),
	"Garrick": ((0.70, 0.50, 0.38), {"MTH_Fun": 0.25}),
	"Alaric": ((0.84, 0.66, 0.54), {"MTH_Fun": 0.22, "EYE_Sorrow": 0.12}),
	"Rowan": ((0.92, 0.78, 0.68), {"MTH_Fun": 0.3}),
	"Elowen": ((0.97, 0.94, 0.95), {"MTH_Fun": 0.3, "EYE_Sorrow": 0.15}),
	"Pippa": ((0.95, 0.82, 0.72), {"MTH_Fun": 1.0, "EYE_Joy": 0.2}),
	"Tobin": ((0.74, 0.54, 0.41), {"MTH_Fun": 0.8, "BRW_Fun": 0.4}),
	"Odile": ((1, 0.93, 0.90), {"MTH_Fun": 0.35}),
	"Juniper": ((0.95, 0.82, 0.72), {"MTH_Fun": 0.7, "EYE_Joy": 0.12}),
	"Celandine": ((0.95, 0.86, 0.80), {"MTH_Fun": 0.6, "EYE_Joy": 0.1}),
	"Tansy": ((0.93, 0.80, 0.71), {"MTH_Fun": 0.6, "EYE_Joy": 0.1}),
	"Hesper": ((0.88, 0.73, 0.63), {"MTH_Fun": 0.55, "EYE_Joy": 0.12, "EYE_Sorrow": 0.15}),
	"Ottoline": ((0.97, 0.93, 0.96), {"MTH_Fun": 0.35, "EYE_Sorrow": 0.2}),
	"Osbert": ((0.58, 0.38, 0.28), {"MTH_Fun": 0.4}),
	"Hollis": ((0.90, 0.74, 0.62), {"MTH_Fun": 0.45}),
	"Linnet": ((0.97, 0.87, 0.80), {"MTH_Fun": 0.5, "EYE_Sorrow": 0.15}),
	"Basil": ((0.72, 0.52, 0.40), {"MTH_Fun": 1.0, "BRW_Fun": 0.5}),
	"Posy": ((0.50, 0.32, 0.23), {"MTH_Fun": 0.8, "EYE_Joy": 0.12}),
	"Amabel": ((0.97, 0.86, 0.79), {"MTH_Fun": 0.45, "BRW_Fun": 0.2}),
	"Corwin": ((0.88, 0.73, 0.63), {"MTH_Fun": 0.25}),
	"Pell": ((0.86, 0.68, 0.56), {"MTH_Fun": 0.5, "EYE_Joy": 0.15}),
	"Mirelle": ((0.48, 0.31, 0.23), {"MTH_Fun": 0.7, "EYE_Joy": 0.1}),
	"Linnea": ((0.98, 0.90, 0.84), {"MTH_Fun": 0.6, "EYE_Joy": 0.1}),
	"Sunniva": ((0.80, 0.60, 0.47), {"MTH_Fun": 0.5}),
	"Dot": ((0.82, 0.63, 0.50), {"MTH_Fun": 1.0, "EYE_Joy": 0.2}),
	"Maelis": ((0.80, 0.62, 0.50), {"MTH_Fun": 0.2, "EYE_Sorrow": 0.2}),
	"Tavren": ((0.62, 0.43, 0.32), {"MTH_Fun": 0.45}),
	"Fenna": ((0.95, 0.82, 0.72), {"MTH_Fun": 0.9, "EYE_Joy": 0.15}),
	"Folk_A": ((0.9, 0.76, 0.66), {"MTH_Fun": 0.4}), "Folk_B": ((0.6, 0.4, 0.29), {"MTH_Fun": 0.5}),
	"Folk_C": ((0.72, 0.52, 0.4), {"MTH_Fun": 0.4}), "Folk_D": ((0.94, 0.82, 0.74), {"MTH_Fun": 0.3}),
	"Folk_E": ((0.93, 0.80, 0.70), {"MTH_Fun": 0.8, "EYE_Joy": 0.12}), "Folk_F": ((0.68, 0.48, 0.36), {"MTH_Fun": 0.8, "BRW_Fun": 0.3}),
}


def swap_hair(b, donor):
	parts = load(donor)
	hair = parts["Hair001"]
	shift = b.bone("J_Bip_C_Head") - parts["Armature"].matrix_world @ parts["Armature"].data.bones["J_Bip_C_Head"].head_local
	world = hair.matrix_world.copy()
	hair.parent = None
	hair.modifiers.clear()
	hair.vertex_groups.clear()
	if hair.data.shape_keys:
		hair.shape_key_clear()
	for v in hair.data.vertices:
		v.co = world @ v.co + shift
	hair.matrix_world.identity()
	hair.vertex_groups.new(name="J_Bip_C_Head").add(range(len(hair.data.vertices)), 1.0, "REPLACE")
	old = b.hair
	name = old.name if old else "Hair001"
	if old:
		bpy.data.objects.remove(old)
	hair.name = name
	attach(b, hair)
	b.hair = hair
	for n in ("Body", "Face", "Armature"):
		bpy.data.objects.remove(parts[n])


def attach(b, o):
	o.parent = b.arm
	o.matrix_parent_inverse = b.arm.matrix_world.inverted()
	mod = o.modifiers.new("Armature", "ARMATURE")
	mod.object = b.arm


def shrink(limit=1024):
	for image in bpy.data.images:
		w, h = image.size
		if max(w, h) > limit:
			k = limit / max(w, h)
			image.scale(int(w * k), int(h * k))
			image.pack()


def preview(name):
	sc = bpy.context.scene
	w = bpy.data.worlds.new("w")
	sc.world = w
	w.use_nodes = True
	w.node_tree.nodes["Background"].inputs[0].default_value = (0.75, 0.8, 0.9, 1)
	light = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN"))
	light.data.energy = 3
	light.rotation_euler = (0.9, 0, -0.4)
	sc.collection.objects.link(light)
	cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
	cam.data.type = "ORTHO"
	sc.collection.objects.link(cam)
	sc.camera = cam
	sc.render.engine = "BLENDER_EEVEE"
	sc.view_settings.view_transform = "Standard"
	sc.render.resolution_x, sc.render.resolution_y = 420, 640
	head = next(o for o in bpy.data.objects if o.type == "ARMATURE").data.bones["J_Bip_C_Head"].head_local.z
	for tag, a, z, scale in (("f", 0, 0.92, 2.05), ("s", 145, 0.92, 2.05), ("h", 20, head + 0.05, 0.5)):
		r = math.radians(a)
		cam.data.ortho_scale = scale
		cam.location = (5 * math.sin(r), -5 * math.cos(r), z)
		cam.rotation_euler = (math.pi / 2, 0, r)
		sc.render.filepath = str(PREVIEW / f"{name}_{tag}.png")
		bpy.ops.render.render(write_still=True)


measure_witch()
for name, (base, donor, hair, iris, paints, dress) in PEOPLE.items():
	if ONLY and name not in ONLY:
		continue
	bpy.ops.wm.read_factory_settings(use_empty=True)
	bpy.ops.preferences.addon_enable(module="bl_ext.user_default.vrm")
	b = Body(load(base))
	if donor != base:
		swap_hair(b, donor)
	done = set()
	colour_materials(b.hair, "HAIR", hair, 0.55, None, done)
	colour_materials(b.body, "HAIR", hair, 0.55, None, done)
	colour_materials(b.face, "HAIR", hair, 0.55, None, done)
	tint_iris(b.face, iris)
	for m in b.face.material_slots:
		if "FaceBrow" in m.material.name:
			e = mtoon(m.material)
			e.pbr_metallic_roughness.base_color_factor = (*linear(rgb(hair) * 0.62), 1)
			e.extensions.vrmc_materials_mtoon.shade_color_factor = linear(rgb(hair) * 0.5)
	skin, mood = LOOKS[name]
	for o in (b.face, b.body):
		for slot in o.material_slots:
			if "SKIN" in slot.material.name or "FaceMouth" in slot.material.name:
				e = mtoon(slot.material)
				e.pbr_metallic_roughness.base_color_factor = (*skin, 1)
				e.extensions.vrmc_materials_mtoon.shade_color_factor = tuple(c * k for c, k in zip(skin, e.extensions.vrmc_materials_mtoon.shade_color_factor))
	keys = b.face.data.shape_keys.key_blocks
	for key, amount in mood.items():
		moved = [(k.co - o.co) * amount for k, o in zip(next(k for k in keys if k.name.endswith(key)).data, keys[0].data)]
		for block in keys:
			for point, d in zip(block.data, moved):
				point.co += d
		for vertex, d in zip(b.face.data.vertices, moved):
			vertex.co += d
	for fragment, colour, part in paints:
		colour_materials(b.body, fragment, colour, 0.5, part)
	b.man = name in MEN
	dress(b)
	tuck_lining(b)
	tuck(b)
	under_hem(b)
	extra = spares(b) if name.startswith("Folk_") else []
	for o in b.rack:
		bpy.data.objects.remove(o)
	bpy.ops.object.select_all(action="DESELECT")
	for o in b.gear:
		o.select_set(True)
	bpy.context.view_layer.objects.active = b.gear[0]
	bpy.ops.object.join()
	gear = b.gear[0]
	gear.name = "Gear"
	if name in MEN:
		manly(b, [b.body, gear] + extra)
	for o in [gear] + extra:
		attach(b, o)
	shrink()
	meta = b.arm.data.vrm_addon_extension
	meta.vrm0.meta.title = f"Bloomworks {name}"
	bpy.data.orphans_purge(do_recursive=True)
	bpy.ops.export_scene.vrm(filepath=str(OUT / f"{name}{TAG}.vrm"))
	print("WROTE", name, (OUT / f"{name}{TAG}.vrm").stat().st_size // 1000, "KB")
	if PREVIEW:
		preview(name)
