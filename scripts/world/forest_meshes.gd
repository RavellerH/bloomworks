extends RefCounted
## Shared, imported tree meshes. Spatial batches keep distant groves out of the draw list.

const TREE_PATH := "res://assets/world/forest/trees.glb"
const CHUNK := 48.0
static var _trees: Array[Mesh] = []


static func plant(parent: Node3D, placements: Array[Transform3D]) -> void:
	if _trees.is_empty():
		var scene := load(TREE_PATH) as PackedScene
		if scene == null:
			return
		var tree := scene.instantiate()
		for mesh: MeshInstance3D in tree.find_children("*", "MeshInstance3D", true, false):
			for i in mesh.mesh.get_surface_count():   # some of the bark is wound the other way round
				var mat := mesh.mesh.surface_get_material(i) as BaseMaterial3D
				if mat != null:
					mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			_trees.append(mesh.mesh)
		tree.free()
	if _trees.is_empty():
		return
	var groups := {}
	for i in placements.size():
		var p := placements[i].origin
		var key := Vector3i(floori(p.x / CHUNK), floori(p.z / CHUNK), i % _trees.size())
		if not groups.has(key):
			groups[key] = []
		groups[key].append(placements[i])
	for key: Vector3i in groups:
		var transforms: Array = groups[key]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = _trees[key.z]
		batch.instance_count = transforms.size()
		for i in transforms.size():
			batch.set_instance_transform(i, transforms[i])
		var stand := MultiMeshInstance3D.new()
		stand.name = "ForestGrove"
		stand.multimesh = batch
		stand.set_meta("kind", "tree")
		stand.add_to_group("tall_plants")
		stand.add_to_group("growing")
		parent.add_child(stand)
