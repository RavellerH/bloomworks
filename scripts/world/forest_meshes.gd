extends RefCounted
## Shared, imported tree meshes. Spatial batches keep distant groves out of the draw list.

const TREE_PATH := "res://assets/world/forest/trees.glb"
const CHUNK := 48.0
static var _trees: Array[Mesh] = []
static var _paint: Array[ShaderMaterial] = []


static func _leaves() -> ShaderMaterial:
	if _paint.is_empty():
		var leaf := ShaderMaterial.new()
		leaf.shader = load("res://scripts/world/forest_leaf.gdshader")
		leaf.set_shader_parameter("leaves", load("res://assets/textures/leaves.png"))
		var bark := ShaderMaterial.new()
		bark.shader = load("res://scripts/world/bark.gdshader")
		bark.set_shader_parameter("stone_map", load("res://assets/textures/rock.png"))
		bark.set_shader_parameter("dye", Color("7a5c45"))
		bark.set_shader_parameter("size", 0.55)
		bark.set_shader_parameter("rough", 1.4)
		bark.set_shader_parameter("moss", 0.35)
		_paint = [leaf, bark]
	return _paint[0]


static func _bark() -> ShaderMaterial:
	_leaves()
	return _paint[1]


static func plant(parent: Node3D, placements: Array[Transform3D]) -> void:
	if _trees.is_empty():
		var scene := load(TREE_PATH) as PackedScene
		if scene == null:
			return
		var tree := scene.instantiate()
		for mesh: MeshInstance3D in tree.find_children("*", "MeshInstance3D", true, false):
			for i in mesh.mesh.get_surface_count():   # some of the bark is wound the other way round
				var plain := mesh.mesh.surface_get_material(i)
				if plain != null:
					mesh.mesh.surface_set_material(i, _leaves() if "Leaves" in plain.resource_name else _bark())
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
