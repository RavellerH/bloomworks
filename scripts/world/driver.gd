class_name Driver
extends Node3D
## The witch at the reins. Driving a pumpkin carriage or a lily raft from one stop to another once
## teaches it the way (Factory.add_road); riding along sits her on one that already knows it.

const TOP_SPEED := {"carriage": 11.0, "raft": 8.0}
const REACH := {"carriage": 9.0, "raft": 15.0}     # how near a stop counts as there
const STEP := 2.0                                  # metres between two remembered places
const TURN := 1.5
const SCENIC := 9.0

var player: CharacterBody3D
var say: Callable
var kind := ""                # what is being driven or ridden, "" for nothing
var _from: Vector2i
var _to: Vector2i
var _body: CharacterBody3D
var _look: Node3D
var _speed := 0.0
var _yaw := 0.0
var _path := PackedVector3Array()
var _curve: Curve3D           # when riding along
var _pace := 0.0
var _gone := 0.0
var _bumped := 0


func busy() -> bool:
	return kind != ""


func drive(cell: Vector2i) -> void:
	var def: Dictionary = Factory.MACHINES[Factory.machines[cell].type]
	var at := Couriers.berth(def.courier, cell)
	if at == Vector3.INF:
		say.call("There's no deep water near enough to this dock")
		return
	_begin(def.courier, cell, at + Vector3(0, 0.15, 0))
	Couriers.out_with_her = cell
	var d: Vector2i = Factory.DIRS[(Factory.machines[cell].dir + 1) % 4]
	_yaw = atan2(d.x, d.y)
	if kind == "raft":   # out from the shore
		var off := at - Factory.cell_to_world(cell)
		_yaw = atan2(off.x, off.z)
	_look.global_rotation.y = _yaw
	_path = PackedVector3Array([at])
	_seat()
	say.call("Drive to another %s" % def.name)


## Where she could ride to from a stop: of all it has a way to, the one that lies most the way she looks.
func ride_to(cell: Vector2i) -> Vector2i:
	var by: String = Factory.MACHINES[Factory.machines[cell].type].get("courier", "")
	if not Couriers.SEATS.has(by):
		return Vector2i.MAX
	var here := Factory.cell_to_world(cell)
	var ahead: Vector3 = -player.camera.global_basis.z
	var best := Vector2i.MAX
	var most := -INF
	for other: Vector2i in Factory.machines:
		if other == cell or Factory.MACHINES[Factory.machines[other].type].get("courier", "") != by or Factory.way(cell, other).is_empty():
			continue
		var fit := _flat(Factory.cell_to_world(other) - here).normalized().dot(_flat(ahead).normalized())
		if fit > most:
			most = fit
			best = other
	return best


## Goes along to another stop, or to the one this sends to.
func ride(cell: Vector2i, to := Vector2i.MAX) -> void:
	if to == Vector2i.MAX:
		to = Factory.link_of(cell)
	var there := Factory.way(cell, to) if to != cell else []
	if there.is_empty():
		say.call("It doesn't know a way to anywhere yet")
		return
	var def: Dictionary = Factory.MACHINES[Factory.machines[cell].type]
	_curve = Couriers.curve_of(there[0])
	_to = to
	_pace = minf(def.pace, SCENIC)   # with her aboard nobody is in a hurry
	_begin(def.courier, cell, there[0][0])
	Couriers.out_with_her = cell
	_glide(1.0)
	_seat()


func _begin(by: String, cell: Vector2i, at: Vector3) -> void:
	kind = by
	_from = cell
	_speed = 0.0
	_gone = 0.0
	_body = CharacterBody3D.new()
	_body.collision_layer = 0
	_body.floor_max_angle = deg_to_rad(48.0)
	_body.floor_snap_length = 0.8
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	shape.shape.radius = 0.85
	shape.position.y = 0.86
	_body.add_child(shape)
	_look = Couriers.vehicle(by)
	Couriers.show_load(_look, false)
	_body.add_child(_look)
	add_child(_body)
	_body.global_position = at
	_body.add_collision_exception_with(player)


## Metres a second just now.
func pace() -> float:
	return _pace if _curve else absf(_speed)


func hint() -> String:
	if _curve:
		return "F  Get off on your broom"
	if _arrived() == Vector2i.MAX and _path.size() > 14:   # by now she knows; keep the road in view
		return ""
	return "W A S D  Drive   ·   %sQ  Give up" % ("E  Stop here. It will know the way   ·   " if _arrived() != Vector2i.MAX else "")


static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


## Another stop of the same kind near enough to end at.
func _arrived() -> Vector2i:
	for cell: Vector2i in Factory.machines:
		if cell != _from and Factory.MACHINES[Factory.machines[cell].type].get("courier", "") == kind and _flat(Factory.cell_to_world(cell)).distance_to(_flat(_body.global_position)) < REACH[kind]:
			return cell
	return Vector2i.MAX


func _input(event: InputEvent) -> void:
	if not busy() or player.controls_locked:
		return
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		if _curve == null and _arrived() != Vector2i.MAX:
			_finish(_arrived())
	elif event.is_action_pressed("tool_none") and _curve == null:
		get_viewport().set_input_as_handled()
		_to = _from
		_end()
		say.call("Never mind. It can learn the way another time")


func _finish(to: Vector2i) -> void:
	var end := Couriers.berth(kind, to)
	if end != Vector3.INF:
		_note(end, 0.5)
	if _path.size() < 2 or not Factory.machines.has(_from):
		return
	_to = to
	Factory.add_road(_from, to, _path)
	Factory.set_link(_from, to)
	say.call("It knows the way now, all %d m of it" % int(ArcPath.length(_path)))
	_end()


func _end() -> void:
	var by := kind
	kind = ""
	_curve = null
	Couriers.out_with_her = Vector2i.MAX
	player.hold(null)
	if player.resting != "":
		var at := _body.global_position
		var stop := Factory.cell_to_world(_to) + Vector3(0, Factory.height_of(_to), 0)
		match by:
			"carriage":
				player.leave(at + _look.global_basis.x.normalized() * 1.9 + Vector3(0, 0.4, 0))
			"rail":
				player.leave(stop + _on().global_basis.x * 0.7 + Vector3(0, 2.8, 0))
			"raft":
				if _flat(stop).distance_to(_flat(at)) < REACH.raft * 1.4:
					player.leave(stop + Vector3(0, 1.4, 0))
				else:   # out on the open water
					player.stand_up()
					player.set_flying(true)
	_body.queue_free()


func _physics_process(delta: float) -> void:
	if not busy():
		return
	if player.resting == "":   # she has flown off
		_end()
		return
	if _curve:
		var long := _curve.get_baked_length()
		_gone += delta * _pace * smoothstep(0.0, 1.0, clampf(minf(_gone, long - _gone) / 12.0 + 0.15, 0.0, 1.0))
		_glide(1.0 - exp(-6.0 * delta))
		Couriers.liven(_look, kind, _pace, delta)
		_carry()
		if _gone >= long - 0.4:
			_end()
		return
	_steer(delta)
	Couriers.liven(_look, kind, _speed, delta)
	_note(_body.global_position, STEP)
	_carry()


func _steer(delta: float) -> void:
	var push := 0.0 if player.controls_locked else Input.get_axis("move_back", "move_forward")
	var turn := 0.0 if player.controls_locked else Input.get_axis("move_right", "move_left")
	_speed = move_toward(_speed, push * (TOP_SPEED[kind] if push >= 0.0 else 3.0), delta * (7.0 if kind == "carriage" else 3.5))
	var turned := turn * TURN * delta * (minf(_speed / 3.5, -0.4) if _speed < -0.5 else clampf(_speed / 3.5, 0.45, 1.0))   # both can turn where they stand
	_yaw += turned
	player._yaw.rotation.y += turned
	var ahead := Vector3(sin(_yaw), 0, cos(_yaw))
	var next := _body.global_position + ahead * signf(_speed) * 1.6
	if kind == "raft":
		if absf(_speed) > 0.01 and not Couriers.afloat(next):
			_speed = 0.0
			_bump("Too shallow there")
		_body.velocity = ahead * _speed
		_body.move_and_slide()
		_body.global_position.y = Couriers.WATER + 0.03 * sin(Time.get_ticks_msec() * 0.0017)
		_look.global_rotation = Vector3(0, _yaw, 0)
		return
	if absf(_speed) > 0.01 and Island.height(next.x, next.z) < Couriers.WATER - 0.1 and _floor(next) < Couriers.WATER - 0.1:
		_speed = 0.0
		_bump("The pony won't go in the water. There must be a bridge")
	_body.velocity = ahead * _speed + Vector3(0, -1.0 if _body.is_on_floor() else _body.velocity.y - 24.0 * delta, 0)
	_body.move_and_slide()
	var real := Vector2(_body.velocity.x, _body.velocity.z).length()
	if real < absf(_speed) * 0.5:   # against a wall, or a slope too steep
		_speed = signf(_speed) * maxf(real, 0.6)
	var up := _body.get_floor_normal() if _body.is_on_floor() else Vector3.UP
	var goal := Basis.looking_at(-(ahead - up * ahead.dot(up)).normalized(), up)
	_look.global_basis = _look.global_basis.orthonormalized().slerp(goal, 1.0 - exp(-9.0 * delta))


## The top of whatever is under a place: a bridge or a deck, else the ground.
func _floor(p: Vector3) -> float:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 3, 0), p - Vector3(0, 4, 0), 1, [player.get_rid()]))
	return hit.position.y if not hit.is_empty() else -INF


func _bump(words: String) -> void:
	if Time.get_ticks_msec() - _bumped > 2500:
		_bumped = Time.get_ticks_msec()
		say.call(words)


## Remembers a place, and forgets any loop that led back to it.
func _note(p: Vector3, apart: float) -> void:
	if p.distance_to(_path[-1]) < apart:
		return
	for i in _path.size() - 4:
		if _path[i].distance_to(p) < STEP * 0.9:
			_path = _path.slice(0, i + 1)
			break
	_path.append(p)


func _glide(turn: float) -> void:
	var at := Couriers.along(_curve, _gone)
	_body.global_position = at[0]
	if kind == "rail":
		for i in 3:
			var car := Couriers.along(_curve, _gone - Couriers.COUPLED * i)
			(_look.get_node("Car%d" % i) as Node3D).global_transform = Transform3D(Basis.looking_at(-car[1]), car[0])
		return
	if kind == "raft":
		_body.global_position.y = Couriers.WATER
	_look.global_basis = _look.global_basis.orthonormalized().slerp(Basis.looking_at(-at[1]), turn)


func _on() -> Node3D:
	return _look.get_node("Car0") if kind == "rail" or _look.has_node("Car0") else _look


func _seat() -> void:
	var on := _on()
	player.rest("sit", on.to_global(Couriers.SEATS[kind][0]), on.global_rotation.y + PI, on.to_global(Couriers.SEATS[kind][1]))
	player.hold(_body)


func _carry() -> void:
	var on := _on()
	var was: float = player._model.rotation.y
	player.global_position = on.to_global(Couriers.SEATS[kind][0])
	player._model.rotation.y = on.global_rotation.y + PI
	if _curve:   # she looks round with the bends
		player._yaw.rotation.y += angle_difference(was, player._model.rotation.y)
