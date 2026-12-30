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
}
GLOWS = {"aura": 0.6, "auraroses": 0.6, "aurasky": 0.6, "spark": 0.5, "ember": 0.8, "glass": 0.35}
craft.KINDS.update({"pearl": craft.GLAZE, "blush": craft.GLAZE, "lilac": craft.GLAZE, "plum": craft.GLAZE, "rosegold": craft.METAL, "satin": craft.CLOTH, "silk": craft.CLOTH,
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
		glass(curve((s * 0.80, -0.12, top - 0.05), (s * 0.99, -0.12, 0.55), (s * 0.96, -0.12, 1.10), (s * 0.60, -0.08, 0.99), 14), 0.036)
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
	top = foot(0.82)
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
	rings("Fire", [[p + Vector((0, -0.01, 0)) for p in small], small], "ink")
	for color, big, y in (("ember", 1.0, 0.668), ("spark", 0.55, 0.676)):      # tongues of flame, their foot behind the slide
		for x, w, h in ((-0.10, 0.060, 0.22), (0.0, 0.075, 0.36), (0.105, 0.055, 0.25)):
			line = [(-w, 0), (-w * 0.95, h * 0.3), (-w * 0.45, h * 0.62), (w * 0.12, h), (w * 0.40, h * 0.62), (w * 0.95, h * 0.32), (w, 0)]
			rings("Flame", [[(x + a * big, y + d, 0.52 + b * big) for a, b in line] for d in (-0.005, 0.0)], color)
	dot("Door jewel", (0, 0.675, 0.935), 0.045, "aurasky")
	for s in (-1, 1):
		curl("Door curl", (s * 0.07, 0.665, 0.945), (s, 0, 0), (0, 0, 1), 0.055, wire=0.014)
		glass(curve((s * 0.56, 0.16, top + 0.02), (s * 0.94, 0.16, 0.62), (s * 0.82, 0.10, 1.35), (s * 0.24, 0.02, 1.50), 16), 0.034, "ember")
	gauge((0.335, 0.52, 0.93), 0.075, -0.55, needle=0.85)
	soften(part("Collar", lathe([(0.19, 1.44), (0.25, 1.47), (0.25, 1.52), (0.17, 1.55), (0, 1.55)], 28), paint("rosegold")), 0.004, 1)
	spin([gear("Crown gear", (0, 0, 1.58), 0.36, 16, 0.055, "rosegold", 0.20, 6), halo("Crown letters", (0, 0, 1.86), 0.26, 12, "aurasky")])
	tube("Flue", [(0, 0, 1.55), (0, 0, 1.72), (0, 0, 1.90), (0, 0, 2.04)], 0.085, "glass", 16)
	for z in (1.66, 1.86, 2.04):
		part("Flue ring", torus(0.092, 0.016, 24, 6), paint("rosegold"), loc=(0, 0, z))
	soften(part("Flue mouth", lathe([(0.092, 2.03), (0.10, 2.10), (0.165, 2.20), (0.15, 2.205), (0.08, 2.12), (0.075, 2.05)], 28), paint("lilac")), 0)
	part("Flue rim", torus(0.158, 0.014, 28, 6), paint("rosegold"), loc=(0, 0, 2.20))
	for s in (-1, 1):
		tube("Flue vine", curve((s * 0.158, 0, 2.20), (s * 0.24, 0, 2.28), (s * 0.19, 0, 2.40), (s * 0.075, 0, 2.40)), 0.013, "rosegold", 6)
	moon("Moon", (0, 0, 2.47), 0.105, "rosegold", 0.05)
	lily("Lily", "skyglaze", body=-0.60)
	tongue(0.66)


def loom():
	"""Two harps with threads of light between them, wound on a drum with teeth, and the cloth coming down in a roll."""
	top = foot(0.86)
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
	lily("Lily", "skyglaze")
	tongue(0.60)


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
	tongue(0.62)


def chest():
	"""A coffer whose lid is flat, with four posts for the next one to stand on: they hold one another."""
	w, d, h = 0.74, 0.60, 1.14
	for z, grow in ((0.0, 1.0), (h - 0.09, 1.0)):
		craft.slab("Coffer frame", (0, 0, z + 0.045), (w * 2 + 0.06, d * 2 + 0.06, 0.09), paint("pearl"), 0.018)
	craft.slab("Coffer", (0, 0, h / 2), (w * 2 - 0.08, d * 2 - 0.08, h - 0.16), paint("lilac"), 0.02)
	for x in (-1, 1):
		for y in (-1, 1):
			tube("Post", [(x * w, y * d, 0.02), (x * w, y * d, h * 0.5), (x * w, y * d, h - 0.02)], 0.056, "pearl", 12)
			for z in (0.10, h - 0.10):
				part("Post ring", torus(0.060, 0.016, 18, 6), paint("rosegold"), loc=(x * w, y * d, z))
			part("Post cup", lathe([(0, h - 0.02), (0.085, h - 0.02), (0.085, h + 0.03), (0.055, h + 0.03), (0.045, h), (0, h)], 18), paint("rosegold"), loc=(x * w, y * d, 0))
	for s, y in ((1, d), (-1, -d)):
		yaw = 0 if s > 0 else math.pi
		plate((0, s * (d - 0.035), h / 2), (w * 1.62, h - 0.30), yaw, "mist")
		for x in (-0.50, 0.50):
			moon("Panel moon", (x, s * (d - 0.018), h / 2 + 0.02), 0.12, "rosegold", 0.03, 90 if x < 0 else -90)
	for x in (-1, 1):
		plate((x * (w - 0.035), 0, h / 2), (d * 1.55, h - 0.30), -x * math.pi / 2, "mist")
		glass([(x * (w + 0.015), -0.26, 0.16), (x * (w + 0.015), -0.26, 0.45), (x * (w + 0.015), -0.26, 0.70), (x * (w + 0.015), -0.26, h - 0.16)], 0.034)
		glass([(x * (w + 0.015), 0.26, 0.16), (x * (w + 0.015), 0.26, 0.45), (x * (w + 0.015), 0.26, 0.70), (x * (w + 0.015), 0.26, h - 0.16)], 0.034)
	# the lock: a round door with a crystal, and letters about it
	part("Lock plate", lathe([(0, 0), (0.25, 0), (0.25, 0.03), (0.20, 0.05), (0, 0.05)], 32), paint("night"), loc=(0, d - 0.03, h / 2), rot=(-90, 0, 0))
	part("Lock ring", torus(0.245, 0.024, 36, 8), paint("rosegold"), loc=(0, d + 0.005, h / 2), rot=(90, 0, 0))
	around = runes("Lock letters", 0.175, 0.0, 12, "aurasky", 0.055)
	around.matrix_world = Matrix.Translation((0, d + 0.026, h / 2)) @ Matrix.Rotation(-math.pi / 2, 4, "X")
	gem_ = crystal((0, 0, 0), 0.075, 0.19, "aura")
	gem_.matrix_world = Matrix.Translation((0, d + 0.02, h / 2 - 0.095))
	for k in range(3):      # what's full of it shows on the lid
		part("Lid ring", torus(0.18 + 0.12 * k, 0.010, 32, 6), paint("aurasky" if k == 1 else "rosegold"), loc=(0, 0, h + 0.002))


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


# ---- Ribbons: beds of light (which the game lays in them, see mana_stream.gd) between rails ----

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


MACHINES = {f.__name__: f for f in (cauldron, kiln, loom, crystal_chipper, chest, alchemy_table, enchanting_altar, ribbon, ribbon_arc, ribbon_splitter, ribbon_merger, ribbon_sorter, ribbon_lift)}
# The middle of the square a large one lets things out of: that's the square it's named after.
# What is only seen from near: the game draws it in one piece, gives it no shadow and leaves it out from afar.
FINE = {"Bed bead", "Bow", "Bow knot", "Bow tail", "Cap ring", "Coil", "Coil bead", "Coil ring", "Crystal claw", "Drum ring", "Flask", "Gauge", "Globe band", "Hull wire", "Lily collar", "Lily stem", "Lily throat",
	"Altar letters", "Altar ring", "Moon stud", "Moon tip", "Panel", "Pilaster", "Pipe collar", "Pipe ring", "Port", "Port light", "Pylon letters", "Pylon ring", "Rivet", "Slide chevron", "Slide collar", "Slide rim",
	"Slide stem", "Step letters", "Step ring", "Still coil", "Stopper", "Table letters", "Table ring", "Trace", "Trace end", "Vent"}
FRONT = {"alchemy_table": (-1, 1), "enchanting_altar": (-1, 1)}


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
	if name in FRONT:
		fine = [ob for ob in objects if ob.name.split(".")[0] in FINE]
		join(fine, "Fine")
		objects = [ob for ob in bpy.context.scene.objects if ob.type == "MESH"]
	craft.finish(objects)
	craft.write(out / f"{name}{'_large' if name in FRONT else ''}.glb")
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
