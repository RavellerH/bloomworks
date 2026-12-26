# Small things that belonged to six people a very long time ago (scripts/world/old_things.gd). Each has the same white
# line round it. Lying about in the grass, so a little larger than life.
import math
import make_interiors as mi
from make_interiors import B, C, S, T, R, L, OAK, PINE, WALNUT, GOLD, IRON, COPPER, LINEN
from worn import salt_box, salt_ring, uneven

SALT = "f4f6f2"
OLD = "8f7358"
PEWTER = "9aa0a8"


def old_scoop():
	uneven(L([(0, 0), (0.09, 0), (0.12, 0.03), (0.13, 0.10), (0.115, 0.10), (0.105, 0.04), (0, 0.025)], OLD, (0, 0, 0.0), seg=22), 0.0035, seed=19)
	salt_ring(0.123, 0.055, (0, 0), seed=1)
	R((0.11, 0, 0.07), (0.33, 0, 0.12), 0.017, OLD, 10, 0.021)


def old_stamp():
	C(0.10, 0.10, 0.045, OLD, (0, 0, 0.0), seg=24)
	salt_ring(0.101, 0.026, (0, 0), seed=2)
	uneven(L([(0, 0.045), (0.04, 0.045), (0.028, 0.09), (0.045, 0.14), (0.03, 0.17), (0, 0.175)], WALNUT, seg=16), 0.0035, seed=20)


def old_saltbox():
	B((0.24, 0.18, 0.15), OLD, (0, 0, 0.075), bev=0.008)
	salt_box(0.246, 0.186, 0.062, (0, 0), seed=13)
	B((0.26, 0.20, 0.022), WALNUT, (0, 0.045, 0.195), (28, 0, 0), 0.006)
	uneven(S(0.075, SALT, (0, -0.01, 0.14), (1.2, 0.9, 0.35), 14), 0.0035, seed=21)


def old_oarpin():
	for s in (-1, 1):
		R((s * 0.055, 0, 0.04), (s * 0.085, 0, 0.24), 0.018, IRON, 10, 0.012)
	B((0.24, 0.10, 0.05), OLD, (0, 0, 0.025), bev=0.010)
	salt_box(0.246, 0.106, 0.034, (0, 0), seed=14)
	T(0.045, 0.010, "c9b083", (0, 0, 0.10), (12, 0, 0))


def old_float():
	uneven(S(0.12, "6fa79a", (0, 0, 0.115), seg=20), 0.0035, seed=22)
	salt_ring(0.118, 0.10, (0, 0), seed=3)
	for a in (0, 90):
		T(0.124, 0.007, "b79a6c", (0, 0, 0.115), (90, 0, a), seg=26)
	S(0.022, "b79a6c", (0, 0, 0.243), seg=10)


def old_hook():
	C(0.07, 0.06, 0.02, IRON, (0, 0, 0), seg=18)
	R((0, 0, 0.0), (0, 0, 0.24), 0.013, IRON, 10)
	T(0.045, 0.012, IRON, (0.045, 0, 0.24), (90, 0, 0), seg=18)
	salt_ring(0.0145, 0.12, (0, 0), seed=4)


def old_duck():
	uneven(S(0.10, "d8b45a", (0, 0, 0.09), (1.35, 0.9, 0.8), 18), 0.0035, seed=23)
	uneven(S(0.058, "d8b45a", (0.10, 0, 0.19), seg=16), 0.0035, seed=24)
	B((0.05, 0.035, 0.014), "c97a45", (0.165, 0, 0.185), bev=0.005)
	for s in (-1, 1):
		S(0.008, "4a3a34", (0.135, s * 0.04, 0.205), seg=8)
	R((-0.11, 0, 0.10), (-0.17, 0, 0.16), 0.03, "d8b45a", 10, 0.008)
	salt_ring(0.100, 0.066, (0, 0), squash=(1.32, 0.88), seed=5)


def old_shoe():
	uneven(S(0.07, "a5644a", (0.05, 0, 0.045), (1.45, 0.85, 0.65), 16), 0.0035, seed=25)
	uneven(L([(0.045, 0.03), (0.052, 0.03), (0.050, 0.12), (0.041, 0.12)], "a5644a", (-0.05, 0, 0), seg=16), 0.0035, seed=26)
	B((0.22, 0.095, 0.014), WALNUT, (0.02, 0, 0.007), bev=0.005)
	salt_box(0.224, 0.099, 0.018, (0.02, 0), seed=15)
	S(0.012, GOLD, (0.0, -0.056, 0.075), seg=10)


def old_marble():
	uneven(S(0.085, "7f9fd0", (0, 0, 0.083), seg=22), 0.0035, seed=27)
	salt_ring(0.082, 0.083, (0, 0), rot=(24, 18, 0), seed=6)
	uneven(S(0.045, "4f6ba8", (0.12, 0.06, 0.044), seg=16), 0.0035, seed=28)


def old_clapper():
	R((0, 0, 0.09), (0, 0, 0.34), 0.016, PEWTER, 12)
	uneven(S(0.075, PEWTER, (0, 0, 0.07), (1, 1, 0.95), 18), 0.0035, seed=29)
	salt_ring(0.074, 0.075, (0, 0), seed=7)
	T(0.028, 0.009, PEWTER, (0, 0, 0.36), (90, 0, 0), seg=16)


def old_glove():
	B((0.13, 0.05, 0.13), "7a6a8c", (0, 0, 0.12), bev=0.022, seg=2)
	uneven(L([(0, 0), (0.062, 0), (0.054, 0.05), (0, 0.05)], "9a86ac", (0, 0, 0.012), seg=16, scale=(1.1, 0.6, 1)), 0.0035, seed=30)
	for k in range(4):
		x = -0.048 + k * 0.032
		R((x, 0, 0.17), (x * 1.25, 0, 0.255 - abs(k - 1.4) * 0.018), 0.017, "7a6a8c", 10, 0.013)
	R((0.055, 0, 0.09), (0.115, 0, 0.16), 0.018, "7a6a8c", 10, 0.013)
	salt_box(0.136, 0.056, 0.085, (0, 0), seed=16)


def old_whistle():
	R((-0.10, 0, 0.045), (0.12, 0, 0.045), 0.026, "cbb48a", 14)
	B((0.05, 0.03, 0.016), WALNUT, (0.05, 0, 0.070), (0, 24, 0), 0.003)
	salt_ring(0.028, 0.045, (-0.03, 0), rot=(0, 90, 0), seed=8)
	T(0.028, 0.006, "b06a5c", (-0.11, 0, 0.045), (0, 90, 0), seg=16)


def old_shuttle():
	uneven(S(0.05, OLD, (0, 0, 0.045), (3.4, 1, 0.75), 18), 0.0035, seed=31)
	B((0.16, 0.05, 0.02), WALNUT, (0, 0, 0.076), bev=0.008)
	R((-0.065, 0, 0.09), (0.065, 0, 0.09), 0.020, "c98aa4", 12)
	salt_ring(0.0505, 0.045, (0.10, 0), rot=(0, 90, 0), seed=9)


def old_thimble():
	uneven(L([(0.060, 0), (0.068, 0), (0.068, 0.014), (0.060, 0.02), (0.046, 0.12), (0.030, 0.145), (0, 0.15)], PEWTER, seg=22), 0.0035, seed=32)
	salt_ring(0.056, 0.055, (0, 0), seed=10)
	for r in range(3):
		for k in range(10):
			a = k * math.tau / 10 + r * 0.3
			q = 0.054 - r * 0.004
			S(0.005, "6d737c", (math.cos(a) * q, math.sin(a) * q, 0.078 + r * 0.018), seg=6)


def old_button():
	uneven(L([(0, 0.02), (0.075, 0.02), (0.085, 0.034), (0.105, 0.034), (0.108, 0.015), (0.10, 0), (0, 0)], "b98a5a", seg=28), 0.0035, seed=33)
	salt_ring(0.094, 0.036, (0, 0), seed=11)
	for a in range(4):
		C(0.013, 0.013, 0.003, "5d4030", (0.030 * math.cos(math.pi / 4 + a * math.pi / 2), 0.030 * math.sin(math.pi / 4 + a * math.pi / 2), 0.020), seg=10)


def old_inkwell():
	uneven(L([(0, 0), (0.085, 0), (0.095, 0.02), (0.085, 0.09), (0.045, 0.115), (0.042, 0.14), (0.052, 0.146), (0.036, 0.146), (0.034, 0.12), (0, 0.12)], "4d6a80", seg=22), 0.0035, seed=34)
	salt_ring(0.093, 0.045, (0, 0), seed=12)


def old_pen():
	B((0.30, 0.075, 0.05), OLD, (0, 0, 0.025), bev=0.012, seg=2)
	salt_box(0.306, 0.081, 0.030, (0, 0), seed=17)
	R((-0.12, -0.005, 0.06), (0.13, 0.012, 0.075), 0.008, "e8dcc4", 10, 0.004)
	B((0.11, 0.034, 0.004), "d9c9e4", (-0.07, 0, 0.074), (0, -3, 4), 0.001)


def old_clasp():
	B((0.17, 0.12, 0.014), "7b4b3f", (0, 0, 0.007), bev=0.004)
	salt_box(0.174, 0.012, 0.007, (0, 0.022), seed=18)
	B((0.07, 0.05, 0.022), GOLD, (0.06, 0, 0.016), bev=0.006)
	T(0.020, 0.006, GOLD, (0.06, 0, 0.030), seg=14)
	for k in range(3):
		B((0.13, 0.004, 0.030 + k * 0.006), LINEN, (-0.015, -0.045 + k * 0.012, 0.025), (0, 0, k * 3 - 3), 0)


ALL = (old_scoop, old_stamp, old_saltbox, old_oarpin, old_float, old_hook, old_duck, old_shoe, old_marble, old_clapper, old_glove, old_whistle, old_shuttle, old_thimble, old_button, old_inkwell, old_pen, old_clasp)
