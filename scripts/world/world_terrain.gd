class_name WorldTerrain
extends Node3D
## The island's ground: a Terrain3D with grass and rock blended by slope (auto shader) and dirt
## paths painted through town, plus sea, lake water and forests on the hills.
## The terrain is baked to res://terrain/ (tools/bake_terrain.gd) so it can be sculpted and painted
## in the editor (open terrain/terrain.scn); without a bake it is generated from Island.height.

## Soft cel-shaded bands (dark → light) to sit with the toon buildings, plus tiny blossoms in the grass.
const GRASS := [Color("7cab61"), Color("8bb969"), Color("9ac572"), Color("aacf7e")]
const GRASS_SPECKS := [Color("fff4e0"), Color("f4b6cf"), Color("c9b8ec"), Color("ffe08a")]
const ROCK := [Color("75687f"), Color("8b7b8f"), Color("a1909c"), Color("b8a6a6")]
const PATH := [Color("b08a68"), Color("c29c78"), Color("d0ad88"), Color("dcbf9c")]
const PATH_SPECKS := [Color("f4e6dc"), Color("8f7d6a"), Color("e8d2b8")]
const SNOW := [Color("c9d3e6"), Color("dde4f0"), Color("eef2fa"), Color("ffffff")]
const SAND := [Color("dcb886"), Color("e6c493"), Color("efd1a3"), Color("f6deb6")]
const SANDSTONE := [Color("a8583a"), Color("bf6c45"), Color("d48256"), Color("e29a6a")]
const ASH := [Color("3f3236"), Color("4d3d40"), Color("5c4a4b"), Color("6d5856")]
const MUD := [Color("57553b"), Color("656343"), Color("74714c"), Color("837f56")]
const MOSS := [Color("4c8644"), Color("59964e"), Color("66a457"), Color("74b061")]
const BLOSSOM := [Color("8fbf6a"), Color("9fca75"), Color("afd482"), Color("bfdc90")]
const BLOSSOM_SPECKS := [Color("ffb7d5"), Color("ff9cc6"), Color("ffd9e8"), Color("fff4e0")]
const LAVA := [Color("b8381a"), Color("d85628"), Color("ee8034"), Color("ffae48")]
const GLOAM := [Color("5a5698"), Color("6865a9"), Color("7775b8"), Color("8886c6")]
const GLOAM_SPECKS := [Color("c9b6ff"), Color("e8dcff"), Color("8fd3ff")]
const SEA := preload("res://scripts/world/sea.gdshader")
const BAKED := "res://terrain/terrain.scn"
const BAKED_DATA := "res://terrain/data"
const TREE_COUNT := 900
## Chance a tree survives in each biome ("" = open countryside).
const TREE_CHANCE := {"": 0.45, "elder": 1.0, "grove": 0.15, "bamboo": 0.1, "marsh": 0.15, "fields": 0.15, "coast": 0.35, "lake": 0.4}
const TREE_SEED := 21
const GROUND_SHADER := preload("res://scripts/world/terrain.gdshader")
const FOREST := preload("res://scripts/world/forest_meshes.gd")

var terrain: Terrain3D
## Ignore an existing bake and build from Island.height (the bake tool sets this).
var regenerate := false


func _ready() -> void:
	if not regenerate and ResourceLoader.exists(BAKED):
		terrain = load(BAKED).instantiate()
		add_child(terrain)
		terrain.collision_mode = Terrain3DCollision.FULL_GAME
		Island.data = terrain.data
		terrain.add_to_group("land")
		Drawn.lines.clear()
		Shaping.wipe(get_tree())   # what was shaped in the last game that was open
	else:
		_generate()
	if not regenerate:
		terrain.material.shader_override = GROUND_SHADER
		terrain.material.shader_override_enabled = true
		terrain.material.set_shader_param("stone_map", load("res://assets/textures/rock.png"))
		terrain.material.set_shader_param("ground_map", load("res://assets/textures/ground.png"))
	var sea := MeshInstance3D.new()
	sea.mesh = _sheet()
	sea.material_override = ShaderMaterial.new()
	sea.material_override.shader = SEA
	sea.custom_aabb = AABB(Vector3(-4000, -2, -4000), Vector3(8000, 4, 8000))   # it goes with the eye (sea.gdshader)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sea.position.y = Island.SEA_LEVEL
	add_child(sea)
	_far_bed()
	_plant_forest()
	_plant_meadow_edges()
	_publish_ground()


## The ground is drawn finest round whichever camera is looking: the scenes and the telescope have their own.
func _process(_delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye and terrain and terrain.get_camera() != eye:
		terrain.set_camera(eye)


## The sea bed goes on past the edge of the terrain as far as the rim, so that its edge doesn't show through the water.
func _far_bed() -> void:
	var half := Island.SIZE / 2.0
	var sand := StandardMaterial3D.new()
	sand.albedo_color = Color(0.60, 0.50, 0.33).linear_to_srgb()
	sand.roughness = 1.0
	sand.cull_mode = BaseMaterial3D.CULL_DISABLED
	var bed := MeshInstance3D.new()
	bed.mesh = WorldRim._ring(180, [0.0, 1.0], func(a: float, t: float) -> Vector3:
		var r := lerpf(half - 6.0, WorldRim.reach(a) - 4.0, t)
		return Vector3(cos(a) * r, 0, sin(a) * r))
	bed.material_override = sand
	bed.position.y = -10.03
	bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bed)


## Rings of water round the eye, close together near it and wide apart toward the horizon.
static func _sheet() -> ArrayMesh:
	const AROUND := 96
	var radii: Array[float] = [0.0]
	while radii[-1] < 1650.0:
		radii.append(radii[-1] + maxf(0.6, radii[-1] * 0.075))
	var points := PackedVector3Array()
	var faces := PackedInt32Array()
	for r in radii:
		for k in AROUND:
			points.append(Vector3(cos(k * TAU / AROUND) * r, 0, sin(k * TAU / AROUND) * r))
	for i in radii.size() - 1:
		for k in AROUND:
			var a := i * AROUND + k
			var b := i * AROUND + (k + 1) % AROUND
			faces.append_array([a, a + AROUND, b, b, a + AROUND, b + AROUND])
	var normals := PackedVector3Array()
	normals.resize(points.size())
	normals.fill(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = faces
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## A coarse height map of the island for shaders (walls darken and green where they meet the ground).
func _publish_ground() -> void:
	var n := 256
	var span := float(Island.SIZE)
	var img := Image.create(n, n, false, Image.FORMAT_RF)
	for z in n:
		for x in n:
			img.set_pixel(x, z, Color(Island.height((x + 0.5) / n * span - span / 2.0, (z + 0.5) / n * span - span / 2.0), 0, 0))
	RenderingServer.global_shader_parameter_set("ground_height", ImageTexture.create_from_image(img))
	RenderingServer.global_shader_parameter_set("ground_rect", Vector4(-span / 2.0, -span / 2.0, span, span))


## Saves the terrain as res://terrain/: region data plus a scene holding the configured node.
func bake() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BAKED_DATA))
	terrain.data.save_directory(BAKED_DATA)
	var copy := terrain.duplicate() as Terrain3D
	copy.data_directory = BAKED_DATA
	copy.collision_mode = Terrain3DCollision.DYNAMIC_EDITOR
	var scene := PackedScene.new()
	scene.pack(copy)
	ResourceSaver.save(scene, BAKED)
	copy.free()


func _generate() -> void:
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
	terrain.assets.set_texture_asset(0, _texture_asset("Rock", ROCK, 0.09, []))
	terrain.assets.set_texture_asset(1, _texture_asset("Grass", GRASS, 0.09, GRASS_SPECKS))
	terrain.assets.set_texture_asset(2, _texture_asset("Path", PATH, 0.12, PATH_SPECKS))
	# The rest follow Biomes.Tex.
	var more := [["Snow", SNOW, []], ["Sand", SAND, PATH_SPECKS], ["Sandstone", SANDSTONE, []], ["Ash", ASH, []],
		["Mud", MUD, []], ["Moss", MOSS, GRASS_SPECKS], ["Blossom", BLOSSOM, BLOSSOM_SPECKS], ["Lava", LAVA, []], ["Gloam", GLOAM, GLOAM_SPECKS]]
	for i in more.size():
		terrain.assets.set_texture_asset(3 + i, _texture_asset(more[i][0], more[i][1], 0.09, more[i][2]))

	var half := Island.SIZE / 2
	var n := Island.SIZE
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	var img := Image.create_empty(n, n, false, Image.FORMAT_RF)
	for x in n:
		for z in n:
			var h := Island.height(x - half, z - half)
			heights[z * n + x] = h
			img.set_pixel(x, z, Color(h, 0, 0, 1))
	var control := Image.create_empty(n, n, false, Image.FORMAT_RF)
	for x in n:
		for z in n:
			var h := heights[z * n + x]
			var slope := maxf(absf(heights[z * n + mini(x + 1, n - 1)] - h), absf(heights[mini(z + 1, n - 1) * n + x] - h))
			var t: Array = Biomes.paint(x - half, z - half, h, slope)
			var bits := Terrain3DUtil.enc_base(t[0]) | Terrain3DUtil.enc_overlay(t[1]) | Terrain3DUtil.enc_blend(t[2])
			control.set_pixel(x, z, Color(Terrain3DUtil.as_float(bits), 0, 0, 1))
	terrain.data.import_images([img, control, null], Vector3(-half, 0, -half), 0.0, 1.0)
	_paint_paths()


## Dirt paths through town: the gate lane, round the plaza, Main Street, Uptown and up to each
## door. Edges wobble with noise so they read as worn ground, not stripes, and the grass gives way over
## a couple of metres: the ground is painted a metre at a time, and a hard edge would show every step.
func _paint_paths() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.15
	var shapes: Array = [
		[Vector2(0, -44), Vector2(0, -78), 3.2],
		[Vector2(0, -104), Vector2(0, -146), 6.5], [Vector2(-22, -124), Vector2(22, -124), 3.0],
		[Vector2(0, -142), Vector2(0, -168), 8.0], [Vector2(-30, -158), Vector2(16, -158), 2.6],
		[Vector2(-13, -96), Vector2(-30, -92), 1.8], [Vector2(13, -96), Vector2(30, -92), 1.8],
		[Vector2(-13, -84), Vector2(-30, -84), 1.8], [Vector2(13, -84), Vector2(30, -84), 1.8],
	]
	var town: Node = get_node_or_null("/root/Town")
	if town == null:
		town = load("res://scripts/town/town.gd").new()
		town.queue_free()
	for id in town.BUILDINGS:
		var d: Array = town.door(id)
		var door := Vector2(d[0].x, d[0].z)
		var out := Vector2(d[1].x, d[1].z)
		shapes.append([door + out * 0.5, door + out * 5.0, 1.3])
	var within := {}   # how far inside the path's edge each metre of ground is
	for shape in shapes:
		var a: Vector2 = shape[0]
		var b: Vector2 = shape[1]
		var r: float = shape[2]
		var lo := a.min(b) - Vector2(r + 3, r + 3)
		var hi := a.max(b) + Vector2(r + 3, r + 3)
		for x in range(floori(lo.x), ceili(hi.x) + 1):
			for z in range(floori(lo.y), ceili(hi.y) + 1):
				var p := Vector2(x, z)
				var t := clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 0.001), 0.0, 1.0)
				var inside := r + noise.get_noise_2d(x, z) * 1.1 - p.distance_to(a + (b - a) * t)
				within[Vector2i(x, z)] = maxf(inside, within.get(Vector2i(x, z), -9.0) as float)
	# A worn, uneven fringe of dirt round the plaza's edge.
	var plaza: Vector3 = town.PLAZA
	for x in range(-26, 27):
		for z in range(-26, 27):
			var r := Vector2(x, z).length()
			var edge: float = town.plaza_radius(atan2(z, x))
			if r < edge - 1.0:
				continue
			var cell := Vector2i(roundi(plaza.x) + x, roundi(plaza.z) + z)
			var inside := edge + 0.4 + maxf(0.0, noise.get_noise_2d(x * 2.0 + 50.0, z * 2.0)) * 3.2 - r
			within[cell] = maxf(inside, within.get(cell, -9.0) as float)
	# Where the caravan camps, it's trodden: round the fire, before the counter and at every door, and in from the road.
	var camp: Vector2 = Island.PEAK_SITES.camp[0]
	for worn: Array in [[Vector2(0, 0), Vector2(0, 0), 3.0], [Vector2(-5.4, -1.6), Vector2(-3.6, -1.2), 1.7], [Vector2(-3.6, -1.2), Vector2(0, 0), 1.2],
			[Vector2(3.0, -5.0), Vector2(1.0, -1.0), 1.0], [Vector2(6.2, -0.8), Vector2(1.0, 0), 1.0], [Vector2(3.0, 5.4), Vector2(0.6, 1.0), 1.0],
			[Vector2(-21, -5), Vector2(-12, -1.5), 1.2], [Vector2(-12, -1.5), Vector2(-5, -0.8), 1.4], [Vector2(-2.6, -9.6), Vector2(-7.5, -7.6), 0.7]]:
		var a: Vector2 = camp + worn[0]
		var b: Vector2 = camp + worn[1]
		for x in range(floori(minf(a.x, b.x)) - 6, ceili(maxf(a.x, b.x)) + 7):
			for z in range(floori(minf(a.y, b.y)) - 6, ceili(maxf(a.y, b.y)) + 7):
				var p := Vector2(x, z)
				var t := clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 0.001), 0.0, 1.0)
				var inside: float = worn[2] + noise.get_noise_2d(x * 3.0, z * 3.0) * 1.6 - p.distance_to(a + (b - a) * t)
				within[Vector2i(x, z)] = maxf(minf(inside, 0.9), within.get(Vector2i(x, z), -9.0) as float)
	for cell: Vector2i in within:
		var much: float = 0.5 + within[cell] / 2.4
		if much <= 0.0:
			continue
		var at := Vector3(cell.x, 0, cell.y)
		terrain.data.set_control_auto(at, false)
		if much >= 1.0:
			terrain.data.set_control_base_id(at, Biomes.Tex.PATH)
			terrain.data.set_control_blend(at, 0.0)
			continue
		if terrain.data.get_control_blend(at) > 0.5:
			terrain.data.set_control_base_id(at, terrain.data.get_control_overlay_id(at))
		terrain.data.set_control_overlay_id(at, Biomes.Tex.PATH)
		terrain.data.set_control_blend(at, much)
	terrain.data.update_maps(Terrain3DRegion.TYPE_CONTROL)


## What the ground is painted with here: the one there is most of, where a path runs out into grass.
static func ground(at: Vector3) -> int:
	if Island.data.get_control_overlay_id(at) == Biomes.Tex.PATH and Island.data.get_control_blend(at) > 0.5:
		return Biomes.Tex.PATH
	return Island.data.get_control_base_id(at)


## A tiling painterly texture: noise split into soft cel bands, albedo with height in alpha, plus a
## flat normal map with roughness in alpha. `specks` scatters tiny blossoms.
func _texture_asset(asset_name: String, colors: Array, uv_scale: float, specks: Array) -> Terrain3DTextureAsset:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.03
	var px := 256
	var albedo := Image.create_empty(px, px, false, Image.FORMAT_RGBA8)
	var normal := Image.create_empty(px, px, false, Image.FORMAT_RGBA8)
	var bands := colors.size() - 1
	for x in px:
		for y in px:
			var a := TAU * x / px
			var b := TAU * y / px
			# Sample the noise on a torus so the texture tiles seamlessly.
			var n := noise.get_noise_3d(cos(a) * 40.0, sin(a) * 40.0 + cos(b) * 40.0, sin(b) * 40.0) * 0.5 + 0.5
			var fleck := noise.get_noise_3d(cos(a) * 160.0, sin(a) * 160.0 + cos(b) * 160.0, sin(b) * 160.0)
			var t := clampf((n - 0.2) / 0.6 + 0.08 * fleck, 0.0, 0.999) * bands
			var band := floori(t)
			var c: Color = colors[band].lerp(colors[band + 1], smoothstep(0.42, 0.58, t - band))
			c.a = n
			albedo.set_pixel(x, y, c)
			normal.set_pixel(x, y, Color(0.5, 0.5, 1.0, 0.95))
	if not specks.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = 41
		for i in 70:
			var center := Vector2i(rng.randi_range(0, px - 1), rng.randi_range(0, px - 1))
			var color: Color = specks[i % specks.size()]
			for d in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var p: Vector2i = (center + d + Vector2i(px, px)) % px
				var keep := albedo.get_pixelv(p).a
				albedo.set_pixelv(p, Color(color, keep) if d == Vector2i.ZERO else Color(color.lerp(albedo.get_pixelv(p), 0.45), keep))
	albedo.generate_mipmaps()
	normal.generate_mipmaps()
	var ta := Terrain3DTextureAsset.new()
	ta.name = asset_name
	ta.albedo_texture = ImageTexture.create_from_image(albedo)
	ta.normal_texture = ImageTexture.create_from_image(normal)
	ta.uv_scale = uv_scale
	return ta


## Clustered canopies on the hills, clear of the build zones, water and steep cliffs.
func _plant_forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = TREE_SEED
	var trees: Array[Transform3D] = []
	var tries := 0
	var spread := Island.SIZE * 0.42
	while trees.size() < TREE_COUNT and tries < TREE_COUNT * 40:
		tries += 1
		var x := rng.randf_range(-spread, spread)
		var z := rng.randf_range(-spread, spread)
		var y := Island.height(x, z)
		var slope := absf(Island.height(x + 1.0, z) - y) + absf(Island.height(x, z + 1.0) - y)
		if Vector2(x, z).distance_to(Biomes.REEF) < Biomes.REEF_REACH or Island.flat_distance(x, z) < 8.0 or y < Island.SEA_LEVEL + 0.5 or y > 75.0 or slope > 0.9:
			continue
		if rng.randf() > TREE_CHANCE.get(Biomes.dominant(x, z), 0.0) or Biomes.river_distance(x, z) < Biomes.RIVER_WIDTH + 3.0:
			continue
		var s := rng.randf_range(0.8, 1.4)
		var turn := Basis(Vector3.UP, rng.randf() * TAU)
		if not Countryside.taken(Vector2(x, z), 1.5) and not WildPatches.keeps(Vector2(x, z), 1.0) and not WeaversLane.keeps(Vector2(x, z)):
			trees.append(Transform3D(turn.scaled_local(Vector3.ONE * s), Vector3(x, y - 0.08, z)))
	# A gentle tree line frames the starter meadow without filling its building cells.
	for i in 43:
		var a := i * TAU / 43.0 + rng.randf_range(-0.05, 0.05)
		var r := rng.randf_range(49.0, 70.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		if Island.flat_distance(p.x, p.z) < 4.0:
			continue
		p.y = Island.height(p.x, p.z) - 0.08
		var s := rng.randf_range(0.75, 1.16)
		if not Countryside.taken(Vector2(p.x, p.z), 1.5) and not WildPatches.keeps(Vector2(p.x, p.z), 1.0) and not WeaversLane.keeps(Vector2(p.x, p.z)):
			trees.append(Transform3D(Basis(Vector3.UP, a).scaled_local(Vector3.ONE * s), p))
	FOREST.plant(self, trees)


func _plant_meadow_edges() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 137
	var groups: Array = [[], [], []]
	# Keep the factory meadow and road navigable; grass frames the buildable area.
	for i in 3700:
		var angle := rng.randf_range(0, TAU)
		var radius := rng.randf_range(39.0, 83.0)
		var x := cos(angle) * radius
		var z := sin(angle) * radius
		if absf(x) < 11.0 and z < 0.0 or Island.flat_distance(x, z) < 0.2:
			continue
		var y := Island.height(x, z)
		if y < Island.SEA_LEVEL + 0.2 or absf(Island.height(x + 0.7, z) - y) > 0.38:
			continue
		var scale := rng.randf_range(0.64, 1.45)
		var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled_local(Vector3.ONE * scale)
		if Countryside.taken(Vector2(x, z)) or WildPatches.keeps(Vector2(x, z)):
			continue
		groups[i % groups.size()].append(Transform3D(basis, Vector3(x, y - 0.04, z)))
	var blades := ShaderMaterial.new()
	blades.shader = Foliage.SHADER
	blades.set_shader_parameter("sway", 0.2)
	blades.set_shader_parameter("flat_normals", true)
	blades.set_shader_parameter("on_land", true)
	blades.set_shader_parameter("calm", 55.0)
	for i in groups.size():
		var batch := _multimesh(Foliage.tuft(7, 2, 1.25), groups[i], Color(0.92 + 0.08 * i, 1.0, 0.86 + 0.05 * i))
		batch.material_override = blades
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		batch.add_to_group("growing")
		add_child(batch)


func _multimesh(mesh: Mesh, xforms: Array, tint := Color.WHITE) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_custom_data(i, tint)
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	return mmi
