extends CharacterBody3D
## Apprentice witch: first/third person, broom flight, no fall damage, gentle movement.
## Body is the VRoid heroine (witch.vrm) with a procedural witch hat pinned to her head bone.

signal outfit_changed(outfit_name: String)

const BODY := preload("res://assets/characters/witch.vrm")
const HAT := preload("res://assets/characters/witch_hat.glb")
## Quaternius Universal Animation Library (CC0), retargeted to the humanoid profile on import.
const ANIMS := preload("res://assets/animations/ual_standard.glb")
const SKIRT := preload("res://scripts/player/skirt_follow.gd")
const BLEND := 0.2
## On the broom she sits side-saddle: the body turns a quarter left of the flight direction.
const SIDE_SADDLE := PI / 2.0
## Under her thighs in the Sitting_Idle pose (she faces -X while side-saddle).
const BROOM_SEAT := Vector3(-0.05, 0.45, 0.0)
## VRM material name fragments -> outfit slot they get tinted by.
## Hair is left alone: its texture is dark, so tinting only muddies it.
const MATERIAL_SLOTS := {
	"N00_007_01_Tops": "top",      # jacket
	"N00_002_03_Tops": "bottom",   # dress
	"Shoes": "shoes",
}

const WALK := 5.0
const SPRINT := 9.0
const JUMP := 5.5
const GRAVITY := 14.0
const MOUSE_SENS := 0.0025
const TP_DISTANCE := 4.5
const FP_DISTANCE := 0.35
const FP_LOCAL := Vector3(0.0, 0.08, -0.15)
const BROOM_SPEED := 14.0
const BROOM_BOOST := 24.0
const BROOM_LIFT := 7.0
const CAST_SPEED := 1.4
const CAST_RELEASE := 0.15  # seconds into the cast when the spark leaves her hand
const BOLT_SPEED := 30.0
const CRAFT_GLOW := Color("7dffb2")
const ATTACK_GLOW := Color("ff6bd5")

## Fashion system placeholder: each outfit recolors the slots.
const OUTFITS := [
	{"name": "Apprentice Robes", "hat": Color("5b4b8a"), "hair": Color("ffd1e6"), "top": Color("7b5cff"), "bottom": Color("3a2f66"), "shoes": Color("2b2238")},
	{"name": "Moonlit Witch", "hat": Color("1f1b3a"), "hair": Color("e8e6ff"), "top": Color("2b2d5c"), "bottom": Color("ffd56b"), "shoes": Color("ffffff")},
	{"name": "Herbalist", "hat": Color("6b8f4e"), "hair": Color("6b4f3f"), "top": Color("f4ecd6"), "bottom": Color("9cc07a"), "shoes": Color("6b4f3f")},
	{"name": "Strawberry Hex", "hat": Color("ff5f9e"), "hair": Color("fff4c2"), "top": Color("ffffff"), "bottom": Color("ff8fbf"), "shoes": Color("c2185b")},
]

var first_person := false
var flying := false
var outfit_index := 0

var _yaw: Node3D
var _pitch: Node3D
var _arm: SpringArm3D
var camera: Camera3D
var _model: Node3D
var _hat_felt: Array[MeshInstance3D] = []
var _hat_band: MeshInstance3D
var _tints: Dictionary = {}  # slot name -> Array of [ShaderMaterial, base Color, shade Color]
var _broom: Node3D
var _body: Node3D
var _anim: AnimationPlayer
var _hand: Node3D
var _cast_left := 0.0
var _hidden_head_meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.6
	col.shape = cap
	col.position.y = 0.8
	add_child(col)

	_model = Node3D.new()
	add_child(_model)
	_build_body()

	_yaw = Node3D.new()
	_yaw.position.y = 1.45
	add_child(_yaw)
	_pitch = Node3D.new()
	_pitch.rotation.x = -0.35
	_yaw.add_child(_pitch)
	_arm = SpringArm3D.new()
	_arm.add_excluded_object(get_rid())
	_arm.spring_length = TP_DISTANCE
	_arm.margin = 0.2
	_pitch.add_child(_arm)
	camera = Camera3D.new()
	camera.fov = 75
	_arm.add_child(camera)
	camera.make_current()

	apply_outfit(0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _build_body() -> void:
	var body: Node3D = BODY.instantiate()
	body.rotation.y = PI  # VRM faces +Z; the player's forward is -Z.
	_model.add_child(body)

	_anim = body.get_node("AnimationPlayer")
	_anim.add_animation_library(&"ual", ANIMS)
	_anim.play(&"ual/Idle")

	var skel: Skeleton3D = body.get_node("GeneralSkeleton")
	skel.add_child(SKIRT.new())
	_body = body
	_hand = BoneAttachment3D.new()
	_hand.bone_name = "RightHand"
	skel.add_child(_hand)

	for mi in skel.find_children("*", "MeshInstance3D", false, false):
		var is_head := _is_head_mesh(mi)
		for s_idx in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s_idx) as ShaderMaterial
			var slot := _slot_for(mat.resource_name if mat else "")
			if slot == "":
				continue
			mat = mat.duplicate()
			mi.set_surface_override_material(s_idx, mat)
			if not _tints.has(slot):
				_tints[slot] = []
			_tints[slot].append([mat, mat.get_shader_parameter("_Color"), mat.get_shader_parameter("_ShadeColor")])
		if is_head:
			_hidden_head_meshes.append(mi)

	# Witch hat (tools/blender/make_witch_hat.py) rides the head bone.
	var hat: Node3D = HAT.instantiate()
	hat.position = Vector3(0, 0.15, 0.0)
	hat.rotation_degrees.x = -12.0  # tilted back so the brim clears her eyes (the body is turned around)
	body.get_node("GeneralSkeleton/Head").add_child(hat)
	_hat_felt = [hat.get_node("Crown"), hat.get_node("Brim")]
	_hat_band = hat.get_node("Band")

	# Broom (shown while flying): handle points the way she flies, bristles trail behind.
	_broom = Node3D.new()
	_broom.add_child(Palette.cyl(0.04, 0.04, 2.0, Color("8a5a3c"), Vector3.ZERO))
	_broom.add_child(Palette.cyl(0.06, 0.22, 0.5, Color("ffd56b"), Vector3(0, -1.15, 0)))
	_broom.rotation_degrees.x = -90.0
	_broom.position = BROOM_SEAT
	_broom.visible = false
	_model.add_child(_broom)


func _slot_for(material_name: String) -> String:
	for fragment in MATERIAL_SLOTS:
		if fragment in material_name:
			return MATERIAL_SLOTS[fragment]
	return ""


func apply_outfit(i: int) -> void:
	outfit_index = posmod(i, OUTFITS.size())
	var o: Dictionary = OUTFITS[outfit_index]
	for slot in _tints:
		for entry in _tints[slot]:
			entry[0].set_shader_parameter("_Color", entry[1] * o[slot])
			entry[0].set_shader_parameter("_ShadeColor", entry[2] * o[slot])
	for mi in _hat_felt:
		mi.material_override = Palette.toon(o.hat)
	_hat_band.material_override = Palette.toon(o.hat.darkened(0.5))
	outfit_changed.emit(o.name)


func _is_head_mesh(mi: MeshInstance3D) -> bool:
	var n := String(mi.name).to_lower()
	if "face" in n or "hair" in n or "eye" in n or "brow" in n or "lash" in n:
		return true
	for i in mi.mesh.get_surface_count():
		var mat := mi.get_active_material(i)
		var mn := String(mat.resource_name).to_lower() if mat else ""
		if "face" in n or "hair" in mn or "eye" in mn or "brow" in mn or "lash" in mn or "face" in mn:
			return true
	return false


func _set_fp_head_hidden(hidden: bool) -> void:
	# Satisfactory-like FP: keep body/hands visible, hide head/face/hair to avoid clipping.
	for mi in _hidden_head_meshes:
		if is_instance_valid(mi):
			mi.visible = not hidden
	for mi in _hat_felt:
		if is_instance_valid(mi):
			mi.visible = not hidden
	if is_instance_valid(_hat_band):
		_hat_band.visible = not hidden


func set_first_person(on: bool) -> void:
	first_person = on
	_arm.spring_length = 0.0 if on else TP_DISTANCE
	# FP: keep body visible (Satisfactory-like). Place camera slightly forward/down from head pivot.
	camera.position = FP_LOCAL if on else Vector3.ZERO
	camera.near = 0.05
	_model.visible = true
	_set_fp_head_hidden(on)


func set_flying(on: bool) -> void:
	flying = on
	_broom.visible = on
	if on:
		velocity.y = BROOM_LIFT  # little hop into the air


## Spell cast toward `point`: a mint spark for crafting (build, dismantle, gather), a pink bolt
## for an attack. On the broom she only flicks the spark; on foot she plays the full cast.
func cast(point: Vector3, attack: bool) -> void:
	var delay := 0.0
	if not flying:
		var to := point - global_position
		_model.rotation.y = atan2(-to.x, -to.z)
		_anim.play(&"ual/Spell_Simple_Shoot", 0.1, CAST_SPEED)
		_cast_left = _anim.get_animation(&"ual/Spell_Simple_Shoot").length / CAST_SPEED
		delay = CAST_RELEASE
	_spark(point, ATTACK_GLOW if attack else CRAFT_GLOW, 0.14 if attack else 0.09, delay)


func _spark(point: Vector3, glow: Color, radius: float, delay: float) -> void:
	var spark := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	spark.mesh = ball
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = glow
	spark.material_override = mat
	var light := OmniLight3D.new()
	light.light_color = glow
	light.omni_range = 3.0
	spark.add_child(light)
	spark.visible = false
	get_parent().add_child(spark)
	var tw := spark.create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func():
		spark.global_position = _hand.global_position
		spark.visible = true)
	tw.tween_property(spark, "global_position", point, maxf(point.distance_to(_hand.global_position) / BOLT_SPEED, 0.05))
	tw.tween_property(spark, "scale", Vector3.ONE * 4.0, 0.25)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.25)
	tw.parallel().tween_property(light, "light_energy", 0.0, 0.25)
	tw.tween_callback(spark.queue_free)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw.rotate_y(-event.relative.x * MOUSE_SENS)
		_pitch.rotation.x = clampf(_pitch.rotation.x - event.relative.y * MOUSE_SENS, -1.4, 1.2)
	elif event.is_action_pressed("toggle_view"):
		set_first_person(not first_person)
	elif event.is_action_pressed("toggle_broom"):
		set_flying(not flying)
	elif event.is_action_pressed("cycle_outfit"):
		apply_outfit(outfit_index + 1)
	elif event.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := (_yaw.global_basis * Vector3(input.x, 0, input.y))
	dir.y = 0
	dir = dir.normalized()

	if flying:
		var speed := BROOM_BOOST if Input.is_action_pressed("sprint") else BROOM_SPEED
		var vy := 0.0
		if Input.is_action_pressed("jump"):
			vy = BROOM_LIFT
		elif Input.is_action_pressed("fly_down"):
			vy = -BROOM_LIFT
		velocity = velocity.lerp(Vector3(dir.x * speed, vy, dir.z * speed), 4.0 * delta)
		move_and_slide()
		# Gentle tilt into the turn/forward motion.
		_model.rotation.x = lerpf(_model.rotation.x, -0.2 * dir.length(), 5.0 * delta)
		if is_on_floor() and Input.is_action_pressed("fly_down"):
			set_flying(false)  # touch down
	else:
		_model.rotation.x = lerpf(_model.rotation.x, 0.0, 8.0 * delta)
		if not is_on_floor():
			velocity.y -= GRAVITY * delta
		elif Input.is_action_just_pressed("jump"):
			velocity.y = JUMP
		var speed := SPRINT if Input.is_action_pressed("sprint") else WALK
		if _cast_left > 0.0:
			speed = 0.0  # rooted for the moment of the cast
		velocity.x = lerpf(velocity.x, dir.x * speed, 10.0 * delta)
		velocity.z = lerpf(velocity.z, dir.z * speed, 10.0 * delta)
		move_and_slide()

	_body.rotation.y = lerp_angle(_body.rotation.y, PI + (SIDE_SADDLE if flying else 0.0), 8.0 * delta)

	# Face where we walk (third person) or where we look (first person).
	if first_person:
		_model.rotation.y = _yaw.rotation.y
	elif dir.length() > 0.1 and _cast_left <= 0.0:
		var target := atan2(-dir.x, -dir.z)
		_model.rotation.y = lerp_angle(_model.rotation.y, target, 12.0 * delta)

	_cast_left = maxf(_cast_left - delta, 0.0)
	var clip := &"ual/Idle"
	var ground_speed := Vector2(velocity.x, velocity.z).length()
	if _cast_left > 0.0 and not flying:
		clip = &"ual/Spell_Simple_Shoot"
	elif flying:
		clip = &"ual/Sitting_Idle"
	elif not is_on_floor():
		clip = &"ual/Jump"
	elif ground_speed > (WALK + SPRINT) * 0.5:
		clip = &"ual/Sprint"
	elif ground_speed > 0.5:
		clip = &"ual/Jog_Fwd"
	if _anim.current_animation != clip:
		_anim.play(clip, BLEND)

	# Cozy safety net: fall off the world, pop back up. No damage, ever.
	if global_position.y < -30.0:
		global_position = Vector3(0, 5, 0)
		velocity = Vector3.ZERO
