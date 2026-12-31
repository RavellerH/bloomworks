extends CharacterBody3D
## Apprentice witch: first/third person, broom flight, no fall damage, gentle movement.
## Body is the VRoid heroine (witch.vrm); what she wears is Wardrobe's.

signal menu_requested
signal outfit_changed(outfit_name: String)

const BODY := preload("res://assets/characters/witch.vrm")
## Quaternius Universal Animation Library (CC0), retargeted to the humanoid profile on import.
const ANIMS := preload("res://assets/animations/ual_standard.glb")
const SKIRT := preload("res://scripts/player/skirt_follow.gd")
const BLEND := 0.2
const SKIRT_STIFF := 9.0         # against the springs that came with her, which leave the cloth behind
## On the broom she sits side-saddle: the body turns a quarter left of the flight direction.
const SIDE_SADDLE := PI / 2.0
## Under her thighs in the Sitting_Idle pose (she faces -X while side-saddle).
const BROOM_SEAT := Vector3(-0.05, 0.45, 0.0)
const WALK := 5.0
const SPRINT := 9.0
const TIPTOE := 1.7
const JUMP := 5.5
const SWIM := 3.3
const SWIM_FAST := 5.2
const LEAP := 6.4            # out of the water and onto a bank
const AFLOAT := 1.12         # how deep her feet hang when she treads water, and when she swims along
const ALONG := 0.98
const GRAVITY := 14.0
const MOUSE_SENS := 0.0025
const TP_DISTANCE := 7.0
const ZOOM_MIN := 1.1
const NEAR := 4.6             # nearer than this the picture comes down from over her head to her face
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
const GLIDE_SPEED := 6.0            # off the broom, high up: she sinks softly, and goes where she likes
const GLIDE_SINK := [1.6, 7.0]      # near the ground, and high over it
const GLIDE_HURRY := 18.0           # with Ctrl held
const WAND := preload("res://assets/characters/wand.glb")
const WAND_STAYS := 2.2     # seconds the wand stays out after its last use

## A clip to stand in instead of idling, for scenes; "" for none.
var performing := &""
var manner := "easy"         # how she holds herself when she stands about: one of Graces.STANDS
var _bearing: Bearing
var _poise: Poise
var _glance: Glance
var _twirl := -1.0           # how far round she is, 0 to 1; -1 when she isn't turning
var _twirl_from := 0.0
var _struck := ""            # a way of standing, for a picture
var _whim := 9.0             # seconds until she does something with her hands of her own accord
var first_person := false
var flying := false
var gliding := false          # on her way down, after getting off in the air
var swimming := false
var _down_for := 0.0        # how long she has flown downward, till she has the way of it
var soaked := 0.0           # how wet her clothes are, 0..1 (Traces)
var diving := false          # swimming with her head under, any way she looks
var wardrobe: Wardrobe
var controls_locked := false
var wings: LightWings = null  # of light, on her own back (the spell of Wing)
var _caught := 0.0            # how long she has been falling without getting anywhere
var aloft := 0.0             # how fast something with wings is carrying her
## Sitting on a chair or lying in bed ("sit" / "sleep"); she stays put until she moves.
var resting := ""
var _held: CollisionObject3D     # what is carrying her along; she stays sat till it stops
var _rise := Vector3.ZERO       # which way she gets up, when not straight ahead
var _came_from := Vector3.ZERO  # where she stood before she sat: there is always a way back to it
var _rest_seat := Vector3.ZERO  # where her hips go, in model space
var _lowering := false          # on her way down onto the seat
var _lean := 0.0                # into a turn, as she runs
var _rising := 0.0              # what is left of getting up from it, 1 to 0
var _in_air := 0.0              # how long since she had the ground under her
var _moment := &""              # a clip that is played once, for as long as nothing else is asked of her
var _moment_left := 0.0

var _yaw: Node3D
var _pitch: Node3D
var _arm: SpringArm3D
var _sight := ClearSight.new()
var camera: Camera3D
var _model: Node3D
var _broom: Node3D
var _body: Node3D
var _skeleton: Skeleton3D
var _hips := -1
var _head_bone := -1
var _anim: AnimationPlayer
var _hand: Node3D
var _zoom := TP_DISTANCE
var _eye := Vector3.INF        # what the camera follows: where she's drawn, and a little behind her on steps
var _height := FOOT_CAMERA_HEIGHT
var _level := INF             # where the picture tips to by itself as it comes near, until the mouse is moved
var _lid := INF                # as high as it can go, under whatever is over her head
var _close := false          # the camera is so near that she's in its way
var _reach := TP_DISTANCE     # how far back it is just now, on its way to where the arm says
var _was_at := Vector3.ZERO    # where she was a step ago, and where she is
var _now_at := Vector3.ZERO
var _drawn := Node3D.new()     # what holds the look of her, between the two
var sizing := false             # furniture is in hand, and Ctrl and the wheel are for that
var armed := false              # a building tool is out, so the wand is too
var _cast_left := 0.0
var _cast_how := ""
var _cast_at := Vector3.ZERO
var _cast_glow := Color.WHITE
var _spell: SpellPose
var _light: SpellLight
var fetches := ""             # an item that the next spell brings to her hand
var _fetched := ""
var _wand: Node3D
var _wand_for := 0.0
var _trail: GPUParticles3D
var _head_surfaces: Array = []  # [mesh, surface]
var _rider_pose: SkeletonModifier3D
var _flight_wind: GPUParticles3D
var _wake: Wake
var _dust: SoftFall             # what bears her down when she gets off in the air
var _stroke := 0.0


func _ready() -> void:
	add_to_group("player")
	collision_mask = 1 | Solid.LAYER
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.6
	col.shape = cap
	col.position.y = 0.8
	add_child(col)

	add_child(_drawn)
	_model = Node3D.new()
	_drawn.add_child(_model)
	_build_body()
	_wake = Wake.new()
	add_child(_wake)
	var traces := Traces.new()
	traces.player = self
	add_child(traces)

	_yaw = Node3D.new()
	_yaw.position.y = FOOT_CAMERA_HEIGHT
	_yaw.top_level = true
	add_child(_yaw)
	_pitch = Node3D.new()
	_pitch.rotation.x = -0.36
	_yaw.add_child(_pitch)
	_arm = SpringArm3D.new()
	_arm.add_excluded_object(get_rid())
	var camera_probe := SphereShape3D.new()
	camera_probe.radius = 0.16
	_arm.shape = camera_probe
	_arm.collision_mask = 1 | Solid.BIG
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
	_sight.player = self
	add_child(_sight)

	Graphics.applied.connect(func(): camera.attributes.dof_blur_far_enabled = not first_person and Graphics.detail().blur)
	camera.attributes.dof_blur_far_enabled = Graphics.detail().blur
	Settings.changed.connect(func():
		camera.attributes.dof_blur_far_enabled = not first_person and Graphics.detail().blur and Settings.values.distance_blur
		if not first_person:
			camera.fov = Settings.values.view_angle)
	wardrobe.make_up({})
	apply_outfit(0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _build_body() -> void:
	var body: Node3D = BODY.instantiate()
	body.rotation.y = PI  # VRM faces +Z; the player's forward is -Z.
	body.scale = Vector3.ONE * Wardrobe.SIZE
	_model.add_child(body)

	_anim = body.get_node("AnimationPlayer")
	_anim.add_animation_library(&"ual", Gait.clips(body.get_node("GeneralSkeleton"), false))
	_anim.play(&"ual/Idle")

	_skeleton = body.get_node("GeneralSkeleton")
	_hips = _skeleton.find_bone("Hips")
	_head_bone = _skeleton.find_bone("Head")
	# Her skirt answers her knees at once. The rest of what hangs on her takes its time.
	var springs: Node = body.get_node_or_null("secondary")
	for group: Resource in springs.spring_bones if springs else []:
		if group.comment == "Skirt":
			group.stiffness_scale = SKIRT_STIFF
			group.drag_force_scale = 0.9
	_rider_pose = SKIRT.new()
	_skeleton.add_child(_rider_pose)
	_body = body
	_hand = BoneAttachment3D.new()
	_hand.bone_name = "RightHand"
	_skeleton.add_child(_hand)
	_poise = Poise.new()
	_skeleton.add_child(_poise)
	_skeleton.move_child(_poise, 0)
	_bearing = Bearing.new()
	_bearing.apart = -0.02
	_skeleton.add_child(_bearing)
	_skeleton.move_child(_bearing, 1)
	_spell = SpellPose.new()
	_skeleton.add_child(_spell)
	_skeleton.move_child(_hand, -1)
	_light = SpellLight.new()
	_light.top_level = true
	add_child(_light)
	_wand = Node3D.new()
	_wand.basis = Basis(Quaternion(Vector3.UP, SpellPose.wand_axis(_skeleton)))
	_wand.position = SpellPose.finger_axis(_skeleton) * 0.065 + _skeleton.get_bone_global_rest(_skeleton.find_bone("RightHand")).basis.orthonormalized().inverse() * Vector3(0, -0.028, 0)
	_wand.add_child(WAND.instantiate())
	_hand.add_child(_wand)
	_trail = SpellLight.trail()
	_trail.position.y = 0.27
	_wand.add_child(_trail)
	_spell.released.connect(func(): _light.send(_cast_how, _trail if _wand.visible and not _spell.bare() else _hand, _cast_at, _cast_glow, _fetched))

	for mi: MeshInstance3D in _skeleton.find_children("*", "MeshInstance3D", true, false):
		for s_idx in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s_idx) as ShaderMaterial
			if _is_head_surface(mi, mat) and mi.mesh.get_blend_shape_count() > 0:
				_head_surfaces.append([mi, s_idx])
	wardrobe = Wardrobe.new(_skeleton, body.get_node("GeneralSkeleton/Head"))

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


func apply_outfit(i: int) -> void:
	wear(Wardrobe.ready_made(i))


func wear(look: Dictionary) -> void:
	wardrobe.wear(look)
	outfit_changed.emit(Wardrobe.name_of(wardrobe.look))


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
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if hidden else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	wardrobe.show_head(not hidden)


func set_first_person(on: bool) -> void:
	first_person = on
	_arm.spring_length = 0.0 if on else _zoom
	# FP: keep body visible (Satisfactory-like). Place camera slightly forward/down from head pivot.
	camera.position = FP_LOCAL if on else Vector3.ZERO
	camera.fov = FP_FOV if on else float(Settings.values.view_angle)
	camera.attributes.dof_blur_far_enabled = not on and Graphics.detail().blur and Settings.values.distance_blur
	camera.near = 0.05
	_model.visible = true
	_set_fp_head_hidden(on)


func set_flying(on: bool) -> void:
	if on == flying:
		return
	flying = on
	gliding = false
	if on:
		resting = ""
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
	var near := kind == "sit" and resting == "" and not flying and not swimming and _held == null and global_position.distance_to(at) < 2.2 and hips.y - at.y < 0.9
	var here := _body.global_position
	var faced := _model.rotation.y
	set_flying(false)
	_rising = 0.0
	_moment = &""
	swimming = false
	diving = false
	_model.position = Vector3.ZERO
	_anim.speed_scale = 1.0
	if resting == "":
		_came_from = global_position
	resting = kind
	velocity = Vector3.ZERO
	global_position = at
	_model.rotation = Vector3(0, yaw, 0)
	_body.rotation.y = PI
	_rest_seat = _model.to_local(hips)
	_lowering = near
	_rider_pose.mounted = kind == "sit" and not near
	if near:
		_body.position = _model.to_local(here)
		_body.rotation.y = PI + wrapf(faced - yaw, -PI, PI)
		_anim.play(Gait.DOWN, 0.2)
	elif kind == "sit":
		_anim.play(&"ual/Sitting_Idle", 0.25)
	else:
		_anim.play(&"ual/Death01", 0.0)
		_anim.seek(_anim.current_animation_length, true)
		_anim.pause()


func stand_up() -> void:
	if resting == "":
		return
	var step := _rise if _rise != Vector3.ZERO else -_model.global_basis.z * (1.3 if resting == "sleep" else 0.75)
	_rise = Vector3.ZERO
	if resting == "sleep":
		step = _model.global_basis.x * 1.0
	var up := resting == "sit" and not _lowering and _held == null and _rest_seat.y < 0.9
	var sat := _model.to_global(_rest_seat)
	resting = ""
	_lowering = false
	_rider_pose.mounted = false
	global_position = _room_to_stand(step) + Vector3(0, 0.1, 0)
	if up and sat.distance_to(global_position) < 2.0:
		_rising = 1.0
		_body.position = _model.to_local(sat) - Basis(Vector3.UP, PI) * (_skeleton.transform * Gait.seat(_anim, _skeleton)) * Wardrobe.SIZE
		_anim.speed_scale = 1.0
		_anim.play(Gait.UP, 0.12, 1.35)
		_anim.seek(Gait.LEAN)
	else:
		_anim.play(&"ual/Idle", 0.2)


## The nearest place round the seat, `step` for choice, with nothing in it and a clear way back to where
## she came from; else that place itself.
func _room_to_stand(step: Vector3) -> Vector3:
	if _came_from.distance_to(global_position) > 12.0:   # carried here
		return global_position + step
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.3
	q.shape = cap
	q.collision_mask = collision_mask
	q.exclude = [get_rid()]
	var space := get_world_3d().direct_space_state
	for far: float in [1.0, 1.35, 1.75]:
		for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.57, -1.57, 2.1, -2.1, 2.6, -2.6, PI]:
			var at := global_position + step.rotated(Vector3.UP, turn) * far
			q.transform = Transform3D(Basis(), at + Vector3(0, 0.9, 0))
			q.motion = Vector3.ZERO
			if not space.intersect_shape(q, 1).is_empty():
				continue
			q.motion = _came_from - at
			if space.cast_motion(q)[0] >= 1.0:
				return at
	# No straight way: feel round the tables from where she stood, and stop closest to the seat, on this
	# side of the wall.
	var eyes := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.2, 0), Vector3.ZERO, collision_mask, [get_rid()])
	q.motion = Vector3.ZERO
	var best := _came_from
	var from := Vector3(_came_from.x, global_position.y, _came_from.z)
	var next: Array[Vector2i] = [Vector2i.ZERO]
	var seen := {Vector2i.ZERO: true}
	var i := 0
	while i < next.size() and i < 2500:
		var at := from + Vector3(next[i].x, 0, next[i].y) * 0.2
		q.transform = Transform3D(Basis(), at + Vector3(0, 0.9, 0))
		if i == 0 or space.intersect_shape(q, 1).is_empty():
			eyes.to = at + Vector3(0, 1.2, 0)
			if i > 0 and at.distance_to(global_position) < best.distance_to(global_position) and space.intersect_ray(eyes).is_empty():
				best = at
			for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if not seen.has(next[i] + side) and (at + Vector3(side.x, 0, side.y) * 0.2).distance_to(global_position) < from.distance_to(global_position) + 1.0:
					seen[next[i] + side] = true
					next.append(next[i] + side)
		i += 1
	return best


## Sits her tight on something that moves, and keeps the camera from bumping into it; null lets go.
## Whether something is carrying her along.
func held() -> bool:
	return _held != null


func hold(ride: CollisionObject3D) -> void:
	if _held:
		_arm.remove_excluded_object(_held.get_rid())
	_held = ride
	if ride:
		_arm.add_excluded_object(ride.get_rid())
		_yaw.rotation.y = _model.rotation.y + 0.35
		_pitch.rotation.x = -0.2


## Gets up and out to `to`, facing that way.
func leave(to: Vector3) -> void:
	_rise = to - global_position
	_came_from = Vector3.INF
	_model.rotation.y = atan2(-_rise.x, -_rise.z)
	stand_up()


## For when she has got herself wedged: the nearest place with room to stand and somewhere to go from it.
## Never far, so it is no way to travel.
func free_her() -> void:
	set_flying(false)
	resting = ""
	_rider_pose.mounted = false
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.4
	q.shape = cap
	q.collision_mask = collision_mask
	q.exclude = [get_rid()]
	var space := get_world_3d().direct_space_state
	var here := global_position
	for ring in range(1, 40):
		for k in 16:
			var at := here + Vector3(cos(k * TAU / 16.0), 0, sin(k * TAU / 16.0)) * ring * 0.4
			var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.2, 0), at - Vector3(0, 6, 0), collision_mask, [get_rid()]))
			if down.is_empty() and FarPlace.at(at):
				continue
			at.y = down.position.y if not down.is_empty() else Island.height(at.x, at.z)
			if at.y < Island.SEA_LEVEL - 0.3 or at.y > here.y + 1.3:
				continue
			q.transform = Transform3D(Basis(), at + Vector3(0, 0.95, 0))
			q.motion = Vector3.ZERO
			if not space.intersect_shape(q, 1).is_empty():
				continue
			var ways := 0
			for d in 8:
				q.motion = Vector3(cos(d * TAU / 8.0), 0, sin(d * TAU / 8.0)) * 2.2
				ways += int(space.cast_motion(q)[0] >= 1.0)
			if ways >= 4:
				global_position = at + Vector3(0, 0.1, 0)
				velocity = Vector3.ZERO
				return
	global_position = here + Vector3(0, 3.0, 0)
	set_flying(true)


## Up on a chair or a crate when somebody begins to talk: she gets down beside it first.
func step_down() -> void:
	if flying or swimming or resting != "" or _held != null:
		return
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.4
	q.shape = cap
	q.collision_mask = collision_mask
	q.exclude = [get_rid()]
	var space := get_world_3d().direct_space_state
	var here := global_position
	var lower := 0
	var to := Vector3.INF
	for far: float in [0.7, 1.0, 1.3, 1.7]:
		for k in 12:
			var at := here + Vector3(cos(k * TAU / 12.0), 0, sin(k * TAU / 12.0)) * far
			var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.6, 0), at - Vector3(0, 1.4, 0), collision_mask, [get_rid()]))
			if down.is_empty() or down.position.y > here.y - 0.25:
				continue
			lower += int(far == 1.3)
			at.y = down.position.y
			q.transform = Transform3D(Basis(), at + Vector3(0, 0.85, 0))
			if to == Vector3.INF and space.intersect_shape(q, 1).is_empty():
				to = at
	if lower >= 7 and to != Vector3.INF:
		global_position = to + Vector3(0, 0.03, 0)
		velocity = Vector3.ZERO


## Something graceful, by its name in Manners.GESTURES; walking off ends it.
func grace(what: String) -> void:
	_bearing.start(what)
	_whim = randf_range(10.0, 18.0)
	if what == "twirl":
		_twirl = 0.0
		_twirl_from = _model.rotation.y


## A pose for a picture: a clip to stand in, or "grace/<gesture or way of standing>".
func strike(pose: String) -> void:
	var what := pose.trim_prefix("grace/")
	performing = &"" if pose.begins_with("grace/") else StringName(pose)
	_bearing.held = what if pose.begins_with("grace/") and Manners.GESTURES.has(what) else ""
	_struck = what if pose.begins_with("grace/") and Manners.STANCES.has(what) else ""
	if _bearing.held == "":
		_bearing._at = 99.0


## Her hands, her knees and the way she turns.
func _be_graceful(delta: float, clip: StringName) -> void:
	var free := clip in [&"ual/Idle", &"ual/Idle_Talking"] and not _spell.busy() and _wand_for <= 0.0
	var sat := resting == "sit" and _held == null and not _lowering
	_bearing.standing = free or sat
	_bearing.upright = free
	_bearing.stance = "lap" if sat else _struck if _struck != "" else "skirt" if manner == "easy" and wardrobe.wide_skirt() else manner
	_poise.seated = sat
	_poise.neat = 1.0 if free and (_bearing._doing != "" or _bearing.stance != "easy") else 0.0
	_rider_pose.drape = sat
	_rider_pose.gown = wardrobe.long_hem
	_rider_pose.short = not wardrobe.long_hem and wardrobe.look.skirt[0] not in Wardrobe.LEGGED + Wardrobe.NO_BLOOMERS
	var down := 1.0 if _bearing.standing and _bearing._doing == "curtsy" and (_bearing.held != "" or _bearing._at < 1.35) else 0.0
	_poise.dip = move_toward(_poise.dip, down, delta * 1.9)
	_bearing.knees = smoothstep(0.0, 0.35, _poise.dip)
	if _twirl >= 0.0:
		_twirl += delta / 1.35
		var k := smoothstep(0.0, 1.0, _twirl)
		_model.rotation.y = _twirl_from + TAU * k
		_rider_pose.flare = sin(PI * clampf(_twirl * 0.92, 0.0, 1.0))
		if _twirl >= 1.0 or not free:
			_twirl = -1.0
	elif _bearing.held == "twirl":
		_rider_pose.flare = lerpf(_rider_pose.flare, 0.7, 1.0 - exp(-6.0 * delta))
	else:
		_rider_pose.flare = lerpf(_rider_pose.flare, 0.0, 1.0 - exp(-7.0 * delta))
	_whim = _whim - delta if free and not controls_locked else maxf(_whim, 5.0)
	if _whim <= 0.0:
		_whim = randf_range(11.0, 20.0)
		_bearing.start(["hair", "skirt", "look", "hair" if wardrobe.look.hat[0] == "none" else "hat"].pick_random())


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
		if _lowering:
			var k := _anim.current_animation_position / _anim.current_animation_length
			_body.rotation.y = lerp_angle(_body.rotation.y, PI, 1.0 - exp(-11.0 * delta))
			body_position = _rest_seat - Basis(Vector3.UP, PI) * (_skeleton.transform * Gait.seat(_anim, _skeleton)) * Wardrobe.SIZE
			body_position.y *= smoothstep(0.35, 0.68, k)
			if k > 0.8 or _held != null:
				_lowering = false
				_rider_pose.mounted = true
				_anim.play(&"ual/Sitting_Idle", 0.3)
		else:
			body_position = _rest_seat - _body.basis * hip
	_body.position = _body.position.lerp(body_position, 1.0 - exp((-6.0 if _rising > 0.0 else -10.0 if _lowering else -14.0) * delta))
	if first_person:   # her eyes go where her head goes: she leans into a run
		var head := _yaw.to_local(_skeleton.global_transform * _skeleton.get_bone_global_pose(_head_bone).origin)
		camera.position = camera.position.lerp(FP_LOCAL + Vector3(0, 0, minf(head.z, 0.0)), 1.0 - exp(-16.0 * delta))
	if not first_person:
		_arm.spring_length = lerpf(_arm.spring_length, minf(_zoom, _sight.room), 1.0 - exp(-12.0 * delta))
	var camera_height := (FLIGHT_CAMERA_HEIGHT if flying else FOOT_CAMERA_HEIGHT) + (0.0 if first_person else TP_LIFT)
	if diving:
		camera_height = 1.12 if first_person else 1.25
		if not first_person:   # never from right below her
			_pitch.rotation.x = minf(_pitch.rotation.x, lerpf(_pitch.rotation.x, 0.22, 1.0 - exp(-14.0 * delta)))
	elif swimming:   # above the water, whichever way she looks
		camera_height = Island.SEA_LEVEL - global_position.y + (0.34 if first_person else 0.95)
		if not first_person:
			_pitch.rotation.x = minf(_pitch.rotation.x, lerpf(_pitch.rotation.x, asin(clampf(0.6 / _zoom, 0.0, 1.0)), 1.0 - exp(-10.0 * delta)))
	if not first_person and not diving and not swimming:
		var face := (_skeleton.global_transform * _skeleton.get_bone_global_pose(_head_bone).origin).y + 0.06 - global_position.y
		camera_height = lerpf(camera_height, face, smoothstep(NEAR, 1.7, _zoom))
	if _level != INF:
		_pitch.rotation.x = lerpf(_pitch.rotation.x, _level, 1.0 - exp(-6.0 * delta))
	_height = lerpf(_height, camera_height, 1.0 - exp(-9.0 * delta))


## Casts toward `point`: `how` is one of SpellPose.GESTURES. She turns to it when she stands still, and
## reaches round to it when she is on her way somewhere.
func cast(point: Vector3, how: String, glow := Color.TRANSPARENT) -> void:
	_cast_how = how
	_cast_at = point
	_cast_glow = glow if glow.a > 0.0 else SpellLight.GLOWS[how]
	_cast_left = SpellPose.length(how)
	_spell.begin(how, point)
	_light.gather_up(how, _trail, point, _cast_glow)
	_fetched = fetches
	fetches = ""
	_trail.material_override = SpellLight.paint(_cast_glow)


## The wand comes to hand for a spell or a building tool, and goes when neither has been wanted a while.
## Where a spell leaves her.
func wand_tip() -> Vector3:
	return _trail.global_position if _wand.visible and not _spell.bare() else _hand.global_position


func _hold_wand(delta: float) -> void:
	if swimming and not _spell.busy():
		_wand_for = 0.0
	else:
		_wand_for = WAND_STAYS if (armed or (_spell.busy() and not _spell.bare())) and resting == "" else _wand_for - delta
	var out := _wand_for > 0.0 and not (_spell.busy() and _spell.bare())
	_spell.wand_out = out
	_spell.close_up = first_person
	_wand.scale = Vector3.ONE * move_toward(_wand.scale.x, 1.0 if out else 0.001, delta * 8.0)
	_wand.visible = _wand.scale.x > 0.01
	_trail.emitting = _spell.busy() and _wand.visible


func _unhandled_input(event: InputEvent) -> void:
	if controls_locked:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var turn: Vector2 = event.relative * MOUSE_SENS * Settings.values.mouse_speed
		_yaw.rotate_y(-turn.x)
		_level = INF
		_pitch.rotation.x = clampf(_pitch.rotation.x + (turn.y if Settings.values.invert_y else -turn.y), -1.4, 1.2)
	elif event is InputEventMouseButton and event.pressed and not first_person and not event.shift_pressed \
			and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] \
			and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not (event.ctrl_pressed and sizing):
		_zoom = clampf(_zoom + (ZOOM_STEP if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -ZOOM_STEP), ZOOM_MIN, 26.0 if aloft > 0.0 else ZOOM_MAX)
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and _zoom < NEAR:   # level with her, or the hat is all there is to see
			_level = -0.05
	elif event.is_action_pressed("toggle_view"):
		set_first_person(not first_person)
	elif event.is_action_pressed("toggle_broom") and not _held is Mount:
		set_flying(not flying)
		gliding = not flying and not swimming and not diving and wings == null and not is_on_floor()
	elif event.is_action_pressed("release_mouse"):
		menu_requested.emit()
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


## She moves sixty times a second, whatever the screen does: between two of those she's drawn on her way from
## the one to the other. (Godot can do this for everything at once, but Terrain3D's ground comes out wrong.)
func _between() -> Vector3:
	if _held != null or _was_at.distance_to(_now_at) > 3.0 or not _now_at.is_equal_approx(global_position):
		return Vector3.ZERO
	return _was_at.lerp(_now_at, Engine.get_physics_interpolation_fraction()) - _now_at


## How much room there is above her: a jump in a low room takes her head up to the ceiling, not the camera through it.
func _look_up(delta: float) -> void:
	var from := global_position + Vector3(0, 0.9, 0)
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, 2.6, 0), collision_mask, [get_rid()])
	ray.hit_from_inside = false
	var over := {} if flying or swimming or _held != null else get_world_3d().direct_space_state.intersect_ray(ray)
	if over.is_empty():
		_lid = INF if _lid > global_position.y + 3.4 else _lid + 3.0 * delta
	else:
		_lid = minf(over.position.y - 0.28, _lid + 3.0 * delta)


## The camera goes with her, as she's drawn: over steps smoothly, in from a wall quickly, and out again slowly.
func _follow(delta: float) -> void:
	_drawn.position = _between()
	var at := global_position + _drawn.position
	if _eye.distance_to(at) > 4.0 or delta > 0.2:
		_eye = at
	else:
		var soft: float = lerpf(60.0, 9.0, Settings.values.camera_ease)
		var k := 1.0 - exp(-soft * delta) if not first_person and _held == null else 1.0
		_eye.x = lerpf(_eye.x, at.x, k)
		_eye.z = lerpf(_eye.z, at.z, k)
		_eye.y = lerpf(_eye.y, at.y, 1.0 - exp(-minf(soft, 16.0) * delta) if not first_person and _held == null else 1.0)
	_yaw.global_position = Vector3(_eye.x, minf(_eye.y + _height, _lid), _eye.z)
	if first_person:
		_reach = 0.0
		return
	var there := _arm.get_hit_length()
	_reach = lerpf(_reach, there, 1.0 - exp((-26.0 if there < _reach else -4.5) * delta))
	camera.position = Vector3(0, 0, _reach - there)


## At whoever she's talking to, or at the one who is dressing her; else wherever her eyes go.
func _looks_at() -> Vector3:
	if not controls_locked:
		return Vector3.INF
	for npc: Node3D in get_tree().get_nodes_in_group("npc"):
		if npc.get("_in_talk") and npc.global_position.distance_to(global_position) < 4.0:
			return npc.head_position()
	return get_viewport().get_camera_3d().global_position


func _process(delta: float) -> void:
	wardrobe.face.blink(delta)
	if first_person:   # nothing in the way of what she builds from the broom
		_model.visible = not (armed and flying)
	if not first_person:
		if _glance == null:
			_glance = Glance.new(_skeleton)
		_glance.look(delta, _looks_at())
	_follow(delta)
	if _dust != null:
		_dust.follow(_drawn.global_position, gliding and not is_on_floor(), Input.is_action_pressed("fly_down") and not controls_locked, delta)
	var close := not first_person and camera.current and not controls_locked and _reach < (0.80 if _close else 0.62)
	if close != _close:      # her back isn't all there is to see when a wall leaves no room
		_close = close
		_model.visible = not close


## The higher she is, the quicker, and slower and slower towards the ground; Ctrl brings her down sooner.
func _glide(dir: Vector3, delta: float) -> void:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.DOWN * 80.0, collision_mask, [get_rid()]))
	var high: float = global_position.y - maxf(hit.position.y, Island.SEA_LEVEL) if not hit.is_empty() else global_position.y - Island.SEA_LEVEL
	var sink := clampf(high * 0.24, GLIDE_SINK[0], GLIDE_SINK[1])
	if Input.is_action_pressed("fly_down") and not controls_locked:
		sink = clampf(high * 1.5, 3.0, GLIDE_HURRY)
	velocity = velocity.lerp(Vector3(dir.x * GLIDE_SPEED, -sink, dir.z * GLIDE_SPEED), 1.0 - exp(-(5.5 if sink < -velocity.y else 2.6) * delta))
	move_and_slide()
	if is_on_floor() and _dust != null:
		_dust.land(global_position)


func _physics_process(delta: float) -> void:
	_drawn.position = Vector3.ZERO
	_was_at = global_position
	_move(delta)
	_now_at = global_position
	_look_up(delta)
	if gliding and _dust == null:
		_dust = SoftFall.new()
		add_child(_dust)


func _move(delta: float) -> void:
	_hold_wand(delta)
	var input := Vector2.ZERO if controls_locked else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if resting != "":
		if _held == null and not controls_locked and (input.length() > 0.1 or Input.is_action_just_pressed("jump")):
			stand_up()
		else:
			_be_graceful(delta, &"")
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
			_down_for += delta
			if _down_for > 1.2:
				StoryState.set_flag("knows_down")
		velocity = velocity.lerp(Vector3(dir.x * speed, vy, dir.z * speed), 1.0 - exp(-4.0 * delta))
		move_and_slide()
		var skim := Island.SEA_LEVEL + 0.25
		if global_position.y < skim:   # up out of the water, if that's where she called it
			global_position.y = move_toward(global_position.y, skim, delta * 15.0)
			velocity.y = maxf(velocity.y, 0.0)
		if (is_on_floor() or global_position.y <= skim) and Input.is_action_pressed("fly_down"):
			set_flying(false)  # touch down
	elif diving:
		_dive(input, delta)
	elif swimming:
		_swim(dir, delta)
	elif gliding and not is_on_floor():
		_glide(dir, delta)
	else:
		gliding = false
		if not is_on_floor():
			velocity.y -= GRAVITY * delta
			if wings:
				wings.bear(self, delta)
		elif not controls_locked and Input.is_action_just_pressed("jump"):
			velocity.y = JUMP
			_once(&"ual/Jump_Start", 1.2, 0.0)
		var speed := (TIPTOE if Input.is_action_pressed("fly_down") and not controls_locked else SPRINT if Input.is_action_pressed("sprint") else WALK) * (Shops.LIGHT_FEET if Shops.light_footed() else 1.0)
		if wings and not is_on_floor():
			speed = LightWings.PACE
		_rising = maxf(_rising - delta / 0.5, 0.0)
		speed *= 1.0 - smoothstep(0.0, 1.0, _rising)
		velocity.x = lerpf(velocity.x, dir.x * speed, 10.0 * delta)
		velocity.z = lerpf(velocity.z, dir.z * speed, 10.0 * delta)
		var height := global_position.y
		move_and_slide()
		# Falling, and not getting any lower: she's caught between two things.
		_caught = _caught + delta if not is_on_floor() and velocity.y < -1.0 and height - global_position.y < -velocity.y * delta * 0.1 else 0.0
		if _caught > 0.5:
			_caught = 0.0
			free_her()

	_mind_water(delta)
	if swimming:
		gliding = false

	_body.rotation.y = lerp_angle(_body.rotation.y, PI + (SIDE_SADDLE if flying else 0.0), 8.0 * delta)

	# Face where we walk (third person) or where we look (first person).
	if first_person:
		_model.rotation.y = _yaw.rotation.y
	elif flying and Vector2(velocity.x, velocity.z).length() > 0.45:
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(-velocity.x, -velocity.z), 1.0 - exp(-9.0 * delta))
	elif not flying and dir.length() > 0.1:
		var target := atan2(-dir.x, -dir.z)
		var turn := wrapf(target - _model.rotation.y, -PI, PI) * (4.5 if swimming else 12.0 * (1.0 - _rising)) * delta
		_model.rotation.y += turn
		if not swimming:
			_lean = clampf(turn / delta * 0.03, -0.11, 0.11) * smoothstep(2.0, WALK, Vector2(velocity.x, velocity.z).length())

	_cast_left = maxf(_cast_left - delta, 0.0)
	if _cast_left > 0.0 and not flying and not first_person and dir.length() < 0.1:
		var toward := _cast_at - global_position
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(-toward.x, -toward.z), 1.0 - exp(-14.0 * delta))
	var clip := &"ual/Idle" if performing == &"" else performing
	var ground_speed := Vector2(velocity.x, velocity.z).length()
	if diving:
		ground_speed = velocity.length()
	if flying:
		clip = &"ual/Sitting_Idle"
	elif swimming:
		clip = &"ual/Swim_Fwd" if ground_speed > 0.9 else &"ual/Swim_Idle"
	elif not is_on_floor() and _rising <= 0.0:
		clip = &"ual/Jump"
	elif ground_speed > 0.5 and dir != Vector3.ZERO:   # by what she means to do, so she is off on the right foot
		clip = &"ual/Walk" if Input.is_action_pressed("fly_down") else &"ual/Sprint" if ground_speed > (WALK + SPRINT) * 0.5 else &"ual/Jog_Fwd"
	elif _rising > 0.0:
		clip = Gait.UP
	if is_on_floor() and not flying and not swimming:
		if _in_air > 0.25 and clip == &"ual/Idle":
			_once(&"ual/Jump_Land", 0.36, 0.52)
		_in_air = 0.0
	else:
		_in_air += delta
	_moment_left -= delta
	if _moment != &"":
		if _moment_left > 0.0 and clip == (&"ual/Jump" if _moment == &"ual/Jump_Start" else &"ual/Idle"):
			clip = _moment
		else:
			_moment = &""
	_be_graceful(delta, clip)
	if _anim.current_animation != clip:
		Gait.to(_anim, clip, 0.45 if swimming else BLEND, false)
	_anim.speed_scale = clampf(ground_speed / SWIM, 0.7, 1.35) if clip == &"ual/Swim_Fwd" else Gait.beat(_anim, _skeleton, clip, ground_speed, Wardrobe.SIZE)
	var tilt := clampf(velocity.y / BROOM_LIFT, -1.0, 1.0) * 0.16 if flying else 0.0
	var bank := -input.x * 0.21 if flying else _lean
	_lean = 0.0
	if diving and ground_speed > 0.6:   # she points the way she goes
		tilt = asin(clampf(velocity.y / ground_speed, -1.0, 1.0)) * 0.92
	_model.rotation.x = lerpf(_model.rotation.x, tilt, 1.0 - exp((-4.5 if diving else -8.0) * delta))
	var middle := Vector3(0, ALONG, 0)
	_model.position = _model.position.lerp(middle - _model.basis * middle if diving else Vector3.ZERO, 1.0 - exp(-10.0 * delta))
	_model.rotation.z = lerpf(_model.rotation.z, bank, 1.0 - exp(-8.0 * delta))
	_update_rider(delta)
	var wind_strength := smoothstep(3.2, BROOM_BOOST, velocity.length()) if flying else 0.0
	_flight_wind.amount_ratio = lerpf(0.25, 1.0, wind_strength)
	_flight_wind.emitting = wind_strength > 0.004

	# Cozy safety net: fall off the world, pop back up. No damage, ever.
	if global_position.y < -30.0:
		global_position = Vector3(0, 5, 0)
		velocity = Vector3.ZERO


func _once(clip: StringName, long: float, from: float) -> void:
	_moment = clip
	_moment_left = long
	_anim.play(clip, 0.1, 1.5 if clip == &"ual/Jump_Start" else 1.0)
	_anim.seek(from)


## Afloat: she bobs at the surface, glides on a little when she stops, and Space takes her out.
func _swim(dir: Vector3, delta: float) -> void:
	var speed := (SWIM_FAST if Input.is_action_pressed("sprint") else SWIM) * (SeaCauldron.SWIFT if SeaCauldron.done() else 1.0)
	var going := dir * speed
	var home := Biomes.way_back(Vector2(global_position.x, global_position.z)) * 0.6
	going += Vector3(home.x, 0, home.y)
	var pace := Vector2(velocity.x, velocity.z).length()
	velocity.x = lerpf(velocity.x, going.x, 1.0 - exp(-2.8 * delta))
	velocity.z = lerpf(velocity.z, going.z, 1.0 - exp(-2.8 * delta))
	var depth := lerpf(AFLOAT, ALONG, smoothstep(0.4, 2.0, pace)) + 0.035 * sin(Time.get_ticks_msec() * 0.0021)
	velocity.y = lerpf(velocity.y, clampf((Island.SEA_LEVEL - depth - global_position.y) * 5.0, -4.0, 3.5), 1.0 - exp(-7.0 * delta))
	if not controls_locked and Input.is_action_just_pressed("jump"):
		velocity.y = LEAP
		velocity += dir * 1.5
		swimming = false
		_wake.splash(global_position, 0.55)
		Sound.at("splash", global_position, -7.0, 0.1)
	elif not controls_locked and Input.is_action_just_pressed("fly_down"):
		diving = true
		velocity.y = -2.6
		_wake.splash(global_position, 0.3)
		Sound.at("splash", global_position, -12.0, 0.1)
	move_and_slide()
	_stroke += delta * pace
	if pace > 0.9 and _stroke > 2.6:
		_stroke = 0.0
		_wake.splash(global_position - _model.global_basis.z * 0.9, 0.12)
		Sound.at("swim_%d" % (randi() % 3), global_position, -6.0 if Input.is_action_pressed("sprint") else -9.0, 0.08)


## Under the water: along her eyes, Space up and Ctrl down, for as long as she likes. She comes up by herself
## when she reaches the top.
func _dive(input: Vector2, delta: float) -> void:
	var speed := (SWIM_FAST if Input.is_action_pressed("sprint") else SWIM) * (SeaCauldron.SWIFT if SeaCauldron.done() else 1.0)
	var going := _pitch.global_basis.z * input.y + _yaw.global_basis.x * input.x
	if not controls_locked:
		going.y += Input.get_axis("fly_down", "jump")
	going = going.limit_length() * speed
	var home := Biomes.way_back(Vector2(global_position.x, global_position.z)) * 0.6
	going += Vector3(home.x, 0, home.y)
	velocity = velocity.lerp(going + Vector3(0, 0.05 * sin(Time.get_ticks_msec() * 0.0017), 0), 1.0 - exp(-2.6 * delta))
	move_and_slide()
	_stroke += delta * velocity.length()
	if _stroke > 3.4:
		_stroke = 0.0
		Sound.at("swim_%d" % (randi() % 3), global_position, -13.0, 0.08)
	if global_position.y > Island.SEA_LEVEL - ALONG - 0.08 and velocity.y > -0.2:
		diving = false
		_wake.splash(global_position, clampf(velocity.y / 7.0, 0.15, 0.6))
		Sound.at("splash", global_position, -13.0, 0.1)


## Whether the water carries her yet, and what it does as she goes in, through and out of it.
func _mind_water(delta: float) -> void:
	var y := global_position.y
	var deep := Island.height(global_position.x, global_position.z) - y
	if swimming and deep > 2.4 or velocity.y < -14.0 and deep > 6.0:   # under the ground, not the water
		global_position.y = Island.height(global_position.x, global_position.z) + 0.3
		velocity = Vector3.ZERO
		swimming = false
	if flying:
		swimming = false
	elif swimming:
		swimming = not (is_on_floor() and y > Island.SEA_LEVEL - 0.92)
	elif y < Island.SEA_LEVEL - AFLOAT and velocity.y <= 0.5:
		swimming = true
		var hard := clampf(-velocity.y / 9.0, 0.0, 1.0)
		if hard > 0.2:
			_wake.splash(global_position, hard)
			Sound.at("splash", global_position, lerpf(-12.0, -1.0, hard), 0.08)
	diving = diving and swimming
	_rider_pose.swimming = swimming
	_wake.breathe(_skeleton.global_transform * _skeleton.get_bone_global_pose(_head_bone).origin, diving)
	_wake.follow(global_position, Vector2(velocity.x, velocity.z).length(), swimming, diving, not flying and is_on_floor() and y < Island.SEA_LEVEL - 0.05, delta)
