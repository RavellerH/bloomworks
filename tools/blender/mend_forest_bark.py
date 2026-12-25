# blender -b --python-exit-code 1 -P tools/blender/mend_forest_bark.py
# The bark was thinned out before its seams were joined, which tore it. Draws the tears together and
# fills what stays open; leaves are left as they are.
from pathlib import Path

import bmesh
import bpy

path = str(Path(__file__).resolve().parents[2] / "assets" / "world" / "forest" / "trees.glb")
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=path)
for tree in [o for o in bpy.data.objects if o.type == "MESH"]:
	bark = next(i for i, m in enumerate(tree.data.materials) if "Bark" in m.name)
	bm = bmesh.new()
	bm.from_mesh(tree.data)
	uv = bm.loops.layers.uv.active
	wood = [f for f in bm.faces if f.material_index == bark]
	low = min(v.co.z for f in wood for v in f.verts)
	for reach in (0.002, 0.02, 0.05, 0.09):
		rim = {v for f in bm.faces if f.material_index == bark for e in f.edges if e.is_boundary for v in e.verts}
		bmesh.ops.remove_doubles(bm, verts=list(rim), dist=reach)
	for sides in (3, 4, 6, 10, 16):
		open_edges = [e for e in bm.edges if e.is_boundary and e.link_faces[0].material_index == bark
			and not all(v.co.z < low + 0.12 for v in e.verts)]
		new = bmesh.ops.holes_fill(bm, edges=open_edges, sides=sides)["faces"]
		new = bmesh.ops.triangulate(bm, faces=new)["faces"] if new else []
		for f in new:
			f.material_index = bark
			f.smooth = True
			for loop in f.loops:
				kin = [l for l in loop.vert.link_loops if l.face not in new]
				if kin:
					loop[uv].uv = kin[0][uv].uv
	wood = [f for f in bm.faces if f.material_index == bark]
	bmesh.ops.recalc_face_normals(bm, faces=wood)
	print("| %s: %d faces of bark, %d edges open" % (tree.name, len(wood), sum(e.is_boundary for f in wood for e in f.edges)))
	bm.to_mesh(tree.data)
	bm.free()
bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True)
