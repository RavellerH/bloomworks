extends CharacterBody3D
## Cozy explorer: first/third person, no fall damage, gentle movement.
## The placeholder body is built from primitives; replace `Model` with the VRoid/VRM heroine in week 2.

signal outfit_changed(outfit_name: String)

const WALK := 5.0
const SPRINT := 9.0
const JUMP := 5.5
const GRAVITY := 14.0
const MOUSE_SENS := 0.0025
const TP_DISTANCE := 4.5

## Fashion system placeholder: each outfit recolors the slots.
const OUTFITS := [
	{"name": "Sakura Casual", "hair": Color("ffd1e6"), "top": Color("ffffff"), "bottom": Color("ff8fbf"), "shoes": Color("6b5b95")},
	{"name": "Mint Mechanic", "hair": Color("6b4f3f"), "top": Color("b4f0da"), "bottom": Color("2f6f68"), "shoes": Color("333344")},
	{"name": "Starlight", "hair": Color("c9b6ff"), "top": Color("2b2d5c"), "bottom": Color("ffd56b"), "shoes": Color("ffffff")},
	{"name": "Honey Picnic", "hair": Color("ffb347"), "top": Color("fff4c2"), "bottom": Color("e86a5f"), "shoes": Color("8b5a2b")},
]

var first_person := false
var outfit_index := 0

var _yaw: Node3D
var _pitch: Node3D
var _arm: SpringArm3D
var camera: Camera3D
var _model: Node3D
var _slots: Dictionary = {}  # slot name -> MeshInstance3D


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
	_build_placeholder_body()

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


func _build_placeholder_body() -> void:
	var parts := {
		"shoes": [_cyl(0.16, 0.18, 0.12), Vector3(0, 0.06, 0)],
		"legs": [_cyl(0.12, 0.12, 0.5), Vector3(0, 0.37, 0)],
		"bottom": [_cyl(0.18, 0.42, 0.45), Vector3(0, 0.75, 0)],   # skirt
		"top": [_cyl(0.2, 0.22, 0.45), Vector3(0, 1.15, 0)],
		"head": [_sphere(0.26), Vector3(0, 1.58, 0)],
		"hair": [_sphere(0.3), Vector3(0, 1.64, 0.05)],
	}
	for slot in parts:
		var mi := MeshInstance3D.new()
		mi.mesh = parts[slot][0]
		mi.position = parts[slot][1]
		_model.add_child(mi)
		_slots[slot] = mi
	_slots.legs.material_override = Palette.toon(Color("ffe0d0"))
	_slots.head.material_override = Palette.toon(Color("ffe8dc"))


func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	return m


func _sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	return m


func apply_outfit(i: int) -> void:
	outfit_index = posmod(i, OUTFITS.size())
	var o: Dictionary = OUTFITS[outfit_index]
	for slot in ["hair", "top", "bottom", "shoes"]:
		_slots[slot].material_override = Palette.toon(o[slot])
	outfit_changed.emit(o.name)


func set_first_person(on: bool) -> void:
	first_person = on
	_arm.spring_length = 0.0 if on else TP_DISTANCE
	_model.visible = not on


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw.rotate_y(-event.relative.x * MOUSE_SENS)
		_pitch.rotation.x = clampf(_pitch.rotation.x - event.relative.y * MOUSE_SENS, -1.4, 1.2)
	elif event.is_action_pressed("toggle_view"):
		set_first_person(not first_person)
	elif event.is_action_pressed("cycle_outfit"):
		apply_outfit(outfit_index + 1)
	elif event.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP

	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := (_yaw.global_basis * Vector3(input.x, 0, input.y))
	dir.y = 0
	dir = dir.normalized()
	var speed := SPRINT if Input.is_action_pressed("sprint") else WALK
	velocity.x = lerpf(velocity.x, dir.x * speed, 10.0 * delta)
	velocity.z = lerpf(velocity.z, dir.z * speed, 10.0 * delta)
	move_and_slide()

	# Face where we walk (third person) or where we look (first person).
	if first_person:
		_model.rotation.y = _yaw.rotation.y
	elif dir.length() > 0.1:
		var target := atan2(-dir.x, -dir.z)
		_model.rotation.y = lerp_angle(_model.rotation.y, target, 12.0 * delta)

	# Cozy safety net: fall off the world, pop back up. No damage, ever.
	if global_position.y < -30.0:
		global_position = Vector3(0, 5, 0)
		velocity = Vector3.ZERO
