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
from mathutils import Vector

ARGS = sys.argv[sys.argv.index("--") + 1:]
SRC = Path(ARGS[0])
PREVIEW = Path(ARGS[1]) if len(ARGS) > 1 else None
ONLY = ARGS[2:]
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
	pts = [(0.05, -(b.radius(0.4, zz, 0.02) * 0.95 + 0.028), zz) for zz in (z - 0.02, z - 0.08, z - 0.15, z - 0.22)]
	b.tube("ScarfTail", tail, pts, 0.026, "J_Bip_C_UpperChest", sides=8)


def stars(b, grid, colour="ffe9a0"):
	rng = np.random.default_rng(5)
	for _ in range(26):
		r, c = rng.integers(2, len(grid) - 1), rng.integers(1, len(grid[0]) - 1)
		x, y, z = grid[r][c]
		k = 1 + 0.008 / max(math.hypot(x, y), 1e-6)
		p = Vector((x * k, y * k, z))
		s = rng.uniform(0.006, 0.013)
		b.solid("Star", colour, lambda: bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=s), lambda v, q=p: b.cloth(q), p, glow=True)


# ---- people -----------------------------------------------------------------------------------

def isolde(b):
	grid = robe(b, "2f4a86", GOLD, 0.0, 0.15, 0.06)
	belt(b, GOLD, "6fd8ff", height=0.035)
	cape(b, "7a2f55", GOLD, 0.16)
	chain(b)
	circlet(b)
	elder(b, "b98a80", "f0eef6")


def moira(b):
	grid = robe(b, "5b3468", "f0c9d8", 0.0, 0.14, 0.07)
	stars(b, grid)
	belt(b, "3a2348", GOLD, height=0.035)
	cape(b, "2f5f66", "f0c9d8", 0.34)
	pouch(b, "7a5236", 1)
	pouch(b, "7a5236", -1)
	chain(b, GOLD, "ffd98a")
	elder(b, "b98a80", "f0dde6")


def barnaby(b):
	apron(b, "8a5a3c", "5f3d28", b.bone("J_Bip_L_LowerLeg").z + 0.02)
	whiskers(b, "6b3f26")


def sorrel(b):
	robe(b, "5f8a5a", "e9dcae", 0.0, 0.13, 0.18)
	apron(b, "f7f0dc", "8fb573", b.bone("J_Bip_L_LowerLeg").z)
	pouch(b, "9a6a42", 1)
	pouch(b, "9a6a42", -1)


def fennick(b):
	robe(b, "7a5236", "c98a4a", 0.62, 0.02, b.bone("J_Bip_C_Hips").z - 0.06, b.bone("J_Bip_C_UpperChest").z + 0.05, False)
	belt(b, "5a4032", "c98a4a", b.bone("J_Bip_C_Hips").z + 0.03, 0.05, 0.02)
	pouch(b, "7a5236", 1, b.bone("J_Bip_C_Hips").z)
	pouch(b, "7a5236", -1, b.bone("J_Bip_C_Hips").z)
	scarf(b, "3f8f8a", "3f8f8a")
	goggles(b)


def thessaly(b):
	robe(b, "4a3566", "c9b6ff", 0.0, 0.13, 0.08)
	belt(b, "2f2444", GOLD)
	glasses(b, GOLD)


def orin(b):
	grid = robe(b, "232b5c", "aab6ff", 0.42, 0.10, b.bone("J_Bip_L_LowerLeg").z - 0.12, b.bone("J_Bip_C_UpperChest").z + 0.05)
	stars(b, grid)
	scarf(b, "aab6ff", "aab6ff")
	glasses(b, "cfd6e8", 0.031)


def nettie(b):
	robe(b, "d98a3a", "fff2d0", 0.0, 0.13, 0.24)
	apron(b, "4f9a9a", "ffe08a", b.bone("J_Bip_L_LowerLeg").z + 0.06)
	kerchief(b, "c8503f", "ffe08a")
	pouch(b, "6b4a32", 1)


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
	belt(b, "6b4a32", GOLD, z, 0.035, 0.03)


def zahra(b):
	robe(b, "a8324a", GOLD, 0.0, 0.16, 0.08)
	belt(b, GOLD, "ff9a3c", height=0.06)
	cape(b, "1f6f78", GOLD, b.bone("J_Bip_L_LowerLeg").z)
	chain(b, GOLD, "ff9a3c", 0.10)
	kerchief(b, "1f6f78", GOLD)
	pouch(b, "6b4a32", 1)
	for s in (-1, 1):
		e = b.eyes()
		b.solid("Earring", GOLD, lambda: bpy.ops.mesh.primitive_torus_add(major_radius=0.014, minor_radius=0.0025), "J_Bip_C_Head", (s * 0.082, b.bone("J_Bip_C_Head").y - 0.005, e.z - 0.055), (0, math.pi / 2, 0))


def kito(b):
	robe(b, "b98a55", "f3e3bd", 0.5, 0.05, b.bone("J_Bip_C_Hips").z - 0.2, b.bone("J_Bip_C_UpperChest").z + 0.06)
	scarf(b, "c8503f", "c8503f")
	scrolls(b)
	pouch(b, "6b4a32", 1, b.bone("J_Bip_C_Hips").z)
	pouch(b, "6b4a32", -1, b.bone("J_Bip_C_Hips").z)


def lumi(b):
	robe(b, "4b3f9a", "ffe9a0", 0.0, 0.18, 0.34)
	cape(b, "6f5fd0", "ffe9a0", b.bone("J_Bip_C_Hips").z + 0.02, 0.04)
	belt(b, "ffe9a0", "ff9cc6", height=0.03)
	lute(b)


def pim(b):
	robe(b, "f0a878", "fff4e0", 0.0, 0.12, 0.30)
	apron(b, "fff8ea", "e58a5a", b.bone("J_Bip_L_LowerLeg").z + 0.02)
	collar(b, "fff4e0", 0.018)


def marlow(b):
	robe(b, "4f6b3f", GOLD, 0.45, 0.08, b.bone("J_Bip_L_LowerLeg").z - 0.02, b.bone("J_Bip_C_UpperChest").z + 0.05)
	belt(b, "5a4032", GOLD, b.bone("J_Bip_C_Hips").z + 0.05)
	pouch(b, "8a5a3c", 1, b.bone("J_Bip_C_Hips").z + 0.01)
	pouch(b, "8a5a3c", -1, b.bone("J_Bip_C_Hips").z + 0.01)


def vesper(b):
	robe(b, "2a2f5c", "c8d4f0", 0.0, 0.14, 0.08)
	belt(b, "c8d4f0", "8dd8ff", height=0.045)
	cape(b, "3f5f9a", "c8d4f0", b.bone("J_Bip_L_LowerLeg").z - 0.1)
	chain(b, "c8d4f0", "8dd8ff", 0.09)


def wren(b):
	robe(b, "d987a8", "fff4e0", 0.0, 0.14, 0.28)
	belt(b, "8a4a6a", GOLD, height=0.04)
	cape(b, "fff0e4", "d987a8", b.bone("J_Bip_C_Hips").z + 0.06, 0.04)


def folk_dress(b):
	robe(b, "efe8da", "a89a86", 0.0, 0.12, 0.30)
	belt(b, "7a5a42", GOLD, height=0.04)


def folk_apron(b):
	robe(b, "efe8da", "a89a86", 0.0, 0.12, 0.24)
	apron(b, "fbf6ea", "b8a890", b.bone("J_Bip_L_LowerLeg").z + 0.03)


def folk_vest(b):
	robe(b, "efe8da", "a89a86", 0.55, 0.03, b.bone("J_Bip_C_Hips").z - 0.12, b.bone("J_Bip_C_UpperChest").z + 0.05)
	belt(b, "7a5a42", GOLD, b.bone("J_Bip_C_Hips").z + 0.05)
	collar(b, "c9bda6", 0.02, 0.008)


def folk_coat(b):
	robe(b, "efe8da", "a89a86", 0.45, 0.08, b.bone("J_Bip_L_LowerLeg").z, b.bone("J_Bip_C_UpperChest").z + 0.05)
	pouch(b, "7a5a42", 1)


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
	"Vesper": ("HairSample_Female", "Vita", "e8eef8", "6fc8d8", [("Tops", "3a4478", None), ("Shoes", "2a2f4c", None)], vesper),
	"Wren": ("HairSample_Female", "Sendagaya_Shino", "4a3444", "a86fc0", [("Tops", "f6dde6", None), ("Shoes", "8a4a6a", None)], wren),
	"Folk_A": ("HairSample_Female", "Sendagaya_Shibu", "7a5238", "7a6a4a", [("Tops", "f4eee2", None), ("Shoes", "c8b8a8", None)], folk_dress),
	"Folk_B": ("HairSample_Female", "Victoria_Rubin", "a8683a", "5f8a6a", [("Tops", "f4eee2", None), ("Shoes", "c8b8a8", None)], folk_apron),
	"Folk_C": ("HairSample_Male", "Sakurada_Fumiriya", "4a3a34", "5a7a9a", [("Tops", "f4eee2", None), ("Bottoms", "b8ab98", None), ("Shoes", "c8b8a8", None)], folk_vest),
	"Folk_D": ("Sakurada_Fumiriya", "HairSample_Male", "9a9298", "7a6048", [("Tops", "f4eee2", None), ("AccessoryNeck", "b0785a", None), ("Bottoms", "b8ab98", None), ("Shoes", "c8b8a8", None)], folk_coat),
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
	"Folk_A": ((0.9, 0.76, 0.66), {"MTH_Fun": 0.4}), "Folk_B": ((0.6, 0.4, 0.29), {"MTH_Fun": 0.5}),
	"Folk_C": ((0.72, 0.52, 0.4), {"MTH_Fun": 0.4}), "Folk_D": ((0.94, 0.82, 0.74), {"MTH_Fun": 0.3}),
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
	dress(b)
	bpy.ops.object.select_all(action="DESELECT")
	for o in b.gear:
		o.select_set(True)
	bpy.context.view_layer.objects.active = b.gear[0]
	bpy.ops.object.join()
	gear = b.gear[0]
	gear.name = "Gear"
	attach(b, gear)
	shrink()
	meta = b.arm.data.vrm_addon_extension
	meta.vrm0.meta.title = f"Bloomworks {name}"
	bpy.data.orphans_purge(do_recursive=True)
	bpy.ops.export_scene.vrm(filepath=str(OUT / f"{name}.vrm"))
	print("WROTE", name, (OUT / f"{name}.vrm").stat().st_size // 1000, "KB")
	if PREVIEW:
		preview(name)
