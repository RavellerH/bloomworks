class_name WorldTerrain
extends Node3D
## Builds the island at startup: a Terrain3D heightmap from Island.height, grass and rock
## textures blended by slope (Terrain3D's auto shader), sea and lake water, and forests on the hills.

const GRASS := [Color("a9db8f"), Color("c3eba6")]
const ROCK := [Color("a9a2c2"), Color("cfc9e0")]
const WATER := Color("8fd3ff")
const TREE_COUNT := 520
const TREE_SEED := 21
const LEAVES := [Color("9fd88a"), Color("8fcf7c"), Color("ffc2dc"), Color("b9e4a0")]

var terrain: Terrain3D


func _ready() -> void:
	terrain = Terrain3D.new()
	terrain.name = "Terrain3D"
	terrain.region_size = Terrain3D.SIZE_256
	terrain.free_editor_textures = false  # assets are built in code, not saved to a file
	add_child(terrain)  # material, assets and collision exist once it's in the tree
	terrain.collision_mode = Terrain3DCollision.FULL_GAME  # townsfolk far from the player still need ground
	terrain.material.world_background = Terrain3DMaterial.NONE
	terrain.material.auto_shader_enabled = true
	terrain.material.set_shader_param("auto_slope", 4.0)
	terrain.material.set_shader_param("blend_sharpness", 0.9)
	# The auto shader puts texture 0 on slopes and texture 1 on flat ground.
	terrain.assets.set_texture_asset(0, _texture_asset("Rock", ROCK, 0.05))
	terrain.assets.set_texture_asset(1, _texture_asset("Grass", GRASS, 0.08))

	var half := Island.SIZE / 2
	var img := Image.create_empty(Island.SIZE, Island.SIZE, false, Image.FORMAT_RF)
	for x in Island.SIZE:
		for z in Island.SIZE:
			img.set_pixel(x, z, Color(Island.height(x - half, z - half), 0, 0, 1))
	terrain.data.import_images([img, null, null], Vector3(-half, 0, -half), 0.0, 1.0)

	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(Island.SIZE * 3.0, Island.SIZE * 3.0)
	plane.material = Palette.toon(WATER, 0.7)
	sea.mesh = plane
	sea.position.y = Island.SEA_LEVEL
	add_child(sea)
	_plant_forest()


## A tiling noise texture: albedo with height in alpha, plus a matching normal map with roughness in alpha.
func _texture_asset(asset_name: String, colors: Array, uv_scale: float) -> Terrain3DTextureAsset:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.03
	var px := 256
	var albedo := Image.create_empty(px, px, false, Image.FORMAT_RGBA8)
	var normal := Image.create_empty(px, px, false, Image.FORMAT_RGBA8)
	for x in px:
		for y in px:
			var a := TAU * x / px
			var b := TAU * y / px
			# Sample the noise on a torus so the texture tiles seamlessly.
			var n := noise.get_noise_3d(cos(a) * 40.0, sin(a) * 40.0 + cos(b) * 40.0, sin(b) * 40.0) * 0.5 + 0.5
			var c: Color = colors[0].lerp(colors[1], n)
			c.a = n
			albedo.set_pixel(x, y, c)
			normal.set_pixel(x, y, Color(0.5, 0.5, 1.0, 0.9))
	albedo.generate_mipmaps()
	normal.generate_mipmaps()
	var ta := Terrain3DTextureAsset.new()
	ta.name = asset_name
	ta.albedo_texture = ImageTexture.create_from_image(albedo)
	ta.normal_texture = ImageTexture.create_from_image(normal)
	ta.uv_scale = uv_scale
	return ta


## Round, candy-coloured trees on the hills, kept off the flat zones, water and steep cliffs.
func _plant_forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = TREE_SEED
	var trunks: Array[Transform3D] = []
	var crowns: Dictionary = {}  # leaf colour index -> Array[Transform3D]
	var tries := 0
	var spread := Island.SIZE * 0.42
	while trunks.size() < TREE_COUNT and tries < TREE_COUNT * 24:
		tries += 1
		var x := rng.randf_range(-spread, spread)
		var z := rng.randf_range(-spread, spread)
		var y := Island.height(x, z)
		var slope := absf(Island.height(x + 1.0, z) - y) + absf(Island.height(x, z + 1.0) - y)
		if Island.flat_distance(x, z) < 8.0 or y < Island.SEA_LEVEL + 0.5 or y > 75.0 or slope > 0.9:
			continue
		var s := rng.randf_range(0.8, 1.4)
		var base := Vector3(x, y, z)
		trunks.append(Transform3D(Basis.from_scale(Vector3.ONE * s), base + Vector3(0, 1.3 * s, 0)))
		var leaf := rng.randi() % LEAVES.size()
		if not crowns.has(leaf):
			crowns[leaf] = []
		crowns[leaf].append(Transform3D(Basis.from_scale(Vector3.ONE * s), base + Vector3(0, 3.2 * s, 0)))
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.18
	trunk_mesh.bottom_radius = 0.28
	trunk_mesh.height = 2.6
	trunk_mesh.radial_segments = 8
	trunk_mesh.material = Palette.toon(Color("8a5a3c"))
	add_child(_multimesh(trunk_mesh, trunks))
	for leaf in crowns:
		var crown := SphereMesh.new()
		crown.radius = 1.5
		crown.height = 2.8
		crown.radial_segments = 12
		crown.rings = 6
		crown.material = Palette.toon(LEAVES[leaf])
		add_child(_multimesh(crown, crowns[leaf]))


func _multimesh(mesh: Mesh, xforms: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	return mmi
