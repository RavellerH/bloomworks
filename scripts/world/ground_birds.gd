class_name GroundBirds
extends MultiMeshInstance3D
## A few birds that hop about and peck. When somebody comes too near they all go up at once, turn over
## the roofs and come down a little way off. Nothing can happen to them.

const NEAR := 95.0             # farther than this from the witch they aren't there
const SHY := 4.6
const REACH := 24.0            # how far from home they come down
const PEOPLE := 4              # the townsfolk's collision layer
const GOING := 5.2

var kind := "sparrow"
var home := Vector2.ZERO
var count := 6
var player: CharacterBody3D
var away := false              # in the air

var _at: Array[Vector3] = []
var _from: Array[Vector3] = []
var _yaw: Array[float] = []
var _next: Array[float] = []
var _hop: Array[float] = []    # 1 at the start of a hop, 0 when it's done
var _step: Array[Vector3] = []
var _peck: Array[float] = []
var _middle := Vector3.ZERO
var _time := 0.0
var _look := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = hash([kind, home])
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = WildWings.bird(kind)
	multimesh.instance_count = count
	var paint := WildWings.paint(kind)
	paint.set_shader_parameter("beat", 7.0 if WildWings.KINDS[kind][0] < 0.2 else 4.5)
	paint.set_shader_parameter("glide", 0.0)
	material_override = paint
	custom_aabb = AABB(Vector3(home.x - 45, -10, home.y - 45), Vector3(90, 70, 90))
	for i in count:
		_yaw.append(_rng.randf() * TAU)
		_next.append(_rng.randf_range(0.2, 2.5))
		_hop.append(0.0)
		_peck.append(0.0)
		_step.append(Vector3.ZERO)
	visible = false


func _process(delta: float) -> void:
	var near := player != null and Vector2(player.global_position.x, player.global_position.z).distance_to(home) < NEAR and WildWings.daylight() > 0.4
	if near != visible:
		visible = near
		if near:
			away = false
			_settle(home)
	if not near:
		return
	_time += delta
	if away:
		_fly()
		return
	_look -= delta
	if _look <= 0.0:
		_look = 0.25
		if _troubled():
			go()
			return
	for i in count:
		_potter(i, delta)


## Somewhere they can all stand, near `spot`.
func _settle(spot: Vector2) -> void:
	_at.clear()
	for i in count:
		var p := _ground(spot + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.4, 2.4))
		_at.append(p)
	_middle = _at[0]


## What is under this spot, roofs and all.
func _ground(p: Vector2) -> Vector3:
	var top := Island.height(p.x, p.y)
	var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, top + 22.0, p.y), Vector3(p.x, top - 1.0, p.y), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.position if hit else Vector3(p.x, top, p.y)


func _troubled() -> bool:
	var witch := player.global_position
	if witch.distance_to(_middle) < SHY + minf(player.velocity.length() * 0.35, 4.0):
		return true
	var ball := SphereShape3D.new()
	ball.radius = 3.2
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = ball
	ask.transform.origin = _middle + Vector3.UP
	ask.collision_mask = PEOPLE
	return not get_world_3d().direct_space_state.intersect_shape(ask, 1).is_empty()


## Up they go, to another spot near home that is dry, even and clear of the witch.
func go() -> void:
	_from = _at.duplicate()
	var spot := Vector2(_middle.x, _middle.z)
	var witch := Vector2(player.global_position.x, player.global_position.z)
	for go_on in 24:
		var p := home + Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * REACH
		if p.distance_to(witch) < 11.0 or p.distance_to(Vector2(_middle.x, _middle.z)) < 8.0 or Island.height(p.x, p.y) < Island.SEA_LEVEL + 0.25:
			continue
		var y := _ground(p).y
		if [Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2)].all(func(o: Vector2) -> bool: return absf(_ground(p + o).y - y) < 0.7):
			spot = p
			break
	_settle(spot)
	away = true
	_time = 0.0
	if player.global_position.distance_to(_from[0]) < 14.0:
		Sound.play("wingbeat", -17.0, 2.1)


func _way(i: int, t: float) -> Vector3:
	var a := _from[i]
	var b := _at[i]
	var side := (b - a).cross(Vector3.UP).normalized() * (6.0 + i * 0.7) * (1.0 if hash(b) % 2 == 0 else -1.0)
	var up := maxf(a.y, b.y) + 6.0 + (i * 37 % 10) * 0.35
	var one := a + side * 0.6 + (b - a) * 0.15
	one.y = up
	var two := b + side + (b - a) * 0.25
	two.y = up + 1.5
	return a.bezier_interpolate(one, two, b, t)


func _fly() -> void:
	var done := true
	for i in count:
		var t := clampf((_time - (i * 7 % count) * 0.05) / (GOING + (i * 5 % 7) * 0.12), 0.0, 1.0)
		var e := t * t * (3.0 - 2.0 * t) * 0.35 + (1.0 - pow(1.0 - t, 1.6)) * 0.65
		var p := _way(i, e)
		var ahead := _way(i, minf(e + 0.02, 1.0)) - _way(i, maxf(e - 0.02, 0.0))
		if ahead.length() > 0.001:
			_yaw[i] = atan2(-ahead.x, -ahead.z)
		done = done and t >= 1.0
		var pitch := clampf(ahead.normalized().y, -0.5, 0.6) * (1.0 - smoothstep(0.9, 1.0, t))
		var fold := maxf(1.0 - smoothstep(0.0, 0.03, t), smoothstep(0.985, 1.0, t))
		_put(i, p, pitch, fold)
	if done:
		away = false


func _potter(i: int, delta: float) -> void:
	_next[i] -= delta
	if _next[i] <= 0.0:
		_next[i] = _rng.randf_range(0.5, 2.6)
		if _rng.randf() < 0.55:
			_peck[i] = 1.0
		else:
			_yaw[i] += _rng.randf_range(-1.3, 1.3)
			var to := _at[i] + Vector3(-sin(_yaw[i]), 0, -cos(_yaw[i])) * _rng.randf_range(0.15, 0.35)
			if Vector2(to.x - _middle.x, to.z - _middle.z).length() > 3.0:
				_yaw[i] = atan2(to.x - _middle.x, to.z - _middle.z)
			else:
				var ground := _ground(Vector2(to.x, to.z))
				if absf(ground.y - _at[i].y) < 0.25:
					_step[i] = ground - _at[i]
					_at[i] = ground
					_hop[i] = 1.0
	_hop[i] = maxf(_hop[i] - delta * 5.0, 0.0)
	_peck[i] = maxf(_peck[i] - delta * 1.6, 0.0)
	_put(i, _at[i] - _step[i] * _hop[i] + Vector3.UP * sin(_hop[i] * PI) * 0.06, -absf(sin(_peck[i] * PI * 2.0)) * 0.75 + 0.22, 1.0)


func _put(i: int, p: Vector3, pitch: float, fold: float) -> void:
	var tall: float = WildWings.KINDS[kind][0] * 0.17
	multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _yaw[i]) * Basis(Vector3.RIGHT, pitch), p + Vector3.UP * tall))
	multimesh.set_instance_custom_data(i, Color(float(i) / count, 0, 0, fold))
