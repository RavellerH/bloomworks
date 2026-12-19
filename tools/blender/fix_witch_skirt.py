# Fixes the VRoid skirt tearing between the legs on big strides (jog/sprint).
# VRoid parents the front/back skirt spring chains to the thighs; reparent them to the hips so the
# skirt hangs from the waist, and widen the skirt joints' hit radius so the thigh colliders push it
# aside instead of letting the knee poke through. Safe to run more than once.
# Needs the "VRM format" Blender extension. Run: blender -b --python tools/blender/fix_witch_skirt.py
from pathlib import Path

import bpy

VRM = Path(__file__).resolve().parents[2] / "assets" / "characters" / "witch.vrm"
SKIRT_HIT_RADIUS = 0.05

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.preferences.addon_enable(module="bl_ext.user_default.vrm")
bpy.ops.import_scene.vrm(filepath=str(VRM))

arm = bpy.data.objects["Armature"]
bpy.context.view_layer.objects.active = arm
arm.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
hips = arm.data.edit_bones["J_Bip_C_Hips"]
for side in ("L", "R"):
	for part in ("Front", "Back"):
		bone = arm.data.edit_bones[f"J_Sec_{side}_Skirt{part}0_01"]
		bone.use_connect = False
		bone.parent = hips
bpy.ops.object.mode_set(mode="OBJECT")

for spring in arm.data.vrm_addon_extension.spring_bone1.springs:
	if spring.vrm_name == "Skirt":
		for joint in spring.joints:
			joint.hit_radius = SKIRT_HIT_RADIUS

bpy.ops.export_scene.vrm(filepath=str(VRM))
print("WROTE", VRM)
