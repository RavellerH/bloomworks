# Builds assets/characters/hats/{toque,beret,top_hat,straw_hat,bonnet,flower_crown}.glb:
# one role hat per townsperson, so the shared VRoid body reads as different people.
# Run: blender -b --python tools/blender/make_npc_hats.py
# Same convention as the witch hat: origin where the hat sits on the head, front is Blender -Y.
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bpy  # noqa: E402
from make_machines import cyl, lathe, material, part, reset, sphere, torus  # noqa: E402

OUT = Path(__file__).resolve().parents[2] / "assets" / "characters" / "hats"


def export(name):
	OUT.mkdir(parents=True, exist_ok=True)
	path = OUT / f"{name}.glb"
	bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", export_apply=True, export_yup=True)
	print("WROTE", path)


def toque():
	reset()
	white = material("Main", "fffdf8")
	part("Band", cyl(0.125, 0.13, 0.09), white)
	puff = [(0, 0.08), (0.12, 0.08), (0.17, 0.14), (0.19, 0.22), (0.17, 0.29), (0.1, 0.32), (0, 0.33)]
	part("Puff", lathe(puff, 24), white)
	for k in range(6):
		a = 2 * math.pi * k / 6
		part("Pleat", sphere(0.07, 10), white, loc=(0.13 * math.cos(a), 0.13 * math.sin(a), 0.26))
	export("toque")


def beret():
	reset()
	main = material("Main", "c2185b")
	part("Beret", sphere(0.16, 24), main, loc=(0.02, 0, 0.04), scale=(1.0, 1.0, 0.32), rot=(0, 12, 0))
	part("Rim", torus(0.12, 0.018, 24, 8), main, loc=(0, 0, 0.01))
	part("Stem", cyl(0.012, 0.008, 0.04, 8), main, loc=(0.03, 0, 0.09))
	export("beret")


def top_hat():
	reset()
	main = material("Main", "2b2238")
	band = material("Trim", "ffd56b", roughness=0.4)
	part("Brim", cyl(0.2, 0.2, 0.012, 32), main, scale=(1.0, 0.85, 1.0))
	part("Crown", cyl(0.115, 0.125, 0.24, 32), main, loc=(0, 0, 0.01))
	part("Band", cyl(0.118, 0.118, 0.04, 32), band, loc=(0, 0, 0.02))
	export("top_hat")


def straw_hat():
	reset()
	straw = material("Main", "f2d48a")
	ribbon = material("Trim", "6fb7ff")
	part("Brim", lathe([(0.12, 0.0), (0.3, -0.03), (0.31, -0.02), (0.12, 0.01)], 40), straw)
	part("Crown", lathe([(0, 0.11), (0.1, 0.11), (0.13, 0.06), (0.13, 0.0), (0, 0.0)], 32), straw)
	part("Ribbon", cyl(0.133, 0.133, 0.035, 32), ribbon, loc=(0, 0, 0.01))
	part("Bow", sphere(0.035, 10), ribbon, loc=(0.09, 0.1, 0.03), scale=(1.4, 0.6, 1.0))
	export("straw_hat")


def bonnet():
	reset()
	main = material("Main", "ffd1e6")
	trim = material("Trim", "fffaf0")
	hood = [(0, 0.18), (0.08, 0.17), (0.13, 0.12), (0.15, 0.04), (0.15, -0.06), (0.14, -0.06),
		(0.14, 0.04), (0.12, 0.11), (0.07, 0.16), (0, 0.17)]
	part("Hood", lathe(hood, 32), main, loc=(0, 0.04, 0), rot=(-35, 0, 0))
	part("Frill", torus(0.15, 0.02, 32, 8), trim, loc=(0, -0.01, 0.0), rot=(55, 0, 0))
	for side in (-1, 1):
		part("Bow", sphere(0.04, 10), trim, loc=(side * 0.12, -0.05, -0.12), scale=(1.4, 0.6, 1.0))
	export("bonnet")


def flower_crown():
	reset()
	leaf = material("Main", "7fcf6a")
	petals = [material("Petal1", "ff9cc6"), material("Petal2", "fff4c2"), material("Petal3", "c9b6ff")]
	centre = material("Centre", "ffd56b")
	part("Vine", torus(0.13, 0.014, 32, 8), leaf)
	for k in range(9):
		a = 2 * math.pi * k / 9
		x, y = 0.13 * math.cos(a), 0.13 * math.sin(a)
		part("Flower", sphere(0.032, 10), petals[k % 3], loc=(x, y, 0.012), scale=(1, 1, 0.55))
		part("Centre", sphere(0.012, 8), centre, loc=(x, y, 0.03))
	export("flower_crown")


toque()
beret()
top_hat()
straw_hat()
bonnet()
flower_crown()
