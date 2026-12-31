# The three that make food of what the fields and pens give: a mill, a churn and a bread oven. Two squares by two,
# built on what all the large ones stand on (magitech.py).
# Run: blender -b --python tools/blender/farm_machines.py -- <out folder> [<folder for the .blend files>]
import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import craft
import magitech as mt
from magitech import (body, chimney, crystal, curl, curve, desk, dot, fill, gauge, gear, glass, halo, hopper, lathe, moon, paint, part, petal,
	plate, rings, runes, smooth, soften, spin, torus, tube)

mt.COLORS.update({"flour": "f4ecdd", "grain": "ddb35a", "crust": "c98a45", "crumb": "e8c07c", "butter": "f3d27a", "cheese": "e9b850", "rind": "c67f3c", "sack": "cdb894", "milk": "f6f1e8", "mill": "a9a4b4", "brick": "b56a4e", "clayey": "d39a72", "soot": "2c2230"})
craft.KINDS.update({"flour": craft.MATTE, "grain": craft.MATTE, "crust": craft.MATTE, "crumb": craft.MATTE, "butter": craft.MATTE, "cheese": craft.MATTE, "rind": craft.MATTE, "sack": craft.CLOTH, "milk": craft.GLAZE, "mill": craft.STONE, "brick": craft.STONE, "clayey": craft.STONE, "soot": craft.STONE})


def stone(name, r, high, at, turn=(0, 0, 0), color="mill"):
	"""A millstone: grooves in its face, a brass eye and a band."""
	made = [soften(part(name, lathe([(0, 0), (r * 0.98, 0), (r, 0.02), (r, high - 0.02), (r * 0.98, high), (0, high)], 40), paint(color)), 0)]
	made.append(part("Stone band", torus(r + 0.004, 0.022, 40, 6), paint("rosegold"), loc=(0, 0, high / 2)))
	for k in range(10):
		a = math.tau * k / 10
		for z in (high + 0.001, -0.001):
			made.append(craft.slab("Groove", (r * 0.60 * math.cos(a), r * 0.60 * math.sin(a), z), (r * 0.58, 0.022, 0.008), paint("plum"), 0, (0, 0, a + 0.35)))
	for z in (high, 0):
		made.append(part("Stone eye", lathe([(0, -0.03), (0.13, -0.03), (0.13, 0.03), (0.07, 0.045), (0, 0.045)], 18), paint("rosegold"), loc=(0, 0, z)))
	bpy.context.view_layer.update()
	place = Matrix.Translation(at) @ Matrix.Rotation(turn[2], 4, "Z") @ Matrix.Rotation(turn[1], 4, "Y") @ Matrix.Rotation(turn[0], 4, "X")
	for ob in made:
		ob.matrix_world = place @ ob.matrix_world
	return made


def sack(x, y, z, big=1.0, turn=0.0, full="flour"):
	soften(part("Sack", lathe(smooth([(0, 0), (0.20, 0.0), (0.245, 0.10), (0.235, 0.26), (0.17, 0.38), (0.175, 0.43)], 3) + [(0.150, 0.425), (0.13, 0.38), (0, 0.39)], 14), paint("sack"), loc=(x, y, z), rot=(0, 0, turn), scale=(big, big * 0.86, big)), 0)
	dot("In the sack", (x, y, z + 0.385 * big), 0.135 * big, full, (1, 0.86, 0.52))
	part("Sack cord", torus(0.178 * big, 0.012, 14, 5), paint("azure"), loc=(x, y, z + 0.385 * big), scale=(1, 0.86, 1))


def moon_mill_large():
	"""Two upright stones run round on a third, driven from above by a wheel of sails that turns in no wind."""
	z = 0.62
	body(z, "spark", "honey")
	c = (0.16, -0.02)
	soften(part("Base", lathe([(0, z), (1.12, z), (1.12, z + 0.10), (1.02, z + 0.16), (0.98, z + 0.34), (1.08, z + 0.40), (1.08, z + 0.52), (0.98, z + 0.54), (0.97, z + 0.42), (0, z + 0.42)], 44), paint("lilac"), loc=(*c, 0)), 0)
	for h, r in ((0.10, 1.12), (0.45, 1.085)):
		part("Table ring", torus(r, 0.022, 44, 5), paint("rosegold"), loc=(*c, z + h))
	runes("Table letters", 1.005, z + 0.25, 26, "spark", 0.12, True, c)
	part("Bed stone", lathe([(0, z + 0.42), (0.955, z + 0.42), (0.955, z + 0.475), (0, z + 0.49)], 40), paint("mill"), loc=(*c, 0))
	part("Meal", torus(0.80, 0.105, 40, 8), paint("flour"), loc=(*c, z + 0.475), scale=(1, 1, 0.42))
	part("Grain", torus(0.50, 0.090, 32, 8), paint("grain"), loc=(*c, z + 0.480), scale=(1, 1, 0.40))
	r, mid = 0.47, z + 0.49 + 0.47
	run = []
	for s in (-1, 1):
		run += stone("Runner", r, 0.22, (s * 0.50, 0, mid), (0, s * math.pi / 2, 0))
	run.append(tube("Axle", [(-0.86, 0, mid), (0.86, 0, mid)], 0.055, "brass", 10))
	for s in (-1, 1):
		run.append(dot("Axle knob", (s * 0.88, 0, mid), 0.085, "rosegold"))
		run.append(tube("Scraper", curve((s * 0.1, 0.1, mid + 0.1), (s * 0.30, 0.55, mid), (s * 0.55, 0.62, z + 0.75), (s * 0.70, 0.52, z + 0.50), 10), 0.022, "rosegold", 6))
	run.append(soften(part("Yoke", lathe([(0, mid - 0.18), (0.13, mid - 0.18), (0.17, mid), (0.13, mid + 0.18), (0.09, mid + 0.30), (0, mid + 0.30)], 20), paint("pearl")), 0))
	spin(run).location = (*c, 0)
	# four arms hold the bearing over it
	top = 2.34
	for k in range(4):
		a = math.radians(45 + 90 * k)
		o = Vector((math.cos(a), math.sin(a), 0))
		b = Vector((*c, 0))
		tube("Arm", curve(b + o * 1.10 + Vector((0, 0, z + 0.10)), b + o * 1.34 + Vector((0, 0, 1.45)), b + o * 0.95 + Vector((0, 0, top - 0.05)), b + o * 0.16 + Vector((0, 0, top)), 16), 0.058, "pearl", 8, 0.042)
		part("Arm shoe", lathe([(0, 0), (0.13, 0), (0.13, 0.05), (0.075, 0.13), (0, 0.13)], 14), paint("rosegold"), loc=(b.x + o.x * 1.10, b.y + o.y * 1.10, z + 0.09))
		dot("Arm bead", b + o * 1.165 + Vector((0, 0, 1.50)), 0.050, "aurasky")
	soften(part("Bearing", lathe([(0, top - 0.10), (0.20, top - 0.10), (0.25, top), (0.20, top + 0.10), (0, top + 0.12)], 24), paint("rosegold"), loc=(*c, 0)), 0)
	tube("Drive", [(*c, mid + 0.25), (*c, top + 0.32)], 0.060, "brass", 12)
	# the sails lie flat, and turn
	sails = [gear("Sail gear", (0, 0, 0), 0.30, 18, 0.06, "rosegold", 0.5, 0)]
	for k in range(6):
		a = math.tau * k / 6
		grid = lambda u, v: ((0.24 + 0.98 * u) * math.cos(a) - v * math.sin(a), (0.24 + 0.98 * u) * math.sin(a) + v * math.cos(a))
		sails.append(tube("Sail spar", [(*grid(0, 0), 0.03), (*grid(1.0, 0), 0.09)], 0.026, "bark", 7, 0.014))
		loops = []
		for t in (0.10, 0.24, 0.42, 0.62, 0.82, 0.97):
			w = 0.27 * math.sin(math.pi * (0.20 + 0.72 * t)) ** 0.8
			lift = 0.055 + 0.06 * t
			loops.append([(*grid(t, w * q), lift + 0.10 * (q - 0.2) + d) for q, d in ((-0.15, 0), (0.45, -0.035), (1, 0), (1, 0.012), (0.45, -0.023), (-0.15, 0.012))])
		sails.append(rings("Sail", loops, "silk" if k % 2 else "skyglaze"))
		sails.append(dot("Sail light", (*grid(1.0, 0), 0.095), 0.036, "spark"))
	sails.append(halo("Sail letters", (0, 0, 0.16), 0.50, 16, "spark"))
	spin(sails).location = (*c, top + 0.34)
	moon("Moon", (*c, top + 0.68), 0.17, "rosegold", 0.06)
	tube("Moon stem", [(*c, top + 0.32), (*c, top + 0.52)], 0.03, "rosegold", 8)
	# grain comes in, flour goes out
	hopper(-1.08, -1.06, z, "spark", "honey", 0.98)
	dot("Hopper grain", (-1.08, -1.06, z + 0.98), 0.27, "grain", (1, 1, 0.45))
	glass(curve((-1.08, -0.90, z + 0.50), (-1.05, -0.55, z + 0.95), (-0.80, -0.35, z + 0.95), (c[0] - 0.52, -0.22, z + 0.62), 12), 0.055, "spark")
	tube("Chute", curve((c[0] - 0.55, 0.72, z + 0.42), (-0.62, 1.00, z + 0.46), (-0.92, 0.95, z + 0.62), (-1.0, 1.10, z + 0.52), 10), 0.085, "rosegold", 9)
	sack(1.30, 1.18, z, 1.10, 0.4)
	sack(0.82, 1.36, z, 0.92, 1.4)
	sack(1.58, 0.72, z, 0.84, 2.2, "grain")
	fill(z, "spark", ("box", 1.52, -0.62, -90), ("tank", 0.55, -1.40, 180), ("gem", -1.56, -0.05, 0), ("grate", 0.12, 1.42, 0))


def moon_churn_large():
	"""A tall churn of staves; a wheel lifts its staff and lets it fall. Cheeses ripen under a press beside it."""
	z = 0.62
	body(z, "aurasky", "azure")
	c = (0.05, -0.05)
	soften(part("Hearth", lathe([(0, z), (0.80, z), (0.80, z + 0.07), (0.70, z + 0.12), (0, z + 0.12)], 36), paint("pearl"), loc=(*c, 0)), 0)
	part("Table ring", torus(0.80, 0.020, 36, 4), paint("rosegold"), loc=(*c, z + 0.05))
	runes("Table letters", 0.74, z + 0.105, 20, "aurasky", 0.08, False, c)
	b = z + 0.12
	line = lambda t: 0.56 - 0.16 * t + 0.035 * math.sin(math.pi * t)
	n, high = 18, 1.18
	for k in range(n):       # staves
		a0, a1 = math.tau * (k + 0.025) / n, math.tau * (k + 0.975) / n
		loops = []
		for i in range(7):
			t = i / 6
			q = line(t)
			loops.append([(c[0] + rr * math.cos(a), c[1] + rr * math.sin(a), b + high * t) for rr, a in ((q, a0), (q + 0.010, (a0 + a1) / 2), (q, a1), (q - 0.05, a1), (q - 0.05, a0))])
		rings("Stave", loops, "honey" if k % 3 else "bark", 0.004)
	part("Churn heart", lathe([(0, b), (0.50, b), (0.36, b + high - 0.05), (0, b + high - 0.05)], 24), paint("bark"), loc=(*c, 0))
	for t in (0.06, 0.34, 0.66, 0.94):
		q = line(t) + 0.012
		soften(part("Hoop", lathe([(q - 0.02, b + high * t - 0.035), (q + 0.018, b + high * t - 0.035), (q + 0.010, b + high * t + 0.035), (q - 0.02, b + high * t + 0.035)], 40), paint("rosegold"), loc=(*c, 0)), 0)
	for k in range(5):       # how full it is, seen from the front
		t = 0.20 + 0.15 * k
		dot("Port light", (c[0], c[1] + line(t) + 0.012, b + high * t), 0.048, "aurasky" if k < 3 else "milk", (1, 0.5, 1))
	lid = b + high
	soften(part("Lid", lathe([(0, lid - 0.02), (0.44, lid - 0.02), (0.46, lid + 0.03), (0.40, lid + 0.08), (0.14, lid + 0.13), (0.11, lid + 0.22), (0, lid + 0.22)], 32), paint("azure"), loc=(*c, 0)), 0)
	part("Lid ring", torus(0.455, 0.018, 32, 5), paint("rosegold"), loc=(*c, lid + 0.02))
	tube("Staff", [(*c, lid + 0.10), (*c, 2.86)], 0.036, "silver", 10)
	dot("Staff knob", (*c, 2.90), 0.085, "rosegold")
	# the frame, and the wheel that works the staff
	for s in (-1, 1):
		tube("Arm", curve((c[0] + s * 0.86, c[1] - 0.10, z), (c[0] + s * 0.96, c[1] - 0.10, 1.75), (c[0] + s * 0.66, c[1] - 0.10, 2.58), (c[0] + s * 0.10, c[1] - 0.04, 2.60), 18), 0.062, "pearl", 8, 0.046)
		part("Arm shoe", lathe([(0, 0), (0.14, 0), (0.14, 0.05), (0.08, 0.14), (0, 0.14)], 14), paint("rosegold"), loc=(c[0] + s * 0.86, c[1] - 0.10, z))
		dot("Arm bead", (c[0] + s * 0.905, c[1] - 0.10, 1.62), 0.055, "aurasky")
	soften(part("Guide", lathe([(0.045, 2.50), (0.13, 2.52), (0.13, 2.68), (0.045, 2.70)], 20), paint("rosegold"), loc=(*c, 0)), 0)
	w = Vector((c[0] + 0.50, c[1] + 0.05, 2.36))
	wheel = [gear("Wheel", (0, 0, -0.03), 0.42, 22, 0.06, "rosegold", 0.20, 6), dot("Crank pin", (0.27, 0, 0.07), 0.055, "aurasky")]
	turned = spin(wheel)
	turned.location, turned.rotation_euler = w, (-math.pi / 2, 0, 0)
	tube("Rod", [(w.x - 0.05, w.y + 0.08, 2.60), (c[0], c[1] + 0.06, 2.80)], 0.024, "brass", 7)
	moon("Moon", (c[0], c[1], 3.12), 0.15, "rosegold", 0.055)
	halo("Staff letters", (c[0], c[1], 2.10), 0.30, 12, "aurasky")
	# milk comes in through glass from two cans
	for x, big in ((-1.16, 1.0), (-0.62, 0.84)):
		y = -1.18
		soften(part("Can", lathe(smooth([(0.24, 0), (0.25, 0.10), (0.25, 0.44), (0.15, 0.60), (0.145, 0.66)], 3) + [(0.19, 0.70), (0.19, 0.73), (0, 0.73)], 24), paint("silver"), loc=(x, y, z), scale=(big,) * 3), 0)
		part("Can lid", lathe([(0, 0.73), (0.20, 0.73), (0.19, 0.78), (0.06, 0.81), (0, 0.85)], 22), paint("azure"), loc=(x, y, z), scale=(big,) * 3)
		for h in (0.09, 0.44):
			part("Drum ring", torus(0.253 * big, 0.015, 24, 5), paint("rosegold"), loc=(x, y, z + h * big))
		for s in (-1, 1):
			curl("Can ear", (x + s * 0.25 * big, y, z + 0.44 * big), (s, 0, 0), (0, 0, 1), 0.07, wire=0.015)
	glass(curve((-1.16, -1.05, z + 0.60), (-1.10, -0.70, z + 1.10), (-0.72, -0.30, z + 1.20), (c[0] - 0.40, c[1], z + 1.02), 14), 0.052, "milk")
	# the press, and cheeses
	x, y = 1.30, 0.62
	soften(craft.slab("Press bed", (x, y, z + 0.09), (0.80, 0.74, 0.18), paint("bark"), 0.02), 0)
	for s in (-1, 1):
		tube("Press post", [(x + s * 0.33, y, z + 0.15), (x + s * 0.33, y, z + 1.02)], 0.042, "pearl", 9)
	soften(craft.slab("Press beam", (x, y, z + 1.02), (0.86, 0.18, 0.13), paint("bark"), 0.02), 0)
	tube("Press screw", [(x, y, z + 0.66), (x, y, z + 1.26)], 0.040, "brass", 10)
	tube("Press handle", [(x - 0.20, y, z + 1.24), (x + 0.20, y, z + 1.24)], 0.024, "rosegold", 8)
	cheese(x, y, z + 0.18, 0.27, 0.20)
	soften(part("Press plate", lathe([(0, 0), (0.27, 0), (0.27, 0.05), (0.07, 0.10), (0, 0.10)], 24), paint("honey"), loc=(x, y, z + 0.385)), 0)
	cheese(0.72, 1.36, z, 0.25, 0.17)
	cheese(0.74, 1.34, z + 0.17, 0.22, 0.15, True)
	top = desk(1.36, 1.44, z, 0.80, 0.42, 0.24, 2, "azure")
	for k in range(3):       # butter, in pats
		soften(craft.slab("Butter", (1.14 + 0.22 * k, 1.44, top + 0.05), (0.16, 0.24, 0.10), paint("butter"), 0.018), 0)
	fill(z, "aurasky", ("box", 1.50, -0.52, -90), ("tank", 0.70, -1.36, 180), ("gem", -1.52, 0.02, 0), ("grate", -0.02, 1.44, 0))


def cheese(x, y, z, r, high, cut=False):
	"""A wheel of it; with `cut`, a slice is gone."""
	n = 28
	gone = 5 if cut else 0
	arc = [math.tau * k / n + 0.9 for k in range(n - gone + 1)]
	foot = [(r * math.cos(a), r * math.sin(a), 0) for a in arc] + ([(0, 0, 0)] if cut else [])
	loops = []
	for h, k in ((0.0, 0.95), (0.02, 1.0), (high - 0.02, 1.0), (high, 0.95)):
		loops.append([(x + p[0] * k, y + p[1] * k, z + h) for p in foot])
	ob = rings("Cheese", loops, "rind")
	if cut:
		for a in (arc[0], arc[-1]):
			ob = craft.slab("Cheese face", (x + r * 0.47 * math.cos(a), y + r * 0.47 * math.sin(a), z + high / 2), (r * 0.90, 0.012, high - 0.03), paint("cheese"), 0, (0, 0, a))
	part("Cheese top", lathe([(0, 0), (r * 0.60, 0), (r * 0.60, 0.006), (0, 0.006)], 24), paint("cheese"), loc=(x, y, z + high))


def loaf(x, y, z, big=1.0, turn=0.0, long=False):
	a = 1.55 if long else 1.0
	dot("Loaf", (x, y, z + 0.075 * big), 0.135 * big, "crust", (a, 1.0, 0.72)).rotation_euler = (0, 0, turn)
	for k in (-1, 0, 1):
		o = Vector((k * 0.065 * a * big, 0, 0))
		o.rotate(Matrix.Rotation(turn, 3, "Z"))
		dot("Loaf cut", (x + o.x, y + o.y, z + (0.158 - 0.018 * abs(k)) * big), 0.05 * big, "crumb", (0.28, 1.25 - 0.3 * abs(k), 0.42)).rotation_euler = (0, 0, turn + 0.35)


def hearth_oven_large():
	"""A round oven of brick with a wide low mouth, a shelf of loaves before it and dough rising beside it."""
	z = 0.62
	body(z, "ember", "terra")
	c = Vector((0.24, -0.16, 0))
	soften(part("Hearth", lathe([(0, z), (1.16, z), (1.16, z + 0.10), (1.08, z + 0.16), (1.06, z + 0.34), (1.14, z + 0.38), (1.14, z + 0.45), (0, z + 0.45)], 44), paint("clayey"), loc=c), 0)
	for h, r in ((0.10, 1.16), (0.42, 1.145)):
		part("Table ring", torus(r, 0.020, 44, 5), paint("rosegold"), loc=(c.x, c.y, z + h))
	b = z + 0.45
	dome = lambda t: (1.00 * math.cos(t * math.pi / 2) ** 0.62 if t < 1 else 0.0, 1.02 * math.sin(t * math.pi / 2))
	part("Dome", lathe([(0, 0)] + [(dome(k / 16)[0] * 0.965, dome(k / 16)[1] * 0.965) for k in range(17)], 40), paint("brick"), loc=(c.x, c.y, b))
	front = lambda a: abs(math.remainder(a - math.pi / 2, math.tau))
	for j in range(8):       # bricks, course on course
		t0, t1 = j / 9 + 0.004, (j + 1) / 9 - 0.004
		n = max(9, int(26 * math.cos((t0 + t1) * math.pi / 4) ** 0.7))
		for k in range(n):
			a0, a1 = math.tau * (k + 0.03 + 0.5 * (j % 2)) / n, math.tau * (k + 0.97 + 0.5 * (j % 2)) / n
			if j < 5 and front((a0 + a1) / 2) < (0.50, 0.50, 0.47, 0.36, 0.18)[j]:
				continue
			loops = []
			for deep in (0.955, 1.0 + random.uniform(-0.006, 0.010)):
				loops.append([(c.x + dome(t)[0] * deep * math.cos(a), c.y + dome(t)[0] * deep * math.sin(a), b + dome(t)[1] * deep) for t, a in ((t0, a0), (t0, a1), (t1, a1), (t1, a0))])
			rings("Brick", loops, "brick" if random.random() < 0.72 else "terra", 0.006)
	# the mouth
	w, h = 0.44, 0.50
	arch = [Vector((c.x + w, 0, b))] + [Vector((c.x + w * math.cos(a), 0, b + 0.16 + (h - 0.16) * math.sin(a))) for a in (math.pi * k / 14 for k in range(15))] + [Vector((c.x - w, 0, b))]
	y0, y1 = c.y + 0.62, c.y + 1.06
	rings("Mouth", [[p + Vector((0, y0, 0)) for p in arch], [p + Vector((0, y1, 0)) for p in arch]], "clayey")
	dark = [Vector((c.x + (p.x - c.x) * 0.80, 0, b + 0.015 + (p.z - b) * 0.84)) for p in arch]
	rings("Mouth dark", [[p + Vector((0, y1 - 0.01, 0)) for p in dark], [p + Vector((0, y1 + 0.006, 0)) for p in dark]], "soot")
	tube("Mouth frame", [p + Vector((0, y1 + 0.005, 0)) for p in arch], 0.034, "rosegold", 8)
	low = [Vector((c.x + (p.x - c.x) * 0.70, 0, b + 0.02 + (p.z - b) * 0.40)) for p in arch]
	rings("Fire", [[p + Vector((0, y1 + 0.004, 0)) for p in low], [p + Vector((0, y1 + 0.012, 0)) for p in low]], "ember")
	for x, up in ((-0.20, 0.17), (-0.06, 0.25), (0.09, 0.20), (0.21, 0.13)):
		petal("Flame", (c.x + x, y1 + 0.018, b + 0.02), (0.02, 0.0, 1), up, 0.10, "spark", 0.0, 0.05, 0.01)
	loaf(c.x + 0.02, y1 + 0.04, b + 0.005, 0.80, 0.1)
	runes("Table letters", 1.075, z + 0.25, 28, "ember", 0.12, True, (c.x, c.y))
	dot("Door jewel", (c.x, y1 + 0.02, b + h + 0.10), 0.055, "spark")
	for s in (-1, 1):
		curl("Door curl", (c.x + s * 0.09, y1 + 0.01, b + h + 0.10), (s, 0, 0), (0, 0, 1), 0.065, wire=0.016)
	# a chimney with a turning cap
	q = Vector((c.x - 0.02, c.y - 0.34, 0))
	soften(part("Stack", lathe([(0, b + 0.80), (0.27, b + 0.80), (0.21, b + 1.05), (0.19, b + 1.44), (0.27, b + 1.50), (0.27, b + 1.58), (0.17, b + 1.60), (0.15, b + 1.40), (0, b + 1.38)], 24), paint("clayey"), loc=q), 0)
	for k in (1.05, 1.52):
		part("Pipe ring", torus(0.215 if k < 1.2 else 0.275, 0.018, 24, 5), paint("rosegold"), loc=(q.x, q.y, b + k))
	part("Stack light", lathe([(0, b + 1.54), (0.165, b + 1.54), (0, b + 1.56)], 18), paint("ember"), loc=q)
	for k in range(4):
		a = math.radians(45 + 90 * k)
		tube("Cap pin", [(q.x + 0.21 * math.cos(a), q.y + 0.21 * math.sin(a), b + 1.56), (q.x + 0.21 * math.cos(a), q.y + 0.21 * math.sin(a), b + 1.80)], 0.016, "rosegold", 6)
	cap = [soften(part("Cap", lathe([(0, 0), (0.34, 0), (0.35, 0.03), (0.17, 0.17), (0.05, 0.25), (0, 0.25)], 24), paint("skyglaze")), 0), halo("Cap letters", (0, 0, 0.10), 0.43, 14, "ember")]
	spin(cap).location = (q.x, q.y, b + 1.79)
	moon("Moon", (q.x, q.y, b + 2.20), 0.14, "rosegold", 0.05)
	# bread on a rack, dough in a trough, the peel leaning by
	x, y = 1.42, 0.78
	for s in (-1, 1):
		for t in (-1, 1):
			tube("Rack post", [(x + s * 0.32, y + t * 0.24, z), (x + s * 0.32, y + t * 0.24, z + 1.16)], 0.026, "rosegold", 7)
			dot("Rack knob", (x + s * 0.32, y + t * 0.24, z + 1.18), 0.042, "spark")
	for j, up in enumerate((0.14, 0.52, 0.90)):
		soften(craft.slab("Rack shelf", (x, y, z + up), (0.74, 0.56, 0.035), paint("honey"), 0.008), 0)
		if j == 1:
			loaf(x, y - 0.12, z + up + 0.02, 1.0, 0.05, True)
			loaf(x + 0.02, y + 0.13, z + up + 0.02, 1.0, -0.08, True)
		else:
			for i, (dx, dy) in enumerate(((-0.17, -0.12), (0.17, -0.10), (-0.16, 0.13), (0.17, 0.14))):
				loaf(x + dx, y + dy, z + up + 0.02, 0.92, i * 0.8)
	x, y = -1.40, 0.02
	soften(craft.slab("Trough", (x, y, z + 0.30), (0.52, 0.94, 0.10), paint("bark"), 0.02), 0)
	for s in (-1, 1):
		soften(craft.slab("Trough side", (x + s * 0.25, y, z + 0.40), (0.05, 0.94, 0.24), paint("honey"), 0.012, (0, s * 0.18, 0)), 0)
		soften(craft.slab("Trough end", (x, y + s * 0.45, z + 0.40), (0.50, 0.05, 0.24), paint("bark"), 0.012), 0)
		for t in (-1, 1):
			tube("Trough leg", [(x + s * 0.18, y + t * 0.36, z), (x + s * 0.18, y + t * 0.36, z + 0.30)], 0.040, "bark", 8)
	for dy, r in ((-0.26, 0.19), (0.04, 0.205), (0.29, 0.165)):
		dot("Dough", (x, y + dy, z + 0.44), r, "flour", (1.0, 0.95, 0.62))
	tube("Pin", [(x - 0.02, y - 0.40, z + 0.585), (x + 0.03, y + 0.42, z + 0.585)], 0.048, "honey", 12)
	tube("Pin grip", [(x - 0.025, y - 0.52, z + 0.585), (x + 0.035, y + 0.54, z + 0.585)], 0.020, "bark", 8)
	tube("Peel", [(1.02, -1.34, z), (0.80, -1.10, z + 1.70)], 0.026, "honey", 8)
	hopper(-1.06, -1.12, z, "spark", "terra", 0.84)
	dot("Hopper flour", (-1.06, -1.12, z + 0.84), 0.27, "flour", (1, 1, 0.42))
	glass(curve((-1.06, -0.95, z + 0.42), (-1.05, -0.60, z + 0.95), (-0.90, -0.40, z + 0.92), (c.x - 0.86, c.y - 0.10, z + 0.72), 12), 0.052, "spark")
	desk(0.98, 1.50, z, 0.66, 0.34, 0.20, 2, "terra")
	fill(z, "ember", ("box", 1.56, -0.52, -90), ("tank", 0.30, -1.46, 180), ("grate", 0.12, 1.42, 0))


ALL = (moon_mill_large, moon_churn_large, hearth_oven_large)
if __name__ == "__main__":
	args = sys.argv[sys.argv.index("--") + 1:]
	out = Path(args[0])
	out.mkdir(parents=True, exist_ok=True)
	for one in ALL:
		mt.MACHINES[one.__name__] = one
		mt.FRONT[one.__name__] = (-1, 1)
		if len(args) > 1:
			mt.reset()
			random.seed(one.__name__)
			one()
			bpy.ops.wm.save_as_mainfile(filepath=str(Path(args[1]) / (one.__name__ + ".blend")))
		mt.export(one.__name__, out)
