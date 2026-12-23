# The rooms inside the school above the clouds (scripts/world/school_rooms.gd): a gallery, a common room,
# the dormitory she had when she was a girl, and the potions classroom. Built by make_sites.py the way the
# shops are: a room is 8 m wide (x) and 2 * DEEP long, `back` is +Y (Godot -Z). Walls are made in the game.
import math

import make_interiors as mi
from cloud_sites import BANNER, BRONZE, IVORY, IVORY2, TRIM, gothic, star
from make_interiors import (B, C, CREAM, FIRE, GLASS, GOLD, HONEY, IRON, L, LEAF, LEAF2, LILAC, LINEN, MINT, NAVY, OAK, PINK, PLUM, R,
	RED, ROSE, S, T, TAU, TEAL, WALNUT, WARM, case, coat_hooks, crock, flask, full_books, globe, hearth, herbs, home, jar, landscape, light,
	low_shelf, mixed, notice_board, old_chest, pile, pot, prism, put, round_rug, rug, slate_board, spread, terrarium, umbrella_stand, wall)

DEEP = {"school_hall": 6.0, "school_common": 4.0, "school_dorm": 4.0, "school_class": 5.0, "school_kitchen": 4.0, "school_glass": 9.0}
HIGH = 3.6
QUILTS = [("b8a3e3", "f4e8ff"), ("f4b6cf", "fff0f4"), ("a9dcef", "f0faff")]


# ---- what the walls are cut for -------------------------------------------------------------------

def pointed(w, h, wide, high, thick, col):
	"""A slab with a pointed opening in it."""
	out = gothic(w, h)
	for s in (-1, 1):
		side = [(s * abs(x), z) for x, z in out[2:8]]
		pts = [(s * w / 2, 0), (s * wide / 2, 0), (s * wide / 2, high), (0, high)] + side[::-1]
		prism(pts if s > 0 else pts[::-1], thick, col, (0, thick / 2, 0))


def school_window():
	pointed(1.42, 2.40, 1.70, 2.60, 0.26, IVORY)
	pointed(1.30, 2.34, 1.46, 2.46, 0.32, TRIM)
	prism(gothic(1.40, 2.38), 0.01, GLASS, (0, 0.005, 0))
	for x in (-0.35, 0, 0.35):
		B((0.035, 0.05, 2.30 if x == 0 else 1.98), TRIM, (x, 0, 1.17 if x == 0 else 1.0), bev=0)
	for z in (0.62, 1.24, 1.80):
		B((1.36 if z < 1.7 else 0.98, 0.045, 0.035), TRIM, (0, 0, z), bev=0)
	B((1.92, 0.52, 0.09), IVORY2, (0, -0.10, -0.045), bev=0.02)


def school_door():
	pointed(1.46, 2.72, 1.90, 2.90, 0.30, IVORY)
	pointed(1.40, 2.69, 1.62, 2.80, 0.36, "8a5c42")
	star(0.13, 0, -0.19, 2.86)


def leaf(w, h, knob):
	prism(gothic(w, h), 0.10, WALNUT, (0, 0.05, 0))
	n = 5
	for k in range(n):
		x = (k + 0.5) / n * w - w / 2
		B((w / n - 0.025, 0.14, h * (0.70 if k in (0, n - 1) else 0.80)), "8a5c42", (x, 0, h * (0.35 if k in (0, n - 1) else 0.40) + 0.02), bev=0.012)
	for z in (0.45, 1.65):
		B((w * 0.96, 0.17, 0.09), IRON, (0, 0, z), bev=0.01)
	for s in (-1, 1):
		S(0.05, GOLD, (knob, s * 0.12, 1.08), seg=10)


def school_shut_door():
	school_door()
	leaf(1.44, 2.70, 0.52)


def school_great_door():
	pointed(2.60, 3.30, 3.10, 3.55, 0.34, IVORY)
	pointed(2.54, 3.26, 2.80, 3.44, 0.40, TRIM)
	for s in (-1, 1):
		B((1.24, 0.12, 2.35), WALNUT, (s * 0.635, 0, 1.18), bev=0.02)
		for k in range(4):
			B((0.27, 0.16, 2.20), "8a5c42", (s * (0.18 + 0.30 * k), 0, 1.15), bev=0.014)
		for z in (0.5, 1.85):
			B((1.18, 0.19, 0.10), IRON, (s * 0.635, 0, z), bev=0.01)
		T(0.09, 0.016, GOLD, (s * 0.16, -0.12, 1.12), (90, 0, 0), 14)
	prism([(x, z) for x, z in gothic(2.60, 3.30)[2:-1] + [(-1.3, 2.36), (1.3, 2.36)]], 0.06, "c9b6f6*", (0, 0.03, 0))
	star(0.34, 0, -0.10, 2.72)


# ---- furniture ------------------------------------------------------------------------------------

def canopy_bed(quilt, sheet):
	"""Head at the wall, foot toward the room; 1.3 m wide."""
	B((1.30, 2.10, 0.30), WALNUT, (0, -1.10, 0.20), bev=0.03)
	B((1.20, 2.00, 0.20), LINEN, (0, -1.10, 0.42), bev=0.05, seg=2)
	B((1.26, 1.42, 0.10), quilt, (0, -1.42, 0.53), bev=0.04, seg=2)
	B((1.27, 0.22, 0.11), sheet, (0, -0.74, 0.535), bev=0.04, seg=2)
	for k in range(4):
		for j in range(3):
			L([(0, 0), (0.10, 0), (0, 0.012)], sheet, (-0.42 + 0.42 * j, -0.98 - 0.32 * k, 0.58), seg=4, smooth=False)
	S(0.30, "ffffff", (0, -0.36, 0.60), (1.25, 0.62, 0.36), 12)
	prism([(-0.66, 0), (0.66, 0), (0.66, 0.85), (0.36, 1.10), (0, 1.20), (-0.36, 1.10), (-0.66, 0.85)], 0.09, WALNUT, (0, -0.01, 0.1))
	star(0.17, 0, -0.10, 0.98)
	for x in (-0.62, 0.62):
		for y in (-0.07, -2.12):
			C(0.05, 0.04, 2.35, WALNUT, (x, y, 0), seg=10)
			S(0.06, GOLD, (x, y, 2.38), seg=8)
	for x in (-0.62, 0.62):
		B((0.06, 2.12, 0.07), WALNUT, (x, -1.10, 2.28), bev=0.01)
	for y in (-0.07, -2.12):
		B((1.24, 0.06, 0.07), WALNUT, (0, y, 2.28), bev=0.01)
	B((1.30, 2.10, 0.03), quilt, (0, -1.10, 2.33), bev=0.01)
	for y0, y1, n in ((-0.10, -0.50, 5), (-1.80, -2.12, 4)):   # curtains drawn back to the posts
		for s in (-1, 1):
			for k in range(n):
				y = y0 + (y1 - y0) * (k + 0.5) / n
				C(0.050, 0.036, 1.62, quilt if k % 2 else sheet, (s * 0.64, y, 0.66), seg=7)
	for x in range(-3, 4):
		S(0.10, sheet if x % 2 else quilt, (x * 0.20, -2.14, 2.24), (1, 0.35, 0.8), 8)


def desk():
	B((1.15, 0.60, 0.05), OAK, (0, 0, 0.74), bev=0.012)
	for x in (-0.52, 0.52):
		B((0.06, 0.54, 0.72), WALNUT, (x, 0, 0.36), bev=0.01)
	B((1.02, 0.04, 0.16), WALNUT, (0, 0.26, 0.62), bev=0.01)
	for s in (-1, 1):
		B((0.17, 0.23, 0.02), LINEN, (s * 0.09 - 0.1, -0.05, 0.775), (0, s * -3, 0), 0.004)
	C(0.035, 0.03, 0.05, NAVY, (0.30, 0.10, 0.765), seg=8)
	R((0.30, 0.10, 0.80), (0.38, 0.14, 1.02), 0.012, CREAM, 6, 0.002)
	mi.candle(0.44, -0.10, 0.765, 0.12)


def bench_table(brew):
	"""Where two of them brew side by side."""
	B((2.5, 0.72, 0.07), OAK, (0, 0, 0.86), bev=0.016)
	B((2.44, 0.03, 0.05), GOLD, (0, -0.35, 0.80), bev=0.006)
	for x in (-1.15, 1.15):
		B((0.08, 0.62, 0.82), WALNUT, (x, 0, 0.41), bev=0.012)
	B((2.3, 0.05, 0.30), WALNUT, (0, 0.28, 0.60), bev=0.01)
	for s in (-1, 1):
		x = s * 0.62
		L([(0, 0), (0.09, 0.0), (0.155, 0.08), (0.165, 0.16), (0.13, 0.24), (0.15, 0.27), (0.12, 0.27), (0.11, 0.23), (0, 0.225)], "b87a4a", (x, 0.05, 0.90), seg=18)
		C(0.115, 0.115, 0.012, brew[s > 0], (x, 0.05, 1.125), seg=16)
		for k in range(3):
			S(0.018, brew[s > 0], (x + math.cos(k * 2.1) * 0.05, 0.05 + math.sin(k * 2.1) * 0.05, 1.145), seg=6)
		flask(x + 0.32, 0.12, 0.895)
		mi.book(x - 0.34, 0.02, 0.895, 0.03, 0.20, 0.26, (RED, TEAL)[s > 0])


def loose_panel():
	"""A bit of wainscot that has never sat quite straight."""
	B((0.62, 0.05, 0.56), "7a5a9a", (0, -0.03, 0.34), (0, 2.5, 0), 0.012)
	B((0.44, 0.02, 0.38), "8f70b0", (0, -0.06, 0.34), (0, 2.5, 0), 0.01)
	for x, z in ((-0.26, 0.10), (0.25, 0.58)):
		S(0.014, GOLD, (x, -0.06, z), seg=6)


def names():
	"""Everybody who ever slept here, cut into one board."""
	B((1.24, 0.05, 1.02), OAK, (0, -0.025, 0), bev=0.02)
	B((1.10, 0.02, 0.88), "d9b27a", (0, -0.05, 0), bev=0.004)
	r = mi.rng
	for col in range(2):
		for k in range(8):
			z = 0.36 - k * 0.10
			w = r.uniform(0.24, 0.40)
			x0 = -0.48 + col * 0.54
			n = int(w / 0.045)
			for j in range(n):
				B((0.022, 0.006, r.choice([0.034, 0.050, 0.046])), "6a4530", (x0 + j * 0.045, -0.062, z), (0, r.uniform(-14, 14), 0), 0)
			if (col, k) == (1, 5):   # one of them has a line through it
				B((w + 0.08, 0.010, 0.016), "3a2418", (x0 + w / 2 - 0.02, -0.066, z), (0, -3, 0), 0)
	star(0.07, 0, -0.06, 0.455)


def brooms():
	B((1.7, 0.06, 0.12), WALNUT, (0, -0.03, 1.55), bev=0.015)
	for k in range(5):
		x = -0.66 + 0.33 * k
		R((x, -0.02, 1.55), (x, -0.16, 1.58), 0.012, GOLD)
		R((x, -0.12, 0.50), (x + 0.02, -0.12, 1.95), 0.018, ("8a5a3c", "a0704a", WALNUT)[k % 3], 7)
		L([(0, 0), (0.075, 0.02), (0.085, 0.16), (0.035, 0.42), (0, 0.42)], ("c9984d", "b98a45", "d6a860")[k % 3], (x, -0.12, 0.12), seg=9)
		T(0.040, 0.010, (LILAC, PINK, TEAL, HONEY, ROSE)[k], (x, -0.12, 0.50), seg=10)


def portrait(coat, hair):
	mi.frame(0.62, 0.80, "4b3a62", GOLD)
	prism([(-0.20, -0.33), (0.20, -0.33), (0.13, -0.10), (-0.13, -0.10)], 0.012, coat, (0, -0.045, 0))
	C(0.085, 0.085, 0.014, "f0d2bc", (0, -0.045, 0.02), (90, 0, 0), 16)
	prism([(-0.10, 0.02), (0.10, 0.02), (0.085, 0.10), (-0.085, 0.10)], 0.018, hair, (0, -0.048, 0))
	prism([(-0.19, 0.095), (0.19, 0.095), (0.05, 0.125), (0.02, 0.31), (-0.05, 0.125)], 0.024, coat, (0, -0.050, 0))


def pennant(w=0.8, h=1.7):
	tail = h * 0.16
	for g, d, col in ((0, 0.03, TRIM), (0.05, 0.05, BANNER)):
		prism([(-w / 2 + g, -g), (w / 2 - g, -g), (w / 2 - g, -h + tail + g * 0.4), (0, -h + g * 1.5), (-w / 2 + g, -h + tail + g * 0.4)][::-1], d, col)
	star(w * 0.34, 0, -0.06, -h * 0.42)
	R((-w / 2 - 0.08, -0.03, 0.02), (w / 2 + 0.08, -0.03, 0.02), 0.022, BRONZE, 6)


def beams(half, n):
	"""Under the ceiling."""
	for k in range(n):
		y = (k + 1) * half * 2 / (n + 1) - half
		put(lambda: B((7.8, 0.20, 0.22), WALNUT, (0, 0, HIGH - 0.11), bev=0.02), y=y, solid=False)
		for s in (-1, 1):
			put(lambda: R((s * 3.88, 0, HIGH - 0.75), (s * 3.25, 0, HIGH - 0.18), 0.07, WALNUT, 6), y=y, solid=False)


# ---- the rooms ------------------------------------------------------------------------------------

def school_hall():
	beams(6, 4)
	put(rug, 1.9, 10.4, "6a4fa8", "3f2f74", TRIM, solid=False)
	for y, a, b in ((-3.2, ("5a4192", "e2e3ea"), ("7a2f55", "5a3a28")), (3.9, ("2f5f66", "b98a45"), ("6b4a8a", "3a2c30"))):
		wall("left", y - 0.6 * (y > 0), portrait, *a, z=1.95)
		wall("right", y - 0.6 * (y > 0), portrait, *b, z=1.95)
	wall("left", -4.6, brooms)
	wall("right", -4.6, coat_hooks, z=1.55)
	put(umbrella_stand, x=3.45, y=-5.4)
	wall("right", -1.7, notice_board, z=1.70, size=0.9)
	put(home("bench"), x=3.50, y=-1.7, yaw=-90)
	wall("left", -1.7, case, 1.7, 1.9, 0.36, 4, mixed(full_books, spread(flask, 0.22)), OAK, WALNUT)
	put(home("bench"), x=-3.45, y=4.3, yaw=90)
	wall("back", -2.0, pennant, z=3.25)
	wall("back", 2.0, pennant, z=3.25)
	for x in (-3.4, 3.4):
		put(lambda: pot(0, 0, 0, "7a5fb8", 3.2, "e9dcff"), x=x, y=5.35)
	put(globe, "7fa9e6", x=3.2, y=3.2, size=1.3)
	for y in (-3.4, 0.0, 3.4):
		put(home("chandelier"), y=y, z=HIGH - 0.22, size=1.15)
	for y in (-3.4, 3.4):
		light(0, y, 2.5, "ffdca8", 7.5, 1.2, True)
	light(0, 0, 2.5, "ffdca8", 6.0, 0.9)


def school_common():
	beams(4, 3)
	wall("back", 0.0, hearth, 2.3)
	put(round_rug, 1.75, "8f76cc", "4a3a7a", TRIM, x=0, y=1.0)
	put(home("sofa", tint={"Lilac": "7a5fb8", "Pink": "f2c6d6"}), x=0.0, y=-0.75, yaw=180)
	put(home("armchair", tint={"Sky": "b0607a", "Pink": "ffd8c0"}), x=-1.95, y=1.05, yaw=62)
	put(home("armchair", tint={"Sky": "5f8a7a", "Pink": "e6f0c8"}), x=1.95, y=1.15, yaw=-62)
	put(home("coffee_table"), x=0, y=0.75, yaw=0)
	put(lambda: [mi.mug(0.22, 0.08, 0), mi.mug(-0.26, -0.06, 0), mi.plate(0, 0, 0), S(0.03, "c98a4a", (0.02, 0.01, 0.03)), S(0.03, "c98a4a", (-0.03, -0.02, 0.03))], x=0, y=0.75, z=0.45)
	wall("back", -2.75, case, 1.9, 2.5, 0.36, 6, full_books, OAK, WALNUT)
	wall("back", 2.75, case, 1.9, 2.5, 0.36, 6, mixed(full_books, spread(crock, 0.24), full_books), OAK, WALNUT)
	put(mi.round_table, "c9b6f2", 0.55, 0.74, x=2.55, y=-2.35)
	mi.seats("x", 2.55, -2.35, 3, 0.88, 0.6)
	put(pile, 5, x=2.45, y=-2.25, z=0.75)
	put(lambda: mi.candle(0, 0, 0, 0.14), x=2.80, y=-2.45, z=0.75)
	put(mi.long_bench, 2.1, x=-2.0, y=-3.45, yaw=180)
	put(lambda: [S(0.17, c, (x, 0, 0.12), (1.1, 0.55, 1), 10) for x, c in ((-0.6, PINK), (0.1, LILAC), (0.7, HONEY))], x=-2.0, y=-3.56, z=0.46)
	put(home("plant"), x=-3.45, y=-1.9, size=1.8)
	put(home("floor_lamp"), x=-3.4, y=1.9)
	put(pile, 7, x=3.4, y=1.75, size=1.15)
	wall("left", -2.4, landscape, 0.9, 0.62, "cfe0ff", "e9e2f6", z=1.9)
	put(home("chandelier"), y=-1.4, z=HIGH - 0.22, size=1.1)
	light(0, 2.9, 0.9, "ff9a4d", 6.5, 1.7, True)
	light(0, -1.4, 2.4, "ffdca8", 7.0, 1.2, True)


def school_dorm():
	beams(4, 3)
	for k, x in enumerate((-2.85, -0.35, 2.15)):
		wall("back", x, canopy_bed, *QUILTS[k])
		put(old_chest, x=x, y=1.35, size=0.72, yaw=0)
		put(rug, 0.8, 1.3, QUILTS[k][1], QUILTS[k][0], None, x=x + 1.18, y=2.7, solid=False)
	put(lambda: [C(0.22, 0.20, 0.46, OAK, seg=14), C(0.25, 0.25, 0.04, WALNUT, (0, 0, 0.46), seg=14), mi.candle(0.06, 0, 0.50, 0.12), mi.book(-0.10, 0.02, 0.50, 0.03, 0.14, 0.18, RED)], x=-1.6, y=3.45)
	put(lambda: [C(0.22, 0.20, 0.46, OAK, seg=14), C(0.25, 0.25, 0.04, WALNUT, (0, 0, 0.46), seg=14), pot(0, 0, 0.50, PINK, 0.8, "ffffff")], x=0.9, y=3.45)
	wall("left", 0.55, names, z=1.62)
	wall("left", 2.35, loose_panel)
	for x in (-2.0, 1.2):
		put(desk, x=x, y=-3.45, yaw=180)
		put(home("chair"), x=x, y=-2.85, yaw=0)
	wall("right", -2.5, coat_hooks, z=1.55, size=0.85)
	put(umbrella_stand, x=3.4, y=-3.5)
	put(home("plant"), x=-3.45, y=-3.4, size=1.6)
	put(round_rug, 1.15, "f4e8ff", "b8a3e3", "8f76cc", x=-0.3, y=-0.9)
	put(home("chandelier"), x=-0.3, y=-0.9, z=HIGH - 0.22)
	light(-0.3, -0.9, 2.4, "ffdca8", 7.0, 1.2, True)
	light(-1.6, 3.1, 1.0, "ffc98a", 4.0, 0.8, True)


def school_class():
	beams(5, 4)
	wall("back", 0.0, slate_board, 3.6, 1.45, z=1.85)
	put(lambda: B((3.4, 1.5, 0.16), WALNUT, (0, 0, 0.08), bev=0.02), y=4.05)
	put(desk, x=-1.1, y=3.75, z=0.16, solid=True)
	put(mi.cauldron, "ffb3dc*", x=0.9, y=3.85, z=0.16, solid=True)
	brews = (("8fe3ff*", "ffd27a*"), ("c9a8ff*", "9dffc8*"), ("ff9ab8*", "ffe08a*"), ("9dffc8*", "8fe3ff*"))
	for k, (x, y) in enumerate(((-1.75, 1.45), (1.75, 1.45), (-1.75, -0.75), (1.75, -0.75))):
		put(bench_table, brews[k], x=x, y=y)
		for s in (-1, 1):
			put(home("stool", tint={"Lilac": ("7a5fb8", "b0607a")[(k + s) % 2]}), x=x + s * 0.62, y=y - 0.72)
	wall("front", -1.6, case, 3.0, 2.55, 0.36, 5, mixed(spread(jar, 0.17), spread(flask, 0.17), spread(crock, 0.2)), OAK, WALNUT)
	wall("front", 1.9, case, 2.2, 2.55, 0.36, 6, full_books, OAK, WALNUT)
	wall("left", -3.2, slate_board, 1.1, 0.8, z=1.75)
	put(terrarium, x=3.35, y=-3.3, yaw=-90)
	put(globe, "7fa9e6", x=3.25, y=4.2, size=1.2)
	for k in range(5):
		put(herbs, (LEAF, "a487e6", LEAF2, ROSE, HONEY)[k], None, 9, 0.5, x=-3.0 + 1.5 * k, y=-2.35, z=HIGH - 0.22, solid=False)
	for y in (2.4, -1.4):
		put(home("chandelier"), y=y, z=HIGH - 0.22, size=1.1)
		light(0, y, 2.5, "ffdca8", 7.5, 1.2, True)
	light(0.9, 3.7, 1.3, "ffb3dc", 3.0, 0.8, True)


def school_kitchen():
	beams(4, 3)
	wall("back", 0.0, mi.oven)
	wall("left", -1.6, case, 2.2, 2.4, 0.36, 5, mixed(spread(crock, 0.22), spread(jar, 0.17), spread(mi.loaf, 0.40)), OAK, WALNUT)
	wall("left", 1.5, mi.utensils, z=1.55)
	put(mi.counter, 2.3, CREAM, "8f70b0", OAK, x=-2.85, y=1.5, yaw=90)
	put(lambda: [mi.pie(-0.5, 0, 0), mi.cake(0.15, 0, 0, "d9c6f2"), mi.loaf(0.75, 0, 0, "plait")], x=-2.85, y=1.5, z=0.96, yaw=90)
	put(mi.long_table, 3.6, x=0.4, y=-1.6)
	put(mi.long_bench, 3.4, x=0.4, y=-2.4, yaw=180)
	put(mi.long_bench, 3.4, x=0.4, y=-0.8)
	put(mi.sacks, ("a", "b", "c"), x=3.1, y=3.2)
	wall("right", 1.2, mi.bread_rack)
	wall("right", -2.9, old_chest)
	for k in range(5):
		put(herbs, (LEAF, "a487e6", LEAF2, HONEY, "7fae63")[k], None, 9, 0.5, x=-2.6 + 1.3 * k, y=0.35, z=HIGH - 0.22, solid=False)
	put(home("plant"), x=3.4, y=-3.4, size=1.6)
	put(home("chandelier"), x=0.4, y=-1.6, z=HIGH - 0.22, size=1.1)
	light(0, 2.9, 0.9, "ff9a4d", 6.0, 1.6, True)
	light(0.4, -1.6, 2.4, "ffdca8", 7.0, 1.2, True)


# ---- the glasshouse, where weather is grown ----------------------------------------------------------

def glass_room():
	"""Eight metres to the glass, twelve-sided, with its door toward -Y."""
	n, r, h = 12, 8.0, 3.4
	rings = [(0.0, 1.6, 6), (1.6, 3.4, 12), (3.4, 5.2, 20), (5.2, 6.9, 28), (6.9, 8.2, 34)]
	C(8.3, 8.3, 0.03, "a18c8c", seg=48)
	for i, (r0, r1, m) in enumerate(rings):
		for k in range(m):
			a0, a1 = (k + 0.5 * (i % 2)) * TAU / m + 0.012, (k + 1 + 0.5 * (i % 2)) * TAU / m - 0.012
			pts = [(math.cos(a0) * (r0 + .03), math.sin(a0) * (r0 + .03)), (math.cos(a0) * (r1 - .03), math.sin(a0) * (r1 - .03)), (math.cos((a0 + a1) / 2) * (r1 - .03), math.sin((a0 + a1) / 2) * (r1 - .03)),
				(math.cos(a1) * (r1 - .03), math.sin(a1) * (r1 - .03)), (math.cos(a1) * (r0 + .03), math.sin(a1) * (r0 + .03))]
			if r0 == 0:
				pts = pts[1:-1] + [(0, 0)]
			prism([(p, -q) for p, q in pts], 0.03, mi.rng.choice(["d9c6b8", "cfb9ae", "c9aea8", "c2aba9", "ddccbf"]), (0, 0, 0.05), (90, 0, 0))
	curve = [(r * math.cos(t), 3.6 * math.sin(t)) for t in [k * math.pi / 2 / 6 for k in range(6)]] + [(0.9, 3.6)]
	for k in range(n):
		a, b = (k + 0.5) * TAU / n, (k + 1.5) * TAU / n
		c, s = math.cos(a), math.sin(a)
		q = (math.cos(b), math.sin(b))
		front = abs(math.atan2((s + q[1]) / 2, (c + q[0]) / 2) + math.pi / 2) < 0.1
		R((c * r, s * r, 0), (c * r, s * r, h), 0.10, "f6ecd8", 6)
		for (r0, z0), (r1, z1) in zip(curve, curve[1:]):
			R((c * r0, s * r0, h + z0), (c * r1, s * r1, h + z1), 0.075, "f6ecd8", 6)
		for m, z in ((r, h), (curve[2][0], h + curve[2][1]), (curve[4][0], h + curve[4][1])):
			R((c * m, s * m, z), (q[0] * m, q[1] * m, z), 0.06, TRIM, 6)
		if not front:
			mid, yaw = ((c + q[0]) / 2 * r, (s + q[1]) / 2 * r), math.degrees(math.atan2((s + q[1]) / 2, (c + q[0]) / 2)) + 90
			long = math.hypot(q[0] - c, q[1] - s) * r
			B((long, 0.24, 0.62), IVORY, (mid[0], mid[1], 0.31), (0, 0, yaw), 0.02)
			B((long, 0.34, 0.08), TRIM, (mid[0], mid[1], 0.65), (0, 0, yaw), 0.02)
			R((c * r, s * r, 1.95), (q[0] * r, q[1] * r, 1.95), 0.045, TRIM, 6)
	C(1.0, 0.95, 0.5, "f6ecd8", (0, 0, h + 3.5), seg=n)


def school_glass():
	put(glass_room, solid=False)
	for a, bloom in ((200, "f4b6cf"), (232, "c9b6f6"), (-20, "ffd873"), (-52, "f4b6cf"), (150, "ffffff"), (30, "c9b6f6")):   # beds along the glass
		c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
		def bed():
			B((3.2, 1.1, 0.5), WALNUT, (0, 0, 0.25), bev=0.04)
			B((3.0, 0.9, 0.08), "5a4036", (0, 0, 0.50), bev=0.02)
			for k in range(11):
				x, y = -1.35 + 0.27 * k, mi.rng.uniform(-0.25, 0.25)
				t = mi.rng.uniform(0.25, 0.8)
				R((x, y, 0.5), (x, y, 0.5 + t), 0.018, "6f9a57", 5)
				for j in range(3):
					S(0.13, (LEAF, LEAF2, "5f8a4a")[(k + j) % 3], (x + math.cos(j * 2.1) * 0.10, y + math.sin(j * 2.1) * 0.10, 0.55 + t * (0.4 + 0.25 * j)), (1, 0.8, 0.6), 7)
				if k % 2:
					S(0.10, bloom, (x, y, 0.56 + t), (1, 1, 0.8), 9)
					S(0.04, HONEY, (x, y - 0.06, 0.60 + t), seg=6)
		put(bed, x=c * 6.6, y=s * 6.6, yaw=a + 90)
	put(home("bench"), x=-4.4, y=-5.6, yaw=-215)
	for x in (-3, 0, 3):
		put(mi.lantern, GOLD, 0.8, x=x, y=0.5, z=5.9, solid=False)
	light(0, 0, 3.2, "ffe2b0", 10.0, 0.9)


def storm_bed():
	"""A stone basin with a small storm asleep in it."""
	L([(0, 0), (0.95, 0), (1.05, 0.18), (0.92, 0.30), (1.18, 0.62), (1.20, 0.74), (1.02, 0.74), (0.98, 0.60), (0, 0.55)], "b9a9c6", seg=20)
	T(1.11, 0.04, TRIM, (0, 0, 0.74), seg=28)
	r = mi.rng
	for k in range(22):
		a, d = k * 2.4, 0.86 * math.sqrt((k + 0.4) / 22)
		S(r.uniform(0.20, 0.32), ("6f6d9a", "85809f", "5a5a86")[k % 3], (math.cos(a) * d, math.sin(a) * d, 0.74 + 0.22 * (1 - d)), (1.1, 1, 0.72), 9)


def bolt():
	"""A stroke of lightning that has set: four sharp turns of blue-white glass."""
	pts = [(0, 0, 0), (0.09, 0.02, 0.20), (-0.02, 0.0, 0.27), (0.10, -0.02, 0.50), (0.02, 0.0, 0.56), (0.08, 0.01, 0.78)]
	for k, (a, b) in enumerate(zip(pts, pts[1:])):
		R(a, b, 0.050 - 0.008 * k, "bfe6ff*", 5, 0.042 - 0.008 * k)
	R(pts[3], (0.24, 0.02, 0.62), 0.022, "e2f4ff*", 5, 0.004)
	R(pts[1], (-0.12, 0.03, 0.34), 0.020, "e2f4ff*", 5, 0.004)


def weather_pot(col):
	L([(0, 0), (0.42, 0), (0.50, 0.10), (0.44, 0.16), (0.62, 0.50), (0.66, 0.60), (0.56, 0.60), (0.52, 0.50), (0, 0.48)], IVORY, seg=18)
	T(0.60, 0.035, col, (0, 0, 0.42), seg=24)
	star(0.17, 0, -0.60, 0.30, 0, 0.03, col)
	C(0.52, 0.52, 0.03, "5a4036", (0, 0, 0.50), seg=18)


def pot_rain():
	weather_pot("6fa8e0")


def pot_snow():
	weather_pot("e6f2ff")


def pot_sun():
	weather_pot("ffc24d")


def plant_rain():
	"""A fern that wants to be rained on."""
	for k in range(13):
		a = k * 2.4
		lean = 0.35 + 0.35 * (k % 3) / 2
		p = (0, 0, 0)
		for j in range(6):
			t = (j + 1) / 6
			q = (math.cos(a) * lean * 1.3 * t, math.sin(a) * lean * 1.3 * t, 1.0 * math.sin(t * 2.0) * (1.15 - lean))
			R(p, q, 0.022 - 0.002 * j, "5f9a6a", 5)
			for s in (-1, 1):
				S(0.12 - 0.012 * j, ("6fb87a", "8fd090")[j % 2], (q[0] - math.sin(a) * s * 0.08, q[1] + math.cos(a) * s * 0.08, q[2]), (0.9, 0.9, 0.28), 7)
			p = q
	S(0.05, "8fd3ff*", (0.3, -0.2, 0.75), seg=8)


def plant_snow():
	"""A lily that only opens in the cold."""
	for k in range(6):
		a = k * TAU / 6 + 0.3
		h = 0.62 + 0.12 * (k % 3)
		x, y = math.cos(a) * 0.26, math.sin(a) * 0.26
		R((x * 0.3, y * 0.3, 0), (x, y, h), 0.022, "7fae9a", 6)
		for j in range(6):
			b = j * TAU / 6
			S(0.10, ("f6fbff", "d6ecff")[j % 2], (x + math.cos(b) * 0.10, y + math.sin(b) * 0.10, h + 0.05), (1, 1, 1.25), 8)
		S(0.05, "bfe8ff*", (x, y, h + 0.10), seg=8)
	for k in range(8):
		a = k * TAU / 8
		S(0.16, "7fae9a", (math.cos(a) * 0.30, math.sin(a) * 0.30, 0.12), (1.1, 0.9, 0.3), 7)


def plant_sun():
	"""It turns its face to anything warm."""
	for k, (x, y, h) in enumerate(((0, 0, 1.15), (0.26, 0.10, 0.85), (-0.24, -0.06, 0.78))):
		R((x * 0.4, y * 0.4, 0), (x, y, h), 0.028, "7a9a4a", 6)
		for j in range(12):
			b = j * TAU / 12
			S(0.075, ("ffc83c", "ffdd7a")[j % 2], (x + math.cos(b) * 0.17, y - 0.02, h + math.sin(b) * 0.17), (1, 0.4, 1), 7)
		S(0.12, "a8642e", (x, y - 0.03, h), (1, 0.5, 1), 10)
		for s in (-1, 1):
			S(0.14, "8fb85a", (x + s * 0.13, y, h * 0.45), (1.1, 0.8, 0.25), 7)


def small_cloud(cols):
	for k, (x, y, z, r) in enumerate(((0, 0, 0, 0.34), (0.34, 0.02, -0.04, 0.26), (-0.34, -0.02, -0.03, 0.27), (0.16, -0.12, 0.16, 0.25), (-0.15, 0.06, 0.19, 0.24), (0.55, 0, -0.10, 0.17), (-0.56, 0, -0.09, 0.17), (0.02, -0.18, -0.06, 0.24))):
		S(r, cols[k % 2], (x, y, z), (1, 0.9, 0.86), 14)
	for s in (-1, 1):   # they do have faces, if you look
		S(0.034, "3a3458", (s * 0.11, -0.405, 0.0), (0.9, 0.5, 1.3), 8)
		S(0.045, "f7a8bc", (s * 0.20, -0.375, -0.07), (1.2, 0.5, 0.7), 8)


def cloud_rain():
	small_cloud(("9aa6cc", "b4bfdf"))


def cloud_snow():
	small_cloud(("f4faff", "dcecfb"))


def cloud_sun():
	small_cloud(("ffdca0", "ffecc8"))


ROOMS = ("school_glass", "school_hall", "school_common", "school_dorm", "school_class", "school_kitchen")
ALL = (school_window, school_door, school_shut_door, school_great_door, school_hall, school_common, school_dorm, school_class, school_kitchen,
	school_glass, storm_bed, bolt, pot_rain, pot_snow, pot_sun, plant_rain, plant_snow, plant_sun, cloud_rain, cloud_snow, cloud_sun)
