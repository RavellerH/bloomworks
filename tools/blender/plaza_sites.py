# What the town's first milestone puts on the plaza (scripts/town/plaza_life.gd): Pim's tea table under its parasol,
# tables for cards, the chairs, the telescope, the masts for the lanterns, and the stage.
# Made with the machines' kit (magitech.py), more wood and cloth than glaze. The front is -Y, metres, floor at 0.
# Run: blender -b --python tools/blender/plaza_sites.py -- <out folder> [names...]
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
from magitech import crystal, curl, curve, cyl, dot, flower, gauge, gear, glass, halo, join, lace, lamp, lathe, moon, paint, part, rings, runes, smooth, soften, torus, tube


def board(name, at, size, color, turn=0.0, soft=0.012):
	ob = craft.slab(name, (0, 0, 0), size, paint(color), soft)
	ob.matrix_world = Matrix.Translation(at) @ Matrix.Rotation(turn, 4, "Z")
	return ob


def cup(x, y, z, color="pearl", tea=True):
	part("Saucer", lathe([(0, 0), (0.045, 0), (0.078, 0.012), (0.074, 0.016), (0, 0.008)], 18), paint(color), loc=(x, y, z))
	part("Cup", lathe([(0, 0.012), (0.024, 0.012), (0.040, 0.034), (0.046, 0.068), (0.042, 0.068), (0.036, 0.040), (0, 0.030)], 18), paint(color), loc=(x, y, z))
	part("Cup rim", torus(0.044, 0.0035, 18, 5), paint("rosegold"), loc=(x, y, z + 0.068))
	if tea:
		part("Tea", cyl(0.040, 0.040, 0.004, 16), paint("amber"), loc=(x, y, z + 0.056))
	tube("Cup ear", curve((x + 0.042, y, z + 0.060), (x + 0.075, y, z + 0.062), (x + 0.070, y, z + 0.030), (x + 0.036, y, z + 0.032), 7), 0.005, color, 6)


def plaza_chair():
	"""Bentwood, with a round back like a moon and a cushion. She sits at 0.47, looking to -Y."""
	soften(part("Seat", lathe([(0, 0.415), (0.205, 0.415), (0.225, 0.43), (0.225, 0.445), (0.205, 0.455), (0, 0.455)], 28), paint("honey")), 0)
	soften(part("Chair cushion", lathe(smooth([(0, 0.450), (0.17, 0.450), (0.205, 0.468), (0.17, 0.488), (0, 0.494)], 3), 24), paint("satin")), 0)
	dot("Cushion button", (0, 0, 0.494), 0.014, "rosegold", (1, 1, 0.5))
	for x in (-1, 1):
		tube("Chair leg", curve((x * 0.15, -0.14, 0.42), (x * 0.20, -0.20, 0.30), (x * 0.17, -0.18, 0.16), (x * 0.21, -0.21, 0.0), 8), 0.019, "bark", 8, 0.015)
		tube("Chair leg", curve((x * 0.15, 0.14, 0.42), (x * 0.19, 0.20, 0.30), (x * 0.17, 0.20, 0.16), (x * 0.20, 0.25, 0.0), 8), 0.019, "bark", 8, 0.015)
	part("Chair hoop", torus(0.175, 0.010, 28, 6), paint("rosegold"), loc=(0, 0, 0.20))
	back = [(-0.185, 0.13, 0.43)] + [(0.215 * math.cos(a), 0.19 + 0.05 * math.sin(a), 0.72 + 0.20 * math.sin(a)) for a in (math.pi - math.pi * k / 12 for k in range(13))] + [(0.185, 0.13, 0.43)]
	tube("Chair back", [tuple(Vector(p)) for p in back], 0.019, "bark", 8)
	inner = [(0.135 * math.cos(a), 0.195 + 0.03 * math.sin(a), 0.71 + 0.135 * math.sin(a)) for a in (math.tau * k / 24 for k in range(25))]
	tube("Chair ring", inner, 0.011, "rosegold", 6)
	moon("Chair moon", (0, 0.197, 0.71), 0.085, "brass", 0.02, -40)
	for s in (-1, 1):
		tube("Chair stay", [(s * 0.10, 0.17, 0.44), (s * 0.095, 0.19, 0.616)], 0.009, "bark", 6)
		tube("Chair stay", [(s * 0.132, 0.195, 0.71), (s * 0.214, 0.19, 0.735)], 0.009, "bark", 6)


def pedestal(high, color="bark"):
	soften(part("Pedestal", lathe(smooth([(0, 0.05), (0.13, 0.05), (0.10, 0.12), (0.052, 0.20), (0.048, high * 0.55), (0.082, high * 0.68), (0.055, high * 0.80), (0.10, high - 0.05), (0.20, high - 0.02), (0, high - 0.02)], 3), 20), paint(color)), 0)
	for k in range(4):
		a = math.tau * k / 4 + math.pi / 4
		c, s = math.cos(a), math.sin(a)
		tube("Table foot", curve((0.05 * c, 0.05 * s, 0.17), (0.20 * c, 0.20 * s, 0.19), (0.25 * c, 0.25 * s, 0.03), (0.38 * c, 0.38 * s, 0.025), 10), 0.030, color, 8, 0.022)
		dot("Foot bead", (0.385 * c, 0.385 * s, 0.028), 0.028, "rosegold")
	for z in (high * 0.68,):
		part("Pedestal ring", torus(0.084, 0.010, 20, 6), paint("rosegold"), loc=(0, 0, z))


def plaza_tea():
	"""A round table in a cloth, a brass kettle kept warm by a crystal, a stand of cakes, and petals overhead."""
	top = 0.74
	pedestal(top)
	soften(part("Table top", lathe([(0, top - 0.03), (0.70, top - 0.03), (0.72, top - 0.015), (0.70, top), (0, top)], 40), paint("honey")), 0)
	cloth = []
	for r, z, deep in ((0.02, top + 0.006, 0), (0.66, top + 0.008, 0), (0.725, top + 0.002, 0), (0.745, top - 0.04, 0.012), (0.77, top - 0.13, 0.035), (0.785, top - 0.22, 0.05)):
		cloth.append([((r + deep * math.sin(9 * a)) * math.cos(a), (r + deep * math.sin(9 * a)) * math.sin(a), z) for a in (math.tau * k / 72 for k in range(72))])
	rings("Cloth", cloth, "silk", 0, (True, False))
	hem = [((0.788 + 0.05 * math.sin(9 * a)) * math.cos(a), (0.788 + 0.05 * math.sin(9 * a)) * math.sin(a), top - 0.222) for a in (math.tau * k / 72 for k in range(73))]
	tube("Cloth hem", hem, 0.008, "rosedye", 5)
	part("Cloth band", torus(0.60, 0.004, 48, 4), paint("satin"), loc=(0, 0, top + 0.010))
	# The parasol: its pole goes through the middle; eight petals, two colours, a lace edge and a moon.
	soften(part("Parasol pole", lathe([(0, top), (0.045, top), (0.045, top + 0.05), (0.026, top + 0.09), (0.022, 2.50), (0, 2.50)], 14), paint("bark")), 0)
	for z in (top + 0.07, 1.62):
		part("Pole ring", torus(0.032, 0.009, 16, 5), paint("rosegold"), loc=(0, 0, z))
	n = 10
	for k in range(n):
		a0 = math.tau * (k - 0.5) / n
		loops = []
		for i in range(9):
			t = i / 8
			r = 0.05 + 1.42 * t
			z = 2.52 - 0.12 * t - 0.36 * t * t
			row = []
			for j in range(9):
				u = j / 8
				a = a0 + math.tau / n * u
				edge = 1.0 - (0.075 * abs(2 * u - 1) ** 2.2 if t > 0.9 else 0)
				puff = 0.055 * t * (1 - (2 * u - 1) ** 2)
				row.append(Vector((r * edge * math.cos(a), r * edge * math.sin(a), z + puff)))
			loops.append(row + [p - Vector((0, 0, 0.012)) for p in reversed(row)])
		rings("Parasol", loops, ("silk", "satin")[k % 2], 0)
		a = a0
		tube("Parasol rib", [((0.05 + 1.42 * t) * math.cos(a), (0.05 + 1.42 * t) * math.sin(a), 2.50 - 0.12 * t - 0.36 * t * t) for t in (i / 8 for i in range(9))], 0.009, "bark", 5)
		tube("Parasol stay", [(0.03 * math.cos(a), 0.03 * math.sin(a), 1.86), (0.70 * math.cos(a), 0.70 * math.sin(a), 2.355)], 0.007, "rosegold", 5)
		dot("Parasol bead", (1.475 * math.cos(a), 1.475 * math.sin(a), 2.00), 0.026, "spark")
		tube("Bead thread", [(1.44 * math.cos(a), 1.44 * math.sin(a), 2.045), (1.475 * math.cos(a), 1.475 * math.sin(a), 2.00)], 0.004, "rosegold", 5)
	part("Parasol hub", lathe([(0, 1.82), (0.045, 1.82), (0.055, 1.86), (0.045, 1.90), (0, 1.90)], 14), paint("rosegold"))
	part("Parasol cap", lathe([(0, 2.50), (0.10, 2.50), (0.07, 2.56), (0.03, 2.62), (0, 2.63)], 16), paint("rosegold"))
	moon("Parasol moon", (0, 0, 2.74), 0.12, "brass", 0.035, -35)
	z = top + 0.010
	# The kettle on its warmer: a ring of letters, a crystal under it, a little dial for how hot it is.
	x, y = -0.34, 0.16
	part("Warmer", lathe([(0, 0), (0.115, 0), (0.115, 0.012), (0.09, 0.02), (0, 0.02)], 24), paint("night"), loc=(x, y, z))
	part("Warmer ring", torus(0.104, 0.007, 26, 5), paint("rosegold"), loc=(x, y, z + 0.02))
	runes("Warmer letters", 0.068, z + 0.022, 8, "ember", 0.020, at=(x, y))
	for k in range(3):
		a = math.tau * k / 3
		tube("Warmer leg", [(x + 0.09 * math.cos(a), y + 0.09 * math.sin(a), z + 0.02), (x + 0.075 * math.cos(a), y + 0.075 * math.sin(a), z + 0.075)], 0.006, "rosegold", 5)
	crystal((x, y, z + 0.022), 0.022, 0.045, "ember")
	soften(part("Kettle", lathe(smooth([(0, 0), (0.075, 0), (0.115, 0.045), (0.118, 0.090), (0.085, 0.135), (0.050, 0.150), (0, 0.152)], 3), 28), paint("copper"), loc=(x, y, z + 0.075)), 0)
	part("Kettle band", torus(0.119, 0.006, 28, 5), paint("brass"), loc=(x, y, z + 0.150))
	part("Kettle lid", lathe([(0, 0.148), (0.055, 0.148), (0.048, 0.162), (0.018, 0.172), (0, 0.172)], 18), paint("brass"), loc=(x, y, z + 0.075))
	dot("Kettle knob", (x, y, z + 0.258), 0.013, "aurasky")
	tube("Kettle spout", curve((x + 0.10, y - 0.02, z + 0.13), (x + 0.17, y - 0.035, z + 0.14), (x + 0.16, y - 0.035, z + 0.20), (x + 0.205, y - 0.045, z + 0.225), 9), 0.019, "copper", 9, 0.010)
	tube("Kettle arm", curve((x - 0.075, y + 0.01, z + 0.205), (x - 0.10, y + 0.02, z + 0.36), (x + 0.10, y - 0.02, z + 0.36), (x + 0.075, y - 0.01, z + 0.205), 12), 0.008, "bark", 7)
	# Cakes on three plates, one over the other.
	x, y = 0.30, 0.22
	for r, h in ((0.155, 0.02), (0.115, 0.17), (0.075, 0.30)):
		part("Cake plate", lathe([(0, 0), (r * 0.8, 0), (r, 0.012), (r * 0.97, 0.018), (r * 0.78, 0.008), (0, 0.008)], 26), paint("pearl"), loc=(x, y, z + h))
		part("Plate rim", torus(r, 0.004, 26, 4), paint("rosegold"), loc=(x, y, z + h + 0.014))
	tube("Cake stand", [(x, y, z), (x, y, z + 0.42)], 0.007, "rosegold", 7)
	part("Cake stand ring", torus(0.022, 0.005, 14, 5), paint("rosegold"), loc=(x, y, z + 0.44), rot=(90, 0, 0))
	rng = random.Random(4)
	for r, h, many, kind in ((0.105, 0.03, 6, 0), (0.074, 0.18, 4, 1), (0.040, 0.31, 3, 2)):
		for k in range(many):
			a = math.tau * k / many + h * 9
			px, py = x + r * math.cos(a), y + r * math.sin(a)
			if kind == 0:         # buns, iced
				dot("Bun", (px, py, z + h + 0.020), 0.036, "amber", (1, 1, 0.72))
				dot("Icing", (px, py, z + h + 0.032), 0.030, ("silk", "rosedye", "satin")[k % 3], (1, 1, 0.55))
				dot("Berry", (px, py, z + h + 0.050), 0.009, "terra")
			elif kind == 1:       # tarts
				part("Tart", lathe([(0, 0), (0.020, 0), (0.030, 0.018), (0.024, 0.018), (0, 0.012)], 12), paint("honey"), loc=(px, py, z + h + 0.008))
				dot("Jam", (px, py, z + h + 0.022), 0.019, "terra", (1, 1, 0.5))
			else:                 # small moons
				moon("Biscuit", (px, py, z + h + 0.034), 0.024, "amber", 0.012, rng.uniform(-50, 50), a)
	for a in (-90, 30, 150):      # a cup where each chair is
		c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
		cup(0.50 * c, 0.50 * s, z)
		board("Napkin", (0.50 * c - 0.13 * s, 0.50 * s + 0.13 * c, z + 0.004), (0.09, 0.09, 0.006), "rosedye", math.radians(a + 20), 0.002)
	part("Sugar", lathe([(0, 0), (0.03, 0), (0.042, 0.03), (0.036, 0.055), (0, 0.06)], 14), paint("skyglaze"), loc=(0.05, -0.12, z))
	dot("Sugar knob", (0.05, -0.12, z + 0.066), 0.010, "rosegold")


def plaza_cards():
	"""An eight-sided table with a board let into it, and a hand of cards laid out."""
	top = 0.74
	pedestal(top, "bark")
	rings("Card table", [[(r * math.cos(a), r * math.sin(a), z) for a in (math.tau * k / 8 + math.pi / 8 for k in range(8))] for r, z in ((0.50, top - 0.05), (0.56, top - 0.035), (0.56, top - 0.008), (0.545, top))], "honey")
	rings("Card felt", [[(r * math.cos(a), r * math.sin(a), z) for a in (math.tau * k / 8 + math.pi / 8 for k in range(8))] for r, z in ((0.47, top - 0.01), (0.47, top + 0.003))], "plum")
	part("Felt ring", torus(0.30, 0.0035, 48, 4), paint("rosegold"), loc=(0, 0, top + 0.004))
	runes("Felt letters", 0.36, top + 0.005, 16, "brass", 0.030)
	for k in range(8):
		a = math.tau * k / 8 + math.pi / 8
		dot("Table stud", (0.525 * math.cos(a), 0.525 * math.sin(a), top + 0.001), 0.013, "brass", (1, 1, 0.5))
	z = top + 0.006
	def card(x, y, turn, up, h=0.0, lean=0.0):
		ob = board("Card", (0, 0, 0), (0.062, 0.092, 0.0022), "silk" if up else "satin", 0, 0)
		ob.matrix_world = Matrix.Translation((x, y, z + h)) @ Matrix.Rotation(turn, 4, "Z") @ Matrix.Rotation(lean, 4, "X")
		if up:
			at = ob.matrix_world @ Vector((0, 0, 0.0022))
			if up == 1:
				dot("Card sun", tuple(at), 0.017, "amber", (1, 1, 0.12))
			elif up == 2:
				m = moon("Card moon", (0, 0, 0), 0.020, "azure", 0.004)
				m.matrix_world = Matrix.Translation(at) @ Matrix.Rotation(turn, 4, "Z") @ Matrix.Rotation(math.pi / 2, 4, "X")
			else:
				for q in (-1, 0, 1):
					dot("Card wave", tuple(ob.matrix_world @ Vector((q * 0.014, 0.004 * (q % 2), 0.0022))), 0.009, "mint", (1, 0.7, 0.2))
		else:
			dot("Card back", tuple(ob.matrix_world @ Vector((0, 0, 0.0020))), 0.013, "rosegold", (1, 1, 0.12))
	for k, (x, up) in enumerate(((-0.10, 1), (0.0, 2), (0.10, 3))):
		card(x, 0.055, 0.06 * (k - 1), up)
		card(x + 0.006, -0.060, -0.05 * (k - 1), (2, 3, 1)[k])
	for k in range(9):
		card(0.235 + 0.001 * k, 0.0, 0.25 + 0.02 * math.sin(k * 5), 0, 0.0025 * k)
	for s in (-1, 1):
		cup(-0.27 * s, s * 0.27, z, "skyglaze" if s > 0 else "pearl")
		for k in range(3):
			part("Counter", cyl(0.016, 0.016, 0.006, 14), paint(("rosegold", "aurasky", "brass")[k]), loc=(0.25 + 0.016 * k, s * 0.25 - 0.02 * (k % 2), z + 0.002 + 0.006 * (k == 1)))


def plaza_scope():
	"""The town's telescope: brass and blue on a fork that turns, a step to stand on, a dial of the moon's faces."""
	for r, z0, z1, color in ((1.02, 0.0, 0.10, "mist"), (0.86, 0.09, 0.19, "pearl")):
		flower("Scope step", z0, z1 - z0, r, 12, color, 0.05)
	part("Scope floor", lathe([(0, 0.18), (0.70, 0.18), (0.70, 0.197), (0, 0.20)], 48), paint("night"))
	part("Scope floor ring", torus(0.70, 0.014, 48, 6), paint("rosegold"), loc=(0, 0, 0.197))
	for k in range(8):       # the faces of the moon, round the floor
		a = math.tau * k / 8
		dot("Moon face", (0.55 * math.cos(a), 0.55 * math.sin(a), 0.200), 0.055, "brass", (1, 1, 0.10))
		if k:
			shift = 0.018 * (k - 4)
			dot("Moon shade", (0.55 * math.cos(a) - math.sin(a) * shift, 0.55 * math.sin(a) + math.cos(a) * shift, 0.2015), 0.050, "ink", (1, 1, 0.11)) if k != 4 else None
	runes("Scope letters", 0.40, 0.203, 14, "aurasky", 0.045)
	soften(part("Scope pillar", lathe(smooth([(0, 0.18), (0.27, 0.18), (0.25, 0.26), (0.13, 0.36), (0.10, 0.62), (0.15, 0.80), (0.10, 0.90), (0.13, 0.98), (0, 0.98)], 3), 24), paint("pearl")), 0)
	for z, r in ((0.27, 0.235), (0.80, 0.153), (0.975, 0.135)):
		part("Scope ring", torus(r, 0.014, 26, 6), paint("rosegold"), loc=(0, 0, z))
	gear("Scope wheel", (0, 0, 0.985), 0.21, 20, 0.035, "brass", 0.25, 5)
	n = 26
	tube("Pillar light", [(0.115 * math.cos(t * 0.5) * (1.05 + 0.25 * abs(t / n - 0.7)), 0.115 * math.sin(t * 0.5) * (1.05 + 0.25 * abs(t / n - 0.7)), 0.40 + 0.36 * t / n) for t in range(n + 1)], 0.008, "aurasky", 5)
	for s in (-1, 1):        # the fork
		tube("Fork", curve((s * 0.03, 0, 1.02), (s * 0.24, 0, 1.02), (s * 0.22, 0, 1.18), (s * 0.21, 0, 1.40), 10), 0.034, "rosegold", 10, 0.028)
		part("Fork knob", lathe([(0, -0.03), (0.06, -0.03), (0.07, 0.0), (0.05, 0.035), (0, 0.04)], 18), paint("brass"), loc=(s * 0.215, 0, 1.42), rot=(0, 90 * s, 0))
		dot("Fork eye", (s * 0.262, 0, 1.42), 0.022, "aurasky")
		curl("Fork curl", (s * 0.13, 0, 1.035), (s, 0, 0), (0, 0, -1), 0.065, wire=0.012)
	# The tube looks up and away, over the roofs; she stands at the near end, at 1.32.
	lean = math.radians(17)
	turn = Matrix.Translation((0, 0, 1.42)) @ Matrix.Rotation(lean, 4, "X") @ Matrix.Rotation(-math.pi / 2, 4, "X")
	def on(ob):
		ob.matrix_world = turn
		return ob
	on(soften(part("Barrel", lathe([(0, -0.52), (0.085, -0.52), (0.09, -0.40), (0.105, 0.0), (0.135, 0.60), (0.135, 0.78), (0.12, 0.78), (0.12, 0.70), (0, 0.70)], 30), paint("azure")), 0))
	on(soften(part("Barrel hood", lathe([(0.137, 0.62), (0.155, 0.62), (0.165, 0.90), (0.150, 0.90), (0.137, 0.70)], 30), paint("brass")), 0))
	on(part("Barrel lens", lathe([(0, 0.745), (0.115, 0.735), (0.115, 0.72), (0, 0.72)], 26), paint("glass")))
	for z, r in ((-0.50, 0.090), (-0.30, 0.097), (-0.10, 0.107), (0.10, 0.114), (0.36, 0.126), (0.63, 0.158), (0.89, 0.160)):
		on(part("Barrel ring", torus(r, 0.010, 28, 6), paint("brass" if abs(z) < 0.4 else "rosegold"), loc=(0, 0, 0))).matrix_world = turn @ Matrix.Translation((0, 0, z))
	on(soften(part("Eyepiece", lathe([(0, -0.70), (0.038, -0.70), (0.045, -0.68), (0.030, -0.62), (0.034, -0.52), (0, -0.52)], 18), paint("brass")), 0))
	on(part("Eyepiece rim", torus(0.041, 0.008, 18, 6), paint("ink"))).matrix_world = turn @ Matrix.Translation((0, 0, -0.695))
	finder = turn @ Matrix.Translation((0, 0.17, -0.10))
	part("Small tube", lathe([(0, -0.18), (0.022, -0.18), (0.026, 0.0), (0.034, 0.22), (0, 0.22)], 16), paint("brass")).matrix_world = finder
	for z in (-0.08, 0.10):
		tube("Small tube foot", [turn @ Vector((0, 0.10, z - 0.10)), turn @ Vector((0, 0.15, z - 0.10))], 0.010, "rosegold", 6)
	stars = runes("Barrel letters", 0.1215, 0.0, 12, "aurasky", 0.045, True)
	stars.matrix_world = turn @ Matrix.Translation((0, 0, 0.24)) @ stars.matrix_world
	gauge((0.0, -0.115, 0.62), 0.085, math.pi, "spark", 0.35)
	halo("Scope halo", (0, 0, 1.30), 0.40, 14, "aurasky").matrix_world = Matrix.Translation((0, 0, 0.60)) @ Matrix.Rotation(math.radians(9), 4, "X")


def plaza_mast():
	"""A tall post for the strings of lanterns, with a hook to each side and a moon on top."""
	flower("Mast foot", 0.0, 0.10, 0.30, 8, "mist", 0.08)
	soften(part("Mast", lathe(smooth([(0, 0.08), (0.17, 0.08), (0.15, 0.20), (0.075, 0.42), (0.060, 0.60), (0.060, 2.4), (0.050, 4.70), (0.075, 4.80), (0, 4.82)], 2), 16), paint("bark")), 0)
	for z, r in ((0.22, 0.145), (0.62, 0.064), (2.4, 0.066), (4.55, 0.056)):
		part("Mast ring", torus(r, 0.013, 20, 6), paint("rosegold"), loc=(0, 0, z))
	tube("Mast light", [(0.071 * math.cos(t * 0.42), 0.071 * math.sin(t * 0.42), 0.66 + 1.7 * t / 60) for t in range(61)], 0.008, "aurasky", 5)
	for k in range(4):
		a = math.tau * k / 4 + math.pi / 4
		c, s = math.cos(a), math.sin(a)
		tube("Mast hook", curve((0.05 * c, 0.05 * s, 4.42), (0.20 * c, 0.20 * s, 4.40), (0.26 * c, 0.26 * s, 4.56), (0.20 * c, 0.20 * s, 4.66), 9), 0.016, "rosegold", 7, 0.010)
		dot("Hook bead", (0.20 * c, 0.20 * s, 4.665), 0.022, "brass")
	part("Mast cup", lathe([(0, 4.80), (0.09, 4.80), (0.11, 4.86), (0.05, 4.92), (0, 4.93)], 18), paint("rosegold"))
	moon("Mast moon", (0, 0, 5.10), 0.18, "brass", 0.05, -35)
	crystal((0.02, 0, 5.04), 0.030, 0.09, "spark")
	flower("Mast shelf", 0.92, 0.03, 0.15, 8, "pearl", 0.10)      # and at hand height, what lights them
	gauge((0, -0.075, 1.16), 0.075, math.pi, "spark", 0.8)
	dot("Mast switch", (0, -0.09, 0.985), 0.040, "spark")


def plaza_stage():
	"""A round-fronted stage: boards, a shell of petals behind it, curtains, footlights, and a harp that plays itself."""
	w, d, h = 2.45, 1.70, 0.48
	front = lambda x: -d + 0.55 * (abs(x) / w) ** 2.4      # its edge towards the square bows out
	n = 26
	loops = []
	for z, grow in ((0.0, 1.0), (h - 0.07, 1.0), (h - 0.06, 1.02), (h - 0.012, 1.02)):
		edge = [(-w + 2 * w * k / n) for k in range(n + 1)]
		loops.append([(x * grow, front(x) * grow, z) for x in edge] + [(w * grow, 1.15, z), (-w * grow, 1.15, z)])
	rings("Stage body", loops, "bark")
	for k in range(22):      # the boards
		x = -w + 0.11 + k * (2 * w - 0.22) / 21
		y0 = front(x) - 0.02
		board("Stage board", (x, (y0 + 1.12) / 2, h - 0.002), ((2 * w - 0.22) / 21 - 0.012, 1.12 - y0, 0.035), ("honey", "honey", "copper", "honey")[0] if k % 5 else "bark", 0, 0.006)
	rim = [(x * 1.022, front(x) * 1.022, h + 0.004) for x in (-w + 2 * w * k / 40 for k in range(41))]
	tube("Stage edge", rim, 0.026, "rosegold", 8)
	swag = []
	for k in range(9):       # cloth in swags along the front
		x0, x1 = -w * 0.97 + 2 * w * 0.97 * k / 9, -w * 0.97 + 2 * w * 0.97 * (k + 1) / 9
		if k == 4:
			continue         # where the steps are
		top, low = [], []
		for i in range(9):
			t = i / 8
			x = x0 + (x1 - x0) * t
			sag = 0.10 + 0.17 * math.sin(math.pi * t)
			top.append(Vector((x, front(x) * 1.022 - 0.012, h - 0.05)))
			low.append(Vector((x, front(x) * 1.022 - 0.030, h - 0.05 - sag)))
		rings("Swag", [[a, b, b + Vector((0, 0.014, 0)), a + Vector((0, 0.014, 0))] for a, b in zip(top, low)], "satin" if k % 2 else "plum")
		tube("Swag hem", [p - Vector((0, 0.004, 0)) for p in low], 0.010, "brass", 5)
		dot("Swag knot", tuple(top[0] + Vector((0, -0.02, -0.02))), 0.034, "rosegold")
	for k, (y, z, wide) in enumerate(((-2.18, 0.12, 0.62), (-1.95, 0.28, 0.56))):
		rings("Stage step", [[(wide * a, y + b, z + c) for a, b in ((-1, -0.16), (1, -0.16), (1, 0.24), (-1, 0.24))] for c in (-z, 0.0)], "mist", 0.012)
		tube("Step edge", [(-wide, y - 0.16, z), (wide, y - 0.16, z)], 0.014, "rosegold", 6)
	# The shell: nine long petals fanned out from behind, pale inside, so that a voice carries.
	for k in range(9):
		a = math.radians(-76 + 19 * k)
		side, up = math.sin(a), math.cos(a)
		out = Vector((side, 0, up))
		across = Vector((up, 0, -side))
		loops = []
		for i in range(11):
			t = i / 10
			r = 0.20 + 2.55 * t
			half = 0.10 + 0.40 * math.sin(min(t * 1.25, 1.0) * math.pi / 2) if t < 0.8 else (0.10 + 0.40) * math.sqrt(max(1 - ((t - 0.8) / 0.205) ** 2, 0.02))
			lean = Vector((0, 1.02 - 1.25 * t * t, 0))
			mid = Vector((0, 0, h + 0.25)) + out * r + lean
			cup_ = Vector((0, 0.10 * (1 if t < 1 else 0), 0))
			loops.append([mid - across * half, mid + cup_ * 0.8, mid + across * half, mid + across * half * 0.96 + Vector((0, 0.035, 0)), mid + cup_ * 0.8 + Vector((0, 0.045, 0)), mid - across * half * 0.96 + Vector((0, 0.035, 0))])
		rings("Shell", loops, "silk" if k % 2 else "lilac")
		tube("Shell rib", [Vector((0, 0, h + 0.25)) + out * (0.20 + 2.55 * t) + Vector((0, 1.02 - 1.25 * t * t + 0.055, 0)) for t in (i / 10 for i in range(11))], 0.022, "rosegold", 6, 0.012)
		tip = Vector((0, 0, h + 0.25)) + out * 2.80 + Vector((0, 1.02 - 1.25, 0))
		lamp(tuple(tip + Vector((0, -0.02, 0.0))), 0.060, "spark")
	moon("Shell moon", (0, 0.86, h + 1.30), 0.34, "brass", 0.07, -35)
	runes_ = runes("Shell letters", 0.62, 0.0, 18, "aurasky", 0.075)
	runes_.matrix_world = Matrix.Translation((0, 0.80, h + 1.30)) @ Matrix.Rotation(math.radians(76), 4, "X")
	part("Shell ring", torus(0.71, 0.016, 48, 6), paint("rosegold")).matrix_world = Matrix.Translation((0, 0.80, h + 1.30)) @ Matrix.Rotation(math.radians(76), 4, "X")
	for s in (-1, 1):        # curtains, tied back
		loops = []
		for i in range(12):
			t = i / 11
			z = h + 2.15 - 2.12 * t
			pinch = 1.0 - 0.55 * math.exp(-((t - 0.55) / 0.16) ** 2)
			loops.append([(s * (2.18 + (0.30 * pinch) * math.cos(a) * (1 + 0.16 * math.sin(a * 6))) + s * 0.10 * (1 - pinch), 0.42 + 0.13 * pinch * math.sin(a) * (1 + 0.16 * math.sin(a * 6)), z) for a in (math.tau * q / 36 for q in range(36))])
		rings("Curtain", loops, "rosedye")
		part("Curtain tie", torus(0.145, 0.024, 20, 7), paint("brass"), loc=(s * 2.235, 0.42, h + 0.985), scale=(1, 0.52, 1))
		mt.post(s * 2.28, 0.44, h, h + 2.30, 0.05, "bark", False)
		lamp((s * 2.28, 0.44, h + 2.44), 0.085, "spark")
	for k in range(9):       # footlights
		x = -1.96 + 0.49 * k
		if k == 4:
			continue
		at = (x, front(x) + 0.10, h + 0.02)
		part("Footlight", lathe([(0, 0), (0.050, 0), (0.060, 0.03), (0.045, 0.055), (0, 0.055)], 14), paint("rosegold"), loc=at)
		dot("Footlight glow", (at[0], at[1] + 0.012, at[2] + 0.055), 0.038, "spark", (1, 1, 0.7))
	# A harp in a frame of brass, with a drum of pins that turns to play it.
	x, y, z = -1.45, 0.10, h + 0.02
	flower("Harp foot", z, 0.06, 0.30, 8, "pearl", 0.08, at=(x, y))
	soul = curve((x - 0.17, y, z + 0.08), (x - 0.24, y, z + 0.60), (x - 0.20, y, z + 1.00), (x - 0.10, y, z + 1.22), 12)
	neck = curve((x - 0.10, y, z + 1.22), (x + 0.02, y, z + 1.02), (x + 0.16, y, z + 1.02), (x + 0.27, y, z + 1.12), 12)
	box = curve((x + 0.27, y, z + 1.12), (x + 0.24, y, z + 0.80), (x + 0.08, y, z + 0.35), (x - 0.12, y, z + 0.08), 12)
	tube("Harp pillar", soul, 0.034, "rosegold", 9, 0.028)
	tube("Harp neck", neck, 0.032, "brass", 9)
	tube("Harp box", box, 0.030, "bark", 9, 0.060)
	curl("Harp curl", (x - 0.10, y, z + 1.22), (-1, 0, 0), (0, 0, 1), 0.075, wire=0.018)
	for k in range(9):
		t = (k + 1) / 10
		a, b = neck[round(t * 12)], box[12 - round(t * 11)]
		tube("Harp string", [a, (a.x, b.y, max(b.z, z + 0.12))] if False else [a, b], 0.0045, "aurasky" if k % 3 else "spark", 4)
	drum = part("Harp drum", cyl(0.075, 0.075, 0.26, 20), paint("brass"), loc=(x + 0.30, y, z + 0.22), rot=(90, 0, 0))
	for k in range(18):
		a = k * 2.4
		dot("Drum pin", (x + 0.30 + 0.077 * math.cos(a), y - 0.11 + 0.013 * k, z + 0.22 + 0.077 * math.sin(a)), 0.009, "aurasky")
	gear("Drum wheel", (0, 0, 0), 0.13, 16, 0.025, "rosegold", 0.25, 5).matrix_world = Matrix.Translation((x + 0.30, y - 0.150, z + 0.22)) @ Matrix.Rotation(math.pi / 2, 4, "X")
	for s in (-1, 1):
		tube("Drum foot", [(x + 0.30, y + s * 0.13, z + 0.20), (x + 0.30, y + s * 0.13, z + 0.04)], 0.020, "rosegold", 6)
	# A stand for the words, a stool, flowers at the corners.
	x, y = 1.15, -0.25
	tube("Stand", [(x, y, h + 0.02), (x, y, h + 1.02)], 0.016, "rosegold", 7)
	for k in range(3):
		a = math.tau * k / 3
		tube("Stand foot", curve((x, y, h + 0.12), (x + 0.10 * math.cos(a), y + 0.10 * math.sin(a), h + 0.11), (x + 0.15 * math.cos(a), y + 0.15 * math.sin(a), h + 0.03), (x + 0.22 * math.cos(a), y + 0.22 * math.sin(a), h + 0.025), 6), 0.013, "rosegold", 6)
	page = craft.slab("Stand desk", (0, 0, 0), (0.42, 0.02, 0.28), paint("bark"), 0.006)
	page.matrix_world = Matrix.Translation((x, y, h + 1.12)) @ Matrix.Rotation(math.radians(-28), 4, "X")
	sheet = craft.slab("Stand page", (0, 0, 0), (0.34, 0.006, 0.22), paint("silk"), 0)
	sheet.matrix_world = Matrix.Translation((x, y + 0.012, h + 1.13)) @ Matrix.Rotation(math.radians(-28), 4, "X")
	rng = random.Random(11)
	for s in (-1, 1):
		cx, cy = s * 2.05, -0.95
		part("Flower tub", lathe(smooth([(0, 0), (0.15, 0), (0.20, 0.12), (0.18, 0.24), (0.21, 0.28), (0.17, 0.28), (0, 0.24)], 2), 20), paint("skyglaze" if s > 0 else "violetglaze"), loc=(cx, cy, h + 0.015))
		part("Tub ring", torus(0.207, 0.012, 22, 5), paint("rosegold"), loc=(cx, cy, h + 0.285))
		for k in range(16):
			a, r = k * 2.4, 0.035 + 0.011 * k
			px, py, pz = cx + r * math.cos(a), cy + r * math.sin(a), h + 0.44 - r * 0.6 + rng.uniform(-0.03, 0.04)
			tube("Tub stem", [(cx + r * 0.5 * math.cos(a), cy + r * 0.5 * math.sin(a), h + 0.26), (px, py, pz)], 0.007, "leaf", 4)
			color = ("rosedye", "silk", "satin", "amber")[k % 4]
			for q in range(5):
				b = math.tau * q / 5
				dot("Tub petal", (px + 0.026 * math.cos(b), py + 0.026 * math.sin(b), pz + 0.010), 0.020, color, (1, 1, 0.45))
			dot("Tub heart", (px, py, pz + 0.018), 0.012, "brass")


ALL = {f.__name__: f for f in (plaza_chair, plaza_tea, plaza_cards, plaza_scope, plaza_mast, plaza_stage)}
FINE = {"Saucer", "Cup", "Cup rim", "Tea", "Cup ear", "Cushion button", "Foot bead", "Bead thread", "Warmer letters", "Warmer leg", "Kettle knob", "Icing", "Berry", "Tart", "Jam", "Biscuit", "Bun", "Napkin", "Sugar", "Sugar knob",
	"Card", "Card sun", "Card moon", "Card wave", "Card back", "Counter", "Felt letters", "Table stud", "Moon face", "Moon shade", "Scope letters", "Barrel letters", "Tub petal", "Tub heart", "Tub stem", "Drum pin", "Stand foot", "Swag hem", "Cake plate", "Plate rim", "Hook bead", "Mast hook"}


def export(name, out):
	mt.reset()
	random.seed(name)
	ALL[name]()
	bpy.context.view_layer.update()
	objects = [ob for ob in bpy.context.scene.objects if ob.type == "MESH"]
	for ob in objects:
		bpy.context.view_layer.objects.active = ob
		for mod in list(ob.modifiers):
			bpy.ops.object.select_all(action="DESELECT")
			ob.select_set(True)
			bpy.ops.object.modifier_apply(modifier=mod.name)
	fine = [ob for ob in objects if ob.name.split(".")[0] in FINE]
	if fine:
		join(fine, "Fine")
	objects = [ob for ob in bpy.context.scene.objects if ob.type == "MESH"]
	craft.finish(objects)
	craft.write(out / f"{name}.glb")
	print("MADE", name, sum(len(p.vertices) - 2 for o in objects for p in o.data.polygons), "triangles")


if __name__ == "__main__":
	args = sys.argv[sys.argv.index("--") + 1:]
	folder = Path(args[0])
	folder.mkdir(parents=True, exist_ok=True)
	for one in args[1:] or ALL:
		export(one, folder)
