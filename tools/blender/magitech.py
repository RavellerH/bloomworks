# The machines as a witch of Moonwell would have them: pearl glaze, blush and lilac enamel, rose gold drawn out
# into vines, a flower to put things in and a petal to let them out, and a crystal that holds the light.
# Run: blender -b --python tools/blender/magitech.py -- [out folder] [names...]
# As in make_machines.py: one 2 m cell, origin at floor centre, Blender +Y is the way out (Godot -Z).
import math
import random
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import craft
from craft import pipe, soften, _object
from make_machines import cyl, gem, lathe, material, part, reset, sphere, torus

ROOT = Path(__file__).resolve().parents[2]
COLORS = {
	"pearl": "ece4ea", "mist": "b7b2dc", "lilac": "8f83cc", "plum": "4b4590", "night": "2f2f66", "rosegold": "d3936f", "brass": "d9b06a", "satin": "7c86d2", "ink": "272244", "rose": "d98aa6",
	"skyglaze": "6fb2e2", "violetglaze": "8f6fd4", "aura": "c79bff", "auraroses": "ff9cc4", "aurasky": "7fe0ff", "spark": "ffe08a", "ember": "ff9a5c", "silk": "e6e4f6", "glass": "9fdcf0",
	"terra": "c4705a", "copper": "c9764c", "mint": "86c9b4", "azure": "5a8ce0", "silver": "c9d4ec", "honey": "d9ad72", "bark": "8a5d4c", "rosedye": "e07aa8", "amber": "dc9a48", "leaf": "7fb872", "auramint": "8ff5cc",
}
GLOWS = {"aura": 0.6, "auraroses": 0.6, "aurasky": 0.6, "spark": 0.5, "ember": 0.8, "glass": 0.35, "auramint": 0.6}
craft.KINDS.update({"amber": craft.GLAZE, "leaf": craft.GLAZE, "auramint": craft.GLOW, "terra": craft.GLAZE, "copper": craft.METAL, "mint": craft.GLAZE, "azure": craft.GLAZE, "silver": craft.METAL, "honey": craft.WOOD, "bark": craft.WOOD, "rosedye": craft.CLOTH, "pearl": craft.GLAZE, "blush": craft.GLAZE, "lilac": craft.GLAZE, "plum": craft.GLAZE, "rosegold": craft.METAL, "satin": craft.CLOTH, "silk": craft.CLOTH,
	"ink": craft.STONE, "skyglaze": craft.GLAZE, "violetglaze": craft.GLAZE, "aura": craft.GLOW, "auraroses": craft.GLOW, "aurasky": craft.GLOW, "ember": craft.GLOW, "mist": craft.GLAZE, "night": craft.GLAZE, "brass": craft.METAL, "rose": craft.CLOTH, "glass": craft.GLOW})


def paint(c):
	"""A material whose colour comes out in the game as it is written here (the older scripts' come out paler)."""
	new = c not in bpy.data.materials
	m = material(c, COLORS[c], GLOWS.get(c, 0.0))
	if new:
		rgb = [int(COLORS[c][i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
		rgb = [v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in rgb]
		for name in ("Base Color", "Emission Color") if c in GLOWS else ("Base Color",):
			m.node_tree.nodes["Principled BSDF"].inputs[name].default_value = (*rgb, 1.0)
	return m


def dot(name, at, r, color, scale=(1, 1, 1)):
	bm = bmesh.new()
	bmesh.ops.create_icosphere(bm, subdivisions=2 if r > 0.04 else 1, radius=r)
	return part(name, bm, paint(color), loc=at, scale=scale)


def smooth(points, fine=4):
	"""More points along a profile, on a round line through them."""
	out = []
	for i in range(len(points) - 1):
		a, b, c, d = (Vector(points[max(0, min(len(points) - 1, i + k))]) for k in (-1, 0, 1, 2))
		for j in range(fine):
			t = j / fine
			q = 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)
			out.append((max(q.x, 0.0), q.y))
	return out + [tuple(points[-1])]


def at_height(profile, z):
	for (r0, z0), (r1, z1) in zip(profile, profile[1:]):
		if z0 <= z <= z1 and z1 > z0:
			return r0 + (r1 - r0) * (z - z0) / (z1 - z0)
	return profile[-1][0]


def scale_petal(name, profile, a, z0, z1, wide, color, off=0.012, lift=0.05):
	"""A petal that lies along a turned body from z0 up to z1, its tip a little away from it."""
	rows, cols = 10, 6
	bm = bmesh.new()
	grid = []
	for i in range(rows + 1):
		t = i / rows
		z = z0 + (z1 - z0) * t
		r = at_height(profile, z)
		w = wide * (0.86 + 0.14 * math.sin(math.pi * t)) if t < 0.45 else wide * math.sqrt(max(1 - ((t - 0.45) / 0.55) ** 2.3, 0.0)) + 0.004
		row = []
		for j in range(cols + 1):
			u = -1 + 2 * j / cols
			b = a + u * w / max(r, 0.12)
			far = r + off + lift * t ** 3 + 0.016 * (1 - u * u)
			row.append(bm.verts.new((far * math.cos(b), far * math.sin(b), z)))
		grid.append(row)
	for p, q in zip(grid, grid[1:]):
		for j in range(cols):
			bm.faces.new((p[j], p[j + 1], q[j + 1], q[j]))
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	ob = _object(name, bm, paint(color))
	mod = ob.modifiers.new("Solid", "SOLIDIFY")
	mod.thickness = 0.018
	mod.offset = 0
	return soften(ob, 0)


def letters(z, high, r0, r1, n, back="plum", color="aura", bead=0.012):
	"""A band of letters round something, between two wires."""
	part("Letter band", lathe([(r0 - 0.02, z - high / 2), (r0 + 0.006, z - high / 2), (r1 + 0.006, z + high / 2), (r1 - 0.02, z + high / 2)], 40), paint(back))
	for r, up in ((r0, -0.5), (r1, 0.5)):
		part("Letter wire", torus(r + 0.008, bead, 40, 6), paint("rosegold"), loc=(0, 0, z + up * high))
	runes("Letters", (r0 + r1) / 2 + 0.008, z, n, color, high * 0.72, True)


# ---- The kit ----

def wave(a, n, deep):
	"""How far out the edge of a flower with n petals is, at angle a."""
	return 1.0 - deep * (1.0 - abs(math.sin(n * a / 2.0)) ** 0.7)


def rings(name, loops, color, soft=0.0, caps=(True, True)):
	"""A skin over loops of points, all of the same number."""
	bm = bmesh.new()
	made = [[bm.verts.new(p) for p in loop] for loop in loops]
	n = len(made[0])
	for a, b in zip(made, made[1:]):
		for k in range(n):
			bm.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))
	if caps[0]:
		bm.faces.new(list(reversed(made[0])))
	if caps[1]:
		bm.faces.new(made[-1])
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	return soften(_object(name, bm, paint(color)), soft)


def flower(name, z, high, r, n, color, deep=0.09, seg=6, at=(0, 0)):
	"""A plate with a petalled edge."""
	count = n * seg
	loops = []
	for grow, up in ((0.97, 0.0), (1.0, 0.35), (0.985, 0.82), (0.94, 1.0)):
		loops.append([(at[0] + r * grow * wave(a, n, deep) * math.cos(a), at[1] + r * grow * wave(a, n, deep) * math.sin(a), z + high * up) for a in (math.tau * k / count for k in range(count))])
	return rings(name, loops, color)


def foot(r=0.84, n=12, lit="aurasky"):
	"""What every machine stands on: petals, and a dark plate with a circuit of light let into it."""
	flower("Foot", 0.0, 0.10, r, n, "pearl")
	flower("Foot step", 0.095, 0.06, r * 0.88, n, "mist")
	part("Foot bead", torus(r * 0.785, 0.016, 40, 6), paint("rosegold"), loc=(0, 0, 0.165))
	part("Foot top", lathe([(0, 0.13), (r * 0.78, 0.13), (r * 0.78, 0.166), (0, 0.17)], 40), paint("night"))
	lines = []
	z = 0.173
	def line(points, w=0.011):
		points = [Vector((x, y, 0)) for x, y in points]
		for a, b in zip(points, points[1:]):
			mid, way = (a + b) / 2, (b - a)
			bm = bmesh.new()
			bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation((mid.x, mid.y, z)) @ Matrix.Rotation(math.atan2(way.y, way.x), 4, "Z") @ Matrix.Diagonal((way.length + w, w, 0.008, 1.0)))
			lines.append(_object("Circuit", bm, paint(lit)))
	for k in range(8):
		a = math.tau * k / 8 + 0.2
		at = lambda rr, aa: (r * rr * math.cos(aa), r * rr * math.sin(aa))
		turn = 0.22 if k % 2 else -0.22
		line([at(0.30, a), at(0.50, a), at(0.60, a + turn), at(0.70, a + turn)])
		dot("Circuit end", (*at(0.72, a + turn), z), 0.022, "spark" if k % 2 else lit, (1, 1, 0.5))
	join(lines)
	for k in range(n):
		a = math.tau * (k + 0.5) / n
		dot("Foot stud", (r * 0.915 * math.cos(a), r * 0.915 * math.sin(a), 0.102), 0.021, "rosegold", (1, 1, 0.6))
	return 0.170


def gear(name, at, r, teeth, high=0.05, color="rosegold", wide=0.30, spokes=5, turn=0.0):
	"""A wheel that lies flat; it can be part of something the game turns."""
	step = [(0.0, 0.86), (0.18, 0.86), (0.30, 1.0), (0.62, 1.0), (0.74, 0.86)]
	edge = [(math.tau * (k + t) / teeth + turn, g) for k in range(teeth) for t, g in step]
	outer = lambda z, grow=1.0: [(r * g * grow * math.cos(a), r * g * grow * math.sin(a), z) for a, g in edge]
	inner = lambda z: [(r * (0.86 - wide) * math.cos(a), r * (0.86 - wide) * math.sin(a), z) for a, g in edge]
	made = [rings(name, [outer(0), outer(high), inner(high), inner(0), outer(0)], color, 0, (False, False))]
	if spokes:
		for k in range(spokes):
			made.append(craft.slab(name, (0, 0, 0), (r * (0.90 - wide), high * 0.9, high * 0.6), paint(color), 0))
			a = math.tau * k / spokes
			made[-1].matrix_world = Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((r * (0.90 - wide) / 2, 0, high / 2))
		made.append(part(name, cyl(r * 0.20, r * 0.17, high * 1.5, 14), paint("brass")))
	ob = join(made, name)
	ob.location = at
	return ob


def gauge(at, r, yaw=0.0, lit="spark", needle=0.6):
	"""A little dial with a hand, seen from +Y when yaw is 0."""
	made = [part("Gauge", lathe([(0, 0), (r, 0), (r, 0.03), (r * 0.86, 0.045), (r * 0.80, 0.030), (0, 0.030)], 14), paint("rosegold")),
		part("Gauge face", cyl(r * 0.8, r * 0.8, 0.006, 14), paint("pearl"), loc=(0, 0, 0.030))]
	for k in range(5):
		a = math.radians(-30 + 60 * k)
		made.append(craft.slab("Gauge mark", (0, 0, 0), (r * 0.16, r * 0.07, 0.006), paint("plum"), 0))
		made[-1].matrix_world = Matrix.Translation((r * 0.62 * math.cos(a), r * 0.62 * math.sin(a), 0.038)) @ Matrix.Rotation(a, 4, "Z")
	a = math.radians(-30 + 240 * needle)
	made.append(craft.slab("Gauge hand", (0, 0, 0), (r * 0.62, r * 0.10, 0.008), paint("auraroses"), 0))
	made[-1].matrix_world = Matrix.Translation((r * 0.24 * math.cos(a), r * 0.24 * math.sin(a), 0.046)) @ Matrix.Rotation(a, 4, "Z")
	made.append(part("Gauge pin", cyl(r * 0.13, r * 0.08, 0.02, 6), paint("brass"), loc=(0, 0, 0.050)))
	ob = join(made, "Gauge")
	ob.matrix_world = Matrix.Translation(at) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Rotation(-math.pi / 2, 4, "X")
	return ob


def glass(points, r, lit="glass", collars=(0.0, 1.0)):
	"""A glass pipe with light running in it, held in rings of rose gold."""
	points = [Vector(p) for p in points]
	tube("Light pipe", points, r, lit, 8)
	n = len(points) - 1
	for t in collars:
		i = min(int(t * n), n - 1)
		way = (points[i + 1] - points[i]).normalized()
		at = points[i] if t < 1 else points[n]
		tube("Pipe collar", [at - way * r * 0.7, at + way * r * 0.7], r * 1.45, "rosegold", 9)
		tube("Pipe collar", [at - way * r * 0.95, at + way * r * 0.95], r * 1.22, "brass", 9)
	for t in (0.28, 0.72):      # a wire wound about it
		i = int(t * n)
		way = (points[min(i + 1, n)] - points[i]).normalized()
		tube("Pipe ring", [points[i] - way * 0.006, points[i] + way * 0.006], r * 1.18, "rosegold", 10)


def plate(at, size, yaw=0.0, color="mist"):
	"""A riveted panel, seen from +Y."""
	turn = Matrix.Translation(at) @ Matrix.Rotation(yaw, 4, "Z")
	ob = craft.slab("Panel", (0, 0, 0), (size[0], 0.02, size[1]), paint(color), 0.006)
	ob.matrix_world = turn
	for x in (-1, 1):
		for z in (-1, 1):
			craft.slab("Rivet", tuple(turn @ Vector((x * (size[0] / 2 - 0.022), 0.012, z * (size[1] / 2 - 0.022)))), (0.018, 0.012, 0.018), paint("rosegold"), 0, (0, 0, yaw))


def tube(name, points, r, color, seg=8, thin=None):
	"""A drawn wire through points; with `thin` it ends that fine."""
	points = [Vector(p) for p in points]
	bm = bmesh.new()
	loops = []
	s = None
	for i, p in enumerate(points):
		way = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
		if s is None:
			s = way.orthogonal().normalized()
		s = (s - way * s.dot(way)).normalized()
		t = way.cross(s)
		w = r if thin is None else r + (thin - r) * i / (len(points) - 1)
		loops.append([bm.verts.new(p + (s * math.cos(a) + t * math.sin(a)) * w) for a in (math.tau * k / seg for k in range(seg))])
	for a, b in zip(loops, loops[1:]):
		for k in range(seg):
			bm.faces.new((a[k], a[(k + 1) % seg], b[(k + 1) % seg], b[k]))
	bm.faces.new(loops[0])
	bm.faces.new(loops[-1])
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	return soften(_object(name, bm, paint(color)), 0)


def curve(a, b, c, d, n=16):
	a, b, c, d = (Vector(p) for p in (a, b, c, d))
	out = []
	for i in range(n + 1):
		t = i / n
		u = 1 - t
		out.append(a * u ** 3 + b * 3 * u * u * t + c * 3 * u * t * t + d * t ** 3)
	return out


def curl(name, at, right, up, r, color="rosegold", wire=0.018, turns=1.35, flip=1):
	"""A tendril that rolls itself up, in the plane of `right` and `up`, from `at`."""
	at, right, up = Vector(at), Vector(right).normalized(), Vector(up).normalized()
	mid = at + right * r * flip
	pts = []
	n = int(13 * turns)
	for i in range(n + 1):
		t = i / n
		a = math.pi + t * turns * math.tau
		w = r * (1 - 0.8 * t)
		pts.append(mid + right * flip * math.cos(a) * w + up * math.sin(-a) * w)
	tube(name, pts, wire, color, 6, wire * 0.55)
	dot(name + " end", pts[-1], wire * 1.7, color)


def moon(name, at, r, color="rosegold", thick=0.05, turn=0.0, yaw=0.0, fat=0.62):
	"""A crescent that stands up; it opens to the way `turn` says (degrees, 0 is up)."""
	n = 22
	outer = [(r * math.cos(a), r * math.sin(a)) for a in (math.radians(-52 - 256 * k / n) for k in range(n + 1))]
	lift = r * (1 - fat) * 1.25
	in_r = math.dist(outer[0], (0, 0))
	end = Vector(outer[0]) - Vector((lift, 0))
	inner_r = end.length
	a0 = math.atan2(outer[0][1], outer[0][0] - lift)
	a1 = math.atan2(outer[-1][1], outer[-1][0] - lift)
	sweep = (a1 - a0) % math.tau - math.tau
	inner = [(lift + inner_r * math.cos(a0 + sweep * k / n), inner_r * math.sin(a0 + sweep * k / n)) for k in range(n + 1)]
	bm = bmesh.new()
	rows = []
	for k in range(n + 1):
		o, i = Vector(outer[k]), Vector(inner[k])
		m = (o + i) / 2
		fine = thick * min(1.0, (o - i).length / (r * 0.4)) + 0.004
		rows.append([bm.verts.new(p) for p in ((o.x, 0, o.y), (m.x, fine / 2, m.y), (i.x, 0, i.y), (m.x, -fine / 2, m.y))])
	for a, b in zip(rows, rows[1:]):
		for k in range(4):
			bm.faces.new((a[k], a[(k + 1) % 4], b[(k + 1) % 4], b[k]))
	bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	ob = _object(name, bm, paint(color))
	ob.matrix_world = Matrix.Translation(at) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Rotation(math.radians(turn) - math.pi / 2, 4, "Y")
	return soften(ob, 0.004, 1)


def petal(name, at, out, long, wide, color, lean=0.0, curve_in=0.25, thick=0.022, tip=0.55):
	"""A petal that stands at `at`, its back to `out`, leaning in by `lean` and curling with its length."""
	at, out = Vector(at), Vector(out).normalized()
	side = Vector((-out.y, out.x, 0))
	rows, cols = 7, 4
	bm = bmesh.new()
	grid = []
	for i in range(rows + 1):
		t = i / rows
		w = wide * 0.5 * (math.sin(math.pi * min(t * 0.62 + 0.24, 1.0)) ** 0.8) * (1.0 if t < tip else math.sqrt(max(1 - ((t - tip) / (1 - tip)) ** 2, 0.0)) * 0.999 + 0.001)
		back = -math.sin(lean) * long * t - curve_in * long * t * t
		up = math.cos(lean) * long * t * (1 - 0.18 * curve_in * t)
		row = []
		for j in range(cols + 1):
			s = -1 + 2 * j / cols
			row.append(bm.verts.new(at + out * (back - w * 0.32 * s * s) + side * s * w + Vector((0, 0, up))))
		grid.append(row)
	for a, b in zip(grid, grid[1:]):
		for j in range(cols):
			bm.faces.new((a[j], a[j + 1], b[j + 1], b[j]))
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	ob = _object(name, bm, paint(color))
	mod = ob.modifiers.new("Solid", "SOLIDIFY")
	mod.thickness = thick
	mod.offset = 0
	return soften(ob, 0)


def lace(name, r, z, drop, n, color="pearl", r2=None):
	"""A scalloped hem round something, hanging from z."""
	count = n * 6
	r2 = r if r2 is None else r2
	loops = []
	for out, low in ((0.0, 0), (0.012, 0), (0.012, 1), (0.0, 1)):
		loops.append([((r + (r2 - r) * low + out) * math.cos(a), (r + (r2 - r) * low + out) * math.sin(a), z - low * drop * (0.35 + 0.65 * abs(math.sin(n * a / 2)) ** 0.6)) for a in (math.tau * k / count for k in range(count))])
	loops.append(loops[0])
	return rings(name, loops, color, 0, (False, False))


def bow(at, size, yaw=0.0, color="rose"):
	"""A tied ribbon, seen from +Y when yaw is 0."""
	turn = Matrix.Translation(at) @ Matrix.Rotation(yaw, 4, "Z")
	made = []
	for s in (-1, 1):
		loops = []      # a loop: round, pinched at the knot, hollow at the far end
		for i in range(8):
			t = i / 7
			tall = 0.05 + 0.30 * math.sin(math.pi * min(t, 0.80) / 1.6) ** 1.2
			deep = 0.05 + 0.13 * math.sin(math.pi * min(t, 0.85) / 1.7)
			mid = Vector((s * (0.06 + 0.80 * t), 0, 0.10 * t))
			loops.append([mid + Vector((s * 0.05 * t * math.cos(a) ** 2, deep * math.cos(a), tall * math.sin(a))) for a in (math.tau * k / 12 for k in range(12))])
		inner = [p.lerp(sum(loops[-1], Vector()) / 12, 0.22) for p in loops[-1]]
		loops += [inner, [p - Vector((s * 0.34, 0, 0.04)) for p in (q.lerp(sum(inner, Vector()) / 12, 0.55) for q in inner)]]
		made.append(rings("Bow", [[p * size for p in loop] for loop in loops], color))
		rows = [(0.0, 0.0, 0.07), (0.13, -0.26, 0.12), (0.27, -0.56, 0.17), (0.34, -0.86, 0.21)]
		side = [Vector((s * x - w, 0.05 * math.sin(k * 2.0), z - (0.09 if k == 3 else 0))) for k, (x, z, w) in enumerate(rows)]
		over = [Vector((s * x + w, 0.05 * math.sin(k * 2.0), z + (0.05 if k == 3 else 0))) for k, (x, z, w) in enumerate(rows)]
		made.append(rings("Bow tail", [[(a + Vector((0, 0.035, 0))) * size, (b + Vector((0, 0.035, 0))) * size, (b - Vector((0, 0.035, 0))) * size, (a - Vector((0, 0.035, 0))) * size] for a, b in zip(side, over)], color))
	for ob in made:
		ob.matrix_world = turn
	dot("Bow knot", at, size * 0.15, color, (0.9, 1.1, 1.15))


def runes(name, r, z, n, color="aura", high=0.05, up=False, at=(0, 0)):
	"""Letters of the game's own (Arcane.MARKS are like them) round a ring: bars, half moons and dots."""
	pieces = []
	for k in range(n):
		a = math.tau * k / n
		way = Matrix.Translation((at[0], at[1], z)) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((r, 0, 0)) @ (Matrix.Rotation(math.pi / 2, 4, "Y") if up else Matrix())
		def bar(x, y, sx, sy):
			bm = bmesh.new()
			bmesh.ops.create_cube(bm, size=1.0, matrix=way @ Matrix.Translation((x, y, 0)) @ Matrix.Diagonal((sx, sy, 0.012, 1.0)))
			pieces.append(_object(name, bm, paint(color)))
		h = high
		[lambda: (bar(0, 0, h, 0.010), bar(h * 0.3, h * 0.28, 0.010, h * 0.5)), lambda: (bar(0, -h * 0.22, h, 0.010), bar(0, h * 0.22, h * 0.6, 0.010)),
			lambda: (bar(h * 0.35, 0, 0.010, h * 0.7), bar(-h * 0.1, 0, h * 0.7, 0.010)), lambda: (bar(0, 0, h * 0.35, h * 0.35),)][(k * 7 + k // 3) % 4]()
	return join(pieces)


def join(pieces, name=None):
	bpy.context.view_layer.update()
	bpy.ops.object.select_all(action="DESELECT")
	for one in pieces:
		one.select_set(True)
	bpy.context.view_layer.objects.active = pieces[0]
	for one in pieces:
		bpy.context.view_layer.objects.active = one
		for mod in list(one.modifiers):
			bpy.ops.object.modifier_apply(modifier=mod.name)
	bpy.context.view_layer.objects.active = pieces[0]
	bpy.ops.object.join()
	if name:
		pieces[0].name = name
	return pieces[0]


def halo(name, at, r, n=12, color="aura", tilt=0.0):
	"""The ring of letters that turns about a crystal. The game turns whatever is called Spin."""
	band = part(name, lathe([(r - 0.035, -0.008), (r + 0.035, -0.008), (r + 0.035, 0.008), (r - 0.035, 0.008), (r - 0.035, -0.008)], 40), paint("rosegold"))
	gone = [band, runes(name + " letters", r, 0.012, n, color, 0.045)]
	for k in range(3):
		a = math.tau * k / 3
		gone.append(dot(name + " pearl", ((r + 0.035) * math.cos(a), (r + 0.035) * math.sin(a), 0), 0.032, "pearl"))
	ob = join(gone, name)
	ob.location = at
	return ob


def crystal(at, r, h, color="aura", tilt=(0, 0, 0)):
	"""Cut like a brilliant drop, floor point down."""
	ob = part("Crystal", lathe([(0, 0), (r * 0.62, h * 0.24), (r, h * 0.56), (r * 0.72, h * 0.78), (r * 0.30, h * 0.94), (0, h)], 7), paint(color), loc=at, rot=tilt, smooth=False)
	return ob


# ---- The way in and the way out ----

def lily(name, rim, mouth=1.0, body=-0.55, side=0):
	"""A flower on its side, open to the ribbon that feeds the machine."""
	n = 6
	count = n * 4
	def loop(y, r, deep, inside=0.0):
		out = []
		for k in range(count):
			a = math.tau * k / count + math.pi / 6
			w = max(r * wave(a, n, deep) - inside, 0.01)
			curl_back = 0.05 * deep / 0.2 * (wave(a, n, 1.0) - 0.5)
			out.append((w * 1.22 * math.cos(a), y - curl_back * (1 if inside == 0 else 1), 0.57 + w * 0.93 * math.sin(a)))
		return out
	shape = [(body, 0.15, 0.0), (body - 0.10, 0.165, 0.0), (body - 0.22, 0.20, 0.03), (-0.88, 0.265, 0.09), (-0.955, 0.325, 0.16)]
	shape = [(y, r * mouth, d) for y, r, d in shape]
	made = [rings(name, [loop(*s) for s in shape] + [loop(y, r, d, 0.016) for y, r, d in reversed(shape)], "pearl", 0, (False, False))]
	last = shape[-1]
	edge = loop(last[0], last[1], last[2], 0.008)
	made.append(tube(name + " rim", edge + edge[:2], 0.019, rim, 5))
	made.append(rings(name + " throat", [loop(body - 0.05, 0.150 * mouth, 0.0, 0.0), loop(body - 0.045, 0.148 * mouth, 0, 0.0)], "ink"))
	for z in (body - 0.03,):
		made.append(part(name + " collar", torus(0.165 * mouth, 0.026, 20, 5), paint("rosegold"), loc=(0, z, 0.57), rot=(90, 0, 0), scale=(1.22, 0.93, 1)))
	for s in (-1, 1):
		made.append(tube(name + " stem", curve((s * 0.10, body - 0.18, 0.40), (s * 0.24, body - 0.30, 0.34), (s * 0.12, body - 0.34, 0.12), (s * 0.26, body - 0.30, 0.02), 9), 0.022, "rosegold", 6))
	if side:
		bpy.context.view_layer.update()
		for one in made:
			one.matrix_world = Matrix.Rotation(-side * math.pi / 2, 4, "Z") @ one.matrix_world


def tongue(body=0.60):
	"""A petal at the front that lets things down on to the next ribbon, with the way worked in it."""
	rows, cols = 10, 10
	far = 1.03
	bm = bmesh.new()
	grid = []
	def spot(t, s, up=0.0):
		y = body + (far - body) * t
		w = 0.19 + 0.13 * math.sin(math.pi * min(t, 0.86) / 1.72)
		z = 0.60 - 0.15 * t
		y += 0.0 if t < 0.85 else -0.05 * abs(s) ** 2.2 * (t - 0.85) / 0.15
		return Vector((s * w, y, z + 0.115 * abs(s) ** 3.0 * (1 - 0.35 * t) + up))
	for i in range(rows + 1):
		grid.append([bm.verts.new(spot(i / rows, -1 + 2 * j / cols)) for j in range(cols + 1)])
	for a, b in zip(grid, grid[1:]):
		for j in range(cols):
			bm.faces.new((a[j], a[j + 1], b[j + 1], b[j]))
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	ob = _object("Slide", bm, paint("pearl"))
	mod = ob.modifiers.new("Solid", "SOLIDIFY")
	mod.thickness = 0.022
	mod.offset = 0
	soften(ob, 0)
	edge = [spot(t / 10, -1) for t in range(11)] + [spot(1, -1 + 2 * j / 10) for j in range(1, 10)] + [spot(1 - t / 10, 1) for t in range(11)]
	tube("Slide rim", edge, 0.017, "rosegold", 8)
	tilt = math.atan2(0.15, far - body)
	for i in range(3):
		t = 0.30 + 0.24 * i
		for s in (-1, 1):
			craft.slab("Slide chevron", tuple(spot(t, s * 0.175, 0.016)), (0.13, 0.032, 0.010), paint("spark"), 0, (-tilt, 0, -s * 0.75))
	part("Slide collar", torus(0.20, 0.030, 28, 8), paint("rosegold"), loc=(0, body - 0.005, 0.70), rot=(90, 0, 0), scale=(1.12, 0.86, 1))
	part("Slide mouth", cyl(0.205, 0.19, 0.10, 28), paint("pearl"), loc=(0, body - 0.02, 0.70), rot=(90, 0, 0), scale=(1.12, 0.86, 1))
	part("Slide dark", cyl(0.17, 0.17, 0.012, 24), paint("ink"), loc=(0, body + 0.004, 0.70), rot=(90, 0, 0), scale=(1.12, 0.86, 1))
	mid = (body + far) / 2 + 0.06
	tube("Slide stem", curve((0, mid, 0.50), (0, mid + 0.10, 0.30), (0, mid - 0.14, 0.22), (0, mid, 0.03)), 0.026, "rosegold", 10)
	flower("Slide foot", 0.0, 0.035, 0.12, 6, "rosegold", 0.12, 6, (0, mid))


# ---- The machines ----

def spin(pieces, at=(0, 0, 0)):
	"""Things on one upright axle, which the game turns together."""
	ob = join(pieces, "SpinWorks")
	bpy.context.scene.cursor.location = at
	bpy.ops.object.select_all(action="DESELECT")
	ob.select_set(True)
	bpy.context.view_layer.objects.active = ob
	bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
	return ob


def cauldron():
	"""Wide and low: a bowl in a ring gear, fed with light through two glass pipes, and a moon that keeps an eye on it."""
	top = foot(0.86)
	pot = [(0, 0.34), (0.32, 0.35), (0.54, 0.42), (0.675, 0.56), (0.71, 0.70), (0.67, 0.84), (0.60, 0.915), (0.62, 0.955), (0.585, 0.965), (0.565, 0.92), (0.62, 0.80), (0.62, 0.62), (0.44, 0.48), (0, 0.44)]
	soften(part("Pot", lathe(smooth(pot[:7], 3)[:-1] + pot[6:], 44), paint("lilac")), 0)
	part("Rim", torus(0.605, 0.034, 44, 8), paint("rosegold"), loc=(0, 0, 0.955))
	lace("Hem", 0.615, 0.925, 0.13, 16, "pearl", 0.685)
	letters(0.665, 0.10, 0.703, 0.712, 22, "night", "aurasky")
	part("Brew", lathe([(0, 0.875), (0.582, 0.875), (0.582, 0.895), (0, 0.90)], 36), paint("aura"))
	bubbles = bpy.data.objects.new("Bubbles", None)
	bpy.context.scene.collection.objects.link(bubbles)
	for x, y, r in ((0.2, 0.1, 0.06), (-0.25, 0.2, 0.045), (0.05, -0.3, 0.05), (-0.1, -0.05, 0.035), (0.32, -0.16, 0.03)):
		part("Bubble", sphere(r, 10), paint("aura"), loc=(x, y, 0.91)).parent = bubbles
	spin([gear("Ring gear", (0, 0, 0.445), 0.76, 30, 0.055, "rosegold", 0.17, 0), gear("Core gear", (0, 0, top + 0.03), 0.30, 14, 0.05, "brass", 0.40, 5)])
	for k in range(4):
		a = math.tau * (k + 0.5) / 4
		o = Vector((math.cos(a), math.sin(a), 0))
		tube("Leg", curve(o * 0.50 + Vector((0, 0, 0.42)), o * 0.62 + Vector((0, 0, 0.36)), o * 0.46 + Vector((0, 0, 0.27)), o * 0.58 + Vector((0, 0, top + 0.01)), 10), 0.036, "pearl", 10, 0.026)
		dot("Leg shoe", o * 0.58 + Vector((0, 0, top + 0.02)), 0.046, "rosegold", (1, 1, 0.7))
	crystal((0, 0, top + 0.07), 0.11, 0.20, "aurasky")
	for s in (-1, 1):
		glass(curve((s * 0.54, -0.56, top - 0.05), (s * 0.70, -0.72, 0.55), (s * 0.68, -0.70, 1.12), (s * 0.44, -0.42, 0.99), 14), 0.036)
		lily("Lily", "violetglaze", body=-0.62, side=s)
		tube("Vine", curve((s * 0.61, 0, 0.95), (s * 0.80, 0, 1.18), (s * 0.48, 0, 1.52), (s * 0.115, 0, 1.49), 16), 0.026, "rosegold", 8, 0.016)
		curl("Vine curl", (s * 0.575, 0, 1.30), (s, 0, 0), (0, 0, 1), 0.065, wire=0.014)
	moon("Moon", (0, 0, 1.545), 0.16, "pearl", 0.075)
	crystal((0, 0, 1.13), 0.055, 0.20, "aurasky")
	tube("Drop thread", [(0, 0, 1.39), (0, 0, 1.32)], 0.007, "spark", 6)
	gauge((0.44, 0.555, 0.82), 0.085, -0.67, needle=0.7)
	bow((-0.42, 0.585, 0.83), 0.15, 0.62)
	lily("Lily", "skyglaze", body=-0.62)
	tongue(0.74)


def kiln():
	"""Tall: a bud of glazed plates shut round a fire, with a turning crown of teeth that lets the heat out through a glass flue."""
	foot(0.82)
	kiln_core()
	lily("Lily", "skyglaze", body=-0.60)
	tongue(0.66)


def kiln_core(top=0.170, flue=True):
	body = smooth([(0.50, top), (0.575, 0.36), (0.59, 0.60), (0.55, 0.88), (0.43, 1.15), (0.28, 1.36), (0.18, 1.46)], 4)
	soften(part("Oven", lathe([(0, top)] + body + [(0, 1.47)], 36), paint("night")), 0)
	front = lambda a: abs(math.remainder(a - math.pi / 2, math.tau))
	for z0, z1, n, turn, color, wide in ((0.98, 1.47, 7, 0.0, "pearl", 0.20), (0.62, 1.22, 9, 0.5, "mist", 0.215), (top, 0.88, 10, 0.0, "pearl", 0.205)):
		for k in range(n):
			a = math.pi / 2 + math.tau * (k + turn) / n
			if z0 < 0.8 and front(a) < 0.5:
				continue
			scale_petal("Petal", body, a, z0, z1, wide, color)
	letters(top + 0.055, 0.09, 0.575, 0.60, 20, "night", "ember")
	arch = [Vector((0.235 * math.cos(a), 0, 0.60 + 0.30 * math.sin(a))) for a in (math.pi * k / 14 for k in range(15))]
	arch = [Vector((0.235, 0, 0.36))] + arch + [Vector((-0.235, 0, 0.36))]
	back = [p + Vector((0, 0.50, 0)) for p in arch]
	face = [p + Vector((0, 0.655, 0)) for p in arch]
	rings("Fire door", [back, face], "lilac")
	tube("Fire door frame", face, 0.032, "rosegold", 8)
	small = [Vector((p.x * 0.84, 0.662, 0.38 + (p.z - 0.36) * 0.90)) for p in arch]
	rings("Fire", [[p + Vector((0, -0.01, 0)) for p in small], small], "ember")
	for big, y, color in ((0.72, 0.667, "spark"), (0.40, 0.672, "silk")):      # white hot in the middle
		core = [Vector((p.x * big, y, 0.37 + (p.z - 0.37) * big)) for p in small]
		rings("Fire heart", [[p + Vector((0, -0.008, 0)) for p in core], core], color)
	for q in (-0.12, 0.0, 0.12):
		tube("Fire bar", [(q, 0.690, 0.35), (q, 0.690, 0.62)], 0.012, "ink", 5)
	tube("Fire bar", [(-0.20, 0.692, 0.50), (0.20, 0.692, 0.50)], 0.012, "ink", 5)
	dot("Door jewel", (0, 0.675, 0.935), 0.045, "aurasky")
	for s in (-1, 1):
		curl("Door curl", (s * 0.07, 0.665, 0.945), (s, 0, 0), (0, 0, 1), 0.055, wire=0.014)
		glass(curve((s * 0.56, 0.16, top + 0.02), (s * 0.94, 0.16, 0.62), (s * 0.82, 0.10, 1.35), (s * 0.24, 0.02, 1.50), 16), 0.034, "ember")
	gauge((0.335, 0.52, 0.93), 0.075, -0.55, needle=0.85)
	soften(part("Collar", lathe([(0.19, 1.44), (0.25, 1.47), (0.25, 1.52), (0.17, 1.55), (0, 1.55)], 28), paint("rosegold")), 0.004, 1)
	spin([gear("Crown gear", (0, 0, 1.58), 0.36, 16, 0.055, "rosegold", 0.20, 6), halo("Crown letters", (0, 0, 1.86 if flue else 1.68), 0.26, 12, "aurasky")])
	if not flue:
		return
	tube("Flue", [(0, 0, 1.55), (0, 0, 1.72), (0, 0, 1.90), (0, 0, 2.04)], 0.085, "glass", 16)
	for z in (1.66, 1.86, 2.04):
		part("Flue ring", torus(0.092, 0.016, 24, 6), paint("rosegold"), loc=(0, 0, z))
	soften(part("Flue mouth", lathe([(0.092, 2.03), (0.10, 2.10), (0.165, 2.20), (0.15, 2.205), (0.08, 2.12), (0.075, 2.05)], 28), paint("lilac")), 0)
	part("Flue rim", torus(0.158, 0.014, 28, 6), paint("rosegold"), loc=(0, 0, 2.20))
	for s in (-1, 1):
		tube("Flue vine", curve((s * 0.158, 0, 2.20), (s * 0.24, 0, 2.28), (s * 0.19, 0, 2.40), (s * 0.075, 0, 2.40)), 0.013, "rosegold", 6)
	moon("Moon", (0, 0, 2.47), 0.105, "rosegold", 0.05)


def loom():
	"""Two harps with threads of light between them, wound on a drum with teeth, and the cloth coming down in a roll."""
	foot(0.86)
	loom_core()
	lily("Lily", "skyglaze")
	tongue(0.60)


def loom_core(top=0.170):
	for s in (-1, 1):
		x = s * 0.62
		tube("Harp post", curve((x, -0.34, top), (x, -0.44, 0.6), (x, -0.40, 1.1), (x, -0.26, 1.50), 14), 0.046, "pearl", 10, 0.036)
		tube("Harp neck", curve((x, -0.26, 1.50), (x, -0.02, 1.62), (x, 0.05, 1.30), (x, 0.36, 1.27), 14), 0.038, "pearl", 10, 0.030)
		tube("Harp body", curve((x, 0.36, 1.27), (x, 0.52, 1.02), (x, 0.42, 0.50), (x, 0.34, top), 14), 0.034, "mist", 10, 0.050)
		curl("Harp curl", (x, 0.36, 1.27), (0, 1, 0), (0, 0, 1), 0.075, wire=0.022)
		curl("Harp curl", (x, -0.27, 1.50), (0, -1, 0), (0, 0, 1), 0.085, wire=0.024)
		for y in (-0.36, 0.345):
			part("Harp shoe", lathe([(0, 0), (0.085, 0), (0.085, 0.03), (0.055, 0.09), (0, 0.09)], 16), paint("rosegold"), loc=(x, y, top - 0.005))
		glass(curve((x, -0.36, 0.55), (x + s * 0.20, -0.30, 0.75), (x + s * 0.20, 0.10, 0.80), (x, 0.34, 0.50), 12), 0.028)
	for name, y, z, r in (("Warp beam", -0.30, 1.43, 0.050), ("Breast beam", 0.36, 0.72, 0.045)):
		part(name, cyl(r, r, 1.24, 16), paint("rosegold"), loc=(-0.62, y, z), rot=(0, 90, 0))
	for s in (-1, 1):
		ob = gear("Beam gear", (0, 0, 0), 0.155, 12, 0.045, "brass", 0.30, 5)
		ob.matrix_world = Matrix.Translation((s * 0.50 - (0.022 if s > 0 else 0.022), -0.30, 1.43)) @ Matrix.Rotation(math.pi / 2, 4, "Y")
	part("Cloth roll", cyl(0.115, 0.115, 0.96, 24), paint("satin"), loc=(-0.48, 0.30, 0.50), rot=(0, 90, 0))
	for s in (-1, 1):
		part("Roll end", lathe([(0, 0), (0.15, 0), (0.15, 0.03), (0.06, 0.05), (0, 0.05)], 20), paint("rosegold"), loc=(s * 0.48, 0.30, 0.50), rot=(0, s * 90, 0))
	a, b = Vector((0, -0.27, 1.40)), Vector((0, 0.36, 0.77))
	half = a.lerp(b, 0.56)
	for k in range(19):
		x = -0.43 + 0.86 * k / 18
		tube("Thread", [a + Vector((x, 0, 0)), half + Vector((x, 0, 0))], 0.0065, "spark" if k % 6 == 3 else "aurasky" if k % 2 else "aura", 5)
	bm = bmesh.new()
	rows = []
	for i in range(13):
		t = i / 12
		p = half.lerp(b, min(t * 1.35, 1.0)) if t < 0.74 else b.lerp(Vector((0, 0.40, 0.56)), (t - 0.74) / 0.26) + Vector((0, 0.03 * math.sin(math.pi * (t - 0.74) / 0.26), 0))
		rows.append([bm.verts.new(p + Vector((-0.45 + 0.90 * j / 16, 0, 0.005 * math.sin(j * 1.9 + i)))) for j in range(17)])
	for p, q in zip(rows, rows[1:]):
		for j in range(16):
			bm.faces.new((p[j], p[j + 1], q[j + 1], q[j]))
	cloth = _object("Cloth", bm, paint("satin"))
	mod = cloth.modifiers.new("Solid", "SOLIDIFY")
	mod.thickness = 0.014
	mod.offset = 0
	soften(cloth, 0)
	way = (b - half).normalized()
	flat = Vector((0, -way.z, way.y))
	flat = flat if flat.z > 0 else -flat
	for k in range(5):      # a row of moons woven in
		ob = moon("Woven moon", (0, 0, 0), 0.052, "silk", 0.012, 0 if k % 2 else 180)
		ob.matrix_world = Matrix.Translation(half.lerp(b, 0.45) + Vector((-0.36 + 0.18 * k, 0, 0)) + flat * 0.016) @ Matrix.Rotation(math.atan2(way.z, way.y) + math.pi / 2, 4, "X") @ ob.matrix_world
	part("Reed", cyl(0.022, 0.022, 1.0, 12), paint("rosegold"), loc=(-0.5, half.y - 0.005, half.z + 0.018), rot=(0, 90, 0))
	part("Shuttle", sphere(0.06, 14), paint("pearl"), loc=(0.16, half.y - 0.10, half.z + 0.14), scale=(2.3, 0.62, 0.62))
	crystal((0.16, half.y - 0.10, half.z + 0.155), 0.028, 0.08, "aurasky")
	tube("Crest", curve((-0.62, -0.26, 1.50), (-0.3, -0.26, 1.82), (0.3, -0.26, 1.82), (0.62, -0.26, 1.50), 18), 0.024, "rosegold", 8)
	moon("Moon", (0, -0.26, 1.86), 0.12, "pearl", 0.06)
	for s in (-1, 1):
		curl("Crest curl", (s * 0.12, -0.26, 1.74), (s, 0, 0), (0, 0, -1), 0.06, wire=0.014)
	spin([halo("Letters", (0, -0.26, 1.62), 0.17, 9, "aurasky"), gear("Crest gear", (0, -0.26, 1.645), 0.105, 10, 0.03, "brass", 0.30, 0)], (0, -0.26, 1.62))
	crystal((0, -0.26, 1.55), 0.045, 0.15, "aurasky")
	gauge((-0.62, 0.405, 0.98), 0.072, 0.0, needle=0.4)
	bow((0.62, 0.50, 1.03), 0.14)


def crystal_chipper():
	"""The tallest: a derrick of pearl with a screw of rose gold in it, a crystal for its bit, and a drive wheel over its head."""
	top = foot(0.84)
	soften(part("Geode", lathe([(0, top), (0.36, top), (0.52, 0.30), (0.575, 0.42), (0.55, 0.44), (0.49, 0.34), (0, 0.27)], 36), paint("pearl")), 0)
	part("Geode rim", torus(0.565, 0.020, 40, 6), paint("rosegold"), loc=(0, 0, 0.432))
	random.seed(4)
	for k in range(13):
		a = k * 2.4
		r = 0.10 + 0.024 * k
		h = random.uniform(0.20, 0.34)
		ob = part("Crystal grown", lathe([(0, 0), (0.062, 0), (0.070, h * 0.68), (0, h)], 6), paint(("aurasky", "aura", "auraroses", "aurasky")[k % 4]), smooth=False)
		ob.matrix_world = Matrix.Translation((r * math.cos(a), r * math.sin(a), 0.25)) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Rotation(math.radians(14 + r * 62), 4, "Y")
	for k in range(4):
		a = math.tau * (k + 0.5) / 4
		o = Vector((math.cos(a), math.sin(a), 0))
		tube("Mast", curve(o * 0.72 + Vector((0, 0, top)), o * 0.80 + Vector((0, 0, 1.0)), o * 0.36 + Vector((0, 0, 1.5)), o * 0.27 + Vector((0, 0, 2.18)), 16), 0.046, "pearl", 10, 0.030)
		part("Mast shoe", lathe([(0, 0), (0.095, 0), (0.095, 0.03), (0.06, 0.10), (0, 0.10)], 16), paint("rosegold"), loc=o * 0.72 + Vector((0, 0, top - 0.01)))
	for z, r in ((1.02, 0.635), (1.55, 0.405)):
		part("Mast hoop", torus(r, 0.020, 36, 6), paint("rosegold"), loc=(0, 0, z))
	letters(2.10, 0.12, 0.30, 0.30, 12, "night", "aurasky")
	soften(part("Head", lathe([(0, 2.02), (0.26, 2.02), (0.29, 2.05), (0.29, 2.16), (0.33, 2.19), (0.33, 2.23), (0, 2.23)], 32), paint("lilac")), 0.004, 1)
	soften(part("Dome", lathe(smooth([(0.20, 2.32), (0.19, 2.40), (0.12, 2.48), (0.0, 2.51)], 3), 28), paint("lilac")), 0)
	screw = []
	part_r, turns = 0.115, 5
	bm = bmesh.new()
	n = turns * 14
	rows = []
	for i in range(n + 1):
		a = math.tau * i / 14
		z = 0.98 + 0.98 * i / n
		grow = min(1.0, i / 12 + 0.35)
		rows.append([bm.verts.new((r * math.cos(a), r * math.sin(a), z + dz)) for r, dz in ((0.04, -0.03), (part_r * grow, 0.0), (0.04, 0.03))])
	for p, q in zip(rows, rows[1:]):
		for j in range(3):
			bm.faces.new((p[j], p[(j + 1) % 3], q[(j + 1) % 3], q[j]))
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	screw.append(soften(_object("Screw", bm, paint("rosegold")), 0))
	screw.append(part("Shaft", cyl(0.045, 0.045, 1.12, 14), paint("brass"), loc=(0, 0, 0.93)))
	screw.append(crystal((0, 0, 0.52), 0.10, 0.46, "aurasky"))
	screw.append(gear("Drive wheel", (0, 0, 2.245), 0.46, 20, 0.06, "rosegold", 0.20, 6))
	screw.append(halo("Bit letters", (0, 0, 1.02), 0.235, 12, "aurasky"))
	spin(screw)
	small = gear("Idle wheel", (0.605, 0, 2.245), 0.155, 8, 0.055, "brass", 0.30, 4, 0.2)
	tube("Idle arm", curve((0.28, 0, 2.10), (0.48, 0, 2.04), (0.605, 0, 2.08), (0.605, 0, 2.24), 8), 0.022, "pearl", 8)
	moon("Moon", (0, 0, 2.62), 0.12, "rosegold", 0.055)
	glass(curve((-0.52, -0.40, top + 0.02), (-0.86, -0.34, 0.9), (-0.52, -0.28, 1.5), (-0.27, -0.10, 2.08), 16), 0.034)
	gauge((-0.42, 0.42, 1.07), 0.085, 0.75, needle=0.6)
	bow((0.505, 0.505, 0.98), 0.14, -0.78)
	bpy.context.view_layer.update()
	for ob in list(bpy.context.scene.objects):      # no higher than a floor allows
		ob.data.transform(ob.matrix_world)
		ob.matrix_world = Matrix()
		ob.data.transform(Matrix.Diagonal((1, 1, 0.86, 1)))
	tongue(0.62)


def coffer(w, d, h, color, back="mist"):
	"""What every store is built in: a frame with four posts for the next one to stand on."""
	for z in (0.0, h - 0.09):
		craft.slab("Coffer frame", (0, 0, z + 0.045), (w * 2 + 0.06, d * 2 + 0.06, 0.09), paint("pearl"), 0.018)
	if color:
		craft.slab("Coffer", (0, 0, h / 2), (w * 2 - 0.08, d * 2 - 0.08, h - 0.16), paint(color), 0.02)
	for x in (-1, 1):
		for y in (-1, 1):
			tube("Post", [(x * w, y * d, 0.02), (x * w, y * d, h * 0.5), (x * w, y * d, h - 0.02)], 0.056, "pearl", 10)
			for z in (0.12, h - 0.12):
				part("Post ring", torus(0.060, 0.016, 14, 5), paint("rosegold"), loc=(x * w, y * d, z))
			part("Post cup", lathe([(0, h - 0.02), (0.085, h - 0.02), (0.085, h + 0.03), (0.055, h + 0.03), (0.045, h), (0, h)], 14), paint("rosegold"), loc=(x * w, y * d, 0))


def lock(x, y, z, r, lit, big=True):
	"""A round door with a crystal in it, and letters about it."""
	part("Lock plate", lathe([(0, 0), (r, 0), (r, 0.03), (r * 0.8, 0.05), (0, 0.05)], 28), paint("night"), loc=(x, y - 0.03, z), rot=(-90, 0, 0))
	part("Lock ring", torus(r * 0.98, 0.022, 30, 6), paint("rosegold"), loc=(x, y + 0.005, z), rot=(90, 0, 0))
	around = runes("Lock letters", r * 0.70, 0.0, 12 if big else 9, lit, r * 0.22)
	around.matrix_world = Matrix.Translation((x, y + 0.026, z)) @ Matrix.Rotation(-math.pi / 2, 4, "X")
	crystal((x, y + 0.02, z - r * 0.38), r * 0.30, r * 0.76, "aura" if lit == "aurasky" else "aurasky")


def chest():
	"""A coffer whose lid is flat, with four posts for the next one to stand on: they hold one another."""
	w, d, h = 0.74, 0.60, 1.14
	coffer(w, d, h, "lilac")
	for s, y in ((1, d), (-1, -d)):
		plate((0, s * (d - 0.035), h / 2), (w * 1.62, h - 0.30), 0 if s > 0 else math.pi, "mist")
		for x in (-0.50, 0.50):
			moon("Panel moon", (x, s * (d - 0.018), h / 2 + 0.02), 0.12, "rosegold", 0.03, 90 if x < 0 else -90)
	for x in (-1, 1):
		plate((x * (w - 0.035), 0, h / 2), (d * 1.55, h - 0.30), -x * math.pi / 2, "mist")
		for y in (-0.26, 0.26):
			glass([(x * (w + 0.015), y, q) for q in (0.16, 0.45, 0.70, h - 0.16)], 0.034)
	lock(0, d, h / 2, 0.25, "aurasky")
	for k in range(3):
		part("Lid ring", torus(0.18 + 0.12 * k, 0.010, 28, 4), paint("aurasky" if k == 1 else "rosegold"), loc=(0, 0, h + 0.002))


def big_trunk():
	"""Broader than the chest, with two doors and a pillar of dials between them, and ribs all round."""
	w, d, h = 0.86, 0.72, 1.35
	coffer(w, d, h, "azure")
	for z in (0.30, h - 0.30):
		craft.slab("Band", (0, 0, z), (w * 2 - 0.03, d * 2 - 0.03, 0.07), paint("rosegold"), 0.008)
	for s in (-1, 1):
		lock(s * 0.44, d - 0.01, h / 2, 0.25, "aurasky" if s < 0 else "spark")
		plate((s * 0.44, -(d - 0.035), h / 2), (0.70, h - 0.74), math.pi, "mist")
		for y in (-0.36, 0.0, 0.36):
			tube("Side rib", curve((s * (w - 0.03), y, 0.12), (s * (w + 0.05), y, 0.35), (s * (w + 0.05), y, h - 0.35), (s * (w - 0.03), y, h - 0.12), 8), 0.034, "pearl", 8)
		for y in (-0.18, 0.18):
			glass([(s * (w - 0.005), y, q) for q in (0.16, 0.50, 0.85, h - 0.16)], 0.036, "aurasky" if y < 0 else "spark")
	craft.slab("Pillar", (0, d - 0.02, h / 2), (0.20, 0.08, h - 0.20), paint("pearl"), 0.012)
	for k in range(3):
		gauge((0, d + 0.02, h / 2 - 0.30 + 0.30 * k), 0.075, 0, needle=0.25 + 0.25 * k)
	for x in (-0.44, 0.44):
		for r in (0.16, 0.28):
			part("Lid ring", torus(r, 0.010, 28, 4), paint("aurasky" if r < 0.2 else "rosegold"), loc=(x, 0, h + 0.002))


def rain_barrel():
	"""A barrel of sky-blue staves in a frame, with a window up its front and a tap."""
	w, d, h = 0.68, 0.60, 1.14
	coffer(w, d, h, None)
	belly = smooth([(0.46, 0.09), (0.57, 0.34), (0.60, 0.57), (0.57, 0.80), (0.46, h - 0.09)], 4)
	soften(part("Barrel", lathe([(0, 0.09)] + belly + [(0, h - 0.09)], 32), paint("skyglaze")), 0)
	for z in (0.22, 0.42, 0.72, h - 0.22):
		part("Barrel hoop", torus(at_height(belly, z) + 0.006, 0.024, 32, 5), paint("rosegold"), loc=(0, 0, z))
	for k in range(16):
		a = math.tau * (k + 0.5) / 16
		if abs(math.remainder(a - math.pi / 2, math.tau)) < 0.3:
			continue
		tube("Stave", [((r + 0.002) * math.cos(a), (r + 0.002) * math.sin(a), z) for r, z in belly[::2]], 0.008, "plum", 4)
	front = [(0, at_height(belly, z) + 0.018, z) for z in (0.24, 0.40, 0.57, 0.74, 0.90)]
	tube("Window frame", front, 0.075, "pearl", 10)
	tube("Window", [(x, y + 0.026, z) for x, y, z in front[0:]], 0.056, "aurasky", 10)
	for z in (0.44, 0.57, 0.70):
		craft.slab("Window mark", (0.0, at_height(belly, z) + 0.102, z), (0.07, 0.010, 0.012), paint("pearl"), 0)
	tube("Tap", curve((0.27, 0.48, 0.34), (0.29, 0.66, 0.36), (0.30, 0.74, 0.34), (0.30, 0.74, 0.24), 8), 0.032, "rosegold", 8)
	part("Tap wheel", torus(0.055, 0.014, 14, 5), paint("brass"), loc=(0.29, 0.62, 0.42))
	dot("Drip", (0.30, 0.74, 0.19), 0.034, "aurasky", (0.8, 0.8, 1.4))
	gauge((-0.31, 0.505, 0.60), 0.085, 0.55, "aurasky", 0.7)
	for r in (0.16, 0.30):
		part("Lid ring", torus(r, 0.010, 28, 4), paint("aurasky" if r < 0.2 else "rosegold"), loc=(0, 0, h + 0.002))


def cistern():
	"""A great drum of glass between two caps, full to the brim, with a coil and pipes about it."""
	w, d, h = 0.86, 0.72, 1.35
	coffer(w, d, h, None)
	for z0, z1 in ((0.09, 0.30), (h - 0.30, h - 0.09)):
		soften(part("Drum cap", lathe([(0, z0), (0.66, z0), (0.70, z0 + 0.03), (0.70, z1 - 0.03), (0.66, z1), (0, z1)], 36), paint("violetglaze"), scale=(1.10, 1, 1)), 0)
		for z in (z0 + 0.03, z1 - 0.03):
			part("Drum ring", torus(0.70, 0.020, 36, 5), paint("rosegold"), loc=(0, 0, z), scale=(1.10, 1, 1))
	part("Drum glass", cyl(0.62, 0.62, h - 0.60, 32), paint("aurasky"), loc=(0, 0, 0.30), scale=(1.10, 1, 1))
	for k in range(10):
		a = math.tau * (k + 0.5) / 10
		tube("Stay", [(0.70 * 1.05 * math.cos(a), 0.665 * math.sin(a), 0.28), (0.70 * 1.05 * math.cos(a), 0.665 * math.sin(a), h - 0.28)], 0.022, "pearl", 7)
	for z in (0.56, h - 0.56):
		part("Drum hoop", torus(0.665, 0.018, 36, 5), paint("rosegold"), loc=(0, 0, z), scale=(1.08, 1, 1))
	random.seed(6)
	for k in range(12):      # what rises in it
		a = math.pi / 2 + random.uniform(-1.2, 1.2)
		dot("Bubble in it", (0.675 * math.cos(a), 0.618 * math.sin(a), random.uniform(0.38, h - 0.38)), random.uniform(0.018, 0.038), "silk")
	soften(craft.slab("Valve box", (0, 0.70, 0.27), (0.42, 0.14, 0.30), paint("pearl"), 0.02), 0)
	for s in (-1, 1):
		gauge((s * 0.105, 0.77, 0.30), 0.08, 0, needle=0.4 if s < 0 else 0.8)
		glass(curve((s * 0.18, 0.70, 0.40), (s * 0.30, 0.80, 0.55), (s * 0.44, 0.76, 0.75), (s * 0.40, 0.64, h - 0.24), 10), 0.034, "aurasky")
	for r in (0.18, 0.32):
		part("Lid ring", torus(r, 0.010, 28, 4), paint("aurasky" if r < 0.2 else "rosegold"), loc=(0, 0, h + 0.002))


def parcel(x, y, z, size, color, band="rosegold", turn=0.0):
	"""Something wrapped up to be sent off."""
	w, d, h = size
	box = craft.slab("Parcel", (0, 0, 0), size, paint(color), 0.012)
	box.matrix_world = Matrix.Translation((x, y, z + h / 2)) @ Matrix.Rotation(turn, 4, "Z")
	for a, b in ((0.05, d + 0.012), (w + 0.012, 0.05)):
		strap = craft.slab("Strap", (0, 0, 0), (a, b, h + 0.012), paint(band), 0)
		strap.matrix_world = box.matrix_world.copy()
	dot("Strap", (x, y, z + h + 0.012), 0.035, band, (1.3, 1, 0.7))


def broom_post():
	"""A mast with a sickle moon on top for the broom to lie in, its name on two boards, and parcels waiting."""
	z = 0.60
	small(z, "aurasky", "skyglaze", "spark")
	soften(part("Mast foot", lathe([(0, z), (0.24, z), (0.24, z + 0.05), (0.13, z + 0.10), (0.09, z + 0.22), (0, z + 0.22)], 22), paint("pearl")), 0)
	part("Drum ring", torus(0.24, 0.016, 22, 5), paint("rosegold"), loc=(0, 0, z + 0.03))
	part("Mast", cyl(0.055, 0.050, 1.42, 14), paint("aurasky"), loc=(0, 0, z + 0.12))
	for k in range(3):
		a = math.tau * k / 3
		tube("Stem vine", [(math.cos(a + 9 * t / 40) * 0.080, math.sin(a + 9 * t / 40) * 0.080, z + 0.16 + 1.34 * t / 40) for t in range(41)], 0.016, "rosegold", 5)
	for s in (-1, 1):        # the boards: the game writes on them
		craft.slab("Board frame", (0, s * 0.128, 1.55), (1.34, 0.045, 0.48), paint("rosegold"), 0.014)
		craft.slab("Board", (0, s * 0.142, 1.55), (1.25, 0.045, 0.39), paint("silk"), 0.010)
		tube("Board arm", curve((s * 0.05, 0, 1.24), (s * 0.30, 0, 1.18), (s * 0.60, 0, 1.18), (s * 0.60, 0, 1.36), 10), 0.024, "pearl", 8)
		curl("Frame curl", (s * 0.67, 0, 1.55), (s, 0, 0), (0, 0, 1), 0.10, wire=0.018)
		glass(curve((s * 0.42, 0, 1.79), (s * 0.40, 0, 1.95), (s * 0.20, 0, 1.86), (s * 0.08, 0, 2.02), 9), 0.026, "aurasky")
	craft.slab("Board heart", (0, 0, 1.55), (1.26, 0.22, 0.40), paint("violetglaze"), 0.01)
	soften(part("Crown", lathe([(0, 1.96), (0.10, 1.96), (0.15, 2.01), (0.12, 2.06), (0, 2.08)], 20), paint("pearl")), 0)
	moon("Moon", (0, 0, 2.42), 0.37, "pearl", 0.11, 0, math.pi / 2, 0.70)
	broom = curve((0, -0.78, 2.35), (0, -0.30, 2.31), (0, 0.30, 2.33), (0, 0.86, 2.40), 12)
	spun = Matrix.Rotation(math.pi / 2, 4, "Z")
	made = [tube("Broom", broom, 0.028, "bark", 8)]
	made.append(part("Broom straw", lathe(smooth([(0.03, 0), (0.085, 0.10), (0.125, 0.26), (0.10, 0.44), (0, 0.46)], 2), 14), paint("honey"), loc=(0, -0.66, 2.345), rot=(90, 0, 0)))
	for q in (0.04, 0.10):
		made.append(part("Broom band", torus(0.062 + q * 0.3, 0.016, 14, 5), paint("violetglaze"), loc=(0, -0.66 - q, 2.345), rot=(90, 0, 0)))
	bpy.context.view_layer.update()
	for ob in made:
		ob.matrix_world = spun @ ob.matrix_world
	halo("SpinPostHalo", (0, 0, 1.12), 0.26, 10, "spark")
	parcel(-0.44, -0.30, z, (0.34, 0.30, 0.26), "violetglaze", turn=0.2)
	parcel(-0.42, -0.30, z + 0.27, (0.24, 0.22, 0.18), "honey", "aurasky", -0.25)
	parcel(0.45, -0.28, z, (0.32, 0.32, 0.20), "honey", "rosegold", -0.15)
	parcel(0.45, 0.14, z, (0.22, 0.26, 0.16), "azure", "rosegold", 0.1)
	chimney(-0.47, 0.14, z, 0.92, 0.075, "spark")


def giving_bowl():
	"""A lily as broad as a table, full of light, on a stem of glass: what is laid in it goes to the well at the Gate."""
	foot(0.88, 12, "aurasky")
	soften(part("Stem foot", lathe([(0, 0.17), (0.44, 0.17), (0.44, 0.23), (0.28, 0.30), (0.20, 0.42), (0, 0.42)], 28), paint("pearl")), 0)
	part("Stem", cyl(0.17, 0.17, 0.24, 18), paint("aurasky"), loc=(0, 0, 0.36))
	spin([gear("Ring gear", (0, 0, 0.30), 0.50, 22, 0.05, "rosegold", 0.18, 0)])
	bowl = smooth([(0.20, 0.52), (0.42, 0.56), (0.66, 0.70), (0.80, 0.88)], 4)
	soften(part("Bowl", lathe([(0, 0.52)] + bowl + [(0.76, 0.89), (0.62, 0.74), (0, 0.70)], 44), paint("skyglaze")), 0)
	part("Bowl rim", torus(0.785, 0.030, 44, 7), paint("rosegold"), loc=(0, 0, 0.89))
	part("Water", lathe([(0, 0.83), (0.735, 0.83), (0.735, 0.852), (0, 0.852)], 40), paint("aurasky"))
	for r in (0.20, 0.40, 0.58):
		part("Dew ring", torus(r, 0.010, 32, 4), paint("silk"), loc=(0, 0, 0.854))
	runes("Pot letters", 0.655, 0.862, 18, "spark", 0.075)
	for k in range(12):
		a = math.tau * k / 12
		o = Vector((math.cos(a), math.sin(a), 0))
		petal("Petal", o * (0.40 if k % 2 else 0.50) + Vector((0, 0, 0.46 if k % 2 else 0.54)), o, 0.64 if k % 2 else 0.48, 0.42, "pearl" if k % 2 else "violetglaze", -0.80, 0.12, 0.018)
	for k in range(4):
		a = math.tau * (k + 0.5) / 4
		o = Vector((math.cos(a), math.sin(a), 0))
		glass(curve(o * 0.70 + Vector((0, 0, 0.17)), o * 0.74 + Vector((0, 0, 0.34)), o * 0.40 + Vector((0, 0, 0.34)), o * 0.34 + Vector((0, 0, 0.54)), 9), 0.036, "aurasky" if k % 2 else "aura")
		moon("Moon", o * 0.785 + Vector((0, 0, 1.00)), 0.075, "rosegold", 0.03, 0, a - math.pi / 2)
	drop = crystal((0, 0, 1.08), 0.10, 0.30, "aura")
	drop.name = "BobGift"
	halo("SpinGiftHalo", (0, 0, 1.20), 0.27, 12, "aurasky")


def wishing_well():
	"""A round well of pearl with water that glows, under a flower that hangs head down from two stems."""
	foot(0.94, 14, "aurasky")
	soften(part("Wall", lathe([(0.52, 0.17), (0.72, 0.17), (0.74, 0.22), (0.70, 0.30), (0.70, 0.66), (0.76, 0.72), (0.76, 0.80), (0.70, 0.83), (0.54, 0.83), (0.52, 0.78), (0.52, 0.17)], 40), paint("pearl")), 0)
	for z, r in ((0.31, 0.71), (0.655, 0.71), (0.81, 0.755)):
		part("Pot hoop", torus(r, 0.018, 40, 5), paint("rosegold"), loc=(0, 0, z))
	for k in range(10):
		a = math.tau * k / 10
		panel = craft.slab("Wall panel", (0, 0, 0), (0.30, 0.03, 0.27), paint("skyglaze" if k % 2 else "violetglaze"), 0.012)
		panel.matrix_world = Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((0, 0.695, 0.482))
		moon("Panel moon", (Matrix.Rotation(a, 4, "Z") @ Vector((0, 0.718, 0.48)))[:], 0.075, "spark" if k % 2 else "rosegold", 0.02, 90, a)
	part("Water", lathe([(0, 0.64), (0.53, 0.64), (0.53, 0.66), (0, 0.66)], 34), paint("aurasky"))
	for r in (0.16, 0.32):
		part("Dew ring", torus(r, 0.010, 28, 4), paint("silk"), loc=(0, 0, 0.662))
	random.seed(3)
	for k in range(9):       # wishes that others paid for
		a, r = random.uniform(0, math.tau), random.uniform(0.08, 0.46)
		part("Coin", cyl(0.032, 0.032, 0.010, 10), paint("brass"), loc=(r * math.cos(a), r * math.sin(a), 0.662))
	for s in (-1, 1):
		stem = curve((s * 0.80, 0, 0.17), (s * 0.98, 0, 1.10), (s * 0.80, 0, 1.92), (s * 0.24, 0, 2.20), 18)
		tube("Stem arch", stem, 0.055, "pearl", 11, 0.034)
		tube("Stem vine", [p + Vector((math.cos(i * 1.1), math.sin(i * 1.1), 0)) * 0.066 for i, p in enumerate(stem[:15])], 0.013, "rosegold", 5)
		for i, (long, color) in ((5, (0.26, "leaf")), (9, (0.22, "mint"))):
			petal("Leaf", stem[i], (s, 0.4, 0), long, 0.15, color, -0.7, -0.3, 0.014)
		curl("Arm curl", stem[12] + Vector((s * 0.03, 0, 0.04)), (s, 0, 0), (0, 0, 1), 0.09, wire=0.016)
	soften(part("Crown", lathe(smooth([(0, 2.44), (0.07, 2.40), (0.16, 2.28), (0.22, 2.16), (0.20, 2.10)], 3)[::-1] + [(0, 2.44)], 24), paint("violetglaze")), 0)
	part("Drum ring", torus(0.215, 0.018, 24, 5), paint("rosegold"), loc=(0, 0, 2.13))
	moon("Moon", (0, 0, 2.56), 0.12, "rosegold", 0.05)
	for k in range(12):
		a = math.tau * k / 12
		o = Vector((math.cos(a), math.sin(a), 0))
		one = petal("Petal", (0, 0, 0), o, 0.74 if k % 2 else 0.62, 0.44, "skyglaze" if k % 2 else "pearl", -0.90, 0.10, 0.018)
		one.matrix_world = Matrix.Translation((0, 0, 2.16)) @ Matrix.Diagonal((1, 1, -1, 1)) @ Matrix.Translation(o * 0.12)
		one.data.transform(one.matrix_world)
		one.data.flip_normals()
		one.matrix_world = Matrix()
		dot("Moon tip", o * (0.76 if k % 2 else 0.66) + Vector((0, 0, 1.655 if k % 2 else 1.74)), 0.026, "spark")
	part("Bell heart", cyl(0.012, 0.012, 0.42, 6), paint("rosegold"), loc=(0, 0, 1.68))
	drop = crystal((0, 0, 1.28), 0.12, 0.38, "aura")
	drop.name = "BobWish"
	halo("SpinWishHalo", (0, 0, 1.44), 0.30, 12, "aurasky")


def lamp(at, r, lit="spark", hang=0.0):
	"""A drop of light in a cap of rose gold, on a thread if it hangs."""
	x, y, z = at
	part("Lamp", lathe(smooth([(0, -r * 1.3), (r * 0.75, -r * 0.8), (r, 0), (r * 0.6, r * 0.8), (0, r)], 2), 12), paint(lit), loc=at)
	part("Lamp cap", lathe([(0, r * 0.62), (r * 0.80, r * 0.55), (r * 0.62, r * 0.95), (r * 0.18, r * 1.35), (0, r * 1.35)], 12), paint("rosegold"), loc=at)
	if hang:
		part("Lamp thread", cyl(0.010, 0.010, hang, 6), paint("rosegold"), loc=(x, y, z + r * 1.3))


def post(x, y, z0, z1, r=0.075, color="pearl", vine=True):
	"""A turned post in rings of rose gold, a line of light wound up it."""
	soften(part("Pole", lathe([(0, z0), (r * 1.7, z0), (r * 1.7, z0 + 0.07), (r * 1.15, z0 + 0.13), (r, z0 + 0.24), (r * 0.85, z1 - 0.12), (r * 1.3, z1 - 0.04), (r * 1.3, z1), (0, z1)], 14), paint(color), loc=(x, y, 0)), 0)
	for z, wide in ((z0 + 0.045, 1.72), (z1 - 0.02, 1.33)):
		part("Post ring", torus(r * wide, 0.014, 16, 5), paint("rosegold"), loc=(x, y, z))
	if vine:
		n = max(10, int((z1 - z0) * 14))
		tube("Pole light", [(x + math.cos(7.0 * t / n * (z1 - z0) / 1.6) * r * 1.10, y + math.sin(7.0 * t / n * (z1 - z0) / 1.6) * r * 1.10, z0 + 0.22 + (z1 - z0 - 0.42) * t / n) for t in range(n + 1)], 0.013, "aurasky", 5)


def carriage_stop():
	"""A bench under an awning of petals, with the pumpkin of the carriage on its sign."""
	foot(0.98, 14, "spark")
	for s in (-1, 1):
		post(s * 0.64, -0.38, 0.17, 2.20)
		tube("Awning arm", curve((s * 0.64, -0.38, 1.70), (s * 0.66, 0.05, 1.86), (s * 0.60, 0.36, 2.02), (s * 0.60, 0.44, 2.14), 10), 0.034, "pearl", 9, 0.022)
		curl("Arm curl", (s * 0.64, -0.10, 1.70), (0, 1, 0), (0, 0, 1), 0.10, wire=0.016)
	for k in range(7):       # the awning: long petals side by side
		x = -0.72 + 0.24 * k
		color = "pearl" if k % 2 else "amber"
		loops = []
		for t in range(9):
			q = t / 8
			y, z = -0.62 + 1.30 * q, 2.44 - 0.08 * q - 0.26 * q * q
			w = 0.125 if q < 0.85 else 0.125 * math.sqrt(max(1 - ((q - 0.85) / 0.17) ** 2, 0.02))
			loops.append([(x - w, y, z), (x, y, z + 0.035), (x + w, y, z), (x, y, z - 0.02)])
		rings("Awning", loops, color, 0)
		dot("Awning light", (x, 0.71, 2.07), 0.026, "spark")
	tube("Awning beam", [(-0.86, -0.38, 2.36), (0, -0.38, 2.40), (0.86, -0.38, 2.36)], 0.036, "rosegold", 8)
	for s in (-1, 1):
		curl("Arm curl", (s * 0.88, -0.38, 2.36), (s, 0, 0), (0, 0, 1), 0.08, wire=0.018)
	craft.slab("Bench", (0, -0.34, 0.545), (1.12, 0.38, 0.07), paint("honey"), 0.02)      # as high as the old one
	craft.slab("Cushion", (0, -0.33, 0.585), (1.04, 0.34, 0.05), paint("satin"), 0.02)
	for k in range(5):
		soften(part("Bench back", lathe([(0, 0), (0.105, 0), (0.105, 0.26), (0.06, 0.36), (0, 0.38)], 14), paint("pearl" if k % 2 else "violetglaze"), loc=(-0.44 + 0.22 * k, -0.53, 0.60), scale=(1, 0.30, 1)), 0)
	tube("Bench rail", [(-0.56, -0.53, 0.66), (0.56, -0.53, 0.66)], 0.024, "rosegold", 7)
	for s in (-1, 1):
		tube("Bench leg", curve((s * 0.48, -0.20, 0.52), (s * 0.56, -0.10, 0.42), (s * 0.40, -0.16, 0.28), (s * 0.50, -0.12, 0.17), 8), 0.028, "rosegold", 7)
		tube("Bench leg", curve((s * 0.48, -0.48, 0.52), (s * 0.56, -0.56, 0.42), (s * 0.40, -0.50, 0.28), (s * 0.50, -0.54, 0.17), 8), 0.028, "rosegold", 7)
	post(-0.74, 0.50, 0.17, 1.72, 0.045)
	part("Sign", cyl(0.23, 0.23, 0.05, 28), paint("night"), loc=(-0.74, 0.50, 1.93), rot=(90, 0, 0))
	part("Sign ring", torus(0.235, 0.022, 30, 6), paint("rosegold"), loc=(-0.74, 0.50, 1.93), rot=(90, 0, 0))
	for y in (0.455, 0.545):
		for k in (-1, 0, 1):
			dot("Sign pumpkin", (-0.74 + 0.062 * k, y, 1.915), 0.085, "amber", (0.62, 0.35, 0.95))
		dot("Sign stalk", (-0.74, y, 2.02), 0.026, "leaf", (0.6, 0.6, 1.8))
	for k in range(8):       # a pumpkin with a light in it
		a = math.tau * k / 8
		dot("Pumpkin", (0.56 + 0.10 * math.cos(a), 0.38 + 0.10 * math.sin(a), 0.33), 0.15, "amber", (0.82, 0.82, 1.0))
	dot("Pumpkin heart", (0.56, 0.38, 0.45), 0.09, "spark", (1, 1, 0.6))
	tube("Pumpkin stalk", curve((0.56, 0.38, 0.46), (0.56, 0.38, 0.56), (0.60, 0.38, 0.60), (0.65, 0.36, 0.58), 6), 0.024, "leaf", 6)
	lamp((0, -0.10, 1.92), 0.095, "spark", 0.32)


def raft_dock():
	"""A landing of boards on posts that stand in the water, lines of light between them, and a lily for a sign."""
	for x in (-1, 1):
		for y in (-1, 1):
			part("Pile", cyl(0.10, 0.09, 2.05, 12), paint("bark"), loc=(x * 0.80, y * 0.85, -1.60))
			soften(part("Pole", lathe([(0, 0.40), (0.125, 0.40), (0.125, 0.47), (0.085, 0.54), (0.075, 0.90), (0.115, 0.97), (0.115, 1.02), (0, 1.04)], 14), paint("pearl"), loc=(x * 0.80, y * 0.85, 0)), 0)
			part("Post ring", torus(0.12, 0.016, 16, 5), paint("rosegold"), loc=(x * 0.80, y * 0.85, 0.435))
			lamp((x * 0.80, y * 0.85, 1.13), 0.075, "aurasky" if x * y > 0 else "spark")
		sag = curve((x * 0.80, -0.78, 0.90), (x * 0.80, -0.3, 0.76), (x * 0.80, 0.3, 0.76), (x * 0.80, 0.78, 0.90), 12)
		tube("Dock line", sag, 0.022, "rosegold", 6)
		glass([p - Vector((0, 0, 0.13)) for p in sag], 0.026, "aurasky")
		craft.slab("Dock side", (x * 0.935, 0, 0.33), (0.06, 1.94, 0.15), paint("skyglaze"), 0.01)
	for k in range(7):
		craft.slab("Board", (0, -0.84 + k * 0.28, 0.36), (1.84, 0.262, 0.08), paint("honey" if k % 2 else "bark"), 0.012)
	for y in (-0.70, 0.70):
		tube("Board line", [(-0.62, y, 0.404), (0.62, y, 0.404)], 0.014, "aurasky", 5)
	runes("Dock letters", 0.30, 0.407, 10, "spark", 0.07)
	part("Dock ring", torus(0.38, 0.014, 30, 4), paint("rosegold"), loc=(0, 0, 0.402))
	tube("Sign stem", curve((0.62, -0.62, 0.40), (0.68, -0.62, 1.40), (0.74, -0.62, 2.30), (0.16, -0.62, 2.28), 18), 0.042, "pearl", 9, 0.026)
	tube("Sign vine", curve((0.62, -0.62, 0.44), (0.74, -0.58, 1.20), (0.62, -0.66, 1.50), (0.70, -0.60, 1.95), 12), 0.013, "rosegold", 5)
	part("Lamp thread", cyl(0.010, 0.010, 0.20, 6), paint("rosegold"), loc=(0.16, -0.62, 2.08))
	leaf_ = [(math.cos(a) * 0.32, math.sin(a) * 0.32) for a in (math.radians(110 + k * 320 / 24) for k in range(25))] + [(0, 0.04)]
	made = rings("Lily leaf", [[(0.16 + q * x, -0.62 + y, 1.86 + q * z) for x, z in leaf_] for y, q in ((-0.03, 0.96), (-0.03, 1.0), (0.03, 1.0), (0.03, 0.96))], "leaf", 0)
	for s in (-1, 1):
		for k in range(7):
			a = math.tau * k / 7
			dot("Lily petal", (0.16 + 0.075 * math.cos(a), -0.62 + s * 0.045, 1.86 + 0.075 * math.sin(a)), 0.07, "pearl" if k % 2 else "violetglaze", (0.8, 0.5, 0.8))
		dot("Lily heart", (0.16, -0.62 + s * 0.09, 1.86), 0.045, "spark")
	parcel(-0.44, -0.10, 0.40, (0.52, 0.46, 0.38), "honey", "rosegold", 0.1)
	parcel(-0.40, -0.12, 0.79, (0.28, 0.26, 0.20), "azure", "aurasky", -0.3)
	parcel(-0.52, 0.42, 0.40, (0.30, 0.30, 0.22), "violetglaze", "rosegold", 0.3)


def moonrail_post():
	"""What the rails lie on: they go over it along Y, 2.62 up."""
	foot(0.66, 10, "aurasky")
	shape = smooth([(0.21, 0.17), (0.14, 0.60), (0.115, 1.40), (0.20, 2.10)], 4)
	soften(part("Pole", lathe([(0, 0.17)] + shape + [(0, 2.12)], 20), paint("plum")), 0)
	for z in (0.40, 1.05, 1.70, 2.06):
		part("Post ring", torus(at_height(shape, z) + 0.010, 0.020, 22, 5), paint("rosegold"), loc=(0, 0, z))
	for k in range(2):
		tube("Pole light", [((at_height(shape, z) + 0.012) * math.cos(3.2 * z + k * math.pi), (at_height(shape, z) + 0.012) * math.sin(3.2 * z + k * math.pi), z) for z in (0.44 + 1.58 * t / 30 for t in range(31))], 0.017, "aurasky", 5)
	for s in (-1, 1):
		tube("Arm", curve((s * 0.10, 0, 1.72), (s * 0.60, 0, 1.76), (s * 0.70, 0, 2.20), (s * 0.52, 0, 2.47), 14), 0.056, "pearl", 10, 0.044)
		curl("Arm curl", (s * 0.40, 0, 1.70), (s, 0, 0), (0, 0, -1), 0.09, wire=0.016)
		lamp((s * 0.70, 0, 1.76), 0.085, "aurasky", 0.18)
	craft.slab("Sleeper", (0, 0, 2.50), (1.30, 0.34, 0.12), paint("honey"), 0.02)
	for s in (-1, 1):
		craft.slab("Sleeper end", (s * 0.62, 0, 2.50), (0.09, 0.36, 0.14), paint("rosegold"), 0.01)
	moon("Moon", (0, 0.185, 2.30), 0.13, "spark", 0.03)
	moon("Moon", (0, -0.185, 2.30), 0.13, "spark", 0.03)


def moonrail_station():
	"""A pavilion with a platform on each side of the rails, which go through it along Y, 2.62 up."""
	foot(1.10, 16, "aurasky")
	for x in (-1, 1):
		for y in (-1, 1):
			post(x * 0.98, y * 0.78, 0.10, 5.10, 0.080, "plum")
			tube("Arch", curve((x * 0.98, y * 0.78, 4.10), (x * 0.96, y * 0.78, 4.60), (x * 0.70, y * 0.78, 4.92), (0, y * 0.78, 4.98), 14), 0.040, "pearl", 8, 0.026)
			lamp((x * 0.98, y * 1.02, 4.02), 0.105, "aurasky", 0.10)
			tube("Lamp arm", curve((x * 0.98, y * 0.78, 4.30), (x * 0.98, y * 0.90, 4.40), (x * 0.98, y * 1.02, 4.40), (x * 0.98, y * 1.02, 4.24), 7), 0.020, "rosegold", 6)
		craft.slab("Platform", (x * 1.02, 0, 2.62), (0.52, 2.30, 0.10), paint("honey"), 0.015)
		craft.slab("Platform edge", (x * 1.02, 0, 2.52), (0.54, 2.32, 0.10), paint("violetglaze"), 0.012)
		craft.slab("Platform light", (x * 0.752, 0, 2.52), (0.012, 2.10, 0.030), paint("aurasky"), 0)
		craft.slab("Platform trim", (x * 1.02, 0, 2.565), (0.56, 2.34, 0.022), paint("rosegold"), 0)
		tube("Handrail", [(x * 1.24, -1.12, 3.35), (x * 1.24, 0, 3.35), (x * 1.24, 1.12, 3.35)], 0.032, "rosegold", 8)
		for k in range(7):
			y = -1.10 + 2.20 * k / 6
			soften(part("Baluster", lathe([(0.022, 2.67), (0.040, 2.80), (0.045, 2.92), (0.020, 3.08), (0.020, 3.35)], 8), paint("pearl"), loc=(x * 1.24, y, 0)), 0)
		for y in (-0.55, 0.55):
			moon("Panel moon", (x * 1.24, y, 3.12), 0.11, "spark", 0.03, 0, math.pi / 2)
	n = 8
	roof = [(1.62, 5.04), (1.58, 5.12), (1.12, 5.46), (0.60, 5.76), (0.22, 6.02), (0, 6.06)]
	part("Roof", lathe([(0, 5.04)] + roof, n), paint("violetglaze"), smooth=False)
	part("Roof rim", torus(1.60, 0.040, n, 6), paint("rosegold"), loc=(0, 0, 5.08))
	hem = lace("Roof lace", 1.52, 5.06, 0.16, 24, "pearl")
	for k in range(n):
		a = math.tau * k / n
		tube("Roof rib", [(r * math.cos(a), r * math.sin(a), z + 0.012) for r, z in roof[1:-1]], 0.026, "rosegold", 6)
		b = a + math.pi / n
		dot("Roof light", (1.05 * math.cos(b), 1.05 * math.sin(b), 5.475), 0.055, "aurasky" if k % 2 else "spark", (1, 1, 0.7))
	part("Roof mast", cyl(0.035, 0.022, 0.30, 10), paint("rosegold"), loc=(0, 0, 6.02))
	moon("Moon", (0, 0, 6.56), 0.29, "spark", 0.08)
	halo("SpinRoofHalo", (0, 0, 6.24), 0.24, 10, "aurasky")
	for x in (-1.0, -0.60):  # the ladder up
		tube("Ladder", [(x, -0.72, 0.15), (x, -0.72, 1.4), (x, -0.72, 2.60)], 0.036, "pearl", 8)
	for k in range(8):
		tube("Rung", [(-1.0, -0.72, 0.42 + k * 0.28), (-0.60, -0.72, 0.42 + k * 0.28)], 0.022, "rosegold", 6)
	parcel(0.45, -0.30, 0.17, (0.60, 0.54, 0.44), "honey", "rosegold", 0.05)
	parcel(-0.15, 0.42, 0.17, (0.46, 0.42, 0.32), "azure", "rosegold", 0.3)
	parcel(0.42, -0.30, 0.62, (0.30, 0.30, 0.22), "violetglaze", "aurasky", -0.3)


# ---- The large ones: a door at the back for each thing that goes in ----

def moved(build, x, y):
	"""Builds something and sets it down in another square."""
	before = set(bpy.context.scene.objects)
	build()
	bpy.context.view_layer.update()
	for ob in set(bpy.context.scene.objects) - before:
		if ob.parent is None:
			ob.matrix_world = Matrix.Translation((x, y, 0)) @ ob.matrix_world


def bed(w, d, lit="aurasky"):
	"""A foot for a machine of several squares, w by d metres."""
	def loop(grow, z, deep):
		hw, hd, r = w / 2 - 0.10, d / 2 - 0.10, 0.42
		points = []
		for cx, cy, a0 in ((hw - r, hd - r, 0), (r - hw, hd - r, 90), (r - hw, r - hd, 180), (hw - r, r - hd, 270)):
			points += [(Vector((cx + r * math.cos(math.radians(a0 + 15 * k)), cy + r * math.sin(math.radians(a0 + 15 * k)))), Vector((math.cos(math.radians(a0 + 15 * k)), math.sin(math.radians(a0 + 15 * k))))) for k in range(7)]
		out = []
		for (p, n), (q, m) in zip(points, points[1:] + points[:1]):
			long = (q - p).length
			many = max(1, round(long / 0.13))
			out += [(p.lerp(q, j / many), n.lerp(m, j / many).normalized()) for j in range(many)]
		inward = lambda k: grow + deep * (1 - abs(math.sin(k * math.pi / 6)) ** 0.7)
		return [(p.x - n.x * inward(k), p.y - n.y * inward(k), z) for k, (p, n) in enumerate(out)]
	rings("Bed", [loop(0.02, 0.0, 0.05), loop(0.0, 0.035, 0.05), loop(0.01, 0.085, 0.05), loop(0.05, 0.10, 0.05)], "pearl")
	rings("Bed step", [loop(0.13, 0.09, 0.0), loop(0.13, 0.145, 0.0), loop(0.15, 0.155, 0.0)], "mist")
	rings("Bed top", [loop(0.21, 0.14, 0.0), loop(0.21, 0.168, 0.0)], "night")
	edge = loop(0.20, 0.160, 0.0)
	tube("Bed bead", edge + edge[:2], 0.016, "rosegold", 4)
	return 0.168


def hull(w, d, z=0.64, out=(), lit="aurasky", glaze="lilac"):
	"""The body of a machine of several squares: it fills its ground, with pilasters, panels, vents and windows all round.
	`out` is where across the front there's a way out."""
	hw, hd = w / 2 - 0.34, d / 2 - 0.34
	def loop(grow, h):
		r, points = 0.34, []
		for cx, cy, a0 in ((hw - r, hd - r, 0), (r - hw, hd - r, 90), (r - hw, r - hd, 180), (hw - r, r - hd, 270)):
			points += [(cx + (r + grow) * math.cos(math.radians(a0 + 22.5 * k)), cy + (r + grow) * math.sin(math.radians(a0 + 22.5 * k)), h) for k in range(5)]
		return points
	rings("Hull", [loop(0.05, 0.15), loop(0.05, 0.24), loop(0.0, 0.27), loop(0.0, z - 0.14)], "pearl", 0)
	rings("Hull band", [loop(0.0, z - 0.15), loop(0.045, z - 0.13), loop(0.045, z - 0.035), loop(0.0, z)], glaze, 0)
	rings("Hull top", [loop(-0.07, z - 0.03), loop(-0.07, z + 0.008)], "night", 0)
	for grow, h in ((0.055, 0.245), (0.05, z - 0.135), (-0.06, z + 0.006)):
		edge = loop(grow, h)
		tube("Hull wire", edge + edge[:2], 0.015, "rosegold", 4)
	for grow, thick, color in ((-0.17, 0.016, lit), (-0.225, 0.010, "rosegold")):      # a line of light round the deck
		edge = loop(grow, z + 0.008)
		tube("Trace", edge + edge[:2], thick, color, 4)
	def side(length, at, yaw, doors):
		"""Fills one side, a bay for every 0.62 m or so; at(u) is a place along it."""
		n = max(2, round((length - 0.5) / 0.62))
		bay = (length - 0.5) / n
		for k in range(n + 1):
			u = -length / 2 + 0.25 + bay * k
			if any(abs(u - q) < 0.40 for q in doors):
				continue
			ob = craft.slab("Pilaster", (0, 0, 0), (0.085, 0.07, z - 0.40), paint("mist"), 0)
			ob.matrix_world = Matrix.Translation((*at(u), (z + 0.12) / 2)) @ Matrix.Rotation(yaw, 4, "Z")
		for k in range(n):
			u = -length / 2 + 0.25 + bay * (k + 0.5)
			if any(abs(u - q) < 0.52 for q in doors):
				continue
			x, y = at(u)
			nx, ny = -math.sin(yaw), math.cos(yaw)
			mid = (z + 0.12) / 2
			turn = Matrix.Translation((x, y, mid)) @ Matrix.Rotation(yaw, 4, "Z")
			kind = k % 3
			if kind == 0:
				plate((x, y, mid), (bay - 0.16, z - 0.44), yaw, "night")
				for j in range(3):
					ob = craft.slab("Vent", (0, 0, 0), (bay - 0.26, 0.035, 0.020), paint(lit if j == 1 else "rosegold"), 0)
					ob.matrix_world = turn @ Matrix.Translation((0, 0.015, 0.06 * (j - 1)))
			elif kind == 1:
				ob = part("Port", lathe([(0, 0), (0.115, 0), (0.115, 0.03), (0.085, 0.035), (0, 0.02)], 18), paint("rosegold"))
				ob.matrix_world = turn @ Matrix.Rotation(-math.pi / 2, 4, "X")
				ob = part("Port light", cyl(0.082, 0.07, 0.02, 16), paint(lit))
				ob.matrix_world = turn @ Matrix.Translation((0, 0.02, 0)) @ Matrix.Rotation(-math.pi / 2, 4, "X")
			else:
				gauge((x + nx * 0.005, y + ny * 0.005, mid), 0.105, yaw, needle=0.3 + 0.13 * (k % 5))
	side(2 * hw, lambda u: (u, hd), 0, out)
	side(2 * hw, lambda u: (u, -hd), math.pi, [q for q in (i * 2 - w / 2 + 1 for i in range(int(w / 2)))])
	side(2 * hd, lambda u: (hw, u), -math.pi / 2, ())
	side(2 * hd, lambda u: (-hw, u), math.pi / 2, ())
	return z


def chimney(x, y, z, high, r=0.17, lit="aura"):
	"""A coil that stores light: rings about a pillar of glass, between two caps."""
	soften(part("Coil foot", lathe([(0, z), (r * 1.5, z), (r * 1.5, z + 0.05), (r * 1.1, z + 0.10), (0, z + 0.10)], 14), paint("pearl"), loc=(x, y, 0)), 0)
	part("Coil glass", cyl(r * 0.72, r * 0.72, high - z - 0.2, 10), paint(lit), loc=(x, y, z + 0.08))
	n = max(3, round((high - z - 0.2) / 0.16))
	for k in range(n):
		part("Coil ring", torus(r, 0.026, 12, 4), paint("rosegold" if k % 2 else "mist"), loc=(x, y, z + 0.16 + (high - z - 0.30) * k / (n - 1)))
	soften(part("Coil cap", lathe([(0, high - 0.13), (r * 1.3, high - 0.13), (r * 1.3, high - 0.07), (r * 0.7, high), (0, high + 0.01)], 14), paint("lilac"), loc=(x, y, 0)), 0)
	dot("Coil bead", (x, y, high + 0.03), 0.045, "rosegold")


def trace(points, lit="aurasky", w=0.030, z=0.171):
	"""A line of light let into the bed, with a bead at its far end."""
	points = [Vector((x, y, 0)) for x, y in points]
	for a, b in zip(points, points[1:]):
		way = b - a
		craft.slab("Trace", ((a.x + b.x) / 2, (a.y + b.y) / 2, z), (way.length + w, w, 0.010), paint(lit), 0, (0, 0, math.atan2(way.y, way.x)))
	dot("Trace end", (points[-1].x, points[-1].y, z), w * 1.5, "spark", (1, 1, 0.5))


def column(x, y, high, lit, r=0.30, z=0.165):
	"""A still of glass between a foot and a cap, with a coil of rose gold about it."""
	soften(part("Still foot", lathe([(0, z), (r * 1.45, z), (r * 1.45, z + 0.06), (r * 1.18, z + 0.13), (r * 1.12, z + 0.30), (r * 1.22, z + 0.34), (r * 1.22, z + 0.40), (0, z + 0.40)], 22), paint("pearl"), loc=(x, y, 0)), 0)
	a, b = z + 0.40, high - 0.42
	part("Still glass", lathe(smooth([(r * 0.92, a), (r * 1.02, a + (b - a) * 0.3), (r * 0.80, a + (b - a) * 0.75), (r * 0.72, b)], 3), 20), paint(lit), loc=(x, y, 0))
	part("Still coil", torus(r * 1.16, 0.022, 22, 5), paint("rosegold"), loc=(x, y, a - 0.02))
	turns = 3
	tube("Coil", [(x + math.cos(t) * q, y + math.sin(t) * q, zz) for t, q, zz in ((math.tau * turns * k / 42, r * (1.08 - 0.26 * k / 42), a + (b - a) * (0.06 + 0.88 * k / 42)) for k in range(43))], 0.018, "rosegold", 4)
	soften(part("Still cap", lathe([(0, b), (r * 1.05, b), (r * 1.10, b + 0.05), (r * 0.98, b + 0.12), (r * 0.60, b + 0.24), (r * 0.22, b + 0.30), (0, b + 0.31)], 22), paint("lilac"), loc=(x, y, 0)), 0)
	part("Cap ring", torus(r * 1.09, 0.020, 22, 5), paint("rosegold"), loc=(x, y, b + 0.05))
	crystal((x, y, b + 0.28), 0.055, 0.17, lit)


def works(x, y, z, r, teeth):
	"""A pair of wheels that turn on one axle."""
	ob = join([gear("Wheel", (0, 0, 0), r, teeth, 0.055, "rosegold", 0.16, 6), gear("Wheel", (0, 0, 0.07), r * 0.55, teeth // 2, 0.05, "brass", 0.36, 5)], "SpinWheel")
	ob.location = (x, y, z)
	return ob


def alchemy_table():
	"""Two squares by two. Two stills take in a thing each, a round table with a wheel under it brings them together in a globe."""
	bed(4, 4)
	z = hull(4, 4, 0.66, (-1,))
	c = (0.12, 0.06)
	for s, lit in ((-1, "aurasky"), (1, "aura")):
		moved(lambda: lily("Lily", "skyglaze" if s < 0 else "violetglaze"), s, -1)
		column(s * 1.06, -0.98, 2.45, lit, 0.33, z - 0.02)
		glass(curve((s * 1.06, -0.98, 2.12), (s * 1.06, -0.50, 2.72), (c[0] + s * 0.50, c[1], 2.62), (c[0] + s * 0.14, c[1], 2.10), 14), 0.055, lit)
		trace([(s * 1.06, -0.50), (s * 1.06, -0.30), (s * 0.90, -0.12)], lit, 0.035, z + 0.012)
	soften(part("Table stem", lathe([(0.98, z), (0.98, z + 0.05), (0.62, z + 0.10), (0.55, z + 0.24), (0, z + 0.24)], 36), paint("pearl"), loc=(*c, 0)), 0)
	works(*c, z + 0.115, 0.95, 32)
	soften(part("Table top", lathe([(0, z + 0.24), (0.88, z + 0.24), (0.96, z + 0.27), (0.96, z + 0.33), (0.90, z + 0.35), (0, z + 0.35)], 44), paint("lilac"), loc=(*c, 0)), 0)
	part("Table inlay", lathe([(0, z + 0.351), (0.82, z + 0.351), (0.82, z + 0.357), (0, z + 0.357)], 40), paint("night"), loc=(*c, 0))
	for r, h in ((0.82, 0.358), (0.56, 0.358), (0.962, 0.30)):
		part("Table ring", torus(r, 0.017, 36, 4), paint("rosegold"), loc=(*c, z + h))
	runes("Table letters", 0.69, z + 0.360, 20, "aurasky", 0.11, False, c)
	for k in range(3):
		a = math.tau * k / 3 + math.pi / 2
		o, m = Vector((math.cos(a), math.sin(a), 0)), Vector((*c, 0))
		tube("Cradle", curve(m + o * 0.50 + Vector((0, 0, z + 0.35)), m + o * 0.70 + Vector((0, 0, z + 0.60)), m + o * 0.58 + Vector((0, 0, z + 0.80)), m + o * 0.40 + Vector((0, 0, z + 0.88)), 10), 0.034, "rosegold", 7, 0.018)
	dot("Globe", (*c, 1.62), 0.45, "glass")
	bpy.data.objects["Globe"].data.shade_smooth()
	part("Globe band", torus(0.455, 0.026, 36, 6), paint("rosegold"), loc=(*c, 1.62))
	soften(part("Globe cap", lathe([(0, 0), (0.22, 0), (0.22, 0.05), (0.13, 0.10), (0.13, 0.17), (0, 0.17)], 22), paint("pearl"), loc=(*c, 2.01)), 0)
	moon("Moon", (*c, 2.36), 0.19, "pearl", 0.08)
	halo("SpinLetters", (*c, 1.62), 0.66, 18, "aurasky")
	for k in range(4):
		a = math.tau * k / 4 + math.pi / 4
		crystal((c[0] + 0.69 * math.cos(a), c[1] + 0.69 * math.sin(a), z + 0.42), 0.06, 0.22, "aura" if k % 2 else "auraroses").name = "TableCrystal"
	# the way out rises from the body in front of the left square
	soften(part("Out drum", lathe([(0, z - 0.1), (0.44, z - 0.1), (0.42, 0.98), (0.47, 1.02), (0.47, 1.08), (0.30, 1.20), (0, 1.24)], 28), paint("pearl"), loc=(-1.0, 1.16, 0)), 0)
	for h in (z + 0.02, 1.05):
		part("Drum ring", torus(0.455, 0.020, 28, 5), paint("rosegold"), loc=(-1.0, 1.16, h))
	crystal((-1.0, 1.16, 1.22), 0.08, 0.27, "spark")
	moved(lambda: tongue(0.62), -1, 1)
	glass(curve((c[0] - 0.62, c[1] + 0.35, z + 0.32), (-0.80, 0.66, 1.05), (-0.95, 0.72, 1.50), (-1.0, 1.06, 1.18), 12), 0.050, "spark")
	chimney(-1.38, 0.24, z, 1.62, 0.17, "aurasky")
	# a desk of flasks at the right, and a coil beside it
	soften(craft.slab("Desk", (0.98, 1.24, z + 0.14), (1.10, 0.62, 0.28), paint("mist"), 0.03), 0)
	craft.slab("Desk top", (0.98, 1.24, z + 0.30), (1.20, 0.70, 0.05), paint("pearl"), 0.012)
	plate((0.98, 1.555, z + 0.14), (0.96, 0.20), 0, "night")
	for k in range(3):
		gauge((0.68 + 0.30 * k, 1.56, z + 0.14), 0.085, 0, needle=0.35 + 0.2 * k)
	for x, y, h, lit in ((0.58, 1.26, 0.34, "auraroses"), (0.86, 1.14, 0.48, "aurasky"), (1.12, 1.30, 0.32, "spark"), (1.38, 1.16, 0.42, "aura")):
		part("Flask", lathe(smooth([(0, 0), (0.11, 0.0), (0.13, 0.08), (0.06, h * 0.6), (0.035, h * 0.72), (0.04, h * 0.95)], 2), 10), paint(lit), loc=(x, y, z + 0.325))
		dot("Stopper", (x, y, z + 0.325 + h * 0.98), 0.048, "rosegold")
	chimney(1.38, 0.30, z, 1.44, 0.17, "auraroses")
	bow((-1.0, 1.60, 0.98), 0.17)


def enchanting_altar():
	"""Four squares by two. Four pylons take in a thing each and send it as light to a great crystal under a moon."""
	bed(8, 4, "aura")
	z = hull(8, 4, 0.66, (-1,), "aura", "violetglaze")
	c = Vector((0.15, 0.30, 0))
	lights = ("aurasky", "aura", "auraroses", "spark")
	for k, x in enumerate((-3, -1, 1, 3)):
		lit = lights[k]
		moved(lambda: lily("Lily", "violetglaze" if k % 2 else "skyglaze"), x, -1)
		y, high = -1.12, 2.10 if k in (1, 2) else 2.30
		soften(craft.slab("Pylon foot", (x, y, z + 0.05), (0.86, 0.78, 0.12), paint("pearl"), 0.03), 0)
		for z0, z1, r0, r1, color in ((z + 0.1, z + 0.36, 0.40, 0.33, "pearl"), (z + 0.36, high - 0.35, 0.31, 0.23, "night"), (high - 0.35, high - 0.20, 0.31, 0.31, "pearl")):
			part("Pylon", lathe([(0, z0), (r0, z0), (r1, z1), (0, z1)], 8), paint(color), loc=(x, y, 0), rot=(0, 0, 22.5), smooth=False)
		for h, r in ((z + 0.36, 0.345), (high - 0.35, 0.30), (high - 0.20, 0.30)):
			part("Pylon ring", torus(r, 0.022, 8, 5), paint("rosegold"), loc=(x, y, h), rot=(0, 0, 22.5))
		runes("Pylon letters", 0.268, (z + high) / 2, 8, lit, 0.20, True, (x, y))
		crystal((x, y, high - 0.17), 0.16, 0.52, lit)
		for j in range(4):
			a = math.tau * (j + 0.5) / 4
			o = Vector((math.cos(a), math.sin(a), 0))
			tube("Crystal claw", curve(Vector((x, y, high - 0.20)) + o * 0.25, Vector((x, y, high)) + o * 0.33, Vector((x, y, high + 0.10)) + o * 0.25, Vector((x, y, high + 0.18)) + o * 0.15, 5), 0.020, "rosegold", 4, 0.010)
		s = -1 if x < 0 else 1
		if abs(x) > 2:
			glass(curve((x, y + 0.25, z + 0.55), (x, y + 0.95, z + 0.95), (s * 2.0, 0.35, z + 0.75), (c.x + s * 0.92, c.y - 0.05, z + 0.22), 14), 0.065, lit)
		else:
			glass(curve((x, y + 0.25, z + 0.40), (x, y + 0.55, z + 0.60), (s * 0.85, -0.45, z + 0.50), (c.x + s * 0.55, c.y - 0.62, z + 0.22), 10), 0.060, lit)
	# the altar
	h = z
	for r, up, color in ((1.12, 0.10, "pearl"), (0.94, 0.10, "mist")):
		soften(part("Step", lathe([(0, 0), (r, 0), (r, up - 0.02), (r - 0.02, up), (0, up)], 40), paint(color), loc=(c.x, c.y, h)), 0)
		part("Step ring", torus(r - 0.01, 0.018, 40, 5), paint("rosegold"), loc=(c.x, c.y, h + up - 0.01))
		h += up
	runes("Step letters", 1.03, z + 0.102, 26, "aurasky", 0.10, False, c)
	works(c.x, c.y, h + 0.015, 0.78, 28)
	soften(part("Altar", lathe(smooth([(0.46, h), (0.35, h + 0.10), (0.33, h + 0.20), (0.56, h + 0.32)], 3) + [(0.64, h + 0.33), (0.64, h + 0.40), (0.56, h + 0.42), (0, h + 0.42)], 36), paint("lilac"), loc=(c.x, c.y, 0)), 0)
	part("Altar ring", torus(0.645, 0.022, 40, 5), paint("rosegold"), loc=(c.x, c.y, h + 0.365))
	runes("Altar letters", 0.46, h + 0.426, 14, "spark", 0.10, False, c)
	crystal((c.x, c.y, h + 0.50), 0.28, 0.98, "aura").name = "BobCrystal"
	for k in range(6):
		a = math.tau * k / 6
		ob = crystal((c.x + 0.42 * math.cos(a), c.y + 0.42 * math.sin(a), h + 0.41), 0.06, 0.22, ("aurasky", "auraroses")[k % 2])
		ob.rotation_euler = (0, math.radians(16), a)
	halo("SpinLetters", (c.x, c.y, h + 1.06), 0.62, 18, "aurasky")
	halo("SpinOuter", (c.x, c.y, h + 0.84), 0.84, 24, "aura")
	# the moon stands up behind the crystal, between the middle pylons, so that it's seen from the front
	big = Vector((c.x, c.y - 0.62, 1.98))
	moon("Great moon", big, 0.88, "pearl", 0.15, 0, 0, 0.66)
	for s in (-1, 1):
		tube("Moon stem", curve((c.x + s * 0.98, big.y, z), (c.x + s * 1.22, big.y, 1.05), (c.x + s * 1.02, big.y, 1.30), (c.x + s * 0.70, big.y, 1.42), 12), 0.055, "rosegold", 8, 0.040)
		dot("Moon tip", (big.x + s * 0.62, big.y, big.z + 0.66), 0.055, "spark")
	for k in range(7):
		a = math.radians(205 + 130 * k / 6)
		dot("Moon stud", (big.x + 0.74 * math.cos(a), big.y + 0.075, big.z + 0.74 * math.sin(a)), 0.034, "aurasky" if k % 2 else "rosegold", (1, 0.6, 1))
	# coils, and the desks at both ends
	for s in (-1, 1):
		chimney(s * 2.05, -1.05, z, 1.72, 0.19, "aura")
		for q, high, lit in ((2.55, 1.30, "aurasky"), (3.02, 1.52, "aura"), (3.42, 1.22, "auraroses")):
			chimney(s * q, 0.12 if q != 3.02 else -0.02, z, high, 0.16, lit)
		soften(craft.slab("Desk", (s * 2.72, 1.12, z + 0.15), (1.55, 0.72, 0.30), paint("mist"), 0.03), 0)
		craft.slab("Desk top", (s * 2.72, 1.12, z + 0.325), (1.66, 0.82, 0.05), paint("pearl"), 0.012)
		plate((s * 2.72, 1.485, z + 0.15), (1.40, 0.22), 0, "night")
		for k in range(4):
			gauge((s * 2.72 - 0.52 + 0.347 * k, 1.49, z + 0.15), 0.092, 0, needle=0.25 + 0.17 * k)
		soften(part("Desk orb foot", lathe([(0, 0), (0.17, 0), (0.17, 0.04), (0.08, 0.09), (0.10, 0.15), (0, 0.15)], 18), paint("rosegold"), loc=(s * 2.72, 1.10, z + 0.35)), 0)
		dot("Desk orb", (s * 2.72, 1.10, z + 0.65), 0.19, "glass")
		for q, up, lit in ((2.20, 0.34, "spark"), (3.24, 0.40, "aurasky")):
			crystal((s * q, 1.10, z + 0.35), 0.085, up, lit)
	# the way out, and a pair of lamps at the other side of the front
	soften(part("Out drum", lathe([(0, z - 0.1), (0.46, z - 0.1), (0.44, 1.00), (0.50, 1.04), (0.50, 1.10), (0.32, 1.22), (0, 1.26)], 30), paint("pearl"), loc=(-1.0, 1.22, 0)), 0)
	for h1 in (z + 0.02, 1.07):
		part("Drum ring", torus(0.475, 0.020, 30, 5), paint("rosegold"), loc=(-1.0, 1.22, h1))
	crystal((-1.0, 1.22, 1.24), 0.09, 0.30, "spark")
	moved(lambda: tongue(0.66), -1, 1)
	glass(curve((c.x - 0.72, c.y + 0.50, z + 0.16), (-0.95, 0.85, z + 0.30), (-1.0, 0.72, 1.55), (-1.0, 1.10, 1.22), 12), 0.060, "spark")
	for x in (0.55, 1.45):
		soften(part("Lamp foot", lathe([(0, z), (0.20, z), (0.20, z + 0.04), (0.08, z + 0.14), (0.06, z + 0.40), (0.15, z + 0.48), (0, z + 0.50)], 18), paint("pearl"), loc=(x, 1.42, 0)), 0)
		crystal((x, 1.42, z + 0.49), 0.10, 0.34, "spark")


# ---- More machines of two squares by two ----

def fill(z, lit, *things):
	"""What stands about on a deck so that none of it lies bare: (kind, x, y, turn) each."""
	def put(ob, x, y, turn, at=(0, 0, 0)):
		ob.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(turn), 4, "Z") @ Matrix.Translation(at) @ ob.matrix_world
	for kind, x, y, turn in things:
		before = set(bpy.context.scene.objects)
		if kind == "grate":         # a hatch with light under it
			craft.slab("Grate", (0, 0, 0.018), (0.62, 0.40, 0.036), paint("mist"), 0.008)
			craft.slab("Grate light", (0, 0, 0.038), (0.50, 0.28, 0.006), paint(lit), 0)
			for k in range(6):
				craft.slab("Vent", (-0.21 + 0.084 * k, 0, 0.046), (0.030, 0.30, 0.018), paint("night"), 0)
		elif kind == "tank":        # a little boiler lying on its side
			soften(part("Tank", lathe(smooth([(0, -0.40), (0.13, -0.38), (0.19, -0.28), (0.19, 0.28), (0.13, 0.38), (0, 0.40)], 2), 18), paint("lilac"), loc=(0, 0, 0.27), rot=(0, 90, 0)), 0)
			for q in (-0.2, 0.2):
				tube("Pipe collar", [(q - 0.025, 0, 0.27), (q + 0.025, 0, 0.27)], 0.205, "rosegold", 18)
				craft.slab("Tank foot", (q, 0, 0.05), (0.07, 0.30, 0.12), paint("rosegold"), 0)
			gauge((0, 0.185, 0.29), 0.075, 0, needle=0.6)
			tube("Tank pipe", curve((0.0, 0, 0.45), (0.0, 0, 0.62), (0.34, 0, 0.62), (0.34, 0, 0.0), 12), 0.030, lit, 7)
		elif kind == "box":         # where the lines of light come together
			soften(craft.slab("Junction", (0, 0, 0.17), (0.40, 0.30, 0.34), paint("pearl"), 0.03), 0)
			plate((0, 0.155, 0.17), (0.30, 0.24), 0, "night")
			for k in range(3):
				craft.slab("Vent", (0, 0.172, 0.10 + 0.07 * k), (0.20, 0.016, 0.026), paint((lit, "spark", lit)[k]), 0)
			for s in (-1, 1):
				tube("Tank pipe", curve((s * 0.12, 0, 0.33), (s * 0.12, 0, 0.50), (s * 0.34, 0, 0.42), (s * 0.34, 0, 0.0), 10), 0.026, "rosegold" if s < 0 else lit, 6)
			dot("Lamp", (0, 0, 0.37), 0.06, "spark")
		elif kind == "gem":         # crystals growing in a dish
			soften(part("Dish", lathe([(0, 0), (0.20, 0), (0.26, 0.07), (0.23, 0.08), (0, 0.05)], 18), paint("rosegold")), 0)
			for k in range(5):
				a = k * 2.5
				crystal((0.12 * math.cos(a) * (k > 0), 0.12 * math.sin(a) * (k > 0), 0.05), 0.06 if k else 0.08, 0.36 - 0.045 * k, (lit, "aura", "aurasky", "auraroses", lit)[k])
		elif kind == "wheels":
			works(0, 0, 0.03, 0.34, 18)
		bpy.context.view_layer.update()
		for ob in set(bpy.context.scene.objects) - before:
			if ob.parent is None:
				put(ob, x, y, turn)


def lifted(build, x, y, grow, up):
	"""Builds something made about the ground's middle, larger and higher up."""
	before = set(bpy.context.scene.objects)
	build()
	bpy.context.view_layer.update()
	for ob in set(bpy.context.scene.objects) - before:
		if ob.parent is None:
			ob.matrix_world = Matrix.Translation((x, y, up)) @ Matrix.Diagonal((grow, grow, grow, 1)) @ ob.matrix_world


def body(z, lit, glaze, rim=("skyglaze", "violetglaze"), spare=False, across=2):
	"""What all of them stand on, with the ways in and out."""
	ways = [0 if across == 3 else -1] + ([1] if spare else [])
	bed(across * 2, 4, lit)
	hull(across * 2, 4, z, ways, lit, glaze)
	for k in range(across):
		moved(lambda: lily("Lily", rim[k % len(rim)]), 1 - across + 2 * k, -1)
	for x in ways:
		soften(part("Out drum", lathe([(0, z - 0.1), (0.42, z - 0.1), (0.40, 0.92), (0.45, 0.96), (0.45, 1.02), (0.28, 1.12), (0, 1.15)], 24), paint(glaze if x > 0 else "pearl"), loc=(x, 1.18, 0)), 0)
		part("Drum ring", torus(0.435, 0.020, 24, 5), paint("rosegold"), loc=(x, 1.18, 0.99))
		part("Drum ring", torus(0.435, 0.020, 24, 5), paint("rosegold"), loc=(x, 1.18, z + 0.02))
		crystal((x, 1.18, 1.13), 0.075, 0.24, "auraroses" if x > 0 else "spark")
		moved(lambda: tongue(0.62), x, 1)


def hopper(x, y, z, lit, color="pearl", high=0.75):
	"""A funnel over a way in, with light in it."""
	soften(part("Hopper", lathe([(0, z), (0.30, z), (0.30, z + 0.06), (0.16, z + 0.12), (0.14, z + high * 0.45), (0.36, z + high), (0.40, z + high), (0.40, z + high + 0.05), (0.33, z + high + 0.05), (0.30, z + high - 0.04), (0, z + high - 0.06)], 22), paint(color), loc=(x, y, 0)), 0)
	part("Hopper light", lathe([(0, z + high - 0.02), (0.315, z + high - 0.02), (0.315, z + high), (0, z + high + 0.02)], 20), paint(lit), loc=(x, y, 0))
	for h, r in ((0.12, 0.17), (0.45, 0.155), (1.0, 0.39)):
		part("Drum ring", torus(r, 0.018, 20, 4), paint("rosegold"), loc=(x, y, z + high * h if h > 0.2 else z + 0.12))


def desk(x, y, z, w, d, high=0.28, n=3, color="mist"):
	"""A desk with dials along its front."""
	soften(craft.slab("Desk", (x, y, z + high / 2), (w - 0.1, d - 0.08, high), paint(color), 0.03), 0)
	craft.slab("Desk top", (x, y, z + high + 0.02), (w, d, 0.05), paint("pearl"), 0.012)
	plate((x, y + d / 2 - 0.035, z + high / 2), (w - 0.24, high - 0.08), 0, "night")
	for k in range(n):
		gauge((x + (k - (n - 1) / 2) * (w - 0.3) / n, y + d / 2 - 0.03, z + high / 2), min(0.085, high * 0.36), 0, needle=0.3 + 0.2 * k)
	return z + high + 0.045


def flasks(x, y, z, colors, step=0.26):
	for k, lit in enumerate(colors):
		h = 0.30 + 0.09 * (k * 5 % 3)
		part("Flask", lathe(smooth([(0, 0), (0.10, 0.0), (0.12, 0.08), (0.055, h * 0.6), (0.034, h * 0.72), (0.04, h * 0.95)], 2), 10), paint(lit), loc=(x + step * k, y + 0.07 * (k % 2), z))
		part("Stopper", cyl(0.045, 0.03, 0.06, 8), paint("rosegold"), loc=(x + step * k, y + 0.07 * (k % 2), z + h * 0.94))


def log(name, a, b, r, color="bark", end="honey", seg=12):
	"""A round length of wood, pale at its ends."""
	a, b = Vector(a), Vector(b)
	way = (b - a).normalized()
	tube(name, [a, b], r, color, seg)
	for p, s in ((a, -1), (b, 1)):
		tube("Log end", [p, p + way * 0.006 * s], r * 0.84, end, seg)


def kiln_large():
	"""A great bud of glazed plates round a fire; bellows feed it, and it warms a boiler at each side."""
	z = 0.62
	body(z, "ember", "terra")
	c = (0.18, 0.02)
	soften(part("Hearth", lathe([(0, z), (1.02, z), (1.02, z + 0.06), (0.90, z + 0.10), (0, z + 0.10)], 36), paint("terra"), loc=(*c, 0)), 0)
	part("Table ring", torus(1.02, 0.020, 36, 4), paint("rosegold"), loc=(*c, z + 0.055))
	runes("Table letters", 0.95, z + 0.090, 24, "ember", 0.09, False, c)
	lifted(lambda: kiln_core(0.170, False), *c, 1.28, z + 0.08 - 0.170 * 1.28)
	for s, lit in ((-1, "ember"), (1, "spark")):
		hopper(s * 1.12, -1.10, z, lit, "terra", 0.82)
		glass(curve((s * 1.12, -0.86, z + 0.34), (s * 1.10, -0.40, z + 0.40), (c[0] + s * 1.0, -0.30, z + 0.55), (c[0] + s * 0.66, -0.12, z + 0.62), 10), 0.060, lit)
	chimney(-1.36, 0.10, z, 2.20, 0.18, "ember")
	chimney(1.42, -0.34, z, 1.90, 0.16, "spark")
	# bellows, at the right of the front
	for k in range(6):
		w = 0.29 - 0.03 * (k % 2)
		soften(part("Bellows", lathe([(0, 0), (w, 0), (w + 0.03, 0.035), (w, 0.07), (0, 0.07)], 20), paint("rosedye" if k % 2 else "terra"), loc=(1.18, 0.86, z + 0.10 + 0.07 * k)), 0)
	for h in (0.03, 0.52):
		soften(part("Bellows board", lathe([(0, 0), (0.36, 0), (0.36, 0.06), (0.30, 0.08), (0, 0.08)], 22), paint("honey"), loc=(1.18, 0.86, z + h)), 0)
	glass(curve((1.18, 0.86, z + 0.60), (1.18, 0.86, z + 0.90), (1.05, 0.50, z + 0.80), (0.82, 0.30, z + 0.45), 10), 0.05, "ember")
	desk(0.42, 1.36, z, 0.72, 0.36, 0.20, 2, "terra")
	for x, y in ((-1.36, 0.64), (-1.18, 0.60), (-1.27, 0.62)):
		tile = 0 if x != -1.27 else 0.13      # bricks, two and one
		craft.slab("Brick", (x, y, z + 0.065 + tile), (0.16, 0.30, 0.12), paint("terra"), 0.012)


	fill(z, "ember", ("tank", 0.05, -1.32, 180), ("box", 1.44, 0.16, -90), ("grate", -0.42, 1.24, 0))


def loom_large():
	"""A harp as wide as the machine, strung with light; spools stand at both sides and rolled cloth lies ready in front."""
	z = 0.52
	body(z, "aura", "violetglaze")
	lifted(loom_core, 0.05, -0.02, 1.30, z - 0.170 * 1.30)
	for s, lit in ((-1, "aurasky"), (1, "aura")):      # great cones of thread over the ways in
		soften(part("Cone foot", lathe([(0, z), (0.34, z), (0.34, z + 0.06), (0.20, z + 0.12), (0, z + 0.12)], 22), paint("pearl"), loc=(s * 1.12, -1.16, 0)), 0)
		part("Cone", lathe([(0, z + 0.12), (0.27, z + 0.12), (0.29, z + 0.18), (0.13, z + 0.86), (0.10, z + 0.90), (0, z + 0.90)], 20), paint("satin" if s < 0 else "silk"), loc=(s * 1.12, -1.16, 0))
		for k in range(6):
			part("Coil ring", torus(0.283 - 0.028 * k, 0.014, 18, 4), paint(lit), loc=(s * 1.12, -1.16, z + 0.24 + 0.115 * k))
		crystal((s * 1.12, -1.16, z + 0.90), 0.075, 0.24, lit)
		for q in range(3):
			tube("Thread", curve((s * 1.12, -1.16, z + 0.98), (s * 1.0, -1.0, 2.0), (s * 0.7, -0.6, 2.35), (s * (0.18 + 0.16 * q), -0.40, 2.12), 9), 0.008, lit, 4)
		# a rack of spools at each side
		for y in (-0.52, 0.36):
			tube("Rack post", [(s * 1.42, y, z), (s * 1.42, y, z + 1.02)], 0.035, "pearl", 8)
			dot("Rack knob", (s * 1.42, y, z + 1.04), 0.05, "rosegold")
		for i in range(3):
			h = z + 0.20 + 0.32 * i
			tube("Rack bar", [(s * 1.42, -0.52, h), (s * 1.42, 0.36, h)], 0.018, "rosegold", 6)
			for j in range(3):
				y = -0.36 + 0.28 * j
				color = ("satin", "rosedye", "aurasky", "silk", "aura", "mint")[(i * 2 + j + (1 if s > 0 else 0)) % 6]
				tube("Spool", [(s * 1.42, y - 0.085, h), (s * 1.42, y + 0.085, h)], 0.10, color, 12)
				for e in (-1, 1):
					tube("Spool end", [(s * 1.42, y + e * 0.085, h), (s * 1.42, y + e * 0.105, h)], 0.125, "pearl", 12)
	# bolts of cloth in a cradle, and the desk before them
	for k, color in enumerate(("satin", "rosedye", "silk")):
		x, h = ((0.62, 0.13), (0.90, 0.13), (0.76, 0.36))[k]
		tube("Bolt", [(x + 0.18, 0.80, z + h), (x + 0.18, 1.52, z + h)], 0.135, color, 16)
		tube("Bolt end", [(x + 0.18, 1.52, z + h), (x + 0.18, 1.535, z + h)], 0.05, "honey", 10)
	for y in (0.92, 1.40):
		tube("Cradle", curve((0.60, y, z + 0.30), (0.62, y, z - 0.02), (1.30, y, z - 0.02), (1.32, y, z + 0.30), 10), 0.028, "rosegold", 6)
	trace([(-0.6, 0.72), (0.2, 0.72), (0.2, 1.40)], "aura", 0.035, z + 0.012)
	gauge((-0.28, 1.625, z - 0.24), 0.10, 0, needle=0.7)
	flower("Desk orb foot", z, 0.05, 0.20, 8, "rosegold", 0.12, 4, (-0.12, 1.24))
	crystal((-0.12, 1.24, z + 0.05), 0.11, 0.36, "aura")


	fill(z, "aura", ("tank", -0.32, -1.36, 180), ("box", 0.44, -1.38, 180), ("wheels", 0.0, -0.78, 0), ("grate", -0.62, -0.72, 90), ("gem", 0.62, -0.74, 0), ("grate", 0.0, 0.0, 0), ("gem", 0.12, 0.86, 0))


def dye_vat_large():
	"""A wide vat with colour turning in it under a stirrer, a tank for each thing at the back, and cloth hung to dry in front."""
	z = 0.60
	body(z, "aurasky", "azure")
	c = (0.05, 0.02)
	side = smooth([(0.86, z), (0.98, z + 0.14), (1.02, z + 0.34), (0.96, z + 0.58)], 3)
	soften(part("Vat", lathe([(0, z)] + side + [(1.02, z + 0.62), (1.02, z + 0.68), (0.90, z + 0.68), (0.88, z + 0.52), (0, z + 0.50)], 40), paint("azure"), loc=(*c, 0)), 0)
	for k in range(12):
		scale = math.tau * k / 12
		ob = petal("Vat petal", (0, 0, 0), (1, 0, 0), 0.52, 0.40, "pearl" if k % 2 else "mist", -0.16, 0.12)
		ob.matrix_world = Matrix.Translation((*c, z + 0.02)) @ Matrix.Rotation(scale, 4, "Z") @ Matrix.Translation((0.985, 0, 0))
	for rr, h in ((1.02, 0.65), (0.905, 0.685)):
		part("Table ring", torus(rr, 0.022, 40, 5), paint("rosegold"), loc=(*c, z + h))
	part("Dye", lathe([(0, z + 0.60), (0.885, z + 0.60), (0.885, z + 0.612), (0, z + 0.62)], 36), paint("auraroses"), loc=(*c, 0))
	for k in range(2):      # two colours going round one another
		line = [(c[0] + math.cos(a + math.pi * k) * q, c[1] + math.sin(a + math.pi * k) * q, z + 0.622) for a, q in ((0.30 * i, 0.10 + 0.048 * i) for i in range(16))]
		tube("Dye swirl", line, 0.030, ("aurasky", "aura")[k], 5, 0.05)
	# the stirrer hangs from two arms
	for s in (-1, 1):
		tube("Arm", curve((c[0] + s * 1.18, c[1], z), (c[0] + s * 1.34, c[1], 1.7), (c[0] + s * 0.95, c[1], 2.32), (c[0], c[1], 2.36), 16), 0.060, "pearl", 9, 0.045)
		curl("Arm curl", (c[0] + s * 0.80, c[1], 2.20), (s, 0, 0), (0, 0, -1), 0.10, wire=0.020)
		part("Arm shoe", lathe([(0, 0), (0.15, 0), (0.15, 0.05), (0.09, 0.14), (0, 0.14)], 16), paint("rosegold"), loc=(c[0] + s * 1.18, c[1], z))
	soften(part("Stirrer head", lathe([(0, 2.20), (0.16, 2.20), (0.21, 2.27), (0.21, 2.40), (0.12, 2.47), (0, 2.48)], 20), paint("lilac"), loc=(*c, 0)), 0)
	moon("Moon", (*c, 2.60), 0.14, "rosegold", 0.06)
	blades = [part("Shaft", cyl(0.035, 0.035, 1.02, 10), paint("rosegold"), loc=(0, 0, 1.20))]
	for k in range(4):
		a = math.tau * k / 4
		ob = craft.slab("Blade", (0, 0, 0), (0.62, 0.05, 0.13), paint("silver"), 0.01)
		ob.matrix_world = Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((0.33, 0, 1.24)) @ Matrix.Rotation(0.5, 4, "X")
		blades.append(ob)
	wheel = gear("Stir gear", (0, 0, 2.10), 0.36, 18, 0.05, "brass", 0.22, 6)
	letter = halo("Stir letters", (0, 0, 1.76), 0.42, 14, "aurasky")
	ob = spin(blades + [wheel, letter])
	ob.location = (*c, 0)
	for s, lit in ((-1, "aurasky"), (1, "auraroses")):
		column(s * 1.24, -1.20, 2.02, lit, 0.27, z - 0.02)
		glass(curve((s * 1.24, -1.0, 1.05), (s * 1.18, -0.70, 1.62), (s * 0.80, -0.62, 1.62), (s * 0.55, -0.52, 1.24), 10), 0.05, lit)
	# cloth hung to dry
	for x in (0.30, 1.42):
		tube("Rack post", [(x, 1.28, z), (x, 1.28, z + 0.86)], 0.030, "pearl", 8)
		dot("Rack knob", (x, 1.28, z + 0.88), 0.045, "rosegold")
	tube("Rack bar", [(0.30, 1.28, z + 0.80), (1.42, 1.28, z + 0.80)], 0.018, "rosegold", 6)
	for k, color in enumerate(("rosedye", "satin", "mint")):
		x = 0.52 + 0.34 * k
		loops = []
		for i in range(6):
			w = z + 0.82 - 0.11 * i - (0.05 if k == 1 else 0) * (i / 5)
			loops.append([(x + u, 1.28 + 0.022 * math.sin(u * 26 + i * 0.7) * (i / 5 + 0.2) + d, w) for u, d in [(-0.14 + 0.28 * j / 8, 0.012) for j in range(9)] + [(0.14 - 0.28 * j / 8, -0.012) for j in range(9)]])
		rings("Hung cloth", loops, color)
	flasks(-0.32, 1.36, z + 0.01, ("rosedye", "aurasky"), 0.24)


	fill(z, "aurasky", ("tank", 0.0, -1.38, 180), ("gem", -1.44, 0.34, 0), ("box", 1.46, 0.66, -90), ("gem", 1.42, -0.62, 0), ("gem", -1.42, -0.56, 0))


def carpenter_bench_large():
	"""A long bench under a gantry whose wheel of light saws and planes; logs lie at the back, boards are stacked in front."""
	z = 0.60
	body(z, "spark", "mint")
	top = z + 0.36
	for s in (-1, 1):
		for y in (-0.42, 0.46):
			soften(part("Bench leg", lathe(smooth([(0.10, z), (0.075, z + 0.10), (0.12, z + 0.20), (0.09, top - 0.02)], 3) + [(0, top - 0.02)], 14), paint("pearl"), loc=(s * 1.18, y, 0)), 0)
	craft.slab("Bench belly", (0, 0.02, z + 0.17), (2.1, 0.86, 0.32), paint("mist"), 0.02)
	for k in range(4):
		plate((-0.80 + 0.53 * k, 0.46, z + 0.17), (0.44, 0.22), 0, "night")
	for k in range(4):
		craft.slab("Bench board", (0, -0.42 + 0.29 * k, top + 0.03), (2.86, 0.275, 0.07), paint("honey"), 0.012)
	for s in (-1, 1):
		craft.slab("Bench end", (s * 1.44, 0.015, top + 0.03), (0.07, 1.20, 0.10), paint("rosegold"), 0.012)
	log("Log", (-1.30, 0.02, top + 0.215), (0.02, 0.02, top + 0.215), 0.15)
	for k in range(3):
		craft.slab("Sawn board", (0.74, 0.02, top + 0.10 + 0.062 * k), (1.10, 0.30 - 0.02 * k, 0.045), paint("honey"), 0.006)
	# the gantry
	for y in (-0.72, 0.76):
		tube("Gantry", curve((0.05, y, z), (0.05, y * 1.22, 1.4), (0.05, y * 1.15, 2.0), (0.05, y * 0.55, 2.24), 14), 0.075, "pearl", 9, 0.06)
		part("Arm shoe", lathe([(0, 0), (0.17, 0), (0.17, 0.05), (0.10, 0.14), (0, 0.14)], 16), paint("rosegold"), loc=(0.05, y, z))
	tube("Gantry beam", [(0.05, -0.50, 2.22), (0.05, 0.54, 2.22)], 0.10, "mint", 12)
	for y in (-0.42, 0.46):
		tube("Pipe collar", [(0.05, y - 0.04, 2.22), (0.05, y + 0.04, 2.22)], 0.125, "rosegold", 12)
	soften(part("Head", lathe([(0, 1.70), (0.12, 1.70), (0.24, 1.80), (0.27, 1.98), (0.27, 2.24), (0.18, 2.36), (0, 2.40)], 22), paint("mint"), loc=(0.05, 0.02, 0)), 0)
	for h in (1.98, 2.22):
		part("Drum ring", torus(0.275, 0.020, 22, 5), paint("rosegold"), loc=(0.05, 0.02, h))
	moon("Moon", (0.05, 0.02, 2.53), 0.13, "rosegold", 0.06)
	saw = [gear("Saw", (0, 0, 1.60), 0.46, 26, 0.022, "silver", 0.30, 6), halo("Saw letters", (0, 0, 1.54), 0.30, 12, "spark"), part("Shaft", cyl(0.04, 0.04, 0.16, 10), paint("brass"), loc=(0, 0, 1.56))]
	spin(saw).location = (0.05, 0.02, 0)
	sheet = [Vector((0.05, y, h)) for y, h in ((-0.16, top + 0.06), (0.20, top + 0.06), (0.32, 1.58), (-0.28, 1.58))]      # a blade of light
	rings("Light blade", [[p + Vector((-0.010, 0, 0)) for p in sheet], [p + Vector((0.010, 0, 0)) for p in sheet]], "spark")
	# logs waiting over the ways in, in cradles
	for s in (-1, 1):
		for k, (dx, h) in enumerate(((-0.19, 0.17), (0.19, 0.17), (0.0, 0.47))):
			log("Log", (s * 0.98 + dx, -1.58, z + h + 0.02), (s * 0.98 + dx, -0.88, z + h + 0.02), 0.165, "bark", "honey")
		for y in (-1.44, -1.02):
			tube("Cradle", curve((s * 0.98 - 0.42, y, z + 0.44), (s * 0.98 - 0.40, y, z - 0.03), (s * 0.98 + 0.40, y, z - 0.03), (s * 0.98 + 0.42, y, z + 0.44), 10), 0.030, "rosegold", 6)
	chimney(0.0, -1.24, z, 1.72, 0.17, "spark")
	# boards tied up, and a rack of tools
	for i in range(5):
		for j in range(3):
			craft.slab("Stacked board", (0.62 + 0.29 * j, 1.22, z + 0.05 + 0.075 * i), (0.27, 0.72 - 0.05 * ((i + j) % 2), 0.06), paint("honey" if (i + j) % 3 else "bark"), 0.006)
	for y in (1.02, 1.42):
		craft.slab("Strap", (0.91, y, z + 0.20), (0.90, 0.05, 0.42), paint("rosegold"), 0.008)
	bow((0.91, 1.46, z + 0.44), 0.16, 0, "mint")
	gauge((-0.20, 1.625, z - 0.26), 0.11, 0, needle=0.5)
	part("Wheel post", cyl(0.05, 0.05, 0.30, 10), paint("rosegold"), loc=(-0.16, 1.14, z))
	works(-0.16, 1.14, z + 0.22, 0.30, 16)


	fill(z, "spark", ("box", -1.40, 0.72, 90), ("grate", 0.62, 0.80, 0), ("gem", 1.44, 1.36, 0), ("grate", -0.55, 0.78, 0), ("gem", 1.46, -0.56, 0), ("gem", -1.48, -0.66, 0))


def grand_alembic_large():
	"""A great copper still whose neck bends over into a cooler of glass; the dew runs out at the left, leftovers at the right."""
	z = 0.58
	body(z, "aurasky", "skyglaze", ("skyglaze", "violetglaze"), True)
	c = (-0.42, -0.22)
	soften(part("Furnace", lathe([(0, z), (0.92, z), (0.92, z + 0.06), (0.78, z + 0.12), (0.74, z + 0.34), (0.84, z + 0.38), (0.84, z + 0.44), (0, z + 0.44)], 34), paint("night"), loc=(*c, 0)), 0)
	for k in range(9):
		a = math.tau * k / 9
		ob = part("Port light", cyl(0.075, 0.06, 0.03, 10), paint("ember"))
		ob.matrix_world = Matrix.Translation((*c, z + 0.23)) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((0.745, 0, 0)) @ Matrix.Rotation(math.pi / 2, 4, "Y")
	for rr, h in ((0.92, 0.055), (0.84, 0.41)):
		part("Table ring", torus(rr, 0.020, 34, 4), paint("rosegold"), loc=(*c, z + h))
	pot = smooth([(0.60, z + 0.42), (0.80, z + 0.58), (0.82, z + 0.80), (0.60, z + 1.06), (0.30, z + 1.24), (0.21, z + 1.38), (0.23, z + 1.48)], 4)
	soften(part("Pot", lathe(pot + [(0, z + 1.50)], 34), paint("copper"), loc=(*c, 0)), 0)
	for h in (0.70, 1.02, 1.36):
		part("Pot hoop", torus(at_height(pot, z + h) + 0.008, 0.024, 34, 5), paint("brass"), loc=(*c, z + h))
	runes("Pot letters", at_height(pot, z + 0.86) + 0.004, z + 0.86, 18, "aurasky", 0.13, True, c)
	window = Vector((c[0], c[1] + 0.80, z + 0.70))
	gauge((window.x - 0.04, window.y - 0.02, z + 0.86), 0.15, 0, needle=0.7)
	neck = curve((*c, z + 1.44), (c[0], c[1], z + 2.05), (0.55, -0.12, z + 2.22), (0.98, 0.10, z + 1.62), 16)
	tube("Neck", neck, 0.19, "copper", 12, 0.10)
	for i in (3, 7, 11):
		way = (neck[i + 1] - neck[i]).normalized()
		tube("Pipe collar", [neck[i] - way * 0.03, neck[i] + way * 0.03], 0.20 - 0.09 * i / 16 + 0.012, "brass", 12)
	# the cooler, a worm of copper in a glass of light
	k0 = (0.98, 0.10)
	soften(part("Cooler foot", lathe([(0, z), (0.50, z), (0.50, z + 0.08), (0.42, z + 0.16), (0, z + 0.16)], 26), paint("pearl"), loc=(*k0, 0)), 0)
	part("Cooler", cyl(0.30, 0.30, 1.22, 20), paint("glass"), loc=(*k0, z + 0.14))
	tube("Worm", [(k0[0] + math.cos(a) * 0.335, k0[1] + math.sin(a) * 0.335, z + 0.22 + 1.06 * i / 60) for i, a in ((i, math.tau * 5 * i / 60) for i in range(61))], 0.030, "copper", 5)
	soften(part("Cooler cap", lathe([(0, z + 1.34), (0.42, z + 1.34), (0.42, z + 1.42), (0.26, z + 1.54), (0, z + 1.58)], 26), paint("skyglaze"), loc=(*k0, 0)), 0)
	for h in (0.15, 1.36):
		part("Drum ring", torus(0.43, 0.022, 26, 5), paint("rosegold"), loc=(*k0, z + h))
	spin([halo("Cooler letters", (0, 0, 0), 0.52, 16, "aurasky")]).location = (*k0, z + 0.80)
	for s, lit in ((-1, "aurasky"), (1, "aura")):
		hopper(s * 1.24, -1.24, z, lit, "skyglaze" if s < 0 else "violetglaze", 0.72)
	glass(curve((-1.24, -1.0, z + 0.36), (-1.36, -0.60, z + 0.50), (-1.36, -0.30, z + 0.80), (-1.18, -0.22, z + 0.80), 10), 0.05, "aurasky")
	glass(curve((1.0, -1.20, z + 0.36), (0.60, -1.12, z + 0.50), (0.30, -0.80, z + 0.80), (0.12, -0.52, z + 0.80), 10), 0.05, "aura")
	glass(curve((0.72, 0.34, z + 0.30), (0.20, 0.62, z + 0.36), (-0.60, 0.70, z + 0.80), (-1.0, 1.10, z + 0.50), 14), 0.045, "aurasky")
	glass(curve((1.04, 0.44, z + 0.30), (1.10, 0.66, z + 0.70), (1.02, 0.86, z + 0.75), (1.0, 1.10, z + 0.50), 10), 0.045, "auraroses")
	d = desk(0.02, 1.32, z, 0.80, 0.42, 0.20, 3, "skyglaze")
	flasks(-0.24, 1.26, d, ("aurasky", "spark", "auraroses"), 0.25)
	chimney(-1.44, 0.44, z, 1.42, 0.13, "aurasky")


	fill(z, "aurasky", ("tank", 0.10, -1.38, 180), ("gem", 0.66, -0.66, 0), ("box", 1.46, -0.62, -90), ("grate", 0.30, 0.86, 0), ("gem", -0.56, 0.96, 0))


def transmutation_mirror_large():
	"""A tall mirror in a silver frame with a moon on it. What stands on the round before it comes out as something else."""
	z = 0.56
	body(z, "aurasky", "lilac")
	c = Vector((0.10, -0.30, 1.62))
	soften(craft.slab("Mirror foot", (c.x, c.y, z + 0.09), (2.0, 0.62, 0.18), paint("pearl"), 0.04), 0)
	craft.slab("Mirror foot step", (c.x, c.y, z + 0.22), (1.6, 0.48, 0.10), paint("lilac"), 0.02)
	plate((c.x, c.y + 0.315, z + 0.09), (1.7, 0.12), 0, "night")
	def oval(grow, y, n=40, wave_=0.0):
		return [(c.x + (0.72 + grow + wave_ * abs(math.sin(5 * a))) * math.cos(a), c.y + y, c.z + (0.90 + grow + wave_ * abs(math.sin(5 * a))) * math.sin(a)) for a in (math.tau * k / n for k in range(n))]
	rings("Mirror back", [oval(0.02, -0.12), oval(0.10, -0.07), oval(0.10, 0.02)], "lilac")
	rings("Mirror frame", [oval(0.10, -0.05), oval(0.13, 0.04), oval(0.08, 0.10), oval(-0.02, 0.07), oval(-0.05, 0.02)], "silver", 0, (False, False))
	rings("Mirror face", [oval(-0.02, 0.0), oval(-0.02, 0.035)], "glass")
	for q, color, y in ((-0.20, "aurasky", 0.040), (-0.42, "silk", 0.045)):
		edge = oval(q, y)
		tube("Mirror ripple", edge + edge[:2], 0.012, color, 4)
	edge = oval(0.135, 0.045)
	tube("Mirror wire", edge + edge[:2], 0.018, "rosegold", 5)
	for k in range(16):      # letters round the frame
		a = math.tau * (k + 0.5) / 16
		ob = craft.slab("Pylon letters", (0, 0, 0), (0.030 if k % 2 else 0.075, 0.012, 0.085 if k % 3 else 0.040), paint("aurasky" if k % 2 else "aura"), 0)
		ob.matrix_world = Matrix.Translation((c.x + 0.765 * math.cos(a), c.y + 0.094, c.z + 0.945 * math.sin(a))) @ Matrix.Rotation(math.pi / 2 - a, 4, "Y")
	moon("Great moon", (c.x, c.y + 0.02, 2.62), 0.20, "silver", 0.09)
	for s in (-1, 1):
		curl("Frame curl", (c.x + s * 0.42, c.y + 0.04, 2.46), (s, 0, 0), (0, 0, 1), 0.13, "silver", 0.026)
		curl("Frame curl", (c.x + s * 0.80, c.y + 0.04, 0.92), (s, 0, 0), (0, 0, -1), 0.13, "silver", 0.026)
		tube("Mirror brace", curve((c.x + s * 0.98, c.y, z + 0.15), (c.x + s * 1.22, c.y, 1.0), (c.x + s * 1.10, c.y, 1.5), (c.x + s * 0.86, c.y, 1.62), 12), 0.05, "rosegold", 8, 0.036)
		dot("Mirror pin", (c.x + s * 0.86, c.y + 0.04, 1.62), 0.075, "spark")
	# what feeds it, at its back
	for s, lit in ((-1, "aurasky"), (1, "aura")):
		column(s * 1.18, -1.20, 1.90, lit, 0.25, z - 0.02)
		glass(curve((s * 1.18, -1.02, 0.96), (s * 1.12, -0.74, 1.30), (s * 0.80, -0.62, 1.52), (s * 0.40, -0.43, 1.52), 10), 0.055, lit)
	soften(part("Mirror hub", lathe([(0, 0), (0.42, 0), (0.42, 0.06), (0.30, 0.12), (0.16, 0.15), (0, 0.15)], 24), paint("silver"), loc=(c.x, c.y - 0.10, 1.52), rot=(90, 0, 0)), 0)
	chimney(0.02, -1.20, z, 1.44, 0.17, "auraroses")
	# the round where a thing is changed
	d = (0.40, 0.72)
	soften(part("Round", lathe([(0, z), (0.62, z), (0.62, z + 0.08), (0.50, z + 0.12), (0.50, z + 0.20), (0.44, z + 0.23), (0, z + 0.23)], 32), paint("pearl"), loc=(*d, 0)), 0)
	part("Round inlay", cyl(0.42, 0.42, 0.012, 28), paint("night"), loc=(*d, z + 0.226))
	runes("Step letters", 0.34, z + 0.242, 12, "aurasky", 0.10, False, d)
	for rr, h in ((0.62, 0.08), (0.46, 0.225)):
		part("Step ring", torus(rr, 0.018, 30, 4), paint("rosegold"), loc=(*d, z + h))
	crystal((*d, z + 0.42), 0.13, 0.42, "aura").name = "BobCrystal"
	spin([halo("Round letters", (0, 0, 0), 0.40, 14, "aurasky")]).location = (*d, z + 0.62)
	for s in (-1, 1):      # little mirrors turned to it
		x, y = (-0.36, 0.42) if s < 0 else (1.26, 0.40)
		tube("Lamp stem", [(x, y, z), (x, y, z + 0.52)], 0.030, "rosegold", 8)
		ob = part("Small mirror", lathe([(0, -0.03), (0.21, -0.03), (0.23, 0.0), (0.19, 0.025), (0, 0.012)], 22), paint("silver"))
		way = Matrix.Translation((x, y, z + 0.70)) @ Matrix.Rotation(0.6 * s, 4, "Z") @ Matrix.Rotation(-math.pi / 2, 4, "X")
		ob.matrix_world = way
		ob = part("Small glass", cyl(0.17, 0.17, 0.012, 20), paint("glass"))
		ob.matrix_world = way @ Matrix.Translation((0, 0, 0.018))
	works(-1.10, 0.18, z + 0.02, 0.40, 20)
	chimney(1.36, 1.26, z, 1.30, 0.14, "aura")
	desk(0.62, 1.46, z, 0.72, 0.26, 0.18, 2, "lilac")
	for q in range(8):      # the ribs of its back
		a = math.tau * (q + 0.5) / 8
		tube("Mirror rib", [(c.x + 0.30 * math.cos(a), c.y - 0.15, c.z - 0.08 + 0.30 * math.sin(a)), (c.x + 0.74 * math.cos(a), c.y - 0.125, c.z + 0.92 * math.sin(a))], 0.030, "silver", 6)
		dot("Mirror pin", (c.x + 0.55 * math.cos(a + 0.39), c.y - 0.12, c.z + 0.66 * math.sin(a + 0.39)), 0.05, "aurasky" if q % 2 else "aura")
	edge = oval(-0.16, -0.125)
	tube("Mirror wire", edge + edge[:2], 0.018, "rosegold", 5)
	crystal((c.x, c.y - 0.22, 1.36), 0.11, 0.34, "aurasky")
	fill(z, "aurasky", ("tank", 0.60, -1.36, 180), ("box", -0.54, -1.38, 180), ("grate", -0.72, -0.72, 90), ("gem", 0.86, -0.74, 0), ("box", 1.46, -0.44, -90), ("gem", -0.46, 1.10, 0), ("gem", -1.44, -0.44, 0))


# ---- Machines of three squares by two, and one of four ----

def ember_hearth_large():
	"""A smelter: a tower with a crucible of molten light at its top, a hammer at one side of it and moulds at the other."""
	z = 0.60
	body(z, "ember", "terra", ("skyglaze", "violetglaze", "skyglaze"), False, 3)
	c = (0.0, -0.18)
	tower = [(1.02, z), (1.02, z + 0.10), (0.92, z + 0.14), (0.74, z + 0.78), (0.70, z + 1.16), (0.84, z + 1.34), (0.90, z + 1.42), (0.90, z + 1.52), (0.76, z + 1.52), (0.70, z + 1.40), (0, z + 1.36)]
	part("Tower", lathe([(0, z)] + tower, 12), paint("night"), loc=(*c, 0), rot=(0, 0, 15), smooth=False)
	for k in range(12):
		a = math.tau * k / 12 + math.radians(30)
		o = Vector((math.cos(a), math.sin(a), 0))
		base = Vector((*c, 0))
		tube("Tower rib", [base + o * 0.95 + Vector((0, 0, z + 0.14)), base + o * 0.77 + Vector((0, 0, z + 0.78)), base + o * 0.73 + Vector((0, 0, z + 1.16)), base + o * 0.88 + Vector((0, 0, z + 1.38))], 0.040, "terra" if k % 2 else "pearl", 6)
	for h, rr in ((0.12, 1.0), (0.80, 0.77), (1.47, 0.91)):
		part("Table ring", torus(rr, 0.030, 36, 5), paint("rosegold"), loc=(*c, z + h))
	part("Molten", lathe([(0, z + 1.44), (0.72, z + 1.44), (0.72, z + 1.455), (0, z + 1.47)], 28), paint("ember"), loc=(*c, 0))
	part("Molten heart", lathe([(0, z + 1.472), (0.42, z + 1.460), (0.42, z + 1.468), (0, z + 1.482)], 24), paint("spark"), loc=(*c, 0))
	for k in range(6):      # windows on the fire
		a = math.tau * k / 6 + math.radians(30)
		ob = craft.slab("Fire window", (0, 0, 0), (0.05, 0.22, 0.36), paint("ember" if k % 2 else "spark"), 0.01)
		ob.matrix_world = Matrix.Translation((*c, z + 0.44)) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((0.845, 0, 0)) @ Matrix.Rotation(-0.25, 4, "Y")
	runes("Table letters", 0.80, z + 1.00, 16, "ember", 0.14, True, c)
	spin([gear("Crown gear", (0, 0, 0), 0.62, 24, 0.05, "rosegold", 0.16, 0), halo("Crown letters", (0, 0, 0.10), 0.46, 16, "ember")]).location = (*c, z + 1.72)
	for s in (-1, 1):
		tube("Crown arm", curve((c[0] + s * 0.90, c[1], z + 1.46), (c[0] + s * 1.02, c[1], z + 1.80), (c[0] + s * 0.60, c[1], z + 2.04), (c[0], c[1], z + 2.04), 12), 0.045, "pearl", 7, 0.036)
	crystal((*c, z + 1.86), 0.09, 0.28, "spark")
	# the molten light runs down a gutter to the way out
	gutter = curve((0, 0.62, z + 1.40), (0, 0.98, z + 1.36), (0, 0.86, z + 0.86), (0, 1.12, z + 0.56), 12)
	tube("Gutter", gutter, 0.105, "rosegold", 8, 0.085)
	tube("Gutter light", [p + Vector((0, 0.035, 0.035)) for p in gutter], 0.080, "ember", 7, 0.065)
	for k, lit in ((-1, "ember"), (0, "spark"), (1, "ember")):
		hopper(k * 2.0, -1.20 if k else -1.34, z, lit, "terra", 0.78 if k else 0.62)
	for s in (-1, 1):
		glass(curve((s * 2.0, -0.98, z + 0.36), (s * 1.70, -0.60, z + 0.60), (s * 1.24, -0.40, z + 1.0), (s * 0.70, -0.26, z + 0.98), 12), 0.060, "ember")
		chimney(s * 1.18, -1.30, z, 2.02 if s < 0 else 1.78, 0.17, "ember")
	# the hammer and its anvil
	h = (-1.95, 0.34)
	soften(craft.slab("Anvil block", (h[0], h[1], z + 0.14), (0.72, 0.62, 0.28), paint("bark"), 0.03), 0)
	soften(craft.slab("Anvil", (h[0], h[1], z + 0.40), (0.66, 0.30, 0.16), paint("silver"), 0.03), 0)
	soften(craft.slab("Anvil waist", (h[0], h[1], z + 0.30), (0.36, 0.24, 0.10), paint("silver"), 0.02), 0)
	craft.slab("Hot bar", (h[0], h[1], z + 0.50), (0.42, 0.11, 0.05), paint("ember"), 0.006)
	for y in (-0.44, 0.44):
		tube("Hammer post", [(h[0], h[1] + y, z), (h[0], h[1] + y, z + 1.36)], 0.060, "pearl", 9)
		part("Arm shoe", lathe([(0, 0), (0.13, 0), (0.13, 0.04), (0.08, 0.12), (0, 0.12)], 14), paint("rosegold"), loc=(h[0], h[1] + y, z))
	tube("Hammer beam", [(h[0], h[1] - 0.52, z + 1.36), (h[0], h[1] + 0.52, z + 1.36)], 0.085, "terra", 10)
	soften(craft.slab("Hammer", (h[0], h[1], z + 0.86), (0.36, 0.34, 0.26), paint("rosegold"), 0.03), 0)
	tube("Hammer rod", [(h[0], h[1], z + 0.94), (h[0], h[1], z + 1.42)], 0.045, "silver", 9)
	gauge((h[0], h[1] + 0.58, z + 1.36), 0.11, 0, needle=0.8)
	# moulds, and what came out of them
	for i in range(3):
		for j in range(3 - i):
			ob = soften(craft.slab("Ingot", (1.62 + 0.30 * j + 0.15 * i, 0.30, z + 0.10 + 0.13 * i), (0.25, 0.52, 0.11), paint(("silver", "copper", "brass")[(i + j) % 3]), 0.02), 0)
	soften(craft.slab("Ingot tray", (1.92, 0.30, z + 0.02), (1.06, 0.70, 0.05), paint("mist"), 0.01), 0)
	for j in range(4):
		soften(craft.slab("Mould", (1.32 + 0.37 * j, 1.18, z + 0.09), (0.31, 0.56, 0.18), paint("night"), 0.02), 0)
		craft.slab("Mould light", (1.32 + 0.37 * j, 1.18, z + 0.186), (0.20, 0.42, 0.012), paint("ember" if j % 2 else "spark"), 0)
	desk(-1.55, 1.36, z, 1.16, 0.36, 0.20, 4, "terra")
	fill(z, "ember", ("gem", -2.42, 1.20, 0), ("box", 2.42, -0.40, -90), ("wheels", -1.12, 0.72, 0), ("grate", 0.86, 0.92, 90), ("gem", -2.45, -0.42, 0), ("tank", 1.62, -0.62, 0))


def jar(x, y, z, lit, big=1.0):
	part("Jar", lathe([(0, z), (0.105 * big, z), (0.115 * big, z + 0.03), (0.115 * big, z + 0.19 * big), (0.08 * big, z + 0.24 * big), (0, z + 0.24 * big)], 12), paint(lit), loc=(x, y, 0))
	return part("Jar lid", cyl(0.090 * big, 0.085 * big, 0.05 * big, 12), paint("rosegold"), loc=(x, y, z + 0.24 * big))


def jarring_table_large():
	"""Jars go round on a table under a filler; empty ones wait on shelves at the left, a tank of what goes in them stands right."""
	z = 0.58
	body(z, "aurasky", "mint", ("skyglaze", "violetglaze", "skyglaze"), False, 3)
	c = (0.0, -0.10)
	soften(part("Round stem", lathe([(0, z), (0.86, z), (0.86, z + 0.06), (0.46, z + 0.12), (0.40, z + 0.30), (0, z + 0.30)], 30), paint("pearl"), loc=(*c, 0)), 0)
	table = [soften(part("Round", lathe([(0, 0), (0.92, 0), (1.00, 0.04), (1.00, 0.10), (0.94, 0.12), (0, 0.12)], 40), paint("mint")), 0), part("Round ring", torus(1.0, 0.024, 40, 5), paint("rosegold"), loc=(0, 0, 0.07)), runes("Round letters", 0.42, 0.13, 12, "aurasky", 0.10)]
	for k in range(8):
		a = math.tau * k / 8
		before = set(bpy.context.scene.objects)
		jar(0.74 * math.cos(a), 0.74 * math.sin(a), 0.12, ("spark", "aurasky", "auraroses", "aura")[k % 4], 1.15)
		table += list(set(bpy.context.scene.objects) - before)
	spin(table).location = (*c, z + 0.32)
	part("Pillar", cyl(0.13, 0.10, 0.90, 14), paint("pearl"), loc=(*c, z + 0.44))
	soften(part("Filler", lathe(smooth([(0, 1.62), (0.30, 1.64), (0.46, 1.76), (0.44, 1.98), (0.26, 2.14), (0, 2.20)], 3), 26), paint("skyglaze"), loc=(*c, 0)), 0)
	part("Table ring", torus(0.47, 0.024, 26, 5), paint("rosegold"), loc=(*c, 1.80))
	moon("Moon", (*c, 2.34), 0.15, "rosegold", 0.06)
	for k in range(4):
		a = math.tau * (k + 0.5) / 4
		o = Vector((math.cos(a), math.sin(a), 0)); m = Vector((*c, 0))
		glass(curve(m + o * 0.42 + Vector((0, 0, 1.84)), m + o * 0.72 + Vector((0, 0, 1.92)), m + o * 0.78 + Vector((0, 0, 1.70)), m + o * 0.74 + Vector((0, 0, 1.40)), 9), 0.045, ("spark", "aurasky", "auraroses", "aura")[k])
	# shelves of empty jars
	for x in (-2.52, -1.36):
		tube("Shelf post", [(x, -0.24, z), (x, -0.24, z + 1.34)], 0.045, "pearl", 8)
		tube("Shelf post", [(x, 0.18, z), (x, 0.18, z + 1.34)], 0.045, "pearl", 8)
	for i in range(3):
		h = z + 0.10 + 0.44 * i
		craft.slab("Shelf", (-1.94, -0.03, h), (1.28, 0.56, 0.05), paint("honey"), 0.01)
		for j in range(4):
			jar(-2.36 + 0.28 * j, -0.03 + 0.07 * (j % 2), h + 0.025, "glass" if (i + j) % 3 else "silk")
	tube("Shelf crest", curve((-2.52, -0.03, z + 1.34), (-2.3, -0.03, z + 1.66), (-1.58, -0.03, z + 1.66), (-1.36, -0.03, z + 1.34), 14), 0.032, "rosegold", 7)
	crystal((-1.94, -0.03, z + 1.56), 0.09, 0.28, "aurasky")
	# the tank
	column(1.88, -0.12, 2.36, "spark", 0.46, z - 0.02)
	glass(curve((1.88, -0.12, 2.28), (1.6, -0.12, 2.62), (0.9, -0.12, 2.52), (0.40, -0.12, 2.02), 14), 0.060, "spark")
	for k, lit in ((-1, "aurasky"), (0, "glass"), (1, "spark")):
		hopper(k * 2.0, -1.24, z, lit, "skyglaze" if k else "mint", 0.66)
	glass(curve((-1.76, -1.20, z + 0.30), (-1.2, -1.2, z + 0.36), (-0.9, -0.9, z + 0.30), (-0.62, -0.66, z + 0.10), 10), 0.05, "aurasky")
	glass(curve((2.0, -1.0, z + 0.36), (2.1, -0.8, z + 0.5), (2.0, -0.7, z + 0.6), (1.92, -0.50, z + 0.44), 8), 0.05, "spark")
	# lids being pressed, and a crate packed with straw
	desk(1.62, 1.18, z, 1.30, 0.62, 0.26, 4, "mint")
	for j in range(4):
		jar(1.16 + 0.30 * j, 1.12, z + 0.305, ("spark", "auraroses", "aurasky", "aura")[j], 1.05)
	tube("Press", curve((1.0, 0.92, z + 0.30), (1.0, 0.92, z + 0.95), (2.2, 0.92, z + 0.95), (2.2, 0.92, z + 0.30), 14), 0.030, "rosegold", 7)
	soften(craft.slab("Crate", (-1.80, 1.12, z + 0.17), (1.02, 0.62, 0.34), paint("honey"), 0.02), 0)
	craft.slab("Crate straw", (-1.80, 1.12, z + 0.345), (0.90, 0.50, 0.03), paint("spark"), 0.01)
	for j in range(6):
		jar(-2.10 + 0.30 * (j % 3), 1.00 + 0.24 * (j // 3), z + 0.31, ("aurasky", "spark", "auraroses")[(j + j // 3) % 3], 0.95)
	for x in (-2.24, -1.36):
		craft.slab("Strap", (x, 1.12, z + 0.17), (0.05, 0.66, 0.36), paint("rosegold"), 0.006)
	bow((-1.80, 1.45, z + 0.22), 0.15, 0, "mint")
	fill(z, "aurasky", ("tank", -1.0, -1.38, 180), ("box", 1.0, -1.38, 180), ("gem", 2.48, 0.52, 0), ("gem", 1.18, 0.62, 0), ("grate", -0.80, 1.06, 90), ("gem", 2.48, -0.72, 0))


def whisking_basin_large():
	"""A great bowl under a head with a whisk of silver wire; a churn stands at the left and a little mill at the right."""
	z = 0.58
	body(z, "spark", "lilac", ("skyglaze", "violetglaze", "skyglaze"), False, 3)
	c = (0.0, -0.06)
	soften(part("Bowl foot", lathe([(0, z), (0.80, z), (0.80, z + 0.06), (0.52, z + 0.12), (0.46, z + 0.20), (0, z + 0.20)], 30), paint("rosegold"), loc=(*c, 0)), 0)
	bowl = smooth([(0.40, z + 0.18), (0.78, z + 0.30), (1.02, z + 0.56), (1.10, z + 0.86)], 5)
	soften(part("Bowl", lathe([(0, z + 0.18)] + bowl + [(1.16, z + 0.90), (1.16, z + 0.95), (1.05, z + 0.95), (0.98, z + 0.70), (0, z + 0.62)], 44), paint("pearl"), loc=(*c, 0)), 0)
	for h, rr in ((0.925, 1.165), (0.50, at_height(bowl, z + 0.50) + 0.006)):
		part("Table ring", torus(rr, 0.024, 44, 5), paint("rosegold"), loc=(*c, z + h))
	runes("Pot letters", at_height(bowl, z + 0.68) + 0.004, z + 0.68, 22, "spark", 0.13, True, c)
	cream = [(1.02, z + 0.80), (0.80, z + 0.85), (0.62, z + 0.82), (0.44, z + 0.90), (0.26, z + 0.88), (0, z + 0.96)]
	soften(part("Cream", lathe(list(reversed(smooth(cream, 3))), 30), paint("silk"), loc=(*c, 0)), 0)
	line = [(c[0] + math.cos(a) * q, c[1] + math.sin(a) * q, z + 0.865) for a, q in ((0.34 * i, 0.22 + 0.034 * i) for i in range(20))]
	tube("Dye swirl", line, 0.026, "spark", 5, 0.040)
	# the head, on two arms
	for s in (-1, 1):
		tube("Arm", curve((c[0] + s * 1.30, c[1], z), (c[0] + s * 1.50, c[1], 1.7), (c[0] + s * 1.0, c[1], 2.34), (c[0], c[1], 2.30), 16), 0.070, "pearl", 9, 0.055)
		part("Arm shoe", lathe([(0, 0), (0.17, 0), (0.17, 0.05), (0.10, 0.14), (0, 0.14)], 16), paint("rosegold"), loc=(c[0] + s * 1.30, c[1], z))
		curl("Arm curl", (c[0] + s * 0.86, c[1], 2.22), (s, 0, 0), (0, 0, -1), 0.11, wire=0.020)
	soften(part("Head", lathe(smooth([(0, 2.02), (0.20, 2.04), (0.32, 2.16), (0.30, 2.34), (0.16, 2.46), (0, 2.48)], 3), 24), paint("lilac"), loc=(*c, 0)), 0)
	part("Drum ring", torus(0.325, 0.022, 24, 5), paint("rosegold"), loc=(*c, 2.20))
	moon("Moon", (*c, 2.60), 0.14, "rosegold", 0.06)
	whisk = [part("Shaft", cyl(0.04, 0.04, 0.42, 10), paint("rosegold"), loc=(0, 0, 1.68)), gear("Whisk gear", (0, 0, 1.92), 0.34, 18, 0.05, "brass", 0.22, 6)]
	for k in range(5):
		a = math.pi * k / 5
		o = Vector((math.cos(a), math.sin(a), 0))
		whisk.append(tube("Whisk wire", curve(o * 0.05 + Vector((0, 0, 1.72)), o * 0.46 + Vector((0, 0, 1.40)), o * 0.42 + Vector((0, 0, 1.12)), Vector((0, 0, 1.10)), 8) + curve(Vector((0, 0, 1.10)), o * -0.42 + Vector((0, 0, 1.12)), o * -0.46 + Vector((0, 0, 1.40)), o * -0.05 + Vector((0, 0, 1.72)), 8)[1:], 0.016, "silver", 5))
	spin(whisk).location = (*c, 0)
	# the churn
	column(-1.98, -0.10, 2.12, "silk", 0.42, z - 0.02)
	glass(curve((-1.98, -0.10, 2.02), (-1.86, -0.10, 2.36), (-1.30, -0.16, 2.10), (-0.86, -0.16, 1.62), 12), 0.055, "silk")
	# the mill
	m = (1.98, -0.10)
	soften(part("Mill stone", lathe([(0, z), (0.48, z), (0.48, z + 0.22), (0.44, z + 0.25), (0, z + 0.25)], 26), paint("mist"), loc=(*m, 0)), 0)
	spin([soften(part("Runner", lathe([(0, 0), (0.43, 0), (0.43, 0.18), (0.38, 0.22), (0, 0.22)], 26), paint("silver")), 0), runes("Runner letters", 0.30, 0.226, 10, "spark", 0.09)]).location = (*m, z + 0.27)
	for k in range(3):
		a = math.tau * k / 3 + 0.5
		tube("Mill leg", [(m[0] + 0.52 * math.cos(a), m[1] + 0.52 * math.sin(a), z), (m[0] + 0.40 * math.cos(a), m[1] + 0.40 * math.sin(a), z + 0.98)], 0.036, "rosegold", 7)
	soften(part("Mill hopper", lathe([(0, z + 0.60), (0.09, z + 0.60), (0.12, z + 0.74), (0.44, z + 1.12), (0.48, z + 1.12), (0.48, z + 1.18), (0.40, z + 1.18), (0, z + 1.06)], 22), paint("honey"), loc=(*m, 0)), 0)
	part("Grain", lathe([(0, z + 1.24), (0.20, z + 1.19), (0.40, z + 1.13), (0, z + 1.10)], 18), paint("spark"), loc=(*m, 0))
	glass(curve((1.56, -0.10, z + 0.24), (1.36, 0.10, z + 0.34), (1.36, 0.36, z + 0.90), (0.96, 0.24, z + 1.02), 10), 0.05, "spark")
	for k, lit in ((-1, "silk"), (0, "auraroses"), (1, "spark")):
		hopper(k * 2.0, -1.24, z, lit, "lilac" if k else "pearl", 0.66 if k else 0.56)
	# a tray of what it makes, and crocks
	desk(1.62, 1.24, z, 1.30, 0.54, 0.22, 4, "lilac")
	for j in range(4):
		part("Cake", lathe(smooth([(0, z + 0.26), (0.11, z + 0.26), (0.12, z + 0.36)], 2) + [(0.125, z + 0.36), (0.09, z + 0.42), (0.045, z + 0.48), (0, z + 0.52)], 12), paint(("silk", "honey", "rosedye", "silk")[j]), loc=(1.16 + 0.30 * j, 1.20, 0))
		dot("Stopper", (1.16 + 0.30 * j, 1.20, z + 0.53), 0.035, "spark" if j % 2 else "auraroses")
	for j, color in enumerate(("skyglaze", "pearl", "lilac")):
		x = -2.30 + 0.44 * j
		soften(part("Crock", lathe(smooth([(0.13, z), (0.20, z + 0.12), (0.19, z + 0.28), (0.13, z + 0.36)], 3) + [(0.16, z + 0.39), (0.05, z + 0.45), (0, z + 0.45)], 16), paint(color), loc=(x, 1.22 - 0.12 * (j % 2), 0)), 0)
		dot("Stopper", (x, 1.22 - 0.12 * (j % 2), z + 0.47), 0.045, "rosegold")
	bow((-1.86, 1.36, z + 0.20), 0.14, 0, "satin")
	fill(z, "spark", ("tank", -1.0, -1.40, 180), ("box", 1.0, -1.38, 180), ("gem", 2.48, 0.62, 0), ("grate", -0.84, 1.18, 90), ("gem", -2.46, 0.66, 0), ("wheels", -1.36, 0.72, 0))


def comet_carousel_large():
	"""Comets with tails of light ride round a pillar of stars under a crown; a spyglass follows them and lanterns wait to be lit."""
	z = 0.56
	body(z, "spark", "azure", ("skyglaze", "violetglaze", "skyglaze"), False, 3)
	c = (0.0, -0.14)
	h = z
	for rr, up, color in ((1.16, 0.09, "pearl"), (0.98, 0.09, "azure")):
		soften(part("Step", lathe([(0, 0), (rr, 0), (rr, up - 0.02), (rr - 0.02, up), (0, up)], 40), paint(color), loc=(*c, h)), 0)
		part("Step ring", torus(rr - 0.01, 0.020, 40, 5), paint("rosegold"), loc=(*c, h + up - 0.01))
		h += up
	runes("Step letters", 1.07, z + 0.094, 26, "spark", 0.10, False, c)
	soften(part("Pillar", lathe(smooth([(0.40, h), (0.26, h + 0.16), (0.20, h + 0.50), (0.24, h + 0.96), (0.16, h + 1.30)], 4) + [(0, h + 1.32)], 24), paint("night"), loc=(*c, 0)), 0)
	for k in range(12):
		a = k * 2.4
		q = 0.18 + 0.09 * k
		dot("Moon stud", (c[0] + 0.25 * math.cos(a), c[1] + 0.25 * math.sin(a), h + q), 0.026 + 0.010 * (k % 2), "spark" if k % 3 else "aurasky")
	comets = [part("Shaft", torus(0.95, 0.026, 44, 6), paint("rosegold"), loc=(0, 0, 1.24)), part("Shaft", torus(0.62, 0.020, 36, 5), paint("brass"), loc=(0, 0, 1.70))]
	for k in range(6):
		a = math.tau * k / 6
		o = Vector((math.cos(a), math.sin(a), 0))
		comets.append(tube("Spoke", curve(o * 0.18 + Vector((0, 0, 1.94)), o * 0.5 + Vector((0, 0, 1.98)), o * 0.90 + Vector((0, 0, 1.66)), o * 0.95 + Vector((0, 0, 1.24)), 9), 0.022, "rosegold", 5))
		lit = ("spark", "aurasky", "auraroses")[k % 3]
		up = 1.12 + 0.20 * (k % 2)
		comets.append(dot("Comet", o * 0.95 + Vector((0, 0, up)), 0.125, lit))
		for j, (wide, long) in enumerate(((0.085, 0.62), (0.050, 0.86))):
			tail = [(0.95 * math.cos(a - b), 0.95 * math.sin(a - b), up + 0.05 * j) for b in (long * i / 7 for i in range(8))]
			comets.append(tube("Comet tail", tail, wide, "silk" if j else lit, 6, 0.006))
	spin(comets).location = (*c, 0)
	soften(part("Crown", lathe([(0, 2.02), (0.30, 2.02), (0.62, 1.94), (0.66, 1.98), (0.40, 2.16), (0.18, 2.34), (0, 2.38)], 30), paint("azure"), loc=(*c, 0)), 0)
	lace("Crown lace", 0.64, 1.985, 0.13, 12, "pearl")
	part("Table ring", torus(0.655, 0.018, 32, 5), paint("rosegold"), loc=(*c, 1.98))
	crystal((*c, 2.36), 0.09, 0.26, "spark")
	# the spyglass
	s = Vector((1.92, -0.06, 0))
	soften(part("Glass foot", lathe([(0, z), (0.46, z), (0.46, z + 0.07), (0.26, z + 0.13), (0.14, z + 0.50), (0.16, z + 0.62), (0, z + 0.64)], 24), paint("pearl"), loc=s), 0)
	part("Drum ring", torus(0.46, 0.022, 24, 5), paint("rosegold"), loc=s + Vector((0, 0, z + 0.06)))
	works(s.x, s.y, z + 0.14, 0.40, 20)
	a, b = s + Vector((0.46, 0.36, z + 0.44)), s + Vector((-0.44, -0.36, z + 1.10))
	for q0, q1, rr, color in ((0.0, 0.30, 0.11, "azure"), (0.28, 0.66, 0.145, "night"), (0.64, 1.0, 0.19, "azure")):
		tube("Spyglass", [a.lerp(b, q0), a.lerp(b, q1)], rr, color, 14)
		tube("Pipe collar", [a.lerp(b, q1 - 0.03), a.lerp(b, q1)], rr + 0.018, "rosegold", 14)
	tube("Spyglass eye", [a.lerp(b, 1.0), a.lerp(b, 1.012)], 0.165, "aurasky", 14)
	# lanterns waiting on a stand
	for k, x in enumerate((-2.42, -1.98, -1.54)):
		high = z + (0.72, 0.98, 0.72)[k]
		tube("Lamp stem", [(x, -0.10, z), (x, -0.10, high)], 0.034, "pearl", 8)
		part("Arm shoe", lathe([(0, 0), (0.14, 0), (0.14, 0.04), (0.07, 0.11), (0, 0.11)], 14), paint("rosegold"), loc=(x, -0.10, z))
		part("Lantern", lathe(smooth([(0.06, high), (0.17, high + 0.10), (0.18, high + 0.24), (0.07, high + 0.36)], 3), 12), paint(("aurasky", "spark", "auraroses")[k]), loc=(x, -0.10, 0))
		for q in (0.0, 0.36):
			part("Drum ring", torus(0.085, 0.022, 14, 5), paint("rosegold"), loc=(x, -0.10, high + q))
		crystal((x, -0.10, high + 0.37), 0.035, 0.13, "spark")
	tube("Garland", curve((-2.42, -0.10, z + 0.60), (-2.2, 0.0, z + 0.30), (-1.76, 0.0, z + 0.30), (-1.54, -0.10, z + 0.60), 12), 0.018, "spark", 5)
	for k, lit in ((-1, "aurasky"), (0, "spark"), (1, "auraroses")):
		hopper(k * 2.0, -1.26, z, lit, "azure" if k else "pearl", 0.62 if k else 0.50)
	for q, lit in ((-1, "aurasky"), (1, "auraroses")):
		glass(curve((q * 1.78, -1.22, z + 0.28), (q * 1.4, -1.2, z + 0.40), (q * 1.2, -0.8, z + 0.36), (q * 0.86, -0.66, z + 0.10), 10), 0.05, lit)
	# star charts on a desk, and rockets in a rack
	desk(1.60, 1.22, z, 1.34, 0.60, 0.24, 4, "azure")
	craft.slab("Chart", (1.44, 1.20, z + 0.292), (0.66, 0.42, 0.008), paint("silk"), 0)
	for k in range(5):
		dot("Moon stud", (1.20 + 0.12 * k, 1.12 + 0.17 * ((k * 3) % 4) / 3, z + 0.30), 0.020, "spark" if k % 2 else "aurasky", (1, 1, 0.4))
	dot("Desk orb", (2.02, 1.16, z + 0.43), 0.13, "aurasky")
	part("Drum ring", torus(0.155, 0.014, 22, 5), paint("rosegold"), loc=(2.02, 1.16, z + 0.43), rot=(24, 0, 0))
	soften(craft.slab("Rack", (-1.72, 1.20, z + 0.12), (1.20, 0.46, 0.24), paint("mist"), 0.02), 0)
	for k in range(4):
		x = -2.14 + 0.28 * k
		part("Rocket", cyl(0.085, 0.085, 0.42, 12), paint(("azure", "rosedye", "honey", "lilac")[k]), loc=(x, 1.20, z + 0.22))
		part("Rocket nose", cyl(0.110, 0.0, 0.20, 12), paint("pearl"), loc=(x, 1.20, z + 0.64))
		part("Drum ring", torus(0.090, 0.014, 14, 4), paint("spark"), loc=(x, 1.20, z + 0.44))
	fill(z, "spark", ("tank", -1.0, -1.40, 180), ("box", 1.0, -1.38, 180), ("gem", 2.48, 0.62, 0), ("gem", -2.46, 0.52, 0), ("grate", -0.84, 1.26, 90), ("gem", 2.48, -0.72, 0), ("grate", -1.40, 0.52, 0))


def aether_sieve_large():
	"""Three sieves one over another, each finer, shaken by light; what falls through is caught in orbs, the rest slides aside."""
	z = 0.60
	body(z, "aura", "violetglaze", ("skyglaze", "violetglaze"), True, 4)
	lights = ("aurasky", "aura", "auraroses", "spark")
	c = (0.0, -0.10)
	soften(part("Basin", lathe([(0, z), (1.22, z), (1.22, z + 0.08), (1.08, z + 0.14), (1.12, z + 0.34), (1.18, z + 0.36), (1.18, z + 0.42), (1.04, z + 0.42), (1.0, z + 0.26), (0, z + 0.24)], 44), paint("pearl"), loc=(*c, 0)), 0)
	part("Basin light", lathe([(0, z + 0.30), (1.02, z + 0.30), (1.02, z + 0.31), (0, z + 0.32)], 36), paint("aura"), loc=(*c, 0))
	for h, rr in ((0.07, 1.22), (0.40, 1.185)):
		part("Table ring", torus(rr, 0.024, 44, 5), paint("rosegold"), loc=(*c, z + h))
	for i, (h, rr, n, color) in enumerate(((1.24, 0.96, 6, "lilac"), (1.68, 0.80, 5, "violetglaze"), (2.10, 0.98, 4, "lilac"))):
		soften(part("Sieve", lathe([(rr, h - 0.08), (rr + 0.05, h - 0.08), (rr + 0.07, h + 0.10), (rr, h + 0.10), (rr, h - 0.08)], 36), paint(color), loc=(*c, 0)), 0)
		for q in (-0.08, 0.10):
			part("Sieve ring", torus(rr + 0.045, 0.022, 36, 5), paint("rosegold"), loc=(*c, h + q))
		for k in range(-n, n + 1):
			w = rr * k / (n + 1)
			long = math.sqrt(rr * rr - w * w)
			for turn in (0, 1):
				ends = [(-long, w, h - 0.02), (long, w, h - 0.02)] if turn else [(w, -long, h - 0.02), (w, long, h - 0.02)]
				tube("Sieve wire", [(c[0] + x, c[1] + y, q) for x, y, q in ends], 0.012, "brass" if turn else "rosegold", 4)
	part("Aether", lathe([(0, 2.24), (0.30, 2.23), (0.62, 2.18), (0.92, 2.11), (0, 2.10)], 26), paint("aura"), loc=(*c, 0))
	for k in range(14):      # grains on their way down
		a = k * 2.4
		q = 0.12 + 0.045 * k
		crystal((c[0] + q * math.cos(a), c[1] + q * math.sin(a), 1.02 + 0.92 * ((k * 5) % 14) / 14), 0.030 + 0.012 * (k % 2), 0.10, lights[k % 4])
	for k in range(4):
		a = math.tau * (k + 0.5) / 4
		o = Vector((math.cos(a), math.sin(a), 0)); m = Vector((*c, 0))
		tube("Sieve post", curve(m + o * 1.16 + Vector((0, 0, z + 0.36)), m + o * 1.34 + Vector((0, 0, 1.4)), m + o * 1.24 + Vector((0, 0, 1.9)), m + o * 1.12 + Vector((0, 0, 2.40)), 12), 0.060, "pearl", 8, 0.045)
		crystal(m + o * 1.12 + Vector((0, 0, 2.38)), 0.085, 0.26, lights[k])
	spin([halo("Sieve letters", (0, 0, 0), 1.34, 32, "aurasky")]).location = (*c, 1.46)
	# four stills bring it what it needs
	for k, x in enumerate((-3, -1, 1, 3)):
		if abs(x) > 2:
			column(x * 0.98, -1.16, 2.16, lights[k], 0.30, z - 0.02)
			s = -1 if x < 0 else 1
			glass(curve((x * 0.98, -1.16, 2.06), (s * 2.7, -0.9, 2.62), (s * 1.6, -0.4, 2.66), (s * 0.70, -0.16, 2.26), 16), 0.065, lights[k])
		else:
			hopper(x, -1.36, z, lights[k], "violetglaze", 0.62)
			glass(curve((x, -1.30, z + 0.56), (x * 1.2, -1.36, 1.8), (x * 0.9, -1.2, 2.56), (x * 0.5, -0.5, 2.28), 14), 0.050, lights[k])
	# orbs that hold what has been sifted
	for s in (-1, 1):
		for j, lit in enumerate(("aura", "aurasky") if s < 0 else ("spark", "auraroses")):
			x, y = s * (2.10 + 0.86 * j), 0.16
			soften(part("Orb foot", lathe([(0, z), (0.34, z), (0.34, z + 0.06), (0.17, z + 0.12), (0.14, z + 0.30), (0.26, z + 0.40), (0, z + 0.40)], 20), paint("pearl"), loc=(x, y, 0)), 0)
			big = 0.34 if j == 0 else 0.29
			dot("Orb", (x, y, z + 0.40 + big * 0.86), big, lit)
			bpy.context.scene.objects[-1].data.shade_smooth()
			part("Drum ring", torus(big + 0.012, 0.022, 26, 5), paint("rosegold"), loc=(x, y, z + 0.40 + big * 0.86), rot=(18 * s, 0, 0))
			crystal((x, y, z + 0.40 + big * 1.8), 0.05, 0.16, lit)
		glass(curve((s * 1.12, 0.0, z + 0.22), (s * 1.4, 0.0, z + 0.22), (s * 1.6, 0.1, z + 0.50), (s * 1.82, 0.16, z + 0.60), 8), 0.05, "aura")
		tube("Orb pipe", curve((s * 2.40, 0.16, z + 0.72), (s * 2.52, 0.16, z + 0.86), (s * 2.60, 0.16, z + 0.86), (s * 2.70, 0.16, z + 0.70), 7), 0.040, "rosegold", 7)
		desk(s * 2.66, 1.16, z, 1.56, 0.66, 0.26, 4, "violetglaze")
		chimney(s * 2.02, -0.92, z, 1.70, 0.17, "aura" if s < 0 else "spark")
	flasks(-3.24, 1.12, z + 0.305, ("aurasky", "spark", "aura", "auraroses", "aurasky"), 0.28)
	for k in range(5):
		crystal((2.10 + 0.28 * k, 1.14, z + 0.305), 0.075, 0.24 + 0.08 * (k % 2), lights[k % 4])
	fill(z, "aura", ("tank", 0.0, -1.42, 180), ("gem", -3.48, -0.42, 0), ("gem", 3.48, -0.42, 0), ("grate", 0.0, 1.26, 90), ("box", -3.46, 0.50, 90), ("box", 3.46, 0.50, -90), ("gem", 1.62, 0.76, 0), ("gem", -1.62, 0.76, 0), ("grate", 2.62, -1.0, 90), ("wheels", -2.62, -0.62, 0))


# ---- Ribbons: beds of light (which the game lays in them, see mana_stream.gd) between rails ----

# ---- The small ones, on one square ----

def small(z, lit, glaze, rim=None):
	"""A body for one square, with a spout in front, and a flower behind if something goes in."""
	bed(2, 2, lit)
	hull(2, 2, z, (0,), lit, glaze)
	if rim:
		lily("Lily", rim)
	else:
		plate((0, -0.665, (z + 0.12) / 2), (0.66, z - 0.40), math.pi, "night")
		for k in range(3):
			gauge((-0.21 + 0.21 * k, -0.675, (z + 0.12) / 2), 0.08, math.pi, lit, 0.25 + 0.25 * k)
	soften(part("Out drum", lathe([(0, z - 0.1), (0.26, z - 0.1), (0.25, 0.86), (0.29, 0.89), (0.29, 0.94), (0.16, 1.00), (0, 1.02)], 22), paint("pearl"), loc=(0, 0.40, 0)), 0)
	part("Drum ring", torus(0.285, 0.016, 22, 5), paint("rosegold"), loc=(0, 0.40, 0.915))
	crystal((0, 0.40, 1.00), 0.045, 0.15, "spark")
	tongue(0.62)


def cap(at, r, high, color, lit, ribs=9):
	"""The hat of a mushroom in glaze, ribbed with rose gold, with a hem of pearl and lights let into it."""
	x, y, z = at
	shape = smooth([(r, 0.0), (r * 0.97, high * 0.30), (r * 0.74, high * 0.72), (r * 0.36, high * 0.95), (0, high)], 3)
	soften(part("Cap", lathe([(0, 0.02), (r * 0.94, -0.02)] + shape, 36 if r > 0.4 else 16), paint(color), loc=at), 0)
	part("Cap rim", torus(r, 0.026, 36 if r > 0.4 else 18, 6 if r > 0.4 else 5), paint("rosegold"), loc=at)
	hem = lace("Hem", r * 0.93, 0.0, 0.10 if r > 0.4 else 0.05, 18 if r > 0.4 else 9, "pearl", r * 0.97)
	hem.location = at
	part("Cap light", torus(r * 0.62, 0.022, 28 if r > 0.4 else 14, 5 if r > 0.4 else 4), paint(lit), loc=(x, y, z - 0.03))
	for k in range(ribs):
		a = math.tau * k / ribs
		tube("Rib", [(x + math.cos(a) * (q + 0.004), y + math.sin(a) * (q + 0.004), z + h + 0.004) for q, h in shape[:-2]], 0.011, "rosegold", 4)
		b = a + math.pi / ribs
		i = 3 if k % 2 else 6
		q, h = shape[i]
		dot("Cap stud", (x + math.cos(b) * q, y + math.sin(b) * q, z + h), 0.060 * r / 0.8 if k % 2 else 0.045 * r / 0.8, lit if k % 2 else "pearl", (1, 1, 0.7))
	return z + high


def gathering(caps, lit, glaze, coils):
	"""A mushroom of glass and glaze that draws what grows up through its stem. A better one has one hat more."""
	z = 0.60
	small(z, lit, glaze)
	y = -0.10
	soften(part("Stem foot", lathe([(0, z), (0.36, z), (0.34, z + 0.05), (0.24, z + 0.10), (0, z + 0.10)], 24), paint("pearl"), loc=(0, y, 0)), 0)
	top = caps[-1][1]
	part("Stem", cyl(0.15, 0.13, top - z - 0.06, 16), paint(lit), loc=(0, y, z + 0.08))
	for k in range(3):
		a = math.tau * k / 3 + 0.4
		tube("Stem vine", [(math.cos(a + 2.4 * t / 12) * 0.185, y + math.sin(a + 2.4 * t / 12) * 0.185, z + 0.08 + (top - z - 0.08) * t / 12) for t in range(13)], 0.022, "rosegold", 6)
	turning = [gear("Ring gear", (0, 0, z + 0.03), 0.50, 22, 0.05, "rosegold", 0.18, 0)]
	for k in range(5):       # leaves that turn and gather
		a = math.tau * k / 5
		o = Vector((math.cos(a), math.sin(a), 0))
		turning.append(petal("Leaf", o * 0.36 + Vector((0, 0, z + 0.06)), o, 0.34, 0.24, "leaf", -0.55, -0.25, 0.018))
	spin(turning).location = (0, y, 0)
	for r, h, high, color in caps:
		end = cap((0, y, h), r, high, color, lit, 9 if r > 0.6 else 7)
	halo("SpinLetters", (0, y, end + 0.10), 0.20 + 0.04 * len(caps), 9, lit)
	green = [tube("Sprout stem", curve((0, 0, -0.03), (0.02, 0, 0.08), (-0.02, 0, 0.14), (0, 0, 0.21), 6), 0.020, "leaf", 7)]
	for s in (-1, 1):
		green.append(petal("Sprout leaf", (0, 0, 0.18), (s, 0, 0), 0.20, 0.13, "leaf", -0.95, -0.35, 0.014))
	join(green, "Sprout").location = (0, y, end)
	for x, q, high in coils:
		chimney(x, q, z, high, 0.085, lit)
	for s in (-1, 1):
		glass(curve((s * 0.48, 0.30, z), (s * 0.50, 0.34, z + 0.26), (s * 0.36, 0.40, z + 0.32), (s * 0.24, 0.40, z + 0.24), 8), 0.030, lit)


def gatherer():
	gathering([(0.86, 1.16, 0.50, "mint")], "auramint", "leaf", [(0.46, -0.48, 1.0)])


def gatherer_mk2():
	gathering([(0.86, 1.08, 0.40, "skyglaze"), (0.58, 1.50, 0.34, "mint")], "aurasky", "skyglaze", [(-0.46, -0.48, 0.96), (0.46, -0.48, 0.96)])


def gatherer_mk3():
	gathering([(0.86, 1.04, 0.34, "violetglaze"), (0.64, 1.36, 0.30, "azure"), (0.42, 1.66, 0.28, "mint")], "aura", "violetglaze", [(-0.46, -0.48, 0.92), (0.46, -0.48, 0.92)])
	for k in range(3):       # it reaches further: three arms with a light at the end
		a = math.tau * k / 3 - math.pi / 2
		o, m = Vector((math.cos(a), math.sin(a), 0)), Vector((0, -0.10, 0))
		tube("Arm", curve(m + o * 0.62 + Vector((0, 0, 1.40)), m + o * 0.92 + Vector((0, 0, 1.50)), m + o * 0.88 + Vector((0, 0, 1.80)), m + o * 0.70 + Vector((0, 0, 1.86)), 9), 0.024, "rosegold", 7, 0.014)
		dot("Arm light", m + o * 0.68 + Vector((0, 0, 1.86)), 0.055, "spark")


def dew_collector():
	"""A silver lily held up to the sky; the dew runs down a coil into the glass under it."""
	z = 0.60
	small(z, "aurasky", "skyglaze")
	c = Vector((0, -0.10, 0))
	soften(part("Still foot", lathe([(0, z), (0.34, z), (0.34, z + 0.06), (0.25, z + 0.11), (0, z + 0.11)], 24), paint("pearl"), loc=c), 0)
	part("Still glass", lathe(smooth([(0.22, z + 0.10), (0.27, z + 0.26), (0.18, z + 0.46), (0.14, z + 0.62)], 3), 18), paint("aurasky"), loc=c)
	tube("Coil", [(c.x + math.cos(t) * 0.30, c.y + math.sin(t) * 0.30, z + 0.10 + 0.50 * t / 25.2) for t in (0.6 * k for k in range(43))], 0.022, "rosegold", 5)
	dish = smooth([(0.14, 1.18), (0.40, 1.22), (0.62, 1.34), (0.72, 1.50)], 4)
	soften(part("Dish bowl", lathe([(0, 1.18)] + dish + [(0.68, 1.50), (0.58, 1.37), (0, 1.30)], 40), paint("silver"), loc=c), 0)
	part("Dish rim", torus(0.70, 0.026, 40, 6), paint("rosegold"), loc=c + Vector((0, 0, 1.50)))
	part("Dew", lathe([(0, 1.36), (0.62, 1.40), (0.62, 1.43), (0, 1.43)], 32), paint("aurasky"), loc=c)
	for r in (0.24, 0.44):
		part("Dew ring", torus(r, 0.010, 28, 4), paint("silk"), loc=c + Vector((0, 0, 1.432)))
	for k in range(12):
		a = math.tau * k / 12
		o = Vector((math.cos(a), math.sin(a), 0))
		petal("Petal", c + o * (0.50 if k % 2 else 0.60) + Vector((0, 0, 1.24 if k % 2 else 1.30)), o, 0.70 if k % 2 else 0.58, 0.46, "skyglaze" if k % 2 else "pearl", -0.66, 0.10, 0.018)
	for k in range(4):
		a = math.tau * (k + 0.5) / 4
		o = Vector((math.cos(a), math.sin(a), 0))
		tube("Leg", curve(c * (0.6) + o * 0.62 + Vector((0, 0, z)), c + o * 0.72 + Vector((0, 0, z + 0.30)), c + o * 0.34 + Vector((0, 0, 1.0)), c + o * 0.48 + Vector((0, 0, 1.24)), 10), 0.030, "pearl", 8, 0.022)
	tube("Drop arm", curve(c + Vector((0, -0.66, 1.50)), c + Vector((0, -0.80, 1.95)), c + Vector((0, -0.30, 2.20)), c + Vector((0, 0, 2.02)), 14), 0.030, "rosegold", 8, 0.018)
	drop = part("BobDrop", lathe(smooth([(0, 0), (0.10, 0.05), (0.115, 0.13), (0.05, 0.24), (0, 0.34)], 3), 16), paint("aurasky"), loc=c + Vector((0, 0, 1.62)))
	halo("SpinDewHalo", c + Vector((0, 0, 1.74)), 0.32, 12, "aurasky")
	for s in (-1, 1):
		chimney(s * 0.47, -0.48, z, 1.10, 0.08, "aurasky")
		glass(curve((s * 0.22, c.y + 0.10, z + 0.20), (s * 0.44, 0.10, z + 0.30), (s * 0.46, 0.38, z + 0.36), (s * 0.24, 0.40, z + 0.24), 8), 0.030, "aurasky")


def cloud_spinner():
	"""A cage of three arms with a cloud in it, wound round a spindle; spools of it stand at the corners."""
	z = 0.60
	small(z, "aura", "violetglaze")
	c = Vector((0, -0.12, 0))
	soften(part("Spindle foot", lathe([(0, z), (0.42, z), (0.42, z + 0.06), (0.20, z + 0.12), (0.10, z + 0.20), (0, z + 0.20)], 26), paint("pearl"), loc=c), 0)
	part("Drum ring", torus(0.42, 0.016, 28, 5), paint("rosegold"), loc=c + Vector((0, 0, z + 0.055)))
	random.seed(8)
	puffs = [part("Shaft", cyl(0.035, 0.035, 1.02, 10), paint("rosegold"), loc=(0, 0, z + 0.18)), gear("Spindle gear", (0, 0, z + 0.14), 0.36, 18, 0.05, "brass", 0.22, 5)]
	for k in range(15):
		a, h = k * 2.4, (k % 5) / 4
		q = 0.30 * math.sin(math.pi * (0.22 + 0.56 * h))
		puffs.append(part("Puff", sphere(0.20 + 0.05 * random.random(), 12), paint("silk"), loc=(q * math.cos(a), q * math.sin(a), 1.16 + 0.42 * h)))
	thread = [(math.cos(t) * q, math.sin(t) * q, 0.98 + 0.80 * k / 60) for k in range(61) for t, q in ((k * 0.42, 0.10 + 0.44 * math.sin(math.pi * k / 60) ** 0.7),)]
	puffs.append(tube("Cloud thread", thread, 0.012, "aura", 5))
	spin(puffs).name = "SpinCloudRotor"
	bpy.data.objects["SpinCloudRotor"].location = c
	for k in range(3):
		a = math.tau * k / 3 - math.pi / 2
		o = Vector((math.cos(a), math.sin(a), 0))
		foot_ = o * 0.52 + Vector((0, 0, z)) + c * 0.3
		arm = curve(foot_, c + o * 1.02 + Vector((0, 0, 1.05)), c + o * 0.80 + Vector((0, 0, 1.84)), c + o * 0.10 + Vector((0, 0, 1.92)), 16)
		tube("Arm", arm, 0.042, "pearl", 9, 0.030)
		part("Arm shoe", lathe([(0, 0), (0.085, 0), (0.085, 0.03), (0.05, 0.09), (0, 0.09)], 14), paint("rosegold"), loc=foot_)
		curl("Cage curl", arm[11] + Vector((0, 0, 0.02)), o, (0, 0, 1), 0.07, wire=0.015)
	part("Hoop", torus(0.70, 0.024, 40, 6), paint("rosegold"), loc=c + Vector((0, 0, 1.30)))
	runes("Hoop letters", 0.70, 1.335, 18, "aura", 0.07, False, c)
	soften(part("Crown", lathe([(0, 1.80), (0.15, 1.80), (0.20, 1.86), (0.20, 1.93), (0.10, 2.02), (0, 2.03)], 22), paint("violetglaze"), loc=c), 0)
	part("Drum ring", torus(0.205, 0.015, 22, 5), paint("rosegold"), loc=c + Vector((0, 0, 1.895)))
	moon("Moon", c + Vector((0, 0, 2.14)), 0.12, "pearl", 0.05)
	for x, y, color in ((-0.46, 0.40, "silk"), (0.46, 0.40, "satin"), (0.47, -0.46, "silk")):
		soften(part("Spool", lathe([(0, z), (0.12, z), (0.12, z + 0.03), (0.05, z + 0.05), (0.05, z + 0.29), (0.12, z + 0.31), (0.12, z + 0.34), (0, z + 0.34)], 16), paint("rosegold"), loc=(x, y, 0)), 0)
		part("Spool thread", lathe(smooth([(0.05, z + 0.05), (0.105, z + 0.10), (0.105, z + 0.24), (0.05, z + 0.29)], 2), 14), paint(color), loc=(x, y, 0))
	chimney(-0.47, -0.46, z, 1.10, 0.08, "aura")


def beehive():
	"""A skep of amber glaze with windows of six sides, full of light; its bees go round it."""
	z = 0.60
	small(z, "spark", "amber")
	c = Vector((0, -0.10, 0))
	shape = []
	size = [0.50, 0.58, 0.60, 0.57, 0.48, 0.34, 0.18]
	for k, r in enumerate(size):
		h = z + 0.04 + 0.17 * k
		shape += [(r - 0.05, h), (r, h + 0.045), (r, h + 0.125)]
	shape += [(0.10, z + 0.04 + 0.17 * 7), (0, z + 0.05 + 0.17 * 7)]
	soften(part("Skep", lathe([(0, z)] + shape, 40), paint("amber"), loc=c), 0)
	for k, r in enumerate(size[1:], 1):
		q = min(r, size[k - 1]) - 0.018
		part("Skep hoop", torus(q, 0.020, 36, 5), paint("rosegold"), loc=c + Vector((0, 0, z + 0.04 + 0.17 * k)))
	for h, r, turns, big in ((z + 0.50, 0.555, 6, 0.115), (z + 0.86, 0.415, 5, 0.085)):
		for k in range(turns):
			a = math.pi / 2 + math.tau * (k + (0.5 if big < 0.1 else 0)) / turns
			way = Matrix.Translation(c + Vector((math.cos(a) * r, math.sin(a) * r, h))) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Rotation(math.pi / 2 - (0.0 if big > 0.1 else 0.35), 4, "Y")
			ob = part("Window", cyl(big * 1.28, big * 1.18, 0.075, 6), paint("rosegold"), smooth=False)
			ob.matrix_world = way
			ob = part("Window light", cyl(big, big, 0.012, 6), paint("spark"), smooth=False)
			ob.matrix_world = way @ Matrix.Translation((0, 0, 0.072))
	flower("Crown", 0, 0.05, 0.24, 6, "pearl", 0.12, 5).location = c + Vector((0, 0, z + 1.20))
	crystal(c + Vector((0, 0, z + 1.24)), 0.075, 0.26, "spark")
	ring = [part("Bee wire", torus(0.76, 0.008, 44, 4), paint("rosegold"))]
	for k in range(5):
		a = math.tau * k / 5
		o = Vector((math.cos(a), math.sin(a), 0))
		at = o * 0.76 + Vector((0, 0, 0.05 * math.sin(k * 2.2)))
		for name, r, color, grow, along in (("Bee", 0.062, "spark", (0.8, 1.35, 0.8), 0.0), ("Bee band", 0.053, "ink", (1.0, 0.36, 1.0), -0.012), ("Bee head", 0.036, "ink", (1, 1, 1), 0.085)):
			ob = dot(name, (0, 0, 0), r, color, grow)
			ob.matrix_world = Matrix.Translation(at) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((0, along, 0)) @ Matrix.Diagonal((*grow, 1))
			ring.append(ob)
		for s in (-1, 1):
			ob = dot("Bee wing", (0, 0, 0), 0.055, "silk")
			ob.matrix_world = Matrix.Translation(at + Vector((0, 0, 0.055))) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Rotation(s * 0.5, 4, "Y") @ Matrix.Translation((s * 0.055, -0.01, 0)) @ Matrix.Diagonal((1.0, 0.55, 0.12, 1))
			ring.append(ob)
	spin(ring).name = "SpinBees"
	bpy.data.objects["SpinBees"].location = c + Vector((0, 0, z + 0.74))
	for s in (-1, 1):
		glass(curve((s * 0.50, -0.02, z + 0.10), (s * 0.60, 0.20, z + 0.10), (s * 0.50, 0.42, z + 0.34), (s * 0.24, 0.42, z + 0.24), 9), 0.036, "spark")
		soften(part("Crock", lathe(smooth([(0.08, z), (0.115, z + 0.07), (0.11, z + 0.16), (0.08, z + 0.20)], 2) + [(0.10, z + 0.22), (0.03, z + 0.26), (0, z + 0.26)], 14), paint("pearl" if s < 0 else "terra"), loc=(s * 0.50, 0.50, 0)), 0)


def mushroom_ring():
	"""Glowcaps in a ring round a lamp that waters them with light."""
	z = 0.60
	small(z, "auramint", "mint")
	c = Vector((0, -0.08, 0))
	part("Soil", lathe([(0, z), (0.52, z), (0.52, z + 0.05), (0, z + 0.07)], 32), paint("bark"), loc=c)
	part("Table ring", torus(0.53, 0.026, 36, 5), paint("rosegold"), loc=c + Vector((0, 0, z + 0.045)))
	for k, (a, q, high, r, color) in enumerate(((200, 0.40, 0.66, 0.30, "mint"), (262, 0.42, 0.88, 0.33, "violetglaze"), (325, 0.42, 0.62, 0.29, "skyglaze"), (22, 0.42, 0.42, 0.22, "violetglaze"), (155, 0.44, 0.34, 0.20, "azure"))):
		a = math.radians(a)
		o = Vector((math.cos(a), math.sin(a), 0))
		foot_, head = c + o * q * 0.86 + Vector((0, 0, z + 0.04)), c + o * (q + 0.10) + Vector((0, 0, z + high))
		tube("Stalk", curve(foot_, foot_ + Vector((0, 0, high * 0.4)), head - Vector((0, 0, high * 0.3)), head, 8), 0.055, "silk", 9, 0.040)
		cap(tuple(head), r, r * 0.72, color, "auramint", 6)
	for k in range(9):
		a = k * 2.4
		q = 0.16 + 0.036 * k
		h = 0.07 + 0.02 * (k % 3)
		at = c + Vector((math.cos(a) * q, math.sin(a) * q, z + 0.05))
		part("Little stalk", cyl(0.014, 0.012, h, 6), paint("silk"), loc=at)
		dot("Little cap", at + Vector((0, 0, h)), 0.042, "auramint", (1, 1, 0.6))
	lamp = c + Vector((0, 0.02, 0))
	tube("Lamp post", [lamp + Vector((0, 0, z)), lamp + Vector((0, 0, z + 0.5)), lamp + Vector((0, 0, 1.92))], 0.040, "rosegold", 9, 0.026)
	halo("SpinLamp", lamp + Vector((0, 0, 1.66)), 0.40, 14, "auramint")
	soften(part("Lamp", lathe([(0, 1.92), (0.05, 1.93), (0.20, 1.84), (0.24, 1.78), (0.22, 1.77), (0, 1.84)], 22), paint("pearl"), loc=lamp), 0)
	part("Lamp light", torus(0.15, 0.030, 20, 6), paint("spark"), loc=lamp + Vector((0, 0, 1.785)))
	crystal(lamp + Vector((0, 0, 1.92)), 0.055, 0.20, "auramint")
	for s in (-1, 1):
		tube("Drip pipe", curve(lamp + Vector((s * 0.03, 0, 1.44)), lamp + Vector((s * 0.30, 0, 1.58)), lamp + Vector((s * 0.40, 0.16, 1.30)), lamp + Vector((s * 0.34, 0.18, 1.12)), 9), 0.018, "rosegold", 6)
		dot("Drip", lamp + Vector((s * 0.34, 0.18, 1.08)), 0.042, "aurasky", (0.8, 0.8, 1.3))
	chimney(-0.48, 0.44, z, 1.02, 0.075, "auramint")
	chimney(0.48, 0.44, z, 1.02, 0.075, "auramint")


def spinning_wheel():
	"""A great wheel with a crystal for its hub; the cloud on the distaff goes over it on to a spool that turns."""
	z = 0.60
	small(z, "aurasky", "azure", "skyglaze")
	c = Vector((0, -0.14, 1.42))
	flat = Matrix.Translation(c) @ Matrix.Rotation(-math.pi / 2, 4, "X")
	made = [part("Wheel rim", lathe([(0.56, -0.045), (0.66, -0.045), (0.68, 0), (0.66, 0.045), (0.56, 0.045), (0.54, 0), (0.56, -0.045)], 48), paint("pearl")), gear("Wheel teeth", (0, 0, -0.075), 0.60, 32, 0.03, "rosegold", 0.10, 0),
		part("Wheel ring", torus(0.55, 0.018, 44, 5), paint("rosegold")), part("Wheel ring", torus(0.24, 0.020, 28, 5), paint("rosegold")), runes("Wheel letters", 0.61, 0.048, 22, "aurasky", 0.065),
		part("Hub", lathe([(0, -0.08), (0.10, -0.08), (0.13, -0.03), (0.13, 0.03), (0.10, 0.08), (0, 0.10)], 20), paint("azure"))]
	for k in range(8):
		a = math.tau * k / 8
		spoke = part("Spoke", lathe(smooth([(0.018, 0.10), (0.036, 0.22), (0.018, 0.30), (0.030, 0.44), (0.016, 0.56)], 2), 8), paint("rosegold" if k % 2 else "pearl"))
		spoke.matrix_world = Matrix.Rotation(a, 4, "Z") @ Matrix.Rotation(math.pi / 2, 4, "Y")
		made.append(spoke)
	for ob in made:
		bpy.context.view_layer.update()
		ob.matrix_world = flat @ ob.matrix_world
	dot("Hub light", c + Vector((0, 0.10, 0)), 0.075, "aurasky", (1, 0.7, 1))
	for y in (-0.16, 0.16):
		for s in (-1, 1):
			tube("Fork", curve(c + Vector((s * 0.02, y, 0)), c + Vector((s * 0.10, y, -0.30)), c + Vector((s * 0.46, y * 1.3, -0.40)), c + Vector((s * 0.42, y * 1.5, z - c.z)), 12), 0.034, "pearl", 8, 0.040)
		dot("Fork pin", c + Vector((0, y * 1.1, 0)), 0.055, "rosegold", (1, 0.6, 1))
	spool = [part("Spool base", lathe([(0, 0), (0.15, 0), (0.15, 0.035), (0.05, 0.06), (0.05, 0.40), (0.13, 0.43), (0.13, 0.46), (0, 0.46)], 20), paint("rosegold")), part("Spool thread", lathe(smooth([(0.05, 0.06), (0.125, 0.12), (0.135, 0.26), (0.11, 0.36), (0.05, 0.40)], 3), 20), paint("silk")), gear("Spool gear", (0, 0, 0.005), 0.20, 12, 0.03, "brass", 0.30, 4)]
	for k in range(5):
		spool.append(part("Spool wrap", torus(0.128 - 0.006 * abs(k - 2), 0.010, 18, 4), paint("aurasky"), loc=(0, 0, 0.13 + 0.055 * k)))
	spin(spool).location = (0.45, 0.42, z + 0.02)
	at = Vector((-0.47, 0.42, 0))
	soften(part("Distaff foot", lathe([(0, z), (0.13, z), (0.13, z + 0.04), (0.04, z + 0.09), (0, z + 0.09)], 16), paint("rosegold"), loc=at), 0)
	tube("Distaff", [at + Vector((0, 0, z)), at + Vector((0, 0, 1.0)), at + Vector((0, 0, 1.52))], 0.026, "pearl", 8)
	random.seed(3)
	for k in range(8):
		a, h = k * 2.4, k / 7
		q = 0.085 * math.sin(math.pi * (0.2 + 0.6 * h))
		part("Puff", sphere(0.105 + 0.02 * random.random(), 10), paint("silk"), loc=at + Vector((q * math.cos(a), q * math.sin(a), 1.10 + 0.28 * h)))
	part("Distaff ribbon", torus(0.155, 0.020, 20, 5), paint("satin"), loc=at + Vector((0, 0, 1.23)))
	crystal(at + Vector((0, 0, 1.52)), 0.045, 0.15, "aurasky")
	tube("Yarn", curve(at + Vector((0.08, 0, 1.36)), (-0.42, 0.10, 1.95), (-0.25, -0.06, 2.14), (0, -0.14, 2.11), 10) + curve((0, -0.14, 2.11), (0.40, -0.10, 2.10), (0.56, 0.20, 1.60), (0.45, 0.42, z + 0.44), 12)[1:], 0.011, "aurasky", 5)
	moon("Moon", c + Vector((0, 0, 0.80)), 0.105, "rosegold", 0.045)
	chimney(0.49, -0.48, z, 1.08, 0.08, "aurasky")
	chimney(-0.49, -0.48, z, 1.08, 0.08, "aura")


def rail(a, b, x=0.52, seg=10):
	"""Two rails with a wire on them along a straight way from a to b, and the trough between."""
	a, b = Vector((*a, 0)), Vector((*b, 0))
	way = (b - a).normalized()
	side = Vector((way.y, -way.x, 0))
	n = max(1, round(seg * (b - a).length / 2))
	for s in (-1, 1):
		outline = ((-0.045, 0.30), (0.03, 0.285), (0.05, 0.34), (0.045, 0.425), (0.0, 0.445), (-0.045, 0.425))
		rings("Rail", [[a.lerp(b, i / n) + side * s * (x + u) + Vector((0, 0, z)) for u, z in outline] for i in range(n + 1)], "pearl", 0)
		tube("Rail wire", [a.lerp(b, i / n) + side * s * x + Vector((0, 0, 0.447)) for i in range(n + 1)], 0.016, "rosegold", 5)
	rings("Trough", [[a.lerp(b, i / n) + side * u + Vector((0, 0, z)) for u, z in ((-x, 0.29), (x, 0.29), (x, 0.355), (-x, 0.355))] for i in range(n + 1)], "night", 0)


def stand(x, y, high=0.50, gem_="TierGem", color="aurasky"):
	part("Stand", lathe([(0, 0), (0.095, 0), (0.095, 0.03), (0.05, 0.08), (0.036, 0.26), (0.055, high - 0.06), (0, high - 0.05)], 10), paint("pearl"), loc=(x, y, 0))
	part("Stand ring", torus(0.054, 0.013, 10, 5), paint("rosegold"), loc=(x, y, high - 0.055))
	ob = crystal((x, y, high - 0.055), 0.036, 0.13, color)
	ob.name = gem_


def ribbon():
	rail((0, -1), (0, 1))
	for x in (-0.62, 0.62):
		stand(x, 0)
	for y in (-0.55, 0.0, 0.55):
		craft.slab("Tie", (0, y, 0.285), (1.24 if y == 0 else 1.10, 0.10, 0.045), paint("rosegold"), 0)


def ribbon_arc():
	"""Where a ribbon leaves for the sky: the same, through a gate of two horns."""
	ribbon()
	for s in (-1, 1):
		tube("Horn", curve((s * 0.74, 0, 0.0), (s * 0.95, 0, 0.6), (s * 0.95, 0, 1.25), (s * 0.40, 0, 1.52), 14), 0.050, "pearl", 10, 0.022)
		curl("Horn curl", (s * 0.40, 0, 1.52), (-s, 0, 0), (0, 0, -1), 0.075, wire=0.018)
		part("Horn shoe", lathe([(0, 0), (0.12, 0), (0.12, 0.04), (0.07, 0.12), (0, 0.12)], 14), paint("rosegold"), loc=(s * 0.74, 0, 0))
	halo("SpinGate", (0, 0, 1.52), 0.17, 9, "aurasky")
	crystal((0, 0, 1.42), 0.06, 0.24, "aura").name = "TierGem"


def junction(hub):
	"""A square with a way on every side; what's over the middle says what it does."""
	for a in range(4):
		o = Vector((round(math.cos(math.pi / 2 * a)), round(math.sin(math.pi / 2 * a))))
		rail(tuple(o * 0.475), tuple(o * 1.0), seg=2)
	craft.slab("Trough", (0, 0, 0.3225), (1.0, 1.0, 0.065), paint("night"), 0)
	for x in (-1, 1):
		for y in (-1, 1):
			part("Corner", lathe([(0, 0), (0.15, 0), (0.15, 0.04), (0.10, 0.10), (0.085, 0.40), (0.12, 0.46), (0.12, 0.50), (0, 0.52)], 14), paint("pearl"), loc=(x * 0.66, y * 0.66, 0))
			part("Corner ring", torus(0.118, 0.015, 14, 5), paint("rosegold"), loc=(x * 0.66, y * 0.66, 0.49))
	part("Middle ring", torus(0.33, 0.020, 28, 5), paint("rosegold"), loc=(0, 0, 0.392))
	hub()


def ribbon_splitter():
	def hub():
		for k in range(4):      # two arches that cross
			a = math.pi / 4 + math.pi / 2 * k
			o = Vector((math.cos(a), math.sin(a), 0))
			tube("Arch", curve(o * 0.93 + Vector((0, 0, 0.48)), o * 0.95 + Vector((0, 0, 0.95)), o * 0.55 + Vector((0, 0, 1.18)), o * 0.10 + Vector((0, 0, 1.18)), 12), 0.034, "pearl", 8, 0.024)
		part("Arch crown", lathe([(0, 1.12), (0.15, 1.13), (0.17, 1.17), (0.12, 1.23), (0, 1.25)], 20), paint("lilac"))
		crystal((0, 0, 1.24), 0.055, 0.17, "aurasky")
		spin([gear("Share wheel", (0, 0, 1.02), 0.27, 12, 0.05, "rosegold", 0.24, 3), halo("Share letters", (0, 0, 0.99), 0.17, 9, "aurasky")])
	junction(hub)


def ribbon_merger():
	def hub():
		for s in (-1, 1):
			tube("Yoke", curve((s * 0.66, -0.66, 0.48), (s * 0.70, -0.60, 1.0), (s * 0.42, 0.0, 1.15), (s * 0.66, 0.66, 0.48), 16), 0.034, "pearl", 8)
		tube("Yoke bar", curve((-0.56, -0.12, 0.93), (-0.3, -0.05, 1.10), (0.3, -0.05, 1.10), (0.56, -0.12, 0.93), 12), 0.028, "rosegold", 8)
		moon("Moon", (0, -0.06, 1.20), 0.13, "pearl", 0.06)
		halo("SpinLetters", (0, -0.06, 0.88), 0.20, 9, "spark")
		crystal((0, -0.06, 0.78), 0.05, 0.20, "spark")
	junction(hub)


def ribbon_sorter():
	def hub():
		for s in (-1, 1):
			for y in (-1, 1):
				tube("Brow", curve((s * 0.66, y * 0.66, 0.48), (s * 0.70, y * 0.62, 0.98), (s * 0.50, y * 0.16, 1.10), (s * 0.36, 0, 1.08), 12), 0.032, "pearl", 8, 0.024)
		rings("Eye rim", [[(q * math.cos(a), y, 1.10 + q * 0.62 * math.sin(a)) for a in (math.tau * k / 24 for k in range(24))] for q, y in ((0.40, -0.05), (0.42, 0.0), (0.40, 0.05), (0.31, 0.05), (0.31, -0.05), (0.40, -0.05))], "rosegold", 0, (False, False))
		spin([dot("Eye", (0, 0, 1.10), 0.15, "violetglaze"), crystal((0, 0, 1.0), 0.05, 0.20, "aurasky"), halo("Eye letters", (0, 0, 1.10), 0.215, 9, "aura")])
	junction(hub)


def ribbon_lift():
	"""A cage of pearl three metres high, with hoops of letters that hold up the light in it."""
	foot(0.94)
	for x in (-1, 1):
		for y in (-1, 1):
			tube("Mast", curve((x * 0.66, y * 0.66, 0.10), (x * 0.56, y * 0.56, 1.0), (x * 0.56, y * 0.56, 2.0), (x * 0.66, y * 0.66, 3.0), 12), 0.050, "pearl", 10)
			part("Mast cup", torus(0.066, 0.016, 14, 5), paint("rosegold"), loc=(x * 0.66, y * 0.66, 2.96))
	for z, r in ((0.95, 0.80), (2.05, 0.80)):
		part("Cage hoop", torus(r, 0.022, 36, 6), paint("rosegold"), loc=(0, 0, z))
	part("Top plate", lathe([(0.46, 2.94), (0.92, 2.94), (0.92, 3.0), (0.46, 3.0), (0.46, 2.94)], 36), paint("mist"))
	for r in (0.46, 0.92):
		part("Plate ring", torus(r, 0.020, 36, 6), paint("rosegold"), loc=(0, 0, 3.0))
	spin([halo("Lift letters", (0, 0, z), 0.46, 14, c) for z, c in ((0.55, "aurasky"), (1.50, "aura"), (2.45, "aurasky"))])


MACHINES = {f.__name__: f for f in (cauldron, crystal_chipper, gatherer, gatherer_mk2, gatherer_mk3, dew_collector, cloud_spinner, beehive, mushroom_ring, spinning_wheel, chest, big_trunk, rain_barrel, cistern, broom_post, giving_bowl, wishing_well, carriage_stop, raft_dock, moonrail_post, moonrail_station, ribbon, ribbon_arc, ribbon_splitter, ribbon_merger, ribbon_sorter, ribbon_lift)}
# The middle of the square a large one lets things out of: that's the square it's named after.
# What is only seen from near: the game draws it in one piece, gives it no shadow and leaves it out from afar.
FINE = {"Bed bead", "Bow", "Bow knot", "Bow tail", "Cap ring", "Coil", "Coil bead", "Coil ring", "Crystal claw", "Drum ring", "Flask", "Gauge", "Globe band", "Hull wire", "Lily collar", "Lily stem", "Lily throat",
	"Altar letters", "Altar ring", "Moon stud", "Moon tip", "Panel", "Pilaster", "Pipe collar", "Pipe ring", "Port", "Port light", "Pylon letters", "Pylon ring", "Rivet", "Slide chevron", "Slide collar", "Slide rim",
	"Slide stem", "Step letters", "Step ring", "Still coil", "Stopper", "Table letters", "Table ring", "Pot letters", "Pot hoop", "Rack knob", "Rack bar", "Log end", "Spool end", "Bolt end", "Strap", "Arm curl", "Frame curl", "Door curl", "Fire bar", "Mirror ripple", "Mirror wire", "Mirror pin", "Grate light", "Tower rib", "Hammer rod", "Mould light", "Jar lid", "Sieve wire", "Orb pipe", "Garland", "Chart", "Whisk wire", "Crown lace", "Tank foot", "Tank pipe", "Dish", "Thread", "Woven moon", "Harp curl", "Crest curl", "Dye swirl", "Trace", "Trace end", "Vent",
	"Cap stud", "Rib", "Stem vine", "Dew ring", "Hoop letters", "Window", "Little stalk", "Drip pipe", "Drip", "Distaff ribbon", "Yarn", "Fork pin", "Circuit", "Circuit end", "Foot stud", "Letter wire", "Mast hoop", "Vine curl", "Leg shoe", "Panel moon", "Post ring", "Lid ring", "Lock letters", "Stave", "Window mark", "Tap wheel", "Bubble in it", "Horn ring", "Horn vine", "Coin", "Broom band", "Lamp thread", "Pole light", "Awning light", "Bench rail", "Board line", "Dock letters", "Dock ring", "Sign vine", "Platform light", "Panel moon", "Roof light", "Sign stalk"}
SMALL = {"cauldron", "crystal_chipper", "gatherer", "gatherer_mk2", "gatherer_mk3", "dew_collector", "cloud_spinner", "beehive", "mushroom_ring", "spinning_wheel", "chest", "big_trunk", "rain_barrel", "cistern", "broom_post", "giving_bowl", "wishing_well", "carriage_stop", "raft_dock", "moonrail_post", "moonrail_station"}
MACHINES.update({"alchemy_table_large": alchemy_table, "enchanting_altar_large": enchanting_altar, **{f.__name__: f for f in (kiln_large, loom_large, dye_vat_large, carpenter_bench_large, grand_alembic_large, transmutation_mirror_large, ember_hearth_large, jarring_table_large, whisking_basin_large, comet_carousel_large, aether_sieve_large)}})
FRONT = {name: (0 if name.split("_")[0] in ("ember", "jarring", "whisking", "comet") else -1, 1) for name in MACHINES if name.endswith("_large")}


def export(name, out):
	reset()
	random.seed(name)
	MACHINES[name]()
	bpy.context.view_layer.update()
	for ob in [o for o in bpy.context.scene.objects if o.parent is None and name in FRONT]:
		ob.matrix_world = Matrix.Translation((-FRONT[name][0], -FRONT[name][1], 0)) @ ob.matrix_world
	bpy.context.view_layer.update()
	objects = [ob for ob in bpy.context.scene.objects if ob.type == "MESH"]
	for ob in objects:
		bpy.context.view_layer.objects.active = ob
		for mod in list(ob.modifiers):
			bpy.ops.object.select_all(action="DESELECT")
			ob.select_set(True)
			bpy.ops.object.modifier_apply(modifier=mod.name)
	if name in FRONT or name in SMALL:
		fine = [ob for ob in objects if ob.name.split(".")[0] in FINE]
		join(fine, "Fine")
		objects = [ob for ob in bpy.context.scene.objects if ob.type == "MESH"]
	craft.finish(objects)
	craft.write(out / f"{name}.glb")
	low = [min((ob.matrix_world @ Vector(c))[i] for ob in objects for c in ob.bound_box) for i in range(3)]
	high = [max((ob.matrix_world @ Vector(c))[i] for ob in objects for c in ob.bound_box) for i in range(3)]
	print("MADE", name, sum(len(p.vertices) - 2 for o in objects for p in o.data.polygons), "triangles", [round(v, 2) for v in low + high])
	by = {}
	for o in objects:
		kind = o.name.split(".")[0]
		by[kind] = by.get(kind, 0) + sum(len(p.vertices) - 2 for p in o.data.polygons)
	print("HEAVY", *("%s %d," % (k, by[k]) for k in sorted(by, key=by.get, reverse=True)[:24]))


if __name__ == "__main__":
	args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
	folder = Path(args[0]) if args else ROOT / "assets" / "machines"
	folder.mkdir(parents=True, exist_ok=True)
	for one in args[1:] or MACHINES:
		export(one, folder)
