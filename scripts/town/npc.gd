extends CharacterBody3D
## A townsperson: the shared VRoid body tinted with their outfit, their role hat from
## tools/blender/make_npc_hats.py, and a walk between the places on their Town schedule.

const BODY := preload("res://assets/characters/witch.vrm")
const ANIMS := preload("res://assets/animations/ual_standard.glb")
const MATERIAL_SLOTS := {"N00_007_01_Tops": "top", "N00_002_03_Tops": "bottom", "Shoes": "shoes"}
const WALK_SPEED := 1.7
const ARRIVE := 0.25
const GRAVITY := 14.0
const BLEND := 0.25
const TALK_TIME := 4.0
const STUCK_TIME := 3.0
const ACTIVITY_CLIPS := {"idle": &"ual/Idle", "talk": &"ual/Idle_Talking", "sit": &"ual/Sitting_Idle", "kneel": &"ual/Fixing_Kneeling"}
## Layer 3 (value 4): the build ray can aim at townsfolk; the player walks through them.
const NPC_LAYER := 4

var id := ""
var _model: Node3D
var _anim: AnimationPlayer
var _place := ""
var _activity := "idle"
var _route: Array[Vector3] = []
var _talk_timer := 0.0
var _talk_face := Vector3.ZERO
var _stuck_timer := 0.0


func _ready() -> void:
	var data: Dictionary = Town.NPCS[id]
	collision_layer = NPC_LAYER
	collision_mask = 1
	set_meta("npc", id)
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.6
	col.shape = cap
	col.position.y = 0.8
	add_child(col)

	_model = Node3D.new()
	_model.scale = Vector3.ONE * data.height
	add_child(_model)
	var body: Node3D = BODY.instantiate()
	body.rotation.y = PI  # VRM faces +Z; our forward is -Z
	_model.add_child(body)
	_anim = body.get_node("AnimationPlayer")
	_anim.add_animation_library(&"ual", ANIMS)
	var skel: Skeleton3D = body.get_node("GeneralSkeleton")
	for mi in skel.find_children("*", "MeshInstance3D", false, false):
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s) as ShaderMaterial
			if mat == null:
				continue
			for fragment in MATERIAL_SLOTS:
				if fragment in mat.resource_name:
					var tint: Color = data.outfit[MATERIAL_SLOTS[fragment]]
					mat = mat.duplicate()
					mat.set_shader_parameter("_Color", mat.get_shader_parameter("_Color") * tint)
					mat.set_shader_parameter("_ShadeColor", mat.get_shader_parameter("_ShadeColor") * tint)
					mi.set_surface_override_material(s, mat)
	var hat: Node3D = load("res://assets/characters/hats/%s.glb" % data.hat).instantiate()
	hat.position = Vector3(0, 0.15, 0)
	hat.rotation_degrees.x = -8.0
	for mi in hat.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if src:
				mi.set_surface_override_material(i, Palette.toon(src.albedo_color))
	body.get_node("GeneralSkeleton/Head").add_child(hat)

	var label := Label3D.new()
	label.text = "%s\n%s" % [data.name, data.role]
	label.position.y = 2.05 * data.height
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.003
	label.font_size = 36
	label.outline_size = 10
	label.modulate = Color("5a3d5c")
	label.outline_modulate = Color.WHITE
	label.visibility_range_end = 12.0
	add_child(label)

	var now: Array = Town.scheduled(id)
	_place = now[0]
	_activity = now[1]
	_face(Town.place(_place)[1])


## Stop and turn toward someone who's talking to us.
func listen(from: Vector3) -> void:
	_talk_timer = TALK_TIME
	_talk_face = from - global_position


func _face(direction: Vector3) -> void:
	if Vector2(direction.x, direction.z).length() > 0.01:
		_model.rotation.y = atan2(-direction.x, -direction.z)


func _play(clip: StringName) -> void:
	if _anim.current_animation != clip:
		_anim.play(clip, BLEND)


func _physics_process(delta: float) -> void:
	var now: Array = Town.scheduled(id)
	if now[0] != _place:
		_route = Town.route(_place, now[0])
		_place = now[0]
		_activity = now[1]
		_stuck_timer = 0.0

	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	if _talk_timer > 0.0:
		_talk_timer -= delta
		velocity.x = 0.0
		velocity.z = 0.0
		_face(_talk_face)
		_play(&"ual/Idle_Talking")
		move_and_slide()
		return

	if _route.is_empty():
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		_face(Town.place(_place)[1])
		_play(ACTIVITY_CLIPS[_activity])
		return

	var to := _route[0] - global_position
	to.y = 0.0
	if to.length() < ARRIVE:
		_route.pop_front()
		_stuck_timer = 0.0
		if _route.is_empty():
			var spot: Vector3 = Town.place(_place)[0]
			global_position = Vector3(spot.x, global_position.y, spot.z)
		return
	var dir := to.normalized()
	velocity.x = dir.x * WALK_SPEED
	velocity.z = dir.z * WALK_SPEED
	var before := global_position
	move_and_slide()
	_face(dir)
	_play(&"ual/Walk")
	# Bumped into something and not getting anywhere: hop to the next waypoint.
	_stuck_timer = _stuck_timer + delta if before.distance_to(global_position) < WALK_SPEED * delta * 0.3 else 0.0
	if _stuck_timer > STUCK_TIME:
		global_position = _route.pop_front()
		_stuck_timer = 0.0
