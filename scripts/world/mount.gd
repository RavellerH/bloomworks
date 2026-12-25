class_name Mount
extends CharacterBody3D
## Something large and kind that carries the witch: she sits, the mouse looks round, and it goes where she
## looks and steers. On the ground (`wings` off) it runs; in the air it glides, dives and climbs. It can't
## be hurt and can't be lost.

signal off

var player: CharacterBody3D
var figure: Node3D               # what it looks like, facing -Z
var seat := Vector3(0, 1.6, 0)   # where her hips go, on the figure
var top := 12.0                  # metres a second
var wings := false
var eager := 1.0                 # how fast it gets there
var bank := 0.0                  # how far over it leans, for the figure to use
var climb := 0.0                 # the angle of its nose
var speed := 0.0
var yaw := 0.0
var limit := Callable()          # given where it wants to be, says where it may
var ground := Callable()         # height of the ground under a point, for runners
var ridden := false
var girth := 0.8                 # how large it is, for bumping into things
var led := false                 # somebody else is saying where it goes, for now
var hop := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	collision_layer = 0
	collision_mask = 1
	floor_max_angle = deg_to_rad(55.0)
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	shape.shape.radius = girth
	shape.position.y = 0.85 if girth < 1.0 else 0.0
	add_child(shape)
	if figure:
		add_child(figure)


func get_on() -> void:
	ridden = true
	yaw = figure.global_rotation.y
	player.set_flying(false)
	player.rest("sit", _under(), yaw, _hips())
	player.hold(self)
	player._yaw.rotation.y = yaw


func get_off(to: Vector3) -> void:
	ridden = false
	speed = 0.0
	velocity = Vector3.ZERO
	player.hold(null)
	if player.resting != "":
		player.leave(to)
	off.emit()


func _hips() -> Vector3:
	return figure.to_global(seat)


## Where her floor would be, sitting there.
func _under() -> Vector3:
	return _hips() - Vector3(0, 0.62, 0)


func _physics_process(delta: float) -> void:
	if not ridden:
		return
	if led:
		_carry()
		return
	var steer := Vector2.ZERO
	if not player.controls_locked:
		steer = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if wings:
		_glide(steer, delta)
	else:
		_run(steer, delta)
	if limit.is_valid():
		global_position = limit.call(global_position)
	_carry()


func _run(steer: Vector2, delta: float) -> void:
	var look: Vector3 = Basis(Vector3.UP, player._yaw.global_rotation.y) * Vector3(steer.x, 0, steer.y)
	var want := look.length()
	speed = move_toward(speed, top * minf(want, 1.0) * (1.25 if Input.is_action_pressed("sprint") else 1.0), (9.0 if want > 0.05 else 7.0) * eager * delta)
	if want > 0.05:
		var to := atan2(-look.x, -look.z)
		var turn := angle_difference(yaw, to)
		yaw += clampf(turn, -2.6 * delta, 2.6 * delta)
		bank = lerpf(bank, clampf(turn, -0.35, 0.35), 1.0 - exp(-5.0 * delta))
	else:
		bank = lerpf(bank, 0.0, 1.0 - exp(-5.0 * delta))
	var ahead := Vector3(-sin(yaw), 0, -cos(yaw))
	velocity = ahead * speed
	if hop > 0.0:
		hop -= delta
	move_and_slide()
	if ground.is_valid():
		var h: float = ground.call(global_position)
		global_position.y = lerpf(global_position.y, h, 1.0 - exp(-12.0 * delta))
	figure.global_rotation = Vector3(0, yaw, 0)
	figure.rotation.z = bank * 0.35


func _glide(steer: Vector2, delta: float) -> void:
	var up: float = player._pitch.global_rotation.x + 0.20        # the camera looks a little down of itself
	var fast := Input.is_action_pressed("sprint")
	var goal := top * (1.75 if fast else 1.0) * (0.45 if steer.y > 0.3 else 1.0)
	goal += clampf(-climb, -0.6, 0.9) * top * 0.6                 # down is quicker than up
	speed = lerpf(speed, goal, 1.0 - exp(-0.9 * eager * delta))
	var to: float = player._yaw.global_rotation.y - steer.x * 0.9
	var turn := angle_difference(yaw, to)
	yaw += clampf(turn * 1.5, -1.05, 1.05) * delta
	bank = lerpf(bank, clampf(turn * 0.9, -0.85, 0.85), 1.0 - exp(-2.2 * delta))
	var rise := clampf(up, -1.0, 0.75)
	if Input.is_action_pressed("jump"):
		rise = 0.7
	climb = lerpf(climb, rise, 1.0 - exp(-1.8 * delta))
	var ahead := Vector3(-sin(yaw) * cos(climb), sin(climb), -cos(yaw) * cos(climb))
	velocity = ahead * speed
	move_and_slide()
	figure.global_basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, climb) * Basis(Vector3.BACK, bank)


## She goes where it goes.
func _carry() -> void:
	if player.resting != "sit":
		return
	player.global_position = _under()
	player._model.global_basis = figure.global_basis.orthonormalized()
	player._rest_seat = player._model.to_local(_hips())
