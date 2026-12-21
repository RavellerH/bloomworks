# blender -b --python-exit-code 1 -P tools/blender/prepare_forest_trees.py -- <pack glTF folder>
# Source: Quaternius Stylized Nature MegaKit Standard (CC0).
import sys
from pathlib import Path

import bpy
from mathutils import Vector

source = Path(sys.argv[sys.argv.index("--") + 1])
output = Path(__file__).resolve().parents[2] / "assets" / "world" / "forest"
output.mkdir(parents=True, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
materials = {}
for number, variant, height in ((1, "old_oak", 7.2), (3, "young_beech", 5.7), (5, "meadow_tree", 4.6)):
	existing = set(bpy.context.scene.objects)
	bpy.ops.import_scene.gltf(filepath=str(source / f"CommonTree_{number}.gltf"))
	mesh = next(obj for obj in bpy.context.scene.objects if obj not in existing and obj.type == "MESH")
	bpy.ops.object.select_all(action="DESELECT")
	bpy.context.view_layer.objects.active = mesh
	mesh.select_set(True)
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	bpy.ops.object.mode_set(mode="EDIT")
	bpy.ops.mesh.select_all(action="SELECT")
	bpy.ops.mesh.separate(type="MATERIAL")
	bpy.ops.object.mode_set(mode="OBJECT")
	parts = [obj for obj in bpy.context.scene.objects if obj not in existing and obj.type == "MESH"]
	for obj in parts:
		if "Bark" in obj.data.materials[0].name:
			bpy.context.view_layer.objects.active = obj
			reduce = obj.modifiers.new("Game bark", "DECIMATE")
			reduce.ratio = 0.32
			bpy.ops.object.modifier_apply(modifier=reduce.name)
	bpy.ops.object.select_all(action="DESELECT")
	for obj in parts:
		obj.select_set(True)
	bpy.context.view_layer.objects.active = parts[0]
	bpy.ops.object.join()
	tree = bpy.context.object
	top = max(Vector(corner).z for corner in tree.bound_box)
	tree.scale = (height / top,) * 3
	tree.name = variant
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	for slot in tree.material_slots:
		key = slot.material.name.split(".")[0]
		slot.material = materials.setdefault(key, slot.material)

for mat in materials.values():
	for node in mat.node_tree.nodes:
		if node.type == "TEX_IMAGE" and node.image:
			img = node.image
			w, h = img.size
			if max(w, h) > 1024:
				factor = 1024 / max(w, h)
				img.scale(round(w * factor), round(h * factor))
				img.pack()
bpy.ops.export_scene.gltf(filepath=str(output / "trees.glb"), export_format="GLB", export_yup=True)
