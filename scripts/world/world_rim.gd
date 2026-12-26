class_name WorldRim
extends Node3D
## Where the sea ends: it runs over a rim, all the way round, and falls into the clouds, for Moonwell
## is an island in the sky as all the others are. Those can be seen from here, a long way off, on a clear day.
## The line of the rim is written twice: here (`reach`), and in sea.gdshader.

const FLOOR := -92.0
const CLOUDS := preload("res://scripts/world/cloud_sea.gdshader")
const FALLS := preload("res://scripts/world/rim_falls.gdshader")
const FAR := preload("res://scripts/world/far_isles.gdshader")

static var tone: ShaderMaterial        # the clouds; DayNight gives both of these the colours of the hour
static var isles: ShaderMaterial

static var falls: ShaderMaterial
var _clear := 0.0                      # the air out there: it lifts, once the island is well again


## How far it is from the middle of the island to the rim, that way.
static func reach(a: float) -> float:
	return 820.0 + 24.0 * sin(3.0 * a + 1.0) + 13.0 * sin(7.0 * a + 2.0) + 6.0 * sin(17.0 * a) + 2.5 * sin(41.0 * a + 0.6)


static func over(x: float, z: float) -> bool:
	return Vector2(x, z).length() > reach(atan2(z, x))


func _ready() -> void:
	_clouds()
	_curtain()
	_spray()
	isles = ShaderMaterial.new()
	isles.shader = FAR
	_show(FarIsles.mesh(), isles)
	_clear = 1.0 if StoryState.has_flag("chapter_8") else 0.0
	isles.set_shader_parameter("clear", _clear)


func _process(delta: float) -> void:
	var clear := 1.0 if StoryState.has_flag("chapter_8") else 0.0
	if clear != _clear:
		_clear = move_toward(_clear, clear, delta / 20.0)
		isles.set_shader_parameter("clear", _clear)
	var eye := get_viewport().get_camera_3d()
	visible = eye == null or eye.global_position.y < 430.0


func _show(mesh: Mesh, paint: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


static func _ring(spokes: int, rows: Array, at: Callable) -> ArrayMesh:
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var faces := PackedInt32Array()
	for t: float in rows:
		for j in spokes + 1:
			points.append(at.call(TAU * j / spokes, t))
			uvs.append(Vector2(float(j) / spokes, t))
	for i in rows.size() - 1:
		for j in spokes:
			var a := i * (spokes + 1) + j
			var b := a + spokes + 1
			faces.append_array([a, b, a + 1, a + 1, b, b + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = faces
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _clouds() -> void:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	noise.frequency = 0.03
	noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	var picture := noise.get_seamless_image(256, 256, true)
	picture.generate_mipmaps()
	tone = ShaderMaterial.new()
	tone.shader = CLOUDS
	tone.set_shader_parameter("bumps", ImageTexture.create_from_image(picture))
	tone.set_shader_parameter("gap", Vector4(0, 0, 1, 1))
	tone.set_shader_parameter("melt", Vector2(1100, 3300))
	tone.set_shader_parameter("tall", 74.0)
	tone.set_shader_parameter("bowl", 74.0)
	tone.set_shader_parameter("broad", 2.6)
	var rows := []
	for i in 61:
		rows.append(i / 60.0)
	var sea := _show(_ring(240, rows, func(a: float, t: float) -> Vector3:
		var r := 770.0 + 1100.0 * t + 1700.0 * pow(t, 3.0)
		return Vector3(cos(a) * r, 0, sin(a) * r)), tone)
	sea.position.y = FLOOR
	sea.custom_aabb = AABB(Vector3(-3600, -20, -3600), Vector3(7200, 160, 7200))


func _curtain() -> void:
	falls = ShaderMaterial.new()
	falls.shader = FALLS
	_show(_ring(720, [0.0, 0.04, 0.12, 0.25, 0.45, 0.7, 1.0], func(a: float, t: float) -> Vector3:
		var r := reach(a) - 1.5 + 13.0 * sqrt(t)
		return Vector3(cos(a) * r, Island.SEA_LEVEL - 0.02 - 112.0 * t, sin(a) * r)), falls)


## Spray along the rim, and a little cloud under each of the islands out there.
func _spray() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var puffs := []
	for k in 84:
		var a := TAU * (k + rng.randf() * 0.8) / 84.0
		var r := reach(a) + rng.randf_range(8, 30)
		var wide := rng.randf_range(56, 104)
		puffs.append([Vector3(cos(a) * r, rng.randf_range(-62, -10), sin(a) * r), Vector2(wide, wide * 0.36), 0.62])
	for one: Array in FarIsles.LIST:
		for k in 6:
			var a := TAU * k / 6.0 + rng.randf()
			var wide: float = one[1] * rng.randf_range(0.9, 1.5)
			puffs.append([one[0] + Vector3(cos(a) * one[1], -one[1] * rng.randf_range(0.5, 0.9), sin(a) * one[1]), Vector2(wide, wide * 0.34), 0.7])
	var quad := QuadMesh.new()
	quad.material = Mist.tint
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = puffs.size()
	for i in puffs.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(puffs[i][1].x, puffs[i][1].y, 1.0)), puffs[i][0]))
		mm.set_instance_custom_data(i, Color(rng.randf(), puffs[i][2], 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-3000, -120, -3000), Vector3(6000, 500, 6000))
	add_child(node)
