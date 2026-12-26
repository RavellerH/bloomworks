# blender -b --python-exit-code 1 --python tools/blender/make_factory_expansion.py -- --preview
# One 2 m cell per machine. Floor-centered origin; Blender +Y is the Godot -Z output.
import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import craft
from craft import course, slab, soften, staves
from make_machines import cyl, gem, lathe, part, sphere, torus
from make_mine_kit import box, material


ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "machines"
COLORS = {
	"cedar": "a56c54", "ink": "503e59", "cream": "fff0d5", "brass": "e0ad6a",
	"velvet": "8d6fc0", "slate": "9984a1", "rose": "d58eaa", "mint": "a5d6b9", "violet": "9078b9",
	"copper": "c07b5c", "blue": "8bb8d9", "moss": "729674", "fire": "ffab69",
	"water": "a9e9f2", "magic": "e5baff", "pink": "f7acce", "spark": "fff1ac",
	"flag": "d9cfc4", "brick": "b9765c", "iron": "a9a6b8", "straw": "dcb068", "yarn": "f3e4cf", "soot": "2c2433",
}
# What a machine is fed with comes in at the back and goes out at the front; "left" is for leftovers.
PORTS = {name: "in out" for name in ("spinning_wheel", "carpenter_bench", "loom", "dye_vat", "grand_alembic", "jarring_table",
	"whisking_basin", "comet_carousel", "aether_sieve", "transmutation_mirror", "enchanting_altar", "kiln", "ember_hearth")}
PORTS.update({name: "out" for name in ("crystal_chipper", "dew_collector", "cloud_spinner", "beehive", "mushroom_ring")})
# Built with their faces toward Blender -Y: turned round, so that a machine looks the way its things go.
TURNED = {"kiln", "ember_hearth", "spinning_wheel", "carpenter_bench", "loom", "dye_vat", "jarring_table", "whisking_basin",
	"transmutation_mirror", "beehive", "big_trunk", "rain_barrel", "cistern"}


def paint(color):
	return material(color, COLORS[color], 0.42 if color in ("fire", "water", "magic", "pink", "spark") else 0.0)


def block(name, pos, size, color, bevel=0.035, yaw=0):
	return slab(name, pos, size, paint(color), min(bevel, min(size) * 0.3), (0, 0, yaw))


def disk(name, pos, r, height, color, front=False, top=None, sides=24):
	sides = 32 if sides == 24 else sides
	return soften(part(name, cyl(r, r if top is None else top, height, sides), paint(color),
		loc=pos, rot=(90, 0, 0) if front else (0, 0, 0)), min(0.014, height * 0.3))


def ring(name, pos, r, width, color, front=False):
	return part(name, torus(r, width, 36, 10), paint(color), loc=pos,
		rot=(90, 0, 0) if front else (0, 0, 0))


def hoop(name, z, r, wide, color, at=(0, 0)):
	"""A flat band round a barrel or a boiler, with rivets."""
	soften(part(name, lathe([(r - 0.03, z - wide / 2), (r + 0.014, z - wide / 2), (r + 0.014, z + wide / 2), (r - 0.03, z + wide / 2)], 36), paint(color), loc=(at[0], at[1], 0)), 0.005, 1)
	for k in range(8):
		a = math.tau * k / 8
		part("Rivet", sphere(0.016, 8), paint(color), loc=(at[0] + (r + 0.014) * math.cos(a), at[1] + (r + 0.014) * math.sin(a), z))


def rod(name, start, end, radius, color):
	axis = Vector(end) - Vector(start)
	obj = soften(part(name, cyl(radius, radius, axis.length, 14), paint(color), loc=start), min(0.008, radius * 0.3), 1)
	obj.rotation_mode = "QUATERNION"
	obj.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(axis.normalized())
	return obj


def jewel(pos, r, h, color="magic", tilt=0):
	return gem("Crystal", r, h, paint(color), loc=pos, rot=(0, tilt, 0))


def ball(name, pos, r, color, scale=(1, 1, 1)):
	return part(name, sphere(r, 20), paint(color), loc=pos, scale=scale)


def join_rotor(rotor, pieces):
	bpy.ops.object.select_all(action="DESELECT")
	for piece in [rotor, *pieces]:
		piece.select_set(True)
	bpy.context.view_layer.objects.active = rotor
	bpy.ops.object.join()


def trim_plinth(w=1.5, d=1.24, color="slate"):
	"""A low footing: a round of dressed stones, and flagstones laid inside them."""
	edge = 0.15
	for side, (long, deep) in enumerate(((w, d), (d, w), (w, d), (d, w))):
		count = max(3, round(long / 0.42))
		cuts = [0.0]
		for k in range(1, count):
			cuts.append(k / count + 0.035 * math.sin(k * 7.3 + side * 2.1 + w * 5))
		cuts.append(1.0)
		for a, b in zip(cuts, cuts[1:]):
			mid = -long / 2 + (a + b) / 2 * (long - edge)
			x, y = mid, -deep / 2 + edge / 2
			for _ in range(side):
				x, y = -y, x
			high = 0.2 + 0.012 * math.sin(mid * 31 + side)
			size = ((b - a) * (long - edge) - 0.014, edge, high)
			block("Kerb", (x, y, high / 2), size if side % 2 == 0 else (size[1], size[0], size[2]), color, 0.02)
	n, m = (3, 2) if w > 1.4 else (2, 2)
	fw, fd = (w - 2 * edge) / n, (d - 2 * edge) / m
	for i in range(n):
		for j in range(m):
			block("Flagstone", (-w / 2 + edge + fw * (i + 0.5), -d / 2 + edge + fd * (j + 0.5), 0.105 + 0.006 * math.sin(i * 5 + j * 3)), (fw - 0.013, fd - 0.013, 0.21), "flag", 0.014)


def table(w=1.55, d=0.98, h=0.73, color="cedar"):
	"""A joiner's table: turned legs, rails between them, and a top of separate boards."""
	leg = [(0, 0.10), (0.052, 0.10), (0.056, 0.16), (0.075, 0.19), (0.056, 0.22), (0.075, h * 0.55), (0.062, h * 0.72), (0.082, h * 0.75), (0.082, h - 0.09), (0, h - 0.09)]
	for x in (-w / 2 + 0.14, w / 2 - 0.14):
		for y in (-d / 2 + 0.14, d / 2 - 0.14):
			soften(part("Turned leg", lathe(leg, 16), paint("ink"), loc=(x, y, 0)), 0)
			soften(part("Brass shoe", lathe([(0, 0), (0.09, 0), (0.09, 0.05), (0.062, 0.12), (0, 0.12)], 16), paint("brass"), loc=(x, y, 0)), 0.006, 1)
	for y in (-d / 2 + 0.14, d / 2 - 0.14):
		block("Rail", (0, y, h - 0.14), (w - 0.32, 0.05, 0.13), "ink", 0.01)
	for x in (-w / 2 + 0.14, w / 2 - 0.14):
		block("Rail", (x, 0, h - 0.14), (0.05, d - 0.32, 0.13), "ink", 0.01)
		block("Stretcher", (x, 0, 0.27), (0.055, d - 0.3, 0.055), "ink", 0.01)
	count = 5
	for k in range(count):
		block("Board", (0, -d / 2 + d * (k + 0.5) / count, h), (w - 0.2, d / count - 0.009, 0.13 + 0.006 * (k % 2)), color, 0.012)
	for x in (-w / 2 + 0.05, w / 2 - 0.05):
		block("Breadboard end", (x, 0, h), (0.095, d + 0.02, 0.15), color, 0.014)
		for y in (-d * 0.33, 0, d * 0.33):
			part("Peg", sphere(0.018, 8), paint("ink"), loc=(x, y, h + 0.072), scale=(1, 1, 0.4))
	return h + 0.08


def bowl(pos, r, color, contents):
	x, y, z = pos
	soften(part("Basin body", lathe([(0, 0), (r * 0.45, 0), (r * 0.5, 0.03), (r * 0.74, 0.08), (r * 0.93, 0.18), (r, 0.30), (r * 0.94, 0.31), (r * 0.86, 0.2), (0, 0.16)], 36), paint(color), loc=pos), 0)
	ring("Basin lip", (x, y, z + 0.3), r * 0.97, 0.03, "brass")
	part("Basin contents", lathe([(0, 0), (r * 0.91, 0), (r * 0.91, 0.01), (0, 0.012)], 32), paint(contents), loc=(x, y, z + 0.265))


def bottle(pos, color, size=1):
	profile = [(0, 0), (0.10, 0), (0.125, 0.03), (0.13, 0.08), (0.12, 0.15), (0.07, 0.21), (0.052, 0.24), (0.05, 0.30), (0.065, 0.305), (0.065, 0.325), (0, 0.325)]
	part("Potion glass", lathe(profile, 18), paint(color), loc=pos, scale=(size,) * 3)
	x, y, z = pos
	disk("Cork", (x, y, z + 0.31 * size), 0.042 * size, 0.065 * size, "cedar", sides=12)


def crystal_chipper():
	trim_plinth(color="ink")
	for x in (-0.59, 0.59):
		block("Drill standard", (x, 0.15, 0.82), (0.19, 0.30, 1.25), "cedar")
		block("Joint plate", (x, 0.12, 1.34), (0.27, 0.42, 0.22), "brass")
	block("Crossbeam", (0, 0.11, 1.34), (1.21, 0.33, 0.24), "violet")
	disk("Hammer housing", (0, 0.05, 0.91), 0.26, 0.39, "ink", top=0.23)
	for z in (0.98, 1.17):
		ring("Tool collar", (0, 0.05, z), 0.25, 0.036, "brass")
	disk("Chisel", (0, 0.05, 0.61), 0.05, 0.31, "cream", top=0.16, sides=8)
	for x, y, tilt in ((0, 0.05, 12), (-0.24, -0.17, -22), (0.22, -0.16, 27)):
		jewel((x, y, 0.24), 0.12, 0.35, "pink", tilt)
	block("Output chute", (0, 0.57, 0.27), (0.43, 0.61, 0.13), "brass")


def dew_collector():
	trim_plinth(color="mint")
	disk("Pedestal", (0, 0, 0.22), 0.36, 0.49, "blue", top=0.22)
	bowl((0, 0, 0.61), 0.66, "cream", "water")
	for x in (-0.56, 0.56):
		rod("Collector arm", (x, 0, 0.85), (0.42 * (1 if x > 0 else -1), 0.02, 1.22), 0.035, "brass")
	ring("SpinDewHalo", (0, 0.01, 1.21), 0.43, 0.027, "brass")
	jewel((0, 0, 0.98), 0.12, 0.45, "water")


def cloud_spinner():
	trim_plinth(color="blue")
	for x in (-0.43, 0.43):
		rod("Cloud cradle", (x, 0, 0.23), (x * 1.28, 0, 1.0), 0.075, "cedar")
		for z in (0.37, 0.86):
			ball("Brass fitting", (x, 0, z), 0.1, "brass")
	disk("Rotor spine", (0, 0, 0.35), 0.11, 0.88, "brass")
	for x, y, z, r in ((-0.15, 0.17, 1.02, 0.2), (0.2, 0.2, 1.0, 0.19), (0.2, -0.17, 0.98, 0.18), (0, 0, 1.19, 0.32), (-0.31, -0.04, 1.08, 0.25), (0.29, 0.06, 1.10, 0.24), (0.06, -0.2, 1.07, 0.26)):
		ball("Cloud tuft", (x, y, z), r, "yarn")
	ring("SpinCloudRotor", (0, 0, 0.84), 0.49, 0.045, "violet")
	ring("Winding spool", (0, 0, 0.55), 0.24, 0.07, "water")


def beehive():
	trim_plinth(1.28, 1.12, "moss")
	for i, radius in enumerate((0.42, 0.55, 0.59, 0.55, 0.46, 0.31)):
		ring("Coiled straw", (0, 0, 0.41 + 0.15 * i), radius - 0.08, 0.09, "straw")
	disk("Hive inner shell", (0, 0, 0.25), 0.4, 0.96, "straw", top=0.2)
	disk("Honey door surround", (0, -0.53, 0.62), 0.21, 0.07, "cream", front=True, sides=6)
	disk("Honey door", (0, -0.604, 0.62), 0.14, 0.025, "ink", front=True, sides=6)
	block("Landing tray", (0, -0.61, 0.45), (0.53, 0.34, 0.09), "cedar")
	for x in (-0.3, 0.3):
		jewel((x, -0.59, 0.24), 0.07, 0.16, "spark")


def mushroom_ring():
	trim_plinth(1.55, 1.45, "moss")
	for i, radius in enumerate((0.22, 0.3, 0.2, 0.29, 0.24)):
		a = math.tau * i / 5
		x, y = 0.45 * math.cos(a), 0.43 * math.sin(a)
		z = 0.50 + radius
		disk("Pale stem", (x, y, 0.23), 0.07, z - 0.20, "cream", top=0.044, sides=10)
		ball("Mint cap", (x, y, z), radius, "mint" if i % 2 else "violet", (1, 1, 0.45))
		for dx, dy in ((0.03, -0.07), (-0.07, 0.05), (0.09, 0.06)):
			ball("Cap spot", (x + dx, y + dy, z + radius * 0.40), 0.035, "spark", (1, 1, 0.38))
	jewel((0, 0, 0.30), 0.14, 0.38, "water")


def ribbon_merger():
	# Back and side lanes feed the gold splitter-shaped junction and forward output.
	block("Rail bed", (0, 0, 0.27), (0.66, 2.0, 0.14), "cedar")
	block("Magic ribbon", (0, 0, 0.36), (0.56, 1.99, 0.07), "pink")
	for side in (-1, 1):
		block("Side rail bed", (side * 0.665, 0, 0.27), (0.67, 0.66, 0.14), "cedar")
		block("Side magic ribbon", (side * 0.64, 0, 0.36), (0.72, 0.56, 0.07), "water")
	for a in (0, math.pi / 2, math.pi, math.pi * 1.5):
		for side in (-1, 1):
			x = 0.39 * math.cos(a) + 0.78 * math.sin(a) * side
			y = 0.39 * math.sin(a) - 0.78 * math.cos(a) * side
			block("Braced support", (x, y, 0.15), (0.12, 0.12, 0.30), "ink", 0.018)
		for side in (-1, 1):
			x = 0.70 * math.cos(a) - 0.08 * math.sin(a) * side
			y = 0.70 * math.sin(a) + 0.08 * math.cos(a) * side
			block("Flow rune", (x, y, 0.402), (0.19, 0.028, 0.018), "cream", 0.005, a + side * (-0.7 if a == math.pi / 2 else 0.7))
	disk("Junction", (0, 0, 0.39), 0.33, 0.10, "brass", sides=12)
	ring("SpinJunctionSeal", (0, 0, 0.50), 0.18, 0.027, "spark")


def furnace(hearth=False):
	trim_plinth(1.63, 1.44, "ink" if hearth else "slate")
	body = "slate" if hearth else "brick"
	door = lambda a: abs(math.remainder(a + math.pi / 2, math.tau)) < 0.42
	disk("Inside", (0, 0.04, 0.2), 0.54, 0.7, "soot")
	for k in range(5):
		course("Brick", 0.21 + 0.13 * k, 0.13, 0.575, 15, paint(body), 0.5 * (k % 2), y=0.04, skip=door if 1 <= k <= 3 else None)
	for k, (r, lean) in enumerate(((0.545, 0.18), (0.475, 0.55), (0.37, 0.9), (0.24, 1.2))):
		course("Dome brick", 0.86 + (0, 0.115, 0.205, 0.262)[k], 0.13, r, (15, 13, 10, 7)[k], paint(body), 0.5 * (k % 2), 0.13, y=0.04, lean=lean)
	part("Dome lining", lathe([(0.54, 0), (0.5, 0.1), (0.41, 0.22), (0.26, 0.32), (0, 0.37)], 24), paint("soot"), loc=(0, 0.04, 0.86))
	for z in (0.335, 0.87):
		hoop("Iron band", z, 0.652, 0.045, "brass" if hearth else "copper", (0, 0.04))
	if hearth:
		for x in (-0.36, 0.36):
			disk("Flue stack", (x, 0.2, 0.95), 0.125, 0.5, "copper", sides=20)
			ring("Flue crown", (x, 0.2, 1.45), 0.125, 0.033, "brass")
			disk("Flue mouth", (x, 0.2, 1.445), 0.105, 0.012, "soot", sides=20)
	else:
		for k in range(4):
			course("Chimney brick", 0.98 + 0.115 * k, 0.115, 0.115, 6, paint("slate"), 0.5 * (k % 2), 0.075)
		for ob in [o for o in bpy.context.scene.objects if o.name.startswith("Chimney brick")]:
			ob.matrix_world.translation += Vector((0.2, 0.24, 0))
		ring("Chimney cap", (0.2, 0.24, 1.455), 0.12, 0.036, "brass")
		disk("Chimney mouth", (0.2, 0.24, 1.44), 0.10, 0.012, "soot", sides=16)
	for k in range(9):      # an arch of cut stones round the mouth
		a = math.pi * k / 8
		slab("Arch stone", (0.285 * math.cos(a), -0.575, 0.60 + 0.285 * math.sin(a)), (0.105, 0.15, 0.09), paint("flag"), 0.012, (0, -a, 0))
	for x in (-0.285, 0.285):
		for z in (0.36, 0.49):
			block("Jamb stone", (x, -0.575, z), (0.105, 0.15, 0.12), "flag", 0.012)
	block("Hearthstone", (0, -0.62, 0.28), (0.72, 0.24, 0.07), "slate", 0.015)
	disk("Fire light", (0, -0.42, 0.58), 0.25, 0.02, "fire", front=True)
	for x, y, r in ((-0.13, -0.51, 0.075), (0.02, -0.5, 0.095), (0.14, -0.52, 0.07), (-0.04, -0.56, 0.06), (0.07, -0.57, 0.055)):
		ball("Ember", (x, y, 0.35), r, "fire" if r > 0.06 else "soot", (1, 0.9, 0.8))
	for x in (-0.15, -0.05, 0.05, 0.15):
		rod("Mouth grille", (x, -0.62, 0.32), (x, -0.62, 0.44), 0.013, "ink")
	rod("Grille bar", (-0.2, -0.62, 0.44), (0.2, -0.62, 0.44), 0.014, "ink")


def spinning_wheel():
	trim_plinth(1.58, 1.02, "cedar")
	for x in (-0.51, 0.51):
		rod("Wheel stand", (x * 1.14, 0.15, 0.22), (x, 0.03, 1.03), 0.077, "cedar")
	ring("Spoked wheel", (-0.21, -0.19, 1.0), 0.43, 0.055, "brass", front=True)
	for i in range(8):
		a = i * math.tau / 8
		rod("Wheel spoke", (-0.21, -0.19, 1), (-0.21 + 0.40 * math.cos(a), -0.19, 1 + 0.40 * math.sin(a)), 0.024, "cedar")
	disk("Axle cap", (-0.21, -0.19, 1.0), 0.13, 0.08, "violet", front=True)
	rod("Yarn spindle", (0.18, -0.18, 0.95), (0.7, -0.18, 0.95), 0.033, "brass")
	ball("Wound yarn", (0.49, -0.18, 0.95), 0.14, "yarn", (1.0, 0.7, 0.7))
	for i in range(9):
		x = 0.37 + i * 0.03
		ring("Yarn turn", (x, -0.18, 0.95), 0.1 * math.sqrt(max(0.08, 1 - ((x - 0.49) / 0.15) ** 2)), 0.016, "yarn").rotation_euler = (0, math.pi / 2, 0)
	block("Treadle", (-0.18, -0.40, 0.26), (0.25, 0.41, 0.055), "copper")


def carpenter_bench():
	h = table(color="cream")
	for x in (-0.26, -0.07, 0.12):
		block("Stacked board", (x - 0.16, 0.1, h + 0.025), (0.17, 0.69, 0.059), "cedar", 0.014, -0.24)
	disk("Saw disc", (0.43, -0.13, h + 0.26), 0.24, 0.03, "iron", front=True)
	for i in range(12):
		a = i * math.tau / 12
		tooth = block("Saw tooth", (0.43 + 0.24 * math.cos(a), -0.16, h + 0.26 + 0.24 * math.sin(a)), (0.06, 0.026, 0.05), "iron", 0.004)
		tooth.rotation_euler.y = -a
	disk("Blade hub", (0.43, -0.20, h + 0.26), 0.065, 0.04, "brass", front=True)
	block("Front vise", (-0.43, -0.53, h - 0.04), (0.36, 0.20, 0.17), "violet")
	rod("Vise handle", (-0.63, -0.69, h - 0.09), (-0.22, -0.69, h - 0.09), 0.031, "brass")


def loom():
	h = table(1.52, 1.06, 0.56, "violet")
	for x in (-0.66, 0.66):
		block("Loom upright", (x, 0.07, 1.02), (0.145, 0.19, 0.98), "cedar")
		block("Loom finial", (x, 0.07, 1.49), (0.22, 0.23, 0.13), "brass")
	for y, z in ((0.1, 1.36), (-0.24, 0.76)):
		rod("Warp beam", (-0.7, y, z), (0.7, y, z), 0.082, "ink")
	for i in range(13):
		x = -0.48 + i * 0.08
		rod("Warp yarn", (x, 0.03, 1.34), (x, -0.31, 0.73), 0.009, "yarn" if i % 3 else "rose")
	cloth = block("Woven cloud cloth", (0, -0.27, 0.91), (0.98, 0.03, 0.45), "velvet", 0.01)
	cloth.rotation_euler.x = -0.46
	rod("Shuttle", (-0.28, -0.31, h + 0.035), (0.27, -0.25, h + 0.035), 0.045, "brass")


def dye_vat():
	trim_plinth(1.52, 1.45)
	staves("Vat stave", [(0.50, 0.21), (0.545, 0.45), (0.585, 0.70), (0.605, 0.90)], 20, paint("cedar"))
	disk("Vat floor", (0, 0, 0.22), 0.46, 0.1, "cedar")
	for z, r in ((0.33, 0.523), (0.62, 0.573)):
		hoop("Vat band", z, r, 0.055, "brass")
	disk("Dye bath", (0, 0, 0.80), 0.55, 0.022, "magic")
	for x, y, r in ((0.15, -0.17, 0.075), (-0.18, 0.1, 0.10), (0.3, 0.17, 0.043)):
		ball("Dye bubble", (x, y, 0.825), r, "pink")
	rod("Dye paddle", (0.06, 0.02, 0.76), (0.54, 0.34, 1.35), 0.036, "cedar")
	ring("Vat handle", (0, -0.62, 0.65), 0.15, 0.032, "ink", front=True)


def grand_alembic():
	trim_plinth(1.62, 1.35)
	disk("Boiler stand", (-0.34, 0, 0.23), 0.35, 0.21, "ink")
	ball("Copper boiler", (-0.34, 0, 0.74), 0.42, "copper", (1, 1, 1.07))
	ring("Boiler seam", (-0.34, 0, 0.74), 0.411, 0.031, "brass")
	disk("Still neck", (-0.34, 0, 1.08), 0.16, 0.27, "brass", top=0.12)
	points = [(-0.34, 0, 1.31), (-0.34, 0, 1.5), (-0.19, 0, 1.57), (0.27, 0, 1.43), (0.49, 0, 1.21)]
	for a, b in zip(points, points[1:]):
		rod("Condenser pipe", a, b, 0.052, "brass")
	for p in points[1:-1]:
		ball("Pipe elbow", p, 0.06, "brass")
	disk("Receiver glass", (0.49, 0, 0.30), 0.21, 0.86, "water", top=0.18)
	for z in (0.34, 0.74, 1.14):
		ring("Condenser band", (0.49, 0, z), 0.20, 0.045, "violet")


def jarring_table():
	h = table(color="blue")
	for x, y, scale in ((-0.52, -0.18, 0.8), (-0.23, -0.18, 1.05), (-0.36, 0.19, 0.9), (-0.67, 0.18, 0.72)):
		bottle((x, y, h), "water", scale)
	block("Jar bed", (0.35, 0, h + 0.04), (0.51, 0.57, 0.09), "cream")
	for x in (0.14, 0.56):
		rod("Press standard", (x, 0.20, h), (x, 0.20, 1.31), 0.041, "brass")
	block("Press crossbar", (0.35, 0.20, 1.29), (0.58, 0.17, 0.11), "cedar")
	disk("Press ram", (0.35, 0.04, 1.12), 0.09, 0.19, "brass")
	rod("Lever", (0.35, 0.13, 1.31), (0.65, -0.35, 1.35), 0.04, "ink")


def whisking_basin():
	h = table(1.47, 1.24, 0.62, "cream")
	bowl((0, -0.12, h), 0.47, "blue", "water")
	rod("Mixer post", (0.47, 0.29, h), (0.47, 0.29, 1.38), 0.10, "cedar")
	block("Mixer head", (0.26, 0.10, 1.37), (0.67, 0.47, 0.18), "violet")
	disk("Whisk shaft", (0, 0, 1.03), 0.041, 0.31, "brass")
	for x in (-0.105, 0.105):
		rod("Whisk tine", (0, 0, 1.17), (x, 0, 1.035), 0.014, "brass")
		rod("Whisk tine", (x, 0, 1.035), (0, 0, 0.935), 0.014, "brass")
	for x, y in ((-0.21, -0.21), (0.1, -0.29), (0.24, -0.10)):
		ball("Foam", (x, y, 1.0), 0.077, "cream")


def comet_carousel():
	trim_plinth(color="ink")
	disk("Astral pedestal", (0, 0, 0.23), 0.52, 0.18, "violet", top=0.41)
	disk("Central axle", (0, 0, 0.38), 0.14, 0.99, "brass", top=0.095)
	for z, r in ((0.59, 0.52), (1.19, 0.66)):
		rotor = ring("SpinOrbit", (0, 0, z), r, 0.046, "brass")
		pieces = []
		for i in range(6):
			a = i * math.tau / 6
			x, y = r * math.cos(a), r * math.sin(a)
			pieces.append(rod("Orbit spoke", (0, 0, z), (x, y, z), 0.026, "violet"))
			pieces.append(jewel((x, y, z - 0.09), 0.09, 0.24, "spark" if i % 2 else "magic"))
		join_rotor(rotor, pieces)
	jewel((0, 0, 1.33), 0.15, 0.44, "spark")


def aether_sieve():
	h = table(1.43, 1.08, 0.61, "violet")
	bowl((0, 0, h), 0.51, "ink", "magic")
	for x in (-0.55, 0.55):
		rod("Filter stand", (x, 0, h), (x * 0.86, 0, 1.40), 0.058, "brass")
	ring("Filter frame", (0, 0, 1.38), 0.46, 0.047, "brass")
	for i in range(-4, 5):
		x = i * 0.092
		reach = math.sqrt(0.43 ** 2 - x ** 2)
		rod("Filter mesh", (x, -reach, 1.38), (x, reach, 1.38), 0.012, "cream")
		rod("Filter mesh", (-reach, x, 1.38), (reach, x, 1.38), 0.012, "cream")
	for x in (-0.18, 0, 0.19):
		ball("Filtered aether", (x, -0.05, 1.15 + x * 0.4), 0.05, "magic")


def transmutation_mirror():
	trim_plinth(1.33, 1.12, "violet")
	disk("Mirror pedestal", (0, 0, 0.22), 0.35, 0.49, "ink", top=0.24)
	for x in (-0.59, 0.59):
		rod("Mirror bracket", (x * 0.77, 0, 0.3), (x, 0, 1.10), 0.065, "brass")
	disk("Mirror backing", (0, 0, 1.10), 0.55, 0.10, "violet", front=True)
	disk("Mirror face", (0, -0.102, 1.10), 0.46, 0.025, "blue", front=True)
	ring("Mirror gilt edge", (0, -0.115, 1.10), 0.49, 0.056, "brass", front=True)
	for x, z in ((0, 1.59), (0, 0.57), (-0.5, 1.10), (0.5, 1.10)):
		jewel((x, -0.14, z - 0.07), 0.07, 0.18, "water")
	for x, y in ((-0.34, -0.33), (0.32, -0.35)):
		jewel((x, y, 0.23), 0.105, 0.37, "magic", x * 50)


def enchanting_altar():
	trim_plinth(1.66, 1.55, "violet")
	disk("Altar pedestal", (0, 0, 0.22), 0.45, 0.57, "ink", top=0.31, sides=8)
	disk("Carved altar top", (0, 0, 0.75), 0.62, 0.18, "slate", sides=8)
	ring("Gold inlay", (0, 0, 0.935), 0.47, 0.026, "brass")
	ring("SpinRune", (0, 0, 1.27), 0.43, 0.025, "magic")
	jewel((0, 0, 1.04), 0.17, 0.58, "magic", 12)
	for i in range(4):
		a = math.pi / 4 + i * math.pi / 2
		x, y = math.cos(a) * 0.73, math.sin(a) * 0.73
		disk("Candle pedestal", (x, y, 0.23), 0.095, 0.43, "brass", top=0.07, sides=8)
		jewel((x, y, 0.64), 0.056, 0.15, "spark")


def big_trunk():
	trim_plinth(1.72, 1.26, "ink")
	for k in range(4):
		block("Trunk board", (0, 0, 0.285 + 0.165 * k), (1.64, 1.16, 0.158), "cedar", 0.016)
	block("Trunk inside", (0, 0, 0.53), (1.6, 1.12, 0.62), "soot", 0)
	from make_machines import arch
	lid = soften(part("Trunk lid", arch(1.70, 0.60, 0.0), paint("violet"), loc=(0, 0, 0.87), scale=(1, 1, 0.52)), 0.02)
	block("Lid rim", (0, 0, 0.885), (1.74, 1.24, 0.07), "brass", 0.014)
	for x in (-0.59, 0.59):
		block("Brass corner band", (x, -0.593, 0.58), (0.14, 0.085, 0.81), "brass")
		soften(part("Lid band", arch(0.13, 0.62, 0.0), paint("brass"), loc=(x, 0, 0.87), scale=(1, 1, 0.52)), 0.008)
		for z in (0.33, 0.88):
			ball("Corner stud", (x, -0.64, z), 0.055, "cream", (1, 0.4, 1))
	block("Lock escutcheon", (0, -0.67, 0.81), (0.35, 0.08, 0.31), "brass", 0.07)
	jewel((0, -0.738, 0.69), 0.075, 0.23, "magic")


def tap(x, y, z):
	rod("Tap outlet", (x, y + 0.1, z), (x, y - 0.14, z), 0.049, "brass")
	rod("Tap nose", (x, y - 0.14, z), (x, y - 0.14, z - 0.14), 0.049, "brass")
	rod("Tap handle", (x - 0.12, y - 0.06, z + 0.12), (x + 0.12, y - 0.06, z + 0.12), 0.030, "ink")


def rain_barrel():
	trim_plinth(1.27, 1.22, "moss")
	staves("Barrel stave", [(0.43, 0.21), (0.50, 0.42), (0.53, 0.66), (0.51, 0.90), (0.455, 1.13)], 18, paint("cedar"))
	disk("Barrel floor", (0, 0, 0.23), 0.40, 0.08, "cedar")
	for z, r in ((0.31, 0.468), (0.53, 0.522), (0.82, 0.524), (1.05, 0.482)):
		hoop("Barrel hoop", z, r, 0.05, "brass")
	disk("Collected rain", (0, 0, 1.05), 0.43, 0.017, "water")
	ring("Rain ripple", (0.07, -0.05, 1.067), 0.12, 0.008, "spark")
	tap(0, -0.48, 0.53)


def cistern():
	trim_plinth(1.63, 1.40, "slate")
	block("Reservoir inside", (0, 0, 0.68), (1.28, 1.0, 0.92), "soot", 0)
	for k in range(5):
		for side in (-1, 1):
			for i in range(4):
				wide = 1.42 / 4
				block("Reservoir stone", (-0.71 + wide * (i + 0.5) + (0.05 if k % 2 else -0.05) * (0 < i < 3), side * 0.52, 0.29 + 0.18 * k), (wide - 0.012, 0.13, 0.17), "slate" if (i + k) % 3 else "blue", 0.016)
			for i in range(3):
				block("Reservoir stone", (side * 0.655, -0.31 + 0.31 * i, 0.29 + 0.18 * k), (0.13, 0.30, 0.17), "slate" if (i + k) % 2 else "blue", 0.016)
	for x in (-0.55, 0.55):
		block("Reservoir brace", (x, 0, 0.70), (0.14, 1.19, 0.89), "ink", 0.08)
	block("Slab lid", (0, 0, 1.17), (1.5, 1.23, 0.21), "slate", 0.07)
	disk("Access cap", (0.27, 0.10, 1.26), 0.26, 0.14, "brass")
	block("Sight glass surround", (-0.27, -0.59, 0.79), (0.21, 0.08, 0.56), "ink")
	block("Sight glass", (-0.27, -0.637, 0.78), (0.106, 0.075, 0.43), "water")
	tap(0.26, -0.58, 0.53)


BUILDERS = {
	"crystal_chipper": crystal_chipper, "dew_collector": dew_collector, "cloud_spinner": cloud_spinner,
	"beehive": beehive, "mushroom_ring": mushroom_ring, "ribbon_merger": ribbon_merger,
	"kiln": furnace, "spinning_wheel": spinning_wheel, "carpenter_bench": carpenter_bench,
	"ember_hearth": lambda: furnace(True), "loom": loom, "dye_vat": dye_vat,
	"grand_alembic": grand_alembic, "jarring_table": jarring_table, "whisking_basin": whisking_basin,
	"comet_carousel": comet_carousel, "aether_sieve": aether_sieve, "transmutation_mirror": transmutation_mirror,
	"way_beside_left": lambda: craft.way_beside(paint, 1), "way_beside_right": lambda: craft.way_beside(paint, -1),
	"enchanting_altar": enchanting_altar, "big_trunk": big_trunk, "rain_barrel": rain_barrel, "cistern": cistern,
}


def leftovers(name):
	"""Whether anything made in it leaves something over: read from the recipes themselves."""
	text = (ROOT / "scripts" / "factory" / "factory_sim.gd").read_text(encoding="utf-8")
	return any('"machine": "%s"' % name in line and '"byproduct"' in line for line in text.splitlines())


def export(name, build):
	bpy.ops.wm.read_factory_settings(use_empty=True)
	build()
	if name in TURNED:
		for obj in bpy.context.scene.objects:
			obj.matrix_world = Matrix.Rotation(math.pi, 4, "Z") @ obj.matrix_world
	ways = PORTS.get(name, "")
	if "in" in ways:
		craft.way_in(paint)
	if "out" in ways:
		craft.way_out(paint)
	if ways and leftovers(name):
		craft.way_aside(paint)
	bpy.context.view_layer.update()
	craft.finish([obj for obj in bpy.context.scene.objects if obj.type == "MESH"])
	static = [obj for obj in bpy.context.scene.objects if not obj.name.startswith("Spin")]
	bpy.ops.object.select_all(action="DESELECT")
	for obj in static:
		obj.select_set(True)
	body = static[0]
	bpy.context.view_layer.objects.active = body
	bpy.ops.object.join()
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	# Godot supplies the scene root. Keep rotors as top-level GLB nodes for FactoryView.
	body.name = "Body" + name.title().replace("_", "")
	craft.write(OUT / (name + ".glb"))
	print("MADE", name, sum(len(o.data.loop_triangles) or len(o.data.polygons) for o in bpy.context.scene.objects if o.type == "MESH"))


def preview():
	bpy.ops.wm.read_factory_settings(use_empty=True)
	scene = bpy.context.scene
	for i, name in enumerate(BUILDERS):
		x = (i % 6 - 2.5) * 2.53
		y = (1.5 - i // 6) * 3.44
		before = set(scene.objects)
		bpy.ops.import_scene.gltf(filepath=str(OUT / (name + ".glb")))
		pivot = bpy.data.objects.new(name + " display", None)
		bpy.context.collection.objects.link(pivot)
		for obj in set(scene.objects) - before:
			if obj != pivot and obj.parent is None:
				obj.parent = pivot
		pivot.location = (x, y, 0.03)
		pivot.rotation_euler.z = math.radians(-24)
		block("Display tile", (x, y, -0.06), (2.18, 2.1, 0.17), "slate", 0.12)
	box("Studio floor", (0, 0, -0.16), (200, 200, 0.2), material("Studio purple", "655577"), 0)
	scene.world = bpy.data.worlds.new("Studio")
	scene.world.color = (0.27, 0.24, 0.30)
	for pos, energy, color in (((-6, -7, 12), 3600, (1, 0.83, 0.74)), ((6, 4, 10), 3100, (0.78, 0.83, 1.0))):
		bpy.ops.object.light_add(type="AREA", location=pos)
		light = bpy.context.object
		light.rotation_euler = (-light.location).to_track_quat("-Z", "Y").to_euler()
		light.data.energy = energy
		light.data.color = color
		light.data.size = 10
	bpy.ops.object.camera_add(location=(0, -15, 15))
	camera = bpy.context.object
	camera.rotation_euler = (Vector((0, 0, 0.7)) - camera.location).to_track_quat("-Z", "Y").to_euler()
	camera.data.type = "ORTHO"
	camera.data.ortho_scale = 16.0
	scene.camera = camera
	scene.render.engine = "BLENDER_EEVEE_NEXT"
	scene.render.resolution_x = 1920
	scene.render.resolution_y = 1480
	scene.render.resolution_percentage = 100
	scene.render.filepath = str(ROOT / "docs" / "img" / "factory_expansion_preview.png")
	bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
	only = [arg for arg in sys.argv[sys.argv.index("--") + 1:] if arg in BUILDERS] if "--" in sys.argv else []
	for asset_name in only or BUILDERS:
		export(asset_name, BUILDERS[asset_name])
	if "--preview" in sys.argv:
		preview()
