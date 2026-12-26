# Finger poses for the townsfolk, set by hand in Blender: one action for each stance or gesture (see Bearing.SHUT).
# Make the file to pose in:   blender -b --python tools/blender/hand_poses.py -- make <file.blend> [person] [picture dir]
# Bring what was posed over:  blender -b <file.blend> --python tools/blender/hand_poses.py -- take
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[2]
ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = ROOT / "assets" / "characters" / "hand_poses.json"
SIDES = {"L": "Left", "R": "Right"}
JOINTS = ["Proximal", "Intermediate", "Distal"]
FINGERS = ["Thumb", "Index", "Middle", "Ring", "Little"]
# how far the first finger and the other three are closed to begin with
START = {"easy": (0.24, 0.36), "crossed": (0.24, 0.30), "clasped": (0.10, 0.16), "hips": (0.25, 0.45), "chin": (0.80, 1.05), "think": (0.80, 1.05), "shy": (0.40, 0.50), "lap": (0.40, 0.50),
	"wave": (0.08, 0.14), "point_up": (0.0, 1.35), "hush": (0.0, 1.35), "glasses": (0.25, 0.90), "hat": (0.45, 0.50), "curtsy": (0.70, 0.80), "clap": (0.05, 0.08)}


def rig():
	return next(o for o in bpy.data.objects if o.type == "ARMATURE")


def bone(side, finger, joint):
	return "J_Bip_%s_%s%d" % (side, finger, joint + 1)


def begun(b, name, s, f, j):
	turn = 0.0 if f == "Thumb" else START[name][0 if f == "Index" else 1] * (1.0, 1.25, 0.8)[j]
	axis = b.bone.matrix_local.to_quaternion().inverted() @ Vector((0, 1 if s == "L" else -1, 0))
	return Matrix.Rotation(turn, 4, axis).to_quaternion()


def use(arm, action):
	arm.animation_data_create()
	arm.animation_data.action = action
	if hasattr(action, "slots") and action.slots:
		arm.animation_data.action_slot = action.slots[0]
	bpy.context.scene.frame_set(1)
	bpy.context.view_layer.update()


def make(path, who="Linnea", pictures=None):
	bpy.ops.wm.read_factory_settings(use_empty=True)
	bpy.ops.preferences.addon_enable(module="bl_ext.user_default.vrm")
	bpy.ops.import_scene.vrm(filepath=str(ROOT / "assets" / "characters" / "npcs" / (who + ".vrm")))
	arm = rig()
	arm.show_in_front = True
	arm.data.display_type = "STICK"
	mine = {bone(s, f, j) for s in SIDES for f in FINGERS for j in range(3)}
	for b in arm.data.bones:
		b.hide = b.name not in mine
	for b in arm.pose.bones:
		b.hide = b.name not in mine
	for name in START:
		action = bpy.data.actions.new(name)
		action.use_fake_user = True
		arm.animation_data_create()
		arm.animation_data.action = action
		for s in SIDES:
			for f in FINGERS:
				for j in range(3):
					b = arm.pose.bones[bone(s, f, j)]
					b.rotation_mode = "QUATERNION"
					b.rotation_quaternion = begun(b, name, s, f, j)
					b.keyframe_insert("rotation_quaternion", frame=1)
	use(arm, bpy.data.actions["easy"])
	bpy.context.view_layer.objects.active = arm
	arm.select_set(True)
	bpy.ops.object.mode_set(mode="POSE")
	bpy.ops.wm.save_as_mainfile(filepath=str(Path(path).resolve()))
	if pictures:
		show(arm, Path(pictures))


def show(arm, folder):
	sc = bpy.context.scene
	bpy.ops.object.mode_set(mode="OBJECT")
	sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
	sun.data.energy = 3
	sun.rotation_euler = (0.6, 0.3, 0)
	sc.collection.objects.link(sun)
	cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
	cam.data.type, cam.data.ortho_scale = "ORTHO", 0.30
	sc.collection.objects.link(cam)
	sc.camera = cam
	sc.view_settings.view_transform = "Standard"
	sc.render.resolution_x = sc.render.resolution_y = 260
	at = arm.matrix_world @ arm.data.bones["J_Bip_L_Middle1"].head_local
	cam.location = at + Vector((0.03, -2, 0))
	cam.rotation_euler = (math.pi / 2, 0, 0)
	for name in ("easy", "chin", "point_up"):
		use(arm, bpy.data.actions[name])
		sc.render.filepath = str(folder / ("hand_%s.png" % name))
		bpy.ops.render.render(write_still=True)


# Every turn is kept as it is seen from the front of somebody with their arms out, so that it fits any skeleton.
def take():
	arm = rig()
	out = {}
	for name in START:
		action = bpy.data.actions.get(name)
		if action is None:
			continue
		use(arm, action)
		out[name] = {}
		changed = False
		for s, side in SIDES.items():
			for f in FINGERS:
				for j, joint in enumerate(["Metacarpal", "Proximal", "Distal"] if f == "Thumb" else JOINTS):
					b = arm.pose.bones[bone(s, f, j)]
					still = b.bone.matrix_local.to_quaternion()
					changed = changed or b.matrix_basis.to_quaternion().rotation_difference(begun(b, name, s, f, j)).angle > 0.01
					q = still @ b.matrix_basis.to_quaternion() @ still.inverted()
					out[name][side + f + joint] = [round(v, 4) for v in (q.x, q.z, -q.y, q.w)]
		if not changed:      # as it was to begin with: the game closes those by itself
			del out[name]
	OUT.write_text(json.dumps(out, indent="\t"), encoding="utf8")
	print("TOOK", len(out), "poses to", OUT)


if ARGS[0] == "make":
	make(*ARGS[1:])
else:
	take()
