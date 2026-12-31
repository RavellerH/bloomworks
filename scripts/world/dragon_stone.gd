class_name DragonStone
extends DragonBody
## The old bones as they are found: three hundred years of rock and snow on them, and pines along her brow.
## From the town it's one more shoulder of the mountain.

var _mat := ShaderMaterial.new()
var _veil: MultiMeshInstance3D
var _white := ShaderMaterial.new()


func _ready() -> void:
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st.set_uv2(Vector2.ZERO)
	var rock := Color(1, 1, 1, 1)
	var bare := Color(0.35, 1, 1, 0.5)
	_place(CROWN.map(func(r: Array) -> Array: return [r[0], r[1] * 0.97, r[2] * 0.96, rock, rock]), 72, 0.0)
	_place(JAW.map(func(r: Array) -> Array: return [r[0], r[1] * 0.96, r[2] * 0.94, rock, rock]), 48, 0.0)
	for s: float in [-1.0, 1.0]:
		_place([[Vector3(s * 0.44, 1.06, 2.05), 0.10, 0.08, rock, rock], [Vector3(s * 0.72, 1.40, 1.45), 0.26, 0.20, rock, rock], [Vector3(s * 1.0, 1.42, 0.72), 0.30, 0.22, rock, rock], [Vector3(s * 1.18, 1.10, -0.05), 0.14, 0.12, rock, rock]], 18, 0.0)
		_place([[Vector3(s * 0.62, 0.02, 2.55), 0.10, 0.08, rock, rock], [Vector3(s * 0.90, 0.08, 1.45), 0.25, 0.20, rock, rock], [Vector3(s * 1.14, 0.04, 0.40), 0.34, 0.30, rock, rock], [Vector3(s * 1.18, 0.0, -0.55), 0.16, 0.14, rock, rock]], 18, 0.0)
		_place([[Vector3(s * 0.62, 1.10, -0.20), 0.56, 0.56, rock, rock], [Vector3(s * 0.70, 1.75, -0.60), 0.42, 0.42, rock, rock], [Vector3(s * 0.88, 2.35, -1.20), 0.26, 0.26, rock, rock], [Vector3(s * 0.98, 2.72, -1.62), 0.10, 0.10, rock, rock], [Vector3(s * 1.0, 2.78, -1.70), 0.02, 0.02, rock, rock]], 18, 0.0)      # what weather has left of her horns
	var size := _size()
	for i in spine.size():
		var r := size * lerpf(0.60, 0.42, i / (spine.size() - 1.0))
		var way := _ahead(i)
		var up := _across(i).cross(way).normalized()
		Loft.skin(_st, [[spine[i] - way * r * 1.25, r * 0.5, r * 0.5, rock, rock], [spine[i], r, r * 0.9, rock, rock], [spine[i] + way * r * 1.25, r * 0.5, r * 0.5, rock, rock]], 16, true, 0.0)
		Loft.skin(_st, [[spine[i], r * 0.7, r * 0.45, rock, rock], [spine[i] + up * r * 1.6 + way * r * 0.3, r * 0.45, r * 0.3, rock, rock], [spine[i] + up * r * 2.5 + way * r * 0.8, 0.2, 0.2, rock, rock]], 10, true, 0.0)
		if i >= 3 and i <= 15:
			var reach := size * 1.10
			for s: float in [-1.0, 1.0]:
				var rib := []
				for k in 9:
					var u := 2.3 * k / 8.0
					rib.append([spine[i] + _across(i) * s * sin(u) * reach - Vector3(0, (1.0 - cos(u)) * reach, 0), lerpf(0.075, 0.03, k / 8.0) * size, lerpf(0.10, 0.04, k / 8.0) * size, bare, bare])
				Loft.skin(_st, rib, 10, true, 0.0, 3)
	_st.index()
	var body := MeshInstance3D.new()
	var mesh := _st.commit()
	_st = null
	body.mesh = Palette.with_lods(mesh)
	_mat.shader = load("res://scripts/world/dragon_stone.gdshader")
	_mat.set_shader_parameter("right_eye", head * Vector3(0.98, 0.80, 1.05))
	_mat.set_shader_parameter("left_eye", head * Vector3(-0.98, 0.80, 1.05))
	_mat.set_shader_parameter("hollow", size * 0.52)
	_mat.set_shader_parameter("chips", size * 0.11)
	body.material_override = _mat
	add_child(body)
	_pines(mesh)
	_clouds()
	_like_the_mountain.call_deferred()


## The highest top of Frostpeak, for all that anybody knows: it has never once been out of the clouds.
func _clouds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = QuadMesh.new()
	many.instance_count = 54
	for i in many.instance_count:
		var a := rng.randf() * TAU
		var z := rng.randf_range(-1.6, 3.6)
		var wide := rng.randf_range(58.0, 96.0)
		var out := lerpf(2.3, 1.3, clampf(z / 3.6, 0.0, 1.0))
		var at := head * Vector3(cos(a) * out, 0.25 + sin(a) * 1.25 + (0.9 if z < 0.5 else 0.0), z)
		at.y = maxf(at.y, 52.0)
		many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(wide, wide * 0.52, 1.0)), at))
		many.set_instance_custom_data(i, Color(rng.randf(), rng.randf_range(0.75, 1.0), 0, 0))
	_white.shader = load("res://scripts/world/mist.gdshader")
	_veil = MultiMeshInstance3D.new()
	_veil.multimesh = many
	_veil.material_override = _white
	_veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_veil.custom_aabb = AABB(head.origin - Vector3.ONE * 200.0, Vector3.ONE * 400.0)
	add_child(_veil)
	veil(not StoryState.has_flag("chapter_5"), 0.0)


func _process(_delta: float) -> void:
	if _veil.visible:
		var height := sin((Town.hour() - 6.0) / 24.0 * TAU)
		var day := smoothstep(-0.12, 0.25, height)
		var low := pow(1.0 - absf(height), 5.0) * smoothstep(-0.2, 0.05, height)
		_white.set_shader_parameter("light", Color("4c588c").lerp(Color("f0dfd4"), day).lerp(Color("f2c0a0"), low * 0.6))
		_white.set_shader_parameter("shade", Color("2a3360").lerp(Color("c4aecb"), day).lerp(Color("a87898"), low * 0.6))


func veil(on: bool, seconds: float) -> void:
	if seconds > 0.0:
		_veil.visible = true
		var going := create_tween()
		going.tween_method(func(k: float): _white.set_shader_parameter("thin", k), 0.0 if on else 1.0, 1.0 if on else 0.0, seconds)
		going.tween_callback(func(): _veil.visible = on)
	else:
		_veil.visible = on
		_white.set_shader_parameter("thin", 1.0)


## The ground's own pictures, once there is ground.
func _like_the_mountain() -> void:
	var grounds := get_tree().root.find_children("*", "Terrain3D", true, false)
	if grounds.is_empty():
		return
	_mat.set_shader_parameter("rock", grounds[0].assets.get_texture_asset(0).albedo_texture)
	_mat.set_shader_parameter("snow", grounds[0].assets.get_texture_asset(3).albedo_texture)


func _pines(mesh: ArrayMesh) -> void:
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var ways: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var back := head.affine_inverse()
	var spots: Array[Vector3] = []
	for i in 6000:
		var k := rng.randi() % points.size()
		var here := back * points[k]
		if spots.size() >= 70 or ways[k].y < 0.72 or absf(here.z) > 2.6 or here.y < 0.5 or here.y > 1.75 or points[k].y < 60.0:
			continue
		if spots.all(func(p: Vector3) -> bool: return p.distance_to(points[k]) > 4.5):
			spots.append(points[k])
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	var kit := Foliage.new()
	many.mesh = kit._pine_mesh()
	kit.free()
	many.instance_count = spots.size()
	for i in spots.size():
		var tall := rng.randf_range(1.3, 2.4)
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * tall), spots[i] - Vector3(0, 2.4, 0)))
	var trees := MultiMeshInstance3D.new()
	trees.multimesh = many
	trees.material_override = Palette.vertex_paint()
	add_child(trees)


func _set_fill(_value: float) -> void:
	pass
