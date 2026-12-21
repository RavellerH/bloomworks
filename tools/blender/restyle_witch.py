# Restyles the player witch toward the design sheet (design study/Apprentice_witch_character_desig…):
#   - pink hair (same long hairstyle, no twin-tails): hair textures recoloured along a pink ramp
#   - shorter dress: the skirt is squeezed up toward the waist so it ends above the knee
#   - cream thigh-high leggings: leg skin below the new hem gets its own plain cream material,
#     so the legs never show through the skirt
# Rig and weights are untouched. Run once on the original witch.vrm (running it again shortens
# the skirt again). Needs the "VRM format" Blender extension.
# Run: blender -b --python tools/blender/restyle_witch.py
from pathlib import Path

import bpy
import numpy as np

VRM = Path(__file__).resolve().parents[2] / "assets" / "characters" / "witch.vrm"
HAIR_DARK = np.array([0.62, 0.26, 0.42])   # shadowed strands
HAIR_LIGHT = np.array([1.0, 0.80, 0.88])   # lit strands
WAIST = 0.95       # skirt vertices below this height are squeezed toward it
HEM_FROM = 0.417   # where the dress ends now
HEM_TO = 0.60      # where it should end: above the knee
LEGGING_TOP = 0.64 # leg skin below this is leggings (hidden under the hem)
LEGGING = (0.96, 0.92, 0.84, 1.0)
LEGGING_SHADE = (0.80, 0.74, 0.70)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.preferences.addon_enable(module="bl_ext.user_default.vrm")
bpy.ops.import_scene.vrm(filepath=str(VRM))


def mtoon(material):
	return material.vrm_addon_extension.mtoon1


def recolor_hair(image):
	px = np.empty(len(image.pixels), dtype=np.float32)
	image.pixels.foreach_get(px)
	px = px.reshape(-1, 4)
	lum = px[:, :3] @ np.array([0.299, 0.587, 0.114])
	lit = lum[px[:, 3] > 0.1]
	lo, hi = np.percentile(lit, 2), np.percentile(lit, 98)
	t = np.clip((lum - lo) / max(hi - lo, 1e-4), 0.0, 1.0)[:, None]
	px[:, :3] = HAIR_DARK + (HAIR_LIGHT - HAIR_DARK) * t
	image.pixels.foreach_set(px.ravel())
	image.pack()


hair_images = set()
for m in bpy.data.materials:
	if m.name.startswith("N00_") and "_HAIR" in m.name:
		e = mtoon(m)
		for tex in (e.pbr_metallic_roughness.base_color_texture, e.extensions.vrmc_materials_mtoon.shade_multiply_texture):
			if tex.index.source:
				hair_images.add(tex.index.source)
for image in hair_images:
	recolor_hair(image)
	print("recoloured", image.name)

body = bpy.data.objects["Body"]
mesh = body.data
slot_of = {s.material.name: i for i, s in enumerate(body.material_slots)}
dress = next(i for n, i in slot_of.items() if n.startswith("N00_002_03_Tops"))
skin = next(i for n, i in slot_of.items() if n.startswith("N00_000_00_Body_00_SKIN"))

squeeze = (WAIST - HEM_TO) / (WAIST - HEM_FROM)
dress_verts = {v for p in mesh.polygons if p.material_index == dress for v in p.vertices}
for i in dress_verts:
	co = mesh.vertices[i].co
	if co.z < WAIST:
		co.z = WAIST - (WAIST - co.z) * squeeze
for key in (mesh.shape_keys.key_blocks if mesh.shape_keys else []):
	for i in dress_verts:
		co = key.data[i].co
		if co.z < WAIST:
			co.z = WAIST - (WAIST - co.z) * squeeze

skin_material = body.material_slots[skin].material
leggings = skin_material.copy()
leggings.name = "N00_000_00_Leggings_00_CLOTH"
e = mtoon(leggings)
e.pbr_metallic_roughness.base_color_factor = LEGGING
e.pbr_metallic_roughness.base_color_texture.index.source = None
e.extensions.vrmc_materials_mtoon.shade_color_factor = LEGGING_SHADE
e.extensions.vrmc_materials_mtoon.shade_multiply_texture.index.source = None
mesh.materials.append(leggings)
legging_slot = len(mesh.materials) - 1
moved = 0
for p in mesh.polygons:
	if p.material_index == skin and max(mesh.vertices[v].co.z for v in p.vertices) < LEGGING_TOP:
		p.material_index = legging_slot
		moved += 1
print("dress verts", len(dress_verts), "legging faces", moved)

bpy.ops.export_scene.vrm(filepath=str(VRM))
print("WROTE", VRM)
