extends CharacterBody3D
## An unnamed townsperson who drifts between spots on one tier of town: strolling, chatting,
## browsing stalls, sitting on benches. One of four plain Folk bodies, their cloth recoloured.

const ANIMS := preload("res://assets/animations/ual_standard.glb")
const MATERIAL_SLOTS := {"Wear_main": "top", "Wear_trim": "bottom", "Shoes": "shoes"}
const BODIES := ["Folk_A", "Folk_B", "Folk_C", "Folk_D"]
const HATS := ["", "", "", "beret", "flower_crown", "straw_hat"]
const CLOTH := [Color("ffd1e6"), Color("c9b6ff"), Color("9fd8ff"), Color("b8e6a0"), Color("ffe3a3"), Color("ffb38a"), Color("c98a6a"), Color("a7a1c8"), Color("f4a6a6"), Color("8fae7a"), Color("7f9fc4")]
const CLIPS := {"idle": &"ual/Idle", "talk": &"ual/Idle_Talking", "sit": &"ual/Sitting_Idle", "kneel": &"ual/Fixing_Kneeling"}
const WALK_SPEED := 1.3
const GRAVITY := 14.0
const SHOW_RANGE := 40.0
const FAR_STEPS := 4        # out of sight they walk in steps this many ticks long

## Each spot: [position, facing, activity]. "sit" spots are bench seats.
var spots: Array = []
var seed_value := 0
var night_owl := false

var _rng := RandomNumberGenerator.new()
var _model: Node3D
var _anim: AnimationPlayer
var _target := -1
var _sitting := -1
var _wait := 0.0
var _stuck := 0.0
var _cull_timer := 0.0
var _away := 0.0
var _saved := [0.0]
var _far := false
var _settled := false      # standing on the ground with nowhere to go: nothing to work out


func _ready() -> void:
	_rng.seed = seed_value
	collision_layer = 4
	collision_mask = 1
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.6
	col.shape = cap
	col.position.y = 0.8
	add_child(col)
	_model = Node3D.new()
	add_child(_model)
	var body: Node3D = Baked.body(BODIES[_rng.randi() % BODIES.size()]).instantiate()
	body.rotation.y = PI
	_model.add_child(body)
	for spring in body.find_children("*", "VRMSecondary", true, false):
		spring.queue_free()
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_model.scale = Vector3.ONE * _rng.randf_range(0.9, 1.04)
	_anim = body.get_node("AnimationPlayer")
	_anim.add_animation_library(&"ual", ANIMS)
	var outfit := {"top": CLOTH[_rng.randi() % CLOTH.size()], "bottom": CLOTH[_rng.randi() % CLOTH.size()], "shoes": Color("6b4f3f").lerp(Color.WHITE, _rng.randf() * 0.5)}
	var skel: Skeleton3D = body.get_node("GeneralSkeleton")
	for mi in skel.find_children("*", "MeshInstance3D", false, false):
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s) as ShaderMaterial
			if mat == null:
				continue
			for fragment in MATERIAL_SLOTS:
				if fragment in mat.resource_name:
					var tint: Color = outfit[MATERIAL_SLOTS[fragment]]
					mat = mat.duplicate()
					mat.set_shader_parameter("_Color", mat.get_shader_parameter("_Color") * tint)
					mat.set_shader_parameter("_ShadeColor", mat.get_shader_parameter("_ShadeColor") * tint)
					mi.set_surface_override_material(s, mat)
	var hat_name: String = HATS[_rng.randi() % HATS.size()]
	if hat_name != "":
		var hat: Node3D = load("res://assets/characters/hats/%s.glb" % hat_name).instantiate()
		hat.position = Vector3(0, 0.15, 0)
		hat.rotation_degrees.x = -8.0
		for mi in hat.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var src := mi.mesh.surface_get_material(i) as StandardMaterial3D
				if src:
					mi.set_surface_override_material(i, Palette.toon(src.albedo_color.lerp(CLOTH[_rng.randi() % CLOTH.size()], 0.5)))
		body.get_node("GeneralSkeleton/Head").add_child(hat)
	add_to_group("townsfolk")
	_wait = _rng.randf_range(0.0, 6.0)
	_anim.play(CLIPS.idle)
	_anim.seek(_rng.randf() * 2.0)


func _process(delta: float) -> void:
	if not _far:
		Graphics.animate(_anim, delta, _away, _saved)
	_cull_timer -= delta
	if _cull_timer > 0.0:
		return
	_cull_timer = 0.5
	var cam := get_viewport().get_camera_3d()
	var h := Town.hour()
	var home := not night_owl and (h >= 21.5 or h < 6.5)
	_far = home or cam == null or cam.global_position.distance_to(global_position) > SHOW_RANGE
	_away = cam.global_position.distance_to(global_position) if cam else 0.0
	visible = not home
	_model.visible = not _far
	_anim.active = not _far
	set_physics_process(not home)


func _physics_process(delta: float) -> void:
	if _settled:
		_wait -= delta
		if _wait <= 0.0:
			_target = _pick()
			_sitting = -1
			_settled = false
		return
	var steps := 1
	if _far:
		if (Engine.get_physics_frames() + seed_value) % FAR_STEPS != 0:
			return
		steps = FAR_STEPS
		delta *= steps
	var ground := _ground()
	if global_position.y < ground - 0.02:
		global_position.y = ground if ground - global_position.y > 1.0 else move_toward(global_position.y, ground, 8.0 * delta)
		velocity.y = 0.0
	elif global_position.y > ground + 0.15:
		velocity.y -= GRAVITY * delta
	else:
		global_position.y = ground
		velocity.y = 0.0
	if _target < 0:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		_settled = velocity.y == 0.0
		return
	var spot: Array = spots[_target]
	var to: Vector3 = spot[0] - global_position
	to.y = 0.0
	if to.length() < 0.3:
		global_position = Vector3(spot[0].x, global_position.y, spot[0].z)
		_face(spot[1])
		_play(CLIPS[spot[2]])
		_wait = _rng.randf_range(8.0, 22.0) if spot[2] == "sit" else _rng.randf_range(3.0, 12.0)
		_sitting = _target if spot[2] == "sit" else -1
		_target = -1
		return
	var dir := to.normalized()
	velocity.x = dir.x * WALK_SPEED * steps
	velocity.z = dir.z * WALK_SPEED * steps
	var before := global_position
	move_and_slide()
	_face(dir)
	_play(&"ual/Walk")
	_stuck = _stuck + delta if before.distance_to(global_position) < WALK_SPEED * delta * 0.3 else 0.0
	if _stuck > 2.0:
		_stuck = 0.0
		_target = _pick()


func _pick() -> int:
	for i in 6:
		var k := _rng.randi() % spots.size()
		if k == _target:
			continue
		var taken := false
		if spots[k][2] == "sit":
			for other in get_tree().get_nodes_in_group("townsfolk"):
				if other != self and (other._target == k or other._sitting == k):
					taken = true
		if not taken:
			return k
	return _rng.randi() % spots.size()


func _face(direction: Vector3) -> void:
	if Vector2(direction.x, direction.z).length() > 0.01:
		_model.rotation.y = atan2(-direction.x, -direction.z)


func _play(clip: StringName) -> void:
	if not _far and _anim.current_animation != clip:
		_anim.play(clip, 0.25)


func _ground() -> float:
	var from := global_position + Vector3(0, 2.5, 0)
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -10.0, 0), 1)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		return hit.position.y
	var h := Island.height(global_position.x, global_position.z)
	return h if not is_inf(h) else 0.0
