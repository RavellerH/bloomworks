# The long table of Counting Day, on the plaza (scripts/town/count_day.gd): the table with the ledger on it, and what
# everybody puts down, in three lots so that it fills while one watches. Its front is -Y; the top is at 0.78.
import math
import random
import make_interiors as mi
from make_interiors import B, C, S, T, R, L, OAK, PINE, WALNUT, GOLD, IRON, COPPER, LINEN
from worn import uneven

TOP = 0.80
CRUST = "c98a4b"
CLOTH = "8f7fc0"


def count_table():
	for x in (-3.2, -1.07, 1.07, 3.2):
		for s in (-1, 1):
			R((x, s * 0.42, 0), (x, s * 0.30, 0.74), 0.045, OAK, 10, 0.038)
		B((0.07, 0.66, 0.07), OAK, (x, 0, 0.30), bev=0.01)
	B((6.3, 0.07, 0.09), OAK, (0, 0, 0.30), bev=0.01)
	for k in range(4):
		B((7.0, 0.262, 0.05), PINE if k % 2 else "cf9c68", (0, -0.40 + k * 0.267, 0.755), bev=0.010, seg=2)
	B((6.2, 0.44, 0.012), CLOTH, (0, 0, 0.787), bev=0.004)
	for s in (-1, 1):
		B((6.2, 0.022, 0.004), GOLD, (0, s * 0.19, 0.794), bev=0)
	# The ledger, open on its stand, in the middle and towards whoever comes up to it.
	B((0.62, 0.40, 0.03), WALNUT, (0, -0.20, 0.835), (16, 0, 0), 0.008)
	for s in (-1, 1):
		B((0.27, 0.35, 0.030), "f7ead0", (s * 0.137, -0.205, 0.866), (16, s * 3, 0), 0.006)
		rng = random.Random(s + 5)
		for k in range(13):     # a hand that writes small, in words of different lengths
			y = -0.350 + k * 0.0235
			u = -0.108
			while u < 0.100:
				w = min(rng.uniform(0.010, 0.036), 0.106 - u)
				if rng.random() < 0.90 and not (k in (4, 9) and u > 0.0):
					B((w, 0.0032, 0.0012), rng.choice(("5d4a44", "6e5a52", "54423e")), (s * 0.137 + u + w / 2, y, 0.8845 + (y + 0.205) * math.tan(math.radians(16)) - s * (u + w / 2) * math.tan(math.radians(3))), (16, s * 3, rng.uniform(-3, 3)), 0)
				u += w + 0.007
	B((0.022, 0.40, 0.004), "d0628a", (0.02, -0.235, 0.880), (16, 0, 0), 0)
	L([(0, 0), (0.035, 0), (0.040, 0.03), (0.020, 0.05), (0.022, 0.06), (0, 0.06)], "4d6a80", (0.42, -0.20, 0.794), seg=16)
	R((0.42, -0.20, 0.83), (0.50, -0.14, 1.03), 0.004, "efe6d6", 8)
	B((0.05, 0.004, 0.13), "f2e9f7", (0.485, -0.152, 0.985), (14, 24, 20), 0.001)


def count_things_a():
	x = -3.05          # Bramble's loaf, on a cloth
	B((0.34, 0.28, 0.006), LINEN, (x, -0.12, TOP), (0, 0, 9), 0)
	uneven(L([(0, 0), (0.095, 0), (0.118, 0.018), (0.120, 0.045), (0.105, 0.080), (0.070, 0.104), (0.030, 0.113), (0, 0.114)], CRUST, (x, -0.12, TOP + 0.004), seg=40, scale=(1.32, 0.92, 1)), 0.009, 14.0, 2)
	for k in range(4):          # where the knife went, and it opened
		c = x - 0.085 + k * 0.057
		h = 0.108 - 0.020 * abs(k - 1.5) ** 1.5
		uneven(S(0.05, "edc88c", (c, -0.12, TOP + h + 0.010), (0.20, 1.10 - 0.16 * abs(k - 1.5), 0.17), 16), 0.004, 30.0, k)
		uneven(S(0.05, "9a5c2a", (c - 0.013, -0.12, TOP + h + 0.013), (0.10, 1.12 - 0.16 * abs(k - 1.5), 0.14), 14), 0.004, 30.0, k + 5)
	rng = random.Random(3)
	for k in range(26):         # flour, and crumbs
		S(rng.uniform(0.0015, 0.004), "f3dcb2", (x + rng.uniform(-0.15, 0.15), -0.12 + rng.uniform(-0.12, 0.12), TOP + 0.005), (1, 1, 0.5), 5)
	x = -2.55          # Pim's buns
	L([(0, 0), (0.09, 0), (0.15, 0.022), (0.145, 0.026), (0.085, 0.008), (0, 0.008)], "e9eef4", (x, 0.12, TOP), seg=26)
	for k in range(5):
		a = k * math.tau / 5
		uneven(S(0.046, "d99a50", (x + 0.075 * math.cos(a), 0.12 + 0.075 * math.sin(a), TOP + 0.043), (1, 1, 0.78), 18), 0.005, 24.0, k)
		S(0.030, "f1cf8d", (x + 0.075 * math.cos(a), 0.12 + 0.075 * math.sin(a), TOP + 0.062), (1, 1, 0.52), 14)
	S(0.046, "e3a860", (x, 0.12, TOP + 0.085), (1, 1, 0.75), 12)
	x = -2.15          # Juniper's seeds, for two bad years
	for k in range(4):
		B((0.10, 0.015, 0.14), ("9cc98a", "f2c2d0", "f3dc8e", "b9a6df")[k], (x + k * 0.03, -0.20 + k * 0.045, TOP + 0.075), (-16, 0, k * 5 - 8), 0.003)
		S(0.018, ("5f9a57", "d9708f", "d9a441", "7a62b8")[k], (x + k * 0.03, -0.215 + k * 0.045, TOP + 0.085), (1, 0.3, 1), 8)
	x = -1.70          # Sorrel's three bottles
	for k in range(3):
		L([(0, 0), (0.036, 0), (0.042, 0.02), (0.040, 0.07), (0.015, 0.10), (0.015, 0.125), (0, 0.125)], ("88c0a8", "d59ab8", "9ab4dc")[k], (x + (k - 1) * 0.10, 0.10 - 0.05 * (k % 2), TOP), seg=16)
		C(0.014, 0.016, 0.022, PINE, (x + (k - 1) * 0.10, 0.10 - 0.05 * (k % 2), TOP + 0.122), seg=10)
	x = -1.25          # Nettie's mittens, none of them a pair
	for k in range(3):
		a = math.radians(k * 14 - 12)
		wool = ("b8604f", "6b9484", "c39a4a")[k]
		o = (x + (k - 1) * 0.125, -0.16)
		at = lambda u, v: (o[0] + u * math.cos(a) - v * math.sin(a), o[1] + u * math.sin(a) + v * math.cos(a))
		hand = uneven(S(0.05, wool, (*at(0, 0.012), TOP + 0.016), (0.84, 1.42, 0.34), 22), 0.004, 40.0, k)
		hand.rotation_euler.z = a
		thumb = uneven(S(0.022, wool, (*at(0.046, -0.012), TOP + 0.014), (0.78, 1.55, 0.62), 14), 0.003, 40.0, k + 4)
		thumb.rotation_euler.z = a - 0.6
		for j in range(5):      # the ribbed cuff, row by row
			p = at(0, -0.054 - j * 0.0085)
			rib = S(0.036, ("e6dccb", "d9cdb8")[j % 2], (p[0], p[1], TOP + 0.0155), (1.0, 0.16, 0.40), 16)
			rib.rotation_euler.z = a


def count_things_b():
	x = -0.72          # Garrick's hinge
	for s in (-1, 1):
		B((0.13, 0.075, 0.010), IRON, (x + s * 0.075, 0.10, TOP + 0.006), bev=0.002)
		for k in (-1, 1):
			S(0.007, "8b8f98", (x + s * 0.09, 0.10 + k * 0.022, TOP + 0.012), (1, 1, 0.5), 8)
	R((x, 0.058, TOP + 0.010), (x, 0.142, TOP + 0.010), 0.011, "6b6f78", 12)
	x = 0.80           # Fennick's valve, which was a spare
	R((x - 0.09, 0.05, TOP + 0.045), (x + 0.09, 0.05, TOP + 0.045), 0.030, COPPER, 16)
	R((x, 0.05, TOP + 0.045), (x, 0.05, TOP + 0.12), 0.014, COPPER, 12)
	T(0.052, 0.009, "d0564a", (x, 0.05, TOP + 0.125), seg=20)
	for a in (0, 60, 120):
		B((0.10, 0.010, 0.008), "d0564a", (x, 0.05, TOP + 0.125), (0, 0, a), 0)
	x = 1.22           # Amabel's mallet and her level
	R((x - 0.13, -0.20, TOP + 0.022), (x + 0.13, -0.12, TOP + 0.022), 0.014, OAK, 10)
	B((0.075, 0.13, 0.075), PINE, (x + 0.14, -0.117, TOP + 0.038), (0, 0, 17), 0.012, 2)
	B((0.26, 0.036, 0.036), WALNUT, (x, 0.10, TOP + 0.018), (0, 0, -6), 0.005)
	R((x - 0.035, 0.096, TOP + 0.038), (x + 0.035, 0.088, TOP + 0.038), 0.009, "c8e88a", 10)
	x = 1.70           # Rowan's spare gate key, and Barnaby's to the room that's always empty
	T(0.055, 0.007, IRON, (x, -0.06, TOP + 0.008), seg=22)
	for k in range(3):
		a = -0.9 + k * 0.7
		p = (x + 0.055 * math.cos(a), -0.06 + 0.055 * math.sin(a))
		q = (x + 0.19 * math.cos(a), -0.06 + 0.19 * math.sin(a))
		R((p[0], p[1], TOP + 0.012), (q[0], q[1], TOP + 0.012), 0.007, (GOLD, IRON, "b0834a")[k], 8)
		B((0.030, 0.022, 0.008), (GOLD, IRON, "b0834a")[k], (q[0], q[1], TOP + 0.012), (0, 0, math.degrees(a)), 0)


def count_things_c():
	x = 2.15           # Odile's coat, with nobody's name in it
	for k in range(3):
		fold = B((0.30 - k * 0.012, 0.22 - k * 0.01, 0.030), ("4d5b8c", "55649a", "4d5b8c")[k], (x, 0.08, TOP + 0.016 + k * 0.031), (0, 0, k * 2.4 - 2), 0)
		import bpy
		bpy.context.view_layer.objects.active = fold
		for kind, name in (("SUBSURF", "a"),):
			m = fold.modifiers.new(name, kind)
			m.subdivision_type = "SIMPLE"
			m.levels = m.render_levels = 4
			bpy.ops.object.modifier_apply(modifier=name)
		for v in fold.data.vertices:      # thick cloth, folded: round at the fold and sagging a bit between
			edge = max(abs(v.co.x) / 0.15, abs(v.co.y) / 0.11)
			v.co.z *= 1.0 - 0.45 * max(edge - 0.80, 0.0) / 0.2
		uneven(fold, 0.006, 11.0, k)
	for k in range(3):
		S(0.012, GOLD, (x - 0.07 + k * 0.07, -0.02, TOP + 0.105), (1, 1, 0.5), 8)
	x = 2.52           # Orin's chart of the winter's weather
	R((x - 0.02, -0.26, TOP + 0.022), (x + 0.05, 0.02, TOP + 0.022), 0.020, "e9dcc0", 14)
	T(0.021, 0.005, "7a62b8", (x + 0.015, -0.12, TOP + 0.022), (90, 0, 14), seg=14)
	x = 2.70           # Thessaly's old paper, with the seal still on it
	B((0.20, 0.27, 0.004), "ecdcb2", (x, 0.10, TOP + 0.003), (0, 0, -8), 0)
	for k in range(5):
		B((0.13, 0.005, 0.002), "8c705c", (x + 0.005 * k - 0.01, 0.18 - k * 0.030, TOP + 0.006), (0, 0, -8), 0)
	uneven(L([(0, 0), (0.026, 0), (0.027, 0.004), (0.020, 0.008), (0.017, 0.006), (0, 0.006)], "a83c50", (x + 0.03, 0.00, TOP + 0.004), seg=26), 0.005, 40.0, 3)
	x = 3.05           # Marlow's scales, for once with nobody's thumb on them
	C(0.055, 0.045, 0.016, GOLD, (x, -0.10, TOP), seg=18)
	R((x, -0.10, TOP), (x, -0.10, TOP + 0.24), 0.008, GOLD, 10)
	R((x - 0.13, -0.10, TOP + 0.235), (x + 0.13, -0.10, TOP + 0.235), 0.006, GOLD, 8)
	for s in (-1, 1):
		L([(0, 0), (0.05, 0.012), (0.056, 0.02), (0.048, 0.016), (0, 0.006)], GOLD, (x + s * 0.125, -0.10, TOP + 0.10), seg=18)
		for d in (-1, 1):
			R((x + s * 0.125, -0.10, TOP + 0.235), (x + s * 0.125 + d * 0.048, -0.10, TOP + 0.118), 0.002, GOLD, 6)
	x = 3.30           # and a paper boat, from two people who are nine and ten
	B((0.11, 0.045, 0.004), "f7f3ea", (x, 0.18, TOP + 0.012), bev=0)
	for s in (-1, 1):
		B((0.15, 0.004, 0.045), "f7f3ea", (x, 0.18 + s * 0.026, TOP + 0.032), (s * -22, 0, 0), 0)
	B((0.075, 0.004, 0.075), "f2c2d0", (x, 0.18, TOP + 0.055), (0, 45, 0), 0)


def count_lamp():
	C(0.16, 0.12, 0.10, "9a93a6", (0, 0, 0), seg=8)
	R((0, 0, 0.08), (0, 0, 2.5), 0.042, "3f3a52", 12, 0.030)
	for z in (0.5, 1.9):
		T(0.044, 0.012, GOLD, (0, 0, z), seg=16)
	R((0, 0, 2.42), (0.34, 0, 2.62), 0.020, "3f3a52", 10)
	T(0.06, 0.010, GOLD, (0.12, 0, 2.42), (90, 0, 0), seg=18)
	R((0.34, 0, 2.62), (0.34, 0, 2.52), 0.006, GOLD, 6)
	L([(0, 0), (0.07, 0), (0.10, 0.05), (0.10, 0.20), (0.06, 0.26), (0, 0.27)], "ffe2a4", (0.34, 0, 2.25), seg=8)
	for k in range(4):
		a = k * math.pi / 2 + math.pi / 4
		R((0.34 + 0.102 * math.cos(a), 0.102 * math.sin(a), 2.29), (0.34 + 0.102 * math.cos(a), 0.102 * math.sin(a), 2.46), 0.007, "3f3a52", 6)
	C(0.13, 0.02, 0.10, "5c4f96", (0.34, 0, 2.49), seg=8)
	C(0.08, 0.075, 0.03, "3f3a52", (0.34, 0, 2.225), seg=8)
	B((0.22, 0.012, 0.28), "5c4f96", (-0.13, 0, 1.55), bev=0.003)       # the crown's crest: a flower over a wave
	for k in range(5):
		a = k * math.tau / 5 + math.pi / 2
		S(0.028, "f2dfa8", (-0.13 + 0.038 * math.cos(a), -0.008, 1.60 + 0.038 * math.sin(a)), (1, 0.25, 1), 10)
	S(0.018, GOLD, (-0.13, -0.012, 1.60), (1, 0.4, 1), 8)
	for k in range(3):
		B((0.055, 0.004, 0.010), "f2dfa8", (-0.185 + k * 0.055, -0.008, 1.485), (0, 22 if k % 2 else -22, 0), 0)


ALL = (count_table, count_things_a, count_things_b, count_things_c, count_lamp)
