extends CharacterBody3D
## Apprentice witch: first/third person, broom flight, no fall damage, gentle movement.
## Body is the VRoid heroine (witch.vrm) with a procedural witch hat pinned to her head bone.

signal menu_requested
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
const TP_DISTANCE := 7.0
const ZOOM_MIN := 1.5
const ZOOM_MAX := 14.0
const ZOOM_STEP := 0.6
const FP_LOCAL := Vector3(0.0, 0.08, -0.15)
const FOOT_CAMERA_HEIGHT := 1.45
## Third-person pivot sits above the head so she stands in the lower third of the frame.
const TP_LIFT := 0.35
## Third person uses a narrow lens like a cozy-sim follow camera; first person stays wide.
const FP_FOV := 75.0
const FLIGHT_CAMERA_HEIGHT := 1.17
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
	{"name": "Apprentice Robes", "hat": Color("b8a3e3"), "hair": Color("ffd1e6"), "top": Color("c9b6f2"), "bottom": Color("f7bcd5"), "shoes": Color("f3e6cf")},
	{"name": "Moonlit Witch", "hat": Color("1f1b3a"), "hair": Color("e8e6ff"), "top": Color("2b2d5c"), "bottom": Color("ffd56b"), "shoes": Color("ffffff")},
	{"name": "Herbalist", "hat": Color("6b8f4e"), "hair": Color("6b4f3f"), "top": Color("f4ecd6"), "bottom": Color("9cc07a"), "shoes": Color("6b4f3f")},
	{"name": "Strawberry Hex", "hat": Color("ff5f9e"), "hair": Color("fff4c2"), "top": Color("ffffff"), "bottom": Color("ff8fbf"), "shoes": Color("c2185b")},
]

## A clip to stand in instead of idling, for scenes; "" for none.
var performing := &""
var first_person := false
var flying := false
var outfit_index := 0
var controls_locked := false
## Sitting on a chair or lying in bed ("sit" / "sleep"); she stays put until she moves.
var resting := ""
var _rest_seat := Vector3.ZERO  # where her hips go, in model space

var _yaw: Node3D
var _pitch: Node3D
var _arm: SpringArm3D
var camera: Camera3D
var _model: Node3D
var _hat_felt: Array[MeshInstance3D] = []
var _hat_band: MeshInstance3D
var _hat: Node3D
var _tints: Dictionary = {}  # slot name -> Array of [ShaderMaterial, base Color, shade Color]
var _broom: Node3D
var _body: Node3D
var _skeleton: Skeleton3D
var _hips := -1
var _anim: AnimationPlayer
var _hand: Node3D
var _zoom := TP_DISTANCE
var _cast_left := 0.0
var _head_surfaces: Array = []  # [mesh, surface, original material override]
var _head_mask: ShaderMaterial
var _rider_pose: SkeletonModifier3D
var _flight_wind: GPUParticles3D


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
	_yaw.position.y = FOOT_CAMERA_HEIGHT
	add_child(_yaw)
	_pitch = Node3D.new()
	_pitch.rotation.x = -0.36
	_yaw.add_child(_pitch)
	_arm = SpringArm3D.new()
	_arm.add_excluded_object(get_rid())
	var camera_probe := SphereShape3D.new()
	camera_probe.radius = 0.16
	_arm.shape = camera_probe
	_arm.spring_length = TP_DISTANCE
	_arm.margin = 0.2
	_pitch.add_child(_arm)
	camera = Camera3D.new()
	camera.fov = Settings.values.view_angle
	var lens := CameraAttributesPractical.new()
	lens.dof_blur_far_enabled = true
	lens.dof_blur_far_distance = 45.0
	lens.dof_blur_far_transition = 60.0
	lens.dof_blur_amount = 0.05
	camera.attributes = lens
	# SpringArm positions its direct child; the camera keeps its own FP offset.
	var camera_socket := Node3D.new()
	_arm.add_child(camera_socket)
	camera_socket.add_child(camera)
	camera.make_current()

	Settings.changed.connect(func(): if not first_person: camera.fov = Settings.values.view_angle)
	apply_outfit(0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _build_body() -> void:
	var body: Node3D = BODY.instantiate()
	body.rotation.y = PI  # VRM faces +Z; the player's forward is -Z.
	_model.add_child(body)

	_anim = body.get_node("AnimationPlayer")
	_anim.add_animation_library(&"ual", ANIMS)
	_anim.play(&"ual/Idle")

	_skeleton = body.get_node("GeneralSkeleton")
	_hips = _skeleton.find_bone("Hips")
	_rider_pose = SKIRT.new()
	_skeleton.add_child(_rider_pose)
	_body = body
	_hand = BoneAttachment3D.new()
	_hand.bone_name = "RightHand"
	_skeleton.add_child(_hand)

	_head_mask = ShaderMaterial.new()
	var hide_shader := Shader.new()
	hide_shader.code = "shader_type spatial; void fragment() { discard; }"
	_head_mask.shader = hide_shader
	for mi: MeshInstance3D in _skeleton.find_children("*", "MeshInstance3D", true, false):
		for s_idx in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s_idx) as ShaderMaterial
			if _is_head_surface(mi, mat):
				_head_surfaces.append([mi, s_idx, mi.get_surface_override_material(s_idx)])
			var slot := _slot_for(mat.resource_name if mat else "")
			if slot == "":
				continue
			mat = mat.duplicate()
			mi.set_surface_override_material(s_idx, mat)
			if not _tints.has(slot):
				_tints[slot] = []
			_tints[slot].append([mat, mat.get_shader_parameter("_Color"), mat.get_shader_parameter("_ShadeColor")])

	# Witch hat (tools/blender/make_witch_hat.py) rides the head bone.
	_hat = HAT.instantiate()
	_hat.position = Vector3(0, 0.15, 0.0)
	_hat.rotation_degrees.x = -12.0  # tilted back so the brim clears her eyes
	body.get_node("GeneralSkeleton/Head").add_child(_hat)
	_hat_felt = [_hat.get_node("Crown"), _hat.get_node("Brim")]
	_hat_band = _hat.get_node("Band")

	# Broom (shown while flying): handle points the way she flies, bristles trail behind.
	_broom = Node3D.new()
	_broom.name = "FlightBroom"
	_broom.add_child(Palette.cyl(0.037, 0.051, 2.0, Color("785139"), Vector3(0, 0.13, 0)))
	_broom.add_child(Palette.cyl(0.071, 0.077, 0.23, Color("6b518a"), Vector3(0, -0.83, 0)))
	_broom.add_child(Palette.cyl(0.067, 0.178, 0.66, Color("bd8f4e"), Vector3(0, -1.18, 0)))
	for i in 12:
		var angle := i * TAU / 12.0
		var axis := Vector3(cos(angle), 0, sin(angle))
		var straw := Palette.cyl(0.017, 0.043, 0.61 + 0.034 * (i % 3),
			Color("c9984d").lightened(0.10 * (i % 3)), axis * 0.113 + Vector3(0, -1.18, 0))
		straw.rotation = Vector3(-axis.z * 0.17, 0, axis.x * 0.17)
		_broom.add_child(straw)
	for y in [-0.92, -0.84]:
		_broom.add_child(Palette.cyl(0.082, 0.085, 0.032, Color("c4a060"), Vector3(0, y, 0)))
	_broom.rotation_degrees.x = -90.0
	_broom.position = BROOM_SEAT
	_broom.visible = false
	_model.add_child(_broom)
	_build_flight_wind()


func _build_flight_wind() -> void:
	_flight_wind = GPUParticles3D.new()
	_flight_wind.name = "FlightWind"
	_flight_wind.emitting = false
	_flight_wind.amount = 28
	_flight_wind.lifetime = 0.44
	_flight_wind.position = Vector3(0, 0.94, -2.8)
	_flight_wind.visibility_aabb = AABB(Vector3(-6, -4, -12), Vector3(12, 8, 24))
	_flight_wind.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Y_TO_VELOCITY
	_flight_wind.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var motion := ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	motion.emission_box_extents = Vector3(1.95, 1.02, 0.55)
	motion.direction = Vector3.BACK
	motion.spread = 9.0
	motion.gravity = Vector3.ZERO
	motion.initial_velocity_min = 11.0
	motion.initial_velocity_max = 16.0
	var fade := GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.22, 0.68, 1.0])
	fade.gradient.colors = PackedColorArray([Color(0.81, 0.94, 1.0, 0), Color(0.81, 0.94, 1.0, 0.49),
		Color(0.81, 0.94, 1.0, 0.28), Color(0.81, 0.94, 1.0, 0)])
	motion.color_ramp = fade
	_flight_wind.process_material = motion
	var streak := BoxMesh.new()
	streak.size = Vector3(0.007, 0.43, 0.007)
	var finish := StandardMaterial3D.new()
	finish.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	finish.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	finish.vertex_color_use_as_albedo = true
	streak.material = finish
	_flight_wind.draw_pass_1 = streak
	_model.add_child(_flight_wind)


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


## Turns the witch toward a point (while talking).
func face(point: Vector3, delta: float) -> void:
	var to := point - global_position
	if Vector2(to.x, to.z).length() < 0.05:
		return
	var yaw := atan2(-to.x, -to.z)
	_model.rotation.y = lerp_angle(_model.rotation.y, yaw, 1.0 - exp(-8.0 * delta))
	if first_person:
		_yaw.rotation.y = lerp_angle(_yaw.rotation.y, yaw, 1.0 - exp(-8.0 * delta))


func _is_head_surface(mi: MeshInstance3D, mat: Material) -> bool:
	var n := String(mi.name).to_lower()
	if "face" in n or "hair" in n or "eye" in n or "brow" in n or "lash" in n:
		return true
	var mn := String(mat.resource_name).to_lower() if mat else ""
	return "hair" in mn or "eye" in mn or "brow" in mn or "lash" in mn or "face" in mn


func _set_fp_head_hidden(hidden: bool) -> void:
	# Satisfactory-like FP: keep body/hands visible, hide head/face/hair to avoid clipping.
	for entry in _head_surfaces:
		var mi: MeshInstance3D = entry[0]
		mi.set_surface_override_material(entry[1], _head_mask if hidden else entry[2])
	_hat.visible = not hidden


func set_first_person(on: bool) -> void:
	first_person = on
	_arm.spring_length = 0.0 if on else _zoom
	# FP: keep body visible (Satisfactory-like). Place camera slightly forward/down from head pivot.
	camera.position = FP_LOCAL if on else Vector3.ZERO
	camera.fov = FP_FOV if on else float(Settings.values.view_angle)
	camera.attributes.dof_blur_far_enabled = not on
	camera.near = 0.05
	_model.visible = true
	_set_fp_head_hidden(on)


func set_flying(on: bool) -> void:
	if on == flying:
		return
	flying = on
	_broom.visible = on
	_rider_pose.mounted = on
	if on:
		_cast_left = 0.0
		_model.rotation.y = _yaw.rotation.y
		_body.rotation.y = PI + SIDE_SADDLE
		_anim.play(&"ual/Sitting_Idle", 0.12)
		velocity.y = BROOM_LIFT


## Settle onto furniture at `at` (its floor point) facing `yaw`, hips at `hips` (world).
func rest(kind: String, at: Vector3, yaw: float, hips: Vector3) -> void:
	set_flying(false)
	resting = kind
	velocity = Vector3.ZERO
	global_position = at
	_model.rotation = Vector3(0, yaw, 0)
	_body.rotation.y = PI
	_rest_seat = _model.to_local(hips)
	_rider_pose.mounted = kind == "sit"
	if kind == "sit":
		_anim.play(&"ual/Sitting_Idle", 0.25)
	else:
		_anim.play(&"ual/Death01", 0.0)
		_anim.seek(_anim.current_animation_length, true)
		_anim.pause()


func stand_up() -> void:
	if resting == "":
		return
	var step := -_model.global_basis.z * (1.3 if resting == "sleep" else 0.75)
	if resting == "sleep":
		step = _model.global_basis.x * 1.0
	resting = ""
	_rider_pose.mounted = false
	global_position += step + Vector3(0, 0.1, 0)
	_anim.play(&"ual/Idle", 0.2)


func map_forward() -> Vector3:
	return -(_yaw.global_basis.z if first_person else _model.global_basis.z)


func _update_rider(delta: float) -> void:
	var body_position := Vector3.ZERO
	if flying and _hips >= 0:
		var hip := _skeleton.transform * _skeleton.get_bone_global_pose(_hips).origin
		var seat := BROOM_SEAT + Vector3(0.09, 0.13, 0)
		body_position = (seat - _body.basis * hip).limit_length(0.48)
	elif resting != "" and _hips >= 0:
		var hip := _skeleton.transform * _skeleton.get_bone_global_pose(_hips).origin
		body_position = _rest_seat - _body.basis * hip
	_body.position = _body.position.lerp(body_position, 1.0 - exp(-14.0 * delta))
	if not first_person:
		_arm.spring_length = lerpf(_arm.spring_length, _zoom, 1.0 - exp(-12.0 * delta))
	var camera_height := (FLIGHT_CAMERA_HEIGHT if flying else FOOT_CAMERA_HEIGHT) + (0.0 if first_person else TP_LIFT)
	_yaw.position.y = lerpf(_yaw.position.y, camera_height, 1.0 - exp(-9.0 * delta))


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
	if controls_locked:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var turn: Vector2 = event.relative * MOUSE_SENS * Settings.values.mouse_speed
		_yaw.rotate_y(-turn.x)
		_pitch.rotation.x = clampf(_pitch.rotation.x + (turn.y if Settings.values.invert_y else -turn.y), -1.4, 1.2)
	elif event is InputEventMouseButton and event.pressed and not first_person and not event.shift_pressed \
			and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] \
			and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_zoom = clampf(_zoom + (ZOOM_STEP if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -ZOOM_STEP), ZOOM_MIN, ZOOM_MAX)
	elif event.is_action_pressed("toggle_view"):
		set_first_person(not first_person)
	elif event.is_action_pressed("toggle_broom"):
		set_flying(not flying)
	elif event.is_action_pressed("cycle_outfit"):
		apply_outfit(outfit_index + 1)
	elif event.is_action_pressed("release_mouse"):
		menu_requested.emit()
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	var input := Vector2.ZERO if controls_locked else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if resting != "":
		if not controls_locked and (input.length() > 0.1 or Input.is_action_just_pressed("jump")):
			stand_up()
		else:
			_update_rider(delta)
			return
	var dir := (_yaw.global_basis * Vector3(input.x, 0, input.y))
	dir.y = 0
	dir = dir.normalized()

	if flying:
		var speed := BROOM_BOOST if Input.is_action_pressed("sprint") else BROOM_SPEED
		var vy := 0.0
		if not controls_locked and Input.is_action_pressed("jump"):
			vy = BROOM_LIFT
		elif not controls_locked and Input.is_action_pressed("fly_down"):
			vy = -BROOM_LIFT
		velocity = velocity.lerp(Vector3(dir.x * speed, vy, dir.z * speed), 1.0 - exp(-4.0 * delta))
		move_and_slide()
		if is_on_floor() and Input.is_action_pressed("fly_down"):
			set_flying(false)  # touch down
	else:
		if not is_on_floor():
			velocity.y -= GRAVITY * delta
		elif not controls_locked and Input.is_action_just_pressed("jump"):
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
	elif flying and Vector2(velocity.x, velocity.z).length() > 0.45:
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(-velocity.x, -velocity.z), 1.0 - exp(-9.0 * delta))
	elif not flying and dir.length() > 0.1 and _cast_left <= 0.0:
		var target := atan2(-dir.x, -dir.z)
		_model.rotation.y = lerp_angle(_model.rotation.y, target, 12.0 * delta)

	_cast_left = maxf(_cast_left - delta, 0.0)
	var clip := &"ual/Idle" if performing == &"" else performing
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
	var tilt := clampf(velocity.y / BROOM_LIFT, -1.0, 1.0) * 0.16 if flying else 0.0
	var bank := -input.x * 0.21 if flying else 0.0
	_model.rotation.x = lerpf(_model.rotation.x, tilt, 1.0 - exp(-8.0 * delta))
	_model.rotation.z = lerpf(_model.rotation.z, bank, 1.0 - exp(-8.0 * delta))
	_update_rider(delta)
	var wind_strength := smoothstep(3.2, BROOM_BOOST, velocity.length()) if flying else 0.0
	_flight_wind.amount_ratio = lerpf(0.25, 1.0, wind_strength)
	_flight_wind.emitting = wind_strength > 0.004

	# Cozy safety net: fall off the world, pop back up. No damage, ever.
	if global_position.y < -30.0:
		global_position = Vector3(0, 5, 0)
		velocity = Vector3.ZERO
