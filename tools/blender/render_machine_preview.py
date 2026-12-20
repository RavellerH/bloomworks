# Renders a quick validation sheet for the generated machine GLBs.
# Run: blender -b --python tools/blender/render_machine_preview.py
from pathlib import Path
import math

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "assets" / "machines"
OUT = ROOT / "docs" / "img" / "machine_set_preview.png"


bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE_NEXT"
scene.render.resolution_x = 1400
scene.render.resolution_y = 900
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.film_transparent = False
scene.world = bpy.data.worlds.new("PreviewWorld")
scene.world.color = (0.055, 0.035, 0.085)

positions = {
	"gatherer": (-3.0, 1.45, 0.0),
	"cauldron": (0.0, 1.45, 0.0),
	"alchemy_table": (3.0, 1.45, 0.0),
	"ribbon": (-3.0, -1.35, 0.0),
	"ribbon_splitter": (0.0, -1.35, 0.0),
	"chest": (3.0, -1.35, 0.0),
}

for name, position in positions.items():
	before = set(bpy.context.scene.objects)
	bpy.ops.import_scene.gltf(filepath=str(ASSETS / f"{name}.glb"))
	for ob in set(bpy.context.scene.objects) - before:
		if ob.parent is None:
			ob.location += Vector(position)

# Soft lilac platform and warm key light keep emissive accents readable.
bpy.ops.mesh.primitive_plane_add(size=20, location=(0, 0, -0.02))
plane = bpy.context.object
mat = bpy.data.materials.new("PreviewGround")
mat.diffuse_color = (0.19, 0.13, 0.25, 1.0)
plane.data.materials.append(mat)

for loc, energy, size, color in (
	((-4, -2, 8), 1600, 5.0, (1.0, 0.76, 0.88)),
	((5, 1, 6), 1200, 4.0, (0.62, 0.82, 1.0)),
):
	bpy.ops.object.light_add(type="AREA", location=loc)
	light = bpy.context.object
	light.data.energy = energy
	light.data.shape = "DISK"
	light.data.size = size
	light.data.color = color

bpy.ops.object.camera_add(location=(8.8, -11.5, 9.0))
camera = bpy.context.object
direction = Vector((0, 0, 0.65)) - camera.location
camera.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
camera.data.type = "ORTHO"
camera.data.ortho_scale = 9.2
scene.camera = camera

scene.view_settings.look = "AgX - Medium High Contrast"
scene.render.filepath = str(OUT)
OUT.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.render.render(write_still=True)
print("WROTE", OUT)
