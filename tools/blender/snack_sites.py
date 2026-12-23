# What the witch can call into her hands (scripts/player/spell_wheel.gd). Built by make_sites.py.
import math

from make_interiors import B, BREAD, C, CREAM, CRUST, GOLD, L, LEAF, R, ROSE, S, T, TAU


def mug(col, fill):
	L([(0, 0), (0.040, 0), (0.050, 0.02), (0.052, 0.095), (0.045, 0.095), (0.043, 0.03), (0, 0.03)], col, seg=18)
	C(0.044, 0.044, 0.004, fill, (0, 0, 0.080), seg=18)
	T(0.026, 0.008, col, (0.066, 0, 0.050), (90, 0, 0), 14)
	T(0.050, 0.004, GOLD, (0, 0, 0.092), seg=20)


def plate():
	L([(0, 0), (0.05, 0), (0.095, 0.014), (0.090, 0.018), (0.05, 0.006), (0, 0.006)], CREAM, seg=22)
	T(0.092, 0.003, GOLD, (0, 0, 0.016), seg=24)


def snack_cocoa():
	mug("f4b6cf", "6b432e")
	for k in range(4):
		a = k * TAU / 4 + 0.4
		B((0.020, 0.020, 0.014), "fff8ee", (math.cos(a) * 0.020, math.sin(a) * 0.020, 0.090), (0, 0, k * 25), 0.005)


def snack_tea():
	mug("b9dcd6", "d9a05a")
	S(0.012, "ff9cc6", (0.012, 0.008, 0.086), (1.4, 1, 0.3), 7)
	S(0.010, "fff0f4", (-0.016, -0.010, 0.086), (1.3, 1, 0.3), 7)


def snack_soup():
	L([(0, 0), (0.035, 0), (0.075, 0.035), (0.082, 0.062), (0.075, 0.062), (0.060, 0.030), (0, 0.020)], "a8574a", seg=20)
	C(0.072, 0.072, 0.004, "e8944a", (0, 0, 0.050), seg=20)
	for k in range(5):
		S(0.009, LEAF if k % 2 else "fff0d8", (math.cos(k * 2.4) * 0.035, math.sin(k * 2.4) * 0.035, 0.055), (1.2, 1.2, 0.5), 6)
	R((0.03, 0, 0.05), (0.105, 0, 0.115), 0.005, GOLD, 6)


def snack_cake():
	plate()
	for k, col in enumerate(("f6d9a8", "fff4e0", "f6d9a8")):
		C(0.052 - 0.002 * k, 0.050 - 0.002 * k, 0.022, col, (0, 0, 0.010 + 0.021 * k), seg=18)
	L([(0, 0), (0.050, 0), (0.046, 0.016), (0, 0.020)], "ffc4dc", (0, 0, 0.073), seg=18)
	S(0.016, "d8344f", (0, 0, 0.100), (1, 1, 1.15), 9)
	S(0.008, LEAF, (0, 0, 0.116), (1.8, 1.8, 0.4), 6)


def snack_tart():
	plate()
	L([(0, 0), (0.044, 0), (0.060, 0.026), (0.052, 0.026), (0, 0.016)], CRUST, (0, 0, 0.010), seg=14, smooth=False)
	C(0.050, 0.050, 0.005, "fff0b8", (0, 0, 0.028), seg=16)
	for k in range(7):
		a, r = (k * TAU / 6, 0.030) if k < 6 else (0, 0)
		S(0.014, ["7a5fd0", "d8344f"][k % 2], (math.cos(a) * r, math.sin(a) * r, 0.042), seg=8)


def snack_bun():
	plate()
	S(0.055, BREAD, (0, 0, 0.042), (1, 1, 0.66), 14)
	T(0.024, 0.005, "fff8ee", (0, 0, 0.076), seg=14)
	S(0.010, ROSE, (0, 0, 0.080), seg=7)


ALL = (snack_cocoa, snack_tea, snack_soup, snack_cake, snack_tart, snack_bun)
