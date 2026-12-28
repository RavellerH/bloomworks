class_name ClothEdge
extends RefCounted
## A mesh of clothes with four numbers kept beside each point: its height, how far to the side, how far to the front, and how
## far it is to the cloth's own edge. Stitching and embroidery go by the last (FaceLook.THREADS).

const FAR := 0.10


static func measured(mesh: Mesh) -> ArrayMesh:
	if mesh.has_meta("measured"):
		return mesh
	var out := ArrayMesh.new()
	out.set_meta("measured", true)
	var far_off := plainer(mesh)
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var edge := _edges(at, arrays[Mesh.ARRAY_INDEX])
		var kept := PackedFloat32Array()
		kept.resize(at.size() * 4)
		for i: int in edge:
			kept[i * 4] = at[i].y
			kept[i * 4 + 1] = at[i].x
			kept[i * 4 + 2] = at[i].z
			kept[i * 4 + 3] = edge[i]
		arrays[Mesh.ARRAY_CUSTOM0] = kept
		var eight: int = Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if arrays[Mesh.ARRAY_BONES] and arrays[Mesh.ARRAY_BONES].size() / at.size() == 8 else 0
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], far_off[s], Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | eight)
		out.surface_set_material(s, mesh.surface_get_material(s))
		var was := mesh.surface_get_material(s)
		out.surface_set_name(s, was.resource_name if was else "")
	return out


## The plainer versions of each surface that are drawn from further off: a mesh made anew has to be told of them.
static func plainer(mesh: Mesh) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	var from := ImporterMesh.from_mesh(mesh)
	for s in mesh.get_surface_count():
		var steps := {}
		for k in from.get_surface_lod_count(s):
			steps[from.get_surface_lod_size(s, k)] = from.get_surface_lod_indices(s, k)
		all.append(steps)
	return all


## From each point to the nearest side that only one triangle has. Points in the same place count as one.
static func _edges(at: PackedVector3Array, index: PackedInt32Array) -> Dictionary:
	var places := {}
	var same := {}
	var sides := {}
	for i in index:
		if not same.has(i):
			var key := Vector3i((at[i] * 20000.0).round())
			if not places.has(key):
				places[key] = i
			same[i] = places[key]
	for t in range(0, index.size(), 3):
		for k in 3:
			var a: int = same[index[t + k]]
			var b: int = same[index[t + (k + 1) % 3]]
			var side := Vector2i(mini(a, b), maxi(a, b))
			if a != b:
				sides[side] = sides.get(side, 0) + 1
	var nearest := {}          # place -> the side it is nearest to
	var far := {}
	for side: Vector2i in sides:
		if sides[side] == 1:
			for p: int in [side.x, side.y]:
				nearest[p] = side
				far[p] = 0.0
	for turn in 7:
		var before := far.size()
		var nearer := 0
		for side: Vector2i in sides:
			for two: Vector2i in [side, Vector2i(side.y, side.x)]:
				if nearest.has(two.x):
					var to: Vector2i = nearest[two.x]
					var d := at[two.y].distance_to(Geometry3D.get_closest_point_to_segment(at[two.y], at[to.x], at[to.y]))
					if d < FAR and d < far.get(two.y, FAR) - 0.0001:
						far[two.y] = d
						nearest[two.y] = to
						nearer += 1
		if nearer == 0 and before == far.size():
			break
	var out := {}
	for i: int in same:
		out[i] = far.get(same[i], FAR)
	return out
