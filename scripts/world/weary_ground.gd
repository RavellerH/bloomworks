class_name WearyGround
extends Node3D
## The tired places on the island (BloomWalk.WEARY): a grey patch with dry stalks on it, until the witch
## walks over it with the spell of Bloom. Then it is the best bit of garden for miles, and stays so.

var _all := {}               # id -> [grey, green]


func _ready() -> void:
	add_to_group("weary")
	var rng := RandomNumberGenerator.new()
	for id: String in BloomWalk.WEARY:
		rng.seed = hash(id)
		var c: Vector2 = BloomWalk.WEARY[id][0]
		var r: float = BloomWalk.WEARY[id][1]
		var grey := Node3D.new()
		add_child(grey)
		for i in 26:
			var p := c + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * r
			var stalk := Palette.cyl(0.006, 0.02, rng.randf_range(0.3, 0.8), Color("8f8478"), Vector3(p.x, Island.height(p.x, p.y) + 0.25, p.y))
			stalk.rotation = Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5))
			stalk.visibility_range_end = 70.0
			grey.add_child(stalk)
		var items := []
		for i in 190:
			var p := c + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * (r + 1.5)
			items.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.9, 1.5)), Vector3(p.x, Island.height(p.x, p.y), p.y)), BloomWalk.TINTS[rng.randi() % 7]])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = BloomWalk.plant()
		mm.instance_count = items.size()
		for i in items.size():
			mm.set_instance_transform(i, items[i][0])
			mm.set_instance_custom_data(i, items[i][1])
		var green := MultiMeshInstance3D.new()
		green.multimesh = mm
		var mat := ShaderMaterial.new()
		mat.shader = Foliage.SHADER
		mat.set_shader_parameter("sway", 0.2)
		mat.set_shader_parameter("tint_leaves", false)
		mat.set_shader_parameter("flat_normals", true)
		mat.set_shader_parameter("on_land", true)
		mat.set_shader_parameter("glow", 0.18)
		green.material_override = mat
		green.visibility_range_end = 130.0
		green.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(green)
		_all[id] = [grey, green]
	_show()
	StoryState.changed.connect(_show)


func _show() -> void:
	for id: String in _all:
		var up: bool = StoryState.has_flag("weary:" + id)
		_all[id][0].visible = not up
		_all[id][1].visible = up


func bloom(id: String) -> void:
	_show()
	var green: Node3D = _all[id][1]
	var c: Vector2 = BloomWalk.WEARY[id][0]
	green.scale = Vector3(1, 0.05, 1)
	green.position.y = Island.height(c.x, c.y) * 0.95
	var tw := green.create_tween().set_parallel()
	tw.tween_property(green, "scale:y", 1.0, 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(green, "position:y", 0.0, 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
