class_name Near
extends Mesh
## The shape of a mesh, kept where the processor can read it. Asking the graphics card for a shape it was just
## given makes both wait for each other, a millisecond every time, and a house is joined from thousands of blocks.
## What reads shapes (SurfaceTool.append_from, create_trimesh_shape) takes one of these in place of the mesh.

var arrays := []          # one set for each surface
var _box := AABB()


## The readable twin of a mesh; the first time costs the reading, if it wasn't made by commit().
static func of(mesh: Mesh) -> Mesh:
	if mesh is Near or mesh == null:
		return mesh
	if not mesh.has_meta("near"):
		if mesh is PrimitiveMesh:
			return _with(mesh, [mesh.get_mesh_arrays()])        # not kept: it may be given another size
		mesh.set_meta("near", _with(mesh, range(mesh.get_surface_count()).map(func(s: int) -> Array: return mesh.surface_get_arrays(s))))
	return mesh.get_meta("near")


## The twin if there is one at no cost, and otherwise the mesh itself: for big things that are read only once.
static func ready(mesh: Mesh) -> Mesh:
	return of(mesh) if mesh is PrimitiveMesh or mesh != null and mesh.has_meta("near") else mesh


## SurfaceTool.commit() for one surface, with its twin.
static func commit(st: SurfaceTool, look: Material = null) -> ArrayMesh:
	var made := st.commit_to_arrays()
	var mesh := ArrayMesh.new()
	if made[Mesh.ARRAY_VERTEX] == null or made[Mesh.ARRAY_VERTEX].is_empty():
		return mesh
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, made)
	if look != null:
		mesh.surface_set_material(0, look)
	mesh.set_meta("near", _with(mesh, [made]))
	return mesh


static func _with(mesh: Mesh, all: Array) -> Near:
	var near := Near.new()
	near.arrays = all
	near._box = mesh.get_aabb()
	return near


func _get_surface_count() -> int:
	return arrays.size()


func _surface_get_array_len(index: int) -> int:
	return arrays[index][Mesh.ARRAY_VERTEX].size()


func _surface_get_array_index_len(index: int) -> int:
	var ix = arrays[index][Mesh.ARRAY_INDEX]
	return ix.size() if ix != null else 0


func _surface_get_arrays(index: int) -> Array:
	return arrays[index]


func _surface_get_blend_shape_arrays(_index: int) -> Array[Array]:
	return []


func _surface_get_lods(_index: int) -> Dictionary:
	return {}


func _surface_get_format(index: int) -> int:
	var format := 0
	for k in arrays[index].size():
		if arrays[index][k] != null:
			format |= 1 << k
	return format


func _surface_get_primitive_type(_index: int) -> int:
	return Mesh.PRIMITIVE_TRIANGLES


func _surface_set_material(_index: int, _material: Material) -> void:
	pass


func _surface_get_material(_index: int) -> Material:
	return null


func _get_blend_shape_count() -> int:
	return 0


func _get_blend_shape_name(_index: int) -> StringName:
	return &""


func _set_blend_shape_name(_index: int, _name: StringName) -> void:
	pass


func _get_aabb() -> AABB:
	return _box
